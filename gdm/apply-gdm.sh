#!/usr/bin/env bash
# Stark login screen (GDM). Run with: sudo ./apply-gdm.sh
# Uses Ubuntu's own switch (update-alternatives), so undo is one command - see undo-gdm.sh.
set -euo pipefail
cd "$(dirname "$0")"
[ "$(id -u)" = 0 ] || { echo "Run with sudo: sudo ./apply-gdm.sh"; exit 1; }

YARU=/usr/share/gnome-shell/theme/Yaru/gnome-shell-theme.gresource
STARK=/usr/share/gnome-shell/theme/Stark/gnome-shell-theme.gresource
LINK=/usr/share/gnome-shell/gdm-theme.gresource

# safety checks before touching anything
[ -f "$YARU" ] || { echo "Ubuntu's login theme not found at $YARU - stopping, nothing changed."; exit 1; }
gresource list gnome-shell-theme.gresource >/dev/null || { echo "Stark login theme file is damaged - stopping, nothing changed."; exit 1; }
missing=$(comm -23 <(gresource list "$YARU" | sort) <(gresource list gnome-shell-theme.gresource | sort) || true)
if [ -n "$missing" ]; then
  echo "Your Ubuntu login theme has parts the Stark version lacks (newer Yaru?) - stopping, nothing changed:"
  echo "$missing" | head; exit 1
fi
ver=$(dpkg-query -W -f='${Version}' yaru-theme-gnome-shell 2>/dev/null || echo unknown)
[ "$ver" = "24.04.2-0ubuntu1" ] || echo "Note: built from Yaru 24.04.2-0ubuntu1, you have $ver - all parts present, continuing."

install -D -m 644 gnome-shell-theme.gresource "$STARK"
update-alternatives --install "$LINK" gdm-theme.gresource "$STARK" 50 >/dev/null
update-alternatives --set gdm-theme.gresource "$STARK"

echo "Done: login screen now uses $(readlink -f "$LINK")"
echo "You'll see it next time you log out or restart."
echo
echo "If the login screen ever looks wrong: press Ctrl+Alt+F3, log in as text, and run:"
echo "  sudo update-alternatives --set gdm-theme.gresource $YARU && sudo systemctl restart gdm3"
