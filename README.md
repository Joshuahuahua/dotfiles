# dotfiles

This repo uses a **shared base config + OS-specific entrypoint wrapper** layout.

## Layout

Shared/base config lives at the repo root:

- `.zshrc`
- `.tmux.conf`
- `ghostty/config`
- `alacritty/alacritty.toml` (kept for reference, no longer installed or symlinked)
- `nvim/`
- `lazygit.yml`
- `pi/agent/` (managed subset of `~/.pi/agent/`)

OS-specific entrypoints live in per-OS folders:

- `mint/`
- `wsl/`
- `windows/`

## Mint structure

Mint uses wrapper files in `mint/` that point back to the shared root config.

- `mint/.zshrc`
  - dynamically resolves its own path
  - sources the shared root `.zshrc`
- `mint/.tmux.conf`
  - resolves the real path of `~/.tmux.conf`
  - derives the repo root from that
  - sources the shared root `.tmux.conf`
- `mint/alacritty.toml`
  - imports `../alacritty/alacritty.toml`
  - adds Mint-specific shell settings
  - no longer installed or symlinked (Ghostty replaced Alacritty)

Neovim is currently shared directly via the root `nvim/` directory rather than using a Mint-specific wrapper.

## Why this layout?

This keeps:

- shared behavior in one place
- OS-specific differences small and isolated
- duplication low

For single-file configs, the OS-specific file acts as the entrypoint and loads the shared base config.

## Intended symlinks on Mint

The Mint setup is intended to symlink:

- `~/.zshrc` -> `mint/.zshrc`
- `~/.tmux.conf` -> `mint/.tmux.conf`
- `~/.config/ghostty/config` -> `ghostty/config`
- `~/.local/bin/ghost-theme` -> `ghostty/ghost-theme` (fzf Ghostty theme picker with live preview)
- `~/.config/nvim` -> `nvim/`
- `~/.config/lazygit/config.yml` -> `lazygit.yml`
- `~/.pi/agent/AGENTS.md` -> `pi/agent/AGENTS.md`
- `~/.pi/agent/settings.json` -> `pi/agent/settings.json`
- `~/.pi/agent/keybindings.json` -> `pi/agent/keybindings.json`
- `~/.pi/agent/web-search.json` -> `pi/agent/web-search.json`
- `~/.pi/agent/extensions` -> `pi/agent/extensions`
- `~/.pi/agent/skills` -> `pi/agent/skills`
- `~/.pi/agent/memory/README.md` -> `pi/agent/memory/README.md`
- `~/.pi/agent/memory/bin` -> `pi/agent/memory/bin`
- `~/.pi/agent/memory/MEMORY.md` -> `pi/agent/memory/MEMORY.md`
- `~/.pi/agent/memory/projects` -> `pi/agent/memory/projects`

Each entry above is a real symlink: the path under `~/.pi/agent/` points at the file/directory of
the same name living in this repo under `pi/agent/`. There is no separate "synced copy" step —
Pi reads and writes through the symlink, so edits from either side land directly in this repo and
show up in `git status` here.

Pi runtime/auth files such as `auth.json` and `sessions/` are intentionally left local and are not stored in the repo.

## Mint bootstrap

Use:

```bash
./mint/install.sh
```

The script is intended to:

- install base packages like `zsh`, `tmux`, `neovim`, `ripgrep`, `fd`, `fzf`, etc.
- install tools like `starship`, `zoxide`, `fnm`, Node LTS, `pnpm`, `lazygit`, and `eza`
- create the symlinks listed above
- install `paq-nvim`

## WSL

On WSL, run `./wsl/install.sh` to link the platform-specific entrypoints.
This only sets up shell and Neovim symlinks; it does not install dependencies.
Existing non-symlink files or directories are left untouched and cause the script to stop.

- `~/.zshrc` -> `wsl/.zshrc`, which sources the shared root `.zshrc`.
- `~/.config/nvim` -> `wsl/nvim/`, which loads the shared Neovim config.
- The Python provider at `~/.venvs/nvim/bin/python` is configured only by the WSL wrapper.
- WSL shell settings, including the Windows library path, live in `wsl/.zshrc`.
- Credentials stay outside the repo in `~/.zshrc.local`, loaded by the shared shell config.

Mint continues to use `mint/.zshrc` and the shared `nvim/` directory directly.

## Windows

Windows setup lives in:

- `windows/install.ps1`
- `windows/Microsoft.PowerShell_profile.ps1`

That side of the repo uses the same general idea: shared config where possible, with platform-specific entrypoints where needed.

## Pi agent files

The repo includes a managed subset of `~/.pi/agent/` under:

- `pi/agent/`

This is meant for syncable Pi config/tooling such as:

- `AGENTS.md`
- `settings.json`
- extensions
- memory tooling and memory markdown files

Sensitive and machine-local runtime files are intentionally excluded.
