"""Build Stark's GTK/Shell theme, icons, cursor and GDM resource from Ubuntu's Yaru, with stark_colors.yaru_remap.
Usage: build_stark_assets.py theme|icons|cursor|gdm OUT"""
import re, shutil, subprocess, sys
from functools import lru_cache
from multiprocessing import Pool
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import theme_engine as B
import stark_colors as SC
import yaru_host as H

B.remap = lru_cache(maxsize=None)(SC.yaru_remap)   # icons / cursors use this; theme() and gdm() pick their own
GOLD, REDH = "#eeba40", "#e7cf98"
B.SHELL_OVERRIDES = f"""
/* STARK: lock screen and login text in gold / champagne */
.unlock-dialog-clock .unlock-dialog-clock-time {{ color: {GOLD}; }}
.unlock-dialog-clock .unlock-dialog-clock-date,
.unlock-dialog-clock .unlock-dialog-clock-hint {{ color: {REDH}; }}
.unlock-dialog .user-widget .user-widget-label,
.login-dialog .user-widget-label,
.login-dialog-username {{ color: {REDH}; }}
"""


def host_remap(orange):
    """Yaru-dark's orange accent is first turned into the green accent the remap expects, so it ends up red like the green variants."""
    f = (lambda r, g, b: SC.yaru_remap(*H.orange_to_green(r, g, b))) if orange else SC.yaru_remap
    return lru_cache(maxsize=None)(f)


def shell_tree(ydir, out):
    """Yaru's own shell folder if it has the stylesheet, else unpacked from the login-theme gresource (newer Ubuntu)."""
    if (ydir / "gnome-shell" / "gnome-shell.css").is_file():
        B.recolor_tree(ydir / "gnome-shell", out); return
    src = H.gdm_source()
    if not src:
        raise SystemExit("no GNOME Shell theme found on this system")
    raw = out.parent / (out.name + "-raw"); shutil.rmtree(raw, ignore_errors=True); raw.mkdir(parents=True)
    H.extract_gresource(src, raw); B.recolor_tree(raw, out); shutil.rmtree(raw)


def theme(out):
    out = Path(out); shutil.rmtree(out, ignore_errors=True); out.mkdir(parents=True)
    ydir, orange = H.theme_dir()
    if ydir is None:
        raise SystemExit("Yaru theme not found (is this Ubuntu desktop?)")
    B.remap = host_remap(orange)
    for v in ("gtk-3.0", "gtk-4.0", "gtk-2.0"):
        if (ydir / v).is_dir(): B.recolor_tree(ydir / v, out / v)
    shell_tree(ydir, out / "gnome-shell")
    css = out / "gnome-shell" / "gnome-shell.css"
    css.write_text(css.read_text().replace("resource:///org/gnome/shell/theme/", "") + B.SHELL_OVERRIDES)
    (out / "index.theme").write_text("[Desktop Entry]\nType=X-GNOME-Metatheme\nName=Stark\nComment=Hot-rod red, gold and gunmetal (based on Yaru)\n"
                                     "Encoding=UTF-8\n\n[X-GNOME-Metatheme]\nGtkTheme=Stark\nIconTheme=Stark-Icons\nCursorTheme=Stark-Cursor\n")
    print("theme built from", ydir.name)


ATTR = re.compile(r'((?:fill|stroke|stop-color|flood-color|lighting-color)=")(' + "|".join(B.NAMED) + r')(")')


def _job(p):
    p = Path(p)
    if p.suffix == ".svg":
        t = ATTR.sub(lambda m: m.group(1) + B.NAMED[m.group(2)] + m.group(3), p.read_text()); p.write_text(B.recolor_text(t))
    else:
        B.recolor_png(p)


def icons(out):
    out = Path(out); shutil.rmtree(out, ignore_errors=True); out.mkdir(parents=True)
    for s in ("/usr/share/icons/Yaru", "/usr/share/icons/Yaru-viridian"):
        subprocess.run(["cp", "-a", "--remove-destination", f"{s}/.", str(out)], check=True)
    shutil.rmtree(out / "cursors", ignore_errors=True)
    for n in ("icon-theme.cache", "index.theme"): (out / n).unlink(missing_ok=True)
    files = [str(f) for f in out.rglob("*") if f.is_file() and not f.is_symlink() and f.suffix in (".svg", ".png") and "symbolic" not in f.name]
    with Pool(2) as pool: pool.map(_job, files, chunksize=40)
    idx = Path("/usr/share/icons/Yaru/index.theme").read_text().replace("Name=Yaru", "Name=Stark-Icons") \
        .replace("A desktop adaptation of the Ubuntu mobile icons.", "Hot-rod red and gold (based on Yaru)")
    (out / "index.theme").write_text(idx)
    print(len(files), "icons;", sum(1 for f in out.rglob("*") if f.is_symlink() and not f.exists()), "broken links")


