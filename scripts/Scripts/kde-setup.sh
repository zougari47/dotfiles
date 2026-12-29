#!/usr/bin/env bash
# Apply my KDE Plasma settings on a fresh install. Safe to run more than once.
#   - bottom panel auto-hides until the mouse reaches the screen edge
#   - 3 virtual desktops, switched with Meta+H, Meta+J, Meta+K
#   - no slide animation when switching desktops
#   - Ctrl+Alt+T opens Alacritty (maximized by its own config: startup_mode in alacritty.toml)
#   - login starts with no apps reopened from the last session
# Log out and back in after running it: the shortcuts load at login.
set -euo pipefail

# Panel: auto-hide (applied live through plasmashell's scripting API).
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
  panels().forEach(function (p) {
    if (p.location == "bottom") p.hiding = "autohide";
  });
'
echo "panel: auto-hide on"

# Virtual desktops: make sure there are 3 (KWin saves them to kwinrc itself).
want=3
count=$(qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.count)
while (( count < want )); do
  qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.createDesktop "$count" "Desktop $((count + 1))"
  count=$((count + 1))
done
echo "desktops: $count"

# Desktop switch animation: turn off the Slide effect, then reload KWin's config.
kwriteconfig6 --file kwinrc --group Plugins --key slideEnabled false
qdbus6 org.kde.KWin /KWin reconfigure
echo "slide animation: off"

# Login: start with an empty session. Apps in Autostart still launch.
kwriteconfig6 --file ksmserverrc --group General --key loginMode emptySession
echo "session restore: off"

# Shortcuts: Meta+H/J/K switch to desktop 1/2/3. Ctrl+F1..F3 are kept too.
# Value format: <active keys>,<default keys>,<name>; several keys are tab-separated.
keys=(H J K)
for i in 1 2 3; do
  kwriteconfig6 --file kglobalshortcutsrc --group kwin --key "Switch to Desktop $i" \
    "Meta+${keys[i-1]}"$'\t'"Ctrl+F$i,Ctrl+F$i"$'\t'"Meta+F$i,Switch to Desktop $i"
done
# Ctrl+Alt+T: open Alacritty. App shortcuts live under [services][<desktop file>].
kwriteconfig6 --file kglobalshortcutsrc --group services --group Alacritty.desktop --key _launch "Ctrl+Alt+T"

echo "shortcuts: Meta+H/J/K and Ctrl+Alt+T written; log out and back in to load them"
