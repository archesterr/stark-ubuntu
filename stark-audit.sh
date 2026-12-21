#!/usr/bin/env bash
# Checks every Stark customization and reports what is / isn't applied. Changes nothing.
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
STARK="$HOME/.local/share/stark"
ok=0; bad=0
. "$(dirname "$0")/lib.sh" 2>/dev/null || . "$STARK/rollback/lib.sh"
[ -n "${STARK_SELECTED+x}" ] || { [ -s "$CFG/stark/components" ] && STARK_SELECTED=$(cat "$CFG/stark/components"); }
any() { for x in "$@"; do want "$x" && return 0; done; return 1; }
G=$'\e[38;2;238;186;64m'; D=$'\e[38;2;79;85;94m'; R=$'\e[0m'
pass() { printf '  %s✓%s %s\n' "$G" "$R" "$1"; ok=$((ok+1)); }
fail() { printf '  %s✗ %s%s  -> %s\n' "$D" "$1" "$R" "$2"; bad=$((bad+1)); }
check() { if eval "$2" >/dev/null 2>&1; then pass "$1"; else fail "$1" "$3"; fi; }
gs() { gsettings get "$@" 2>/dev/null; }

echo "${G}━━ DESKTOP ━━${R}"
any wallpaper wallpapers && check "Wallpaper"                 "gs org.gnome.desktop.background picture-uri | grep -qE \"stark-wallpaper|stark-breathe|/stark/current/\""      "run core/apply-stark.sh"
any wallpaper wallpapers && check "Wallpaper (dark mode)"     "gs org.gnome.desktop.background picture-uri-dark | grep -qE \"stark-wallpaper|stark-breathe|/stark/current/\"" "run core/apply-stark.sh"
any wallpaper wallpapers && check "Lock screen"               "gs org.gnome.desktop.screensaver picture-uri | grep -qE \"stark-wallpaper|/stark/current/\""     "run core/apply-stark.sh"
want desktop && check "Dark mode"                 "gs org.gnome.desktop.interface color-scheme | grep -q prefer-dark"          "run ubuntu/apply-ubuntu-theme.sh"
want desktop && check "Window theme = Stark"       "gs org.gnome.desktop.interface gtk-theme | grep -qx \"'Stark'\""            "run ubuntu/apply-ubuntu-theme.sh"
want desktop && check "Stark theme files"          "[ -f $HOME/.themes/Stark/gtk-3.0/gtk.css ]"                                  "run ubuntu/apply-ubuntu-theme.sh"
want desktop && check "Top bar / menus = Stark"    "gs org.gnome.shell.extensions.user-theme name | grep -qx \"'Stark'\""       "run ubuntu/apply-ubuntu-theme.sh"
want desktop && check "User Themes extension on"  "gnome-extensions list --enabled | grep -q user-theme"                       "gnome-extensions enable user-theme@gnome-shell-extensions.gcampax.github.com"
want desktop && check "GNOME apps (libadwaita)"   "grep -q STARK-THEME-START $CFG/gtk-4.0/gtk.css"                              "run ubuntu/apply-ubuntu-theme.sh"
want icons && check "Icons (Stark-Icons)"        "gs org.gnome.desktop.interface icon-theme | grep -qx \"'Stark-Icons'\" && [ -f $HOME/.local/share/icons/Stark-Icons/index.theme ]" "run icons-cursor/apply-icons-cursor.sh"
want cursor && check "Mouse cursor (Stark-Cursor)" "gs org.gnome.desktop.interface cursor-theme | grep -qx \"'Stark-Cursor'\" && [ -f $HOME/.local/share/icons/Stark-Cursor/cursors/left_ptr ]" "run icons-cursor/apply-icons-cursor.sh"
want sounds && check "Sounds (Stark theme)"        "gs org.gnome.desktop.sound theme-name | grep -qx \"'Stark'\" && [ -f $HOME/.local/share/sounds/Stark/stereo/bell.oga ]" "run desktop/apply-sounds.sh"
want wallpapers && check "Animated wallpaper (rotating or breathing)" "gs org.gnome.desktop.background picture-uri | grep -qE \"stark-breathe|/stark/current/\""  "jarvis wallpaper fetch   (or: desktop/apply-wallpaper-anim.sh)"
want wallpapers && check "Wallpapers fitted + rotating" "[ -n \"\$(ls -A $STARK/wallpapers 2>/dev/null)\" ] && systemctl --user is-enabled stark-wallpaper.timer" "jarvis wallpaper fetch && jarvis wallpaper on  (needs internet)"
want cursor && check "Cursor forced everywhere"    "grep -q Stark-Cursor $HOME/.config/environment.d/50-stark-cursor.conf" "run icons-cursor/apply-icons-cursor.sh"
want effects && check "Window effects profile"    "[ -f $CFG/burn-my-windows/profiles/stark.conf ] && [ -d $HOME/.local/share/gnome-shell/extensions/burn-my-windows@schneegans.github.com ]" "run desktop/apply-windows.sh (needs internet)"
check "Rollback tools installed"  "[ -x $STARK/rollback/stark-rollback.sh ] && ls $STARK/backup/2*/dconf.ini"   "run ./apply-everything.sh"
want dock && check "Dock colors"               "gs org.gnome.shell.extensions.dash-to-dock background-color | grep -qi 080a0c" "run extras/apply-extras.sh"
want avatar && check "Profile picture"           "busctl get-property org.freedesktop.Accounts /org/freedesktop/Accounts/User$(id -u) org.freedesktop.Accounts.User IconFile | grep -q . && cmp -s \$(busctl get-property org.freedesktop.Accounts /org/freedesktop/Accounts/User$(id -u) org.freedesktop.Accounts.User IconFile | cut -d'\"' -f2) $STARK/stark-avatar.png" "Settings > System > Users > pick $STARK/stark-avatar.png"
want gdm && check "Login screen (GDM)"        "readlink -f /usr/share/gnome-shell/gdm-theme.gresource | grep -q /Stark/"    "sudo gdm/apply-gdm.sh"

