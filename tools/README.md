# tools - rebuild the assets

Everything binary in this repo is generated, so you can rebuild or retune it (Ubuntu 24.04, `yaru-theme-*`, python3-numpy/pil/scipy, opencv, ffmpeg):

```bash
python3 tools/stark_colors.py                                   # self-check of the color mapping
python3 tools/build_stark_assets.py theme  ubuntu/Stark
python3 tools/build_stark_assets.py icons  icons-cursor/Stark-Icons
python3 tools/build_stark_assets.py cursor icons-cursor/Stark-Cursor
python3 tools/make_stark_art.py /tmp/art                        # wallpaper, avatar, login, new-tab art
python3 tools/build_stark_assets.py gdm    gdm/gnome-shell-theme.gresource /tmp/art/stark-login.jpg
python3 tools/build_stark_sounds.py desktop/sounds/Stark/stereo
```

`stark_colors.yaru_remap` keeps every Yaru color's meaning: the accent becomes hot-rod red, orange and yellow become gold,
blue and purple become arc-reactor blue, greys become gunmetal and warm silver. Change the hues at the top of that file to retune everything.
