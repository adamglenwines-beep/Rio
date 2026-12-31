"""GOAT1 (30 Dec 2026): the goat, modelled here as a smooth union of muscles and bones, the way the mule was (tools/kit/people/new/mule_sculpt.py). No outside model is used.
Metres, y up, the head looks along +z. Run: python3 tools/kit/goat/goat.py OUT.bin [OUT.png] (numpy, scipy, scikit-image, fast-simplification), then
    godot --headless --path godot -s res://tools/bake_goat.gd -- OUT.bin          (writes godot/kit/people/goat.res)
Per corner: place, normal, colour (r: 1 = the coat's first colour, 0 = its second; g: horn, hoof or nose; b: light lost in the folds; a: 1 = eye), uv (leg 1 to 4, how far down that leg),
uv2 (x: 0 body, to 1 up the neck, to 2 the head; y: 1 ear, 2 tail)."""
import struct
import sys

import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import gaussian_filter
from skimage.measure import marching_cubes
import fast_simplification

H = .0065
lo = np.array([-.24, -.03, -.56])
hi = np.array([.24, 1.10, .88])
n = np.ceil((hi - lo) / H).astype(int)
X, Y, Z = np.meshgrid(*[(lo[i] + np.arange(n[i]) * H).astype(np.float32) for i in range(3)], indexing='ij')
AX = np.abs(X)


def smin(a, b, k):
    h = np.clip(.5 + .5 * (a - b) / k, 0, 1)
    return a * (1 - h) + b * h - k * h * (1 - h)


def cap(P, a, b, ra, rb):
    x, y, z = P
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    t = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1] + (z - a[2]) * d[2]) / (d @ d), 0, 1)
    return np.sqrt((x - a[0] - t * d[0]) ** 2 + (y - a[1] - t * d[1]) ** 2 + (z - a[2] - t * d[2]) ** 2) - (ra + (rb - ra) * t)


def ell(P, c, r):
    x, y, z = P
    p = np.sqrt(((x - c[0]) / r[0]) ** 2 + ((y - c[1]) / r[1]) ** 2 + ((z - c[2]) / r[2]) ** 2)
    q = np.sqrt(((x - c[0]) / r[0] ** 2) ** 2 + ((y - c[1]) / r[1] ** 2) ** 2 + ((z - c[2]) / r[2] ** 2) ** 2)
    return p * (p - 1) / np.maximum(q, 1e-6)


def loft(P, o, ax, st, sup=2.):
    """stations along an axis in the y-z plane: (t, top, bottom, half width)"""
    x, y, z = P
    ax = np.array(ax, float) / np.linalg.norm(ax)
    up = np.array([0, ax[2], -ax[1]])
    st = np.array(st, float)
    t = (y - o[1]) * ax[1] + (z - o[2]) * ax[2]
    v = (y - o[1]) * up[1] + (z - o[2]) * up[2]
    tc = np.clip(t, st[0, 0], st[-1, 0])
    T, B, W = [PchipInterpolator(st[:, 0], st[:, i])(tc) for i in (1, 2, 3)]
    c, h = (T + B) / 2, (T - B) / 2
    q = ((np.abs(x) / W) ** sup + (np.abs(v - c) / h) ** sup) ** (1 / sup)
    d = (q - 1) * np.minimum(h, W)
    out = np.abs(t - tc)
    return np.where(out > 0, np.sqrt(np.maximum(d, 0) ** 2 + out ** 2), d)


POLL = np.array([0, .945, .505])
HD = np.array([0, -.60, .80])
BASE = np.array([0, .63, .27])


def body(P):
    d = loft(P, (0, 0, 0), (0, 0, 1), [(-.425, .665, .58, .035), (-.39, .705, .51, .080), (-.31, .742, .435, .122), (-.18, .748, .372, .152), (-.02, .735, .338, .170), (.12, .742, .352, .160),
                                      (.23, .772, .395, .130), (.32, .752, .445, .098), (.375, .70, .52, .055)], 2.2)
    d = smin(d, ell(P, (0, .372, -.215), (.055, .062, .070)), .03)                         # udder
    return smin(d, cap(P, (0, .50, .33), (0, .60, .36), .055, .05), .05)                   # breast


def neck(P):
    ax = POLL - BASE
    L = np.linalg.norm(ax)
    return loft(P, BASE, ax, [(0, .13, -.14, .080), (L * .3, .105, -.112, .064), (L * .65, .078, -.082, .050), (L, .058, -.062, .044)])


