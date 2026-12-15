"""Textures for the country cottages (cottages.py). Made from the CC0 library in assets/textures and the kit's own
rubble, so a hole in the plaster shows the same stones as the bare wall beside it.

  CotPeelOchre, CotPeelCream  weathered plaster over the kit's rubble, 4.8 m a repeat (two repeats of BldRubble)
  CotBrick                    small bricks for the bread oven
  CotLeaf                     cut-out leaves: vine spray (left half), lemon twig (right half)

Run: python3 tools/kit/props/cottages_tex.py
"""
import os
import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
LIB = os.path.join(ROOT, "assets", "textures")
DH = os.path.join(ROOT, "godot", "kit", "props", "dockhouse")
OUT = os.path.join(ROOT, "godot", "kit", "props", "buildings", "tex")
N = 1024


def noise(seed, lo, hi, sx=1.0, sy=1.0, n=N):
    """Tiling noise, 0..1 (by rank), with waves between lo and hi per repeat; sx, sy stretch it."""
    r = np.random.default_rng(seed)
    f = np.fft.fft2(r.standard_normal((n, n)))
    ky, kx = np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n, indexing="ij")
    k = np.hypot(kx * sx, ky * sy)
    amp = np.where((k >= lo) & (k <= hi), 1.0 / np.maximum(k, 1) ** 1.35, 0)
    v = np.real(np.fft.ifft2(f * amp))
    o = np.empty(n * n, np.float32)
    o[np.argsort(v, axis=None)] = np.linspace(0, 1, n * n, dtype=np.float32)
    return o.reshape(n, n)


def blur(a, s):
    p = int(s * 4) + 2
    b = cv2.copyMakeBorder(a, p, p, p, p, cv2.BORDER_WRAP)
    return cv2.GaussianBlur(b, (0, 0), s)[p:-p, p:-p]


def rd(path, n=None):
    a = cv2.cvtColor(cv2.imread(path), cv2.COLOR_BGR2RGB)
    if n:
        a = cv2.resize(a, (n, n), interpolation=cv2.INTER_AREA)
    return a.astype(np.float32) / 255


def wr(name, a, q=86):
    cv2.imwrite(os.path.join(OUT, name), cv2.cvtColor((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8), cv2.COLOR_RGB2BGR),
                [cv2.IMWRITE_JPEG_QUALITY, q])


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return a * (1 - t[..., None]) + b * t[..., None]


def normal(h, k):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
    n = np.dstack([-gx, gy, np.ones_like(h)])
    return n / np.linalg.norm(n, axis=2, keepdims=True)


def peel(name, seed, top, pale, stain, hole, flake):
    half = N // 2
    stone = np.tile(rd(os.path.join(DH, "dockhouse_DockRubble_c.jpg"), half), (2, 2, 1))
    sn = np.tile(rd(os.path.join(DH, "dockhouse_DockRubble_n.jpg"), half), (2, 2, 1)) * 2 - 1
    grain = rd(os.path.join(LIB, "Plaster003", "Plaster003_color.jpg"), N).mean(2)
    grain = (grain - grain.mean()) / (grain.std() + 1e-6)
    big, mid, fine = noise(seed, 2, 9), noise(seed + 1, 8, 40), noise(seed + 2, 40, 300)
    edge = 0.66 * big + 0.28 * mid + 0.06 * fine
    q = np.quantile(edge, [hole, flake])
    bare = ss(q[0] + .004, q[0] - .004, edge)                       # 1 = plaster gone, stones show
    under = ss(q[1] + .004, q[1] - .004, edge + (noise(seed + 5, 6, 60) - .5) * .12)   # 1 = top coat gone, pale under-coat
    under = np.maximum(under, bare)
    streak = noise(seed + 3, 3, 120, 1.0, 7.0)                      # rain streaks, stretched downwards
    cloud = noise(seed + 4, 2, 14)
    a = np.array(top, np.float32) * np.ones((N, N, 3), np.float32)
    a = mix(a, np.array(stain, np.float32) * np.ones_like(a), 0.55 * ss(.5, 1, streak) * ss(.2, .9, cloud))
    a = a * (1 + .13 * (cloud - .5) + .09 * (mid - .5))[..., None]
    b = np.array(pale, np.float32) * np.ones_like(a) * (1 + .16 * (mid - .5) + .08 * (fine - .5))[..., None]
    c = mix(a, b, under * .85)
    c = c * (1 + .022 * grain)[..., None]
    h = 1.0 - .22 * under - .78 * bare
    soft = blur(h.astype(np.float32), 1.2)
    # a lit lip and a shadow under each broken edge (light from above)
    drop = np.roll(soft, 3, 0) - soft
    c = mix(c, stone * .93, bare)
    c = c * (1 - .55 * np.clip(drop, 0, 1) * bare)[..., None]
    rim = np.clip(blur(bare, 2.2) - bare, 0, 1)
    c = c * (1 + .30 * rim * (1 - bare))[..., None]
    crack = np.abs(noise(seed + 6, 4, 60) - .5)
    c = c * (1 - .20 * ss(.006, .0, crack) * ss(.55, .8, noise(seed + 7, 2, 6)) * (1 - bare))[..., None]
    nn = normal(blur(h.astype(np.float32), .8), 3.2)
    nn[..., :2] += (normal(blur(grain.astype(np.float32), .8), .12)[..., :2]) * (1 - bare)[..., None]
    nn = nn + np.dstack([sn[..., 0], sn[..., 1], np.zeros((N, N))]) * bare[..., None]
    nn /= np.linalg.norm(nn, axis=2, keepdims=True)
    wr(name + "_c.jpg", c, 84)
    wr(name + "_n.jpg", cv2.resize((nn * .5 + .5).astype(np.float32), (N, N)), 84)


