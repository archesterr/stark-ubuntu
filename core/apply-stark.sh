#!/usr/bin/env bash
# Stark theme for Ubuntu (GNOME): wallpaper, lock screen, system theme, avatar, terminal, tmux, prompt.
set -euo pipefail
trap 'echo "!! FAILED at apply-stark.sh line $LINENO: $BASH_COMMAND" >&2' ERR
cd "$(dirname "$0")"
. ../lib.sh

DEST="$HOME/.local/share/stark"
mkdir -p "$DEST"
cp -f stark-wallpaper-3840x1080.jpg stark-avatar.png "$DEST/"
# Your own art (see art/README.md) replaces the generated defaults
ART="$(cd .. && pwd)/art"
for pair in wallpaper:stark-wallpaper-3840x1080.jpg avatar:stark-avatar.png portrait:stark-portrait.png; do
  src=$(ls "$ART/${pair%%:*}".{jpg,jpeg,png} 2>/dev/null | head -1 || true)
  if [ -n "$src" ]; then cp -f "$src" "$DEST/${pair#*:}"; echo "  using your ${pair%%:*}: $src"; fi
done
chmod 644 "$DEST"/stark-*
WALL="file://$DEST/stark-wallpaper-3840x1080.jpg"

# --- Palette: hot-rod red, gold, arc-reactor blue, gunmetal and silver ---
BG='#0b0d10'; FG='#d6d9de'; GLOW='#f0b429'
PALETTE=(
  '#0b0d10' '#b3121b' '#d4a017' '#f0b429' '#3fa9d6' '#8e1b2a' '#7fe3ff' '#c9ccd1'
  '#2a2e35' '#e03a3e' '#e8c15a' '#ffd166' '#6cc6f0' '#c0392b' '#aef1ff' '#eef1f4'
)

if want wallpaper; then
echo "> Wallpaper + lock screen"
# dark mode reads picture-uri-dark, so set both
gsettings set org.gnome.desktop.background picture-uri "$WALL"
gsettings set org.gnome.desktop.background picture-uri-dark "$WALL"
gsettings set org.gnome.desktop.background picture-options 'spanned'
gsettings set org.gnome.desktop.screensaver picture-uri "$WALL"
gsettings set org.gnome.desktop.screensaver picture-options 'spanned' 2>/dev/null || true
fi

if want desktop; then
echo "> Dark mode + gold system theme"
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
gsettings set org.gnome.desktop.interface accent-color 'green' 2>/dev/null || true  # GNOME 47+ only
for accent in viridian prussiangreen sage olive; do   # first gold-ish Yaru variant that exists
  if [ -d "/usr/share/themes/Yaru-$accent-dark" ]; then
    gsettings set org.gnome.desktop.interface gtk-theme "Yaru-$accent-dark"
    [ -d "/usr/share/icons/Yaru-$accent" ] && gsettings set org.gnome.desktop.interface icon-theme "Yaru-$accent"
    echo "  using Yaru-$accent-dark"
    break
  fi
done
fi

if want avatar; then
echo "> Profile picture"
busctl call org.freedesktop.Accounts "/org/freedesktop/Accounts/User$(id -u)" \
  org.freedesktop.Accounts.User SetIconFile s "$DEST/stark-avatar.png" \
  || echo "  (couldn't set avatar - set it in Settings > System > Users instead)"
fi

if want terminal; then
echo "> Terminal"
PAL_GVARIANT="[$(printf "'%s'," "${PALETTE[@]}" | sed 's/,$//')]"
if command -v gnome-terminal >/dev/null; then
  # every profile, not just the default one - whichever one your terminal opens with gets Stark
  UUIDS=$(gsettings get org.gnome.Terminal.ProfilesList list | tr -d "[]',")
  [ -n "$UUIDS" ] || UUIDS=$(gsettings get org.gnome.Terminal.ProfilesList default | tr -d "'")
  for UUID in $UUIDS; do
    P="org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:$UUID/"
    gsettings set "$P" use-theme-colors false
    gsettings set "$P" background-color "$BG"
    gsettings set "$P" foreground-color "$FG"
    gsettings set "$P" bold-color-same-as-fg true
    gsettings set "$P" cursor-colors-set true
    gsettings set "$P" cursor-background-color "$GLOW"
    gsettings set "$P" cursor-foreground-color "$BG"
    gsettings set "$P" highlight-colors-set true
    gsettings set "$P" highlight-background-color '#ce1926'
    gsettings set "$P" highlight-foreground-color "$BG"
    gsettings set "$P" palette "$PAL_GVARIANT"
    echo "  profile $UUID done"
  done
fi
if command -v ptyxis >/dev/null; then
  PDIR="$HOME/.local/share/org.gnome.Ptyxis/palettes"
  mkdir -p "$PDIR"
  {
    printf '[Palette]\nName=Stark\n'
    for mode in Light Dark; do
      printf '\n[%s]\nForeground=%s\nBackground=%s\nCursor=%s\n' "$mode" "$FG" "$BG" "$GLOW"
      for i in "${!PALETTE[@]}"; do printf 'Color%d=%s\n' "$i" "${PALETTE[$i]}"; done
    done
  } > "$PDIR/stark.palette"
  UUID=$(gsettings get org.gnome.Ptyxis default-profile-uuid | tr -d "'")
  gsettings set "org.gnome.Ptyxis.Profile:/org/gnome/Ptyxis/Profiles/$UUID/" palette 'stark' \
    || echo "  Palette installed - pick 'Stark' in Ptyxis > Preferences > Profile > Palette"
fi
fi

if want tmux && has tmux; then
echo "> tmux status bar"
TMUX_LINE='source-file ~/.local/share/stark/stark.tmux'
cp stark.tmux "$DEST/"
touch "$HOME/.tmux.conf"
grep -qxF "$TMUX_LINE" "$HOME/.tmux.conf" || echo "$TMUX_LINE" >> "$HOME/.tmux.conf"
tmux source-file "$HOME/.tmux.conf" 2>/dev/null || true
fi

if want p10k; then
echo "> Powerlevel10k colors"
cp p10k-stark.zsh "$DEST/"
ZSH_LINE='[[ -f ~/.local/share/stark/p10k-stark.zsh ]] && source ~/.local/share/stark/p10k-stark.zsh'
[ -f "$HOME/.zshrc" ] && [ ! -f "$HOME/.zshrc.pre-stark" ] && cp "$HOME/.zshrc" "$HOME/.zshrc.pre-stark" || true   # true original, before any Stark line
grep -qxF "$ZSH_LINE" "$HOME/.zshrc" 2>/dev/null || echo "$ZSH_LINE" >> "$HOME/.zshrc"
fi
