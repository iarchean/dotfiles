#!/bin/bash
# Bootstrap or update a machine. Safe to re-run.
#
#   bash -c "$(curl -fsSL https://archeanz.com/init)"   # new machine
#   ~/dotfiles/install.sh                               # after pulling changes
#
# DOTFILES_BRANCH / DOTFILES_REPO override what gets cloned.
set -euo pipefail

REPO="${DOTFILES_REPO:-https://github.com/iarchean/dotfiles.git}"
BRANCH="${DOTFILES_BRANCH:-main}"
DOT="$HOME/dotfiles"
OS="$(uname -s)"

info() { printf '\033[0;32m>>>\033[0m %s\n' "$*"; }
warn() { printf '\033[0;33mWARN:\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[0;31mERROR:\033[0m %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -ne 0 ] || die "run as a normal user; the script calls sudo when needed"

# ---------- base tools ----------
case "$OS" in
Darwin)
  if ! xcode-select -p >/dev/null 2>&1; then
    xcode-select --install || true
    die "finish installing the Xcode Command Line Tools, then run this again"
  fi
  if ! command -v brew >/dev/null 2>&1 && [ ! -x /opt/homebrew/bin/brew ] && [ ! -x /usr/local/bin/brew ]; then
    info "installing Homebrew"
    sudo -v
    NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  fi
  for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do [ -x "$b" ] && eval "$("$b" shellenv)" && break; done
  command -v stow >/dev/null 2>&1 || { info "brew install stow"; brew install stow; }
  ;;
Linux)
  command -v apt-get >/dev/null 2>&1 || die "only Debian/Ubuntu are supported"
  PKGS="git curl unzip stow tmux zsh build-essential python3 fish"
  if grep -qi '^ID=ubuntu' /etc/os-release && ! apt-cache policy fish 2>/dev/null | grep -q fish-shell; then
    info "adding the fish 4 PPA"
    sudo apt-get update -qq
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq software-properties-common
    sudo add-apt-repository -y ppa:fish-shell/release-4
  fi
  info "apt install $PKGS"
  sudo apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq $PKGS
  ;;
*) die "unsupported OS: $OS" ;;
esac

# ---------- repo ----------
if [ ! -d "$DOT/.git" ]; then
  info "git clone $REPO ($BRANCH) -> $DOT"
  git clone --branch "$BRANCH" "$REPO" "$DOT"
fi
cd "$DOT"

# ---------- link ----------
# --no-folding links individual files, so whatever apps write next to their config stays out of the repo.
info "stow home -> ~"
# A fresh Ubuntu ships skeleton dotfiles; move them aside if untouched.
for f in .bashrc .zshenv; do
  if [ -f "$HOME/$f" ] && [ ! -L "$HOME/$f" ] && [ -f "/etc/skel/$f" ] && cmp -s "$HOME/$f" "/etc/skel/$f"; then
    mv "$HOME/$f" "$HOME/$f.skel"
  fi
done
if ! stow --no-folding --restow --dir="$DOT" --target="$HOME" home 2>/tmp/dotfiles-stow.$$; then
  cat /tmp/dotfiles-stow.$$ >&2; rm -f /tmp/dotfiles-stow.$$
  die "the files above already exist in ~ and aren't links. Either move them away and re-run, or
  stow --no-folding --adopt -d $DOT -t ~ home   # take the local versions, then review with git diff"
fi
rm -f /tmp/dotfiles-stow.$$

# ---------- packages ----------
if [ "$OS" = Darwin ]; then
  # Third-party taps need ~/.config/homebrew/trust.json, which brew only reads with XDG_CONFIG_HOME set.
  info "brew bundle"
  XDG_CONFIG_HOME="$HOME/.config" brew bundle --file="$DOT/Brewfile" \
    || warn "brew bundle had failures (App Store sign-in, removed casks, ...); re-run: brew bundle --file ~/dotfiles/Brewfile"
fi

export PATH="$HOME/.local/bin:$PATH"
if ! command -v mise >/dev/null 2>&1; then
  info "installing mise"
  curl -fsSL https://mise.run | sh
fi
info "mise install"
mise install --yes || warn "mise install had failures; re-run: mise install"

# ---------- secrets (macOS) ----------
# Everything in iCloud Drive dotfiles-sensitive/ (.ssh, .kube, .aws, .gitconfig, ...) is linked into ~.
if [ "$OS" = Darwin ]; then
  ICLOUD="$HOME/Library/Mobile Documents/com~apple~CloudDocs"
  # Keep Downloaded (what Finder sets), so links and mackup never hit an evicted placeholder.
  for d in dotfiles-sensitive Mackup; do
    [ -d "$ICLOUD/$d" ] || continue
    xattr -w 'com.apple.fileprovider.pinned#PX' 1 "$ICLOUD/$d"
    brctl download "$ICLOUD/$d" >/dev/null 2>&1 || true
  done
  SRC_REL="Library/Mobile Documents/com~apple~CloudDocs/dotfiles-sensitive"
  if [ -d "$HOME/$SRC_REL" ]; then
    ts=$(date +%Y%m%d-%H%M%S)
    for src in "$HOME/$SRC_REL"/.[!.]* "$HOME/$SRC_REL"/*; do
      [ -e "$src" ] || continue
      name=$(basename "$src")
      case "$name" in .DS_Store|.stowrc|.stow-local-ignore|Developer|*.icloud|.zshrc|.bashrc) continue ;; esac
      dst="$HOME/$name"
      [ -L "$dst" ] && [ "$(readlink "$dst")" = "$SRC_REL/$name" ] && continue
      if [ -e "$dst" ] || [ -L "$dst" ]; then
        info "~/$name exists, moving it to ~/$name.pre-icloud-$ts"
        mv "$dst" "$dst.pre-icloud-$ts"
      fi
      info "link ~/$name -> iCloud/dotfiles-sensitive/$name"
      ln -s "$SRC_REL/$name" "$dst"
    done
  else
    warn "iCloud dotfiles-sensitive/ isn't there yet (not signed in or still syncing); re-run once it is"
  fi
fi

# ---------- done ----------
FISH="$(command -v fish || true)"
echo
info "done. Optional next steps:"
[ -n "$FISH" ] && [ "${SHELL:-}" != "$FISH" ] && \
  echo "  fish as login shell:  grep -qx $FISH /etc/shells || echo $FISH | sudo tee -a /etc/shells; chsh -s $FISH"
if [ "$OS" = Darwin ]; then
  echo "  app/system prefs:     mackup restore && killall cfprefsd   # then log out and back in"
  echo "  macOS defaults:       $DOT/scripts/macos-defaults check | apply"
  echo "  apps without a cask:  see $DOT/README.md"
fi
git config user.email >/dev/null 2>&1 || \
  echo "  git identity:         git config --global user.name '...'; git config --global user.email '...'"
