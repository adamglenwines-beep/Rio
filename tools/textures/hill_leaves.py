#!/usr/bin/env python3
"""X3 (plots, checks and cliffs run): the leaf picture of the hill plants, drawn by us from lines and curves (nothing in it comes from
anybody else). 4 x 4 pictures of 512, leaves with see-through edges. What is in which: `cells` in godot/data/hill_plants.json.

    pip install cairocffi pillow numpy
    python3 tools/textures/hill_leaves.py            -> godot/textures/hill_leaves.webp

The same picture every time (Random(7)). It is the one of the mock-up Adam approved on 25 Dec 2026; only the see-through part
is coloured to the very edge of each picture now, so that a plant far away does not get a dark rim."""
import math
import os
import random

import cairocffi as cairo
import numpy as np
from PIL import Image, ImageFilter

N, C = 2048, 512
OUT = os.path.join(os.path.dirname(__file__), "../../godot/textures/hill_leaves.webp")
surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, N, N)
g = cairo.Context(surf)
R = random.Random(7)


def leaf(x, y, ang, L, W, col, rng, vein=True, tip=.62, shade=1.0):
    """One leaf, L long and W wide, out of (x, y): lighter on one side of its middle, darker at its foot."""
    r, gg, b = [max(0, min(1, c * shade)) for c in col]
    g.save()
    g.translate(x, y)
    g.rotate(ang)                                       # the leaf runs along +x

    def path():
        g.move_to(0, 0)
        g.curve_to(L * .25, -W * .62, L * tip, -W * .55, L, 0)
        g.curve_to(L * tip, W * .55, L * .25, W * .62, 0, 0)

    path()
    p = cairo.LinearGradient(0, -W * .5, 0, W * .5)
    p.add_color_stop_rgb(0, r * 1.12, gg * 1.12, b * 1.05)
    p.add_color_stop_rgb(.47, r * .92, gg * .92, b * .9)
    p.add_color_stop_rgb(.53, r * .70, gg * .72, b * .72)
    p.add_color_stop_rgb(1, r * .86, gg * .86, b * .84)
    g.set_source(p)
    g.fill_preserve()
    g.set_source_rgba(r * .45, gg * .48, b * .45, .55)
    g.set_line_width(max(.8, W * .05))
    g.stroke()
    p = cairo.LinearGradient(0, 0, L, 0)
    p.add_color_stop_rgba(0, 0, 0, 0, .38)
    p.add_color_stop_rgba(.45, 0, 0, 0, 0)
    p.add_color_stop_rgba(1, 1, 1, .8, .12)
    path()
    g.set_source(p)
    g.fill()
    if vein:
        g.move_to(0, 0)
        g.line_to(L * .94, 0)
        g.set_source_rgba(min(1, r * 1.6 + .1), min(1, gg * 1.5 + .1), min(1, b * 1.4 + .05), .55)
        g.set_line_width(max(.7, W * .055))
        g.stroke()
    g.restore()


def stem(pts, w, col):
    g.move_to(*pts[0])
    for q in pts[1:]:
        g.line_to(*q)
    g.set_source_rgb(*col)
    g.set_line_width(w)
    g.set_line_cap(cairo.LINE_CAP_ROUND)
    g.set_line_join(cairo.LINE_JOIN_ROUND)
    g.stroke()


def var(c, rng, v=.14):
    """The colour, a little lighter or darker, warmer or colder."""
    k = 1 + rng.uniform(-v, v)
    h = rng.uniform(-.05, .05)
    return (c[0] * k * (1 + h), c[1] * k, c[2] * k * (1 - h))


def dot(x, y, r, c):
    g.arc(x, y, r, 0, 7)
    g.set_source_rgb(*c)
    g.fill()
    g.arc(x - r * .25, y - r * .3, r * .45, 0, 7)
    g.set_source_rgba(1, 1, 1, .25)
    g.fill()


