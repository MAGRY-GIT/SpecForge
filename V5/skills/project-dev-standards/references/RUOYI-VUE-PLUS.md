# RuoYi-Vue-Plus 框架适配 Profile

> 当项目被识别为 RuoYi-Vue-Plus（若依框架）时，按本文件执行。
> 本文件是若依规范的唯一权威来源，5.X 与 6.X 分开描述。
> 规则冲突时，以**目标项目真实代码**为准。

---

## 一、版本识别

扫描项目根 `pom.xml`，按以下特征判断版本（优先级从上到下）：

| 特征 | 判定为 5.X | 判定为 6.X |
|---|---|---|
| `spring-boot.version` | 3.x | 4.x |
| `java.version` | 17 | 21 |
| 依赖 `mybatis-plus-join` | 无 | 有 |
| 业务模块含 | `ruoyi-generator` | `ruoyi-gen` |

识别流程：`pom.xml` 命中上述任一特征即可判代；多个特征出现冲突时，以 `spring-boot.version` 为准。

**兜底**：如果项目还没有 `pom.xml`（从零搭项目、或目录为空），无法自动识别版本，**必须显式问用户**「用若依 5.X 还是 6.X」，不要凭记忆默认判代。

---

## 二、版本差异对照

| 维度 | 5.X（5.6.x） | 6.X（6.1.x） |
|---|---|---|
| Java | 17 | 21 |
| Spring Boot | 3.5.x | 4.1.x |
| MyBatis-Plus | 3.5.x（boot3 starter） | 3.5.x（boot4 starter） |
| **联表查询** | 无 MPJ，`LambdaQueryWrapper` + XML | 有 MPJ，`QueryBuilder.lambdaJoin` |
| **分页返回类型** | `TableDataInfo<T>` | `PageResult<T>` |
| 代码生成器模块 | `ruoyi-generator`（velocity 模板） | `ruoyi-gen`（FreeMarker 模板 `fm/*.ftl`） |
| Service 注入 Mapper 字段名 | `baseMapper` | 业务短名（如 `sysRoleMapper`） |
| Excel 组件 | fastexcel（`common-excel`） | fesod |
| 官方 AI 编码规范 | 无 | 有（后端 `.codex/skills/ruoyi-plus-ai-coding` + `.claude/agents/` + `AGENTS.md`） |
| 业务模块 | demo / generator / job / system / workflow | demo / gen / job / system / workflow / ai |

---

## 三、公共约定（5.X / 6.X 通用）

### 3.1 技术栈骨架（固定，不重新选型）

- 后端：Spring Boot + Java + Maven，Web 容器 Jetty
- ORM：MyBatis-Plus（`BaseMapperPlus`，雪花 ID）
- 权限认证：Sa-Token + Jwt（`@SaCheckPermission`）
- 缓存：Redis 6+ / Redisson（Spring-Cache 扩展注解）
- 其他：dynamic-datasource 多数据源、数据权限注解、数据脱敏/加密/翻译、SnailJob 调度、WarmFlow 工作流、SpringDoc、Hutool + Lombok + MapStruct-Plus
- 前端：plus-ui（Vue3 + Element Plus，6.X 为 Vue3 + TS）

### 3.2 模块结构

```
ruoyi-admin        # 启动模块（配置、启动类）
ruoyi-common       # 通用能力（common-core / common-mybatis / common-web / common-redis ...）
ruoyi-extend       # 扩展包
ruoyi-modules      # 业务模块（ruoyi-system / ruoyi-job / 代码生成器 / ruoyi-workflow / 业务模块 ...）
```

新业务模块放入 `ruoyi-modules` 下，命名 `ruoyi-{业务名}`。

### 3.3 单模块分层（标准 CRUD）

```
domain/Entity.java
domain/bo/EntityBo.java
domain/vo/EntityVo.java
mapper/EntityMapper.java
service/IEntityService.java
service/impl/EntityServiceImpl.java
controller/EntityController.java
```

### 3.4 Entity 规则

