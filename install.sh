#!/usr/bin/env bash
# Set up a fresh CachyOS install from this repo. Safe to run more than once:
# every step skips what is already done.
#
#   git clone git@github.com:zougari47/dotfiles.git ~/dotfiles && ~/dotfiles/install.sh
#
# Not done here, do them by hand afterwards:
#   - gh auth login
#   - restore ~/.ssh/id_ovh and the "Host yarimroot" block of ~/.ssh/config from Bitwarden
#   - log out and back in (new login shell, docker and libvirt groups, KDE shortcuts)
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STOW_PACKAGES=(nvim tmux alacritty lazygit git claude gh-dash zed zsh)
NVM_VERSION="v0.42.0"
NODE_VERSION="26"

step() { printf '\n\033[1;35m==> %s\033[0m\n' "$1"; }

step "Packages (pacman)"
sudo pacman -S --needed \
  alacritty tmux neovim lazygit ttf-hack-nerd \
  zsh oh-my-zsh-git zsh-autosuggestions zsh-syntax-highlighting zsh-history-substring-search pkgfile \
  git github-cli git-delta fzf ripgrep fd bat eza zoxide starship jq btop stow wl-clipboard tealdeer duf \
  base-devel rustup bun docker docker-compose docker-buildx \
  localsend android-tools scrcpy chromium vlc vlc-plugins-all obsidian rustdesk
sudo pkgfile --update   # the database behind "command not found" suggestions

step "Configs (stow)"
# If stow stops on "existing target", a real file is in the way (often ~/.zshrc):
# move it aside and run this script again.
stow --dir="$DOTFILES" --target="$HOME" "${STOW_PACKAGES[@]}"

step "Shell: zsh"
if [ "$(getent passwd "$USER" | cut -d: -f7)" != /usr/bin/zsh ]; then
  chsh -s /usr/bin/zsh
else
  echo "already the login shell"
fi

step "Node.js (nvm) and pnpm"
export NVM_DIR="$HOME/.nvm"
if [ ! -s "$NVM_DIR/nvm.sh" ]; then
  # PROFILE=/dev/null: do not let the installer edit a shell rc, .zshrc already loads nvm
  curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/$NVM_VERSION/install.sh" | PROFILE=/dev/null bash
fi
set +u   # nvm.sh reads unset variables
. "$NVM_DIR/nvm.sh"
nvm install "$NODE_VERSION"
set -u
command -v pnpm >/dev/null || npm install -g pnpm

step "Agent skills"
# Downloaded with the skills CLI (https://skills.sh); the files are not kept in this repo.
# --skill '*': every skill of the source repo.
# -g: for every project (~/.agents/skills), -a claude-code: linked into ~/.claude/skills,
# -y: no wizard. Symlink is the default install mode, so there is nothing to answer.
if grep -q '"mattpocock/skills"' "$HOME/.agents/.skill-lock.json" 2>/dev/null; then
  echo "already installed (update with: npx skills update -g)"
else
  npx --yes skills add mattpocock/skills -g -a claude-code -y --skill '*'
  npx --yes skills add vercel-labs/skills -g -a claude-code -y --skill find-skills
fi

step "Rust"
# rustup is the pacman package, so not the curl installer from rustup.rs
rustup default stable

step "Claude Code"
if [ -x "$HOME/.local/bin/claude" ]; then
  echo "already installed"
else
  curl -fsSL https://claude.ai/install.sh | bash
fi

step "Docker"
sudo systemctl enable --now docker.service
# The docker group lets docker run without sudo, from the next login on. It is equivalent to root
# access: fine on a personal machine, not on a shared one. -a keeps the other groups (wheel, ...).
sudo usermod -aG docker "$USER"

step "Virtual machines (virt-manager)"
# KVM is already in the kernel. edk2-ovmf (UEFI) and swtpm (TPM) are what Windows 11 asks for.
sudo pacman -S --needed qemu-desktop libvirt virt-manager dnsmasq edk2-ovmf swtpm
sudo systemctl enable --now libvirtd.socket   # libvirtd itself starts when virt-manager connects
# VMs without a password prompt, from the next login on. Close to root access, like docker.
sudo usermod -aG libvirt "$USER"
# The NAT network of the VMs
sudo virsh net-autostart default
sudo virsh net-list --name | grep -qx default || sudo virsh net-start default
# ufw (on by default in CachyOS) would otherwise block the VMs from DHCP, DNS and the internet
sudo ufw allow in on virbr0 to any port 67 proto udp
sudo ufw allow in on virbr0 to any port 53
sudo ufw route allow in on virbr0

step "gh-dash"
if gh extension list 2>/dev/null | grep -q dlvhdr/gh-dash; then
  echo "already installed"
else
  gh extension install dlvhdr/gh-dash || echo "skipped: run 'gh auth login', then this script again"
fi

step "Default browser"
# Nothing sets one on a fresh system, so links open in the first browser by name: Chromium.
# A desktop preference that is not KDE-specific (xdg-settings works on any desktop), so it is
# here and not in kde-setup.sh. If more preferences like this pile up, move them to their own script.
xdg-settings set default-web-browser firefox.desktop

step "Projects folders"
mkdir -p "$HOME"/projects/{oss,personal,work,client}

step "KDE Plasma"
if [ "${XDG_CURRENT_DESKTOP:-}" = KDE ]; then
  bash "$DOTFILES/scripts/Scripts/kde-setup.sh"
else
  echo "skipped: not in a KDE session"
fi

step "Done"
echo "Left to do by hand: gh auth login, SSH keys from Bitwarden, then log out and back in."
