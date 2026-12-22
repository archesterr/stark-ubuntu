#!/usr/bin/env bash
# jarvis doctor: checks the terminal banner, the stark command, the cursor and the wallpaper, and says how to fix what's wrong.
STARK="$HOME/.local/share/stark"; Z="$HOME/.zshrc"; ICONS="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
ok()  { printf '  \e[38;2;238;186;64m✓\e[0m %s\n' "$1"; }
bad() { printf '  \e[38;2;79;85;94m✗ %s\e[0m\n      -> %s\n' "$1" "$2"; }
t()   { if eval "$2" >/dev/null 2>&1; then ok "$1"; else bad "$1" "$3"; fi; }

echo "━━ THIS MACHINE ━━"
. "$(dirname "$(readlink -f "$0")")/lib.sh" 2>/dev/null || . "$STARK/rollback/lib.sh" 2>/dev/null
command -v sys_info >/dev/null && echo "  $(sys_info)"

echo "━━ TERMINAL ━━"
sh=$(basename "$(getent passwd "$USER" | cut -d: -f7)")
echo "  your login shell: $sh"
t "jarvis command installed"           "[ -x $STARK/stark ] && $STARK/stark quip"            "run ./apply-everything.sh again (pick your shell in the menu)"
t "jarvis on your PATH (for other shells)" "command -v jarvis || [ -x $HOME/.local/bin/jarvis ]" "log out and in once (Ubuntu adds ~/.local/bin to PATH at login)"
if command -v zsh >/dev/null; then
  t "zsh: Stark loads first in ~/.zshrc" "head -1 $Z 2>/dev/null | grep -q stark/stark.zsh"   "./apply-everything.sh --only zsh"
fi
t "bash: Stark in ~/.bashrc"          "grep -q stark/stark.bash $HOME/.bashrc"              "./apply-everything.sh --only bash"
if command -v fish >/dev/null; then
  t "fish: Stark in conf.d"           "[ -f \${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d/stark.fish ]" "./apply-everything.sh --only fish"
fi
t "chafa (for the portrait)"         "command -v chafa"                                  "sudo apt install -y chafa"
t "portrait picture"                 "[ -f $STARK/stark-portrait.png ]"                    "jarvis wallpaper fetch && jarvis portrait   (or put your own at $STARK/stark-portrait.png)"
t "stark not turned off"              "[ ! -f \${XDG_CONFIG_HOME:-$HOME/.config}/stark/off ]" "jarvis on"

echo "━━ CURSOR ━━"
cur=$(gsettings get org.gnome.desktop.interface cursor-theme 2>/dev/null | tr -d "'")
t "cursor theme set to Stark-Cursor (is: ${cur:-?})" "[ \"$cur\" = Stark-Cursor ]"            "gsettings set org.gnome.desktop.interface cursor-theme Stark-Cursor"
t "cursor files installed"           "[ -f $ICONS/Stark-Cursor/cursors/left_ptr ]"      "run icons-cursor/apply-icons-cursor.sh"
t "no other cursor forced by the environment" "[ -z \"\${XCURSOR_THEME:-}\" ] || [ \"\${XCURSOR_THEME:-}\" = Stark-Cursor ]" "XCURSOR_THEME=\$XCURSOR_THEME is set in this session: log out and in (the installer wrote ~/.config/environment.d/50-stark-cursor.conf)"
t "GTK settings.ini agree"           "! grep -hs '^gtk-cursor-theme-name=' ~/.config/gtk-3.0/settings.ini ~/.config/gtk-4.0/settings.ini | grep -qv Stark-Cursor" "run icons-cursor/apply-icons-cursor.sh"
echo "  session: ${XDG_SESSION_TYPE:-unknown}. Some apps only pick up a new cursor after you log out and back in."

echo "━━ WINDOW EFFECTS ━━"
BMW=burn-my-windows@schneegans.github.com
t "Burn My Windows installed"        "[ -d $HOME/.local/share/gnome-shell/extensions/$BMW ] || [ -d /usr/share/gnome-shell/extensions/$BMW ]" "bash desktop/apply-windows.sh   (needs internet)"
t "enabled in your settings"         "gsettings get org.gnome.shell enabled-extensions | grep -q $BMW" "gnome-extensions enable $BMW"
t "running in this session"          "gnome-extensions info $BMW 2>/dev/null | grep -qiE 'state: *(active|enabled)'" "log out and back in once (Wayland only loads new extensions at login)"
t "user extensions allowed"          "[ \"\$(gsettings get org.gnome.shell disable-user-extensions)\" = false ]" "gsettings set org.gnome.shell disable-user-extensions false"
t "animations on"                    "[ \"\$(gsettings get org.gnome.desktop.interface enable-animations)\" = true ]" "gsettings set org.gnome.desktop.interface enable-animations true"
t "Stark effect profile"             "[ -f \${XDG_CONFIG_HOME:-$HOME/.config}/burn-my-windows/profiles/stark.conf ]" "bash desktop/apply-windows.sh"

echo "━━ WALLPAPER ━━"
t "wallpapers downloaded"            "[ -n \"\$(ls -A $STARK/wallpapers 2>/dev/null)\" ]" "jarvis wallpaper fetch"
t "rotation timer"                   "systemctl --user is-enabled stark-wallpaper.timer" "jarvis wallpaper on"
[ -x "$STARK/stark-wallpaper" ] && "$STARK/stark-wallpaper" status | sed 's/^/  /'