- 继承 `org.dromara.common.mybatis.core.domain.BaseEntity`（多租户表继承 `TenantEntity`）——`BaseEntity` 已含审计字段 `create_by`/`create_time`/`update_by`/`update_time`，业务表无需重复声明
- `@Data` + `@EqualsAndHashCode(callSuper = true)`
- `@TableName("表名")`，主键 `@TableId`（雪花 ID）
- 逻辑删除 `@TableLogic`（对应字段 `del_flag`），乐观锁 `@Version`，排序 `@OrderBy`
- 展示型派生字段放 VO，不放 Entity

### 3.5 BO 规则

- `@AutoMapper(target = Entity.class, reverseConvertGenerate = false)`
- 继承 `BaseEntity`（为了持有 `params` 做日期范围等扩展查询）
- 校验注解按语义加，使用分组：`AddGroup` / `EditGroup` / `QueryGroup`
- 查询专用字段、请求专用字段放 BO（含 `params`）

### 3.6 VO 规则

- `@AutoMapper(target = Entity.class)`
- 导出场景加 `@ExcelProperty` 等 Excel 注解
- 翻译展示字段加 `@Translation(type = ..., mapper = "...")`

### 3.7 Mapper 规则

- `interface XxxMapper extends BaseMapperPlus<Entity, Vo>`
- 简单 entity→vo 靠 `BaseMapperPlus`，不手写重复映射
- 复杂联表/手写列时才补 XML（5.X 主要靠 XML，6.X 优先 MPJ）

### 3.7.1 查询第一原则：先识别查询形态，再选实现方式

业务查询**先识别形态**，按形态选实现方式，不要一条「从简到繁」套到底：

**形态 A：单表查询** → MyBatis-Plus 内置能力：`BaseMapper` 的 `selectById` / `selectList` / `selectPage`，配合 `LambdaQueryWrapper`（5.X）或 `QueryBuilder.lambda(Entity.class)`（6.X）的 `eq / like / in / between`。不写 XML、不写注解 SQL。

**形态 B：多表拼装（展示型）** → 优先「各实体单独查出来，再在 service 层代码合成」：主表查主表、关联表查关联表，按关联字段在代码里组装（Map / stream / 逐个 set）。适合「查订单带出客户名」这类纯展示拼装。

**形态 C：聚合 / 统计 / 排行 / 时序查询** → **默认直接 SQL/MPJ，不尝试代码组装**。`GROUP BY` + `SUM/COUNT/AVG` + 多表 JOIN + 排序/分页、Top N、同比环比这类查询，代码组装会全量加载内存做聚合，数据量大直接 OOM。直接 5.X 补 XML、6.X 用 MPJ `QueryBuilder.lambdaJoin` + `groupBy` + 聚合函数。

**取舍依据**：形态 B（展示拼装）能代码组装就不要上 join，更直白好维护；形态 C（聚合）是「聚合即本体」，SQL 才是正确路径，不要把它当「性能兜底的退而求其次」——识别到聚合就直接走 SQL。这条与 3.7「复杂联表才补 XML」一致，MPJ 是形态 C 的默认手段。

### 3.8 Service 规则

- `@RequiredArgsConstructor` + `@Service`
- 读操作返回 `Vo` / `List<Vo>` / 分页对象
- BO 转实体统一 `MapstructUtils.convert(bo, Entity.class)`
- 业务失败抛 `ServiceException`
- 多表写操作 `@Transactional(rollbackFor = Exception.class)`
- 标准方法集：`queryById` / `queryPageList` / `queryList` / `insertByBo` / `updateByBo` / `deleteWithValidByIds` / `validEntityBeforeSave`

### 3.9 Controller 规则

- 继承 `BaseController`，`@Validated` + `@RestController` + `@RequiredArgsConstructor` + `@RequestMapping`
- 写操作返回 `R<T>` / `R<Void>`，列表返回分页对象
- 权限注解 `@SaCheckPermission("${module}:${business}:${action}")`，格式固定三段
- 写/导入导出接口加 `@Log(title = "...", businessType = BusinessType.X)`
- 防重 `@RepeatSubmit`，分组校验 `@Validated(AddGroup.class)` / `@Validated(EditGroup.class)`
- 标准路由：`GET /list`、`POST /export`、`GET /{id}`、`POST`、`PUT`、`DELETE /{ids}`

