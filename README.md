# central-config

My dotfiles: one repo that sets up my Windows PC and my Linux (Kali / WSL) machines the same way.

## What's here

| Folder | Linux / WSL target | Windows target |
|---|---|---|
| `nvim/` | `~/.config/nvim` | `%LOCALAPPDATA%\nvim` |
| `tmux/tmux.conf` | `~/.tmux.conf` | — |
| `git/gitconfig` | `~/.gitconfig` | `%USERPROFILE%\.gitconfig` |
| `git/ignore` | `~/.config/git/ignore` | `%USERPROFILE%\.config\git\ignore` |
| `bash/bashrc` | `~/.bashrc` | — |
| `powershell/profile.ps1` | `~/.config/powershell/Microsoft.PowerShell_profile.ps1` | `Documents\WindowsPowerShell\…` and `Documents\PowerShell\…` |

Targets are symlinks into this repo, so editing a config edits the repo. Commit and push, then run sync on the other machine.

Anything already at a target is moved to `<name>.bak-<timestamp>` before it is linked.

## Install

**Linux / WSL**

```bash
git clone https://github.com/MrPTowers/central-config ~/central-config
~/central-config/install.sh
```

**Windows** (turn on Developer Mode first for real symlinks)

```powershell
git clone https://github.com/MrPTowers/central-config $HOME\central-config
powershell -ExecutionPolicy Bypass -File $HOME\central-config\install.ps1
```

The install scripts also install the tools these configs need (`PACKAGES` in `install.sh`, `$Packages` in `install.ps1`). Pass `--links-only` / `-LinksOnly` to skip that.

## Sync

```bash
~/central-config/sync.sh
```

```powershell
& $HOME\central-config\sync.ps1
```

Pulls the latest commits and links anything new.

## Private settings

`git/gitconfig` includes `~/.gitconfig.local`, which is not tracked. The installer creates it with your `user.email`, taken from your existing git config (or asked for). Put credentials and other machine-specific git settings there.
