# PATH for bash/zsh; only directories that exist.
for b in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
  [ -x "$b" ] && eval "$("$b" shellenv)" && break
done

for p in \
    /Applications/Ghostty.app/Contents/MacOS \
    "$HOME/.strix/bin" \
    "$HOME/.bun/bin" \
    "$HOME/.cargo/bin" \
    "$HOME/go/bin" \
    "$HOME/.local/bin" \
    "$HOME/dotfiles/bin" \
    /opt/homebrew/opt/coreutils/libexec/gnubin \
    /opt/homebrew/share/google-cloud-sdk/bin; do
  [ -d "$p" ] && case ":$PATH:" in *":$p:"*) ;; *) PATH="$p:$PATH" ;; esac
done
export PATH
