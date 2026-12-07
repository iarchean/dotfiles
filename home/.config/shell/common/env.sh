# Shared environment for bash, zsh and fish (via bass).

# XDG Base Directory
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_CACHE_HOME="$HOME/.cache"

# brew bundle add / remove / cleanup / check use this without --file
export HOMEBREW_BUNDLE_FILE="$HOME/dotfiles/Brewfile"

# Editor
export EDITOR="nvim"

# Task
export TASK_X_REMOTE_TASKFILES=1

# Claude
export CLAUDE_CODE_NO_FLICKER=1
