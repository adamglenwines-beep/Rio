#!/usr/bin/env python3
"""NEIGH1: the rock the neighbour town stands on. Level ground where the plan (godot/data/neighbour.json) has paving, natural rock in slanting blocks
everywhere else, and the sea floor falling away round it. Writes godot/kit/neighbour/rock.bin (read once by tests/qa/neighbour_make.gd):
int32 points, int32 triangles, then float32 x y z, nx ny nz, open (0 to 1: how much sky it sees), rock (0 to 1: how broken) for each point, then int32 corners.
Needs numpy, scipy and scikit-image.   python3 tools/neighbour/rock.py"""
import json, os
import numpy as np
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter, map_coordinates
from skimage.measure import marching_cubes

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot")
P = json.load(open(os.path.join(ROOT, "data/neighbour.json")))["plan"]
S = json.load(open(os.path.join(ROOT, "kit/neighbour/shapes.json")))      # the outlines of the level places, worked out by neighbour_make.gd
rng = np.random.default_rng(int(P["seed"]))
CELL = 0.36
X = np.arange(-38, 30, CELL)
Z = np.arange(-34, 34, CELL)
Y = np.arange(-7, 13, CELL)


def inside(poly, x, z):
    p = np.asarray(poly, float)
    res = np.zeros(x.shape, bool)
    for i in range(len(p)):
        a, b = p[i], p[(i + 1) % len(p)]
        hit = ((a[1] > z) != (b[1] > z)) & (x < (b[0] - a[0]) * (z - a[1]) / (b[1] - a[1] + 1e-12) + a[0])
        res ^= hit
    return res


def dist(poly, x, z, closed=True):
    """metres to the outline, less than nothing inside"""
    p = np.asarray(poly, float)
    d = np.full(x.shape, 1e9)
    for i in range(len(p) if closed else len(p) - 1):
        a, b = p[i], p[(i + 1) % len(p)]
        ab = b - a
        t = np.clip(((x - a[0]) * ab[0] + (z - a[1]) * ab[1]) / (ab @ ab), 0, 1)
        d = np.minimum(d, np.hypot(x - a[0] - ab[0] * t, z - a[1] - ab[1] * t))
    return np.where(inside(p, x, z), -d, d) if closed else d


def noise(shape, sizes, seed):
    r = np.random.default_rng(seed)
    n = gaussian_filter(r.standard_normal(shape), sizes, mode="wrap")
    return n / n.std()


gx, gz = np.meshgrid(X, Z, indexing="ij")
n1 = noise(gx.shape, 5.0 / CELL, 1)
n2 = np.clip(noise(gx.shape, 1.6 / CELL, 2), -2.0, 3.0)      # (lower than that a needle of rock stands up by itself)


def fall(d, h, shoulder, drop, steep, foot=-9.0):
    """height round a level place: a shoulder of bare rock, then a cliff"""
    s = np.maximum(shoulder * (1.0 + 0.45 * n1) + 0.35 * n2, 0.25)
    out = np.maximum(d, 0)
    y = h - np.minimum(out, s) * drop
    y -= np.maximum(out - s, 0) * steep * (1.0 + 0.25 * n2)
    return np.maximum(y, foot)


H = np.full(gx.shape, -9.0)
flat = np.full(gx.shape, 1e9)
for k in S["flat"]:
    d = dist(k["poly"], gx, gz)
    H = np.maximum(H, fall(d, k["y"] - 0.35, k["shoulder"], k["drop"], k["steep"]))
    flat = np.minimum(flat, np.where(d < 0.2, d, 1e9))
for k in S["ridges"]:                    # arms of bare rock in the sea
    d = dist(k["line"], gx, gz, False)
    r = k["r"] * (1 + 0.25 * n1)
    H = np.maximum(H, k["y"] * (1 + 0.3 * n2) - np.maximum(d - r * 0.45, 0) * k["steep"])
# where the quay's walls and the harbour's water are, no rock stands
for k in S["clear"]:
    d = dist(k["poly"], gx, gz)
    H = np.where(d < 0.0, np.minimum(H, k["y"]), H)
# level places keep their height
for k in S["flat"]:
    d = dist(k["poly"], gx, gz)
    H = np.where(d < 0.25, np.minimum(np.maximum(H, k["y"] - 0.35), k["y"] - 0.35), H)

# ---- the solid, in slanting blocks: each block moves as a whole
gX, gY, gZ = np.meshgrid(X, Y, Z, indexing="ij")
tilt = np.array([[0.93, -0.36, 0.05], [0.30, 0.90, 0.32], [-0.10, -0.28, 0.95]])
q = np.stack([gX.ravel(), gY.ravel(), gZ.ravel()], 1).astype(np.float32) @ tilt.T.astype(np.float32)


