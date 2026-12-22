"""Finds the Yaru pieces of THIS Ubuntu (22.04 ... 26.04), so a kit is built from what is really installed,
not from a snapshot of one Ubuntu release."""
import colorsys, subprocess, tempfile
from pathlib import Path

THEMES = Path("/usr/share/themes")
GREEN = ("Yaru-viridian-dark", "Yaru-prussiangreen-dark", "Yaru-sage-dark", "Yaru-olive-dark")   # accent is green
ORANGE = ("Yaru-dark",)                                                                          # the default Ubuntu orange
GRESOURCES = ("/usr/share/gnome-shell/theme/Yaru/gnome-shell-theme.gresource",
              "/usr/share/gnome-shell/theme/Yaru-dark/gnome-shell-theme.gresource",
              "/usr/share/gnome-shell/theme/gnome-shell-theme.gresource")


def theme_dir():
    """(path, accent_is_orange) of the best dark Yaru theme here, or (None, False)."""
    for n in GREEN + ORANGE:
        p = THEMES / n
        if (p / "gtk-3.0").is_dir() or (p / "gtk-4.0").is_dir():
            return p, n in ORANGE
    return None, False


def orange_to_green(r, g, b):
    """Ubuntu's orange accent (hue ~15) -> the green accent hue the kits' remaps expect (warning yellows are left alone)."""
    h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
    if 6 <= h * 360 <= 26 and s > 0.45:
        r, g, b = colorsys.hls_to_rgb(148 / 360, l, s)
        return round(r * 255), round(g * 255), round(b * 255)
    return r, g, b


def gdm_source(avoid=()):
    """The distro's own login-theme gresource (never one of ours)."""
    for p in GRESOURCES:
        if Path(p).is_file():
            return p
    out = subprocess.run(["update-alternatives", "--list", "gdm-theme.gresource"], capture_output=True, text=True).stdout.split()
    for p in out:
        if not any(a in p for a in avoid) and Path(p).is_file():
            return p
    return None


def extract_gresource(src, dst):
    dst = Path(dst)
    for p in subprocess.run(["gresource", "list", src], capture_output=True, text=True, check=True).stdout.split():
        rel = p.replace("/org/gnome/shell/theme/", "")
        (dst / rel).parent.mkdir(parents=True, exist_ok=True)
        (dst / rel).write_bytes(subprocess.run(["gresource", "extract", src, p], capture_output=True, check=True).stdout)


def describe():
    p, o = theme_dir()
    return f"{p.name if p else 'no Yaru theme'}{' (orange accent, remapped)' if o else ''}; login theme: {gdm_source() or 'none'}"


if __name__ == "__main__":
    print(describe())
