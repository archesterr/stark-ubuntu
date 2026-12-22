#!/usr/bin/env bash
# Stark login screen (GDM). Run with: sudo ./apply-gdm.sh        (sudo ./apply-gdm.sh --build-only FILE: just build, change nothing)
# Built from the login theme of THIS Ubuntu when it can (so it matches your GNOME version), else the shipped copy.
# Uses Ubuntu's own switch (update-alternatives), so undo is one command - see undo-gdm.sh.
set -euo pipefail
cd "$(dirname "$0")"
ROOT=$(cd .. && pwd); KIT=Stark; kit=stark
if [ "${1:-}" = --build-only ]; then OUT=$2; python3 -I "$ROOT/tools/build_${kit}_assets.py" gdm "$OUT" "$ROOT/gdm/${kit}-login.jpg"; exit $?; fi
[ "$(id -u)" = 0 ] || { echo "Run with sudo: sudo ./apply-gdm.sh"; exit 1; }

LINK=/usr/share/gnome-shell/gdm-theme.gresource
MINE=/usr/share/gnome-shell/theme/$KIT/gnome-shell-theme.gresource
if ! update-alternatives --query gdm-theme.gresource >/dev/null 2>&1; then
  echo "This Ubuntu has no switchable login theme (gdm-theme.gresource) - login screen left as it is, nothing changed."; exit 0
fi
BASE=$(python3 -I -c 'import sys; sys.path.insert(0, sys.argv[1]); import yaru_host as H; print(H.gdm_source(avoid=(sys.argv[2],)) or "")' "$ROOT/tools" "$KIT")
[ -n "$BASE" ] || { echo "Ubuntu's own login theme not found - stopping, nothing changed."; exit 1; }

T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
if ! command -v glib-compile-resources >/dev/null 2>&1; then
  echo "  installing libglib2.0-dev-bin (needed to build the login theme for your Ubuntu)..."
  apt-get install -y libglib2.0-dev-bin >/dev/null 2>&1 || true
fi
if command -v glib-compile-resources >/dev/null 2>&1 && python3 -I "$ROOT/tools/build_${kit}_assets.py" gdm "$T/g.gresource" "$ROOT/gdm/${kit}-login.jpg" >/dev/null 2>&1; then
  USE=$T/g.gresource; echo "  built from your Ubuntu's login theme: $BASE"
else
  USE=gnome-shell-theme.gresource; echo "  (couldn't rebuild for your Ubuntu - using the shipped copy, made from Ubuntu 24.04)"
  missing=$(comm -23 <(gresource list "$BASE" | sort) <(gresource list "$USE" | sort) || true)
  if [ -n "$missing" ]; then
    echo "Your Ubuntu's login theme has parts the shipped copy lacks - stopping, login screen unchanged:"; echo "$missing" | head -5
    echo "Fix: sudo apt install libglib2.0-dev-bin python3-pil   then run this again (it will build for your version)."; exit 1
  fi
fi
gresource list "$USE" >/dev/null || { echo "Login theme file is damaged - stopping, nothing changed."; exit 1; }

install -D -m 644 "$USE" "$MINE"
update-alternatives --install "$LINK" gdm-theme.gresource "$MINE" 50 >/dev/null
update-alternatives --set gdm-theme.gresource "$MINE"
echo "Done: login screen now uses $(readlink -f "$LINK")"
echo "You'll see it next time you log out or restart."
echo
echo "If the login screen ever looks wrong: press Ctrl+Alt+F3, log in as text, and run:"
echo "  sudo update-alternatives --set gdm-theme.gresource $BASE && sudo systemctl restart gdm3"
