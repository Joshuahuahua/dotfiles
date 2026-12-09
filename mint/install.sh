#!/usr/bin/env bash
set -Eeuo pipefail

REPO_URL="https://github.com/Joshuahuahua/dotfiles/"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"

log() {
  printf '\n==> %s\n' "$*"
}

warn() {
  printf 'WARNING: %s\n' "$*" >&2
}

require_repo() {
  if ! git -C "$REPO_ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    printf 'Error: %s is not inside a git repository.\n' "$REPO_ROOT" >&2
    exit 1
  fi

  local remote
  remote="$(git -C "$REPO_ROOT" config --get remote.origin.url || true)"
  if [[ -n "$remote" && "$remote" != "$REPO_URL" && "$remote" != "git@github.com:Joshuahuahua/dotfiles.git" ]]; then
    warn "Repository remote does not match expected dotfiles repo: $remote"
  fi
}

backup_path() {
  local dest="$1"
  if [[ -L "$dest" || -e "$dest" ]]; then
    local backup="${dest}.backup-${TIMESTAMP}"
    mv "$dest" "$backup"
    log "Backed up $dest -> $backup"
  fi
}

symlink_path() {
  local src="$1"
  local dest="$2"

  mkdir -p "$(dirname "$dest")"

  if [[ -L "$dest" ]] && [[ "$(readlink -f "$dest")" == "$(readlink -f "$src")" ]]; then
    log "Symlink already correct: $dest"
    return
  fi

  if [[ -L "$dest" || -e "$dest" ]]; then
    backup_path "$dest"
  fi

  ln -s "$src" "$dest"
  log "Linked $dest -> $src"
}

apt_install() {
  sudo apt install -y "$@"
}

apt_install_if_available() {
  local available=()
  local pkg
  for pkg in "$@"; do
    if apt-cache show "$pkg" >/dev/null 2>&1; then
      available+=("$pkg")
    else
      warn "APT package not available: $pkg"
    fi
  done

  if ((${#available[@]})); then
    sudo apt install -y "${available[@]}"
  fi
}

install_oh_my_zsh() {
  if [[ -d "$HOME/.oh-my-zsh" ]]; then
    log "oh-my-zsh already installed"
    return
  fi

  log "Installing oh-my-zsh"
  RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
}

install_starship() {
  if command -v starship >/dev/null 2>&1; then
    log "starship already installed"
    return
  fi

  log "Installing starship"
  curl -fsSL https://starship.rs/install.sh | sh -s -- -y
}

install_zoxide() {
  if command -v zoxide >/dev/null 2>&1; then
    log "zoxide already installed"
    return
  fi

  log "Installing zoxide"
  curl -fsSL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | bash
}

install_fnm_and_node() {
  export PATH="$HOME/.local/share/fnm:$PATH"

  if ! command -v fnm >/dev/null 2>&1; then
    log "Installing fnm"
    curl -fsSL https://fnm.vercel.app/install | bash -s -- --install-dir "$HOME/.local/share/fnm" --skip-shell
  else
    log "fnm already installed"
  fi

  eval "$(fnm env --shell bash)"

  if [[ -z "$(fnm list 2>/dev/null | grep -E 'v[0-9]' || true)" ]]; then
    log "Installing latest LTS Node.js via fnm"
    fnm install --lts
    fnm use lts-latest
    fnm default lts-latest
  else
    log "Node already installed via fnm"
    command -v node >/dev/null 2>&1 || { fnm use lts-latest 2>/dev/null || fnm use default; }
  fi

  if command -v pnpm >/dev/null 2>&1; then
    log "pnpm already available"
  else
    log "Enabling Corepack and activating pnpm"
    corepack enable
    corepack prepare pnpm@latest --activate
  fi
}

install_lazygit() {
  if command -v lazygit >/dev/null 2>&1; then
    log "lazygit already installed"
    return
  fi

  log "Installing lazygit"
  local arch version tmpdir asset
  case "$(uname -m)" in
    x86_64) arch="x86_64" ;;
    aarch64|arm64) arch="arm64" ;;
    *)
      warn "Unsupported architecture for lazygit auto-install: $(uname -m)"
      return
      ;;
  esac

  version="$(curl -fsSL https://api.github.com/repos/jesseduffield/lazygit/releases/latest | grep -Po '"tag_name": "v\K[^"]+')"
  tmpdir="$(mktemp -d)"
  asset="lazygit_${version}_Linux_${arch}.tar.gz"

  curl -fsSL "https://github.com/jesseduffield/lazygit/releases/latest/download/${asset}" -o "$tmpdir/lazygit.tar.gz"
  tar -xzf "$tmpdir/lazygit.tar.gz" -C "$tmpdir" lazygit
  sudo install "$tmpdir/lazygit" /usr/local/bin/lazygit
  rm -rf "$tmpdir"
}

install_eza() {
  if command -v eza >/dev/null 2>&1; then
    log "eza already installed"
    return
  fi

  if apt-cache show eza >/dev/null 2>&1; then
    log "Installing eza from apt"
    sudo apt install -y eza
    return
  fi

  log "Installing eza apt repo"
  sudo mkdir -p /etc/apt/keyrings
  curl -fsSL https://raw.githubusercontent.com/eza-community/eza/main/deb.asc \
    | sudo gpg --dearmor -o /etc/apt/keyrings/gierens.gpg
  echo "deb [signed-by=/etc/apt/keyrings/gierens.gpg] http://deb.gierens.de stable main" \
    | sudo tee /etc/apt/sources.list.d/gierens.list >/dev/null
  sudo chmod 644 /etc/apt/keyrings/gierens.gpg /etc/apt/sources.list.d/gierens.list
  sudo apt update
  sudo apt install -y eza
}

ensure_fd_alias() {
  mkdir -p "$HOME/.local/bin"
  if command -v fd >/dev/null 2>&1; then
    return
  fi
  if command -v fdfind >/dev/null 2>&1; then
    ln -sfn "$(command -v fdfind)" "$HOME/.local/bin/fd"
    log "Linked fd -> fdfind in ~/.local/bin"
  fi
}

install_ghostty() {
  if command -v ghostty >/dev/null 2>&1; then
    log "ghostty already installed"
    return
  fi

  # Not in Ubuntu's repos before 26.04, so use the community .deb (mkasberg/ghostty-ubuntu).
  local ubuntu_version
  case "$(. /etc/os-release && echo "${UBUNTU_CODENAME:-}")" in
    noble) ubuntu_version="24.04" ;;
    jammy) ubuntu_version="22.04" ;;
    *)
      warn "No known ghostty .deb for this Ubuntu base; skipping"
      return
      ;;
  esac

  log "Installing ghostty"
  local url tmpdir
  # Newest releases may drop older Ubuntu versions, so take the latest one that has a matching asset.
  url="$(curl -fsSL "https://api.github.com/repos/mkasberg/ghostty-ubuntu/releases?per_page=30" \
    | grep -Po "\"browser_download_url\": \"\K[^\"]+_amd64_${ubuntu_version}\.deb" | head -n1 || true)"
  if [[ -z "$url" ]]; then
    warn "Could not find a ghostty .deb for Ubuntu ${ubuntu_version}"
    return
  fi

  tmpdir="$(mktemp -d)"
  curl -fsSL "$url" -o "$tmpdir/ghostty.deb"
  sudo apt install -y "$tmpdir/ghostty.deb"
  rm -rf "$tmpdir"
}

