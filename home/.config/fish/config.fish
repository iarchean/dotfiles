if status is-interactive
    # Commands to run in interactive sessions can go here
end

# set fish the default shell
# sudo bash -c 'echo $(which fish) >> /etc/shells'
# chsh -s $(which fish)

source ~/.config/fish/functions/kubernetes.fish
source ~/.config/fish/functions/tmux.fish
source ~/.config/fish/functions/gcp.fish

# # vscode
# string match -q "$TERM_PROGRAM" "vscode"
# and . (code --locate-shell-integration-path fish)

# thefuck
# eval (thefuck --alias | tr '\n' ';')

# sensitive profile (using bass to source bash format)
if test -f ~/.profile-sensitive
    bass source ~/.profile-sensitive
end

# common env (using bass to source bash format)
if test -f ~/.config/shell/common/env.sh
    bass source ~/.config/shell/common/env.sh
end

# common aliases (using bass to source bash format)
if test -f ~/.config/shell/common/aliases.sh
    bass source ~/.config/shell/common/aliases.sh
end

# sensitive aliases (same syntax works for fish)
if test -f ~/.aliases-sensitive
    source ~/.aliases-sensitive
end

# task
set -x TASK_X_REMOTE_TASKFILES 1

# XDG_CONFIG_HOME
set -x XDG_CONFIG_HOME "$HOME/.config"

# XDG_CACHE_HOME
set -x XDG_CACHE_HOME "$HOME/.cache"

# User bin
fish_add_path -g $HOME/.local/bin

# mise
if command -q mise
    mise activate fish | source
end

# starship prompt (depends on tools on PATH, e.g. when starship lives in mise)
if command -q starship
    starship init fish | source
    # enable_transience
end

# google cloud sdk
set -x CLOUDSDK_CONFIG "$HOME/.gcloud"
set -x GOOGLE_APPLICATION_CREDENTIALS "$CLOUDSDK_CONFIG/application_default_credentials.json"
if test (uname) = Darwin
    # 跳过 GCE metadata 探测：Mac 不是 GCE，该检测的 DNS 解析在网络切换时会挂死约 120s
    # （gcloud 的 gce_metadata_check_timeout_sec 管不住 getaddrinfo，故只能整体禁用）
    set -x CLOUDSDK_CORE_CHECK_GCE_METADATA false
    test -d /opt/homebrew/share/google-cloud-sdk/bin; and fish_add_path -g /opt/homebrew/share/google-cloud-sdk/bin
end

# string match -q "$TERM_PROGRAM" "kiro" and . (kiro --locate-shell-integration-path fish)

# Added by OrbStack: command-line tools and integration
# This won't be added again if you remove it.
source ~/.orbstack/shell/init2.fish 2>/dev/null || :
# OrbStack 自带的 docker/kubectl/orbctl 补全（以前用 completions/docker.fish 软链过去）
set -l orb_comp /Applications/OrbStack.app/Contents/Resources/completions/fish
test -d $orb_comp; and set -ga fish_complete_path $orb_comp

# >>> otty shell integration >>>
# Added by Otty — toggle in Settings > Shell > Shell Integration.
# Inert unless launched by Otty (it sets $OTTY_SHELL_INTEGRATION).
if test -n "$OTTY_SHELL_INTEGRATION" -a -r "$OTTY_SHELL_INTEGRATION/otty-integration.fish"
    source "$OTTY_SHELL_INTEGRATION/otty-integration.fish"
end
# <<< otty shell integration <<<
