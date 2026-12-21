#!/usr/bin/env bash
# Takes a restore point BEFORE Stark changes anything: every desktop setting (dconf) + the config files Stark touches.
# Restore it with: stark-rollback.sh restore-snapshot <folder>
set -uo pipefail
B="$HOME/.local/share/stark/backup"; TS=$(date +%Y%m%d-%H%M%S); D="$B/$TS"
mkdir -p "$D"
command -v dconf >/dev/null && dconf dump / > "$D/dconf.ini" 2>/dev/null || : > "$D/dconf.ini"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
{ for f in "$HOME/.zshrc" "$HOME/.p10k.zsh" "$HOME/.tmux.conf" "$HOME/.vimrc" "$HOME/.icons/default" "$CFG/btop" "$CFG/bat" "$CFG/k9s" \
           "$CFG/fastfetch" "$CFG/gtk-3.0" "$CFG/gtk-4.0" "$CFG/Code/User/settings.json" "$CFG/burn-my-windows" "$HOME/.themes"; do
    [ -e "$f" ] && echo "${f#/}"
  done
  find "$HOME/.mozilla/firefox" "$HOME/snap/firefox/common/.mozilla/firefox" -maxdepth 2 \( -name user.js -o -name chrome \) 2>/dev/null | sed 's|^/||'
} > "$D/files.list"
tar -czf "$D/files.tar.gz" -C / --ignore-failed-read -T "$D/files.list" 2>/dev/null
dconf_state=pre-stark; gsettings get org.gnome.desktop.interface gtk-theme 2>/dev/null | grep -qi stark && dconf_state="already-stark"
echo "$dconf_state" > "$D/STATE"
# the values Stark changes, as they were BEFORE Stark (only recorded once, and only if Stark isn't already applied)
O="$HOME/.local/share/stark/state/original-gsettings"
if [ "$dconf_state" = pre-stark ] && [ ! -f "$O" ]; then
  mkdir -p "$(dirname "$O")"
  while read -r sch key; do v=$(gsettings get "$sch" "$key" 2>/dev/null) && [ -n "$v" ] && [ "$v" != "''" ] && printf '%s|%s|%s\n' "$sch" "$key" "$v" >> "$O"; done <<'KEYS'
org.gnome.desktop.interface gtk-theme
org.gnome.desktop.interface icon-theme
org.gnome.desktop.interface cursor-theme
org.gnome.desktop.interface color-scheme
org.gnome.desktop.interface accent-color
org.gnome.desktop.background picture-uri
org.gnome.desktop.background picture-uri-dark
org.gnome.desktop.background picture-options
org.gnome.desktop.screensaver picture-uri
org.gnome.desktop.screensaver picture-options
org.gnome.shell.extensions.user-theme name
org.gnome.desktop.sound theme-name
KEYS
fi
echo "  ✓ restore point: $D  ($(du -sh "$D" | cut -f1), settings: $dconf_state)"
[ "$dconf_state" = already-stark ] && echo "    (Stark was already applied before this point, so it can't hold your pre-Stark look; the per-module rollback covers that.)"
# keep the 5 newest
ls -1d "$B"/2* 2>/dev/null | head -n -5 | xargs -r rm -rf
