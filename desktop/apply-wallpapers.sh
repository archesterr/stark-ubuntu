#!/usr/bin/env bash
# Reads your monitors, downloads ~10 Iron Man wallpapers that fit them, and changes the wallpaper at random.
# Env: STARK_WALLPAPERS=0 skips the download (default 10)   STARK_WALL_MINUTES=30 how often it changes
set -euo pipefail
cd "$(dirname "$0")"
STARK="$HOME/.local/share/stark"; W="$STARK/stark-wallpaper"; ART="$(cd .. && pwd)/art"
mkdir -p "$STARK/wallpapers"
cp -f stark-wallpaper "$W"; chmod +x "$W"
python3 -c 'import PIL' 2>/dev/null || echo "  (to fit pictures to any screen layout: sudo apt install -y python3-pil)"

# your own pictures from art/ join the rotation
for f in "$ART"/wallpaper.{jpg,jpeg,png}; do [ -f "$f" ] && cp -f "$f" "$STARK/wallpapers/own-wallpaper.${f##*.}"; done

[ "${STARK_WALLPAPERS:-10}" -gt 0 ] && { "$W" fetch "${STARK_WALLPAPERS:-10}" || true; }

if [ -n "$(ls -A "$STARK/wallpapers" 2>/dev/null)" ]; then
  "$W" rotate && "$W" on "${STARK_WALL_MINUTES:-30}"
  [ -f "$STARK/stark-portrait.png" ] || "$W" portrait || true     # banner portrait, only if you have none yet
  echo "  ✓ wallpapers fitted to your screens, changing at random (now: jarvis wallpaper | stop: jarvis wallpaper off)"
else
  echo "  no wallpapers downloaded (retry later: jarvis wallpaper fetch)"; exit 3
fi
