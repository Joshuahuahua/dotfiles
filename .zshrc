# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH

# Path to your Oh My Zsh installation.
export ZSH="$HOME/.oh-my-zsh"

export PATH=$PATH:$HOME/.local/share/bob/nvim-bin

# Machine-local secrets (e.g. BEEPER_ACCESS_TOKEN). Not tracked in dotfiles.
[ -f "$HOME/.zshrc.local" ] && source "$HOME/.zshrc.local"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time Oh My Zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
ZSH_THEME="robbyrussell"

# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in $ZSH/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
# HYPHEN_INSENSITIVE="true"

# Uncomment one of the following lines to change the auto-update behavior
# zstyle ':omz:update' mode disabled  # disable automatic updates
# zstyle ':omz:update' mode auto      # update automatically without asking
# zstyle ':omz:update' mode reminder  # just remind me to update when it's time

# Uncomment the following line to change how often to auto-update (in days).
# zstyle ':omz:update' frequency 13

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS="true"

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
# You can also set it to another string to have that shown instead of the default red dots.
# e.g. COMPLETION_WAITING_DOTS="%F{yellow}waiting...%f"
# Caution: this setting can cause issues with multiline prompts in zsh < 5.7.1 (see #5765)
# COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
# HIST_STAMPS="mm/dd/yyyy"

# Would you like to use another custom folder than $ZSH/custom?
# ZSH_CUSTOM=/path/to/new-custom-folder

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(git)

source $ZSH/oh-my-zsh.sh

# Aliases
alias zshconfig="nvim ~/.zshrc"
alias zshrc="nvim ~/.zshrc"
alias lg="lazygit"
alias ld="lazydocker"
alias t="tmux"
alias fixwifi="nmcli radio wifi off; nmcli radio wifi on; sudo systemctl restart NetworkManager"
alias input="xdotool"
alias p="pwsh"
alias ls="eza -a -x --icons --group-directories-first"
alias ask="ollama run gemma4:e2b --think=false"
# alias say="spd-say"
alias say="/home/josh/development/clones/dotfiles/pi/agent/skills/say/run.sh"
alias pic="chafa"
alias img="chafa"
alias size="stat -c %s"
alias teams="/home/josh/development/clones/teams-tui-go/teams-tui-go"
alias m365tui="/usr/local/bin/m365"
alias reload="source ~/.zshrc"
# Ollama runs as a user service (default models: ~/.ollama/models).
# For an external drive: OLLAMA_MODELS=/path/to/models ollama-serve
# Stops the service, serves in the foreground with your env, restarts the service on Ctrl-C.
ollama-serve() {
  systemctl --user stop ollama
  trap 'systemctl --user start ollama; trap - INT' INT
  ollama serve
  systemctl --user start ollama
  trap - INT
}
dprint() { ( cd /home/josh/development/personal/devopsPrinter && pnpm dev -- "$@" ) }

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



eval "$(zoxide init zsh)"

# fnm
FNM_PATH="$HOME/.local/share/fnm"
if [ -d "$FNM_PATH" ]; then
  export PATH="$FNM_PATH:$PATH"
  eval "`fnm env`"
fi

eval "$(fnm env --use-on-cd --shell zsh)"

# pnpm
# Standalone pnpm (not Corepack/npm-global) so it is independent of the active Node version.
# It self-switches to each repo's packageManager version.
# PNPM_HOME/bin goes first so it beats any per-Node pnpm shim; PNPM_HOME itself holds global bins.
export PNPM_HOME="$HOME/.local/share/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PATH:$PNPM_HOME" ;;
esac
# pnpm end


# Starship
eval "$(starship init zsh)"




# Path stuff
# Created by `pipx` on 2026-04-09 05:24:29
export PATH="$PATH:$HOME/.local/bin"
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion


# Autoload nvm when changing directories
# autoload -U add-zsh-hook
#
# load-nvmrc() {
#   local nvmrc_path
#   nvmrc_path="$(nvm_find_nvmrc)"
#
#   if [ -n "$nvmrc_path" ]; then
#     local nvmrc_node_version
#     nvmrc_node_version=$(nvm version "$(cat "${nvmrc_path}")")
#
#     if [ "$nvmrc_node_version" = "N/A" ]; then
#       nvm install
#     elif [ "$nvmrc_node_version" != "$(nvm version)" ]; then
#       nvm use
#     fi
#   elif [ -n "$(PWD=$OLDPWD nvm_find_nvmrc)" ] && [ "$(nvm version)" != "$(nvm version default)" ]; then
#     echo "Reverting to nvm default version"
#     nvm use default
#   fi
# }
#
# add-zsh-hook chpwd load-nvmrc
# load-nvmrc


export PATH=$PATH:/usr/local/go/bin:$HOME/go/bin

# Record the ssh target on the tmux pane so new splits can reconnect (see tmux/ssh-split.sh).
# Strips port forwards and remote commands so the stored target is just a plain connection.
ssh() {
  if [[ -z $TMUX_PANE ]]; then command ssh "$@"; return; fi
  local -a keep
  local i=1 a
  while (( i <= $# )); do
    a=${@[i]}
    case $a in
      -[DLRW]) (( i += 2 )); continue ;;
      -[DLRW]?*|-N|-f) (( i++ )); continue ;;
      -[bcEeFIiJlmOopQSw]) keep+=("$a" "${@[i+1]}"); (( i += 2 )); continue ;;
      -?*) keep+=("$a") ;;
      *) keep+=("$a"); break ;;
    esac
    (( i++ ))
  done
  tmux set-option -p -t "$TMUX_PANE" @ssh_target "${(j: :)${(q)keep[@]}}"
  command ssh "$@"
  local rc=$?
  tmux set-option -p -u -t "$TMUX_PANE" @ssh_target
  return $rc
}
alias python=python3

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
[ -s "$BUN_INSTALL/_bun" ] && source "$BUN_INSTALL/_bun"
alias beepertui="bun run $HOME/development/clones/beeptui/apps/cli/src/cli/index.ts"

# Free disk space: docker, pnpm, caches, flatpak, apt, journal (shows before/after/freed)
unalias cleanup 2>/dev/null
cleanup() {
  local before after
  before=$(df -B1 --output=used / | tail -1)
  echo "Before: $(numfmt --to=iec $before) used"
  docker system prune -af --volumes
  pnpm store prune
  rm -rf ~/.cache/spotatui ~/.cache/pnpm ~/.npm/_cacache
  flatpak uninstall --unused -y
  sudo apt clean
  sudo journalctl --vacuum-size=50M
  after=$(df -B1 --output=used / | tail -1)
  echo "Before: $(numfmt --to=iec $before) | After: $(numfmt --to=iec $after) | Freed: $(numfmt --to=iec $((before-after)))"
}

# Default editor (yazi and others use this)
export EDITOR=nvim
export VISUAL=nvim

# Google Cloud SDK (gcloud)
[ -f "$HOME/google-cloud-sdk/path.zsh.inc" ] && source "$HOME/google-cloud-sdk/path.zsh.inc"
[ -f "$HOME/google-cloud-sdk/completion.zsh.inc" ] && source "$HOME/google-cloud-sdk/completion.zsh.inc"