def head(P):
    x, y, z = P
    d = loft(P, POLL, HD, [(-.035, .02, -.035, .025), (0, .048, -.062, .044), (.05, .058, -.088, .055), (.10, .054, -.086, .052), (.16, .043, -.064, .038), (.215, .036, -.050, .030), (.255, .030, -.046, .0275),
                           (.278, .016, -.030, .017)], 2.3)
    e = POLL + HD * .075
    d = smin(d, cap((np.abs(x), y, z), (.038, e[1] + .026, e[2] + .015), (.044, e[1] - .012, e[2] + .045), .016, .013), .02)       # over the eyes
    m = POLL + HD * .262
    return smin(d, ell((np.abs(x), y, z), (.012, m[1] + .006, m[2] + .006), (.016, .016, .018)), .012)


FORE = [((.092, .575, .235), .068), ((.100, .455, .215), .050), ((.088, .245, .238), .0255), ((.086, .215, .240), .0235), ((.085, .085, .236), .0175), ((.085, .060, .240), .0215), ((.086, .015, .258), .0250)]
HIND = [((.080, .600, -.250), .105), ((.105, .470, -.205), .072), ((.094, .300, -.345), .0275), ((.092, .260, -.358), .0265), ((.090, .090, -.330), .0185), ((.090, .062, -.322), .0220), ((.091, .015, -.304), .0255)]


def leg(P, J):
    x, y, z = P
    P = (np.abs(x), y, z)
    d = None
    for (a, ra), (b, rb) in zip(J[:-1], J[1:]):
        q = cap(P, a, b, ra, rb)
        d = q if d is None else smin(d, q, .02)
    foot = np.array(J[-1][0])
    claw = np.sqrt(((np.abs(P[0] - foot[0]) - .011) / .85) ** 2 + (y * .45 - .012) ** 2 + ((z - foot[2] - .003) * .75) ** 2) - .0165      # two toes
    return smin(d, claw, .010)


G = (X, Y, Z)
parts = [body(G), neck(G), head(G), leg(G, FORE), leg(G, HIND)]
D = smin(parts[0], parts[1], .07)
D = smin(D, parts[2], .025)
D = smin(D, parts[3], .035)
D = smin(D, parts[4], .045)
D = np.maximum(D, -Y)
rng = np.random.default_rng(4)
rough = gaussian_filter(rng.standard_normal(D.shape), (1.3, 5.0, 1.6))                    # the coat hangs in strands
rough /= rough.std()
fur = np.clip((Y - .33) / .1, 0, 1) * np.clip(1 - (Z - .42) / .1, .15, 1)
D = gaussian_filter(D, .7) - .0022 * rough * fur
v, f, _, _ = marching_cubes(np.pad(D, 1, constant_values=1), 0.)
v = (v - 1) * H + lo
print('sculpted', len(v), len(f), v.min(0), v.max(0))
WANT = int(sys.argv[3]) if len(sys.argv) > 3 else 3000
v, f = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), target_count=WANT, agg=3)


def normals(v, f):
    N = np.zeros_like(v, dtype=float)
    c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    for i in range(3):
        np.add.at(N, f[:, i], c)
    return N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)


# (which way round: outwards)
if (normals(v, f) * (v - v.mean(0))).sum() < 0:
    f = f[:, ::-1]


