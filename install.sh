#!/bin/bash
# dotfiles 安装 / 更新。可重复运行（幂等）。
#
# 新机器:
#   bash -c "$(curl -fsSL https://archeanz.com/init)"     # 跳转到下面这个地址（cloudflare/init）
#   bash -c "$(curl -fsSL https://raw.githubusercontent.com/iarchean/dotfiles/main/install.sh)"
# 测试分支:
#   DOTFILES_BRANCH=<branch> bash -c "$(curl -fsSL https://raw.githubusercontent.com/iarchean/dotfiles/<branch>/install.sh)"
# 已有机器（拉取后新增了文件、或改了 Brewfile / mise 配置）:
#   ~/dotfiles/install.sh
#
# 做的事：装基础包（brew bundle / apt）→ stow 链接 home/ 到 ~ → mise install → 链接 iCloud 敏感配置（macOS）
# 以普通用户运行，需要时脚本自己调用 sudo。
set -euo pipefail

REPO="${DOTFILES_REPO:-https://github.com/iarchean/dotfiles.git}"
BRANCH="${DOTFILES_BRANCH:-main}"
DOT="$HOME/dotfiles"
OS="$(uname -s)"

info() { printf '\033[0;32m>>>\033[0m %s\n' "$*"; }
warn() { printf '\033[0;33mWARN:\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[0;31mERROR:\033[0m %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -ne 0 ] || die "不要用 root/sudo 运行，脚本会在需要时自己调用 sudo"
if [ -L "$HOME/.config" ] && [ "$(readlink "$HOME/.config")" = "dotfiles/.config" ]; then
  die "这台机器还是旧的 stow 布局（~/.config 整个链进 repo），请先运行 ~/dotfiles/scripts/migrate.sh"
fi

# ---------- 1. 基础工具 ----------
case "$OS" in
Darwin)
  if ! xcode-select -p >/dev/null 2>&1; then
    xcode-select --install || true
    die "请先在弹窗里装完 Xcode Command Line Tools，然后重新运行本脚本"
  fi
  if ! command -v brew >/dev/null 2>&1 && [ ! -x /opt/homebrew/bin/brew ] && [ ! -x /usr/local/bin/brew ]; then
    info "安装 Homebrew"
    sudo -v
    NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  fi
  for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do [ -x "$b" ] && eval "$("$b" shellenv)" && break; done
  command -v stow >/dev/null 2>&1 || { info "brew install stow"; brew install stow; }
  ;;
Linux)
  command -v apt-get >/dev/null 2>&1 || die "目前只支持 Debian/Ubuntu"
  PKGS="git curl unzip stow tmux zsh build-essential python3 fish"
  if grep -qi '^ID=ubuntu' /etc/os-release && ! apt-cache policy fish 2>/dev/null | grep -q fish-shell; then
    info "添加 fish 4 PPA"
    sudo apt-get update -qq
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq software-properties-common
    sudo add-apt-repository -y ppa:fish-shell/release-4
  fi
  info "apt install $PKGS"
  sudo apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq $PKGS
  ;;
*) die "不支持的系统: $OS" ;;
esac

# ---------- 2. 仓库 ----------
if [ ! -d "$DOT/.git" ]; then
  info "git clone $REPO ($BRANCH) -> $DOT"
  git clone --branch "$BRANCH" "$REPO" "$DOT"
fi
cd "$DOT"

# ---------- 3. 链接配置 ----------
# --no-folding: 只给 repo 里的每个文件建软链，目录都是本机真实目录，
# app 自己生成的状态/凭据不会跑进 repo。
info "stow home -> ~"
# 新装的 Ubuntu 自带 /etc/skel 的 .bashrc 等：和模板一样的直接挪开，让 repo 的版本接管
for f in .bashrc .zshenv; do
  if [ -f "$HOME/$f" ] && [ ! -L "$HOME/$f" ] && [ -f "/etc/skel/$f" ] && cmp -s "$HOME/$f" "/etc/skel/$f"; then
    mv "$HOME/$f" "$HOME/$f.skel"
  fi
