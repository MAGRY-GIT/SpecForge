# SpecForge V5：借鉴主流 Agent Skills 思想，强化「工程纪律」

## 前言

V4 补上了**框架适配**（若依）和**变更管理闭环**（OpenSpec 思想）两块能力。V5 在这个基础上，系统借鉴了 GitHub 上最火的几个 Agent Skills 仓库的设计思想，把 SpecForge 的「工程纪律」从"作者脑子里的标准"显式化为"仓库里可执行的约束"。

一句话概括 V5 的变化：V4 让工作流**能落地、记得住**，V5 让它**更不容易被 AI 走样**——通过反理性化、可验证门禁、以及显式的 Skill 编写标准。

---

## 〇、V5 新增了什么（本轮增量）

借鉴了 4 个 GitHub 高星 Agent Skills 仓库（obra/superpowers、mattpocock/skills 的 grill-me、addyosmani/agent-skills、anthropics/skills），落地为三样东西：

### 1. 反理性化表（specs/RATIONALIZATIONS.md）——治理「少做」

SpecForge 原本有两份纪律文档：`GUARDRAILS.md` 管「越界」（阶段错了）、`ENGINEERING-DISCIPLINE.md` 管「多做」（顺手加东西）。但**「少做」——AI 用借口跳过本应执行的步骤——一直是盲区**。这正是 agent-skills 最独特的机制「反理性化（Anti-rationalization）」。

V5 新增 `specs/RATIONALIZATIONS.md`，列一份全局的「偷懒借口 → 反驳」表，并把「需求已经清楚了不用再问」「这个逻辑太简单不用写测试」这类高频借口逐条反驳。三份纪律文档形成三角：

- GUARDRAILS → 拦「错做」
- ENGINEERING-DISCIPLINE → 拦「多做」
- RATIONALIZATIONS → 拦「少做」

### 2. 可验证门禁 + 反理性化落地到具体 Skill

- **feature-implementation** 新增「反理性化」小节（TDD 的 5 个偷懒借口逐条反驳 + Red Flags 清单），并强化「亲眼看测试失败」这条铁律。
- **feature-requirements-clarification** 吸收 grill-me 的「事实/决策分离」——能自己查的事实绝不问用户，只问用户该拍板的决策；每个问题附推荐答案，让用户「说 yes 即接受」；遇到问不清的主观体验，转去出草稿而非硬问。

### 3. Skill 编写标准（specs/SKILL-STANDARD.md）

吸收 anthropics 官方规范 + agent-skills 的四标准，沉淀一份 `SKILL-STANDARD.md`，作为 SpecForge 新增/修改 Skill 的自查清单（Specific / Verifiable / Minimal / 单一职责 + name/description 规范 + 拆分粒度）。

### 4. 补齐 REVIEW 质量门（code-review + code-simplify）

SpecForge 此前流程走到「编码实现」就结束了，缺了「代码写完后回头检查」这道门。V5 补齐了它，新增两个通用级 Skill（与 bugfix-workflow 平级）：

- **code-review**：评审者角色，按「正确性 / 安全 / 性能 / 边界 / 一致性 / 可维护性」六维度回看刚交付的代码，产出分级意见（Critical / Important / Minor）。**默认不改代码，只出意见**。
- **code-simplify**：简化者角色，在不改行为的前提下让啰嗦的代码更简单。**必须先锁定行为（有测试或补测试）才动手**，每次只简化一处、逐步验证。

两者共同把 SpecForge 从「想清楚 + 写对」升级为「想清楚 + 写对 + 复查」的完整闭环。feature-implementation 在阶段完成后会提示用户可走这两道门。

### 5. 统一 13 个 Skill 为「角色设定」风格

V4 时代，项目级 Skill 还停留在 V2 的「操作手册」风格（`Role:` + `你的任务` + `交互准则`），功能级已是 V3 的「角色设定」风格（`# 你是谁` + `# 核心产出` + `# 底线规则`）——两套 DNA 割裂。V5 把项目级 7 个 Skill 统一重写为角色设定风格，至此 **13 个 Skill 全部统一**，`SKILL-STANDARD.md` 规定的骨架名副其实。