def blocks(size, seed):
    r = np.random.default_rng(seed)
    lo, hi = q.min(0) / size - 1, q.max(0) / size + 1
    g = np.stack(np.meshgrid(*[np.arange(np.floor(a), np.ceil(b)) for a, b in zip(lo, hi)], indexing="ij"), -1).reshape(-1, 3)
    pts = g + r.uniform(0.1, 0.9, g.shape)
    _, i = cKDTree(pts).query(q / size, workers=-1)
    return r.uniform(-1, 1, (len(pts), 3))[i]


big = blocks(np.array([3.4, 2.0, 3.0]), 3)
mid = blocks(np.array([1.5, 0.75, 1.3]), 4)
warp = (big * np.array([1.15, 0.5, 1.15]) + mid * np.array([0.42, 0.22, 0.42])).reshape(gX.shape + (3,))
ix = (gX - X[0]) / CELL
iz = (gZ - Z[0]) / CELL
fl = map_coordinates(np.where(flat < 1e8, flat, 6.0), [ix.ravel(), iz.ravel()], order=1, mode="nearest").reshape(gX.shape)
k = np.clip(dist_all := map_coordinates(np.minimum.reduce([np.maximum(dist(f["poly"], gx, gz), 0) for f in S["flat"]]), [ix.ravel(), iz.ravel()], order=1, mode="nearest").reshape(gX.shape) / 1.3, 0, 1)
wx = warp[..., 0] * k
wz = warp[..., 2] * k
h = map_coordinates(H, [((gX + wx - X[0]) / CELL).ravel(), ((gZ + wz - Z[0]) / CELL).ravel()], order=1, mode="nearest").reshape(gX.shape)
f = gY + warp[..., 1] * k - h
f = np.clip(f, -3, 3)
f = gaussian_filter(f, 0.55)
f[0], f[-1], f[:, :, 0], f[:, :, -1] = 3, 3, 3, 3
v, t, n, _ = marching_cubes(f, 0.0, spacing=(CELL,) * 3, gradient_direction="ascent")
v += [X[0], Y[0], Z[0]]
# nothing deeper than the foot is ever seen
keep = (v[t][:, :, 1].max(1) > -2.6)
t = t[keep]
used = np.unique(t)
ren = np.full(len(v), -1)
ren[used] = np.arange(len(used))
v, n, t = v[used], n[used], ren[t]
# small lumps by themselves in the air go
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
e = np.concatenate([t[:, :2], t[:, 1:], t[:, ::2]])
nc, lab = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(len(v),) * 2), False)
big_ones = np.bincount(lab)
low = np.full(nc, 1e9)
np.minimum.at(low, lab, v[:, 1])
ok = (big_ones > 60) & (low < 0.0)
t = t[ok[lab[t[:, 0]]]]
used = np.unique(t)
ren[:] = -1
ren = np.full(len(v), -1)
ren[used] = np.arange(len(used))
v, n, t = v[used], n[used], ren[t]
# which way it looks: by its own triangles, so that blocks keep their edges
fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
nn = np.zeros_like(v)
for i in range(3):
    np.add.at(nn, t[:, i], fn)
nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-9
ahead = [map_coordinates(f, ((v + s * nn * 0.3 - [X[0], Y[0], Z[0]]) / CELL).T, order=1, mode="nearest") for s in (1, -1)]
if (ahead[0] - ahead[1]).sum() < 0:              # (outside is where f grows)
    nn = -nn
# how much sky it sees: how full the space in front of it is, near and further off
solid = (f < 0).astype(np.float32)
op = np.zeros(len(v))
for r, w in [(0.6, 0.45), (1.6, 0.35), (3.6, 0.2)]:
    b = gaussian_filter(solid, r / CELL * 0.6, mode="constant")
    at = (v + nn * r * 0.6 - [X[0], Y[0], Z[0]]) / CELL
    op += w * (1 - np.clip(map_coordinates(b, at.T, order=1, mode="nearest") * 1.7, 0, 1))
broken = np.clip(np.abs(mid[:, 0]).reshape(gX.shape)[tuple(np.clip(((v - [X[0], Y[0], Z[0]]) / CELL).round().astype(int), 0, np.array(gX.shape) - 1).T)], 0, 1)
# clockwise from outside, as Godot wants it
if (np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]) * nn[t[:, 0]]).sum() > 0:
    t = t[:, ::-1]
out = os.path.join(ROOT, "kit/neighbour/rock.bin")
with open(out, "wb") as fo:
    np.array([len(v), len(t)], np.int32).tofile(fo)
    np.concatenate([v, nn, op[:, None], broken[:, None]], 1).astype("<f4").tofile(fo)
    t.astype("<i4").tofile(fo)
print("rock:", len(v), "points,", len(t), "triangles; highest", v[:, 1].max().round(2), "reach", v.min(0).round(1), v.max(0).round(1))
