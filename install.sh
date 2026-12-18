#!/usr/bin/env bash
# Linux / WSL bootstrap: installs tools and symlinks the configs in this repo.
#
#   ./install.sh               install packages, then link configs
#   ./install.sh --links-only  only link configs (what sync.sh runs)
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"

# Packages installed with apt. Edit this list to add tools.
PACKAGES=(git neovim tmux curl)

# repo path -> target path
LINKS=(
  "nvim:$HOME/.config/nvim"
  "tmux/tmux.conf:$HOME/.tmux.conf"
  "git/gitconfig:$HOME/.gitconfig"
  "git/ignore:$HOME/.config/git/ignore"
  "bash/bashrc:$HOME/.bashrc"
  "powershell/profile.ps1:$HOME/.config/powershell/Microsoft.PowerShell_profile.ps1"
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
echo "==> Linking configs"
for pair in "${LINKS[@]}"; do
  link "${pair%%:*}" "${pair#*:}"
done
echo "Done. Open a new shell to pick up the changes."
