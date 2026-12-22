"""Shared recolor engine for text (CSS/SVG), PNG and theme trees.
build_stark_assets.py sets remap = stark_colors.yaru_remap and the Stark lock-screen overrides."""
import re, shutil
from pathlib import Path

SHELL_OVERRIDES = ""


def remap(r, g, b):          # replaced by build_stark_assets.py
    return r, g, b


def hexsub(m):
    h = m.group(1)
    if len(h) == 3:
        h = "".join(c * 2 for c in h)
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    return "#%02x%02x%02x" % remap(r, g, b)


def rgbsub(m):
    fn, r, g, b, rest = m.group(1), int(m.group(2)), int(m.group(3)), int(m.group(4)), m.group(5)
    nr, ng, nb = remap(r, g, b)
    return f"{fn}({nr}, {ng}, {nb}{rest})"


HEX = re.compile(r"#([0-9a-fA-F]{6}|[0-9a-fA-F]{3})\b")
RGB = re.compile(r"(rgba?)\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*((?:,[^)]*)?)\)")


NAMED = {"white": "#ffffff", "whitesmoke": "#f5f5f5", "silver": "#c0c0c0", "gainsboro": "#dcdcdc",
         "lightgray": "#d3d3d3", "lightgrey": "#d3d3d3", "darkgray": "#a9a9a9", "darkgrey": "#a9a9a9",
         "gray": "#808080", "grey": "#808080",
         "red": "#ff0000", "orange": "#ffa500", "yellow": "#ffff00", "blue": "#0000ff", "purple": "#800080",
         "magenta": "#ff00ff", "pink": "#ffc0cb", "green": "#008000", "cyan": "#00ffff"}
# only color *values* (after ':' '(' ','), never selectors or words inside other names
NAMED_RE = re.compile(r"([:(,]\s*)(" + "|".join(sorted(NAMED, key=len, reverse=True)) + r")\b(?!-)")


def recolor_text(text):
    text = NAMED_RE.sub(lambda m: m.group(1) + NAMED[m.group(2)], text)
    return RGB.sub(rgbsub, HEX.sub(hexsub, text))


def recolor_png(path):
    """Same mapping, per pixel (alpha kept). Symbolic PNGs are tinted at runtime, so they're skipped."""
    try:
        import numpy as np
        from PIL import Image
    except ImportError:          # text-only themes don't need it; icons do (sudo apt install python3-pil python3-numpy)
        return
    im = Image.open(path).convert("RGBA")
    a = np.asarray(im).copy()
    rgb = a[..., :3].reshape(-1, 3)
    uniq, inv = np.unique(rgb, axis=0, return_inverse=True)
    mapped = np.array([remap(*map(int, c)) for c in uniq], dtype=np.uint8)
    a[..., :3] = mapped[inv.reshape(-1)].reshape(a.shape[:2] + (3,))
    Image.fromarray(a, "RGBA").save(path)


def recolor_tree(src, dst):
    shutil.copytree(src, dst)
    for f in dst.rglob("*"):
        if f.suffix in (".css", ".svg", ".rc") or f.name == "gtkrc":
            f.write_text(recolor_text(f.read_text()))
        elif f.suffix == ".png" and "symbolic" not in f.name:
            recolor_png(f)


