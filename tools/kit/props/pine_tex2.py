"""TREE1, round 2 (29 Dec 2026): whole boughs of the stone pine, each put together from many small tufts cut out of Adam's sheet. In round 1 a card was ONE sprig, 17 dots wide from 60 m, and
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
        out.append((f, a, r))
    return out

def lay(at, p, x, y, size, turn, light, tone):
    """one tuft on the bough: size in dots, turn in degrees, dark where its needles start"""
    f, a, r = p; g = np.dstack([f * (.40 + .98 * np.clip(r, 0, 1) ** 1.1)[..., None] * light * tone, a]); s = size / max(a.shape); w, h = max(2, int(a.shape[1] * s)), max(2, int(a.shape[0] * s))
    g[..., :3] *= g[..., 3:]; ch = []
    for j in range(4):
        q = Image.fromarray(g[..., j].astype(np.float32), 'F').resize((w, h), Image.BOX if s < .4 else Image.LANCZOS); ch.append(np.asarray(q.rotate(turn, Image.BICUBIC, expand=True)))
    g = np.clip(np.dstack(ch), 0, None); al = np.clip(g[..., 3], 1e-4, 1); col = g[..., :3] / al[..., None]; al = np.clip((al - .08) * 1.75, 0, 1)      # thin needles, small: a little thicker, or nothing is left
    H, W = al.shape; x0, y0 = int(x - W / 2), int(y - H / 2); X0, Y0, X1, Y1 = max(4, x0), max(4, y0), min(C - 4, x0 + W), min(C - 4, y0 + H)
    if X1 <= X0 or Y1 <= Y0: return
    c, k = np.clip(col[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0], 0, 1), al[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0, None]; t = at[Y0:Y1, X0:X1]
    t[..., :3] = t[..., :3] * (1 - k) + c * k; t[..., 3:] = 1 - (1 - t[..., 3:]) * (1 - k)

def bough(P, seed, side, thin):
    r = np.random.RandomState(seed); at = np.zeros((C, C, 4)); spots = []; n = 34 if thin else 62; R = C * .5 - .15 * PXM
    ph = r.uniform(0, 6.3, 3); rim = lambda a: .80 + .10 * np.sin(2 * a + ph[0]) + .09 * np.sin(5 * a + ph[1]) + .09 * np.sin(9 * a + ph[2])                   # no round outline
    for _ in range(4000):
        a, q = r.uniform(0, 6.283), np.sqrt(r.rand()); x, y = q * R * rim(a) * np.cos(a), q * R * rim(a) * np.sin(a)
        if side: y = -abs(y) * 1.25 + R * .42                                                                                # a cushion on a flat foot
        if all(np.hypot(x - s[0], y - s[1]) > R * (.27 if thin else .185) for s in spots): spots.append((x, y, q, a))
        if len(spots) == n: break
    # the hindmost first: the rim (seen from outside) or the foot (from the side) lies behind and is darker
    deep = lambda s: (s[1] / R if side else s[2]) + r.normal(0, .18)
    order = sorted(((deep(s), s) for s in spots), key=lambda v: v[0] if side else -v[0]); m = len(order)
    if side: order = order[::1]
    for j, (_, (x, y, q, a)) in enumerate(order):
        up = np.clip((R * .42 - y) / (R * 1.1), 0, 1) if side else 1 - .35 * q; light = (.50 + .62 * up) * r.uniform(.86, 1.16)
        out = np.degrees(np.arctan2(-(y - R * .55 if side else y), x)) - 90 + r.normal(0, 24); flat = not side and q < .72 and r.rand() < .62
        k = r.choice([8, 8, 9]) if flat else (11 if r.rand() < .22 else r.randint(4)); size = PXM * r.uniform(.30, .40) * (1.0 if flat else .98)
        lay(at, P[k], C / 2 + x, C / 2 + y, size, r.uniform(0, 360) if flat else out, light, np.array([1.02, 1., .92]) * (np.array([.90, .93, 1.05]) if k == 11 else 1.) * np.array([1 + r.normal(0, .035), 1, 1 + r.normal(0, .03)]))
    return at

if __name__ == '__main__':
    P = pieces(sys.argv[1]); A = np.zeros((2 * C, 4 * C, 4)); cells = []
    for i in range(8):
        if i == 7: at = np.zeros((C, C, 4)); lay(at, P[10], C / 2, C / 2, 480, 0, 1.0, np.ones(3))
        else: at = bough(P, 40 + i, i > 3, i in (3, 6))
        at[..., :3] = fill(at[..., :3], at[..., 3]); y, x = (i // 4) * C, (i % 4) * C; A[y:y + C, x:x + C] = at; cells.append(dict(full=round(float((at[..., 3] > .45).mean()), 3), colour=[round(float(v), 3) for v in at[at[..., 3] > .8][:, :3].mean(0)])); print(i, cells[-1])
    Image.fromarray((np.clip(A, 0, 1) * 255 + .5).astype(np.uint8)).save(sys.argv[2] + '/pine_boughs.png', optimize=True)
