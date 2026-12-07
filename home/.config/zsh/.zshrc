source "$HOME/.config/shell/common/env.sh"
source "$HOME/.config/shell/common/path.sh"
source "$HOME/.config/shell/common/aliases.sh"
[[ -f ~/.profile-sensitive ]] && source ~/.profile-sensitive
[[ -f ~/.aliases-sensitive ]] && source ~/.aliases-sensitive

# mise first: starship and other tools come from it
command -v mise >/dev/null 2>&1 && eval "$(mise activate zsh)"
command -v starship >/dev/null 2>&1 && eval "$(starship init zsh)"

# OrbStack
source ~/.orbstack/shell/init.zsh 2>/dev/null || :

# Google Cloud SDK completion
[[ -f /opt/homebrew/share/google-cloud-sdk/completion.zsh.inc ]] && source /opt/homebrew/share/google-cloud-sdk/completion.zsh.inc

# History
HISTFILE="$HOME/.zsh_history"
HISTSIZE=10000
SAVEHIST=10000
setopt SHARE_HISTORY
setopt HIST_IGNORE_DUPS

# ---- installer snippets (no-ops when the tool is missing) ----
# open-knowledge cli
[ -f "$HOME/.ok/env.sh" ] && . "$HOME/.ok/env.sh"
# OpenClaw completion
command -v openclaw >/dev/null 2>&1 && source <(openclaw completion --shell zsh)
