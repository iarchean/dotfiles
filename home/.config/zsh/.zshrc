# ZSH Configuration
# Main config file at ~/.config/zsh/.zshrc

# Load shared environment
source "$HOME/.config/shell/common/env.sh"

# Load shared PATH
source "$HOME/.config/shell/common/path.sh"

# Load shared aliases
source "$HOME/.config/shell/common/aliases.sh"

# Load sensitive profile if exists (universal format)
[[ -f ~/.profile-sensitive ]] && source ~/.profile-sensitive
[[ -f ~/.aliases-sensitive ]] && source ~/.aliases-sensitive

# mise (runtime version manager)；starship 等工具由 mise 提供，所以先激活
command -v mise >/dev/null 2>&1 && eval "$(mise activate zsh)"

# Starship prompt
command -v starship >/dev/null 2>&1 && eval "$(starship init zsh)"

# OrbStack
source ~/.orbstack/shell/init.zsh 2>/dev/null || :

# Google Cloud SDK completion
[[ -f '/opt/homebrew/Caskroom/google-cloud-sdk/latest/google-cloud-sdk/completion.zsh.inc' ]] && source '/opt/homebrew/Caskroom/google-cloud-sdk/latest/google-cloud-sdk/completion.zsh.inc'

# History
HISTFILE="$HOME/.zsh_history"
HISTSIZE=10000
SAVEHIST=10000
setopt SHARE_HISTORY
setopt HIST_IGNORE_DUPS

# ---- 以下是各安装器要求加的片段，统一放这里（都有判断，没装就不生效）----
# otty shell integration（只在 Otty 里生效）
if [ -n "$OTTY_SHELL_INTEGRATION" ] && [ -r "$OTTY_SHELL_INTEGRATION/otty-integration.zsh" ]; then
  . "$OTTY_SHELL_INTEGRATION/otty-integration.zsh"
fi
# open-knowledge cli
[ -f "$HOME/.ok/env.sh" ] && . "$HOME/.ok/env.sh"
# OpenClaw completion
command -v openclaw >/dev/null 2>&1 && source <(openclaw completion --shell zsh)
