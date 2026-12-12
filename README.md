# dotfiles

macOS (M4, M2) and Linux (devtoy, Ubuntu). `home/` mirrors `~`: [GNU stow](https://www.gnu.org/software/stow/)
links each of its top-level entries into place, so `~/.config` **is** `home/.config`. Whatever an app writes
there shows up in `git status` until it is either tracked or ignored.

## New machine

macOS: sign in to iCloud and the App Store first.

```bash
bash -c "$(curl -fsSL https://archeanz.com/init)"
```

`install.sh` is safe to re-run. It installs the base tools, clones this repo to `~/dotfiles`, links everything
(`dot link`), then runs `brew bundle` (macOS) and `mise install`. Then, on macOS:

```bash
dot mackup pull    # app and system prefs from iCloud; then log out and back in
dot sync           # offers to apply macos/defaults.txt
```

## Where things live

| What | Managed by | Where | Change it with |
|---|---|---|---|
| Config under `~/.config`, shell rc files | git | `home/` | `dot add config`, `dot rm config`, `dot ignore` |
| CLI tools | mise | `home/.config/mise/config.toml` (machine-only: `config.local.toml`) | `dot add mise`, `dot rm mise` |
| GUI apps, App Store, CLI tools mise can't do on macOS | Homebrew | `Brewfile` | `dot add brew`, `dot add cask`, `dot rm ...` |
| App prefs in `~/Library`, `NSGlobalDomain`, system shortcuts, Terminal | mackup (iCloud, copies) | `home/.config/mackup/` | `dot add mackup`, `dot mackup push`, `dot mackup pull` |
| Other macOS `defaults` | `scripts/macos-defaults` | `macos/defaults.txt` | `dot add macos`, `dot rm macos` |
| Secrets (`.ssh`, `.kube`, `.aws`, `.gitconfig`, ...) | iCloud Drive `dotfiles-sensitive/` | linked into `~` by `dot link` | `dot add sensitive`, `dot rm sensitive` |

Not managed: AI agent CLIs (install by hand; list brew ones in `keep.txt`) and everything under `~/.claude`.

Apps without a cask: Rex, FlClash, Khua, Meso, Yosei, MacLive, MediaCenter, Cicada, Tern.

## Daily use

- `dot status`: what differs between this machine, the repo and GitHub: changed and undecided files, links,
  brew, mise, mackup, macOS defaults.
- `dot sync`: commit changes to tracked files, pull, push, install what's new, then offer to remove what other
  machines dropped and to apply `macos/defaults.txt`. Run it after changing something, and on the other
  machines to pick it up.
- Something new appeared under `~/.config`: `dot add config <path>` to track it, `dot ignore <path>` if it is
  app state, `dot add sensitive <path>` if it holds credentials (it moves to iCloud), or delete it.
- mackup copies files, so no side is "the" truth: `dot status` shows which copy is newer, and
  `dot mackup push` / `pull` says which one wins.
- `dot help` lists every command. Per-machine differences: prefer conditions on what exists (`test -d ...`)
  over hostnames.

## Rules of the road

The repo is public and it is the live `~/.config`, which holds tokens and app state next to the tracked files.

- Stay on `main`. Switching branches, `git stash -u` and `git clean -x` rewrite or delete live config.
- New files only get in through `dot add config` (or an explicit `git add <path>`); never `git add -A`.
- `hooks/` runs gitleaks on every commit and push. `dot sync` moves a local file to
  `~/.local/state/dot/backups/` before a pull replaces it with a tracked one.
- Credentials are listed first in `home/.config/.gitignore`; keep it that way when adding entries.