echo "${G}━━ TERMINAL ━━${R}"
if want terminal && command -v gnome-terminal >/dev/null; then
  for u in $(gs org.gnome.Terminal.ProfilesList list | tr -d "[]',"); do
    n=$(gs "org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:$u/" visible-name)
    check "Terminal profile $n palette" "gs org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:$u/ palette | grep -qE \"'#0b0d10', ?'#b3121b'\"" "run core/apply-stark.sh"
  done
fi
any bash zsh fish && check "jarvis command"     "[ -x $STARK/stark ] && $STARK/stark quip"           "run core/apply-shells.sh"
want zsh && has zsh && check "zsh: Stark (first line of .zshrc)" "head -1 $HOME/.zshrc | grep -q stark/stark.zsh" "run core/apply-shells.sh"
want bash && check "bash: Stark in .bashrc"  "grep -q stark/stark.bash $HOME/.bashrc"            "run core/apply-shells.sh"
want fish && has fish && check "fish: Stark in conf.d" "[ -f $CFG/fish/conf.d/stark.fish ]"     "run core/apply-shells.sh"
any bash zsh fish && check "Banner portrait / crest"    "[ ! -f $STARK/stark-portrait.png ] || command -v chafa"                         "sudo apt install -y chafa"
want p10k && check "Prompt colors (p10k)"      "grep -q p10k-stark.zsh $HOME/.zshrc"                                         "run core/apply-stark.sh"
want tmux && check "tmux"                      "grep -q stark.tmux $HOME/.tmux.conf"                                         "run core/apply-stark.sh"
want fastfetch && check "fastfetch config"          "[ -f $CFG/fastfetch/stark.jsonc ]"                                           "run core/apply-stark-apps.sh"

echo "${G}━━ APPS ━━${R}"
want btop && command -v btop >/dev/null && check "btop"  "grep -q '^color_theme = \"stark\"' $CFG/btop/btop.conf"            "run core/apply-stark-apps.sh"
want vim && command -v vim  >/dev/null && check "vim"   "grep -q '^\s*colorscheme stark' $HOME/.vimrc"                       "run core/apply-stark-apps.sh"
want bat && command -v bat  >/dev/null && check "bat"   "grep -q -- '--theme=ansi' \$(bat --config-file)"                  "run core/apply-stark-apps.sh"
want k9s && command -v k9s  >/dev/null && check "k9s"   "grep -q 'skin: stark' $CFG/k9s/config.yaml"                         "run core/apply-stark-apps.sh"
if want vscode && command -v code >/dev/null; then
  check "VS Code theme installed" "code --list-extensions | grep -qi stark-theme"                               "run core/apply-stark-apps.sh"
  check "VS Code theme active"    "grep -q '\"workbench.colorTheme\": *\"Stark\"' $CFG/Code/User/settings.json" "run core/apply-stark-apps.sh"
fi
want texteditor && command -v gnome-text-editor >/dev/null && check "Text Editor code colors" "gs org.gnome.TextEditor style-scheme | grep -q stark" "run extras/apply-extras.sh"
ff=$(ls -d $HOME/snap/firefox/common/.mozilla/firefox/*/chrome/userChrome.css $HOME/.mozilla/firefox/*/chrome/userChrome.css 2>/dev/null | head -1)
want firefox && command -v firefox >/dev/null && check "Firefox" "[ -n '$ff' ] && grep -q STARK-THEME '$ff'" "run extras/apply-extras.sh"
if want chrome && command -v google-chrome >/dev/null; then
  for p in "$CFG"/google-chrome/Default "$CFG"/google-chrome/Profile*; do
    [ -f "$p/Preferences" ] || continue
    check "Chrome $(basename "$p")" "grep -qs 'stark/chrome-theme' '$p/Preferences' '$p/Secure Preferences'" "chrome://extensions > Developer mode > Load unpacked > $STARK/chrome-theme"
  done
fi

echo
printf '%s%d Stark%s, %d not yet\n' "$G" "$ok" "$R" "$bad"