def sprig(cx, cy, ang, L, n, ll, lw, col, rng, spread=.95, young=None):
    """One twig with leaves on both sides."""
    bend = rng.uniform(-.25, .25)
    P = []
    for i in range(13):
        t = i / 12
        a = ang + bend * t
        P.append((cx + math.cos(a) * L * t, cy + math.sin(a) * L * t))
    stem(P, 3.2, (.22, .17, .10))
    for k in range(n):
        t = .10 + .9 * k / (n - 1)
        i = min(11, int(t * 12))
        f = t * 12 - i
        x = P[i][0] + (P[i + 1][0] - P[i][0]) * f
        y = P[i][1] + (P[i + 1][1] - P[i][1]) * f
        a = ang + bend * t
        for s in (-1, 1):
            c = var(col if young is None or t < .72 else young, rng)
            sz = (1 - .35 * t) * rng.uniform(.82, 1.12)
            leaf(x, y, a + s * spread * rng.uniform(.75, 1.15) * (1 - .45 * t), ll * sz, lw * sz, c, rng, shade=.72 + .38 * t)
    leaf(P[-1][0], P[-1][1], ang + bend, ll * .8, lw * .8, var(young or col, rng), rng)


def cell(i, j):
    g.save()
    g.translate(i * C, j * C)
    g.rectangle(0, 0, C, C)
    g.clip()


def end():
    g.restore()


def times(c, k):
    return tuple(v * k for v in c)


MASTIC, MYRTLE, ROSE = (.19, .29, .12), (.15, .27, .11), (.36, .42, .27)
ROSEMARY, SPURGE = (.27, .35, .24), (.36, .46, .20)

# 0,0 and 1,0: twigs of mastic and of myrtle from above
for j, (col, y) in enumerate([(MASTIC, (.33, .43, .17)), (MYRTLE, (.30, .44, .16))]):
    cell(j, 0)
    for ring, (n, L) in enumerate([(9, 205), (7, 140), (5, 80)]):
        for k in range(n):
            a = 6.283 * (k + R.random() * .5) / n
            sprig(256, 256, a, L * R.uniform(.88, 1.1), 8 if ring < 2 else 5, 64 if j == 0 else 52, 24 if j == 0 else 23,
                  times(col, .72 + .17 * ring), R, young=times(y, .8 + .15 * ring))
    end()

# 2,0 and 3,0: the same two from the side
for j, (col, y, ll, lw) in enumerate([(MASTIC, (.33, .43, .17), 66, 24), (MYRTLE, (.32, .46, .17), 54, 24)]):
    cell(2 + j, 0)
    for a, L, sh in [(-1.95, 300, .75), (-1.2, 310, .75), (-2.3, 250, .8), (-.85, 245, .8), (-1.72, 400, .95), (-1.42, 410, 1.05), (-1.57, 455, 1.12)]:
        sprig(256, 500, a, L, 11, ll, lw, times(col, sh), R, young=y)
    end()

# 0,1: rock rose (cistus): grey-green leaves, white and pink flowers
cell(0, 1)
for a, L, sh in [(-2.1, 270, .8), (-1.05, 275, .8), (-1.8, 370, .95), (-1.3, 380, 1), (-1.57, 420, 1.08)]:
    sprig(256, 500, a, L, 9, 74, 24, times(ROSE, sh), R, young=(.47, .52, .33))
for k in range(9):
    x, y = R.uniform(95, 415), R.uniform(60, 290)
    r = R.uniform(21, 29)
    pk = R.choice([(.93, .90, .87), (.93, .90, .87), (.83, .52, .68)])
    for p in range(5):
        a = 6.283 * p / 5 + k
        g.save()
        g.translate(x + math.cos(a) * r * .55, y + math.sin(a) * r * .5)
        g.rotate(a)
        g.scale(1, .86)
        q = cairo.RadialGradient(-r * .4, 0, 1, 0, 0, r * .66)
        q.add_color_stop_rgb(0, *times(pk, .80))
        q.add_color_stop_rgb(1, *pk)
        g.arc(0, 0, r * .62, 0, 7)
        g.set_source(q)
        g.fill()
        g.restore()
    dot(x, y, r * .27, (.90, .68, .14))
end()

