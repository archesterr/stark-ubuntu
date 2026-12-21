import struct
from pathlib import Path
def read(path):
    d = Path(path).read_bytes()
    assert d[:4] == b"Xcur"
    hs, ver, n = struct.unpack_from("<III", d, 4)
    imgs = []
    for i in range(n):
        t, st, pos = struct.unpack_from("<III", d, 16 + 12 * i)
        if t != 0xfffd0002: continue
        _, _, _, _, w, h, xh, yh, delay = struct.unpack_from("<IIIIIIIII", d, pos)
        px = d[pos + 36: pos + 36 + w * h * 4]
        imgs.append(dict(size=st, w=w, h=h, xh=xh, yh=yh, delay=delay, px=px))
    return imgs
def write(path, imgs):
    n = len(imgs); off = 16 + 12 * n; toc = b""; body = b""
    for im in imgs:
        toc += struct.pack("<III", 0xfffd0002, im["size"], off + len(body))
        body += struct.pack("<IIIIIIIII", 36, 0xfffd0002, im["size"], 1, im["w"], im["h"], im["xh"], im["yh"], im["delay"]) + im["px"]
    Path(path).write_bytes(b"Xcur" + struct.pack("<III", 16, 0x10000, n) + toc + body)