install_bob_and_neovim() {
  export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$HOME/.local/share/bob/nvim-bin:$PATH"

  if command -v bob >/dev/null 2>&1; then
    log "bob already installed"
  else
    log "Installing bob (neovim version manager)"
    local arch tmpdir
    case "$(uname -m)" in
      x86_64) arch="x86_64" ;;
      aarch64|arm64) arch="aarch64" ;;
      *)
        warn "Unsupported architecture for bob auto-install: $(uname -m)"
        return
        ;;
    esac
    tmpdir="$(mktemp -d)"
    curl -fsSL "https://github.com/MordechaiHadad/bob/releases/latest/download/bob-linux-${arch}.zip" \
      -o "$tmpdir/bob.zip"
    unzip -q "$tmpdir/bob.zip" -d "$tmpdir"
    mkdir -p "$HOME/.local/bin"
    install "$(find "$tmpdir" -type f -name bob | head -n1)" "$HOME/.local/bin/bob"
    rm -rf "$tmpdir"
  fi

  if command -v nvim >/dev/null 2>&1; then
    log "nvim already installed ($(nvim --version | head -n1))"
  else
    log "Installing neovim stable via bob"
    bob install stable
    bob use stable
  fi
}

install_paq() {
  local paq_dir="${XDG_DATA_HOME:-$HOME/.local/share}/nvim/site/pack/paqs/start/paq-nvim"
  if [[ -d "$paq_dir" ]]; then
    log "paq-nvim already installed"
    return
  fi

  log "Installing paq-nvim"
  git clone https://github.com/savq/paq-nvim.git "$paq_dir"
}

install_pi() {
  if command -v pi >/dev/null 2>&1; then
    log "pi already installed"
    return
  fi

  # Installs into the active fnm Node version's global npm dir, so fnm must be set up first.
  log "Installing pi"
  curl -fsSL https://pi.dev/install.sh | sh
}

install_nvim_plugins() {
  log "Installing Neovim plugins via paq (headless)"
  timeout 300 nvim --headless \
    +'autocmd User PaqDoneInstall quitall' \
    +PaqInstall || warn "Headless PaqInstall failed or timed out; run :PaqInstall manually"
  echo
}

