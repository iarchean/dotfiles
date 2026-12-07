#!/bin/bash
# 把旧布局的机器（~/.config 等整个目录链进 ~/dotfiles）迁到新布局（home/ + stow --no-folding）。
# 不删除任何数据：
#   1. 把 ~ 下所有指向 ~/dotfiles 的 symlink 换成真实副本（app 状态、凭据原样留在本机）
#   2. 有未提交改动先 git stash；原 HEAD 备份成 pre-migrate-<时间> 分支，再对齐 origin/<分支>
#   3. 旧布局遗留在 ~/dotfiles 里的未跟踪目录挪到 ~/dotfiles-old-layout-<时间>
#   4. stow --adopt：本机文件收进 repo 并换成软链 → 用 git diff 看本机和 repo 的差异
#
# 用法: DRY_RUN=1 bash ~/dotfiles/scripts/migrate.sh   # 只看会处理哪些 symlink
#       DOTFILES_BRANCH=<branch> bash ~/dotfiles/scripts/migrate.sh
set -euo pipefail

DOT="$HOME/dotfiles"
BRANCH="${DOTFILES_BRANCH:-main}"
TS=$(date +%Y%m%d-%H%M%S)
DRY_RUN="${DRY_RUN:-}"

[ -d "$DOT/.git" ] || { echo "没有 $DOT"; exit 1; }
command -v stow >/dev/null || { echo "请先安装 stow（brew install stow / apt install stow）"; exit 1; }
DOT_REAL="$(cd "$DOT" && pwd -P)"

# 1. 物化 symlink（从浅到深，先处理 ~/.config 这种整目录链接）
echo ">>> 查找 ~ 下指向 $DOT 的 symlink"
count=0
while IFS= read -r rel; do
  link="$HOME/$rel"
  [ -L "$link" ] || continue
  target="$(realpath "$link" 2>/dev/null)" || continue
  case "$target" in "$DOT_REAL"/home/*) continue ;; "$DOT_REAL"/*) ;; *) continue ;; esac
  count=$((count + 1))
  if [ -n "$DRY_RUN" ]; then echo "  would materialize ~/$rel"; continue; fi
  echo "  ~/$rel"
  tmp="$link.migrate-tmp.$$"
  # socket 之类的特殊文件复制不了（也不需要），只忽略这类错误
  if ! cp -a "$target" "$tmp" 2>"$tmp.err"; then
    if grep -v 'cannot create special file' "$tmp.err" | grep -q .; then cat "$tmp.err" >&2; rm -rf "$tmp" "$tmp.err"; exit 1; fi
    echo "    （跳过了 $(grep -c 'cannot create special file' "$tmp.err") 个 socket 等特殊文件）"
  fi
  rm -f "$tmp.err"
  rm "$link"
  mv "$tmp" "$link"
done < <(cd "$DOT" && find . -mindepth 1 \( -name .git -o -name home \) -prune -o -print | sed 's#^\./##' | awk -F/ '{print NF "\t" $0}' | sort -n | cut -f2-)
echo "    共 $count 个"
[ -n "$DRY_RUN" ] && exit 0

# 旧布局专用、新布局已不需要的文件（git 配置改到 ~/.config/git/）
for f in .gitconfig_global .gitignore_global .macos; do  # .macos 已换成 scripts/macos-defaults
  [ -f "$HOME/$f" ] && [ ! -L "$HOME/$f" ] && mv "$HOME/$f" "$HOME/$f.old-$TS" && echo "  ~/$f -> ~/$f.old-$TS"
done

# gcloud 配置目录从 ~/.gcloud 改回默认的 ~/.config/gcloud（不再设置 CLOUDSDK_CONFIG）。
# 已有的 ~/.config/gcloud 是没设环境变量的程序生成的副本，先备份；~/.gcloud 留个软链过渡，
# 让已经打开的终端（还带着旧的 CLOUDSDK_CONFIG）继续能用，确认后可删。
if [ -d "$HOME/.gcloud" ] && [ ! -L "$HOME/.gcloud" ]; then
  [ -e "$HOME/.config/gcloud" ] && mv "$HOME/.config/gcloud" "$HOME/.config/gcloud.old-$TS" \
    && echo "  ~/.config/gcloud -> ~/.config/gcloud.old-$TS"
  mv "$HOME/.gcloud" "$HOME/.config/gcloud" && ln -s .config/gcloud "$HOME/.gcloud"
  echo "  ~/.gcloud -> ~/.config/gcloud（~/.gcloud 留了过渡软链）"
fi

# 2. 切分支
cd "$DOT"
if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  echo ">>> 有未提交的改动，git stash（之后可 git stash show -p 查看）"
  git stash push -m "migrate-$TS"
fi
git fetch -q origin
# 本地分支可能和远程分叉（旧布局时期的本地提交）：先留个备份分支，再强制对齐远程
git branch -f "pre-migrate-$TS" HEAD
echo ">>> 原来的 HEAD 备份为分支 pre-migrate-$TS"
git checkout -q -B "$BRANCH" "origin/$BRANCH"
git branch -q --set-upstream-to="origin/$BRANCH" "$BRANCH"

# 3. 旧布局遗留（未跟踪的 app 状态/凭据副本，本机 ~ 里已有真实副本）
OLD="$HOME/dotfiles-old-layout-$TS"
for d in .config .claude .cursor .docker .mackup .gitconfig_global .gitignore_global; do
  if [ -e "$DOT/$d" ] && [ -z "$(git ls-files "$d" | head -1)" ]; then
    mkdir -p "$OLD"; mv "$DOT/$d" "$OLD/"
  fi
done
[ -d "$OLD" ] && echo ">>> 旧布局遗留已挪到 ${OLD}（确认无误后可删）"

# 4. 链接；本机已有的文件收进 repo，差异交给 git
# stow --adopt 只能收普通文件：本机上是 symlink 的（repo 里本身就是 symlink，如 fish 的 docker.fish），
# 指向相同就直接删掉，不同则挪到 .pre-stow-<时间>
while IFS= read -r rel; do
  t="$HOME/$rel"
  [ -L "$t" ] || continue
  case "$(realpath "$t" 2>/dev/null || true)" in "$DOT_REAL"/home/*) continue ;; esac
  if [ -L "home/$rel" ] && [ "$(readlink "$t")" = "$(readlink "home/$rel")" ]; then
    rm "$t"
  else
    mv "$t" "$t.pre-stow-$TS"; echo "  ~/$rel 是指向别处的 symlink，已挪到 ~/$rel.pre-stow-$TS"
  fi
done < <(git ls-files home | sed 's#^home/##')
echo ">>> stow --adopt"
stow --no-folding --adopt --dir="$DOT" --target="$HOME" home

cat <<MSG

迁移完成。现在 repo 里的改动就是「本机和 repo 的差异」：
  git -C ~/dotfiles diff --stat
  git -C ~/dotfiles diff <file>            # 逐个看
  git -C ~/dotfiles checkout -- <file>     # 用 repo 版本（丢掉本机差异）
  git -C ~/dotfiles commit …               # 或者把本机改动提交成共用
处理完再跑一次 ~/dotfiles/install.sh 装软件。
MSG
