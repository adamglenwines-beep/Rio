#!/usr/bin/env python3
"""T1: paints the one picture both boats' rigs use: canvas, rolled-up canvas, wood of the yard, rope.
   python3 tools/kit/props/big_boats/rig/canvas.py [--size 2048]     (numpy, scipy, Pillow)
writes godot/kit/props/bigboats/sail_c.webp (colour; alpha = how bleached) and sail_n.webp (bumps).

How the picture is divided (shaders/big_rig.gdshader `bands`, scripts/big_rig.gd):
  v 0.00-0.80  the big sail: its corner at the yard's fore end is top left, the peak top right, the free corner right below;
               in the other half of the square, upside down, the jib: head top left, free corner bottom left, tack bottom right.
               The seams run up and down the picture, along the sail's aft edge, as they did.
  v 0.80-0.90  canvas rolled up and tied: one tie every quarter of the width, folds along it
  v 0.90-0.96  the yard's wood, along the width
  v 0.96-1.00  rope, along the width
Canvas is painted near white: each boat's own dye is laid over it by the shader (`dye`, and `faded` where the alpha says so)."""
import argparse, os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

ap = argparse.ArgumentParser(); ap.add_argument('--size', type=int, default=2048); ap.add_argument('--out', default=None); A = ap.parse_args()
N = A.size; K = N / 2048.
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = A.out or os.path.join(HERE, '../../../../../godot/kit/props/bigboats')
R = np.random.default_rng(24)
CLOTHS = 20
Y1, Y2, Y3 = int(.80 * N), int(.90 * N), int(.96 * N)


def soft(shape, sx, sy, wrap=True):
    """soft noise, about -1 to 1; sx, sy in dots of the 2048 picture"""
    g = gaussian_filter(R.standard_normal(shape), (sy * K, sx * K), mode='wrap' if wrap else 'reflect')
    return g / (g.std() * 2.2 + 1e-9)


def line(d, w):
    return np.exp(-(d / (w * K)) ** 2)


col = np.ones((N, N, 3), np.float32); pale = np.full((N, N), .35, np.float32); hgt = np.zeros((N, N), np.float32)

# ---------------------------------------------------------------- the canvas
H = Y1; yy, xx = np.mgrid[0:H, 0:N].astype(np.float32)
u, v = xx / N, yy / H
main = v <= u                                                  # the big sail's half
c = np.full((H, N), .90, np.float32); p = np.full((H, N), .38, np.float32); h = np.zeros((H, N), np.float32)
# each cloth is its own bolt of canvas: a little lighter or darker, and its seam a little wavy
wav = soft((H, N), 60, 160) * 1.6 * K
cu = (u + wav / N) * CLOTHS; k = np.clip(np.floor(cu), 0, CLOTHS - 1).astype(int); f = (cu - k)
tone = R.normal(0, .034, (2, CLOTHS)); fade = R.normal(0, .09, (2, CLOTHS)); m = main.astype(int)
c += tone[m, k]; p += fade[m, k]
c += soft((H, N), 1.3, 1.3) * .035 + soft((H, N), 30, 70) * .030 + soft((H, N), 1.2, 9) * .014 + soft((H, N), 22, 1.2) * .018
p += soft((H, N), 90, 160) * .20 + soft((H, N), 16, 34) * .07
d = np.minimum(f, 1 - f) * N / CLOTHS                            # dots to the nearest seam
c -= line(d, 2.2) * .16; c += line(d - 7 * K, 3.) * .035; h += (1 - np.clip(d / (8 * K), 0, 1)) * .9
st = (np.sin(yy / K * 2 * np.pi / 9.) > .25); c -= line(d - 6.5 * K, 1.1) * st * .16                                   # stitches
puck = soft((H, N), 9, 6) * np.exp(-d / (26 * K)); h += puck * 1.1; c += puck * .025                                     # puckers beside it
h += soft((H, N), 34, 120) * 3.2 + soft((H, N), 120, 22) * 1.8 + soft((H, N), 5, 12) * .28                               # it is never flat
# weather: rain runs down from the yard, damp and dirt gather at the foot, sun bleaches the middle and the peak
foot = np.where(main, u - v, 1.) * N                             # dots up from the big sail's foot (along the cloth)
jl = np.where(main, 1., v - u) * N                               # dots in from the jib's luff
streak = np.clip(soft((H, N), 9, 210) + .1, 0, 1) * np.clip(soft((H, N), 90, 90) + .55, 0, 1)
c -= streak * .06; p -= streak * .10
damp = np.clip(1 - np.abs(foot) / (170 * K), 0, 1) ** 1.4 * np.clip(.62 + soft((H, N), 46, 60) * .7, 0, 1) * main
c -= damp * .20; p -= damp * .34
damp2 = np.clip((v - .90) / .1, 0, 1) * ~main * np.clip(.6 + soft((H, N), 46, 60) * .7, 0, 1); c -= damp2 * .16; p -= damp2 * .25
p += np.where(main, np.clip(1 - v * 1.7, 0, 1) * .20, 0)
mould = np.clip(soft((H, N), 5, 5) - .62, 0, 1) * np.clip(soft((H, N), 120, 120), 0, 1); c -= mould * .22