### 3.10 查询与工具规则

- 分页统一 `PageQuery`
- 工具类优先：`MapstructUtils` / `StringUtils` / `ValidatorUtils` / `StreamUtils` / `RedisUtils`
- 日期范围从 `bo.getParams()` 取 `beginXxx` / `endXxx`
- 数据权限 `@DataPermission` + `@DataColumn`，列名与实际 SQL 别名一致

### 3.11 JavaDoc 注释规则

- 公共 API、接口、BO/VO/Entity 字段、Mapper 默认方法、Service/Controller 方法要有简洁 JavaDoc
- 注释写「做什么」和关键参数语义，不复述显而易见的实现
- `void` 方法不写 `@return`；返回布尔说明 `true/false` 含义

### 3.12 前后端联动

- 前端 API 路径与后端 `@RequestMapping` + 路由完全对应
- 日期范围查询保留 `bo.params` 结构，前端 `addDateRange` 才能对接
- 导出接口保持 `POST /export`，批量删除 `DELETE /{ids}`

### 3.13 交付自检

- CRUD 主链路完整（list/export/{id}/POST/PUT/DELETE）
- BO / VO / Entity 职责分明，未在 controller 暴露 entity
- 分页、查询、删除校验与前端对得上
- 权限、日志、防重、事务未遗漏
- 优先复用 generator 产物 + 同模块最近似代码，不重复造工具

**前后端验证命令（联调验收前统一过一遍）**：
- 后端：建表 SQL 已执行、表结构符合技术方案；`mvn test`（或对应单测）通过
- 前端（plus-ui）：`pnpm exec vue-tsc --noEmit` 类型检查 → 改了页面/import 再 `pnpm lint` → 大范围改动再 `pnpm build`
- 联调：前端 API 路径与后端路由一一对应，日期范围 `bo.params` 结构对接正常

### 3.14 复杂业务判据

**「复杂业务」由流程特征 + 查询特征判定，不由表数量判定。** 存在以下任一特征，才算复杂业务、走完整设计流程（重点设计、数据权限/缓存/事务逐项评估）：

- **有状态流转**（草稿→待审批→已通过/已驳回这类状态机）
- **有多分支**（业务规则里存在多个「走 A 还是走 B」的判断点）
- **有跨模块写操作**（一次操作写多张表、或触发关联模块的变更）
- **有复杂查询**（聚合/统计/排行/多表联表/时序计算/大表查询）——「报表」「统计」「排行」这类需求形态本身就是复杂度信号

没有这些特征的简单 CRUD 走轻量流程，不为「显得完整」堆砌无关设计。

> 为什么不用表数量：表是技术方案「数据库先行」阶段才定下来的，而「是否复杂」在需求澄清阶段就要用来决定问多细、拆多细——用表数量判据时点错位。而且算上关联表、字典表，几乎所有功能都会踩到「3 张表」，判据失去区分度。复杂度来自**流程**（状态、分支、跨模块）和**查询**（聚合、联表、时序），表数量是结果不是原因。

---

## 四、高频能力速查

> 若依业务开发中高频用到的框架能力，按「什么时候用 → 怎么用」速查。用法细节以目标项目真实代码为准。

### 4.1 数据权限（行级数据隔离）

**什么时候用**：不同角色/用户只能看到自己权限范围内的数据（本部门、仅本人、自定义等），需要按部门、创建人过滤查询结果。

**怎么用**：
- 在 Mapper 方法上标注 `@DataPermission` + `@DataColumn`（包 `org.dromara.common.mybatis.annotation`）：
  ```java
  @DataPermission({
      @DataColumn(key = "deptName", value = "dept_id"),
      @DataColumn(key = "userName", value = "create_by")
  })
  Page<OrderVo> selectPageOrderList(Page<Order> page, Wrapper<Order> wrapper);
  ```
- `key` = SQL 里的占位符，`value` = 实际列名（联表查询带别名，如 `d.dept_id`）。
- `permission` 属性：拥有指定权限则不过滤。
- 数据范围类型（`DataScopeType`）：全部数据 / 本部门 / 本部门及以下 / 仅本人 / 自定义，在角色管理里配置。

