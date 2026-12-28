"""TREE1 (28 Dec 2026): cuts Adam's twelve pieces of stone pine out of their magenta sheet and lays them on one picture.
From the repo root: python3 tools/kit/props/pine_tex.py SHEET.jpg godot/kit/props/trees_pine2
(The whole sheet is private: Rio-reference, briefs/stone-pine-2026-12-28/. What is cut out of it may be public.) Notes: TREES.md."""
import os, sys, json, numpy as np
from PIL import Image
from scipy import ndimage as nd
CW, CH = 512, 341                      # one cell; four across, three down, in the order of the sheet
def lum(c): return c @ np.array([.3, .59, .11])

def cut(rgb):
    """colour and cover of a piece on magenta"""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    m = np.minimum(r, b) - g                                        # 1 on the background, below 0 on green
    a = np.clip((1 - m / np.percentile(m, 99)) / 1.06, 0, 1)
    a = np.clip((a - .10) / .80, 0, 1)                              # the pink glow round the needles is not needle
    f = (rgb - (1 - a[..., None]) * np.array([1., 0, 1.])) / np.maximum(a, .05)[..., None]
    return np.clip(f, 0, 1), a

def green(f, a, dead=False):
    """no purple left: what is pinker than its surroundings takes the hue of the clean needles near it, at its own lightness"""
    r, g, b = f[..., 0], f[..., 1], f[..., 2]
    clean = (a > .92) & (b < g * .72) & (r < g * .93)
    w = clean.astype(float)
    near = np.stack([nd.gaussian_filter(f[..., i] * w, 9) for i in range(3)], -1) / np.maximum(nd.gaussian_filter(w, 9), 1e-5)[..., None]
    far = f[clean].mean(0) if clean.any() else f[a > .9].mean(0)
    near = np.where(nd.gaussian_filter(w, 9)[..., None] > .004, near, far)
    hue = near / np.maximum(lum(near), .02)[..., None]
    L = np.minimum(np.maximum(lum(f), .06), lum(near) * np.clip(.25 + 1.0 * a, .9, 1.25))[..., None]
    pink = np.clip((b - g * .62) / (g * .30 + .01), 0, 1)           # 0 clean green or bark, 1 purple
    pink = np.maximum(pink, np.clip((.75 - a) / .4, 0, 1))
    if dead:                                                        # the old brown sprig: straw, not orange
        s = lum(f)[..., None] * np.array([1.24, .96, .62]); return np.clip(f * .12 + s * .88, 0, 1)
    brown = (r > g * 1.02) & (a > .8)                               # twigs are thick, needles thin: only a thick brown thing is bark
    bark = nd.gaussian_filter(nd.binary_opening(brown, nd.generate_binary_structure(2, 1), iterations=4).astype(float), 2) * (b < g * .86)
    red = np.clip((r / np.maximum(g, .02) - .90) / .16, 0, 1)
    pink = np.clip(np.maximum(pink, red) * (1 - np.clip(bark * 1.6, 0, 1)), 0, 1)[..., None]
    return np.clip(f * (1 - pink) + hue * L * pink, 0, 1)

def fill(f, a):
    """the colours run on under the cut-away part, so that small pictures get no dark or pink rim"""
    k = a[..., None]; c = f * k; out = np.where(k > .5, f, 0); done = a > .5
    for s in (1.5, 4, 12, 40):
        w = nd.gaussian_filter(done.astype(float), s); g = np.stack([nd.gaussian_filter(out[..., i] * done, s) for i in range(3)], -1) / np.maximum(w, 1e-6)[..., None]
        new = ~done & (w > .02); out[new] = g[new]; done = done | new
    out[~done] = f[a > .5].mean(0); return out

