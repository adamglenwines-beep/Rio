"""TREE1, round 2 (28 Dec 2026): whole boughs of the stone pine, each put together from many small tufts cut out of Adam's sheet. In round 1 a card was ONE sprig, 17 dots wide from 60 m, and
read as a broad leaf; here a card is some fifty tufts of needles 5 to 8 dots wide, light at their tips and dark between, so that it reads as fine needles, and its outline as a cushion.
From the repo root: python3 tools/kit/props/pine_tex2.py SHEET.jpg godot/kit/props/trees_pine3      (the whole sheet is private; what is cut out of it may be public.) Notes: TREES.md."""
import os, sys, json, numpy as np
from PIL import Image
from scipy import ndimage as nd
from pine_tex import cut, green, fill, lum
C = 512                                # one cell, four across, two down: 0-2 boughs from outside, 3 a thin one, 4-6 boughs from the side (flat below), 7 old brown sprig
PXM = 360.                             # dots for a metre

def pieces(path):
    im = np.asarray(Image.open(path).convert('RGB'), float) / 255; n = im.shape[0]
    m = (np.minimum(im[..., 0], im[..., 2]) - im[..., 1]) < .55; lab, k = nd.label(nd.binary_dilation(m, iterations=6)); box = nd.find_objects(lab); sz = nd.sum(m, lab, range(1, k + 1))
    big = sorted([box[i] for i in np.argsort(-sz)[:12]], key=lambda b: (int((b[0].start + b[0].stop) / 2 / (n / 3)), b[1].start + b[1].stop)); out = []
    for i, bx in enumerate(big):
        ys, xs = slice(max(0, bx[0].start - 4), bx[0].stop + 4), slice(max(0, bx[1].start - 4), bx[1].stop + 4); f, a = cut(im[ys, xs]); f = green(f, a, i == 10); f = fill(f, a); h, w = a.shape
        if i < 4 or i == 11: h = int(h * .84); f, a = f[:h], a[:h]                                                          # without the bare twig
        y, x = np.mgrid[:h, :w]; r = np.hypot(x - w / 2, y - h / 2) / (h / 2) if i in (8, 9) else 1 - y / h                   # 0 where the needles start, 1 at their tips
        th = np.arctan2(x - w / 2, (h / 2 if i in (8, 9) else h * 1.02) - y); out.append((f, a, r, th, i in (8, 9)))
    return out

def lay(at, p, x, y, size, turn, light, tone, rng=None, bundles=0):
    """one tuft on the bough: size in dots, turn in degrees, dark where its needles start"""
    f, a, r, th, whole = p; r = np.clip(r, 0, 1)
    # needles stand together in bundles, with notches between them that open toward the tips: one needle is far thinner than a dot of the screen, a bundle is seen from 60 m
    if bundles: t = th * bundles / (6.283 if whole else 2.5) + rng.uniform(0, 9); t = t + .22 * np.sin(1.7 * t); saw = np.abs((t % 1) - .5) * 2; a = a * np.clip((1.22 - .84 * r ** .8 - saw) / .3 + .5, 0, 1); f = f * (1.18 - .42 * saw)[..., None]
    g = np.dstack([f * (.66 + .40 * r)[..., None] * light * tone, a]); s = size / max(a.shape); w, h = max(2, int(a.shape[1] * s)), max(2, int(a.shape[0] * s))
    g[..., :3] *= g[..., 3:]; ch = []
    for j in range(4):
        q = Image.fromarray(g[..., j].astype(np.float32), 'F').resize((w, h), Image.BOX if s < .4 else Image.LANCZOS); ch.append(np.asarray(q.rotate(turn, Image.BICUBIC, expand=True)))
    g = np.clip(np.dstack(ch), 0, None); al = np.clip(g[..., 3], 1e-4, 1); col = g[..., :3] / al[..., None]; al = np.clip((al - .08) * 1.75, 0, 1)      # thin needles, small: a little thicker, or nothing is left
    H, W = al.shape; x0, y0 = int(x - W / 2), int(y - H / 2); X0, Y0, X1, Y1 = max(4, x0), max(4, y0), min(C - 4, x0 + W), min(C - 4, y0 + H)
    if X1 <= X0 or Y1 <= Y0: return
    c, k = np.clip(col[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0], 0, 1), al[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0, None]; t = at[Y0:Y1, X0:X1]
    t[..., :3] = t[..., :3] * (1 - k) + c * k; t[..., 3:] = 1 - (1 - t[..., 3:]) * (1 - k)

