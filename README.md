# stark-ubuntu

A hot-rod red, gold and arc-reactor blue, Iron Man themed desktop for **Ubuntu 22.04 – 26.04 (GNOME 42 – 50)**. One command themes the shell, apps, terminal, icons, cursor, sounds, window effects and login screen, and gives you **J.A.R.V.I.S.** in bash, zsh and fish. Another command puts everything back.

> Fan project. Not affiliated with or endorsed by Marvel or Disney. "Iron Man", "Tony Stark", "Stark Industries" and "J.A.R.V.I.S." belong to their owners. This repo ships **no Marvel artwork**: the wallpaper, avatar and login background are generated (`tools/make_stark_art.py`), and you can use your own pictures.

![Default wallpaper: an arc reactor on each monitor over gunmetal armor plates](docs/wallpaper.jpg)
![Stark-Icons and Stark-Cursor](docs/icons-cursor.png)
![Terminal visuals: arc reactor, HUD, repulsor](docs/visuals.gif)

## What you get

| Area | What changes |
|---|---|
| Desktop | GTK3/GTK4/libadwaita theme, GNOME Shell (top bar, menus, dock), dark mode, wallpaper + lock screen |
| Login screen | GDM theme (asks for `sudo` once; skippable) |
| Icons and cursor | `Stark-Icons` (about 4,600 recolored icons: red folders, gold accents) and `Stark-Cursor` (red armor, gold trim) |
| Wallpapers | Reads your monitor count and resolutions, downloads about 10 Iron Man wallpapers that fit them from [4kwallpapers.com](https://4kwallpapers.com/iron-man) (to your machine only), and changes them at random at login and every 30 minutes |
| Shells | **bash, zsh and fish**: banner with a J.A.R.V.I.S. boot sequence, the `jarvis` command, reactions to typos, failures and long jobs, and red/gold colors for `ls`, `grep`, `man`, `fzf`, `sudo` and syntax highlighting. A red-and-gold prompt for bash if you still have Ubuntu's default. `jarvis` also works from any other shell |
| Terminal | GNOME Terminal / Ptyxis palette (red stays red, blue is arc-reactor blue), Powerlevel10k colors, tmux, fastfetch config |
| Apps | btop, vim, bat, k9s, VS Code, Firefox, Chrome (one manual step), GNOME Text Editor, Telegram and Obsidian theme files |
| Extras | Window effects: windows assemble and vanish as gold hex armor plates or an arc-blue HUD glitch (on Wayland, log out and back in once after installing) (installs [Burn My Windows](https://extensions.gnome.org/extension/4679/burn-my-windows/)), a J.A.R.V.I.S.-style sound theme |
| Safety | A restore point before every run, per-part rollback, a full rollback and a `--dry-run` (see `ROLLBACK.md`) |

## Which Ubuntu?

Ubuntu **22.04, 24.04, 25.10 and 26.04** (GNOME 42 to 50, X11 or Wayland), and any Ubuntu flavor for the terminal and app parts. At install time the desktop theme and the login screen are **built from the Yaru that is installed on your machine**, so they match your GNOME version; if that fails, the shipped copy (made from Ubuntu 24.04) is used. Monitors are read from the session itself (Mutter on Wayland, xrandr on X11). On a desktop that is not GNOME 42+, the desktop parts are skipped and the terminal and apps still install. The installer prints what it found: `Ubuntu 26.04, GNOME 50, wayland session, Python 3.14`.

Honest limit: built and tested on 24.04 and with simulated GNOME 42, 46 and 50 environments; the real 22.04, 25.10 and 26.04 desktops are on you to confirm. If something looks off, run `jarvis doctor`.

## Install

```bash
git clone https://github.com/archesterr/stark-ubuntu.git
cd stark-ubuntu
./apply-everything.sh        # run as yourself, NOT with sudo
```

A menu lets you pick what Stark takes over. What fits your machine is pre-selected (a tool you don't have is unchecked), and next time your last choice is. Without the menu:

```bash
./apply-everything.sh --yes                # last choice, or what fits your machine
./apply-everything.sh --all                # everything
./apply-everything.sh --only zsh,fish,k9s  # just these (adds to your choice)
./apply-everything.sh --skip gdm,vscode    # all but these
./apply-everything.sh --list               # the parts
```

- Parts: `wallpaper wallpapers avatar desktop icons cursor sounds effects dock gdm terminal bash zsh fish p10k tmux fastfetch btop vim bat k9s vscode texteditor firefox chrome appfiles`.
- Unchecking a part later doesn't remove it; use the rollback below.
- Log out and back in once so the top bar, dock, cursor, window effects and login screen switch over.
- Also using [doom-ubuntu](https://github.com/archesterr/doom-ubuntu)? Only one character runs in your terminal at a time: installing one pauses the other's shell lines, and its rollback brings them back. The desktop theme is whichever you installed last.

## The jarvis command

Visuals (any key stops one):

```bash
jarvis reactor       # the arc reactor spins up
jarvis armor         # red and gold plates fly in and lock into place
jarvis hud           # targeting HUD: scan, lock, report
jarvis repulsor      # charge and fire a repulsor
jarvis globe         # holographic globe with live uplinks
jarvis radar         # radar sweep whose blips are this machine's real network connections
jarvis flight        # stars rush past, the horizon banks, HUD readouts
jarvis data          # J.A.R.V.I.S. data rain
jarvis protocol      # reactor, armor, HUD, then repulsor
```

Tools with real data:

```bash
jarvis status                 # live diagnostics: every CPU core, memory, disks, network, battery, temperature, top processes
jarvis k8s                    # your current Kubernetes context: nodes, unhealthy pods, warning events (read-only kubectl)
jarvis scan example.com       # DNS, TCP latency, TLS certificate and days to expiry, HTTP status (any host[:port])
jarvis timer 25m "deploy"     # big countdown, then a desktop notification and a chime
```

And in every terminal:

- A boot sequence, the banner and a greeting for the time of day.
- Reactions to typos, failed commands and long jobs.
- A desktop notification with a chime when a command that took over a minute finishes or fails, so you can look away (`STARK_NOTIFY_AFTER=120` changes the minute; editors, ssh and other interactive programs never notify).

```bash
jarvis say Hello     # Stark's portrait with a speech bubble
jarvis quip          # one of Stark's lines
jarvis off | on      # reactions to your commands off / on
jarvis anim off      # no boot sequence
jarvis doctor        # what works, and how to fix the rest (shells, cursor, window effects, wallpaper)
```

`stark` is the same command. `STARK_BANNER=0` hides the banner, `STARK_PROMPT=0` keeps your bash prompt.

## Wallpapers

```bash
jarvis wallpaper            # new random wallpaper now, fitted to the monitors you have today
jarvis wallpaper fetch      # download more (about 10 per run)
jarvis wallpaper off | on   # stop / start the automatic change (default every 30 min)
jarvis portrait             # new terminal-banner portrait from a random wallpaper
```

The installer reads your layout with `xrandr`. If the site has a picture made for your whole desktop (for example 3840x1080 for two 1080p screens) it downloads that; otherwise it picks the smallest size that covers a monitor and gives each screen its own picture. Pictures are saved in `~/.local/share/stark/wallpapers` on your machine, not in this repo; they belong to their artists and the site and are for personal use. If the site blocks scripts, put your own pictures in that folder. Needs `python3-pil`.

## Use your own pictures

Put `wallpaper.jpg`, `avatar.png` or `portrait.png` in `art/` before installing. See [`art/README.md`](art/README.md).

## Something not working?

Run `jarvis doctor` (or `bash ~/.local/share/stark/stark-doctor.sh`): it checks the banner, the `jarvis` command in each shell, the cursor and the wallpaper, and prints the fix for each problem.

## Rollback

```bash
~/.local/share/stark/rollback/stark-rollback.sh status
~/.local/share/stark/rollback/stark-rollback.sh all --dry-run   # preview
~/.local/share/stark/rollback/stark-rollback.sh all             # undo everything
~/.local/share/stark/rollback/stark-rollback.sh icons-cursor    # or one part
```

Modules: `magic` (jarvis command + bash/zsh/fish), `sounds windows wallpapers wallpaper-anim apps icons-cursor extras ubuntu-theme terminal gdm`. If the desktop or login screen ever looks wrong, [`ROLLBACK.md`](ROLLBACK.md) has recovery steps from a text console.

## Rebuilding and retuning

Every binary file is generated from Ubuntu's Yaru theme or from scratch. [`tools/`](tools/README.md) has the scripts. One color function decides the whole look: change its hues to retune everything.

## Status and limits

- Developed on Ubuntu 24.04 (GNOME 46); see *Which Ubuntu?* above for the other releases.
- The profile picture can't be rolled back by script (set it again in Settings > System > Users).
- Not included: Discord and Spotify themes (they need client mods that break those apps' terms), a boot-screen theme.

## Credits and licenses

- Scripts, sounds, CSS and generated art: [MIT](LICENSE).
- Icons, cursor, GTK/Shell theme assets and the login-screen resource are modified from [Yaru](https://github.com/ubuntu/yaru) and stay under their original terms (CC-BY-SA-4.0 for artwork, GPL-3.0+ for code). Details in [`NOTICE.md`](NOTICE.md).
- [Burn My Windows](https://github.com/Schneegans/Burn-My-Windows) (GPL-3.0) is downloaded at install time, not bundled.
