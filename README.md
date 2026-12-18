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
| `ssh/config` | `~/.ssh/config` | `%USERPROFILE%\.ssh\config` |
| `claude/CLAUDE.md` | `~/.claude/CLAUDE.md` | `%USERPROFILE%\.claude\CLAUDE.md` |
| `claude/settings.json` | `~/.claude/settings.json` | `%USERPROFILE%\.claude\settings.json` |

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

This repo is public, so anything private lives in untracked `.local` files that the shared configs include:

- **Git:** `git/gitconfig` includes `~/.gitconfig.local`. The installer creates it with your `user.email`, taken from your existing git config (or asked for). Put credentials and other machine-specific git settings there.
- **SSH:** `ssh/config` includes `~/.ssh/config.local`. The installer moves an existing `~/.ssh/config` there, so your hosts keep working without being published. Add new hosts to `config.local`, not the repo.

Keys never go in the repo. On a machine with no `~/.ssh/id_ed25519`, the full install (not `--links-only`) creates one and offers to add it to GitHub with `gh`.

## Neovim

Plugins are managed by lazy.nvim and pinned in `nvim/lazy-lock.json`. The first launch installs them, along with the language servers (through Mason) and Treesitter parsers.

| Keys | Does |
|---|---|
| `<Space>ff` / `fg` / `fb` / `fh` / `fd` | Telescope: files, text search, buffers, help, diagnostics |
| `gd` | Go to definition |
| `K` | Hover docs |
| `grn` / `gra` / `grr` | Rename, code action, references |
| `<Space>e` | Show the diagnostic under the cursor |
| `<C-y>` | Accept completion |

Language servers: pyright (Python), clangd (C/C++), ts_ls (JS/TS), lua_ls (Lua). Add more to the `tools` list in `nvim/init.lua`, using Mason's package names (`:Mason` lists them).

Treesitter compiles its parsers with `tree-sitter`, which Mason installs, plus a C compiler. On Linux that's `gcc` (installed by `install.sh`). On Windows, without a compiler Neovim falls back to its built-in highlighting.

## Claude Code

`claude/CLAUDE.md` and `claude/settings.json` are linked into `~/.claude`. Claude Code may rewrite `settings.json` as a regular file when you change a setting from inside it. If that happens, `sync` backs that file up and re-links it, so copy any change you want to keep into the repo first.
