# Common environment variables for all shells
# This file is sourced by bash, zsh, and fish (via wrapper)

# XDG Base Directory
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_CACHE_HOME="$HOME/.cache"

# Editor
export EDITOR="nvim"

# Task
export TASK_X_REMOTE_TASKFILES=1

# Google Cloud SDK: 用默认的 ~/.config/gcloud（凭据也在那里，不进 repo）

# Golang
export GOROOT="$(go env GOROOT 2>/dev/null)"

# Gcode
export GCODE_HOME="$HOME/gcode"

# Claude
export CLAUDE_CODE_NO_FLICKER=1