def over(mask, tone_, pale_, lift=1.0, stitch=True):
    """a piece of canvas sewn on: mask = dots inside its edge (negative outside)"""
    global c, p, h
    on = np.clip(mask / (1.5 * K) + .5, 0, 1)
    c = c * (1 - on * .75) + (c * .4 + (.90 + tone_) * .6) * on * .75; p = p * (1 - on) + (p * .35 + pale_ * .65) * on
    h += on * lift
    c -= line(mask, 1.6) * .20
    if stitch:
        s2 = np.sin((xx + yy) / K * 2 * np.pi / 12.) > .1; c -= line(mask - 7 * K, 1.2) * s2 * .18


def box(x, y, w, l, a=0.):
    """dots inside a rounded, slightly crooked piece at x, y (0 to 1 of the canvas), w by l dots"""
    X, Y = (xx - x * N), (yy - y * H); ca, sa = np.cos(a), np.sin(a); X, Y = X * ca + Y * sa + wav * 2, -X * sa + Y * ca + wav * 1.5
    return np.minimum(w * K / 2 - np.abs(X), l * K / 2 - np.abs(Y))


# stronger cloth in the corners, two layers
for x, y, on in [(1., 1., main), (1., 0., main), (0., 0., main)]:
    q = np.hypot((xx - x * N) * 1.1, yy - y * H)
    for r, t in [(250, -.03), (170, -.05)]:
        over(np.where(on, (r if y or x == 0 else r * .8) * K - q, -99), t, .30, .7)
for x, y in [(0., 1.), (0., 0.), (1., 1.)]:
    q = np.hypot(xx - x * N, yy - y * H)
    over(np.where(main, -99, 190 * K - q), -.04, .30, .7)
# the bands the reefs are taken in on, along the yard, with their eyes
for rv in (.13, .24):
    b = 15 * K - np.abs(yy - rv * H + wav * 1.5); over(np.where(main, b, -99), -.02, .34, .6)
    for i in range(2, 26):
        q = np.hypot(xx - (rv + .02 + (1 - rv) * i / 26.) * N, yy - rv * H); c -= line(q, 4.) * .45 * main; h += line(q - 5 * K, 2.5) * .8
# mended places: (x, y, wide, high, turn, tone, bleached)
for x, y, w, l, a, t, b in [(.62, .33, 96, 150, .04, .05, .85), (.86, .60, 88, 210, -.03, -.09, .10), (.745, .52, 60, 64, .3, .04, .75), (.44, .20, 84, 92, -.05, -.07, .12),
                            (.90, .30, 70, 120, .02, .06, .8), (.70, .16, 44, 60, .1, -.10, .05), (.955, .77, 60, 130, 0., .05, .7),
                            (.12, .52, 78, 130, .03, -.07, .15), (.27, .80, 80, 74, -.12, .05, .8), (.07, .30, 48, 56, .2, .05, .75)]:
    over(box(x, y, w, l, a), t, b, .9)
# the hem all round, and the rope sewn to it
edge = np.minimum(np.where(main, np.minimum(np.minimum(yy, N - 1 - xx), foot * .71), 1e9), np.where(main, 1e9, np.minimum(np.minimum(xx, H - 1 - yy), jl * .71)))
over(np.where(edge < 26 * K, 1., -1.) * np.abs(26 * K - edge), -.03, .30, .5)
rope = np.clip(1 - np.abs(edge - 5 * K) / (6 * K), 0, 1); tw = .75 + .25 * np.sin((xx * 1. + yy * .6) / K * 2 * np.pi / 14.)
c = c * (1 - rope * .6) + .62 * tw * rope * .6; p = p * (1 - rope); h += rope * 2.2
warm = np.stack([np.ones_like(c), .985 - (1 - np.clip(c, 0, 1)) * .10, .965 - (1 - np.clip(c, 0, 1)) * .22], -1)
col[:H] = np.clip(c, .25, 1.05)[..., None] * warm; pale[:H] = np.clip(p, .12, 1); hgt[:H] = h

