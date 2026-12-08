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

- `dot status`: what differs between this machine, the repo and GitHub (git, links, brew, mise, macOS defaults).
- `dot sync`: commit local changes (after a gitleaks scan), pull, push, install what's new, then offer to
  remove what other machines dropped and to apply `macos/defaults.txt`. Run it after changing something, and
  on the other machines to pick it up.
- Edit configs in place (they're links into `home/`). Track a new file: move it to the same path under `home/`, then `dot sync`.
- Add a CLI tool: `mise use -g <tool>` (`os = ["macos"]` to limit it; machine-only tools go in `config.local.toml`).
  Remove: `mise unuse -g <tool>`.
- Add an app: `brew install --cask <app> && brew bundle add --cask <app>`. Remove: `brew uninstall --cask <app> && brew bundle remove <app>`.
  (`HOMEBREW_BUNDLE_FILE` points brew bundle at this repo's `Brewfile`.) Installed by hand on purpose: list it in `keep.txt`.
- macOS prefs synced by mackup: after changing them, run `mackup backup -f` on that machine.
- `scripts/macos-defaults check | apply | watch`: `watch` prints the keys a settings change touched, ready to paste.
- Per-machine differences: prefer conditions on what exists (`test -d ...`) over hostnames.