set_default_shell() {
  local zsh_path
  zsh_path="$(command -v zsh)"
  if [[ "${SHELL:-}" == "$zsh_path" ]]; then
    log "zsh already the default shell"
    return
  fi

  log "Setting zsh as the default shell"
  chsh -s "$zsh_path" || warn "chsh failed; run: chsh -s $zsh_path"
}

main() {
  require_repo

  local base_packages=(
    curl \
    git \
    zsh \
    tmux \
    ripgrep \
    fd-find \
    fzf \
    chafa \
    unzip \
    tar \
    build-essential \
    ca-certificates \
    gpg \
    pipx \
    python3-pip \
    python3-venv
  )
  local missing=() pkg
  for pkg in "${base_packages[@]}"; do
    dpkg -s "$pkg" >/dev/null 2>&1 || missing+=("$pkg")
  done

  if ((${#missing[@]})); then
    log "Installing base packages: ${missing[*]}"
    sudo apt update
    apt_install "${missing[@]}"
  else
    log "All base apt packages already installed"
  fi

  log "Installing optional apt packages when available"
  command -v zoxide >/dev/null 2>&1 || apt_install_if_available zoxide

  install_oh_my_zsh
  install_starship
  install_zoxide
  install_fnm_and_node
  install_pi
  install_bob_and_neovim
  install_lazygit
  install_eza
  install_ghostty
  ensure_fd_alias

  log "Installing Python CLI helpers"
  local tool
  for tool in black isort; do
    if pipx list --short 2>/dev/null | grep -q "^${tool} "; then
      log "$tool already installed"
    else
      pipx install "$tool" || true
    fi
  done

  log "Symlinking dotfiles"
  symlink_path "$REPO_ROOT/mint/.zshrc" "$HOME/.zshrc"
  symlink_path "$REPO_ROOT/mint/.tmux.conf" "$HOME/.tmux.conf"
  symlink_path "$REPO_ROOT/nvim" "$HOME/.config/nvim"
  symlink_path "$REPO_ROOT/ghostty/config" "$HOME/.config/ghostty/config"
  symlink_path "$REPO_ROOT/ghostty/ghost-theme" "$HOME/.local/bin/ghost-theme"
  symlink_path "$REPO_ROOT/lazygit.yml" "$HOME/.config/lazygit/config.yml"

  log "Symlinking Pi managed files"
  symlink_path "$REPO_ROOT/pi/agent/AGENTS.md" "$HOME/.pi/agent/AGENTS.md"
  symlink_path "$REPO_ROOT/pi/agent/settings.json" "$HOME/.pi/agent/settings.json"
  symlink_path "$REPO_ROOT/pi/agent/extensions" "$HOME/.pi/agent/extensions"
  symlink_path "$REPO_ROOT/pi/agent/skills" "$HOME/.pi/agent/skills"
  symlink_path "$REPO_ROOT/pi/agent/memory/README.md" "$HOME/.pi/agent/memory/README.md"
  symlink_path "$REPO_ROOT/pi/agent/memory/bin" "$HOME/.pi/agent/memory/bin"
  symlink_path "$REPO_ROOT/pi/agent/memory/MEMORY.md" "$HOME/.pi/agent/memory/MEMORY.md"
  symlink_path "$REPO_ROOT/pi/agent/memory/projects" "$HOME/.pi/agent/memory/projects"
  symlink_path "$REPO_ROOT/pi/agent/keybindings.json" "$HOME/.pi/agent/keybindings.json"
  symlink_path "$REPO_ROOT/pi/agent/web-search.json" "$HOME/.pi/agent/web-search.json"
  symlink_path "$REPO_ROOT/pi/agent/models.json" "$HOME/.pi/agent/models.json"
  symlink_path "$REPO_ROOT/pi/agent/subagents.json" "$HOME/.pi/agent/subagents.json"
  symlink_path "$REPO_ROOT/pi/agent/bin" "$HOME/.pi/agent/bin"
  symlink_path "$REPO_ROOT/pi/agent/agents" "$HOME/.pi/agent/agents"
  symlink_path "$REPO_ROOT/pi/agent/product-context" "$HOME/.pi/agent/product-context"
  symlink_path "$REPO_ROOT/pi/agent/memory/tone-profile-user.md" "$HOME/.pi/agent/memory/tone-profile-user.md"
  symlink_path "$REPO_ROOT/pi/agent/memory/tone-profile-wiki.md" "$HOME/.pi/agent/memory/tone-profile-wiki.md"
  symlink_path "$REPO_ROOT/pi/agent/memory/MEMORY.local.md" "$HOME/.pi/agent/memory/MEMORY.local.md"

  install_paq
  install_nvim_plugins
  set_default_shell

  log "Setup complete"
  printf '\nNotes:\n'
  printf '  - Mint entrypoint configs live in mint/ and source shared root configs where needed.\n'
  printf '  - Pi auth.json and session logs are intentionally left local and are not symlinked from the repo.\n'
  printf '  - zsh is set as the default shell; log out and back in for it to take effect.\n'
}

main "$@"