# 1,1 and 2,1: rosemary, first try (both are drawn over further down; kept so that what comes after it stays the same picture)
for j in (0, 1):
    cell(1 + j, 1)
    for k in range(15):
        a = -1.57 + R.uniform(-.75, .75)
        L = R.uniform(250, 440) * (1 - .25 * abs(a + 1.57))
        x0 = 256 + R.uniform(-50, 50)
        sh = R.uniform(.75, 1.12)
        stem([(x0, 505), (x0 + math.cos(a) * L, 505 + math.sin(a) * L)], 3, (.27, .22, .16))
        n = int(L / 8)
        for i in range(n):
            t = .12 + .88 * i / n
            x = x0 + math.cos(a) * L * t
            y = 505 + math.sin(a) * L * t
            for s in (-1, 1):
                leaf(x, y, a + s * R.uniform(.45, .85), R.uniform(22, 32), 5.4, var(ROSEMARY, R), R, vein=False, shade=sh * (.75 + .35 * t))
            if j == 0 and t > .45 and R.random() < .33:
                dot(x + R.uniform(-7, 7), y + R.uniform(-4, 4), R.uniform(4, 6.5), (.47 + R.uniform(-.06, .06), .45, .76))
    end()

# 3,1: tree spurge: heads of leaves with lime-yellow flowers, from the side
cell(3, 1)
for a, L in [(-2.25, 300), (-.9, 300), (-1.95, 380), (-1.2, 385), (-1.57, 420)]:
    x, y = 256 + math.cos(a) * L * .62, 500 + math.sin(a) * L * .62
    stem([(256, 505), (x, y)], 6, (.42, .31, .20))
    for k in range(20):
        b = 6.283 * k / 20 + R.random() * .3
        leaf(x, y, b, R.uniform(74, 104), 13, var(SPURGE, R), R, shade=.72 + .3 * (math.sin(-b) * .5 + .5))
    for k in range(11):
        b = -1.57 + R.uniform(-1.25, 1.25)
        r = R.uniform(28, 96)
        X, Y = x + math.cos(b) * r, y + math.sin(b) * r - 14
        for p in range(4):
            leaf(X, Y, b + (p - 1.5) * .75, R.uniform(22, 30), 20, var((.76, .79, .24), R, .09), R, vein=False)
        dot(X, Y, 5, (.87, .73, .18))
end()

# 0,2: broom: thin green stems, yellow flowers
cell(0, 2)
for k in range(54):
    a = -1.57 + R.uniform(-.62, .62)
    L = R.uniform(260, 470)
    x0 = 256 + R.uniform(-46, 46)
    e = (x0 + math.cos(a) * L, 506 + math.sin(a) * L)
    sh = R.uniform(.72, 1.15)
    m = (x0 + math.cos(a) * L * .5 + R.uniform(-9, 9), 506 + math.sin(a) * L * .5)
    stem([(x0, 506), m, e], R.uniform(2.6, 4.2), (.25 * sh, .37 * sh, .14 * sh))
    if R.random() < .62:
        for i in range(R.randint(3, 8)):
            t = R.uniform(.55, 1)
            x = x0 + math.cos(a) * L * t + R.uniform(-6, 6)
            y = 506 + math.sin(a) * L * t
            leaf(x, y, a + R.uniform(-1.2, 1.2), R.uniform(15, 23), 14, var((.93, .76, .10), R, .08), R, vein=False)
end()

# 1,2: straw-coloured oats; 2,2: green grass; 3,2: some of both
for j, (cols, n, oats) in enumerate([([(.76, .62, .34), (.68, .54, .28), (.82, .70, .42)], 80, 17),
                                     ([(.38, .45, .17), (.47, .50, .20), (.60, .56, .26)], 92, 5),
                                     ([(.60, .55, .27), (.74, .62, .34), (.44, .47, .19)], 84, 10)]):
    cell(1 + j, 2)
    for k in range(n):
        x0 = 256 + R.gauss(0, 58)
        lean = R.gauss(0, .24) + (x0 - 256) / 420
        L = R.uniform(170, 370)
        c = var(R.choice(cols), R, .16)
        w = R.uniform(5, 8.5)
        x1 = x0 + lean * L
        x2 = x1 + lean * L * .65 + R.uniform(-18, 18)
        y1 = 508 - L * .62
        y2 = 508 - L * (1 - .22 * abs(lean))
        g.move_to(x0 - w / 2, 512)
        g.curve_to(x0 - w / 2 + lean * L * .3, 508 - L * .3, x1 - w * .3, y1, x2, y2)
        g.curve_to(x1 + w * .4, y1 + 4, x0 + w / 2 + lean * L * .3, 508 - L * .3, x0 + w / 2, 512)
        q = cairo.LinearGradient(0, 512, 0, y2)
        q.add_color_stop_rgb(0, *times(c, .42))
        q.add_color_stop_rgb(.45, *times(c, .85))
        q.add_color_stop_rgb(1, *[min(1, v * 1.1) for v in c])
        g.set_source(q)
        g.fill()
    for k in range(oats):
        x0 = 256 + R.gauss(0, 40)
        lean = R.gauss(0, .17)
        L = R.uniform(330, 470)
        c = var((.83, .72, .45), R, .08)
        stem([(x0 + lean * L * t * t, 510 - L * t) for t in [i / 10 for i in range(11)]], 2.1, c)
        for i in range(9):
            t = .66 + .34 * i / 8
            leaf(x0 + lean * L * t * t, 510 - L * t, -1.57 + (-1) ** i * R.uniform(.5, 1.1) + lean, R.uniform(17, 26), 7,
                 var((.86, .75, .48), R, .08), R, vein=False)
    end()