**注意**：列名要与实际 SQL 别名一致（对应 3.10）。**所有读接口都要评估数据权限，包括导出接口**——`POST /export` 走同一个查询，漏了 `@DataPermission` 会越权导出全部数据，这是高频安全坑。

### 4.2 字典翻译（展示名替换 ID）

**什么时候用**：VO 里要展示字典值、用户昵称、部门名等「存储的是 ID、展示的是名称」的冗余字段。

**怎么用**：
- VO 字段加 `@Translation`（包 `org.dromara.common.translation.annotation`）：
  ```java
  // 用户 ID → 昵称
  @Translation(type = TransConstant.USER_ID_TO_NAME, mapper = "createBy")
  private String createByName;

  // 字典类型 → 标签
  @Translation(type = TransConstant.DICT_TYPE_TO_LABEL, other = "sys_user_status")
  private String statusLabel;
  ```
- `type` = 翻译类型（用户、字典、部门等，`TransConstant` 常量）；`mapper` = 实际存储字段名；`other` = 额外条件（如字典类型）。
- **优先复用既有翻译实现，不要手写循环查询**——`@Translation` 会自动批量翻译，避免 N+1。

### 4.3 导入导出（Excel）

**什么时候用**：列表数据的 Excel 导出、批量导入（带逐行校验）。

**怎么用**：
- 导出：VO 字段加 `@ExcelProperty`（EasyExcel 注解），controller 用 `POST /export`。
- 导入：定义导入监听器（如 `SysUserImportListener`），逐行校验 + 错误回执；新增导出字段时同步维护监听器的行级校验。
- 组件：5.X 用 fastexcel（`common-excel`），6.X 用 fesod。

### 4.4 缓存（Redis）

**什么时候用**：热点数据、字典数据、需要失效管理的查询结果。

**怎么用**：
- 基于 Spring-Cache 扩展注解（如 `@Cacheable` / `@CacheEvict`），Redis 6+ / Redisson。
- **改写入必查缓存失效**——更新数据的接口要同步清缓存，否则读到脏数据。
- 工具类 `RedisUtils` 用于手动的缓存读写。

### 4.5 数据脱敏

**什么时候用**：返回给前端的敏感字段（手机号、身份证、银行卡）需要脱敏展示。

**怎么用**：字段加脱敏注解（`@Sensitive` 或对应脱敏注解，包 `org.dromara.common.sensitive.annotation`），配置脱敏规则（如手机号中间四位打星）。

**注意：脱敏字段参与导出时必须显式设计行为**——展示要脱敏、内部归档导出常要明文，两者叠加（脱敏注解加在 VO 上、导出也走同一个 VO）会导致导出的 Excel 里是脱敏还是明文不确定。技术方案里要明确：导出是脱敏 / 明文 / 加导出开关，不能留白。

### 4.6 多数据源

**什么时候用**：业务需要访问多个数据库（主库 + 报表库、读写分离等）。

**怎么用**：基于 dynamic-datasource，在 Mapper/Service 方法上标注 `@DS("数据源名")` 切换数据源。

### 4.7 状态机落地规范

**什么时候用**：业务有明确的状态流转（草稿→待审批→已通过/已驳回这类），需要控制「哪个状态下允许哪些动作」。

**轻量状态机 vs WarmFlow 的选型**：
- **手写轻量状态机**（状态字段 + 枚举 + service 校验）：状态少（通常 ≤5 个）、转移简单、无需会签/驳回重走流程、无需流程可视化。**大多数业务状态流转走这条**。
- **WarmFlow 工作流引擎**（`ruoyi-workflow` 模块）：状态多且复杂、需要会签/或签/委派/加减签、需要驳回重提交流程、需要流程定义可视化。别为「4 状态 5 转移」上引擎——杀鸡用牛刀。

**状态用枚举还是字典**：
- 状态字段**优先用 Java 枚举**——流转校验需要可枚举、且状态值是代码逻辑的一部分。
- 字典（`sys_dict_type`）适合「纯展示、不参与流转判断」的状态标签；**参与流转判断的状态不要用字典**——字典运行时可删改，一旦字典项被删改状态机就崩。
- 若两者都要（展示要字典、流转要枚举），枚举存值、字典做前端展示翻译，二者分离。

