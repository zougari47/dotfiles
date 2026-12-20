# ~/.zshrc, linked from ~/dotfiles/zsh with stow.
# Own setup instead of CachyOS's cachyos-config.zsh: that one loads Powerlevel10k,
# whose setup wizard shows in every new shell. Starship draws the prompt here.

# PATH: ~/.local/bin holds claude; ~/.cargo/bin holds tools from cargo install.
typeset -U path
path=(~/.local/bin ~/.cargo/bin $path)

# oh-my-zsh, with no theme
export ZSH=/usr/share/oh-my-zsh
export FZF_BASE=/usr/share/fzf
ZSH_THEME=""
DISABLE_MAGIC_FUNCTIONS=true
COMPLETION_WAITING_DOTS=true
plugins=(git fzf extract)
source $ZSH/oh-my-zsh.sh

# History: shared between shells, no duplicates, skip lines starting with a space
HISTSIZE=10000
SAVEHIST=10000
setopt SHARE_HISTORY HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE

# Prompt and smarter cd
eval "$(starship init zsh)"
eval "$(zoxide init zsh)"

# Node through nvm
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && . "$NVM_DIR/bash_completion"

# pnpm
export PNPM_HOME="$HOME/.local/share/pnpm"
path=($PNPM_HOME $path)

# Aliases (ls -> eza, cd -> z, c2c -> wl-copy, ...)
[ -f ~/dotfiles/scripts/Scripts/.aliases ] && source ~/dotfiles/scripts/Scripts/.aliases

# Open Claude in the personal chat directory
alias chat='cd ~/projects/personal/chat && claude --permission-mode plan'

# tmux yarim: one session on the main worktree, three windows (nvim, claude, dev with client/driver/shop/admin panes)
tmux() {
  if [ "$1" != "yarim" ]; then command tmux "$@"; return; fi

  local s n=1 dir=~/projects/work/yarim-frontend-main
  local app

  # the session is "yarim" after the lowest free number, from 1: "1-yarim", "3-yarim"
  s=$(command tmux list-sessions -F '#S' 2>/dev/null | grep -E '^([0-9]+-)?yarim$' | head -n 1)

  if [ -z "$s" ]; then
    while command tmux list-sessions -F '#S' 2>/dev/null | grep -qE "^$n(-|\$)"; do n=$((n + 1)); done
    s="$n-yarim"

    # window 1: nvim
    command tmux new-session -d -s "$s" -n nvim -c "$dir"
    command tmux send-keys -t "$s" 'nvim' Enter

    # window 2: claude
    command tmux new-window -t "$s:" -n claude -c "$dir"
    command tmux send-keys -t "$s" 'claude' Enter

    # window 3: 2x2 grid of equal panes, each with its dev command typed (not run)
    command tmux new-window -t "$s:" -n dev -c "$dir"
    command tmux send-keys -t "$s" 'pnpm dev:client'
    for app in driver shop admin; do
      command tmux split-window -h -t "$s" -c "$dir"
      command tmux send-keys -t "$s" "pnpm dev:$app"
    done
    command tmux select-layout -t "$s" tiled
    command tmux select-pane -t "$s:dev.{top-left}"
    command tmux select-window -t "$s:^"
  fi

  if [ -n "$TMUX" ]; then command tmux switch-client -t "$s"; else command tmux attach -t "$s"; fi
}

# Fish-like suggestions and highlighting; highlighting goes last but for substring search
source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
source /usr/share/zsh/plugins/zsh-history-substring-search/zsh-history-substring-search.zsh
bindkey '^[[A' history-substring-search-up
bindkey '^[[B' history-substring-search-down

# "command not found" suggests the package that has it
source /usr/share/doc/pkgfile/command-not-found.zsh
