#!/usr/bin/env bash
# Linux / WSL bootstrap: installs tools and symlinks the configs in this repo.
#
#   ./install.sh               install packages, then link configs
#   ./install.sh --links-only  only link configs (what sync.sh runs)
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"

# Packages installed with apt. Edit this list to add tools.
# ripgrep/fd-find: Telescope search. gcc/unzip/nodejs/npm: Treesitter parsers
# and the language servers Mason installs. gh: adding SSH keys to GitHub.
PACKAGES=(git neovim tmux curl ripgrep fd-find gcc unzip nodejs npm gh)

# repo path -> target path
LINKS=(
  "nvim:$HOME/.config/nvim"
  "tmux/tmux.conf:$HOME/.tmux.conf"
  "git/gitconfig:$HOME/.gitconfig"
  "git/ignore:$HOME/.config/git/ignore"
  "bash/bashrc:$HOME/.bashrc"
  "powershell/profile.ps1:$HOME/.config/powershell/Microsoft.PowerShell_profile.ps1"
  "ssh/config:$HOME/.ssh/config"
  "claude/CLAUDE.md:$HOME/.claude/CLAUDE.md"
  "claude/settings.json:$HOME/.claude/settings.json"
)

links_only=false
[[ "${1:-}" == "--links-only" ]] && links_only=true

install_packages() {
  if ! command -v apt-get >/dev/null; then
    echo "apt-get not found; install these yourself: ${PACKAGES[*]}"
    return
  fi
  echo "==> Installing packages: ${PACKAGES[*]}"
  sudo apt-get update -qq
  sudo apt-get install -y "${PACKAGES[@]}"
}

# Keep user.email (and anything else private) out of the repo.
write_local_gitconfig() {
  local f="$HOME/.gitconfig.local"
  [[ -e "$f" ]] && return
  local email=""
  # Read from the existing ~/.gitconfig before it is replaced by the link.
  if [[ -f "$HOME/.gitconfig" && ! -L "$HOME/.gitconfig" ]]; then
    email="$(git config --file "$HOME/.gitconfig" user.email || true)"
  fi
  if [[ -z "$email" ]]; then
    read -rp "Git email for commits (blank to skip): " email || true
  fi
  if [[ -n "$email" ]]; then
    printf '[user]\n\temail = %s\n' "$email" > "$f"
    echo "    wrote $f"
  fi
}

# Hosts stay private: an existing ~/.ssh/config becomes ~/.ssh/config.local,
# which the shared config includes.
prepare_ssh_config() {
  mkdir -p "$HOME/.ssh"
  chmod 700 "$HOME/.ssh"
  local cfg="$HOME/.ssh/config" local="$HOME/.ssh/config.local"
  if [[ -f "$cfg" && ! -L "$cfg" && ! -e "$local" ]]; then
    mv "$cfg" "$local"
    chmod 600 "$local"
    echo "    moved   $cfg -> $local (your hosts stay out of the repo)"
  fi
}

# New machine: create a key and offer to add it to GitHub.
create_ssh_key() {
  local key="$HOME/.ssh/id_ed25519"
  [[ -f "$key" ]] && return
  if [[ ! -t 0 ]]; then
    echo "No SSH key at $key. Run ./install.sh in a terminal to create one."
    return
  fi
  echo "==> No SSH key found. Creating $key (choose a passphrase)."
  ssh-keygen -t ed25519 -C "$(whoami)@$(hostname)" -f "$key"
  echo "Public key:"
  cat "$key.pub"
  if command -v gh >/dev/null && gh auth status >/dev/null 2>&1; then
    read -rp "Add this key to your GitHub account with gh? [y/N] " answer
    if [[ "$answer" == [yY]* ]]; then
      gh ssh-key add "$key.pub" --title "$(hostname)"
      return
    fi
  fi
  echo "To use it with GitHub, add it at https://github.com/settings/ssh/new"
}

link() {
  local src="$REPO/$1" dst="$2"
  mkdir -p "$(dirname "$dst")"
  if [[ -L "$dst" && "$(readlink "$dst")" == "$src" ]]; then
    echo "    ok      $dst"
    return
  fi
  if [[ -e "$dst" || -L "$dst" ]]; then
    mv "$dst" "$dst.bak-$STAMP"
    echo "    backup  $dst -> $dst.bak-$STAMP"
  fi
  ln -s "$src" "$dst"
  echo "    linked  $dst"
}

$links_only || install_packages
write_local_gitconfig
prepare_ssh_config
echo "==> Linking configs"
for pair in "${LINKS[@]}"; do
  link "${pair%%:*}" "${pair#*:}"
done
$links_only || create_ssh_key
echo "Done. Open a new shell to pick up the changes."