**流转校验集中处理**：
- 流转合法性校验（「仅待审批可审批」「已通过不可撤销」这类）**集中在 service 层**，用状态机语义显式判断，不要散落在 controller 或多个方法里。
- 非法流转统一抛 `ServiceException`，给明确的错误提示。

**状态条件更新防并发**：
- 状态转移用条件更新：`UPDATE ... SET status = 目标状态 WHERE id = ? AND status = 原状态`（MyBatis-Plus 的 `lambdaUpdate().eq(status, 原状态)`），天然防「撤销和审批并发」的脏状态。
- 比乐观锁 `@Version` 更适合状态机场景——它直接表达「只有当前状态是 X 才允许转到 Y」的业务语义。

### 4.8 写操作的目标数据权限

**什么时候用**：审批、撤销、删除这类**写操作**，需要校验「操作目标单据是否属于当前用户的数据权限范围」。

**怎么用**：`@DataPermission` 注解只覆盖**查询过滤**（Mapper 的 select），对写操作不生效。写操作的目标归属校验要**在 service 里显式做**：
- 先查出目标单据的归属字段（如 `dept_id` / `create_by`）
- 判断是否在当前用户的数据权限范围内，越界抛 `ServiceException`
- 例如「部门领导只能审批本部门请假单」——approve 前先查 leave.dept_id 是否属于当前用户管辖部门，否则拦截

**注意**：这是状态机/审批类业务的高频越权点，common-code-review 时要重点检查写操作是否漏了目标归属校验。

### 4.9 报表 / 只读聚合接口

**什么时候用**：报表、统计、排行这类「只读聚合」功能——无新表可建、无单表可供生成器生成骨架，不走标准 CRUD 流程。

**接口契约**（区别于 3.9 标准 CRUD 路由）：
- 多个只读 `GET` 接口，**没有 `/{id}`、`POST`、`PUT`、`DELETE`**；按统计维度命名（如 `GET /report/sales/monthly`、`/report/sales/top-product`）
- 权限标识仍遵循 `${module}:${business}:${action}` 三段式（如 `report:sales:query`）
- 分页用 `PageResult`，导出挂 `POST /export`（如果报表也要导出）

**数据权限注入聚合 SQL 的注意**（高频坑）：
- `@DataPermission` 注入 WHERE 会**改变分组粒度**——过滤条件要放在聚合前（WHERE），不要放在聚合后（HAVING），否则 SUM 算错
- `@DataColumn` 的别名必须匹配**联表后的实际别名**（如 `o.dept_id`），JOIN 多表时对齐要小心，否则要么越权要么 SQL 报错

**时序计算（同比环比）**：
- 聚合后的结果集通常很小（如 12 行/年），**同比环比在聚合结果上用代码算是对的**——先两段聚合查出来，再代码比对去年同期，不要硬塞进 SQL 用窗口函数
- 空月份/去年同月无数据要处理除零/NPE，返回 null 或 0 要有明确口径

**Top N / 聚合分页**：
- `GROUP BY ... ORDER BY SUM DESC LIMIT N`；并列第 N 名要不要都算，需明确 tie-break 规则
- 聚合结果分页用 OFFSET 语义即可（结果集通常不大）

**性能边界决策**：
- 数据量不大 → 直接实时聚合查询
- 数据量大 → 预聚合汇总表 + SnailJob 定时跑批，或切 `@DS` 报表库/数仓。是否预聚合由工程师评估，不设硬阈值，但技术方案里要显式给出这个决策

### 4.10 聚合查询的测试策略

聚合查询的业务逻辑（分组、求和、口径）全在 SQL 里，**TDD 红绿循环不适用**（「先写测试看它失败」对 SQL 不成立——测试失败只会因为没造数，不是因为功能未实现）。改为**数据驱动断言**：