def facts(v):
    P = tuple(v.T.astype(np.float32))
    d = np.stack([body(P), neck(P), head(P), leg(P, FORE), leg(P, HIND)], 1)
    of = d.argmin(1)
    ss = lambda a, b, t: (lambda u: u * u * (3 - 2 * u))(np.clip((t - a) / (b - a), 0, 1))
    x, y, z = v.T
    ax = POLL - BASE
    t = ((v - BASE) @ ax) / (ax @ ax)
    up = ss(.05, .95, t) * ss(.02, -.05, np.minimum(d[:, 1], d[:, 2]) - np.minimum(d[:, 0], d[:, 3]) - .015)
    up = np.where((of == 1) | (of == 2) | (z > .40), ss(.02, .95, t), up * .6)
    hd = ss(-.045, .035, (v - POLL) @ HD) * (t > .75)
    w2 = up + hd * (up > .8)
    leg_ = np.zeros(len(v))
    down = np.zeros(len(v))
    for k, (J, top) in enumerate(((FORE, .56), (HIND, .60))):
        m = (d[:, 3 + k] < np.minimum(d[:, 0], np.minimum(d[:, 1], d[:, 2])) + .012) & (d[:, 3 + k] <= d[:, 4 - k] + .0)
        m &= y < top
        leg_[m] = 1 + 2 * k + (x[m] > 0)
        down[m] = np.clip((top - y[m]) / top, 0, 1)
    # the coat: a dark line down the back, socks, belly and a striped face take the second colour
    nz = lambda s: np.sin(v @ np.array([31.1, 47.3, 23.9]) * s) * .5 + np.sin(v @ np.array([-53.7, 19.1, 37.7]) * s) * .5
    second = ss(.028, .010, np.abs(x) + .006 * nz(1)) * (y > .66) * (z < .42)
    second = np.maximum(second, ss(.31, .23, y + .02 * nz(1.)))
    second = np.maximum(second, ss(.415, .375, y + .02 * nz(.7)) * (np.abs(z + .02) < .30))
    h = (v - POLL) @ HD
    second = np.maximum(second, ((of == 2) & (h > .02)) * np.maximum(ss(.016, .024, np.abs(x)) * ss(.040, .032, np.abs(x)) * (h < .2), ss(.19, .225, h)))
    hard = np.where(y < .043, 1., 0.) + ((of == 2) & (h > .262)) * .8
    shade = 1 - .35 * ss(.02, -.03, d[:, 3] - .02) * (y > .3) * (np.abs(x) < .08) - .30 * ss(.45, .30, y) * (y > .30) * (np.abs(x) < .10)
    return np.stack([1 - second, np.clip(hard, 0, 1), np.clip(shade, .4, 1), np.zeros(len(v))], 1), np.stack([leg_, down], 1), np.stack([w2, np.zeros(len(v))], 1)


c, uv, uv2 = facts(v)
V, N_, C, U, U2, F_ = [v], [normals(v, f)], [c], [uv], [uv2], [f]


def add(v, f, c, u2):
    v = np.array(v, float)
    f = np.array(f)
    N = normals(v, f)
    if (N * (v - v.mean(0))).sum() < 0:
        f = f[:, ::-1]
        N = -N
    F_.append(f + sum(len(q) for q in V))
    V.append(v)
    N_.append(N)
    C.append(np.tile(c, (len(v), 1)) if np.ndim(c) == 1 else np.array(c))
    U.append(np.zeros((len(v), 2)))
    U2.append(np.tile(u2, (len(v), 1)) if np.ndim(u2) == 1 else np.array(u2))


def sweep(pts, rad, segs, flat=1., side=(1, 0, 0)):
    """a tube along points; flat = its thickness across `side`"""
    pts = np.array(pts, float)
    v, f = [], []
    for i, p in enumerate(pts):
        t = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        t /= np.linalg.norm(t)
        a = np.array(side, float) - t * (np.array(side) @ t)
        a /= np.linalg.norm(a)
        b = np.cross(t, a)
        for k in range(segs):
            q = 2 * np.pi * k / segs
            v.append(p + (a * np.cos(q) * flat + b * np.sin(q)) * rad[i])
    for i in range(len(pts) - 1):
        for k in range(segs):
            a, b = i * segs + k, i * segs + (k + 1) % segs
            f += [(a, b, b + segs), (a, b + segs, a + segs)]
    v += [pts[0], pts[-1]]
    for k in range(segs):
        f += [(len(v) - 2, (k + 1) % segs, k), (len(v) - 1, (len(pts) - 1) * segs + k, (len(pts) - 1) * segs + (k + 1) % segs)]
    return v, f


horn = [0, 1, .9, 0]
for s in (-1, 1):
    v_, f_ = sweep([(s * .022, .970, .512), (s * .026, 1.015, .500), (s * .034, 1.055, .468), (s * .046, 1.076, .420), (s * .060, 1.074, .366), (s * .074, 1.054, .322)], [.0225, .0215, .0190, .0152, .0105, .004], 6, .72)
    add(v_, f_, horn, (2, 0))
    v_, f_ = sweep([(s * .040, .960, .500), (s * .075, .962, .497), (s * .115, .945, .505), (s * .150, .918, .520)], [.012, .024, .022, .004], 5, .30, (0, 1, .5))
    add(v_, f_, [1, 0, .85, 0], (2, 1))
    e = POLL + HD * .080 + np.array([s * .0485, .018, .016])
    v_, f_ = sweep([e + (s * -.006, 0, 0), e + (s * .001, 0, 0), e + (s * .006, 0, 0)], [.0105, .0115, .006], 6, 1., (0, 0, 1))
    add(v_, f_, [0, 1, 1, 1], (2, 0))
