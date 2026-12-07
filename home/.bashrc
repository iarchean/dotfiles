# bash 不支持把配置放到 ~/.config，这里只转到 ~/.config/bash/.bashrc
case $- in *i*) ;; *) return ;; esac   # 非交互（scp、ssh 命令）不加载
[ -f "$HOME/.config/bash/.bashrc" ] && . "$HOME/.config/bash/.bashrc"
