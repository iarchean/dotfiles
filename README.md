# dotfiles

macOS (M4, M2) and Linux (devtoy, Ubuntu). `home/` mirrors `~` and is linked file by file with
[GNU stow](https://www.gnu.org/software/stow/) `--no-folding`, so whatever apps write next to their config stays local.

## New machine

macOS: sign in to iCloud and the App Store first.

```bash
bash -c "$(curl -fsSL https://archeanz.com/init)"
```

`install.sh` is safe to re-run. It installs the base tools, clones this repo to `~/dotfiles`, runs stow,
`brew bundle` (macOS) and `mise install`, and links iCloud `dotfiles-sensitive/` (`.ssh`, `.kube`, `.gitconfig`, ...)
into `~`. Then, on macOS:

```bash
mackup restore && killall cfprefsd   # then log out and back in
~/dotfiles/scripts/macos-defaults apply
```

## Where things live

| What | Managed by | Where |
|---|---|---|
| CLI tools | mise | `home/.config/mise/config.toml` (machine-only tools: `config.local.toml`) |
| GUI apps, App Store, CLI tools mise can't do on macOS | Homebrew | `Brewfile` |
| Plain-text config | stow | `home/` |
| App prefs in `~/Library`, `NSGlobalDomain`, system shortcuts, Terminal | mackup (iCloud) | `home/.config/mackup/mackup.cfg` |
| Other macOS `defaults` | `scripts/macos-defaults` | `macos/defaults.txt` |
| Secrets | iCloud Drive `dotfiles-sensitive/` | linked by `install.sh` |

Not managed: AI agent CLIs (install by hand), files apps rewrite themselves (`~/.claude/settings.json`,
`opencode.json`, `~/.docker/config.json`, Zed's prompt library) and the per-machine `~/.claude/statusline-command.sh`.

Apps without a cask: Rex, FlClash, Khua, Meso, Yosei, MacLive, MediaCenter, Cicada, Tern.

## Daily use

- Edit configs in place (they're links into `home/`) and commit.
- After `git pull`: run `~/dotfiles/install.sh` if files were added or `Brewfile` / mise changed.
- Track a new file: move it to the same path under `home/`, then run `install.sh`.
- macOS prefs synced by mackup: after changing them, run `mackup backup -f` on that machine.
- `scripts/macos-defaults check | apply | watch`: `watch` prints the keys a settings change touched, ready to paste.
- Per-machine differences: prefer conditions on what exists (`test -d ...`) over hostnames.

## Migrating from the old layout

Machines where `~/.config` is a link into the repo:

```bash
DRY_RUN=1 bash ~/dotfiles/scripts/migrate.sh   # preview
bash ~/dotfiles/scripts/migrate.sh
git -C ~/dotfiles diff                         # this machine's differences: commit or `git checkout --`
```
