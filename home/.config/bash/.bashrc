source "$HOME/.config/shell/common/env.sh"
source "$HOME/.config/shell/common/path.sh"
source "$HOME/.config/shell/common/aliases.sh"
[[ -f ~/.profile-sensitive ]] && source ~/.profile-sensitive
[[ -f ~/.aliases-sensitive ]] && source ~/.aliases-sensitive

# mise first: starship and other tools come from it
command -v mise >/dev/null 2>&1 && eval "$(mise activate bash)"
command -v starship >/dev/null 2>&1 && eval "$(starship init bash)"

# OrbStack
source ~/.orbstack/shell/init.bash 2>/dev/null || :

# Google Cloud SDK completion
[[ -f /opt/homebrew/share/google-cloud-sdk/completion.bash.inc ]] && source /opt/homebrew/share/google-cloud-sdk/completion.bash.inc

# History
HISTFILE="$HOME/.bash_history"
HISTSIZE=10000
HISTFILESIZE=10000
HISTCONTROL=ignoredups:erasedups
shopt -s histappend

# ---- installer snippets (no-ops when the tool is missing) ----
# open-knowledge cli
[ -f "$HOME/.ok/env.sh" ] && . "$HOME/.ok/env.sh"
