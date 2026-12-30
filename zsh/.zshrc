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

# Prompt, and zoxide as cd: cd jumps to remembered folders by part of their name, cdi picks one with fzf
eval "$(starship init zsh)"
eval "$(zoxide init zsh --cmd cd)"

# Node through nvm
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && . "$NVM_DIR/bash_completion"

# pnpm
export PNPM_HOME="$HOME/.local/share/pnpm"
path=($PNPM_HOME $path)

# Aliases and functions (ls -> eza, cd -> z, chat, lan, tmux yarim, ...)
[ -f ~/dotfiles/scripts/Scripts/.aliases ] && source ~/dotfiles/scripts/Scripts/.aliases

# Tab after `git keep-only` (alias in ~/.gitconfig) offers local branches, minus the ones already typed.
# zsh's git completion calls a function named _git-<subcommand> when one exists.
_git-keep-only() {
  local -a typed
  typed=(${(b)words[2,CURRENT-1]} ${(b)words[CURRENT+1,-1]})
  __git_branch_names -F typed
}

# Fish-like suggestions and highlighting; highlighting goes last but for substring search
source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
source /usr/share/zsh/plugins/zsh-history-substring-search/zsh-history-substring-search.zsh
bindkey '^[[A' history-substring-search-up
bindkey '^[[B' history-substring-search-down
bindkey '^ ' autosuggest-accept   # Ctrl+Space accepts the grey suggestion (right arrow and End still do)

# "command not found" suggests the package that has it
source /usr/share/doc/pkgfile/command-not-found.zsh

# sharp (used by Astro) tries to compile itself when it finds the system's libvips,
# which CachyOS installs for appstream, and that fails.
# This makes it download its ready-made version instead.
export SHARP_IGNORE_GLOBAL_LIBVIPS=1