def brick():
    a = rd(os.path.join(LIB, "Bricks094", "Bricks094_color.jpg"), 512)
    wr("CotBrick_c.jpg", a * np.array([1.08, .98, .92], np.float32), 84)
    wr("CotBrick_n.jpg", rd(os.path.join(LIB, "Bricks094", "Bricks094_normal.jpg"), 256), 86)


def coppo():
    """The kit's roof tile clay, paler and more orange, so each tile's own baked colour can darken it either way."""
    a = rd(os.path.join(LIB, "GlazedTerracotta001", "GlazedTerracotta001_color.jpg"), 512)
    g = a.mean(2, keepdims=True)
    g = (g - g.mean()) / (g.std() + 1e-6)
    wr("CotCoppo_c.jpg", np.array([.82, .51, .33], np.float32) * (1 + .13 * g), 84)


def leaves():
    S, k = 512, 4
    img = np.zeros((S * k, S * k, 4), np.uint8)
    r = np.random.default_rng(5)

    def leaf(cx, cy, ang, size, kind):
        t = np.linspace(0, 2 * np.pi, 60)
        if kind == "vine":                                            # five lobes
            rad = size * (.62 + .30 * np.cos(5 * t) * (.6 + .4 * np.cos(t)) + .20 * np.cos(t) + .035 * np.cos(23 * t))
            x, y = rad * np.cos(t), rad * np.sin(t) * .98
        else:
            x, y = size * np.cos(t), size * .40 * np.sin(t) * (1 - .22 * np.cos(t))
        ca, sa = np.cos(ang), np.sin(ang)
        P = np.stack([cx + x * ca - y * sa, cy + x * sa + y * ca], 1)
        g = r.uniform(.66, 1.12)
        base = np.array([112, 148, 62] if kind == "vine" else [84, 128, 54]) * g * np.array([r.uniform(.88, 1.3), 1, .9])
        cv2.fillPoly(img, [P.astype(np.int32)], (*[int(min(255, v)) for v in base], 255), cv2.LINE_8)
        veins = (0, .62, -.62, 1.25, -1.25) if kind == "vine" else (0,)
        for v in veins:
            L = size * (.82 if v == 0 else .6)
            q = (int(cx + L * np.cos(ang + v)), int(cy + L * np.sin(ang + v)))
            cv2.line(img, (int(cx - size * .3 * ca), int(cy - size * .3 * sa)), q, (*[int(min(255, v2 * 1.28)) for v2 in base], 255), k, cv2.LINE_8)
    for half, kind in ((0, "vine"), (1, "lemon")):
        ox = half * S * k // 2
        w = S * k // 2
        n, s0 = (30, 170) if kind == "vine" else (46, 150)
        for i in range(n):
            while True:
                x, y = r.uniform(.13, .87), r.uniform(.09, .91)
                if ((x - .5) / .40) ** 2 + ((y - .5) / .43) ** 2 < 1:
                    break
            leaf(ox + x * w, y * S * k, r.uniform(0, 6.28) if kind == "vine" else np.arctan2((y - .5) * 2, x - .5) + r.uniform(-.8, .8), s0 * r.uniform(.6, 1.05), kind)
    al = img[..., 3].astype(np.float32) / 255
    rgb = img[..., :3].astype(np.float32) * al[..., None]
    rgb = cv2.resize(rgb, (S, S), interpolation=cv2.INTER_AREA)
    al = cv2.resize(al, (S, S), interpolation=cv2.INTER_AREA)
    fill = cv2.GaussianBlur(rgb, (0, 0), 9) / np.maximum(cv2.GaussianBlur(al, (0, 0), 9), 1e-3)[..., None]
    out = np.where(al[..., None] > .02, rgb / np.maximum(al, 1e-3)[..., None], fill)
    cv2.imwrite(os.path.join(OUT, "CotLeaf_c.png"), np.dstack([np.clip(out[..., ::-1], 0, 255), al * 255]).astype(np.uint8))


if __name__ == "__main__":
    peel("CotPeelOchre", 11, (.82, .64, .42), (.80, .72, .58), (.62, .42, .24), .13, .40)
    peel("CotPeelCream", 47, (.85, .75, .56), (.78, .70, .56), (.66, .52, .33), .035, .22)
    brick()
    coppo()
    leaves()
