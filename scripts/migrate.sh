#!/bin/bash
# Move a machine from the old layout (whole directories like ~/.config linked into ~/dotfiles)
# to the per-file stow layout under home/. Nothing is deleted:
#   1. links from ~ into ~/dotfiles are replaced with real copies
#   2. local changes are stashed, the old HEAD is kept as branch pre-migrate-<ts>,
#      and the branch is reset to origin/<branch>
#   3. untracked old-layout leftovers in ~/dotfiles move to ~/dotfiles-old-layout-<ts>
#   4. stow --adopt, so `git diff` shows how this machine differs from the repo
#
#   DRY_RUN=1 bash ~/dotfiles/scripts/migrate.sh   # list the links it would replace
#   DOTFILES_BRANCH=<branch> bash ~/dotfiles/scripts/migrate.sh
set -euo pipefail

DOT="$HOME/dotfiles"
BRANCH="${DOTFILES_BRANCH:-main}"
TS=$(date +%Y%m%d-%H%M%S)
DRY_RUN="${DRY_RUN:-}"

[ -d "$DOT/.git" ] || { echo "no repo at $DOT"; exit 1; }
command -v stow >/dev/null || { echo "install stow first (brew install stow / apt install stow)"; exit 1; }
DOT_REAL="$(cd "$DOT" && pwd -P)"

# 1. replace links with copies, shallowest first
echo ">>> links from ~ into $DOT"
count=0
while IFS= read -r rel; do
  link="$HOME/$rel"
  [ -L "$link" ] || continue
  target="$(realpath "$link" 2>/dev/null)" || continue
  case "$target" in "$DOT_REAL"/home/*) continue ;; "$DOT_REAL"/*) ;; *) continue ;; esac
  count=$((count + 1))
  if [ -n "$DRY_RUN" ]; then echo "  would copy ~/$rel"; continue; fi
  echo "  ~/$rel"
  tmp="$link.migrate-tmp.$$"
  # sockets can't be copied (and don't need to be); any other error aborts
  if ! cp -a "$target" "$tmp" 2>"$tmp.err"; then
    if grep -v 'cannot create special file' "$tmp.err" | grep -q .; then cat "$tmp.err" >&2; rm -rf "$tmp" "$tmp.err"; exit 1; fi
    echo "    (skipped $(grep -c 'cannot create special file' "$tmp.err") sockets)"
  fi
  rm -f "$tmp.err"
  rm "$link"
  mv "$tmp" "$link"
done < <(cd "$DOT" && find . -mindepth 1 \( -name .git -o -name home \) -prune -o -print | sed 's#^\./##' | awk -F/ '{print NF "\t" $0}' | sort -n | cut -f2-)
echo "    $count total"
[ -n "$DRY_RUN" ] && exit 0

# files the new layout replaces (git config lives in ~/.config/git/, .macos became scripts/macos-defaults)
for f in .gitconfig_global .gitignore_global .macos; do
  [ -f "$HOME/$f" ] && [ ! -L "$HOME/$f" ] && mv "$HOME/$f" "$HOME/$f.old-$TS" && echo "  ~/$f -> ~/$f.old-$TS"
done

# gcloud moves from ~/.gcloud (CLOUDSDK_CONFIG) to its default ~/.config/gcloud. Any existing
# ~/.config/gcloud is a stale copy. ~/.gcloud stays as a link for shells that still have the old variable.
if [ -d "$HOME/.gcloud" ] && [ ! -L "$HOME/.gcloud" ]; then
  [ -e "$HOME/.config/gcloud" ] && mv "$HOME/.config/gcloud" "$HOME/.config/gcloud.old-$TS" \
    && echo "  ~/.config/gcloud -> ~/.config/gcloud.old-$TS"
  mv "$HOME/.gcloud" "$HOME/.config/gcloud" && ln -s .config/gcloud "$HOME/.gcloud"
  echo "  ~/.gcloud -> ~/.config/gcloud (~/.gcloud left as a link)"
fi

# 2. branch
cd "$DOT"
if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  echo ">>> stashing local changes (git stash show -p)"
  git stash push -m "migrate-$TS"
fi
git fetch -q origin
git branch -f "pre-migrate-$TS" HEAD
echo ">>> old HEAD kept as branch pre-migrate-$TS"
git checkout -q -B "$BRANCH" "origin/$BRANCH"
git branch -q --set-upstream-to="origin/$BRANCH" "$BRANCH"

# 3. untracked old-layout leftovers (app state and credentials; ~ already has copies)
OLD="$HOME/dotfiles-old-layout-$TS"
for d in .config .claude .cursor .docker .mackup .gitconfig_global .gitignore_global; do
  if [ -e "$DOT/$d" ] && [ -z "$(git ls-files "$d" | head -1)" ]; then
    mkdir -p "$OLD"; mv "$DOT/$d" "$OLD/"
  fi
done
[ -d "$OLD" ] && echo ">>> old-layout leftovers moved to $OLD (delete once checked)"

# 4. link. stow --adopt only takes regular files, so links in the way are removed if they match
#    the repo's link, otherwise moved to .pre-stow-<ts>.
while IFS= read -r rel; do
  t="$HOME/$rel"
  [ -L "$t" ] || continue
  case "$(realpath "$t" 2>/dev/null || true)" in "$DOT_REAL"/home/*) continue ;; esac
  if [ -L "home/$rel" ] && [ "$(readlink "$t")" = "$(readlink "home/$rel")" ]; then
    rm "$t"
  else
    mv "$t" "$t.pre-stow-$TS"; echo "  ~/$rel was a link elsewhere, moved to ~/$rel.pre-stow-$TS"
  fi
done < <(git ls-files home | sed 's#^home/##')
echo ">>> stow --adopt"
stow --no-folding --adopt --dir="$DOT" --target="$HOME" home

cat <<MSG

Done. Uncommitted changes in the repo are now this machine's differences:
  git -C ~/dotfiles diff                   # review
  git -C ~/dotfiles checkout -- <file>     # take the repo version
  git -C ~/dotfiles commit ...             # or share the local version
Then run ~/dotfiles/install.sh.
MSG
