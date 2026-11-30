#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

# Configure WSL entrypoints without changing the Mint installation.
link_config() {
  local target="$1" destination="$2"
  if [[ -e "$destination" && ! -L "$destination" ]]; then
    printf 'Refusing to replace non-symlink: %s\n' "$destination" >&2
    exit 1
  fi
  mkdir -p "$(dirname -- "$destination")"
  ln -sfn "$target" "$destination"
}

link_config "$REPO_ROOT/wsl/.zshrc" "$HOME/.zshrc"
link_config "$REPO_ROOT/wsl/nvim" "$HOME/.config/nvim"
printf 'WSL shell and Neovim entrypoints installed.\n'
