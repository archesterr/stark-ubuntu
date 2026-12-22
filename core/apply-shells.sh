#!/usr/bin/env bash
# Stark in bash, zsh and fish: the `stark` command, banner, reactions and colors. Each rc file is backed up once
# (<file>.pre-stark) and checked after the edit; anything that breaks is put back.
set -euo pipefail
trap 'echo "!! FAILED at apply-shells.sh line $LINENO: $BASH_COMMAND" >&2' ERR
cd "$(dirname "$0")"
. ../lib.sh
STARK="$HOME/.local/share/stark"; CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
mkdir -p "$STARK" "$HOME/.local/bin"
bak() { [ -f "$1" ] && [ ! -f "$1.pre-stark" ] && cp "$1" "$1.pre-stark" || true; }

# the command itself: one program for every shell (also usable from ksh, dash, nushell ... via ~/.local/bin)
cp -f stark stark-env.sh stark.bash stark.zsh stark-doctor.sh "$STARK/"; chmod +x "$STARK/stark" "$STARK/stark-doctor.sh"
ln -sf "$STARK/stark" "$HOME/.local/bin/stark"; ln -sf "$STARK/stark" "$HOME/.local/bin/jarvis"
mkdir -p "$CFG/fastfetch"; cp -f fastfetch/stark-logo.txt "$CFG/fastfetch/"   # the crest shown when there's no portrait
has chafa || echo "  for the portrait next to the banner: sudo apt install -y chafa"
echo "  ✓ jarvis command (also: stark): $HOME/.local/bin/jarvis"

# edit an rc file safely: $1 file, $2 checker (bash -n / zsh -n / fish -n), then the edit runs as "$@"
safe_edit() {
  local f=$1 chk=$2; shift 2
  local snap; snap=$(mktemp); cp -f "$f" "$snap"
  "$@"
  if ! $chk "$f" 2>/dev/null; then cp -f "$snap" "$f"; echo "  !! $f failed its syntax check after the edit - put back as it was"; fi
  rm -f "$snap"
}

# One character at a time: our own lines come back if the other kit paused them, the other kit's lines are paused.
OTHERS="doom interstellar"   # the other character kits
for f in "$HOME/.zshrc" "$HOME/.bashrc"; do [ -f "$f" ] && sed -i -E "s/^# paused by [a-z]+(-ubuntu)?: //" "$f"; done
rm -f "$CFG/fish/conf.d/stark.fish.paused"

if want zsh && has zsh; then
  Z="$HOME/.zshrc"; LINE='[[ -r ~/.local/share/stark/stark.zsh ]] && source ~/.local/share/stark/stark.zsh'
  touch "$Z"; bak "$Z"
  zedit() {
    # drop older Stark banner lines, then put ours FIRST: above Powerlevel10k's instant prompt, which would swallow it
    sed -i -e '\|stark-banner.zsh|d' -e '\|stark-magic.zsh|d' -e '\|^[^#].*\.local/share/stark/stark\.zsh|d' "$Z"
    if [ -s "$Z" ]; then sed -i "1i $LINE" "$Z"; else echo "$LINE" > "$Z"; fi
  }
  safe_edit "$Z" "zsh -n" zedit
  echo "  ✓ zsh   (~/.zshrc, first line)"
fi

if want bash && has bash; then
  RC="$HOME/.bashrc"; LINE='[ -r ~/.local/share/stark/stark.bash ] && . ~/.local/share/stark/stark.bash'
  touch "$RC"; bak "$RC"
  bedit() { grep -qxF "$LINE" "$RC" || printf '\n%s\n' "$LINE" >> "$RC"; }
  safe_edit "$RC" "bash -n" bedit
  echo "  ✓ bash  (~/.bashrc, last line; your own prompt is kept unless it's Ubuntu's default)"
fi

if want fish && has fish; then
  mkdir -p "$CFG/fish/conf.d"; cp -f fish/stark.fish "$CFG/fish/conf.d/stark.fish"
  fish -n "$CFG/fish/conf.d/stark.fish" || { rm -f "$CFG/fish/conf.d/stark.fish"; echo "  !! fish file failed its check - not installed"; }
  echo "  ✓ fish  (~/.config/fish/conf.d/stark.fish)"
fi

for OTHER in $OTHERS; do
  for f in "$HOME/.zshrc" "$HOME/.bashrc"; do
    if [ -f "$f" ] && grep -q "^[^#].*\.local/share/$OTHER/" "$f"; then
      sed -i -E "s|^([^#].*\.local/share/$OTHER/.*)$|# paused by stark-ubuntu: \1|" "$f"; echo "  (paused $OTHER's lines in $f - one character per terminal)"
    fi
  done
  [ -f "$CFG/fish/conf.d/$OTHER.fish" ] && mv -f "$CFG/fish/conf.d/$OTHER.fish" "$CFG/fish/conf.d/$OTHER.fish.paused" && echo "  (paused $OTHER in fish)"
done
echo "  Open a new terminal. Try: jarvis reactor · jarvis hud · jarvis repulsor · jarvis data · jarvis say Hello"