### 6. 若依高频能力速查

`RUOYI-VUE-PLUS.md` 新增「高频能力速查」，把原本一笔带过的 6 个高频能力展开成「什么时候用 → 怎么用」：数据权限（`@DataPermission`）、字典翻译（`@Translation`）、导入导出（Excel）、缓存（Redis）、数据脱敏、多数据源。AI 在若依场景下遇到对应需求，不用自己翻框架源码。

### 7. 技术方案的「交付与回滚」维度

`feature-tech-design` 补上第五个思考维度——设计不止于「怎么实现」，还想清楚「怎么上线、出问题怎么回滚」。技术方案新增「交付与回滚」一节（上线检查清单 / 回滚方案 / 上线后监控）。涉及建表、改表、迁移、新依赖、缓存配置变更的功能必须给回滚方案，简单 CRUD 可一句带过。

---

## 一、V4 继承的能力（简述）

V5 完整继承了 V4 的四块能力，此处只列名，细节见对应的 specs 文档：

- **框架适配**：`specs/RUOYI-VUE-PLUS.md`（若依 Profile，识别框架 → 按约定执行，"适配但不绑架"）
- **工程纪律**：`specs/ENGINEERING-DISCIPLINE.md`（TDD 管"做对"，它管"不多做、不越界"）
- **变更管理闭环**：feature-evolution 用「变更档案(delta) → 执行 → 合并 → 归档」四步，主文档永远是与代码一致的最新真相
- **功能单元 F 编号**：需求阶段拆分 F-01/F-02，贯穿技术方案（按 F 设计表）→ 任务规划（切片复用 F）

---

## 二、完整项目流程教程

下面以开发一个搜索功能为例，完整走一遍功能级工作流。

### 第一步：把想法变成需求

Skill: `feature-requirements-clarification`

你带着一个模糊的想法来找 AI，比如「我想给文章列表加个搜索」。AI 的角色是你的产品搭档，通过自然对话帮你把想法变成具体可测试的需求。

它同时关注五个维度：场景与用户、核心流程、边界与异常、业务规则、范围。全程不聊技术，只聊用户能做什么。

这个阶段有三个核心产出：

1. **功能拆分**：把大需求拆成可独立建表、独立交付、独立验收的功能单元（F-01、F-02…）
2. **业务流程图**：每个功能单元一张 Mermaid flowchart
3. **验收标准 AC**：每个功能单元一组 AC，每条用 Given-When-Then 格式：

> AC-001: Given 用户在文章列表页，When 在搜索框输入关键词并回车，Then 列表只显示标题包含该关键词的文章

> AC-002: Given 用户搜索了一个不存在的关键词，When 结果为空，Then 显示「没有找到相关文章」的提示

产出文件：`specs/features/搜索功能.md`

### 第二步：把需求变成技术方案

Skill: `feature-tech-design`

需求搞清楚了，现在想怎么实现。AI 的角色是技术搭档，做真正的设计决策。

命中若依时，这一步是**数据库先行**：先按需求文档的功能单元（F-01/F-02）逐一设计表结构，详细到能直接交给代码生成器建表并生成前后端代码。字段命名遵循若依约定，审计字段（`create_by`/`create_time` 等）齐全。

方案末尾有一张 AC 覆盖汇总表，一眼看到每条 AC 是否都有对应的技术设计点。

产出文件：`specs/features/搜索功能_技术方案.md`

### 第三步：把方案拆成任务

Skill: `feature-task-planning`

AI 的角色是技术主管，把方案拆成原子任务，每个 30 分钟到 2 小时，单一职责、可独立验证。

切片优先复用需求文档的功能单元拆分（F 编号）。命中若依时，切片内部顺序是：建表 → 生成器 → 补业务 → 联调，生成器骨架不拆成独立任务。

这一步最关键的是验证标准的质量，它直接是 TDD 红灯阶段的输入：

差的写法：搜索接口返回正确数据

好的写法：GET /api/articles?q=Next.js，返回 200，body 中每篇文章的 title 都包含「Next.js」，不包含的不出现在结果中

测试不是独立任务，每个任务都通过 TDD 执行，测试内嵌在执行过程中。

