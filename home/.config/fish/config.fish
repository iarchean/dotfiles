source ~/.config/fish/functions/kubernetes.fish
source ~/.config/fish/functions/tmux.fish
source ~/.config/fish/functions/gcp.fish

# bash-format files go through bass
test -f ~/.profile-sensitive; and bass source ~/.profile-sensitive
test -f ~/.config/shell/common/env.sh; and bass source ~/.config/shell/common/env.sh
test -f ~/.config/shell/common/aliases.sh; and bass source ~/.config/shell/common/aliases.sh
test -f ~/.aliases-sensitive; and source ~/.aliases-sensitive

# mise first: starship and other tools come from it
command -q mise; and mise activate fish | source
command -q starship; and starship init fish | source

if test (uname) = Darwin
    # Skip gcloud's GCE metadata probe: its DNS lookup can hang ~120s after a network change,
    # and gce_metadata_check_timeout_sec doesn't cover getaddrinfo.
    set -x CLOUDSDK_CORE_CHECK_GCE_METADATA false
    test -d /opt/homebrew/share/google-cloud-sdk/bin; and fish_add_path -g /opt/homebrew/share/google-cloud-sdk/bin
end

# OrbStack: tools and docker/kubectl/orbctl completions
source ~/.orbstack/shell/init2.fish 2>/dev/null || :
set -l orb_comp /Applications/OrbStack.app/Contents/Resources/completions/fish
test -d $orb_comp; and set -ga fish_complete_path $orb_comp

# >>> magpie agy >>>
function agy
    if test -x '/Applications/magpie.app/Contents/MacOS/magpie'
        '/Applications/magpie.app/Contents/MacOS/magpie' agy run $argv
    else
        command agy $argv
    end
end
# <<< magpie agy <<<
