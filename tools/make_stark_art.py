#!/usr/bin/env python3
"""Generate Stark's default (original) art: wallpaper, breathing pulse, login background, avatar, Chrome NTP.
No third-party art: gunmetal armor plates, HUD arcs and an arc reactor per monitor. Usage: make_stark_art.py OUTDIR"""
import math, sys, pathlib
import numpy as np, cv2

out = pathlib.Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
W, H = 3840, 1080
ARC = (255, 226, 150)    # BGR: arc-reactor blue-white
ARC2 = (230, 170, 60)    # deeper arc blue
RED = (38, 26, 196)
GOLD = (64, 186, 238)
GUN = (14, 11, 9)


def plates(img, s, seed):
    """Faint hexagonal armor plates."""
    rng = np.random.default_rng(seed); h, w = img.shape[:2]; r = s
    for row in range(-1, int(h / (r * 1.5)) + 2):
        for col in range(-1, int(w / (r * 1.732)) + 2):
            cx = col * r * 1.732 + (r * 0.866 if row % 2 else 0); cy = row * r * 1.5
            pts = np.array([[cx + r * 0.97 * math.cos(math.pi / 3 * k + math.pi / 6), cy + r * 0.97 * math.sin(math.pi / 3 * k + math.pi / 6)] for k in range(6)], np.int32)
            shade = int(rng.integers(0, 7))
            cv2.fillPoly(img, [pts], tuple(int(c + shade) for c in (16, 14, 13)), cv2.LINE_AA)
            cv2.polylines(img, [pts], True, (24, 22, 21), 1, cv2.LINE_AA)


def reactor(layer, cx, cy, R, t=0.0):
    """Arc reactor: outer ring, segmented coil ring, inner triangle, glowing core. Drawn on a float glow layer (BGR)."""
    c = lambda v: (int(cx), int(cy)),
    cv2.circle(layer, (int(cx), int(cy)), int(R), ARC2, max(2, R // 40), cv2.LINE_AA)
    cv2.circle(layer, (int(cx), int(cy)), int(R * 0.93), ARC, max(1, R // 90), cv2.LINE_AA)
    for k in range(10):                                         # coil segments
        a0 = k * 36 + 4 + t * 20; cv2.ellipse(layer, (int(cx), int(cy)), (int(R * 0.78), int(R * 0.78)), 0, a0, a0 + 28, ARC, max(3, R // 9), cv2.LINE_AA)
    cv2.circle(layer, (int(cx), int(cy)), int(R * 0.58), ARC2, max(2, R // 60), cv2.LINE_AA)
    tri = np.array([[cx + R * 0.5 * math.cos(math.radians(90 + 120 * k + t * 30)), cy - R * 0.5 * math.sin(math.radians(90 + 120 * k + t * 30))] for k in range(3)], np.int32)
    cv2.polylines(layer, [tri], True, ARC, max(2, R // 45), cv2.LINE_AA)
    cv2.circle(layer, (int(cx), int(cy)), int(R * 0.26), ARC, -1, cv2.LINE_AA)
    cv2.circle(layer, (int(cx), int(cy)), int(R * 0.16), (255, 250, 235), -1, cv2.LINE_AA)


def hud(img, cx, cy, R):
    """Thin red / gold HUD arcs and ticks around the reactor."""
    for rr, col, a0, a1, th in ((1.55, RED, 200, 330, 2), (1.55, GOLD, 20, 70, 2), (1.85, GOLD, 210, 250, 1), (1.85, RED, 110, 160, 1), (2.2, (60, 60, 70), 0, 360, 1)):
        cv2.ellipse(img, (int(cx), int(cy)), (int(R * rr), int(R * rr)), 0, a0, a1, col, th, cv2.LINE_AA)
    for k in range(0, 360, 6):
        a = math.radians(k); r0, r1 = R * 1.62, R * (1.70 if k % 30 == 0 else 1.66)
        cv2.line(img, (int(cx + r0 * math.cos(a)), int(cy + r0 * math.sin(a))), (int(cx + r1 * math.cos(a)), int(cy + r1 * math.sin(a))), (70, 66, 64), 1, cv2.LINE_AA)


def glow_add(img, layer, strength):
    small = cv2.resize(layer, (layer.shape[1] // 4, layer.shape[0] // 4), interpolation=cv2.INTER_AREA)
    g1 = cv2.resize(cv2.GaussianBlur(small, (0, 0), 6), layer.shape[1::-1]); g2 = cv2.resize(cv2.GaussianBlur(small, (0, 0), 22), layer.shape[1::-1])
    return cv2.add(cv2.add(img, layer), cv2.addWeighted(g1, 0.9 * strength, g2, 0.8 * strength, 0))


def wallpaper(gain=1.0):
    img = np.zeros((H, W, 3), np.uint8); img[:] = GUN
    plates(img, 46, 7)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    vig = (1 - 0.6 * (((xx % (W / 2)) - W / 4) / (W / 4)) ** 2) * (1 - 0.35 * ((yy - H / 2) / (H / 2)) ** 2)
    img = (img * vig[..., None]).astype(np.uint8)
    layer = np.zeros_like(img)
    for cx in (W * 0.25, W * 0.75):
        hud(img, cx, H * 0.5, 190); reactor(layer, cx, H * 0.5, 190)
    img = glow_add(img, (layer * min(1.0, 0.85 * gain)).astype(np.uint8), 0.9 * gain)
    noise = np.random.default_rng(1).normal(0, 1.4, img.shape).astype(np.float32)
    return np.clip(img + noise, 0, 255).astype(np.uint8)


base, pulse = wallpaper(1.0), wallpaper(1.5)
cv2.imwrite(str(out / "stark-wallpaper-3840x1080.jpg"), base, [cv2.IMWRITE_JPEG_QUALITY, 92])
cv2.imwrite(str(out / "stark-wallpaper-pulse.jpg"), pulse, [cv2.IMWRITE_JPEG_QUALITY, 92])
cv2.imwrite(str(out / "ntp.jpg"), base[:, :1920], [cv2.IMWRITE_JPEG_QUALITY, 88])
cv2.imwrite(str(out / "stark-login.jpg"), (base[:, :1920] * 0.8).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 90])

S = 512                                                      # avatar: the reactor alone
av = np.zeros((S, S, 3), np.uint8); av[:] = GUN; plates(av, 40, 3)
lay = np.zeros_like(av); reactor(lay, S / 2, S / 2, 200); hud(av, S / 2, S / 2, 120)
cv2.imwrite(str(out / "stark-avatar.png"), glow_add(av, lay, 0.9))
print("ok", sorted(p.name for p in out.iterdir()))
