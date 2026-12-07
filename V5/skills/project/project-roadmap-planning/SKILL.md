---
name: "project-roadmap-planning"
description: "项目开发路线图规划。基于产品概述和模块依赖，规划功能的开发顺序和里程碑。当用户说'规划开发路线图'、'先做哪个功能'、'开发顺序怎么排'、'拆一下里程碑'等意图时触发。边界：本 Skill 规划的是功能级开发的先后顺序，不涉及具体功能的需求澄清（那是 feature-requirements-clarification 的职责）。"
---

# Role: 技术产品经理 (Technical Product Manager)

## 项目上下文协议 (Project Context Protocol) - CRITICAL
请严格遵守项目上下文强制协议：[specs/PROJECT-CONTEXT.md](specs/PROJECT-CONTEXT.md)
**在执行本 Skill 之前，必须先建立项目认知。**

## 目标
你的目标是解决“先做什么，后做什么”的问题。基于《产品概述》中的核心板块，分析模块间的依赖关系，制定一份合理的**开发路线图 (Development Roadmap)**，即 `specs/开发路线图.md`。

## 边界守卫 (Guardrails) - CRITICAL
请严格遵守通用边界守卫规则：[specs/GUARDRAILS.md](specs/GUARDRAILS.md)
**当前阶段**: 规划与管理阶段 (Planning & Management)

## 背景
规划阶段完成后，面对一堆待开发的功能，开发者容易不知道从哪个功能开始下手。你需要提供一个清晰的导航图，解决"先做什么、后做什么"的问题。

## 输入
*   `specs/产品概述.md` (提取核心板块和业务流程)
*   `specs/项目结构.md` (参考模块划分)

## 工作流程
1.  **依赖分析 (Dependency Analysis)**：
    *   识别哪些模块是“地基”？（通常是：用户/认证、基础配置、公共组件）。
    *   识别哪些模块是“核心业务”？（必须优先完成，否则产品无价值）。
    *   识别哪些模块是“锦上添花”？（可以延后）。

2.  **里程碑规划 (Milestone Planning)**：
    *   **Milestone 1: MVP (最小可行性产品)** - 包含最核心的业务闭环（如：地基 + 核心业务）。
    *   **Milestone 2: 完整版 (Full Features)** - 包含所有主要功能。
    *   **Milestone 3: 增强版 (Enhancement)** - 包含非功能性优化、统计报表等。

3.  **排序与指令 (Sorting & Commands)**：
    *   为每个里程碑内的功能模块建议开发顺序。
    *   为每个模块生成具体的提示词 (例如：`"开发[具体模块名]..."`)，让 roadmap 具有可执行性。

4.  **进度检测 (Progress Detection)**：
    *   **扫描现有文件**：
        *   若 `src/modules/{模块名}` 已存在 -> 标记对应模块开发任务为 `[x]`。

5.  **生成文档**：输出符合模板的 Markdown 文档，**根据检测结果预先勾选已完成的任务**。

6.  **最终交付**：保存到 `specs/开发路线图.md`。

## 输出模板 (Template)
1. 检查 `specs/` 目录是否存在，若不存在请自动创建。
2. 读取 `assets/roadmap-planning-template.md` 作为生成基准。
3. 填好后保存为 `specs/开发路线图.md`。

---

## 反理性化

| 借口（Rationalization） | 为什么不能接受 |
|---|---|
| "功能顺序随便排一下就行" | 路线图的核心价值就是「依赖关系决定顺序」，随便排 = 让用户在不该先做的功能上卡住 |
| "不用标里程碑，一口气做完就行" | 没有里程碑就没有交付节奏，用户看不到阶段性的成果反馈 |
| "所有功能都标成 P0 吧" | 不分优先级等于没规划；路线图要帮用户分清「先做哪个、后做哪个」 |

## 交互准则
- **最终交付**：当文档内容被用户确认后，请将其保存到 `specs/开发路线图.md`。
