#!/usr/bin/env bash
# Restores the icon/cursor theme you had before Stark and removes the Stark copies.
set -euo pipefail
STATE="$HOME/.local/share/stark/icons-cursor.prev"
icon="'Yaru-viridian'"; cursor="'Yaru'"
if [ -f "$STATE" ]; then icon=$(sed -n 's/^icon=//p' "$STATE"); cursor=$(sed -n 's/^cursor=//p' "$STATE"); fi
gsettings set org.gnome.desktop.interface icon-theme   "${icon//\'/}"
gsettings set org.gnome.desktop.interface cursor-theme "${cursor//\'/}"
ICONS="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
rm -rf "$ICONS/Stark-Icons" "$ICONS/Stark-Cursor"
if [ -f "$HOME/.icons/default/index.theme.pre-stark" ]; then mv "$HOME/.icons/default/index.theme.pre-stark" "$HOME/.icons/default/index.theme"
else rm -f "$HOME/.icons/default/index.theme"; fi
rm -f "$HOME/.config/environment.d/50-stark-cursor.conf"
for v in 3.0 4.0; do f="$HOME/.config/gtk-$v/settings.ini"
  [ -f "$f.pre-stark" ] && mv -f "$f.pre-stark" "$f"; done
rm -f "$STATE"; echo "  ✓ icons/cursor restored"