def strands(f, a, seed):
    """0 to 1: noise drawn out along the needles, in strands a few needles wide. From twenty metres a single needle is thinner than a dot of the screen and a clump becomes a smooth
    leaf; bundles of needles with gaps between them are still seen."""
    L = nd.gaussian_filter(lum(f) * a, 1.2); gy, gx = np.gradient(L); q = 5
    xx, yy, xy = (nd.gaussian_filter(v, q) for v in (gx * gx, gy * gy, gx * gy)); th = .5 * np.arctan2(2 * xy, xx - yy) + np.pi / 2; dx, dy = np.cos(th), np.sin(th)
    N = nd.gaussian_filter(np.random.RandomState(seed).normal(size=a.shape), 2.6); N /= N.std(); out = np.zeros(a.shape); yy, xx = np.mgrid[:a.shape[0], :a.shape[1]].astype(float)
    for sg in (1, -1):
        y, x = yy.copy(), xx.copy(); px, py = dx * sg, dy * sg
        for i in range(26):
            out += nd.map_coordinates(N, [y, x], order=1, mode='reflect'); y += py * 1.6; x += px * 1.6
            nx, ny = nd.map_coordinates(dx, [y, x], order=0, mode='nearest'), nd.map_coordinates(dy, [y, x], order=0, mode='nearest'); s = np.sign(nx * px + ny * py); s[s == 0] = 1; px, py = nx * s, ny * s
    return np.clip(.5 + out / out.std() * .36, 0, 1)

if __name__ == '__main__':
    im = np.asarray(Image.open(sys.argv[1]).convert('RGB'), float) / 255; n = im.shape[0]
    m = (np.minimum(im[..., 0], im[..., 2]) - im[..., 1]) < .55
    lab, k = nd.label(nd.binary_dilation(m, iterations=6)); box = nd.find_objects(lab); sz = nd.sum(m, lab, range(1, k + 1))
    big = sorted([box[i] for i in np.argsort(-sz)[:12]], key=lambda b: (int((b[0].start + b[0].stop) / 2 / (n / 3)), b[1].start + b[1].stop))
    at = np.zeros((1024, 2048, 4)); cells = []
    for i, bx in enumerate(big):
        p = 4; ys, xs = slice(max(0, bx[0].start - p), bx[0].stop + p), slice(max(0, bx[1].start - p), bx[1].stop + p)
        f, a = cut(im[ys, xs]); f = green(f, a, i == 10)
        k = strands(f, a, i); edge = np.clip(1.25 - nd.gaussian_filter(a, 16) * 1.35, 0, 1)   # 1 at the outline, 0 inside
        gap = np.clip((k - .22 - .34 * edge) / .16, 0, 1); wood = nd.gaussian_filter(nd.binary_opening((f[..., 0] > f[..., 1] * 1.05) & (a > .8), iterations=4).astype(float), 3)
        if 4 <= i < 8: a = a * (1 - np.clip(edge * 1.3 + .25, 0, 1) * (1 - gap) * (1 - np.clip(wood * 2, 0, 1)))       # (the needles of the other two rows are thick enough)
        k = k * .5 + .25 if not 4 <= i < 8 else k; f = f * (.70 + .50 * k)[..., None]; f = np.clip(f, 0, 1)
        # where the twig is cut off: the foot of the card
        low = np.nonzero(a[-26:-8].sum(0) > 3)[0]; foot = float(low.mean()) / a.shape[1] if len(low) else .5
        c = fill(f, a); s = min((CW - 14) / a.shape[1], (CH - 14) / a.shape[0]); w, h = int(a.shape[1] * s), int(a.shape[0] * s)
        rs = lambda q: np.asarray(Image.fromarray(q.astype(np.float32), 'F').resize((w, h), Image.LANCZOS))
        A = np.clip(rs(a) * 1.15, 0, 1); x0, y0 = (i % 4) * CW + (CW - w) // 2, (i // 4) * CH + (CH - h) // 2
        C = np.stack([rs(c[..., j]) for j in range(3)], -1); cy, cx = slice((i // 4) * CH, (i // 4 + 1) * CH), slice((i % 4) * CW, (i % 4 + 1) * CW)
        at[cy, cx, :3] = f[a > .8].mean(0); at[y0:y0 + h, x0:x0 + w, :3] = np.clip(C, 0, 1); at[y0:y0 + h, x0:x0 + w, 3] = A
        cells.append(dict(uv=[x0 / 2048, y0 / 1024, (x0 + w) / 2048, (y0 + h) / 1024], wide=round(w / h, 3), foot=round(foot, 3), full=round(float((A > .45).mean()), 3), colour=[round(float(v), 3) for v in f[a > .8].mean(0)]))
        print(i, cells[-1])
    Image.fromarray((at * 255 + .5).astype(np.uint8)).save(sys.argv[2] + '/pine_needles.png', optimize=True)
    json.dump(cells, open(os.path.dirname(os.path.abspath(__file__)) + '/pine_needles.json', 'w'), indent=1)