- 用 H2（单测）或真实库（集成测试）造少量边界数据（如 3 月 × 3 商品 × 2 客户 ≈ 18 行）
- 断言聚合结果的具体值（SUM/COUNT/AVG 的数字、分组数量、排序顺序）
- 覆盖：空数据、单条数据、跨月/跨商品边界、除零（空月份同比）
- 不要按 CRUD 的 TDD 死磕「先红后绿」——聚合查询验证的是「口径对不对」，靠断言值，不靠「先失败后通过」

---

## 五、5.X 专有约定

- **分页返回**：`TableDataInfo<T>`，`TableDataInfo.build(pageResult)`
- **查询写法**：`Wrappers.lambdaQuery()` + `LambdaQueryWrapper`，条件 `lqw.eq / like / between`
- **联表**：无 MPJ，复杂查询手写 XML 或子查询
- **Service 注入**：Mapper 字段名为 `baseMapper`
- **代码生成器**：`ruoyi-generator`，velocity 模板（`vm/*.vm`）产物为标准单表 CRUD 骨架
- **环境**：JDK 17 / Spring Boot 3.5.x / MyBatis-Plus 3.5.x
- **无官方 AI 规范**：5.X 分支没有 `.codex` / `.claude` / `AGENTS.md`，编码约定需自行对照仓库真实代码

## 六、6.X 专有约定

- **分页返回**：`PageResult<T>`，`PageResult.build(records, total)`
- **查询写法**：优先 `QueryBuilder.lambda(Entity.class)`，条件辅助方法 `eqIfText` / `likeIfText` / `eqIfPresent` / `inIfNotEmpty` / `betweenParams`
- **联表**：MPJ `QueryBuilder.lambdaJoin("u", Entity.class)` + 别名风格
- **Service 注入**：Mapper 字段名为业务短名（`SysRoleMapper` → `sysRoleMapper`）
- **代码生成器**：`ruoyi-gen`，FreeMarker 模板 `fm/java/*.ftl`、`fm/xml/*.ftl`
- **环境**：JDK 21 / Spring Boot 4.1.x
- **对齐官方规范**：后端主仓库 `.codex/skills/ruoyi-plus-ai-coding/`（含 references/backend.md、references/frontend.md、references/examples.md）+ `.claude/agents/`（backend-common-infrastructure / backend-crud / backend-engineering / backend-javadoc / backend-module-enhancement / backend-query-permission）+ `AGENTS.md`，冲突时以仓库真实代码为准。前端 plus-ui 的官方规范见「七、前端（plus-ui）适配」

### 6.1 后端官方规范关键补充（V5 提炼，细节以官方 backend.md 为准）

对照 6.X 官方 `.codex/skills/ruoyi-plus-ai-coding/references/backend.md`，补几个高频但容易写错的点：

**查询构造器三入口**：单表 `QueryBuilder.lambda(Entity.class)`、联表 `QueryBuilder.lambdaJoin("u", Entity.class)`、`BaseMapperPlus#lambda()`；链式 wrapper 沿用 `LambdaCrudChainWrapper` / `LambdaQueryBuilder` / `LambdaQueryCondition` 的 `IfPresent` / `IfText` / `IfNotEmpty` 风格。

**翻译的批量机制**：翻译实现类实现 `TranslationInterface<T>` + `@TranslationType(type=...)`，**批量翻译必须实现 `translationBatch`**（避免退化成逐条查询 N+1）；逗号分隔 ID 复用 `collectLongIds` / `parseLongIds` / `joinMappedValues`；JSON 响应增强沿用 `JsonFieldProcessor` 的 `collect` / `prepare` / `process` 三阶段。

**缓存失效的模块级约定**：新增写操作要同步考虑缓存失效；字典模块要**同时维护 `CacheNames.SYS_DICT` 和 `CacheNames.SYS_DICT_TYPE`**（不只是改数据库）。

**ruoyi-ai 模块**：6.X 新增 `ruoyi-ai` 业务模块（5.X 无），涉及 AI 能力时参考该模块。

**已有能力检索**：新增工具类/辅助方法前，必须先检索同模块、`ruoyi-common` 和已有依赖里的同类能力，满足语义就直接复用，不加无业务语义的包装。

### 6.2 代码生成：调用生成器接口（AI 自动生成骨架）

