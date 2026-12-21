#!/usr/bin/env bash
# "Breathing" wallpaper: the gold smoke slowly brightens and fades (GNOME slideshow, no extension, ~no CPU).
# Lock screen stays static. Turn off any time: ./apply-wallpaper-anim.sh --off
set -euo pipefail
cd "$(dirname "$0")"
STARK="$HOME/.local/share/stark"; ANIM="$STARK/anim"; ST="$STARK/state"; mkdir -p "$ANIM" "$ST"
BASE="$STARK/stark-wallpaper-3840x1080.jpg"; [ -f "$BASE" ] || BASE="$(dirname "$PWD")/core/stark-wallpaper-3840x1080.jpg"
STATIC="file://$STARK/stark-wallpaper-3840x1080.jpg"
set_wall() { gsettings set org.gnome.desktop.background picture-uri "$1"; gsettings set org.gnome.desktop.background picture-uri-dark "$1"
             gsettings set org.gnome.desktop.background picture-options 'spanned'; }
if [ "${1:-}" = "--off" ]; then set_wall "$STATIC"; echo "  ✓ wallpaper: static"; exit 0; fi

[ -x "$STARK/stark-wallpaper" ] && "$STARK/stark-wallpaper" off >/dev/null 2>&1 || true   # one or the other
cp -f "$BASE" "$ANIM/base.jpg"; cp -f anim/stark-wallpaper-pulse.jpg "$ANIM/pulse.jpg"; if ls ../art/wallpaper.* >/dev/null 2>&1; then   # your own wallpaper: derive its brighter "breath" (needs python3-pil, else it stays still)
  python3 -c 'import sys;from PIL import Image,ImageEnhance as E;E.Brightness(Image.open(sys.argv[1]).convert("RGB")).enhance(1.4).save(sys.argv[2],quality=92)' "$ANIM/base.jpg" "$ANIM/pulse.jpg" 2>/dev/null || cp -f "$ANIM/base.jpg" "$ANIM/pulse.jpg"
fi
chmod 644 "$ANIM"/*
cat > "$ANIM/stark-breathe.xml" <<XML
<background>
  <starttime><year>2026</year><month>1</month><day>1</day><hour>0</hour><minute>0</minute><second>0</second></starttime>
  <static><duration>7.0</duration><file>$ANIM/base.jpg</file></static>
  <transition type="overlay"><duration>6.0</duration><from>$ANIM/base.jpg</from><to>$ANIM/pulse.jpg</to></transition>
  <static><duration>3.0</duration><file>$ANIM/pulse.jpg</file></static>
  <transition type="overlay"><duration>6.0</duration><from>$ANIM/pulse.jpg</from><to>$ANIM/base.jpg</to></transition>
</background>
XML
xmllint --noout "$ANIM/stark-breathe.xml" 2>/dev/null || true
cur=$(gsettings get org.gnome.desktop.background picture-uri)
[ -f "$ST/wallpaper.prev" ] || [[ "$cur" == *stark-breathe* ]] || echo "$cur" > "$ST/wallpaper.prev"
set_wall "file://$ANIM/stark-breathe.xml"
echo "  ✓ wallpaper: breathing gold mist  (static again: desktop/apply-wallpaper-anim.sh --off)"
