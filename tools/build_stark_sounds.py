"""Stark sound theme: clean J.A.R.V.I.S.-style UI tones (original, synthesized). Usage: build_stark_sounds.py OUT/stereo"""
import subprocess, sys
from pathlib import Path
import numpy as np
from scipy.signal import fftconvolve

SR = 44100
OUT = Path(sys.argv[1]); OUT.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(7)
def t_(d): return np.arange(int(SR * d)) / SR
def ping(f, d=.35, amp=1.0):                       # glassy UI ping: sine + soft 2nd/3rd partials, fast decay
    t = t_(d); e = np.exp(-t * 9 / d) * (1 - np.exp(-t * 900))
    return amp * e * (np.sin(2 * np.pi * f * t) + .25 * np.sin(2 * np.pi * 2 * f * t) + .08 * np.sin(2 * np.pi * 3.01 * f * t))
def gliss(f0, f1, d=.6, amp=.6):                   # power-up / power-down sweep
    t = t_(d); f = f0 * (f1 / f0) ** (t / d); ph = 2 * np.pi * np.cumsum(f) / SR
    e = np.sin(np.pi * t / d) ** 1.5
    return amp * e * (np.sin(ph) + .3 * np.sin(2 * ph))
def servo(d=.5, lo=300, hi=2400, amp=.5):           # filtered-noise servo whoosh
    n = rng.normal(size=int(SR * d)); spec = np.fft.rfft(n); fr = np.fft.rfftfreq(len(n), 1 / SR)
    spec[(fr < lo) | (fr > hi)] = 0; y = np.fft.irfft(spec, len(n)); t = t_(d)
    return amp * y / np.abs(y).max() * np.sin(np.pi * t / d) ** 2
def hum(f=55, d=1.2, amp=.5):
    t = t_(d); return amp * np.sin(2 * np.pi * f * t) * np.sin(np.pi * t / d)
def place(*parts):
    n = max(int(o * SR) + len(s) for o, s in parts); y = np.zeros(n)
    for o, s in parts: y[int(o * SR): int(o * SR) + len(s)] += s
    return y
def room(y, wet=.18, d=.9):
    ir = rng.normal(size=int(SR * d)) * np.exp(-np.arange(int(SR * d)) / (SR * d / 5)); ir /= np.abs(ir).sum() / 6
    w = fftconvolve(y, ir)[: len(y) + int(SR * .3)]; y = np.pad(y, (0, len(w) - len(y)))
    return (1 - wet) * y + wet * w
def save(name, y, peak=.5):
    y = room(y); y = y / max(np.abs(y).max(), 1e-6) * peak
    fade = min(int(.02 * SR), len(y)); y[-fade:] *= np.linspace(1, 0, fade)
    pcm = (np.stack([y, np.roll(y, int(.0006 * SR)) * .97], 1) * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "5", str(OUT / f"{name}.oga")], input=pcm, check=True)

E5, A5, B5, C6, E6, A4, E4 = 659.3, 880, 987.8, 1046.5, 1318.5, 440, 329.6
sounds = {
 "bell":                 place((0, ping(A5, .5)), (.09, ping(E6, .5, .6))),
 "message-new-instant":  place((0, ping(E5, .3)), (.1, ping(B5, .45))),
 "message":              place((0, ping(B5, .4))),
 "complete":             place((0, ping(E5, .3)), (.09, ping(A5, .3)), (.18, ping(E6, .5))),
 "dialog-information":   place((0, ping(A5, .4))),
 "dialog-warning":       place((0, ping(E5, .35)), (.18, ping(E5, .35))),
 "dialog-error":         place((0, ping(A4, .35)), (.16, ping(A4 * .94, .5)), (0, hum(70, .5, .4))),
 "desktop-login":        place((0, gliss(110, 880, 1.4, .5)), (0, hum(55, 1.8, .35)), (1.2, ping(A5, .7)), (1.32, ping(E6, .9, .7))),
 "desktop-logout":       place((0, ping(E6, .4, .6)), (.12, gliss(880, 110, 1.1, .45))),
 "device-added":         place((0, ping(E5, .3)), (.08, ping(A5, .4))),
 "device-removed":       place((0, ping(A5, .3)), (.08, ping(E5, .4))),
 "power-plug":           place((0, gliss(220, 660, .35, .5)), (.3, ping(A5, .35))),
 "power-unplug":         place((0, gliss(660, 220, .35, .5))),
 "battery-low":          place((0, ping(E5, .3)), (.4, ping(E5, .3)), (.8, ping(E5 * .89, .5))),
 "screen-capture":       place((0, servo(.22, 2000, 8000, .6)), (.05, ping(E6, .25, .5))),
 "trash-empty":          place((0, servo(.7, 150, 1500, .8))),
 "audio-volume-change":  place((0, ping(C6, .15, .7))),
 "window-attention":     place((0, ping(B5, .3)), (.12, ping(B5, .3, .7))),
 "service-login":        place((0, gliss(330, 990, .45, .5)), (.4, ping(A5, .4))),
 "service-logout":       place((0, gliss(990, 330, .45, .5))),
 "network-connectivity-established": place((0, ping(E5, .3)), (.08, ping(A5, .3)), (.16, ping(C6, .4))),
 "network-connectivity-lost":        place((0, ping(C6, .3)), (.1, ping(E5, .45))),
 "software-update-available":        place((0, ping(A5, .3)), (.12, ping(E6, .45, .7))),
}
for n, y in sounds.items(): save(n, y)
(OUT.parent / "index.theme").write_text("[Sound Theme]\nName=Stark\nComment=Clean J.A.R.V.I.S.-style interface tones (original, synthesized)\n"
                                        "Inherits=Yaru,freedesktop\nDirectories=stereo\n\n[stereo]\nOutputProfile=stereo\n")
print(len(sounds), "sounds")
