#!/usr/bin/env bash
# Stark sound theme: tolling bells and dark drones for notifications, login, errors, USB, battery...
set -euo pipefail
cd "$(dirname "$0")"
ST="$HOME/.local/share/stark/state"; mkdir -p "$ST" "$HOME/.local/share/sounds"
cur=$(gsettings get org.gnome.desktop.sound theme-name)
[ -f "$ST/sound.prev" ] || [ "$cur" = "'Stark'" ] || echo "$cur" > "$ST/sound.prev"
rm -rf "$HOME/.local/share/sounds/Stark"; cp -r sounds/Stark "$HOME/.local/share/sounds/Stark"
gsettings set org.gnome.desktop.sound theme-name 'Stark'
echo "  ✓ sounds: Stark theme (play one: canberra-gtk-play -i message-new-instant   or   paplay ~/.local/share/sounds/Stark/stereo/bell.oga)"
