# dotfiles

Machines: macOS (M4, M2) and Linux (devtoy, Ubuntu). `home/` mirrors `~` and is linked file-by-file with
[GNU stow](https://www.gnu.org/software/stow/) (`--no-folding`), so app state and credentials that apps write
next to their config stay on the machine and never end up in this repo.

## New machine

macOS: sign in to iCloud and the App Store first.

```bash
bash -c "$(curl -fsSL https://archeanz.com/init)"
```

`archeanz.com/init` is a Cloudflare Worker (`cloudflare/init/`) that redirects to `install.sh` on `main` here.

`install.sh` is idempotent; it:

1. installs the basics (CLT + Homebrew + stow on macOS; apt packages + fish 4 on Ubuntu)
2. clones this repo to `~/dotfiles` and runs `stow --no-folding home`
3. `brew bundle` (macOS), `mise install`
4. links everything in iCloud `dotfiles-sensitive/` (`.ssh`, `.kube`, `.aws`, `.gitconfig`, …) into `~` (macOS)

Then optionally: `chsh -s $(which fish)`, `~/dotfiles/scripts/macos-defaults apply`, and

```bash
mackup restore && killall cfprefsd   # then log out and back in right away
```

`killall cfprefsd` drops the preferences cache; otherwise the system can write its cached copy back over the
restored `.GlobalPreferences.plist` / `com.apple.symbolichotkeys.plist`.

## Daily use

| Task | How |
|---|---|
| Edit a config | edit it in place (it's a symlink into `~/dotfiles/home`), commit |
| Get changes from another machine | `git -C ~/dotfiles pull`; run `~/dotfiles/install.sh` if files were added or Brewfile / mise changed |
| Start tracking a file | move it to the same path under `home/`, then `~/dotfiles/install.sh` (or `stow --no-folding -R -d ~/dotfiles -t ~ home`) |
| Stop tracking a file | `git rm` it under `home/`, then re-stow; copy the file back into `~` if the machine still needs it |

## Where things are managed

| What | Tool | Where |
|---|---|---|
| CLI tools (cross-platform) | mise | `home/.config/mise/config.toml` |
| CLI tools mise can't do on macOS, GNU base, GUI apps, App Store | Homebrew | `Brewfile` |
| AI agent CLIs | not installed automatically; install by hand when needed | — |
| Plain-text config | stow | `home/` |
| App preferences in `~/Library`, global macOS preferences (`NSGlobalDomain`), system shortcuts, Terminal | mackup (iCloud) | `home/.config/mackup/mackup.cfg`; run `mackup backup` on M4 after changing them |
| Secrets | iCloud Drive `dotfiles-sensitive/`, symlinked by `install.sh` | — |
| Files apps rewrite themselves (`~/.claude/settings.json`, `opencode.json`, `~/.docker/config.json`, `~/.claude/CLAUDE.md`) | not managed, each machine keeps its own | — |

Everything lives under `~/.config` except two one-line pointers: `~/.zshenv` (sets `ZDOTDIR=~/.config/zsh`)
and `~/.bashrc` (sources `~/.config/bash/.bashrc`; bash can't be relocated). Git's shared settings are in
`~/.config/git/{config,ignore}` (read automatically); name/email live in `~/.gitconfig`. gcloud uses its default
`~/.config/gcloud`.

Self-updating apps (Sparkle etc.) are fine as casks: Homebrew only does the first install, and `brew upgrade`
skips casks marked `auto_updates` (unless `--greedy`).

### macOS preferences

`macos/defaults.txt` lists `defaults` settings one per line (everything except what mackup syncs: `NSGlobalDomain`,
system shortcuts, Terminal). `scripts/macos-defaults check` shows what differs on
this machine, `apply` writes the differences and restarts only the affected apps, and `watch` finds the key behind
a setting: it snapshots all domains, you change the setting, press Enter, and it prints ready-to-paste lines.

### Per-machine differences

Prefer conditions on what exists over hostnames, e.g. in fish: `test -d ~/.strix/bin; and fish_add_path -g ~/.strix/bin`.
For mise, put machine-only tools in `~/.config/mise/config.local.toml` (see the `.example`).

### Manual installs

Apps without a Homebrew cask: Rex, FlClash, Khua, Meso, Yosei, MacLive, MediaCenter, Cicada, Tern.

## Migrating a machine from the old layout

The old layout linked whole directories (`~/.config -> ~/dotfiles/.config`).

```bash
DRY_RUN=1 bash ~/dotfiles/scripts/migrate.sh   # preview
bash ~/dotfiles/scripts/migrate.sh             # materialize links, checkout, stow --adopt
git -C ~/dotfiles diff                         # = what this machine has that the repo doesn't
```

`stow --adopt` pulls the machine's versions into the repo, so `git diff` shows the per-machine differences:
`git checkout -- <file>` to take the repo version, or commit to share it.

## Layout

```
home/          mirrors ~ (stow package)
Brewfile       macOS packages
install.sh     bootstrap / re-link / install packages
macos/         defaults.txt: macOS preferences (one line per setting)
cloudflare/    init: Worker behind the archeanz.com/init short URL
scripts/       macos-defaults (check / apply / watch), migrate.sh, raycast extension
```
