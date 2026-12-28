"""AS1 (28 Dec 2026): the pictures of plain wood, wicker and wrought iron for the props (painted here, nothing copied). Each repeats without a seam.
Run: python3 tools/kit/props/surfaces_tex.py      Writes godot/kit/props/surfaces/{wood,wicker,iron}_{c,n}.jpg. Needs numpy and Pillow.
wood: the grain runs from left to right; 1 m by 0.5 m. wicker: the lower 13 of 16 parts are weave (24 rows, 24 stakes: 0.29 m high, 0.65 m round), the upper 3 parts one peeled cane that runs from left to right."""
import os

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../godot/kit/props/surfaces")
rng = np.random.default_rng(7)


def noise(h, w, sy, sx):
    """Soft noise that repeats, stretched: sy, sx = how large its spots are (dots)."""
    f = np.fft.rfft2(rng.standard_normal((h, w))); y = np.fft.fftfreq(h)[:, None]; x = np.fft.rfftfreq(w)[None]
    a = np.fft.irfft2(f * np.exp(-2 * (np.pi * np.pi) * ((y * sy) ** 2 + (x * sx) ** 2)), (h, w)); return a / a.std()


def bumps(h, deep):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * deep; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * deep
    n = np.stack([-gx, gy, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True); return n * 0.5 + 0.5


def save(name, a, q=90):
    Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype("u1")).save(os.path.join(OUT, name), quality=q)


def mix(a, b, t):
    return np.array(a) * (1 - t[..., None]) + np.array(b) * t[..., None]


def soft(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1); return t * t * (3 - 2 * t)


def wood():
    n = 512; bend = noise(n, n, 40, 90) * 7
    y = (np.arange(n)[:, None] + bend) ; g = noise(n, n, 1.0, 60); g2 = noise(n, n, 3.5, 120); g3 = noise(n, n, 16, 160)
    row = np.clip(y, -1e9, 1e9).astype(int) % n; col = np.arange(n)[None].repeat(n, 0); G, G2 = g[row, col], g2[row, col]
    crack = soft(noise(n, n, 0.7, 34)[row, col], 2.1, 3.0)
    for _ in range(5):                                         # knots: the grain runs round them
        cy, cx = rng.integers(0, n, 2); dy = (np.arange(n)[:, None] - cy + n / 2) % n - n / 2; dx = (np.arange(n)[None] - cx + n / 2) % n - n / 2
        d = np.hypot(dy * 1.5, dx * 0.55); k = np.exp(-(d / 11) ** 2); G = G - 2.6 * k + 0.9 * np.sin(d * 0.9) * np.exp(-(d / 26) ** 2)
    t = 0.5 + 0.16 * G + 0.15 * G2 + 0.10 * g3
    c = mix((0.40, 0.295, 0.20), (0.75, 0.625, 0.47), np.clip(t, 0, 1)); grey = soft(noise(n, n, 30, 110) + 0.25 * G, 0.1, 1.9)
    c = c * (1 - 0.55 * grey[..., None]) + np.array((0.66, 0.62, 0.56)) * (0.72 + 0.45 * t[..., None]) * 0.55 * grey[..., None]      # bleached by the sun
    c = c * (1 - 0.6 * crack[..., None]); save("wood_c.jpg", c); save("wood_n.jpg", bumps(0.5 * G + 0.25 * G2 - 1.6 * crack, 0.30))


def wicker():
    w, h, H = 1024, 512, 512 * 13 // 16; rows, stakes = 24, 24; x = (np.arange(w) + 0.5) / w * stakes; y = (np.arange(H) + 0.5) / H * rows
    X, Y = np.meshgrid(x, y); r = np.floor(Y).astype(int); u = Y - r - 0.5; wave = np.cos(np.pi * (X + r))                     # over one stake, behind the next
    round_ = np.sqrt(np.clip(1 - (u * 2.05) ** 2, 0, 1)); high = 0.55 + 0.38 * wave; hgt = round_ * high
    st = np.abs((X - np.floor(X)) - 0.5); post = np.sqrt(np.clip(1 - (st / 0.17) ** 2, 0, 1)) * 0.52; top = np.maximum(hgt, post); is_post = post > hgt
    tone = rng.uniform(-1, 1, (rows, stakes // 2))[r, (np.floor((X + r + 0.5) / 2).astype(int)) % (stakes // 2)]; fib = noise(H, w, 0.8, 14)
    t = np.clip(0.5 + 0.22 * tone + 0.08 * fib, 0, 1); c = mix((0.47, 0.32, 0.17), (0.79, 0.62, 0.40), t); c = np.where(is_post[..., None], c * np.array((0.80, 0.77, 0.72)), c)
    c *= (0.40 + 0.68 * soft(top, 0.02, 0.75))[..., None]
    k = h - H; v = (np.arange(k) + 0.5) / k * 2 - 1; cane = np.sqrt(np.clip(1 - v * v, 0, 1))[:, None].repeat(w, 1); f2 = noise(k, w, 1.2, 26); node = sum(np.exp(-(((np.arange(w) - q + w / 2) % w - w / 2) / 2.5) ** 2) for q in rng.integers(0, w, 9))[None]
    c2 = mix((0.52, 0.37, 0.21), (0.80, 0.64, 0.42), np.clip(0.55 + 0.17 * f2, 0, 1)) * (0.80 + 0.2 * cane)[..., None] * (1 - 0.35 * node)[..., None]
    col = np.concatenate([c2, c]); hh = np.concatenate([0.10 * f2 + 0.0 * cane, top * 5 + 0.1 * fib]); n = bumps(hh, 0.55); n[k - 2:k + 2] = n[-2:] = n[:2] = (0.5, 0.5, 1)
    save("wicker_c.jpg", col); save("wicker_n.jpg", n)


def iron():
    n = 256; a, b, d = noise(n, n, 7, 7), noise(n, n, 1.2, 1.2), noise(n, n, 22, 22); rust = soft(d + 0.45 * a + 0.3 * b, 0.55, 2.0)
    c = np.array((0.205, 0.200, 0.200)) * (1 + 0.10 * a + 0.07 * b)[..., None]; c = c * (1 - rust[..., None]) + np.array((0.34, 0.205, 0.13)) * (1 + 0.14 * b)[..., None] * rust[..., None]
    save("iron_c.jpg", c); save("iron_n.jpg", bumps(0.8 * noise(n, n, 5, 5) + 0.12 * b, 0.35))


os.makedirs(OUT, exist_ok=True)
wood(); wicker(); iron()
