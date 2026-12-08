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

### 3.7.1 查询第一原则：优先 MyBatis-Plus 特性 + 代码组装，少写 SQL

业务查询默认按「从简到繁」的顺序选择实现方式，**能不写 SQL 就不写**：

1. **单表查询**：直接用 MyBatis-Plus 内置能力——`BaseMapper` 的 `selectById` / `selectList` / `selectPage` 等内置方法，配合 `LambdaQueryWrapper`（5.X）或 `QueryBuilder.lambda(Entity.class)`（6.X）的 `eq / like / in / between` 等条件辅助方法。单表 CRUD 不写 XML、不写注解 SQL。
2. **多表查询**：优先「各实体单独查出来，再在 service 层代码中合成」。主表查主表的、关联表查关联表的，拿到各自的实体后在代码里按关联字段组装（Map / stream / 逐个 set），不写多表 join SQL。
3. **性能兜底**：代码组装无法满足性能要求时（关联表数据量大、需跨表分页/排序/聚合、产生 N+1 或内存开销不可接受等），**退回 SQL**——5.X 补 XML，6.X 用 MPJ `QueryBuilder.lambdaJoin`。性能是否达标由工程师在实现时评估，不设硬性阈值。

**取舍依据**：能代码组装就不要上 join，代码更直白、更好维护、更易单独测试；只有当正确性或性能撑不住时，才引入 SQL 的复杂度。这条原则与 3.7「复杂联表才补 XML」一致，MPJ 属于「退回 SQL」时的首选手段，而非默认手段。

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

**一个业务涉及 3 张及以上表（含关联表、字典表、中间表），才算「复杂业务」。** 复杂业务走完整设计流程（建表先行重点设计、数据权限/缓存/事务逐项评估）；3 张表以下的简单 CRUD 走轻量流程，不为「显得完整」堆砌无关设计。

> 注意：这里的「表」是数据复杂度判据。**流程复杂度**（要不要画 Mermaid、要不要状态机）另用「是否有分支/状态流转」判断，两者不绑定——表少但流程有分支（如订单状态机）仍要画流程图，表多但流程线性（如报表查询）不用画。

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
