#!/usr/bin/env bash
# Undo Stark, all of it or one piece at a time.  stark-rollback.sh help
set -uo pipefail
STARK="$HOME/.local/share/stark"; ST="$STARK/state"; CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
HERE="$(cd "$(dirname "$0")" && pwd)"
DRY=0; FACTORY=0; WALL=0; PURGE=0; FAILS=0
UUID='burn-my-windows@schneegans.github.com'
say() { printf '  %s\n' "$*"; }
run() { if [ "$DRY" = 1 ]; then say "[dry-run] $*"; else "$@" 2>/dev/null || return 1; fi; }
gsreset() { run gsettings reset "$@" || true; }
restore() {  # put back <file>.pre-stark; the current version is kept as <file>.before-rollback
  local f="$1"
  if [ -f "$f.pre-stark" ]; then
    [ -f "$f" ] && run cp -f "$f" "$f.before-rollback"; run cp -f "$f.pre-stark" "$f"; say "restored $f"
  fi
}
origset() {  # put a setting back to its recorded pre-Stark value; returns 1 if none was recorded
  local line; line=$(grep -F "$1|$2|" "$ST/original-gsettings" 2>/dev/null | head -1) || return 1
  [ -n "$line" ] || return 1; run gsettings set "$1" "$2" "${line#*|*|}"
}
pyset() { python3 - "$1" "$2" <<'PY'
import ast, sys
u, l = sys.argv[1], ast.literal_eval(sys.argv[2].replace("@as ", ""))
print([x for x in l if x != u])
PY
}

