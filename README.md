# dotfiles

Managed with [chezmoi](https://chezmoi.io). Machines: macOS (M4, M2) and Linux (devtoy, Ubuntu).

## New machine

```bash
sh -c "$(curl -fsSL https://raw.githubusercontent.com/iarchean/dotfiles/main/install.sh)"
```

The script installs the prerequisites (CLT + Homebrew on macOS; git/curl on Linux), installs chezmoi,
clones this repo to `~/dotfiles` and runs `chezmoi init --apply`, which:

1. installs packages: `brew bundle` (macOS) / apt base packages + fish 4 (Linux)
2. puts the dotfiles in place (plain files as symlinks into `~/dotfiles`, templates as copies)
3. runs `mise install`

You are asked once for your git name/email (stored locally in `~/.config/chezmoi/chezmoi.toml`).

Optional afterwards: `chsh -s $(which fish)`, `bash ~/dotfiles/.macos`.

## Existing stow-based machine

```bash
cd ~/dotfiles && git fetch && git checkout <branch>   # to get the script
DRY_RUN=1 bash scripts/migrate-from-stow.sh            # preview
bash scripts/migrate-from-stow.sh                      # materialize symlinks, back up old repo, chezmoi init
chezmoi diff && chezmoi apply -v
```

## Daily use

| Task | Command |
|---|---|
| Edit a shared (symlinked) config | just edit it, then commit in `~/dotfiles` |
| Edit a template | `chezmoi edit --apply <file>` |
| Pull & apply on another machine | `chezmoi update` |
| What differs locally | `chezmoi status` / `chezmoi diff` |
| Start managing a new file | `chezmoi add <file>` |
| New config dirs not yet managed | `chezmoi unmanaged ~/.config` |

## Layout

```
.chezmoiroot              -> home/ is the chezmoi source root
home/
  .chezmoi.toml.tmpl      per-machine data (name/email), symlink mode
  .chezmoiignore          macOS-only paths skipped on Linux
  .chezmoiexternal.toml   ghostty-shaders (was a submodule)
  .chezmoiscripts/        brew bundle / apt / mise install (re-run when their inputs change)
  .chezmoitemplates/      shared JSON for merged files, deepmerge + json-merge.py helpers
  dot_config/ dot_claude/ ...
Brewfile                  macOS packages
install.sh                bootstrap for a new machine
scripts/                  migrate-from-stow.sh, mise npm postinstall fix, raycast extension
.macos                    macOS defaults (run manually)
```

### Per-machine differences

In order of preference:

1. **Condition on what exists**, not on hostname: `test -d ~/.strix/bin; and fish_add_path -g ...`,
   `{{ if stat "~/.claude/JIRA.md" }}`.
2. **App-native includes / local files**: e.g. `~/.config/mise/config.local.toml` (see the `.example`).
3. **Templates** (`*.tmpl`) using `.chezmoi.os` / data from `.chezmoi.toml.tmpl`.

### Files that apps rewrite

`~/.claude/settings.json`, `~/.config/opencode/opencode.json` and `~/.docker/config.json` are `modify_` scripts:
only the keys in `home/.chezmoitemplates/` are merged in (objects merged, arrays unioned), everything the
app itself writes (permission allow-lists, plugins, MCP servers, auth) stays local. Note that removing an
array item from the managed JSON does not remove it from machines that already have it.
