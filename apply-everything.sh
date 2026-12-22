#!/usr/bin/env bash
# Installs Stark: you pick the parts (a menu), then it audits the result.  Run WITHOUT sudo: ./apply-everything.sh
#   ./apply-everything.sh                 menu (your last choice is pre-selected)
#   ./apply-everything.sh --yes           no menu: last choice, or everything that fits your machine
#   ./apply-everything.sh --all           no menu: every part
#   ./apply-everything.sh --only zsh,fish,k9s      ./apply-everything.sh --skip gdm,vscode
#   ./apply-everything.sh --list          show the parts
# Undo anything, any time:  ~/.local/share/stark/rollback/stark-rollback.sh help
set -euo pipefail
cd "$(dirname "$0")"
. ./lib.sh
if [ "$(id -u)" = 0 ]; then
  echo "Don't run this with sudo - your theme settings would go to root's account instead of yours."
  echo "Run: ./apply-everything.sh   (it asks for your password only for the login screen)"
  exit 1
fi

SAVED="${XDG_CONFIG_HOME:-$HOME/.config}/stark/components"
mode=menu; only=; skip=
while [ $# -gt 0 ]; do case $1 in
  --yes|-y) mode=yes;; --all) mode=all;; --menu) mode=menu;;
  --only) only=$2; mode=only; shift;; --only=*) only=${1#*=}; mode=only;;
  --skip) skip=$2; shift;; --skip=*) skip=${1#*=};;
  --list) printf '%s\n' "$STARK_COMPONENTS" | awk -F'|' 'NF>3{printf "  %-11s %-9s %s\n",$1,$2,$3}'; exit 0;;
  -h|--help) sed -n 2,8p "$0"; exit 0;;
  *) echo "unknown option: $1 (try --help)"; exit 1;; esac; shift; done

defaults=$( { [ -s "$SAVED" ] && tr ',' '\n' < "$SAVED"; } || stark_defaults )
case $mode in
  all)  sel=$(stark_ids) ;;
  only) sel=$(echo "$only" | tr ',' '\n') ;;
  yes)  sel=$defaults ;;
  menu)
    if [ ! -t 0 ]; then sel=$defaults
    elif has whiptail; then
      args=()
      while IFS='|' read -r id g d c; do
        [ -n "$id" ] || continue
        echo "$defaults" | grep -qx "$id" && on=ON || on=OFF
        args+=("$id" "$(printf '%-9s %s' "$g" "$d")" "$on")
      done <<< "$STARK_COMPONENTS"
      sel=$(whiptail --title "Stark for Ubuntu" --separate-output --checklist \
        "Choose what Stark takes over (space = toggle, enter = install).\nPre-selected: what fits your machine, or your last choice." \
        30 96 22 "${args[@]}" 3>&1 1>&2 2>&3) || { echo "Cancelled - nothing changed."; exit 0; }
    else
      sel=$defaults
      while :; do
        i=0; echo; echo "Choose what to install (number = toggle, enter = install, q = quit):"
        while IFS='|' read -r id g d c; do
          [ -n "$id" ] || continue; i=$((i+1)); echo "$sel" | grep -qx "$id" && m='[x]' || m='[ ]'
          printf '  %2d %s %-11s %s\n' "$i" "$m" "$id" "$d"
        done <<< "$STARK_COMPONENTS"
        read -rp "> " a; [ -z "$a" ] && break; [ "$a" = q ] && { echo "Cancelled."; exit 0; }
        for n in $a; do
          id=$(stark_ids | sed -n "${n}p"); [ -n "$id" ] || continue
          if echo "$sel" | grep -qx "$id"; then sel=$(echo "$sel" | grep -vx "$id"); else sel=$(printf '%s\n%s' "$sel" "$id"); fi
        done
      done
    fi ;;
esac
[ "${STARK_SKIP_GDM:-0}" = 1 ] && skip="$skip,gdm"
for s in $(echo "$skip" | tr ',' ' '); do sel=$(echo "$sel" | grep -vx "$s" || true); done
bad=$(echo "$sel" | grep -vxF "$(stark_ids)" | grep . || true)
[ -z "$bad" ] || { echo "unknown part(s): $bad   (see --list)"; exit 1; }
export STARK_SELECTED=$(echo "$sel" | grep . | paste -sd, -)
[ -n "$STARK_SELECTED" ] || { echo "Nothing selected - nothing changed."; exit 0; }
mkdir -p "$(dirname "$SAVED")"
prev=$( { [ -f "$SAVED" ] && tr ',' '\n' < "$SAVED"; } || true)
if [ "$mode" = only ]; then   # adding a part doesn't forget the rest of your choice
  printf '%s\n%s\n' "$prev" "$sel" | grep . | sort -u | paste -sd, - > "$SAVED"
