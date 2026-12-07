#!/bin/sh
# 新机器一键安装：
#   sh -c "$(curl -fsSL https://raw.githubusercontent.com/iarchean/dotfiles/main/install.sh)"
# 测试分支：
#   DOTFILES_BRANCH=refactor/chezmoi sh -c "$(curl -fsSL https://raw.githubusercontent.com/iarchean/dotfiles/refactor/chezmoi/install.sh)"
#
# 以普通用户运行（需要 sudo 权限），不要用 sudo 执行本脚本。
set -eu

REPO="${DOTFILES_REPO:-https://github.com/iarchean/dotfiles.git}"
BRANCH="${DOTFILES_BRANCH:-main}"
SRC="$HOME/dotfiles"

info() { printf '\033[0;32m>>>\033[0m %s\n' "$*"; }
die()  { printf '\033[0;31mERROR:\033[0m %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -ne 0 ] || die "不要用 root/sudo 运行，脚本会在需要时自己调用 sudo"

if [ -d "$SRC/.git" ] && [ ! -f "$SRC/.chezmoiroot" ]; then
  die "$SRC 是旧的 stow 版仓库，请先运行 scripts/migrate-from-stow.sh"
fi

case "$(uname -s)" in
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
  for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    [ -x "$b" ] && eval "$("$b" shellenv)" && break
  done
  command -v chezmoi >/dev/null 2>&1 || { info "安装 chezmoi"; brew install chezmoi; }
  ;;
Linux)
  if ! command -v git >/dev/null 2>&1 || ! command -v curl >/dev/null 2>&1; then
    info "安装 git curl"
    sudo apt-get update -qq && sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq git curl
  fi
  export PATH="$HOME/.local/bin:$PATH"
  if ! command -v chezmoi >/dev/null 2>&1; then
    info "安装 chezmoi 到 ~/.local/bin"
    sh -c "$(curl -fsSL https://get.chezmoi.io)" -- -b "$HOME/.local/bin"
  fi
  ;;
*) die "不支持的系统: $(uname -s)" ;;
esac

info "chezmoi init --apply ($REPO @ $BRANCH)"
# 非交互时可预先回答提示（key 是提示文本），例如
# DOTFILES_PROMPT="Git user.name=Me,Git user.email=me@example.com"
chezmoi init --apply --source "$SRC" --branch "$BRANCH" ${DOTFILES_PROMPT:+--promptString "$DOTFILES_PROMPT"} "$REPO"

FISH="$(command -v fish || true)"
cat <<EOF

完成。后续可选步骤：
  - 默认 shell 改成 fish:  ${FISH:+grep -qx $FISH /etc/shells || echo $FISH | sudo tee -a /etc/shells; chsh -s $FISH}
EOF
if [ "$(uname -s)" = Darwin ]; then
cat <<EOF
  - iCloud Drive 同步完后:  chezmoi apply        # 链接 iCloud/dotfiles-sensitive（.ssh .kube .gitconfig …）
                           mackup restore       # 恢复 app 偏好（mackup.cfg 里列的那些）
  - App Store 登录后:       brew bundle --file=$SRC/Brewfile   # 补装 mas 应用
  - 没有 cask 的 app:       见 $SRC/README.md「Manual installs」（Rex 等）
  - macOS 系统偏好:         bash $SRC/.macos
EOF
fi
cat <<EOF
  - 日常:                  chezmoi update（拉取并应用） / chezmoi diff / chezmoi status
EOF
