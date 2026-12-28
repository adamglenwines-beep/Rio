"""AS1 (28 Dec 2026): the one picture all potted plants (and the vegetables) share: godot/kit/props/plants/plants_atlas.png, with plants_atlas.json beside it (where each
piece lies, and the outline its card needs).
Run:  python3 tools/kit/props/plants_tex.py FOLDER     (FOLDER holds Adam's cut-leaves.jpg, cut-flowers.jpg and cut-vegetables.jpg: made with Gemini, on plain magenta or green;
                                                        they are in the private repo, only what is cut out of them is here)
Needs numpy, scipy, pillow. 8 x 8 cells of 256 dots. Leaves and flowers: the see-through part is a slope over the edge (0.5 = the edge), so it stays right in the small copies; the
colour runs on under the edge, so there is no rim. Cells made here (clay, soil, bark ...) are painted by this script."""
import json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, "../../../godot/kit/props/plants")
N, G = 256, 8                       # a cell, and how many side by side
PAD = 9                             # free dots round each piece in its cell
SLOPE = 3.0                         # half the width of the slope of the edge, in dots of the atlas
NAMES = {"leaves": ["geranium", "petunia", "lemon", "bay", "marguerite", "marigold_leaf", "ivy", "agave", "lemon_sprig", "bay_sprig", "rosemary", "lavender"],
         "flowers": ["petunia_pink", "petunia_purple", "petunia_white", "head_red", "head_pink", "daisy", "marigold", "small_lilac", "small_white", "small_red", "lavender_spike", "cactus_flower"],
         "vegetables": ["chard", "cabbage", "cabbage_heart", "lettuce", "romaine", "tomato_leaf", "bean_leaf", "basil", "basil_sprig", "tomato", "tomato_orange", "beans"]}
rng = np.random.default_rng(5)


def cut(img, green):
    """The mask (True = the thing) and the colours, run on past the edge from well inside."""
    c = img.astype(np.float32)
    key = c[..., 1] - np.maximum(c[..., 0], c[..., 2]) if green else np.minimum(c[..., 0], c[..., 2]) - c[..., 1]
    a = 1 - np.clip((key - 40) / 190.0, 0, 1)
    solid = a > 0.62
    lab, n = nd.label(solid); size = nd.sum(solid, lab, range(1, n + 1))
    solid = np.isin(lab, 1 + np.flatnonzero(size > 90))
    near = nd.distance_transform_edt(solid)
    k = 3.2
    good = near > k
    thin = solid & ~nd.binary_dilation(good, iterations=6)          # needles and stalks: their middle line
    good |= thin & (near >= nd.maximum_filter(near, 5) - 0.01)
    good &= key < 28 if green else key < 12
    i = nd.distance_transform_edt(~good, return_distances=False, return_indices=True)
    col = c[i[0], i[1]]
    soft = nd.gaussian_filter(col, (1.2, 1.2, 0))
    col = np.where(good[..., None], c, soft)
    return solid, col