# 0,3: a leafy weed from above
cell(0, 3)
for ring, (n, L) in enumerate([(9, 195), (8, 140), (6, 88)]):
    for k in range(n):
        leaf(256, 256, 6.283 * (k + R.random() * .6) / n, L * R.uniform(.85, 1.12), L * .36, var((.33, .43, .18), R), R, shade=.7 + .18 * ring)
end()

# 1,3: everlasting (helichrysum): grey needles, yellow heads
cell(1, 3)
for k in range(44):
    a = -1.57 + R.uniform(-.7, .7)
    L = R.uniform(210, 400)
    x0 = 256 + R.uniform(-60, 60)
    e = (x0 + math.cos(a) * L, 506 + math.sin(a) * L)
    stem([(x0, 506), e], 2.6, (.52, .55, .42))
    for i in range(int(L / 13)):
        t = .1 + .7 * i / (L / 13)
        leaf(x0 + math.cos(a) * L * t, 506 + math.sin(a) * L * t, a + R.choice((-1, 1)) * R.uniform(.4, .8), R.uniform(17, 26), 4.6,
             var((.52, .56, .42), R), R, vein=False, shade=.72 + .4 * t)
    for i in range(6):
        dot(e[0] + R.uniform(-13, 13), e[1] + R.uniform(-8, 8), R.uniform(4.5, 7), var((.84, .68, .17), R, .08))
end()

# 2,3: tree spurge from above: heads of narrow leaves close together, each with its lime-yellow flowers in the middle
cell(2, 3)
Q = random.Random(8)
heads = [(256 + math.cos(a) * r, 256 + math.sin(a) * r, k) for n, r, k in ((9, 168, .82), (6, 100, .94), (3, 40, 1.05))
         for a in [6.283 * (i + Q.random() * .5) / n for i in range(n)]]
for x, y, sh in heads:                                  # the outer ones first
    x, y = x + Q.uniform(-10, 10), y + Q.uniform(-10, 10)
    for k in range(17):
        leaf(x, y, 6.283 * k / 17 + Q.random() * .3, Q.uniform(56, 76), 13, var(SPURGE, Q), Q, shade=sh * Q.uniform(.7, .95))
    for k in range(9):
        b, r = Q.random() * 6.283, 36 * math.sqrt(Q.random())
        X, Y = x + math.cos(b) * r, y + math.sin(b) * r
        for p in range(4):
            leaf(X, Y, b + p * 1.57, Q.uniform(15, 21), 16, var(times((.76, .79, .24), sh), Q, .09), Q, vein=False)
        dot(X, Y, 4, times((.87, .73, .18), sh))
end()

# 3,3: a mat of thyme from above
cell(3, 3)
for ring, (n, L) in enumerate([(12, 205), (10, 150), (8, 95), (5, 45)]):
    for k in range(n):
        sprig(256, 256, 6.283 * (k + R.random() * .6) / n, L * R.uniform(.85, 1.1), 9, 26, 11, times((.30, .36, .20), .75 + .12 * ring), R, young=(.40, .44, .25))
for k in range(60):
    a, r = R.random() * 6.283, 150 * math.sqrt(R.random())
    dot(256 + math.cos(a) * r, 256 + math.sin(a) * r, R.uniform(3.5, 6), (.66, .45, .66))
end()

