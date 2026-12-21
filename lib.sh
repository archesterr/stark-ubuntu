# Shared by the install scripts: which parts of Stark to install.
# STARK_SELECTED (comma list) is set by apply-everything.sh; a script run on its own installs everything it covers.
want() { [ -z "${STARK_SELECTED+x}" ] && return 0; case ",$STARK_SELECTED," in *",$1,"*) return 0;; esac; return 1; }
has() { command -v "$1" >/dev/null 2>&1; }

# id | group | what it does | installed by default when ...
STARK_COMPONENTS='
wallpaper|Desktop|Stark wallpaper + lock screen|true
wallpapers|Desktop|Random Stark wallpapers fitted to your monitors (downloads ~10)|true
avatar|Desktop|Profile picture|true
desktop|Desktop|Window theme, top bar, menus, dark mode|true
icons|Desktop|Stark icons|true
cursor|Desktop|Stark mouse cursor|true
sounds|Desktop|Stark sound theme|true
effects|Desktop|Window open/close effects (installs Burn My Windows)|true
dock|Desktop|Dock colors|gsettings list-schemas | grep -q dash-to-dock
gdm|Desktop|Login screen (asks for sudo)|true
terminal|Terminal|Terminal colors (GNOME Terminal / Ptyxis)|has gnome-terminal || has ptyxis
bash|Terminal|Stark in bash: banner, stark command, reactions, colors, prompt|has bash
zsh|Terminal|Stark in zsh: banner, stark command, reactions, colors|has zsh
fish|Terminal|Stark in fish: banner, stark command, reactions, colors|has fish
p10k|Terminal|Powerlevel10k prompt colors|[ -f "$HOME/.p10k.zsh" ]
tmux|Terminal|tmux status bar|has tmux
fastfetch|Terminal|fastfetch Stark config|has fastfetch
btop|Apps|btop|has btop
vim|Apps|vim colors|has vim
bat|Apps|bat|has bat
k9s|Apps|k9s skin|has k9s
vscode|Apps|VS Code theme|has code
texteditor|Apps|GNOME Text Editor / gedit colors|has gnome-text-editor || has gedit
firefox|Apps|Firefox|has firefox
chrome|Apps|Chrome theme (one manual step)|has google-chrome || has google-chrome-stable
appfiles|Apps|Telegram / Obsidian theme files|true
'
stark_ids() { printf '%s\n' "$STARK_COMPONENTS" | awk -F'|' 'NF>3{print $1}'; }
stark_defaults() { printf '%s\n' "$STARK_COMPONENTS" | while IFS='|' read -r id g d cond; do [ -n "$id" ] && eval "$cond" >/dev/null 2>&1 && echo "$id"; done; true; }
