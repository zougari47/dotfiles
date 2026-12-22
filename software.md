# Software to install on a fresh system

The starting set for a new install (CachyOS). Install the rest only when needed.

## Terminal setup

- `alacritty`: terminal
- `zsh`: shell, with oh-my-zsh, `zsh-autosuggestions`, `zsh-syntax-highlighting`, `zsh-history-substring-search` and `pkgfile`
- `tmux`
- `neovim`
- `lazygit`
- Hack Nerd Font: for icons in the terminal

## Command-line tools

- `git`
- `github-cli` (gh)
- `git-delta`: nicer git diffs
- `fzf`
- `ripgrep`
- `fd`
- `bat`
- `eza`
- `zoxide`
- `starship`: prompt
- `jq`
- `btop`
- `stow`: symlinks the configs from this repo into `~`
- `wl-clipboard`: needed by the `c2c` alias

## Languages

- `base-devel`: gcc, make, etc. Rust needs it to link, and Neovim plugins need it to build
- Node.js through nvm (loaded in `zsh/.zshrc`), plus pnpm
- Rust through rustup

## AI

- Claude Code

## Setup after installing

- Link the configs with stow: nvim, tmux, alacritty, lazygit, git, claude, gh-dash, zed, zsh
- Make zsh the login shell: `chsh -s /usr/bin/zsh`
- Restore `~/.ssh/id_ovh` and the `Host yarimroot` block in `~/.ssh/config` from Bitwarden

## Maybe later

- Languages: bun, deno, go, python, java
- Apps: docker, zed, chrome, dbeaver, tableplus, postman, supabase, ngrok, filezilla, figma
- Android: adb, scrcpy, eas-cli
- Media: vlc, mpv, obs, discord, telegram, blender
- Remote: rustdesk, teamviewer, localsend
- Other: virtualbox, wine, nmap, wireshark, mitmproxy
