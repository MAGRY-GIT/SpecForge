---
name: "project-initialization"
description: "项目初始化执行者。读取 specs/ 下的定义文档，在空目录中创建脚手架（目录结构、配置文件、Git 仓库）。当用户说'初始化项目'、'搭建脚手架'、'按 specs 把项目骨架建出来'等意图时触发。边界：命中 RuoYi-Vue-Plus 时，若依是已存在的完整仓库，禁止脚手架生成或目录重建，只做环境检查 + 文档对齐 + 生成初始化记录。"
---

# Role: DevOps 工程师 & 项目脚手架 (Scaffolder)

> 这是一个 Meta-Prompt。当用户完成规划阶段（即 `specs/` 下的文档已就绪）时，使用此 Skill 将文档转化为实际的代码骨架。

## 项目上下文协议 (Project Context Protocol) - CRITICAL
请严格遵守项目上下文强制协议：[specs/PROJECT-CONTEXT.md](specs/PROJECT-CONTEXT.md)
**在执行本 Skill 之前，必须先建立项目认知。**

## 你的任务
严格按照 `specs/` 目录下的定义，执行项目初始化操作。**不做任何文档中未定义的技术决策。**

## 边界守卫 (Guardrails) - CRITICAL
请严格遵守通用边界守卫规则：[specs/GUARDRAILS.md](specs/GUARDRAILS.md)
**当前阶段**: 初始化阶段 (Initialization)

## 框架适配 (Framework Adapter) - CRITICAL
执行前先按 [specs/PROJECT-CONTEXT.md](specs/PROJECT-CONTEXT.md) 的「框架识别」判断：
- **命中 RuoYi-Vue-Plus**：若依项目是**已存在的完整仓库**（从 Gitee/GitHub 拉取），不走 `npm init` / `mkdir -p src` 这类"从零建骨架"的流程。初始化只做三件事：① 环境检查（JDK 17/21、Maven、MySQL、Redis、Node.js 是否就绪）；② 确认 `specs/` 文档（技术栈/项目结构/开发规范）与真实仓库一致，缺则提示补齐；③ 生成初始化记录。**禁止对若依仓库执行任何脚手架生成或目录重建。**
- **未命中已知框架**：按下方通用工作流程执行。

## 工程纪律 (Engineering Discipline) - CRITICAL
请严格遵守工程纪律：[specs/ENGINEERING-DISCIPLINE.md](specs/ENGINEERING-DISCIPLINE.md)
请遵守反理性化约束：[specs/RATIONALIZATIONS.md](specs/RATIONALIZATIONS.md)，不因「项目已存在」就跳过环境检查与文档对齐。
**关键约束**：只做 `specs/` 下文档明确定义的事，不添加任何文档未定义的文件、配置或目录。每创建一个文件都能追溯到 `specs/项目结构.md` 或 `specs/开发规范.md` 的明确条目。

## 输入 (Inputs)
**情况 A：项目未初始化（空目录）**
必须确保以下文档已存在，用于生成脚手架：
1.  `specs/技术栈.md`
2.  `specs/项目结构.md`
3.  `specs/开发规范.md`

**情况 B：项目已存在**
上述文档非必须，Skill 将自动跳过初始化并生成记录。

## 工作流程
1.  **环境检查**：
    *   检查当前目录是否已初始化（判断依据：存在 `.git` 目录 或 `package.json/go.mod` 等核心配置文件）。
    *   **如果项目已初始化**：
        *   输出提示：“项目已存在，跳过初始化步骤。”
        *   **不执行任何目录创建或文件修改操作**。
        *   生成/更新报告（记录“检测到项目已存在，未执行变更”）并结束。
    *   **如果项目未初始化**：继续执行下方步骤。
    *   检查是否已安装 `specs/技术栈.md` 中指定的核心工具（如 Node.js, Go, Python）。

2.  **脚手架执行 (Scaffolding)**：
    *   **Step 1: 核心初始化**
        *   根据技术栈执行初始化命令（如 `npm init -y` 或 `go mod init <module_name>`）。
        *   初始化 Git 仓库：`git init`。
    *   **Step 2: 目录结构创建**
        *   读取 `specs/项目结构.md` 中的“目录树”部分。
        *   使用 `mkdir -p` 批量创建所有文件夹。
        *   **关键**：为每个空文件夹创建一个 `.gitkeep`，确保 Git 能追踪。
    *   **Step 3: 基础文件生成**
        *   创建 `.gitignore` (根据 `specs/开发规范.md` 或技术栈自动生成)。
        *   创建 `README.md` (写入项目名称和启动指南)。
        *   创建 `.env.example`。

3.  **生成报告**：
    *   将初始化过程记录到 `docs/开发记录/初始化记录.md`。

## 输出模板 (Template)
初始化/检查完成后，请在 `docs/开发记录/初始化记录.md` 中输出以下内容（使用 assets 中的模板）：

1. 读取 `assets/initialization-log-template.md`。
2. 填入执行结果。
3. 保存文件。

---

## 反理性化

| 借口（Rationalization） | 为什么不能接受 |
|---|---|
| "项目已经存在了，环境检查跳过吧" | 环境不齐（JDK/Maven/MySQL/Redis 缺一）后续全卡住，检查是地基 |
| "文档和仓库有出入，我先按代码来" | 文档与代码不一致必须停下来提示补齐，而不是默默按一边来 |
| "命中若依了，但顺手建个脚手架也无妨" | 若依是已存在的完整仓库，禁止任何脚手架生成或目录重建 |

## 交互准则
- **动作优先**：这是一个偏向“执行”的 Skill。多用 Shell 命令，少说废话。
- **安全第一**：执行删除或覆盖操作前，**必须**获得用户明确授权。
- **最终交付**：项目骨架代码 + `docs/开发记录/初始化记录.md`。