done
if ! stow --no-folding --restow --dir="$DOT" --target="$HOME" home 2>/tmp/dotfiles-stow.$$; then
  cat /tmp/dotfiles-stow.$$ >&2; rm -f /tmp/dotfiles-stow.$$
  die "上面这些文件在 ~ 里已存在且不是软链。确认后二选一：
  删掉/挪走本机文件，重新运行本脚本；或
  stow --no-folding --adopt -d $DOT -t ~ home   # 把本机版本收进 repo，再用 git diff 看差异、git checkout 丢弃"
fi
rm -f /tmp/dotfiles-stow.$$

# ---------- 4. 软件 ----------
if [ "$OS" = Darwin ]; then
  # 第三方 tap 需要 ~/.config/homebrew/trust.json，brew 只在设置了 XDG_CONFIG_HOME 时才读那里
  info "brew bundle"
  XDG_CONFIG_HOME="$HOME/.config" brew bundle --file="$DOT/Brewfile" \
    || warn "brew bundle 有失败项（App Store 未登录、cask 下架等），稍后 'brew bundle --file ~/dotfiles/Brewfile'"
fi

export PATH="$HOME/.local/bin:$PATH"
if ! command -v mise >/dev/null 2>&1; then
  info "安装 mise"
  curl -fsSL https://mise.run | sh
fi
info "mise install"
mise install --yes || warn "mise install 有失败项，稍后手动 'mise install'"

# ---------- 5. iCloud 敏感配置（macOS） ----------
# .ssh .kube .aws .gitconfig .netrc … 不进公开 repo，放在 iCloud Drive 的 dotfiles-sensitive/，
# 把它的每个顶层条目软链到 ~。已存在的本机文件先备份。
if [ "$OS" = Darwin ]; then
  SRC_REL="Library/Mobile Documents/com~apple~CloudDocs/dotfiles-sensitive"
  if [ -d "$HOME/$SRC_REL" ]; then
    ts=$(date +%Y%m%d-%H%M%S)
    for src in "$HOME/$SRC_REL"/.[!.]* "$HOME/$SRC_REL"/*; do
      [ -e "$src" ] || continue
      name=$(basename "$src")
      # .zshrc/.bashrc 以前也放在这里，现在由 repo 提供（home/.zshenv、home/.bashrc）
      case "$name" in .DS_Store|.stowrc|.stow-local-ignore|Developer|*.icloud|.zshrc|.bashrc) continue ;; esac
      dst="$HOME/$name"
      [ -L "$dst" ] && [ "$(readlink "$dst")" = "$SRC_REL/$name" ] && continue
      if [ -e "$dst" ] || [ -L "$dst" ]; then
        info "~/$name 已存在，备份为 ~/$name.pre-icloud-$ts"
        mv "$dst" "$dst.pre-icloud-$ts"
      fi
      info "link ~/$name -> iCloud/dotfiles-sensitive/$name"
      ln -s "$SRC_REL/$name" "$dst"
    done
  else
    warn "iCloud 里还没有 dotfiles-sensitive/（未登录或未同步完），同步后重新运行本脚本"
  fi
fi

# ---------- 完成 ----------
FISH="$(command -v fish || true)"
echo
info "完成。可选步骤："
[ -n "$FISH" ] && [ "${SHELL:-}" != "$FISH" ] && \
  echo "  默认 shell 改 fish:   grep -qx $FISH /etc/shells || echo $FISH | sudo tee -a /etc/shells; chsh -s $FISH"
if [ "$OS" = Darwin ]; then
  echo "  恢复 app/系统偏好:    mackup restore && killall cfprefsd   # 然后立刻注销重新登录（系统快捷键、全局偏好才会生效）"
  echo "  macOS 系统偏好:       $DOT/scripts/macos-defaults check / apply   （清单: macos/defaults.txt）"
  echo "  没有 cask 的 app:     见 $DOT/README.md「Manual installs」"
fi
git config user.email >/dev/null 2>&1 || \
  echo "  git 身份:             git config --global user.name '…'; git config --global user.email '…'"
