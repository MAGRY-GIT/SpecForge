# Skill 编写标准 (SKILL-STANDARD)

> 本文是 SpecForge 新增或修改 Skill 时的**自查清单**，确保每个 Skill 保持「单一职责、可验证、最小化、易触发」。
>
> 参考来源：Anthropic 官方 Agent Skills 规范 + obra/superpowers + addyosmani/agent-skills 的实践，结合 SpecForge 自身的中文场景做了适配。

---

## 一、准入四标准

每个 Skill 必须同时满足：

| 标准 | 含义 | 反面 |
|------|------|------|
| **Specific（可操作）** | 指令具体到「做什么、产出什么」，不是泛泛的「做好这个功能」 | 「负责需求分析」——太虚 |
| **Verifiable（可验证）** | 有明确的退出标准和完成证据，能回答「怎么算做完」 | 「差不多就行」 |
| **Minimal（最小化）** | 只写引导所需的最少内容，重内容下沉到 assets/references | 一个 SKILL.md 写 800 行 |
| **Single-responsibility（单一职责）** | 聚焦一个清晰的任务类型，触发边界明确 | 一个 Skill 又管需求又管设计 |

---

## 二、SKILL.md 结构规范

### Frontmatter（必填字段）

- `name`：小写字母 + 数字 + 连字符，**与父目录名完全一致**，无下划线、无大写、无连续连字符、不以连字符开头结尾。
- `description`：同时包含「做什么」+「何时用」两部分，含 2-5 个触发词（用户会怎么说），并给出边界反选（什么情况不该用本 Skill）。

### 正文结构（推荐骨架）

SpecForge 的角色化 Skill 用「你是谁 → 项目上下文 → 核心产出 → 怎么对话 → 底线规则」的骨架，已证明有效。补充两条原则：

1. **description 只写「何时用」，不总结工作流**。角色 Skill 最容易犯的错是 description 写成「本角色负责需求分析……」，这会让 AI 照摘要执行而不读正文。description 该写的是「当用户提出模糊需求、且尚未明确目标时使用」。
2. **正文里配「反理性化表」**。每个 Skill 在底线规则前，列出 AI 会用来「跳过本 Skill 关键步骤」的借口，逐条反驳（见 `references/RATIONALIZATIONS.md`，各 Skill 补专属 2-3 条）。

### 拆分粒度

- `SKILL.md` 正文保持 **< 500 行**，接近就拆。
- 产出模板 → `assets/`；长参考 → `references/`；可执行脚本 → `scripts/`。
- 引用深度一层：`SKILL.md` 直接链接所有被引用文件，禁止 A→B→C 嵌套链。

---

## 三、命名规范

- Skill 目录名用**动名词/名词短语**，如 `feature-tech-design`、`common-bugfix-workflow`。
- 避免 `helper`、`utils`、`data`、`files` 这类模糊名。
- 所有 Skill 平铺在 `skills/` 下，**不设二级分类目录**。归属靠 `name` 前缀区分：`project-*`（项目级）、`feature-*`（功能级）、`common-*`（通用级，如 common-bugfix-workflow / common-code-review / common-code-simplify）。

---

## 四、与 SpecForge specs 的关系

- 每个 Skill 的「前置条件」应引用该 Skill 需要的 specs 文档（`PROJECT-CONTEXT.md` 必读，`GUARDRAILS.md`/`ENGINEERING-DISCIPLINE.md`/`RATIONALIZATIONS.md` 按需）。
- 框架专属规则不进通用 Skill 正文，只通过「命中 X 框架时读对应 Profile」的指针引用。
- 通用规则 vs 框架专属规则的分层，见 `GUARDRAILS.md` 与 `RUOYI-VUE-PLUS.md` 的定位说明。

---

## 五、新增 Skill 的准入检查（Checklist）

新写或改一个 Skill 前，逐条过：

- [ ] `name` 与目录名一致，符合命名规范
- [ ] `description` 含「做什么 + 何时用 + 触发词 + 边界反选」
- [ ] 正文 < 500 行，有「你是谁 / 核心产出 / 底线规则」三段骨架
- [ ] 有明确的退出标准（怎么算做完）
- [ ] 有专属的反理性化条目（AI 会怎么跳过它）
- [ ] 不越界（不写别的 Skill 的职责），不重复（不与现有 Skill 重叠）
- [ ] 框架专属内容用指针引用，不硬编码进正文
