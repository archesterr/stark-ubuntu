#!/usr/bin/env bash
# Turns the old JARVIS/Stark app setup into Stark. Run from this folder: ./apply-stark-apps.sh
# Every file it edits is first copied to <file>.pre-stark (only once).
set -euo pipefail
trap 'echo "!! FAILED at apply-stark-apps.sh line $LINENO: $BASH_COMMAND" >&2' ERR
cd "$(dirname "$0")"
. ../lib.sh
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
STARK="$HOME/.local/share/stark"
mkdir -p "$STARK"

bak() { [ -f "$1" ] && [ ! -f "$1.pre-stark" ] && cp "$1" "$1.pre-stark" || true; }

if want fastfetch; then
echo "> fastfetch (run: fastfetch -c stark)"
mkdir -p "$CFG/fastfetch"
cp -f fastfetch/stark.jsonc fastfetch/stark-logo.txt "$CFG/fastfetch/"
fi

if want p10k; then
echo "> Powerlevel10k git colors"
if [ -f "$HOME/.p10k.zsh" ]; then
  bak "$HOME/.p10k.zsh"
  # the git formatter hard-codes green/yellow/blue/red (76/178/39/196) - swap to Stark greens
  # (also catches the colors an earlier Stark version may have written)
  perl -pi -e "s/'%(76F|F\{#86a865\})'/'%F{#f0bf4e}'/g; s/'%(178F|F\{#b5c79a\})'/'%F{#e7cf98}'/g; s/'%(39F|F\{#bab2a3\})'/'%F{#f0c153}'/g; s/'%(196F|F\{#9fb88a\})'/'%F{#eeba40}'/g" "$HOME/.p10k.zsh"
fi
fi

if want btop && has btop; then
echo "> btop"
mkdir -p "$CFG/btop/themes"
cp btop/stark.theme "$CFG/btop/themes/"
if [ -f "$CFG/btop/btop.conf" ]; then
  bak "$CFG/btop/btop.conf"
  sed -i -E 's|^color_theme = .*|color_theme = "stark"|' "$CFG/btop/btop.conf"
else
  echo 'color_theme = "stark"' > "$CFG/btop/btop.conf"
fi
fi

if want vim && has vim; then
echo "> vim"
mkdir -p "$HOME/.vim/colors"
cp vim/stark.vim "$HOME/.vim/colors/"
touch "$HOME/.vimrc"; bak "$HOME/.vimrc"
if grep -qE '^\s*colorscheme' "$HOME/.vimrc"; then
  sed -i -E 's/^(\s*)colorscheme .*/\1colorscheme stark/' "$HOME/.vimrc"
else
  echo 'colorscheme stark' >> "$HOME/.vimrc"
fi
fi

if want bat; then
echo "> bat (follows the Stark terminal colors)"
if command -v bat >/dev/null; then
  BATCFG=$(bat --config-file)
  mkdir -p "$(dirname "$BATCFG")"; touch "$BATCFG"; bak "$BATCFG"
  sed -i '/^--theme/d' "$BATCFG"
  echo '--theme=ansi' >> "$BATCFG"
fi
fi

if want k9s; then
echo "> k9s"
if command -v k9s >/dev/null; then
  K9S="$CFG/k9s"
  mkdir -p "$K9S/skins"
  cp k9s/stark.yaml "$K9S/skins/"
  if [ -f "$K9S/config.yaml" ]; then
    bak "$K9S/config.yaml"
    if grep -qE '^\s*skin:' "$K9S/config.yaml"; then
      sed -i -E 's/^(\s*skin:).*/\1 stark/' "$K9S/config.yaml"
    elif grep -qE '^\s*ui:\s*$' "$K9S/config.yaml"; then
      IND=$(grep -m1 -E '^\s*ui:\s*$' "$K9S/config.yaml" | sed -E 's/^(\s*).*/\1/')
      awk -v ind="$IND" '{print} !d && /^[[:space:]]*ui:[[:space:]]*$/ {print ind "  skin: stark"; d=1}' \
        "$K9S/config.yaml" > "$K9S/config.yaml.tmp" && mv "$K9S/config.yaml.tmp" "$K9S/config.yaml"
    else
      echo "  add under k9s: ui: in $K9S/config.yaml ->  skin: stark"
    fi
  else
    printf 'k9s:\n  ui:\n    skin: stark\n' > "$K9S/config.yaml"
  fi
fi
fi

if want vscode; then
echo "> VS Code"
if command -v code >/dev/null; then
  code --install-extension stark-theme.vsix --force >/dev/null
  S="$CFG/Code/User/settings.json"
  mkdir -p "$(dirname "$S")"
  if [ ! -s "$S" ]; then
    echo '{ "workbench.colorTheme": "Stark" }' > "$S"
  else
    bak "$S"
    if grep -q '"workbench.colorTheme"' "$S"; then
      sed -i -E 's/("workbench\.colorTheme"\s*:\s*)"[^"]*"/\1"Stark"/' "$S"
    else
      sed -i '0,/{/s//{\n  "workbench.colorTheme": "Stark",/' "$S"
    fi
  fi
fi
fi

if want desktop; then
echo "> GNOME top bar / shell theme"
for accent in viridian prussiangreen sage olive; do
  if [ -d "/usr/share/themes/Yaru-$accent-dark/gnome-shell" ]; then
    gsettings set org.gnome.shell.extensions.user-theme name "Yaru-$accent-dark" 2>/dev/null \
      || echo "  couldn't set shell theme - pick Yaru-$accent-dark in Extensions > User Themes"
    break
  fi
done
fi

if want chrome; then
echo "> Chrome theme (one manual step)"
rm -rf "$STARK/chrome-theme"; cp -r chrome-theme "$STARK/"
echo "  Chrome > chrome://extensions > turn on Developer mode > Load unpacked > pick:"
echo "  $STARK/chrome-theme"
fi