def bough(P, seed, side, thin):
    """the rim is a ring of single tufts pointing outward with gaps between them (that is the outline seen from 60 m), the middle smaller ones with holes through which the dark below shows"""
    r = np.random.RandomState(seed); at = np.zeros((C, C, 4)); R = C * .5 - 6; todo = []
    if side:                                                          # a cushion on a flat foot, its tufts standing up like candles
        X, Y, fy = R * .78, R * 1.30, R * .74
        n = 12 if thin else 16
        for row, (q, m) in enumerate(((.22, n - 10), (.40, n - 7), (.57, n - 4), (.72, n - 2), (.86, n))):
            for k in range(m):
                a = np.pi * (.03 + .94 * (k + .5 + r.uniform(-.25, .25)) / m); e = q * r.uniform(.84, 1.12); x, y = e * X * np.cos(a), fy - e * Y * np.sin(a)
                if thin and row < 4 and r.rand() < .4: continue
                todo.append((e + r.normal(0, .05), x, y, np.degrees(np.arctan2(np.sin(a) * 1.5, np.cos(a))) - 90 + r.normal(0, 14), 1.10 - .42 * q ** 2 - .10 * np.clip(y / fy, 0, 1), r.uniform(.19, .31), 0))
        todo.sort(key=lambda v: v[0])                                  # (the outer ones in front: their dark feet hide in the bough)
    else:
        n = 20 if thin else 25; ph = r.uniform(0, 6.3, 2)
        for q, m in ((.86, n), (.68, n - 4), (.51, n - 9), (.34, n - 13), (.17, 5), (.03, 1)):
            for k in range(m):
                a = 6.283 * (k + r.uniform(-.3, .3)) / m; e = q * r.uniform(.84, 1.10) * (1 + .07 * np.sin(2 * a + ph[0]) + .05 * np.sin(3 * a + ph[1]))
                if r.rand() < (.38 if thin else .14): continue
                todo.append((-e, e * R * np.cos(a), e * R * np.sin(a), np.degrees(np.arctan2(-np.sin(a), np.cos(a))) - 90 + r.normal(0, 20), 1.10 - .42 * q ** 2, r.uniform(.19, .31), int(q < .4 and r.rand() < .75)))
        todo.sort(key=lambda v: v[0])                                  # the rim first, the middle over it
    for _, x, y, turn, light, size, flat in todo:
        k = r.choice([8, 9, 9]) if flat else (11 if r.rand() < .12 else r.randint(4))
        lay(at, P[k], C / 2 + x, C / 2 + y, PXM * size, r.uniform(0, 360) if flat else turn, light * r.choice([.74, .88, 1.0, 1.1, 1.24]), (np.array([.90, .93, 1.05]) if k == 11 else 1.) * np.array([1 + r.normal(0, .035), 1, 1 + r.normal(0, .03)]), r, r.randint(13, 17) if flat else r.randint(6, 9))
    return at

if __name__ == '__main__':
    P = pieces(sys.argv[1]); A = np.zeros((2 * C, 4 * C, 4)); cells = []
    for i in range(8):
        if i == 7: at = np.zeros((C, C, 4)); lay(at, P[10], C / 2, C / 2, 480, 0, 1.0, np.ones(3))
        else: at = bough(P, 40 + i, i > 3, i in (3, 6))
        at[..., :3] = fill(at[..., :3], at[..., 3]); y, x = (i // 4) * C, (i % 4) * C; A[y:y + C, x:x + C] = at; cells.append(dict(full=round(float((at[..., 3] > .45).mean()), 3), colour=[round(float(v), 3) for v in at[at[..., 3] > .8][:, :3].mean(0)])); print(i, cells[-1])
    Image.fromarray((np.clip(A, 0, 1) * 255 + .5).astype(np.uint8)).save(sys.argv[2] + '/pine_boughs.png', optimize=True)
