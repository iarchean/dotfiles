# PATH（fish）。只加存在的目录，用 -g 不写 universal 变量，避免机器之间互相污染。

# Homebrew
for b in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew
    if test -x $b
        $b shellenv fish | source
        break
    end
end

for p in \
        /opt/homebrew/opt/coreutils/libexec/gnubin \
        ~/.local/bin \
        ~/go/bin \
        ~/.cargo/bin \
        ~/.bun/bin \
        ~/.strix/bin \
        /Applications/Ghostty.app/Contents/MacOS
    test -d $p; and fish_add_path -g $p
end