**目标**：表结构设计好后，让 AI **通过调用若依后端的代码生成器 HTTP 接口**自动生成 CRUD 骨架，而不是 AI 逐行手写代码——省 token、产物确定。

**前置条件（缺一不可）**：
- 若依后端已启动（生成器接口挂在 `ruoyi-admin` 主程序上，无独立启动类，必须起整个 admin）
- 已有可用登录态（token）——生成器接口带 `@SaCheckPermission` 鉴权
- 表已建好（DDL 已执行到数据库）

**调用链路**（AI 依次执行）：

1. **登录拿 token**：`POST /auth/login`（或复用已有登录态），拿到的 token 用于后续请求头
2. **导入表**：`POST /tool/gen/importTable`（参数 `tables` 表名、`dataName` 数据源名），把建好的表导入生成器，生成器读取表结构元数据（字段/类型/注释）
3. **下载代码**：`GET /tool/gen/download/{tableId}`，返回 `ruoyi.zip` 二进制流（包含后端 Controller/Mapper/Entity/BO/VO + 前端页面骨架）
4. **解压落盘**：解压 zip，按生成器约定把文件放到对应模块目录（`ruoyi-modules/<module>/...` 后端、`plus-ui/src/...` 前端）
5. **补业务**：在生成器骨架上手写业务逻辑（校验、跨表、数据权限、缓存、状态机等），这部分走 TDD

**边界与约定**：

- 生成器只产**标准单表 CRUD 骨架**；状态机、报表、联表、复杂校验等生成器覆盖不到的部分，AI 手写（见 3.14 复杂业务判据、4.7 状态机、4.9 报表）
- 生成器产物是**框架层代码，不写测试、不走 TDD**（与 feature-implementation 的「若依例外」一致）；只有「补业务」手写的代码走 TDD
- 生成器产物**不要顺手重构**（ENGINEERING-DISCIPLINE 拦「多做」）；除非确有必要，保留生成器原样
- 接口带 `tool:gen:*` 权限，登录账号需有代码生成权限；没有权限时提示用户，不要绕过
- 5.X 的生成器接口路径和 6.X 一致（都是 `/tool/gen/*`），只是内部模板引擎不同（velocity `.vm` vs FreeMarker `.ftl`）

**降级策略**：若后端未启动、或拿不到 token，不要卡死——可退回「AI 参照生成器模板（`fm/*.ftl` / `vm/*.vm`）+ 表结构自己产出骨架」，并在交付说明里标注「未走接口生成，AI 按模板产出」。

---

## 七、前端（plus-ui）适配

> 若依前端是 **plus-ui**（Vue 3 + TypeScript + Element Plus + Vite + Pinia + UnoCSS）。后端 Profile 只覆盖到接口契约，前端页面开发按本节约定执行。
> 官方规范已在项目内落地：`.codex/skills/frontend-crud-coding/`（references/frontend.md、references/examples.md）和 `.claude/agents/`。本节是官方规范的精炼速查，**细节冲突时以项目内官方规范 + 真实代码为准**。

### 7.1 技术栈与工具链

- Vue 3 + TypeScript + Element Plus + Vite + Pinia + UnoCSS + Sass
- 包管理用 **pnpm**；**没有 `.prettierrc`**，格式化用 `pnpm run fmt`（`oxfmt`），lint 用 `pnpm lint`（`oxlint`）——**不是 eslint/prettier**
- `.editorconfig`：UTF-8、LF、2 空格缩进

### 7.2 目录结构（前后端映射）

```
src/api/<module>/<business>/index.ts   # API 定义
src/api/<module>/<business>/types.ts   # 类型定义（Query/Form/VO/InfoVO）
src/views/<module>/<business>/index.vue # 页面
```

后端路由 `/system/user/*` 对应前端 `src/api/system/user/*` + `src/views/system/user/*`，其余模块同理（monitor / workflow / demo / gen 等）。

### 7.3 API 层规则