chin = POLL + HD * .205 + np.array([0, -.046, -.030])
v_, f_ = sweep([chin + (0, .035, 0), chin + (0, -.015, -.004), chin + (0, -.060, -.014), chin + (0, -.095, -.024)], [.019, .023, .017, .004], 6, .65)
add(v_, f_, [0, 0, .95, 0], (2, 0))
v_, f_ = sweep([(0, .690, -.405), (0, .735, -.450), (0, .785, -.470), (0, .820, -.460)], [.022, .026, .022, .005], 6, .8)
add(v_, f_, [.35, 0, .95, 0], (0, 2))

V, N_, C, U, U2, F = [np.concatenate(q).astype(np.float32) for q in (V, N_, C, U, U2)] + [np.concatenate(F_).astype(np.int32)]
print('goat', len(V), 'corners', len(F), 'triangles', V.min(0), V.max(0))
with open(sys.argv[1], 'wb') as o:
    o.write(struct.pack('<ii', len(V), len(F)))
    for q in (V, N_, C, U, U2):
        o.write(q.tobytes())
    o.write(F[:, ::-1].tobytes())                      # (Godot's front faces go round the other way)

if len(sys.argv) > 2:                                      # a quick look, from the side, the front and half behind
    from PIL import Image
    W = 620
    pic = np.full((W, W * 3, 3), 200, np.uint8)
    first, other = np.array([150, 100, 62]), np.array([46, 38, 34])
    for k, a in enumerate((90, 25, 215)):
        a = np.radians(a)
        R = np.array([[np.cos(a), 0, -np.sin(a)], [0, 1, 0], [np.sin(a), 0, np.cos(a)]])
        p = (V - [0, .55, .08]) @ R.T
        nn = N_ @ R.T
        zb = np.full((W, W), -9.)
        L = np.array([.4, .75, .5])
        L /= np.linalg.norm(L)
        sx = W / 2 + p[:, 0] * W / 1.35
        sy = W / 2 - p[:, 1] * W / 1.35
        for t in F:
            xs, ys = sx[t], sy[t]
            x0, x1, y0, y1 = int(max(0, xs.min())), int(min(W - 1, xs.max() + 1)), int(max(0, ys.min())), int(min(W - 1, ys.max() + 1))
            if x1 < x0 or y1 < y0:
                continue
            gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5)
            den = (ys[1] - ys[2]) * (xs[0] - xs[2]) + (xs[2] - xs[1]) * (ys[0] - ys[2])
            if abs(den) < 1e-9:
                continue
            b0 = ((ys[1] - ys[2]) * (gx - xs[2]) + (xs[2] - xs[1]) * (gy - ys[2])) / den
            b1 = ((ys[2] - ys[0]) * (gx - xs[2]) + (xs[0] - xs[2]) * (gy - ys[2])) / den
            b2 = 1 - b0 - b1
            m = (b0 >= 0) & (b1 >= 0) & (b2 >= 0)
            zz = b0 * p[t[0], 2] + b1 * p[t[1], 2] + b2 * p[t[2], 2]
            z0 = zb[y0:y1 + 1, x0:x1 + 1]
            m &= zz > z0
            if not m.any():
                continue
            z0[m] = zz[m]
            q = b0[..., None] * nn[t[0]] + b1[..., None] * nn[t[1]] + b2[..., None] * nn[t[2]]
            q /= np.maximum(np.linalg.norm(q, axis=2, keepdims=True), 1e-6)
            li = .38 + .62 * np.clip(q @ L, 0, 1)
            cc = b0[..., None] * C[t[0]] + b1[..., None] * C[t[1]] + b2[..., None] * C[t[2]]
            col = other + (first - other) * cc[..., :1]
            col = col * (1 - cc[..., 1:2]) + np.array([60, 52, 44]) * cc[..., 1:2]
            col = np.clip(col * li[..., None] * cc[..., 2:3] * 1.25, 0, 255)
            s = pic[y0:y1 + 1, k * W + x0:k * W + x1 + 1]
            s[m] = col[m]
    Image.fromarray(pic).save(sys.argv[2])
