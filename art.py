import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter as G

def save(name, rgb, a):
    a = np.clip(a, 0, 1); out = np.dstack([np.clip(rgb, 0, 1), a]); Image.fromarray((out * 255 + .5).astype("uint8"), "RGBA").save(f"src/art/{name}.png", optimize=True)

def mix(stops, t):
    t = np.clip(t, 0, 1); xs = [s[0] for s in stops]
    return np.dstack([np.interp(t, xs, [s[1][i] / 255 for s in stops]) for i in range(3)])

K = 3; W, H = 120 * K, 190 * K
y, x = np.mgrid[0:H, 0:W].astype(float); u = (x / K - 60); v = y / K
def half(v):
    pts = [(24, 0), (25, 8.5), (33, 9), (34, 7.6), (56, 8), (66, 11), (78, 19), (90, 25), (100, 27), (158, 27), (165, 25.5), (170, 22), (172, 18), (172.4, 0)]
    return np.interp(v, [p[0] for p in pts], [p[1] for p in pts], left=0, right=0)
h = G(half(np.arange(0, 190, 1 / K)), 4)[:, None] * np.ones((1, W))
m = np.clip((h - np.abs(u)) * K / 2 + .5, 0, 1) * (h > .6); m = G(m, 1.0)
q = np.clip(np.abs(u) / np.maximum(h, 1), 0, 1.2)
rim = q ** 5 * m; inner = G(m, 9) * m; edge = np.clip(m - inner, 0, 1) * 1.7
body = mix([(0, (120, 240, 255)), (.35, (96, 150, 255)), (.62, (190, 110, 255)), (.85, (255, 96, 150)), (1, (255, 140, 70))], (v - 24) / 150 + u / 160)
spec = np.exp(-((u + h * .56) / 2.1) ** 2) * m * np.clip((v - 70) / 24, 0, 1) * np.clip((160 - v) / 34, 0, 1); spec2 = np.exp(-((u - h * .68) / 1.1) ** 2) * m * np.clip((v - 92) / 20, 0, 1) * np.clip((150 - v) / 30, 0, 1) * .6
neck = np.exp(-((u + 3.6) / 1.2) ** 2) * m * np.clip((v - 34) / 6, 0, 1) * np.clip((66 - v) / 8, 0, 1) * .8
t = .22; un = u * np.cos(t) + (v - 122) * np.sin(t); vn = -u * np.sin(t) + (v - 122) * np.cos(t)
note = np.clip((8.5 - np.abs(un)) * 1.4 + .5, 0, 1) * np.clip((25 - np.abs(vn)) * 1.4 + .5, 0, 1); note = G(note, 2.2); roll = .72 + .28 * np.cos(un / 8.5 * 1.5); band = np.exp(-(vn / 2.1) ** 2)
glow = G(note, 26) * 1.5
cork = np.clip((7.2 - np.abs(u)) * 1.2 + .5, 0, 1) * np.clip((v - 13) * 1.2, 0, 1) * np.clip((27 - v) * 1.2, 0, 1); cork = G(cork, 2.4)
a = .16 * m + .75 * edge + .5 * rim; rgb = body * (1 + .5 * edge[..., None])
def over(c, ca, rgb, a):
    o = ca + a * (1 - ca); return (c * ca[..., None] + rgb * (a * (1 - ca))[..., None]) / np.maximum(o, 1e-5)[..., None], o
