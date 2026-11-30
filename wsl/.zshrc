#!/usr/bin/env zsh

local this_file repo_root
this_file="${${(%):-%N}:A}"
repo_root="${this_file:h:h}"

source "$repo_root/.zshrc"

alias ollamaadd="~/development/scripts/ollama-add-model.sh"

# Universal clipboard alias (for piping)
if command -v pbcopy &> /dev/null; then
    alias yy='pbcopy'
elif command -v wl-copy &> /dev/null; then
    alias yy='wl-copy'
elif command -v xclip &> /dev/null; then
    alias yy='xclip -selection clipboard'
elif command -v clip.exe &> /dev/null; then
    alias yy='clip.exe'
fi

# WSL-specific zsh config.
alias beepertui='bun run "$HOME/clones/beeptui/apps/cli/src/cli/index.ts"'
export OLLAMA_HOST=http://100.117.7.0:11434
export PATH="/usr/lib/wsl/lib:$PATH"