else
  echo "$STARK_SELECTED" > "$SAVED"
  dropped=$(echo "$prev" | grep . | grep -vxF "$sel" || true)
  [ -z "$dropped" ] || echo "Unchecked since last time: ${dropped//$'\n'/, } - they stay installed. Remove one with ~/.local/share/stark/rollback/stark-rollback.sh (see: help)"
fi
echo "This machine: $(sys_info)"
if ! gnome_ok; then
  d=$(printf '%s\n' "$STARK_COMPONENTS" | awk -F'|' 'NF>3 && $2=="Desktop"{print $1}')
  if [ -n "$(echo "$sel" | grep -xF "$d" || true)" ]; then
    echo "  GNOME 42 or newer not found: the desktop parts (wallpaper, theme, icons, login screen...) are skipped; terminal and app parts still install."
    sel=$(echo "$sel" | grep -vxF "$d" || true); export STARK_SELECTED=$(echo "$sel" | grep . | paste -sd, -)
    [ -n "$STARK_SELECTED" ] || { echo "Nothing left to install."; exit 0; }
  fi
fi
echo "Installing: ${STARK_SELECTED//,/, }"

chmod 644 core/stark-wallpaper-3840x1080.jpg 2>/dev/null || true
chmod u+w "$HOME/.local/share/stark/"* 2>/dev/null || true
STARK="$HOME/.local/share/stark"; mkdir -p "$STARK/rollback"
any() { for x in "$@"; do want "$x" && return 0; done; return 1; }

echo; echo "════ Restore point + rollback tools ════"
bash rollback/stark-snapshot.sh || echo "  (no restore point taken - continuing)"
cp -f lib.sh rollback/stark-rollback.sh rollback/stark-snapshot.sh rollback/ROLLBACK.md ubuntu/undo-ubuntu-theme.sh gdm/undo-gdm.sh icons-cursor/undo-icons-cursor.sh "$STARK/rollback/"
echo "  ✓ rollback tools: $STARK/rollback/stark-rollback.sh"

if any wallpaper avatar desktop terminal tmux p10k; then echo; echo "════ Desktop basics, terminal colors ════"; bash core/apply-stark.sh; fi
if any bash zsh fish; then echo; echo "════ Stark in your shells ════"; bash core/apply-shells.sh; fi
if any fastfetch btop vim bat k9s vscode desktop chrome p10k; then echo; echo "════ Terminal apps ════"; bash core/apply-stark-apps.sh; fi
if want desktop; then echo; echo "════ Ubuntu theme (windows, top bar, GNOME apps) ════"; bash ubuntu/apply-ubuntu-theme.sh; fi
if any dock texteditor firefox; then echo; echo "════ Dock, Text Editor, Firefox ════"; bash extras/apply-extras.sh; fi
if any icons cursor; then echo; echo "════ Icons and mouse cursor ════"; bash icons-cursor/apply-icons-cursor.sh; fi
if any sounds wallpapers effects; then
  echo; echo "════ Sounds, wallpapers, window effects ════"
  if want sounds; then bash desktop/apply-sounds.sh || echo "  sounds skipped"; fi
  # random Stark wallpapers fitted to your screens; if none can be downloaded, the breathing gold wallpaper instead
  if want wallpapers; then bash desktop/apply-wallpapers.sh || bash desktop/apply-wallpaper-anim.sh || echo "  wallpaper step skipped"; fi
  if want effects; then bash desktop/apply-windows.sh || echo "  window effects skipped"; fi
fi
if want appfiles; then echo; echo "════ Telegram / Obsidian theme files ════"; bash apps/apply-apps.sh || true; fi
if want gdm; then
  echo; echo "════ Login screen (asks for your password) ════"
  sudo bash gdm/apply-gdm.sh || echo "  login screen not changed"
fi

echo; echo "════ AUDIT ════"; bash stark-audit.sh
echo; echo "Log out and back in once so the top bar, dock, cursor, window effects and login screen all switch over."
echo "Change your choice any time: ./apply-everything.sh   Undo: ~/.local/share/stark/rollback/stark-rollback.sh help"