# ---------------------------------------------------------------- rolled up and tied: four stretches between ties, folds run along and gather at the ties
H = Y2 - Y1; yy, xx = np.mgrid[0:H, 0:N].astype(np.float32); u = xx / N * 4; v = yy / H; cc = u - np.floor(u); mid = np.sin(cc * np.pi)
c = np.full((H, N), .86, np.float32); h = np.zeros((H, N), np.float32); p = .30 + soft((H, N), 80, 14) * .14
lines = soft((H, N), 900, 1.0) * 0
for q in range(4):
    for j in range(15):
        n = np.floor(u) == q; at = R.uniform(0, 1); bow = R.normal(0, .10); lean = R.normal(0, .05); wd = R.uniform(.010, .026); a0 = R.uniform(.35, 1)
        dv = (v - at - bow * mid - lean * (cc - .5) + .5) % 1. - .5
        g = np.exp(-(dv / wd) ** 2) * n * a0 * np.clip(1.2 - R.uniform(0, .9) * mid, .1, 1)
        c -= g * .30; h -= g * 3.4; g2 = np.exp(-((dv - wd * 1.9) / wd) ** 2) * n * a0; c += g2 * .05; h += g2 * 1.6
c += soft((H, N), 1.3, 1.3) * .03 + soft((H, N), 24, 9) * .05; c -= np.clip(1 - mid * 4, 0, 1) * .16
p = p - np.clip(soft((H, N), 60, 9), 0, 1) * .2
col[Y1:Y2] = np.clip(c, .25, 1)[..., None] * np.array([1, .975, .94]); pale[Y1:Y2] = np.clip(p, .12, 1); hgt[Y1:Y2] = h

# ---------------------------------------------------------------- the yard: a peeled spar, grey where the weather gets at it
H = Y3 - Y2; g = soft((H, N), 110, 1.0) * .5 + soft((H, N), 260, 2.4) * .5; c = .56 + g * .11 + soft((H, N), 160, 20) * .05
crack = np.clip(soft((H, N), 70, .8) - .75, 0, 1); c -= crack * .9; h = g * .9 - crack * 7
grey = np.clip(.45 + soft((H, N), 120, 24) * .5, 0, 1)[..., None]
for _ in range(26):
    kx, ky = R.uniform(0, N), R.uniform(0, H); q = np.hypot((np.mgrid[0:H, 0:N][1] - kx) * .45, np.mgrid[0:H, 0:N][0] - ky); s = R.uniform(3, 7); c -= line(q, s) * .22
col[Y2:Y3] = np.clip(c, .12, 1)[..., None] * (np.array([1.08, .98, .84]) * (1 - grey) + np.array([1.0, 1.0, .98]) * grey); pale[Y2:Y3] = 1; hgt[Y2:Y3] = h
# ---------------------------------------------------------------- rope: three strands, laid
H = N - Y3; yy, xx = np.mgrid[0:H, 0:N].astype(np.float32); w = (xx / N * 48 + yy / H * 1.6) % 1.; s = np.sin(w * np.pi)
c = .40 + .34 * s ** .7 + soft((H, N), 2, 2) * .05 + soft((H, N), 60, 30) * .04
col[Y3:] = np.clip(c, .1, 1)[..., None] * np.array([1.02, 1., .95]); pale[Y3:] = 1; hgt[Y3:] = s * 5

os.makedirs(OUT, exist_ok=True)
Image.fromarray((np.dstack([np.clip(col, 0, 1), pale]) * 255).round().astype(np.uint8), 'RGBA').save(os.path.join(OUT, 'sail_c.webp'), quality=88, method=6, exact=True)
gy, gx = np.gradient(hgt); s = .75 / K; n = np.dstack([-gx * s, gy * s, np.ones_like(gx)]); n /= np.linalg.norm(n, axis=-1, keepdims=True)
Image.fromarray(((n * .5 + .5) * 255).round().astype(np.uint8), 'RGB').save(os.path.join(OUT, 'sail_n.webp'), quality=90, method=6)
b = np.clip(col[Y3:], 0, 1); print('ROPE_MEAN in shaders/big_rig.gdshader:', np.where(b <= .04045, b / 12.92, ((b + .055) / 1.055) ** 2.4).mean((0, 1)).round(3))
print('written', N, [os.path.getsize(os.path.join(OUT, f)) // 1024 for f in ('sail_c.webp', 'sail_n.webp')], 'KB')