# 1,1 and 2,1 again (second try, 25 Dec): the rosemary above was nearly black in the game and had no picture from above. Drawn anew over it, with a
# luck of its own, so that all the pictures after it stay as Adam approved them: broader dusty needles, light at the tips, a full round bush;
# 1,1 from the side, 2,1 the same bush from above, both with the pale blue flowers.
Q = random.Random(11)
ROSEMARY_NEW, ROSEMARY_TIP, ROSEMARY_FLOWER = (.42, .50, .36), (.56, .63, .46), (.60, .60, .82)


def wipe(i, j):
    cell(i, j)
    g.set_operator(cairo.OPERATOR_CLEAR)
    g.paint()
    g.set_operator(cairo.OPERATOR_OVER)


def needles(x, y, a, L, sh, first, flowers):
    """One stem of rosemary with its needles, lighter towards the tip."""
    stem([(x, y), (x + math.cos(a) * L, y + math.sin(a) * L)], 3, (.34, .28, .20))
    n = int(L / 7)
    for i in range(n):
        t = first + (1 - first) * i / n
        X, Y = x + math.cos(a) * L * t, y + math.sin(a) * L * t
        c = tuple(p + (q - p) * t * t for p, q in zip(ROSEMARY_NEW, ROSEMARY_TIP))
        for s in (-1, 1):
            leaf(X, Y, a + s * Q.uniform(.4, .85), Q.uniform(25, 36) * (1.1 - .35 * t), 8, var(c, Q), Q, vein=False, shade=sh * (.66 + .42 * t))
        if t > .4 and Q.random() < flowers:
            dot(X + Q.uniform(-8, 8), Y + Q.uniform(-5, 5), Q.uniform(4, 6.5), var(ROSEMARY_FLOWER, Q, .1))
    leaf(x + math.cos(a) * L * .97, y + math.sin(a) * L * .97, a, 24, 8, ROSEMARY_TIP, Q, vein=False, shade=sh * 1.08)


wipe(1, 1)
for back in (1, 0):                                      # the ones behind first, a little darker
    for k in range(13):
        a = -1.57 + (k - 6) / 6 * .70 + Q.uniform(-.06, .06)
        L = Q.uniform(330, 420) * (1 - .46 * abs(a + 1.57)) * (1.06 if back else .84)
        needles(256 + (k - 6) * 8 + Q.uniform(-8, 8), 508, a, L, (.80 if back else 1.0) * Q.uniform(.92, 1.08), .06, .26)
end()
wipe(2, 1)
for ring, (n, L) in enumerate([(13, 205), (11, 165), (9, 118), (6, 66)]):
    for k in range(n):
        needles(256, 256, 6.283 * (k + Q.random() * .6) / n, L * Q.uniform(.86, 1.1), .80 + .09 * ring, .16, .16)
end()

# The colour goes on under the see-through part, so that no dark rims show from far off: first what is near, then each picture's own middle colour
a = np.ndarray((N, N, 4), np.uint8, bytes(surf.get_data())).astype(np.float32)
al = a[..., 3] / 255
rgb = np.clip(np.where(al[..., None] > 0, a[..., :3] / np.maximum(al[..., None], 1e-3), 0)[..., ::-1], 0, 255)
solid = al > .5
out = np.where(solid[..., None], rgb, 0)
have = solid.copy()
near = Image.fromarray(out.astype(np.uint8))
mask = Image.fromarray((solid * 255).astype(np.uint8))
for r in (3, 8, 24, 70):
    f = np.asarray(near.filter(ImageFilter.BoxBlur(r)), np.float32)
    w = np.asarray(mask.filter(ImageFilter.BoxBlur(r)), np.float32) / 255
    ok = ~have & (w > .06)
    out[ok] = np.clip(f[ok] / w[ok][:, None], 0, 255)
    have |= ok
for j in range(4):
    for i in range(4):
        sq = (slice(j * C, j * C + C), slice(i * C, i * C + C))
        mean = rgb[sq][solid[sq]].mean(0)
        out[sq] = np.where(have[sq][..., None], out[sq], mean)
img = Image.fromarray(np.dstack([out, al * 255]).astype(np.uint8), "RGBA")
img.save(OUT, lossless=True, exact=True, quality=100, method=6)
print("hill_leaves.webp", os.path.getsize(OUT) // 1024, "KB; share of each picture that is leaf:",
      [[round(float(solid[j * C:j * C + C, i * C:i * C + C].mean()), 2) for i in range(4)] for j in range(4)])