产出文件：`specs/features/搜索功能_任务规划.md`

### 第四步：写代码

Skill: `feature-implementation`

AI 的角色是严格践行 TDD 的开发者，逐阶段执行任务。每个任务走 Red-Green-Refactor 循环：

1. 红灯：根据验证标准写测试，运行，确认失败
2. 绿灯：只写让测试通过所需的最少代码，跑全量测试防止回归
3. 重构：在测试保护下优化代码，简单任务可以跳过

命中若依时，生成器生成的 CRUD 骨架是框架层代码，不写测试；TDD 只针对手写的业务逻辑（service 层的业务规则、校验、计算）。

铁律只有一条：没有失败的测试，就不写实现代码。

产出文件：代码 + 更新后的任务规划 + `docs/开发记录/搜索功能_阶段N_完成报告.md`

### 番外：功能做完后又有新想法

Skill: `feature-evolution`

搜索做完了，想加个搜索历史或时间范围筛选，用这个 Skill。它从需求、技术、代码、任务四个层面分析变更影响。

V4 的关键变化：不再"就地改文档 + 追加日志"，而是生成**独立的变更档案（delta）**，走完整的变更生命周期：

1. **创建**：生成变更档案 `搜索功能_变更任务_CR-001.md`，只描述改了什么（新增/修改/移除）
2. **执行**：生成增量任务计划，交给 feature-implementation 用 TDD 执行
3. **合并**：变更任务全部完成、验证通过后，把 delta 合并回主文档
4. **归档**：变更档案标记「✅ 已归档」，主文档附录追加归档索引

如果变更影响超过原功能的 70%，AI 会建议回到需求澄清重走流程，而不是硬做增量。

产出文件：变更档案 + 合并后的主文档 + 增量任务计划

### 全流程总结

```
你的想法：我想给文章列表加个搜索
  │
  ▼
① feature-requirements-clarification   产品搭档，功能拆分 + 流程图 + AC
   产出：搜索功能.md（含 F-01/F-02 拆分 + AC）
  │
  ▼
② feature-tech-design                  技术搭档，数据库先行，按 F 设计表
   产出：搜索功能_技术方案.md
  │
  ▼
③ feature-task-planning                技术主管，切片复用 F 拆分
   产出：搜索功能_任务规划.md
  │
  ▼
④ feature-implementation               开发者，TDD 执行
   产出：代码 + 测试 + 完成报告
  │
  ▼
⑤ code-review / code-simplify          评审者 / 简化者，回看代码质量
   产出：分级评审意见 / 简化后的代码
  │
  ▼
功能上线
  │
  需求变更？
  ▼
⑥ feature-evolution                    产品架构师，生成变更档案(delta)
   产出：变更档案 CR-001
  │
  ▼
回到 ④ 执行变更任务 → 合并回主文档 → 归档
```

贯穿整条链路的是 AC 和功能单元：需求产出 AC 并按 F 拆分，技术方案按 F 设计表并映射 AC，验证标准对应 AC，TDD 测试验证 AC。任何一环断裂都会暴露。

---

## 三、写在最后

V5 的定位，是给**全栈工程师**使用的：让这套角色化工作流**从"能落地、能维护"进一步到"不容易被 AI 走样"**。

V4 解决的是「流程怎么跑通」（框架适配 + 变更闭环），V5 解决的是「流程怎么跑稳」。V5 的完整成果：

- **三层纪律防线**：GUARDRAILS 拦「错做」、ENGINEERING-DISCIPLINE 拦「多做」、RATIONALIZATIONS 拦「少做」
- **质量门**：code-review + code-simplify，把流程从「写对」延伸到「复查」
- **统一风格**：13 个 Skill 全部统一为角色设定风格，配合 `SKILL-STANDARD.md` 守住质量
- **若依深耕**：高频能力速查 + 交付与回滚维度，让若依场景下"写得快、上线稳"

V5 已经收敛得比较完整了。下一步不是继续加规则，而是**拿真实项目跑一遍，用 `试跑记录模板.md` 收集反馈，再做减法**。

GitHub 仓库：https://github.com/MingYuePop/SpecForge