- 请求统一走 `@/utils/request`，下载用 `requestDownload`（`import { download as requestDownload } from '@/utils/request'`）
- 返回类型：`AxiosPromise` 从 `@/utils/api-types` 引入（**不要从 `axios` 引入**），`PageResult` 从 `@/api/types` 引入
- 列表分页接口返回 `AxiosPromise<PageResult<XxxVO>>`；**树表列表返回 `AxiosPromise<XxxVO[]>`（数组，不是 PageResult）**
- 标准函数命名：`listXxx`→GET /list、`getXxx`→GET /{id}、`addXxx`→POST、`updateXxx`→PUT、`delXxx`→DELETE /{ids}、`changeXxxStatus`→PUT /changeStatus
- query string 用 `params`，请求体用 `data`

### 7.4 类型（types.ts）规则

- 标准类型：`VO`、`Form`、`Query`，必要时补 `InfoVO`、`TreeVO` 等
- `Form` 继承 `BaseEntity`；非树表 `Query` 继承 `PageQuery`；**树表 `Query` 不继承 `PageQuery`**
- ID 用 `string | number`；Java 数值→`number`、Boolean→`boolean`、日期/文本→`string`
- 日期范围查询保留 `params?: any`（前端 `addDateRange` 依赖它）
- 能明确类型就不用 `any`；组件库/字典/历史接口实在无法收窄才保留

### 7.5 页面结构（hooks 化的页面壳）

页面优先 `<script setup name="Xxx" lang="ts">`，标准列表页结构：

- 搜索卡片 `search-panel`、表格卡片 `table-panel`、工具栏 `toolbar-shell`、表格 `data-table`、`right-toolbar`、`pagination`、编辑弹窗 `el-dialog`
- 根节点 class：`p-2 app-container <module>-<business>-page`（如 `system-client-page`）

**高频 hooks（真实项目已全面 hooks 化，不要写回裸模板）**：
- `useLoading` / `withLoading` — 列表 loading
- `useSearchToggle` — 搜索区显隐
- `useSearchReset` — 查询重置（传 `pageNumKey: 'pageNum'`）
- `useTableSelection` — 多选（返回 `ids`/`single`/`multiple`）
- `useFormDialog` — 表单弹窗（返回 `dialog`/`openDialog`/`showDialog` 等）
- `useDateRangeQuery()` — 日期范围（带参数名时 `useDateRangeQuery('CreateTime')`）
- `handleTree` / `useTreeTableExpand` — 树表

### 7.6 高频工具与指令

- 字典：`useDict`（`const { sys_normal_disable } = toRefs<any>(useDict('sys_normal_disable'))`）
- 权限：默认 `v-hasPermi`；`el-dropdown-item` 延迟加载导致指令失效时用 `v-if="checkPermi([...])"`
- 消息：`modal`（`@/plugins/modal`，`modal.msgSuccess`/`modal.confirm`）
- 导出：`requestDownload('<module>/<business>/export', { ...queryParams.value }, '<name>_<time>.xlsx')`
- 公共组件：`right-toolbar`、`pagination`、`DictTag`、`ImageUpload`、`FileUpload`、`Editor`、`TreePanel`

### 7.7 树表（特殊场景）

- 列表接口返回数组，页面 `handleTree<T>(res.data, 'id', 'parentId')` 组树
- `row-key` + `:tree-props="{ children: 'children', hasChildren: 'hasChildren' }"`
- 上级节点用 `el-tree-select`，新增子节点从当前行回填 `parentId`

### 7.8 前端代码生成模板（gen）

- 项目内 `gen/` 目录有 4 个 FreeMarker 模板：`index.vue.ftl`、`index-tree.vue.ftl`、`api.ts.ftl`、`types.ts.ftl`
- 新增标准 CRUD 先对照 gen 模板确认骨架，再落成当前项目的 hooks 版页面壳——**gen 模板是骨架不是最终答案**
- 基线仓库 `gitee.com/JavaLionLi/plus-ui` 分支 `6.X-Vue`，远端引用必须标仓库+分支+路径

### 7.9 前端验证命令

- 改 TS/Vue/API/types：`pnpm exec vue-tsc --noEmit`
- 改页面模板/import/权限：再 `pnpm lint`
- 改公共 hooks/组件/构建：再 `pnpm build`
- 验证因环境/依赖失败时，说明失败命令和原因