def cells(folder):
    out = {}
    for f, names in NAMES.items():
        im = np.asarray(Image.open(os.path.join(folder, f"cut-{f}.jpg")).convert("RGB"))
        h, w = im.shape[0] / 3.0, im.shape[1] / 4.0
        for k, nm in enumerate(names):
            y, x = int(k // 4 * h), int(k % 4 * w)
            out[nm] = cut(im[y:int(y + h), x:int(x + w)], f == "flowers")
    return out


def fit(solid, col, grow=0.0):
    """One thing in its cell: colours and slope. Longest side = the cell less the free edge; the foot of leaves is at the bottom middle."""
    ys, xs = np.where(solid)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    s = (N - 2 * PAD) / max(y1 - y0, x1 - x0)
    d = nd.distance_transform_edt(solid) - nd.distance_transform_edt(~solid)
    cy, cx = (y0 + y1) / 2, (x0 + x1) / 2
    g = (np.arange(N) - N / 2 + 0.5) / s
    yy, xx = np.meshgrid(g + cy - 0.5, g + cx - 0.5, indexing="ij")
    b = max(0.0, 0.42 / s)
    out = np.stack([nd.map_coordinates(nd.gaussian_filter(col[..., k], b), [yy, xx], order=1, mode="nearest") for k in range(3)], -1)
    pad = 60
    dd = np.pad(d, pad, mode="edge"); outside = nd.distance_transform_edt(np.pad(~solid, pad, constant_values=True)); dd = np.where(outside > 0, -outside, dd)
    a = nd.map_coordinates(nd.gaussian_filter(dd, b * 0.6), [yy + pad, xx + pad], order=1, mode="constant", cval=-99) * s
    a = np.clip(0.5 + (a + grow) / (2 * SLOPE), 0, 1)
    return np.dstack([out, a * 255])


def grey(cell, bright):
    """For the flowers that take the colour of the house: petals white (their light and shade kept), the middle as it is."""
    c = cell[..., :3] / 255.0; l = c @ np.array([0.3, 0.59, 0.11]); m = cell[..., 3] > 128
    yy, xx = np.mgrid[0:N, 0:N]; r = np.hypot(yy - N / 2, xx - N / 2)
    p = np.percentile(l[m], 62)
    w = np.clip(l / p, 0, 1.12) * bright
    out = cell.copy(); out[..., :3] = np.clip(np.repeat(w[..., None], 3, 2), 0, 1) * 255
    return out, r


# ---- cells painted here
def noise(h, w, cell, wrap_x=True, octaves=4):
    """Soft noise, 0 to 1; joins up left to right."""
    out = np.zeros((h, w)); amp = 1.0; tot = 0
    for o in range(octaves):
        ny, nx = max(2, round(h / cell)), max(2, round(w / cell))
        g = rng.random((ny + 3, nx)); g = np.concatenate([g, g[:, :3]], 1)
        yy, xx = np.meshgrid(np.arange(h) / h * ny, np.arange(w) / w * nx, indexing="ij")
        out += amp * nd.map_coordinates(g, [yy, xx], order=3, mode="nearest"); tot += amp; amp *= 0.55; cell = max(2, cell / 2.1)
    out /= tot
    lo, hi = np.percentile(out, [1, 99])
    return np.clip((out - lo) / (hi - lo), 0, 1)


def clay(chalky, seed):
    """The skin of a pot, 512 x 256, multiplied by the clay's colour. Bottom at the bottom; the top quarter is the rim. See-through channel = chalk (1 none, 0.4 all chalk)."""
    global rng
    rng = np.random.default_rng(seed)
    h, w = N, 2 * N; v = 1 - (np.arange(h) + 0.5) / h; v = np.repeat(v[:, None], w, 1)
    big, mid, fine = noise(h, w, 120), noise(h, w, 38), noise(h, w, 7, octaves=2)
    drip = noise(h, w, 26, octaves=2); drip = nd.gaussian_filter1d(drip, 22, axis=0, mode="nearest"); drip = np.clip((drip - 0.45) * 3.0, 0, 1)
    rim = np.clip((v - 0.745) / 0.02, 0, 1)
    l = 0.87 + 0.15 * (mid - 0.5) + 0.12 * (fine - 0.5) + 0.10 * (big - 0.5)
    rings = 0.03 * np.sin(v * 95 + 3 * big) * (1 - rim); l += rings
    foot = np.clip(1 - v / 0.24, 0, 1); l -= 0.20 * foot * (0.5 + mid)                      # damp and earth low down
    l += 0.05 * rim
    c = np.stack([l, l * (1 - 0.03 * foot), l * (1 - 0.02 * foot)], -1)
    moss = np.clip((noise(h, w, 30) - 0.66) * 3.5, 0, 1) * np.clip(1 - np.abs(v - 0.16) / 0.22, 0, 1) * 0.55
    c = c * (1 - moss[..., None]) + moss[..., None] * np.array([0.62, 0.86, 0.60]) * l[..., None]
    ch = np.clip((big * 0.55 + mid * 0.6 - 0.62) * 2.6, 0, 1) * (0.45 + 0.55 * drip) * (0.5 + 0.5 * v)
    ch = np.maximum(ch * (0.75 if chalky else 0.42), rim * (0.30 + 0.45 * mid) * (1.0 if chalky else 0.75))
    ch = np.maximum(ch, np.clip(1 - np.abs(v - 0.985) / 0.03, 0, 1) * 0.6)                 # the worn edge of the rim
    ch *= 0.7 + 0.5 * fine
    chips = (noise(h, w, 9, octaves=2) > 0.965) & (v > 0.1); c[chips] *= 1.12; ch[chips] *= 0.2
    c *= (1 - 0.28 * np.clip(1 - np.abs(v - 0.735) / 0.018, 0, 1))[..., None]                # the shade under the rim
    return np.dstack([np.clip(c, 0, 1) * 255, (1 - 0.6 * np.clip(ch, 0, 1)) * 255])


def flat(h, w, colour, cell, amount, seed, dots=0.0):
    global rng
    rng = np.random.default_rng(seed)
    l = 1 + amount * (noise(h, w, cell) - 0.5) * 2
    c = np.array(colour)[None, None] * l[..., None]
    if dots:
        q = nd.gaussian_filter(rng.random((h, w)), 1.6); q = (q - q.mean()) / q.std()
        c = c * (1 + dots * np.clip(q - 1.0, 0, 2) - dots * 0.6 * np.clip(-q - 1.0, 0, 2))[..., None]
    return np.dstack([np.clip(c, 0, 1) * 255, np.full((h, w), 255.0)])


def bark():
    c = flat(N, N, (0.43, 0.34, 0.25), 60, 0.22, 21)
    r = np.random.default_rng(22); g = nd.gaussian_filter(r.random((N, N)), (14, 1.6), mode="wrap"); g = (g - g.mean()) / g.std()
    c[..., :3] *= (1 + 0.16 * np.clip(g, -2, 2))[..., None]
    return np.clip(c, 0, 255)


def cactus():
    c = flat(N, N, (0.27, 0.45, 0.20), 70, 0.14, 31)
    yy, xx = np.mgrid[0:N, 0:N]
    for j in range(-1, 9):
        for i in range(-1, 9):
            x, y = (i + 0.5 * (j % 2)) * 32 + 8, j * 30 + 10; r = np.hypot(xx - x, yy - y)
            c[..., :3] *= (1 + 0.16 * np.exp(-((r - 8) / 5) ** 2))[..., None]
            s = np.clip(1 - (r - 1.4) / 1.6, 0, 1)[..., None]; c[..., :3] = c[..., :3] * (1 - s) + s * np.array([222, 208, 150])
    return np.clip(c, 0, 255)


def paste(base, cell, x, y, size, turn, shade):
    """One leaf of a cell pasted turned into another picture (for the clumps)."""
    n = base.shape[0]; yy, xx = np.mgrid[0:n, 0:n].astype(np.float32); k = N / size
    c, s = np.cos(turn), np.sin(turn); dx, dy = (xx - x) * k, (yy - y) * k
    u, v = c * dx + s * dy + N / 2, -s * dx + c * dy + N / 2
    a = nd.map_coordinates(cell[..., 3], [v, u], order=1, cval=0)
    m = np.clip((a - 118) / 20, 0, 1)
    sh = np.clip(nd.map_coordinates(cell[..., 3], [v - 7 * k, u - 4 * k], order=1, cval=0) / 255, 0, 1)
    base[..., :3] *= (1 - 0.45 * sh * (1 - m))[..., None]                                     # its shade on those below
    for q in range(3):
        t = nd.map_coordinates(cell[..., q], [v, u], order=1, mode="nearest") * shade
        base[..., q] = base[..., q] * (1 - m) + t * m
    base[..., 3] = np.maximum(base[..., 3], m * 255)


def clump(leaf, count, size, seed, full=False, dark=0.55, ring=1.0, flowers=None):
    """Many leaves in one picture: full = the whole cell covered (the dark middle of a plant); else a loose bunch with leaves at its edge."""
    r = np.random.default_rng(seed); n = N * 2; b = np.zeros((n, n, 4)); b[..., :3] = leaf[leaf[..., 3] > 200][:, :3].mean(0) * 0.35
    for i in range(count):
        t = (i + 0.5) / count
        if full:
            x, y, a = r.random() * n, r.random() * n, r.random() * 6.28
            shade = dark + (1 - dark) * t
            spots = [(x + p * n, y + q * n) for p in (-1, 0, 1) for q in (-1, 0, 1)]
        else:
            rad = np.sqrt(1 - t) * ring * (n / 2 - size * 0.94); a = i * 2.4 + r.uniform(-0.4, 0.4)
            spots = [(n / 2 + rad * np.cos(a), n / 2 + rad * np.sin(a))]; shade = dark + (1 - dark) * t; a = a + np.pi / 2 + r.uniform(-0.5, 0.5)
        for x, y in spots:
            if -size < x < n + size and -size < y < n + size:
                paste(b, leaf, x, y, size * 2 * r.uniform(0.85, 1.12), a, shade * r.uniform(0.92, 1.05))
    if full:
        b[..., 3] = 255
        return np.asarray(Image.fromarray(np.clip(b, 0, 255).astype(np.uint8)).resize((N, N), Image.LANCZOS), float)
    m = b[..., 3] > 128
    i = nd.distance_transform_edt(~nd.binary_erosion(m, iterations=2), return_distances=False, return_indices=True)
    return fit(m, b[..., :3][i[0], i[1]])


def outline(a):
    """The narrowest strip of three rows (foot, somewhere in the middle, tip) that holds everything seen: [height, left, right] each, in shares of the cell, up from the foot."""
    m = a > 0.30 * 255; ys = np.flatnonzero(m.any(1)); top, bot = ys[0], ys[-1] + 1
    L = np.array([np.flatnonzero(m[y])[0] for y in range(top, bot)], float); R = np.array([np.flatnonzero(m[y])[-1] + 1 for y in range(top, bot)], float)
    for q in range(1, len(L)):
        pass
    n = len(L); t = (np.arange(n) + 0.5) / n; best = None
    for tm in np.linspace(0.12, 0.88, 20):
        res = []
        for e, sg in ((L, -1.0), (R, 1.0)):
            e = e * sg; p0 = None                                      # outward = larger
            low = None
            for pm in np.linspace(e.max(), e.max() + 26, 14):          # the middle row; the ends follow
                up, dn = t <= tm, t > tm
                a0 = np.max((e[up] - pm * t[up] / tm) / np.maximum(1 - t[up] / tm, 0.02)); a1 = np.max((e[dn] - pm * (1 - t[dn]) / (1 - tm)) / np.maximum(1 - (1 - t[dn]) / (1 - tm), 0.02))
                area = (a0 + pm) * tm / 2 + (pm + a1) * (1 - tm) / 2
                if low is None or area < low[0]:
                    low = (area, a0, pm, a1)
            res.append(low)
        area = res[0][0] + res[1][0]
        if best is None or area < best[0]:
            best = (area, tm, res)
    _, tm, (l, r) = best
    rows = []
    for y, i in ((bot, 3), (top + tm * n, 2), (top, 1)):
        x0, x1 = -l[i], r[i]
        if x1 < x0 + 1:
            x0 = x1 = (x0 + x1) / 2; x0 -= 1; x1 += 1
        rows.append([round(1 - y / N, 4), round(float(np.clip(x0 / N, 0, 1)), 4), round(float(np.clip(x1 / N, 0, 1)), 4)])
    return rows


def main():
    C = {k: fit(*v, grow=0.6 if k in ("rosemary", "lavender", "lavender_spike") else 0.0) for k, v in cells(sys.argv[1]).items()}
    for k in NAMES["leaves"] + [q for q in NAMES["vegetables"] if not q.startswith("tomato") or q == "tomato_leaf"]:       # (photographed in bright light: the sun of the game comes on top)
        g = C[k][..., :3] @ np.array([0.3, 0.59, 0.11]); C[k][..., :3] = np.clip((g[..., None] + (C[k][..., :3] - g[..., None]) * 1.08) * np.array([0.72, 0.86, 0.78]), 0, 255)
    g = C["geranium"][..., :3]; m = C["geranium"][..., 3] > 200; mean = g[m & (g[..., 1] > g[..., 0] * 1.12)].mean(0); zone = np.clip((g[..., 0] * 1.12 - g[..., 1]) / 14.0 + 0.5, 0, 1)[..., None]     # the brown ring of its leaves: weaker
    C["geranium"][..., :3] = g * (1 - 0.55 * zone) + 0.55 * zone * mean * (g.mean(-1, keepdims=True) / max(1.0, g[m].mean()))
    for k, c in (("petunia_purple", (0.80, 0.66, 0.92)), ("small_lilac", (0.82, 0.72, 0.95))):
        C[k][..., :3] *= np.array(c)
    # flowers in the colour of the house
    t, r = grey(C["petunia_pink"], 0.97); keep = np.clip(1 - (r - 13) / 9, 0, 1)[..., None]; t[..., :3] = t[..., :3] * (1 - keep) + C["petunia_white"][..., :3] * keep * 0.7; C["petunia_house"] = t
    C["head_house"], _ = grey(C["head_pink"], 0.97)
    t, r = grey(C["small_white"], 0.97); keep = np.clip(1 - (r - 16) / 10, 0, 1)[..., None]; t[..., :3] = t[..., :3] * (1 - keep) + C["small_white"][..., :3] * keep * 0.85; C["small_house"] = t
    s = C["petunia"].copy(); s[..., :3] = nd.gaussian_filter(s[..., :3], (7, 7, 0)) * 0.5 + 0.5 * np.array([148, 176, 142]); tip = np.clip((60 - np.arange(N)) / 45, 0, 1)[:, None, None]
    s[..., :3] = s[..., :3] * (1 - 0.5 * tip) + 0.5 * tip * np.array([190, 110, 100]); C["succulent"] = s
    C["mass"] = clump(C["petunia"], 90, 62, 1, full=True, dark=0.35)
    C["mass_grey"] = clump(C["rosemary"], 120, 90, 2, full=True, dark=0.35)
    C["many_geranium"] = clump(C["geranium"], 15, 74, 3, dark=0.85); C["many_leaves"] = clump(C["petunia"], 26, 58, 4, dark=0.85); C["many_ivy"] = clump(C["ivy"], 20, 62, 5, dark=0.85)
    C["many_petunia"] = clump(C["petunia_house"], 9, 84, 6, dark=0.75); C["many_daisy"] = clump(C["daisy"], 9, 80, 7, dark=0.8); C["many_marigold"] = clump(C["marigold"], 9, 84, 8, dark=0.75)
    C["many_small"] = clump(C["small_house"], 14, 66, 9, dark=0.75)
    solid = {"soil": flat(N, N, (0.20, 0.145, 0.105), 24, 0.35, 11, 0.45), "bark": bark(), "iron": flat(N, N, (0.115, 0.108, 0.105), 40, 0.35, 12, 0.10), "cactus": cactus(),
             "glaze": flat(N, N, (0.93, 0.93, 0.93), 90, 0.07, 13), "lemon_skin": flat(N, N, (0.93, 0.76, 0.12), 60, 0.08, 14, 0.07), "cane": flat(N, N, (0.60, 0.47, 0.29), 30, 0.18, 15)}
    wide = {"clay": clay(False, 41), "clay_old": clay(True, 42)}
    A = np.zeros((G * N, G * N, 4)); J = {"about": "AS1: where each picture lies in plants_atlas.png (shares of the whole, x from the left, y from the top: x, y, wide, high) and, for cut-out ones, the outline of its card: "
                                                    "three rows from foot to tip, each [height, left, right] in shares of its cell. Written by tools/kit/props/plants_tex.py.", "cells": {}}
    k = 0
    for nm, c in list(wide.items()) + list(C.items()) + list(solid.items()):
        w = 2 if nm in wide else 1
        y, x = k // G, k % G; k += w
        A[y * N:(y + 1) * N, x * N:(x + w) * N] = c
        J["cells"][nm] = {"at": [x / G, y / G, w / G, 1 / G]}
        if nm not in wide and nm not in solid and not nm.startswith("mass"):
            J["cells"][nm]["rows"] = outline(c[..., 3])
    print(k, "cells of", G * G)
    A = np.clip(A, 0, 255).round().astype(np.uint8)
    Image.fromarray(A).save(os.path.join(OUT, "plants_atlas.png"), optimize=True)
    json.dump(J, open(os.path.join(OUT, "plants_atlas.json"), "w"), indent=1)


main()
