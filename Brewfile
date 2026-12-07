# macOS 软件清单（chezmoi apply 时 Brewfile 有变化就自动 `brew bundle`）
#
# 分工：
#   - 命令行工具优先放 mise（~/.config/mise/config.toml），跨 macOS/Linux 一致；
#     这里只留 mise 里没有 / 不支持 macOS / 属于系统底座的 formula
#   - 图形应用用 cask；带 auto_updates 的 app 由自己更新，`brew upgrade` 默认跳过它们
#   - AI agent 命令行不自动安装，需要时手动装
#   - 没有 cask 的 app 见 README「Manual installs」

tap "darrylmorley/whatcable"
tap "k06a/tap"
tap "rgcr/formulae"
tap "sozercan/repo"

# ---- 底座 / 引导 ----
brew "chezmoi"
brew "mackup"
brew "mas"
brew "mise"
brew "fish"
brew "tmux"

# ---- GNU 工具链 ----
brew "coreutils"
brew "gawk"
brew "gcc"
brew "gnu-getopt"
brew "gnu-indent"
brew "gnu-sed"
brew "gnu-tar"

# ---- 命令行（mise 无 macOS 版本或依赖系统库）----
brew "btop"            # mise 的 btop 只有 Linux 构建
brew "ffmpeg"
brew "fortio"
brew "httpie"
brew "ipcalc"
brew "mole"
brew "snitch"
brew "tree"
brew "wget"
brew "woff2"
brew "k06a/tap/macpow"
brew "rgcr/formulae/m-cli"

# ---- 字体 ----
cask "font-fira-code"
cask "font-geist"
cask "font-maple-mono"
cask "font-maple-mono-cn"
cask "font-maple-mono-nf"
cask "font-maple-mono-nf-cn"
cask "font-monaspace"

# ---- 终端 / 编辑器 / 开发 ----
cask "android-platform-tools"
cask "bruno"
cask "conductor"
cask "datagrip"
cask "dbx"
cask "gcloud-cli"
cask "ghostty"
cask "kitty"
cask "markedit"
cask "openinterminal"
cask "orbstack"
cask "tablepro"
cask "utm"
cask "virtualbuddy"
cask "visual-studio-code"
cask "yaak"
cask "zed"

# ---- AI ----
cask "claude"
cask "droid"
cask "grok-build-app"   # 原 cursor cask 已改名为 grok-build-app
cask "magpie"

# ---- 浏览器 ----
cask "google-chrome"
cask "thebrowsercompany-dia"

# ---- 系统工具 ----
cask "altserver"
cask "betterdisplay"
cask "cloudflare-warp"
cask "itsycal"
cask "karabiner-elements"
cask "keka"
cask "maczip"
cask "raycast"
cask "setapp"
cask "snapzy"
cask "surge"
cask "tailscale-app"
cask "uuremote"
cask "wetype"
cask "darrylmorley/whatcable/whatcable"

# ---- 日常 / 媒体 / 其他 ----
cask "iina"
# iina+ 未过 macOS 公证，Homebrew cask 2026-09-01 disable；
# 保留本机 app 走 Sparkle 自更新，新机器从 github.com/xjbeta/iina-plus/releases 手动装
cask "notion"
cask "prismlauncher"
cask "slack"
cask "wechat"
cask "sozercan/repo/kaset"

# ---- App Store（需先在 App Store 登录；失败不影响其他步骤）----
mas "Bob", id: 1630034110
mas "Dropover", id: 1355679052
mas "Infuse", id: 1136220934
mas "Things", id: 904280696
mas "VidHub", id: 1659622164
# Xcode 体积十几 GB，需要时手动: mas install 497799835

vscode "anthropic.claude-code"
vscode "wiidede.liquid-ray"
