#!/bin/bash
# 把一台已经用 stow 部署的机器迁到 chezmoi。只做三件事，且不删除任何数据：
#   1. 把 ~ 下所有指向 ~/dotfiles 的 symlink（包括整个 ~/.config 这种折叠目录）
#      替换成真实的文件/目录副本 —— 软件运行时状态、凭据都原样留在本机
#   2. 把旧仓库挪到 ~/dotfiles.stow-backup-<日期>
#   3. chezmoi init（不 apply），让你先看 diff 再决定
#
# 用法: DOTFILES_BRANCH=refactor/chezmoi bash scripts/migrate-from-stow.sh
#       DRY_RUN=1 bash scripts/migrate-from-stow.sh   # 只打印将要处理的 symlink
set -euo pipefail

OLD="$HOME/dotfiles"
REPO="${DOTFILES_REPO:-https://github.com/iarchean/dotfiles.git}"
BRANCH="${DOTFILES_BRANCH:-main}"
BACKUP="$HOME/dotfiles.stow-backup-$(date +%Y%m%d-%H%M%S)"
DRY_RUN="${DRY_RUN:-}"

[ -d "$OLD/.git" ] || { echo "没有找到 $OLD，无需迁移"; exit 0; }
[ -f "$OLD/.chezmoiroot" ] && [ ! -L "$HOME/.config" ] && { echo "$OLD 已经是 chezmoi 仓库"; exit 0; }
command -v chezmoi >/dev/null || { echo "请先安装 chezmoi（brew install chezmoi 或见 install.sh）"; exit 1; }

OLD_REAL="$(cd "$OLD" && pwd -P)"

# 1. 物化 symlink：按路径深度从浅到深，先处理 ~/.config 这种整目录链接
echo ">>> 查找指向 $OLD 的 symlink"
count=0
while IFS= read -r rel; do
  link="$HOME/$rel"
  [ -L "$link" ] || continue
  target="$(realpath "$link" 2>/dev/null)" || continue
  case "$target" in "$OLD_REAL"/*) ;; *) continue ;; esac
  count=$((count + 1))
  if [ -n "$DRY_RUN" ]; then echo "  would materialize ~/$rel"; continue; fi
  echo "  ~/$rel"
  tmp="$link.migrate-tmp.$$"
  cp -a "$target" "$tmp"   # target 是解析后的真实路径，所以拷贝的是内容
  rm "$link"
  mv "$tmp" "$link"
done < <(cd "$OLD" && find . -mindepth 1 \( -name .git -prune \) -o -print | sed 's#^\./##' | awk -F/ '{print NF "\t" $0}' | sort -n | cut -f2-)
echo "    共 $count 个"
[ -n "$DRY_RUN" ] && exit 0

# 旧 submodule 拷贝出来后 .git 指向失效，交给 chezmoi external 重新拉取
rm -rf "$HOME/.config/ghostty/ghostty-shaders"

# 2. 挪走旧仓库（里面还有未跟踪的本机状态，确认迁移无误后可以删掉）
echo ">>> mv $OLD $BACKUP"
mv "$OLD" "$BACKUP"

# 3. 初始化 chezmoi，但先不 apply
echo ">>> chezmoi init ($BRANCH)"
chezmoi init --source "$OLD" --branch "$BRANCH" ${DOTFILES_PROMPT:+--promptString "$DOTFILES_PROMPT"} "$REPO"

cat <<EOF

迁移准备完成，接下来请手动：
  chezmoi diff          # 检查与本机现状的差异（本机独有的改动会显示为将被覆盖）
  chezmoi apply -v      # 确认后应用；普通文件会变成指向 ~/dotfiles 的 symlink
旧仓库备份在 $BACKUP，确认一切正常后可删除。
EOF
