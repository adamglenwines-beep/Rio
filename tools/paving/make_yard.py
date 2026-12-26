#!/usr/bin/env python3
"""V10 (26 Dec 2026): the ground of the back yards, as two pictures made here from sums (nobody's photo in them).

  python3 tools/paving/make_yard.py [preview.jpg]

godot/textures/paving/yard_earth_c.jpg   trodden earth with fine gravel in it: only light and dark round a middle grey, and a little warm and
                                         cool; the colour itself is in data/soft_foot.json (yard.colour)
godot/textures/paving/yard_stones.png    the pebbles that lie on it: red, green = which way their face leans (as a map of bumps), blue = 0 far from a
                                         pebble, rising to 0.5 at its edge (the soft dark round it), 0.5 to 1 on the pebble, its height; alpha = a number
                                         that is the same all over one pebble: the shader lays only those below the share it wants there
Both cover TILE metres and go on without a seam."""
import os, sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, distance_transform_edt

N, TILE = 1024, 2.4
PX = N / TILE                                   # dots a metre
rng = np.random.default_rng(20261226)
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "godot", "textures", "paving")


def noise(sigma, seed):
    r = np.random.default_rng(seed).standard_normal((N, N))
    a = gaussian_filter(r, sigma, mode="wrap")
    return (a - a.mean()) / a.std()


def stone(h, who, cx, cy, r, flat, k, lift):
    """One stone: an uneven rounded shape, r dots long, into the height map h where it stands higher."""
    m = int(r * 1.4) + 2
    y, x = np.mgrid[-m:m + 1, -m:m + 1].astype(float)
    x -= cx - int(cx)
    y -= cy - int(cy)
    a = rng.random() * np.pi
    u, v = x * np.cos(a) + y * np.sin(a), (-x * np.sin(a) + y * np.cos(a)) / flat
    th = np.arctan2(v, u)
    p = rng.random(3) * 6.3
    edge = r * (1 + 0.10 * np.sin(2 * th + p[0]) + 0.08 * np.sin(3 * th + p[1]) + 0.05 * np.sin(5 * th + p[2]))
    d = np.hypot(u, v) / edge
    top = np.clip(1 - d ** 3.2, 0, 1) ** 0.6 * lift * (1 + 0.25 * (u * np.cos(p[0]) + v * np.sin(p[0])) / r)
    iy = (np.arange(-m, m + 1) + int(cy)) % N
    ix = (np.arange(-m, m + 1) + int(cx)) % N
    was = h[np.ix_(iy, ix)]
    over = (d < 1) & (top > was)
    h[np.ix_(iy, ix)] = np.where(over, top, was)
    if who is not None:
        w = who[np.ix_(iy, ix)]
        who[np.ix_(iy, ix)] = np.where(over, k, w)


def lean(h, strength):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * strength
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * strength
    n = np.stack([-gx, -gy, np.ones_like(h)], -1)
    return n / np.linalg.norm(n, axis=-1, keepdims=True)


# ---- the earth: trodden, with grit of 3 to 12 mm half sunk in it
grit = np.zeros((N, N))
gid = np.zeros((N, N))
for i in range(15000):
    r = 0.5 * PX * (0.0035 + 0.0085 * rng.random() ** 2.6)
    stone(grit, gid, rng.random() * N, rng.random() * N, max(r, 1.0), 0.6 + 0.4 * rng.random(), i + 1, r * (0.35 + 0.5 * rng.random()))
tone = rng.normal(0, 1, 15001)
tone[0] = 0
warm = rng.normal(0, 1, 15001)
warm[0] = 0
here = gid.astype(int)
earth_h = grit + 1.1 * noise(9, 1) + 0.5 * noise(3, 2) + 0.28 * noise(1.0, 3)
n = lean(earth_h, 0.5)
light = (n @ np.array([0.45, -0.45, 0.77])) / 0.77       # a little light and dark of its own, so that it is not flat in the shade either
grey = 0.56 * (1 + 0.35 * (light - 1)) * (1 + 0.045 * noise(40, 4) + 0.035 * noise(14, 5) + 0.03 * noise(1.2, 6))
grey *= 1 + np.where(here > 0, 0.05 + 0.13 * tone[here], 0)
hollow = np.clip(gaussian_filter(grit, 2.5, mode="wrap") - grit, 0, 1.2)
grey *= 1 - 0.16 * hollow
w = 0.008 * noise(26, 7) + np.where(here > 0, 0.035 * warm[here], 0)
c = np.stack([grey * (1 + w), grey, grey * (1 - 1.3 * w)], -1)
c *= 0.5 / c.mean()
Image.fromarray((np.clip(c, 0, 1) * 255 + 0.5).astype(np.uint8)).save(os.path.join(OUT, "yard_earth_c.jpg"), quality=93)

# ---- the pebbles, 1.2 to 6 cm, more of the small ones, most of them lying in loose groups
ph = np.zeros((N, N))
who = np.zeros((N, N))
crowd = noise(60, 11)
count = 0
for _ in range(4000):
    x, y = rng.random(2) * N
    if rng.random() > 0.12 + 0.5 * max(0.0, crowd[int(y), int(x)]):
        continue
    r = 0.5 * PX * (0.012 + 0.046 * rng.random() ** 3.0)
    m = int(r * 1.5) + 2
    iy, ix = (np.arange(-m, m + 1) + int(y)) % N, (np.arange(-m, m + 1) + int(x)) % N
    if ph[np.ix_(iy, ix)].max() > 0:
        continue                                # no two on top of each other
    count += 1
    stone(ph, who, x, y, r, 0.58 + 0.38 * rng.random(), count, r * (0.35 + 0.3 * rng.random()))
rank = rng.permutation(count) / count
big = np.tile(who, (3, 3))
d, at = distance_transform_edt(big == 0, return_indices=True)
d = d[N:2 * N, N:2 * N]
near = big[at[0][N:2 * N, N:2 * N], at[1][N:2 * N, N:2 * N]].astype(int) - 1        # which pebble is nearest: its number reaches past its edge
n = lean(gaussian_filter(ph, 0.7, mode="wrap"), 1.0)
over = who > 0
b = np.where(over, 0.55 + 0.45 * np.clip(ph / (0.5 * PX * 0.02), 0, 1), 0.45 * np.exp(-d / (0.006 * PX)))
img = np.stack([n[..., 0] * 0.5 + 0.5, n[..., 1] * 0.5 + 0.5, b, rank[near] * 0.98 + 0.01], -1)
Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(OUT, "yard_stones.png"))
print("pebbles:", count, "= %.0f a square metre" % (count / TILE / TILE), "cover %.1f%%" % (100 * over.mean()))

if len(sys.argv) > 1:                           # a look at them without the game
    base = np.array([0.80, 0.67, 0.48])
    q = c / 0.5 * base
    lit = np.clip((n @ np.array([0.5, -0.5, 0.7])) / 0.7, 0.3, 1.5)[..., None]
    show = (rank[near] < 0.5)[..., None]
    p = base * (0.8 + 0.4 * ((rank[near] * 7.3) % 1))[..., None] * lit
    q = q * (1 - np.where(show & ~over[..., None], b[..., None], 0))
    q = np.where(show & over[..., None], p, q)
    Image.fromarray((np.clip(q, 0, 1) * 255).astype(np.uint8)).save(sys.argv[1], quality=90)