rgb, a = over(np.array([1, .62, .38]) * np.ones((H, W, 3)), np.clip(glow, 0, .6) * m, rgb, a)
nc = np.dstack([roll, roll * (.93 - .5 * band), roll * (.82 - .6 * band)]); rgb, a = over(nc, note * .95, rgb, a)
rgb, a = over(mix([(0, (255, 205, 150)), (1, (214, 120, 84))], (v - 13) / 14), cork * .92, rgb, a)
rgb, a = over(np.ones((H, W, 3)), np.clip(spec * .85 + spec2 + neck, 0, 1), rgb, a)
save("bottle", rgb, np.clip(a, 0, 1))
L = 60 * K; big = np.pad(m, L); gl = G(big, 20 * K) * 1.3 + G(big, 7 * K) * .55; yy, xx = np.mgrid[0:H + 2 * L, 0:W + 2 * L]
gc = mix([(0, (90, 220, 255)), (.4, (110, 120, 255)), (.7, (220, 90, 255)), (1, (255, 90, 110))], (yy - L) / H)
im = Image.fromarray((np.dstack([gc, np.clip(gl * .62, 0, 1)]) * 255).astype("uint8"), "RGBA"); im.resize((240, 310), Image.LANCZOS).save("src/art/glow.png", optimize=True)

P = 500; RW, RH = 1000, 130
yy, xx = np.mgrid[0:RH, 0:RW].astype(float); w = 2 * np.pi * xx / P
def ribbon(name, stops, a1, a2, ph, base, crest, depth, alpha):
    top = base + a1 * np.sin(w + ph) + a2 * np.sin(2 * w - ph * 1.7) + a2 * .5 * np.sin(3 * w + ph); d = yy - top; soft = 5 + 5 * (np.sin(w * 1 + ph + 1) * .5 + .5)
    s = 1 / (1 + np.exp(-d / soft * 2.2)); al = s * (crest * np.exp(-np.clip(d, 0, None) / 9) + (1 - crest) * np.exp(-np.clip(d, 0, None) / depth))
    hue = (.5 + .5 * np.sin(w + ph * 2 + d / 60)); save(name, mix(stops, hue) * 1.0 + (np.exp(-(d / 5) ** 2) * .28)[..., None], al * alpha * np.clip((RH - yy) / 34, 0, 1))
ribbon("deep", [(0, (30, 70, 255)), (.5, (130, 60, 255)), (1, (0, 190, 220))], 11, 5, .4, 34, .25, 60, .85)
ribbon("mid", [(0, (255, 60, 150)), (.45, (170, 80, 255)), (1, (40, 200, 255))], 9, 5, 2.3, 34, .4, 42, .8)
ribbon("near", [(0, (255, 120, 60)), (.4, (255, 80, 140)), (.75, (90, 150, 255)), (1, (80, 240, 220))], 8, 4, 4.1, 34, .5, 34, .82)

K = 3; N = 80 * K; yy, xx = np.mgrid[0:N, 0:N].astype(float); u = (xx + .5) / K - 40; v = (yy + .5) / K - 40; r = np.hypot(u, v); q = r / 34; t = np.arctan2(v, u)
m = np.clip((34 - r) * K + .5, 0, 1); hue = (.5 + .5 * np.sin(t - .5)) * .8 + .2 * (.5 + .5 * np.sin(3 * t + q * 4))
rgb = mix([(0, (70, 235, 255)), (.3, (90, 130, 255)), (.6, (190, 90, 255)), (.85, (255, 90, 170)), (1, (255, 170, 120))], hue)
rim = np.exp(-((q - .955) / .035) ** 2) * .95 + np.clip(q, 0, 1) ** 7 * .5 + .05; a = rim * m + np.exp(-np.clip(r - 34, 0, None) / 1.8) * (1 - m) * .32 * np.clip((40 - r) / 5, 0, 1)
arc = np.exp(-((q - .8) / .05) ** 2) * np.exp(-(np.angle(np.exp(1j * (t + 2.25))) / .42) ** 2); dot = np.exp(-(((u + 7.5) / 2) ** 2 + ((v + 27) / 1.5) ** 2)); low = np.exp(-((q - .83) / .035) ** 2) * np.exp(-(np.angle(np.exp(1j * (t - .85))) / .34) ** 2)
rgb, a = over(np.ones((N, N, 3)), np.clip(arc * .85 + dot * .8 + low * .5, 0, 1) * m, rgb, np.clip(a, 0, 1)); save("bubble", rgb, a)
