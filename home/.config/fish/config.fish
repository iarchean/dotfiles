if status is-interactive
    # Commands to run in interactive sessions can go here
end

# set fish the default shell
# sudo bash -c 'echo $(which fish) >> /etc/shells'
# chsh -s $(which fish)

source ~/.config/fish/functions/kubernetes.fish
source ~/.config/fish/functions/tmux.fish
source ~/.config/fish/functions/gcp.fish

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
# 用默认的 ~/.config/gcloud（凭据也在那里，不进 repo）
if test (uname) = Darwin
    # 跳过 GCE metadata 探测：Mac 不是 GCE，该检测的 DNS 解析在网络切换时会挂死约 120s
    # （gcloud 的 gce_metadata_check_timeout_sec 管不住 getaddrinfo，故只能整体禁用）
    set -x CLOUDSDK_CORE_CHECK_GCE_METADATA false
    test -d /opt/homebrew/share/google-cloud-sdk/bin; and fish_add_path -g /opt/homebrew/share/google-cloud-sdk/bin
end

# Added by OrbStack: command-line tools and integration
# This won't be added again if you remove it.
source ~/.orbstack/shell/init2.fish 2>/dev/null || :
# OrbStack 自带的 docker/kubectl/orbctl 补全（以前用 completions/docker.fish 软链过去）
set -l orb_comp /Applications/OrbStack.app/Contents/Resources/completions/fish
test -d $orb_comp; and set -ga fish_complete_path $orb_comp

