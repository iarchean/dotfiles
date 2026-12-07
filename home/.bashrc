# bash can't be relocated; hand off to ~/.config/bash. Skip non-interactive shells (scp, ssh host cmd).
case $- in *i*) ;; *) return ;; esac
[ -f "$HOME/.config/bash/.bashrc" ] && . "$HOME/.config/bash/.bashrc"