def cursor(out):
    import numpy as np, xcur
    out = Path(out); shutil.rmtree(out, ignore_errors=True); (out / "cursors").mkdir(parents=True)
    GOLDV = np.array([240, 188, 70], float); LO = np.array([110, 10, 18], float); HI = np.array([200, 26, 38], float)
    def rec(px, w, h):
        a = np.frombuffer(px, np.uint8).reshape(h, w, 4).astype(float); al = a[..., 3:4]
        rgb = np.where(al > 0, a[..., 2::-1] * 255 / np.maximum(al, 1), 0)
        lum = rgb.mean(-1, keepdims=True) / 255
        t = np.clip((lum - 0.35) / 0.40, 0, 1)                         # 0 = fill (red armor), 1 = outline (gold trim)
        o = (LO + (HI - LO) * np.clip(lum / 0.35, 0, 1)) * (1 - t) + GOLDV * t
        pre = o * al / 255
        return np.concatenate([pre[..., ::-1], al], -1).round().clip(0, 255).astype(np.uint8).tobytes()
    n = 0
    for f in Path("/usr/share/icons/Yaru/cursors").iterdir():
        if f.read_bytes()[:4] != b"Xcur": continue
        imgs = xcur.read(f)
        for im in imgs: im["px"] = rec(im["px"], im["w"], im["h"])
        xcur.write(out / "cursors" / f.name, imgs); n += 1
    (out / "index.theme").write_text("[Icon Theme]\nName=Stark-Cursor\nComment=Red armor with gold trim (based on Yaru cursors)\n")
    (out / "cursor.theme").write_text("[Icon Theme]\nName=Stark-Cursor\nInherits=Yaru\n")
    print(n, "cursors")


def gdm(out, login_jpg):
    out = Path(out); work = out.parent / "gdm-stark-work"; shutil.rmtree(work, ignore_errors=True); work.mkdir(parents=True)
    src = H.gdm_source(avoid=("Stark",))
    if not src:
        raise SystemExit("this Ubuntu has no Yaru login theme to build from")
    H.extract_gresource(src, work)
    B.remap = host_remap(True)             # the login theme is Ubuntu's orange one
    rule = ('#lockDialogGroup {\n  background: #080a0c url("resource:///org/gnome/shell/theme/stark-login.jpg");\n'
            '  background-repeat: no-repeat;\n  background-size: cover;\n  background-position: center; }')
    n = 0
    for f in work.rglob("*"):
        if f.suffix in (".css", ".svg"):
            t = B.recolor_text(f.read_text())
            if f.suffix == ".css":
                t, k = re.subn(r"#lockDialogGroup \{\s*background-color:[^;]*; \}", rule, t); n += k; t += B.SHELL_OVERRIDES
            f.write_text(t)
    if n == 0:
        raise SystemExit("login background rule not found in this Ubuntu's theme - leaving the login screen alone")
    shutil.copy(login_jpg, work / "stark-login.jpg")
    files = sorted(str(f.relative_to(work)) for f in work.rglob("*") if f.is_file())
    xml = work.parent / "gdm-stark.gresource.xml"
    xml.write_text('<?xml version="1.0" encoding="UTF-8"?>\n<gresources>\n  <gresource prefix="/org/gnome/shell/theme">\n'
                   + "".join(f"    <file>{f}</file>\n" for f in files) + "  </gresource>\n</gresources>\n")
    out.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["glib-compile-resources", f"--sourcedir={work}", f"--target={out}", str(xml)], check=True)
    shutil.rmtree(work, ignore_errors=True); xml.unlink(missing_ok=True)
    print("login theme built from", src)


if __name__ == "__main__":
    {"theme": theme, "icons": icons, "cursor": cursor, "gdm": lambda o: gdm(o, sys.argv[3])}[sys.argv[1]](sys.argv[2])