m_magic() {   # the stark command + Stark in bash, zsh and fish
  local f
  for f in "$HOME/.zshrc" "$HOME/.bashrc"; do
    [ -f "$f" ] && [ "$DRY" = 0 ] && sed -i -e '\|\.local/share/stark/stark\.zsh|d' -e '\|\.local/share/stark/stark\.bash|d' -e '\|stark-banner\.zsh|d' "$f"
  done
  run rm -f "$STARK/stark" "$STARK/stark-env.sh" "$STARK/stark.zsh" "$STARK/stark.bash" \
    "$HOME/.local/bin/stark" "$HOME/.local/bin/jarvis" "$CFG/fish/conf.d/stark.fish" "$CFG/stark/off" "$CFG/stark/no-anim"
  local OTHER   # the other character kits: their lines come back
  for f in "$HOME/.zshrc" "$HOME/.bashrc"; do [ -f "$f" ] && [ "$DRY" = 0 ] && sed -i "s|^# paused by stark-ubuntu: ||" "$f"; done
  for OTHER in doom interstellar; do [ -f "$CFG/fish/conf.d/$OTHER.fish.paused" ] && run mv -f "$CFG/fish/conf.d/$OTHER.fish.paused" "$CFG/fish/conf.d/$OTHER.fish"; done
  say "stark command and shell magic removed from bash, zsh and fish (open a new terminal)"
}
m_sounds() {
  local prev; prev=$(cat "$ST/sound.prev" 2>/dev/null | tr -d "'")
  if [ -n "$prev" ]; then run gsettings set org.gnome.desktop.sound theme-name "$prev"; else gsettings reset org.gnome.desktop.sound theme-name 2>/dev/null; fi
  run rm -rf "$HOME/.local/share/sounds/Stark" "$ST/sound.prev"; say "sound theme restored"
}
m_windows() {
  local list
  if [ -f "$ST/windows.installed-by-stark" ]; then
    run gnome-extensions disable "$UUID"; run gnome-extensions uninstall "$UUID"; run rm -f "$ST/windows.installed-by-stark"
  fi
  if [ -f "$ST/windows.enabled-by-stark" ]; then
    list=$(gsettings get org.gnome.shell enabled-extensions 2>/dev/null) && run gsettings set org.gnome.shell enabled-extensions "$(pyset "$UUID" "$list")"
    run rm -f "$ST/windows.enabled-by-stark"
  fi
  local P="$CFG/burn-my-windows/profiles"
  run rm -f "$P/stark.conf"
  if [ -d "$P.pre-stark" ]; then run mv "$P.pre-stark"/*.conf "$P/" ; run rmdir "$P.pre-stark"; fi
  say "window effects removed"
}
m_wallpaper_anim() {
  local prev; prev=$(cat "$ST/wallpaper.prev" 2>/dev/null)
  [ -n "$prev" ] || prev="'file://$STARK/stark-wallpaper-3840x1080.jpg'"
  if gsettings get org.gnome.desktop.background picture-uri 2>/dev/null | grep -q stark-breathe; then
    run gsettings set org.gnome.desktop.background picture-uri "${prev//\'/}"
    run gsettings set org.gnome.desktop.background picture-uri-dark "${prev//\'/}"
  fi
  run rm -rf "$STARK/anim" "$ST/wallpaper.prev"; say "wallpaper is static again"
}
m_wallpapers() {
  [ -x "$STARK/stark-wallpaper" ] && run "$STARK/stark-wallpaper" off
  if gsettings get org.gnome.desktop.background picture-uri 2>/dev/null | grep -q '/stark/current/'; then
    local prev; prev=$(cat "$ST/wallpaper.prev" 2>/dev/null); [ -n "$prev" ] || prev="'file://$STARK/stark-wallpaper-3840x1080.jpg'"
    run gsettings set org.gnome.desktop.background picture-uri "${prev//\'/}"
    run gsettings set org.gnome.desktop.background picture-uri-dark "${prev//\'/}"
    run gsettings set org.gnome.desktop.screensaver picture-uri "${prev//\'/}"
  fi
  run rm -rf "$STARK/current"; say "wallpaper rotation off (downloaded pictures stay in $STARK/wallpapers; --purge deletes them)"
}
m_apps() { run rm -rf "$STARK/app-themes"; say "app theme files removed (switch Telegram/Obsidian themes back in the apps themselves)"; }
m_icons_cursor() {
  if [ "$DRY" = 1 ]; then say "[dry-run] undo-icons-cursor.sh"; else bash "$HERE/undo-icons-cursor.sh"; fi
  origset org.gnome.desktop.interface icon-theme || true; origset org.gnome.desktop.interface cursor-theme || true
}
m_extras() {
  local D=org.gnome.shell.extensions.dash-to-dock k
  for k in transparency-mode custom-background-color background-color background-opacity custom-theme-customize-running-dots custom-theme-running-dots-color custom-theme-running-dots-border-color; do gsreset $D $k; done
  gsreset org.gnome.TextEditor style-scheme; gsreset org.gnome.TextEditor style-variant; gsreset org.gnome.gedit.preferences.editor scheme
  run rm -f "$HOME/.local/share/gtksourceview-5/styles/stark.xml" "$HOME/.local/share/gtksourceview-4/styles/stark.xml"
  local base dir f
  for base in "$HOME/snap/firefox/common/.mozilla/firefox" "$HOME/.mozilla/firefox"; do
    [ -f "$base/profiles.ini" ] || continue
    while IFS= read -r p; do
      case "$p" in /*) dir="$p" ;; *) dir="$base/$p" ;; esac
      [ -d "$dir" ] || continue
      for f in userChrome.css userContent.css; do
        if [ -f "$dir/chrome/$f.pre-stark" ]; then run cp -f "$dir/chrome/$f.pre-stark" "$dir/chrome/$f"
        elif grep -qi stark "$dir/chrome/$f" 2>/dev/null; then run rm -f "$dir/chrome/$f"; fi
      done
      [ -f "$dir/user.js" ] && [ "$DRY" = 0 ] && sed -i -e '/toolkit.legacyUserProfileCustomizations.stylesheets/d' -e '/browser.theme.content-theme", 0/d' -e '/browser.theme.toolbar-theme", 0/d' "$dir/user.js"
    done < <(awk -F= '/^Path=/{print $2}' "$base/profiles.ini")
  done
  say "dock, Text Editor and Firefox restored"
}
m_ubuntu_theme() {
  if [ "$DRY" = 1 ]; then say "[dry-run] undo-ubuntu-theme.sh"; else bash "$HERE/undo-ubuntu-theme.sh" >/dev/null; fi
  run rm -rf "$HOME/.themes/Stark"
  restore "$CFG/gtk-4.0/gtk.css"
  local k got=0
  for k in gtk-theme color-scheme accent-color; do origset org.gnome.desktop.interface $k && got=1; done
  origset org.gnome.shell.extensions.user-theme name || true
  if [ "$FACTORY" = 1 ]; then for k in gtk-theme icon-theme cursor-theme color-scheme accent-color; do gsreset org.gnome.desktop.interface $k; done; gsreset org.gnome.shell.extensions.user-theme name; fi
  say "window/top-bar theme back to $( [ $FACTORY = 1 ] && echo "Ubuntu's factory defaults" || { [ $got = 1 ] && echo 'what you had before Stark' || echo "Ubuntu's Yaru-viridian-dark (no pre-Stark record)"; })"
}
m_terminal() {
  local f u P k
  for f in "$HOME/.zshrc" "$HOME/.bashrc" "$HOME/.p10k.zsh" "$HOME/.vimrc" "$CFG/btop/btop.conf" "$CFG/k9s/config.yaml" "$CFG/Code/User/settings.json"; do restore "$f"; done
  command -v bat >/dev/null && restore "$(bat --config-file 2>/dev/null)"
  [ -f "$HOME/.tmux.conf" ] && [ "$DRY" = 0 ] && sed -i '\|stark/stark.tmux|d' "$HOME/.tmux.conf"
  for f in "$HOME/.zshrc" "$HOME/.bashrc"; do [ -f "$f" ] && [ "$DRY" = 0 ] && sed -i '\|\.local/share/stark/|d' "$f"; done   # any Stark line the backup predates
  run rm -f "$HOME/.zshrc.before-banner" "$CFG/btop/themes/stark.theme" "$HOME/.vim/colors/stark.vim" "$CFG/k9s/skins/stark.yaml" "$CFG/fastfetch/stark.jsonc" "$CFG/fastfetch/stark-logo.txt" "$HOME/.local/share/org.gnome.Ptyxis/palettes/stark.palette" "${XDG_CACHE_HOME:-$HOME/.cache}/stark-portrait.ans"
  if command -v gnome-terminal >/dev/null; then
    for u in $(gsettings get org.gnome.Terminal.ProfilesList list 2>/dev/null | tr -d "[]',"); do
      P="org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:$u/"
      for k in use-theme-colors background-color foreground-color bold-color-same-as-fg cursor-colors-set cursor-background-color cursor-foreground-color highlight-colors-set highlight-background-color highlight-foreground-color palette; do gsreset "$P" $k; done
    done
  fi
  if command -v ptyxis >/dev/null; then u=$(gsettings get org.gnome.Ptyxis default-profile-uuid 2>/dev/null | tr -d "'"); [ -n "$u" ] && gsreset "org.gnome.Ptyxis.Profile:/org/gnome/Ptyxis/Profiles/$u/" palette; fi
  if command -v code >/dev/null; then for k in $(code --list-extensions 2>/dev/null | grep -i stark); do run code --uninstall-extension "$k" >/dev/null; done; fi
  say "terminal, prompt, tmux, btop, vim, bat, k9s, VS Code restored (your edits since are kept as *.before-rollback)"
}
m_gdm() {
  if [ "${STARK_SKIP_GDM:-0}" = 1 ]; then say "login screen skipped (STARK_SKIP_GDM=1)"; return; fi
  if [ "$DRY" = 1 ]; then say "[dry-run] sudo undo-gdm.sh"; return; fi
  if [ "$(id -u)" = 0 ]; then bash "$HERE/undo-gdm.sh"; else sudo bash "$HERE/undo-gdm.sh"; fi || say "login screen NOT changed (see ROLLBACK.md, section 'Login screen')"
}
m_wallpaper() {   # only with --wallpaper: your pre-Stark wallpaper if recorded, else Ubuntu's
  local k
  for k in picture-uri picture-uri-dark picture-options; do origset org.gnome.desktop.background $k || gsreset org.gnome.desktop.background $k; done
  for k in picture-uri picture-options; do origset org.gnome.desktop.screensaver $k || gsreset org.gnome.desktop.screensaver $k; done
  say "wallpaper + lock screen back to before-Stark (or Ubuntu's); profile picture: Settings > System > Users"
}

ORDER=(magic sounds windows wallpapers wallpaper_anim apps icons_cursor extras ubuntu_theme terminal gdm)
status() {
  local ok
  chk() { if eval "$2" >/dev/null 2>&1; then printf '  ● %-15s installed\n' "$1"; else printf '  ○ %-15s not installed\n' "$1"; fi; }
  chk magic          "[ -x $STARK/stark ]"
  chk sounds         "[ -d $HOME/.local/share/sounds/Stark ]"
  chk windows        "[ -f $CFG/burn-my-windows/profiles/stark.conf ]"
  chk wallpapers     "[ -f $HOME/.config/systemd/user/stark-wallpaper.timer ]"
  chk wallpaper-anim "[ -f $STARK/anim/stark-breathe.xml ]"
  chk apps           "[ -d $STARK/app-themes ]"
  chk icons-cursor   "[ -d $HOME/.local/share/icons/Stark-Icons ]"
  chk extras         "[ -f $HOME/.local/share/gtksourceview-5/styles/stark.xml ]"
  chk ubuntu-theme   "[ -d $HOME/.themes/Stark ]"
  chk terminal       "grep -qs stark/ $HOME/.zshrc $HOME/.bashrc"
  chk gdm            "readlink -f /usr/share/gnome-shell/gdm-theme.gresource | grep -q /Stark/"
  echo "  restore points: $(ls -1d "$STARK"/backup/2* 2>/dev/null | wc -l)  (in $STARK/backup)"
}
restore_snapshot() {
  local d="$1"; [ -d "$d" ] || { echo "no such restore point: $d"; ls -1d "$STARK"/backup/2* 2>/dev/null; exit 1; }
  [ -s "$d/dconf.ini" ] && { run dconf load / < "$d/dconf.ini" && say "desktop settings restored"; }
  [ -f "$d/files.tar.gz" ] && { run tar -xzf "$d/files.tar.gz" -C / && say "config files restored"; }
}
usage() { cat <<'U'
  stark-rollback.sh status                 what is installed
  stark-rollback.sh <module>... [flags]    undo only these
  stark-rollback.sh all [flags]            undo everything below, in a safe order
  stark-rollback.sh restore-snapshot DIR   put back a restore point taken before Stark ran
modules: magic sounds windows wallpapers wallpaper-anim apps icons-cursor extras ubuntu-theme terminal gdm
flags:   --dry-run   show what would happen, change nothing
         --factory   also reset theme/icons/cursor/dark-mode to Ubuntu's own defaults
         --wallpaper also put wallpaper + lock screen back to before-Stark/Ubuntu's (default: Stark wallpaper stays)
         --purge     finally delete ~/.local/share/stark (keeps backup/)
U
}

mods=(); cmd=${1:-help}
case $cmd in help|-h|--help) usage; exit 0;; status) status; exit 0;; restore-snapshot) shift; for a in "$@"; do [ "$a" = --dry-run ] && DRY=1; done; restore_snapshot "${1:-}"; exit 0;; esac
for a in "$@"; do case $a in
  --dry-run) DRY=1;; --factory) FACTORY=1;; --wallpaper) WALL=1;; --purge) PURGE=1;;
  all) mods=("${ORDER[@]}");; *) mods+=("${a//-/_}");; esac; done
[ ${#mods[@]} -gt 0 ] || { usage; exit 1; }
[ "$DRY" = 1 ] && echo "DRY RUN - nothing will be changed"
for m in "${mods[@]}"; do
  if declare -F "m_$m" >/dev/null; then echo "▸ $m"; "m_$m" || { FAILS=$((FAILS+1)); say "! $m had a problem (continuing)"; }
  else echo "unknown module: $m"; usage; exit 1; fi
done
[ "$WALL" = 1 ] && { echo "▸ wallpaper"; m_wallpaper; }
[ "$PURGE" = 1 ] && { echo "▸ purge"; for x in "$STARK"/*; do [ "$x" = "$STARK/backup" ] || run rm -rf "$x"; done; }
echo; [ "$FAILS" = 0 ] && echo "Done. Log out and back in once so the top bar, dock, icons and cursor all switch." || echo "Done with $FAILS problem(s) - see above."
