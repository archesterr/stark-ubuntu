"""Stark (Iron Man) color mappings.

yaru_remap: Yaru original -> Stark, keeping each hue's MEANING:
  accent greens/teals -> hot-rod red, orange/yellow (warnings, Ubuntu orange) -> gold,
  blues/purples (links, info) -> arc-reactor blue, reds -> bright red, greys -> gunmetal / warm silver.
"""
import colorsys, re

HUE = {"red": 356 / 360, "gold": 42 / 360, "arc": 196 / 360, "gun": 215 / 360, "silver": 40 / 360}


def _hls(h, l, s):
    r, g, b = colorsys.hls_to_rgb(h, max(0, min(1, l)), max(0, min(1, s)))
    return round(r * 255), round(g * 255), round(b * 255)


def yaru_remap(r, g, b):
    h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
    if s < 0.12 or l < 0.04 or l > 0.97:                       # neutral
        if l < 0.5: return _hls(HUE["gun"], l * 0.78, 0.14)    # gunmetal
        return _hls(HUE["silver"], 0.66 + (l - 0.5) * 0.6, 0.12)  # warm silver, never pure white
    d = h * 360
    if 80 <= d < 200:                                          # the accent -> hot-rod red
        return _hls(HUE["red"], min(max(l, 0.30), 0.62), min(max(s, 0.62), 0.82))
    if 10 <= d < 80:                                           # orange / yellow -> gold
        return _hls(HUE["gold"], min(l + 0.04, 0.80), min(max(s, 0.62), 0.88))
    if 200 <= d < 330:                                         # blue / purple -> arc reactor
        return _hls(HUE["arc"], min(l + 0.06, 0.82), min(max(s, 0.62), 0.92))
    return _hls(HUE["red"], min(l + 0.05, 0.66), min(max(s, 0.65), 0.85))   # reds stay red


HEX = re.compile(r"#([0-9a-fA-F]{6}|[0-9a-fA-F]{3})\b")
RGBFN = re.compile(r"(rgba?)\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*((?:,[^)]*)?)\)")
ESC = re.compile(r"\b([34]8);2;(\d+);(\d+);(\d+)")


def map_text(text, fn):
    def hx(m):
        v = m.group(1); v = "".join(c * 2 for c in v) if len(v) == 3 else v
        r, g, b = (int(v[i:i + 2], 16) for i in (0, 2, 4)); out = "#%02x%02x%02x" % fn(r, g, b)
        return out.upper() if m.group(1).isupper() and any(c.isalpha() for c in m.group(1)) else out
    text = HEX.sub(hx, text)
    text = RGBFN.sub(lambda m: "%s(%d, %d, %d%s)" % ((m.group(1),) + fn(int(m.group(2)), int(m.group(3)), int(m.group(4))) + (m.group(5),)), text)
    return ESC.sub(lambda m: "%s;2;%d;%d;%d" % ((m.group(1),) + fn(int(m.group(2)), int(m.group(3)), int(m.group(4)))), text)


if __name__ == "__main__":   # self-check
    r, g, b = yaru_remap(0x30, 0x8e, 0x63); assert r > 150 and g < 60               # viridian accent -> red
    r, g, b = yaru_remap(0xe9, 0x54, 0x20); assert r > 200 and g > 120              # Ubuntu orange -> gold
    r, g, b = yaru_remap(0x35, 0x84, 0xe4); assert b > 180                          # blue -> arc
    print("ok")
