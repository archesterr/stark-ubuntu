#!/usr/bin/env bash
# Stark extras: dock, GNOME Text Editor / gedit code colors, Firefox.
set -euo pipefail
trap 'echo "!! FAILED at apply-extras.sh line $LINENO: $BASH_COMMAND" >&2' ERR
cd "$(dirname "$0")"
. ../lib.sh

has_key() { gsettings list-keys "$1" 2>/dev/null | grep -qx "$2"; }

if want dock; then
echo "> Dock (gunmetal background, gold running dots)"
D=org.gnome.shell.extensions.dash-to-dock
if has_key $D custom-background-color; then
  gsettings set $D transparency-mode 'FIXED'
  gsettings set $D custom-background-color true
  gsettings set $D background-color '#080a0c'
  gsettings set $D background-opacity 0.85
  gsettings set $D custom-theme-customize-running-dots true
  gsettings set $D custom-theme-running-dots-color '#eeba40'
  gsettings set $D custom-theme-running-dots-border-color '#ce1926'
else
  echo "  Ubuntu Dock settings not found - skipped"
fi
fi

if want texteditor; then
echo "> Code colors for GNOME Text Editor and gedit"
for v in gtksourceview-5 gtksourceview-4; do
  mkdir -p "$HOME/.local/share/$v/styles"
  cp -f stark-gtksource.xml "$HOME/.local/share/$v/styles/stark.xml"
done
if has_key org.gnome.TextEditor style-scheme; then
  gsettings set org.gnome.TextEditor style-scheme 'stark'
  gsettings set org.gnome.TextEditor style-variant 'dark'
fi
has_key org.gnome.gedit.preferences.editor scheme && gsettings set org.gnome.gedit.preferences.editor scheme 'stark'
fi

if want firefox; then
echo "> Firefox (applies next time Firefox starts)"
found=0
for base in "$HOME/snap/firefox/common/.mozilla/firefox" "$HOME/.mozilla/firefox"; do
  [ -f "$base/profiles.ini" ] || continue
  while IFS= read -r p; do
    case "$p" in /*) dir="$p" ;; *) dir="$base/$p" ;; esac
    [ -d "$dir" ] || continue
    found=1
    mkdir -p "$dir/chrome"
    for f in userChrome.css userContent.css; do   # keep a pre-Stark copy of your own CSS (once)
      [ -f "$dir/chrome/$f" ] && [ ! -f "$dir/chrome/$f.pre-stark" ] && ! grep -qi stark "$dir/chrome/$f" && cp "$dir/chrome/$f" "$dir/chrome/$f.pre-stark" || true
    done
    cp -f firefox-userChrome.css "$dir/chrome/userChrome.css"
    cp -f firefox-userContent.css "$dir/chrome/userContent.css"
    touch "$dir/user.js"
    for pref in 'user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);' \
                'user_pref("browser.theme.content-theme", 0);' \
                'user_pref("browser.theme.toolbar-theme", 0);'; do
      grep -qxF "$pref" "$dir/user.js" || echo "$pref" >> "$dir/user.js"
    done
    echo "  profile: $dir"
  done < <(awk -F= '/^Path=/{print $2}' "$base/profiles.ini")
done
[ "$found" = 1 ] || echo "  no Firefox profile found - skipped"
fi
