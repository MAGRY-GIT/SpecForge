#!/usr/bin/env bash
# sync-references.sh — 把 V5/specs/ 下的规范文档一键同步到 15 个 Skill 的 references/ 目录
#
# 用法：
#   bash sync-references.sh
#
# 作用：改完 V5/specs/ 下的任意规范文档后，跑一次本脚本，
#       自动同步到所有 Skill 的 references/ 目录，保持 15 份副本一致。
#
# 同步范围：specs/ 下的全部 .md（当前为 6 份规范文档）
# 注意：不处理 specs/features/ 等子目录的产物，那些不是规范文档。

set -euo pipefail

# 定位脚本所在目录（V5/），specs 和 skills 都相对于它
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SPECS_DIR="$SCRIPT_DIR/specs"
SKILLS_DIR="$SCRIPT_DIR/skills"

# 校验目录存在
if [ ! -d "$SPECS_DIR" ]; then
  echo "错误：找不到 specs 目录：$SPECS_DIR" >&2
  exit 1
fi
if [ ! -d "$SKILLS_DIR" ]; then
  echo "错误：找不到 skills 目录：$SKILLS_DIR" >&2
  exit 1
fi

# 收集 specs 下的规范文档（只取 .md 文件，不含子目录）
mapfile -t SPEC_FILES < <(find "$SPECS_DIR" -maxdepth 1 -name "*.md" -printf "%f\n" | sort)

if [ ${#SPEC_FILES[@]} -eq 0 ]; then
  echo "错误：specs 目录下没有 .md 文件" >&2
  exit 1
fi

echo "=== 同步规范文档 ==="
echo "源目录：$SPECS_DIR"
echo "规范文档（${#SPEC_FILES[@]} 份）：${SPEC_FILES[*]}"
echo ""

# 找到所有 Skill 目录（有 SKILL.md 的目录）
mapfile -t SKILL_DIRS < <(find "$SKILLS_DIR" -name "SKILL.md" -printf "%h\n" | sort)

if [ ${#SKILL_DIRS[@]} -eq 0 ]; then
  echo "错误：skills 目录下没有找到任何 SKILL.md" >&2
  exit 1
fi

echo "目标 Skill（${#SKILL_DIRS[@]} 个）："
SYNCED=0

for dir in "${SKILL_DIRS[@]}"; do
  ref_dir="$dir/references"
  # 确保 references 目录存在
  mkdir -p "$ref_dir"

  # 逐个复制规范文档
  for f in "${SPEC_FILES[@]}"; do
    cp "$SPECS_DIR/$f" "$ref_dir/$f"
  done

  # 用相对路径显示，便于阅读
  rel="${dir#$SKILLS_DIR/}"
  echo "  ✓ $rel/references/（${#SPEC_FILES[@]} 份）"
  SYNCED=$((SYNCED + 1))
done

echo ""
echo "完成：已同步 $SYNCED 个 Skill，每个 ${#SPEC_FILES[@]} 份规范文档。"
echo "提示：如果后续新增了 Skill，直接再跑一次本脚本即可（会自动发现新 Skill 并建 references）。"
