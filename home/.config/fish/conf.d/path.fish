# PATH: only directories that exist. -g keeps it out of universal variables, which are per machine.
for b in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew
    if test -x $b
        $b shellenv fish | source
        break
    end
end

for p in \
        /opt/homebrew/opt/coreutils/libexec/gnubin \
        ~/.local/bin \
        ~/dotfiles/bin \
        ~/go/bin \
        ~/.cargo/bin \
        ~/.bun/bin \
        ~/.strix/bin \
        /Applications/Ghostty.app/Contents/MacOS
    test -d $p; and fish_add_path -g $p
end
