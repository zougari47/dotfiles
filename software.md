# Software to install on a fresh system

The starting set for a new install (CachyOS). Install the rest only when needed.

## Terminal setup

- `alacritty`: terminal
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
- Node.js through nvm, plus pnpm
- Rust through rustup

## AI

- Claude Code

## Setup after installing

- Link the configs with stow: nvim, tmux, alacritty, lazygit, git, claude
- Restore `~/.ssh/id_ovh` and the `Host yarimroot` block in `~/.ssh/config` from Bitwarden
- Take what is needed from `bashrc.backup`: starship, zoxide, nvm, the aliases, the `tmux yarim` function

## Maybe later

- Languages: bun, deno, go, python, java
- Apps: docker, wezterm, zed, chrome, dbeaver, tableplus, postman, supabase, ngrok, filezilla, figma
- Android: adb, scrcpy, eas-cli
- Media: vlc, mpv, obs, discord, telegram, blender
- Remote: rustdesk, teamviewer, localsend
- Other: virtualbox, wine, nmap, wireshark, mitmproxy
