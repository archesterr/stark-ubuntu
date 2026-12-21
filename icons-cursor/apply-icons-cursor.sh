#!/usr/bin/env bash
# Installs the Stark icon theme (gold/dark-iron Yaru) and/or the Stark cursor (glowing gold outline). Run without sudo.
set -euo pipefail
cd "$(dirname "$0")"
. ../lib.sh
ICONS="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
STATE="$HOME/.local/share/stark/icons-cursor.prev"
mkdir -p "$ICONS" "$(dirname "$STATE")"

# remember what was set before (only the first time) so undo can restore it
if [ ! -f "$STATE" ]; then
  { echo "icon=$(gsettings get org.gnome.desktop.interface icon-theme)"
    echo "cursor=$(gsettings get org.gnome.desktop.interface cursor-theme)"; } > "$STATE"
fi
install_theme() {
  rm -rf "$ICONS/$1"; cp -a "$1" "$ICONS/$1"
  find "$ICONS/$1" -type d -exec chmod 755 {} +; find "$ICONS/$1" -type f -exec chmod 644 {} +
}

if want icons; then
  install_theme Stark-Icons
  gtk-update-icon-cache -f -t "$ICONS/Stark-Icons" >/dev/null 2>&1 || true
  gsettings set org.gnome.desktop.interface icon-theme 'Stark-Icons'
  echo "  ✓ icons: Stark-Icons"
fi

if want cursor; then
  install_theme Stark-Cursor
  # legacy / Xwayland apps read the default cursor from ~/.icons/default
  mkdir -p "$HOME/.icons/default"
  [ -f "$HOME/.icons/default/index.theme" ] && [ ! -f "$HOME/.icons/default/index.theme.pre-stark" ] \
    && ! grep -q Stark-Cursor "$HOME/.icons/default/index.theme" \
    && cp "$HOME/.icons/default/index.theme" "$HOME/.icons/default/index.theme.pre-stark"
  printf '[Icon Theme]\nName=Default\nInherits=Stark-Cursor\n' > "$HOME/.icons/default/index.theme"
  gsettings set org.gnome.desktop.interface cursor-theme 'Adwaita'; sleep 0.5     # a real change makes running apps reload it
  gsettings set org.gnome.desktop.interface cursor-theme 'Stark-Cursor'
  # Make it stick everywhere: GTK settings files and the login-session environment can override gsettings
  size=$(gsettings get org.gnome.desktop.interface cursor-size 2>/dev/null | grep -o '[0-9]\+' | head -1 || true); size=${size:-24}
  setini() {  # key value file
    local f=$3; mkdir -p "$(dirname "$f")"; [ -f "$f" ] || printf '[Settings]\n' > "$f"
    [ -f "$f.pre-stark" ] || cp "$f" "$f.pre-stark"
    grep -q '^\[Settings\]' "$f" || printf '[Settings]\n' >> "$f"
    if grep -q "^$1=" "$f"; then sed -i "s|^$1=.*|$1=$2|" "$f"; else sed -i "/^\[Settings\]/a $1=$2" "$f"; fi
  }
  for v in 3.0 4.0; do setini gtk-cursor-theme-name Stark-Cursor "$HOME/.config/gtk-$v/settings.ini"; done
  mkdir -p "$HOME/.config/environment.d"
  printf 'XCURSOR_THEME=Stark-Cursor\nXCURSOR_SIZE=%s\n' "$size" > "$HOME/.config/environment.d/50-stark-cursor.conf"
  echo "  ✓ cursor: Stark-Cursor"
  if [ -n "${XCURSOR_THEME:-}" ] && [ "$XCURSOR_THEME" != Stark-Cursor ]; then echo "  ! this session still has XCURSOR_THEME=$XCURSOR_THEME - log out and in once"
  else echo "  (the cursor changes in most apps at once; log out and in once so all of them, and the desktop itself, use it)"; fi
fi
