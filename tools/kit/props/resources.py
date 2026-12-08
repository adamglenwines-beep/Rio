"""Borgo prop kit, group A: resources and stockpiles.

Run:  python3 tools/kit/props/resources.py [--render godot/screenshots/kit-props] [--only name,name]
Writes godot/kit/props/resources/*.glb and the "resources" section of godot/data/kit_props.json.
Stockpiles have child nodes Fill0 (nearly empty), Fill1 (half), Fill2 (full): show one.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402  (imports bpy first)
from common import M, Part, Piece, Vector, bake_ao, node, instance  # noqa: E402

# lighter wood for sawn timber in this group's previews
WOOD_SAWN = (0.60, 0.44, 0.28)


def prep():
    C.set_preview_colour("Wood", WOOD_SAWN)


# ---------------------------------------------------------------- stone

def stone_block():
    prep()
    rng = random.Random(11)
    p = Part("StoneBlock")
    p.rbox("Stone", (1.1, 0.7, 0.55), rng, bevel=0.05, jitter=0.03, cuts=2, freq=2.2)
    ob = p.finish()
    bake_ao(ob, dist=0.4)
    return [ob]


def stone_stack():
    prep()
    roots = []
    bw, bd, bh = 0.62, 0.36, 0.30
    layouts = {
        # list of layers: (nx, ny, x offset)
        "Fill0": [(2, 1, 0.0)],
        "Fill1": [(3, 2, 0.0), (2, 1, 0.0)],
        "Fill2": [(3, 3, 0.0), (3, 2, bw / 2 * 0), (2, 2, 0.0)],
    }
    for name, layers in layouts.items():
        rng = random.Random(len(name) * 7 + len(layers))
        root = node(name)
        p = Part(name + "_stack")
        z = 0.0
        for li, (nx, ny, xo) in enumerate(layers):
            for ix in range(nx):
                for iy in range(ny):
                    x = (ix - (nx - 1) / 2) * (bw + 0.02) + xo + rng.uniform(-0.03, 0.03)
                    y = (iy - (ny - 1) / 2) * (bd + 0.025) + rng.uniform(-0.02, 0.02)
                    if li % 2 == 1:
                        x += rng.uniform(-0.08, 0.08)
                    p.rbox("Stone", (bw + rng.uniform(-0.04, 0.03), bd + rng.uniform(-0.02, 0.02), bh + rng.uniform(-0.02, 0.01)),
                           rng, bevel=0.025, jitter=0.008, cuts=0,
                           m=M((x, y, z + 0.002), (rng.uniform(-0.8, 0.8), rng.uniform(-0.8, 0.8), rng.uniform(-3, 3))))
            z += bh - 0.012
        if name == "Fill0":
            # one block on top, set at an angle
            p.rbox("Stone", (bw, bd, bh), rng, bevel=0.025, jitter=0.008, m=M((0.1, 0.02, bh - 0.01), (0, 0, 14)))
        ob = p.finish(parent=root, name=name + "_mesh")
        bake_ao(ob, dist=0.35)
        roots.append(root)
    return roots


def mound_part(p, R, h, rng, segs=20, rings=7, mat="Stone"):
    off = Vector((rng.uniform(0, 99), rng.uniform(0, 99), 0))
    rows = []
    for i in range(segs):
        a = 2 * math.pi * i / segs
        row = []
        for j in range(rings + 1):
            t = j / rings            # 0 centre .. 1 rim
            r = R * t
            x, y = r * math.cos(a), r * math.sin(a)
            n = C.noise.noise(Vector((x * 1.6, y * 1.6, 0)) + off)
            rr = R * (1 + 0.12 * n)
            tt = min(r / rr, 1.0)
            z = h * (1 - tt ** 2) ** 0.75 + 0.03 * n * (1 - tt)
            row.append((x * (1 + 0.1 * n), y * (1 + 0.1 * n), max(z, 0.0) - 0.01))
        rows.append(row)
    # rings start at the centre: reverse so the surface faces up
    p.grid(mat, [list(reversed(r)) for r in rows], close_u=True, smooth=True, flip=False)
    return lambda x, y: h * max(0.0, 1 - (math.hypot(x, y) / R) ** 2) ** 0.75


def rubble_heap():
    prep()
    roots = []
    for name, R, h, n in (("Fill0", 0.7, 0.18, 12), ("Fill1", 1.1, 0.5, 36), ("Fill2", 1.45, 0.85, 70)):
        rng = random.Random(int(R * 100))
        root = node(name)
        p = Part(name + "_heap")
        height = mound_part(p, R, h, rng)
        for k in range(n):
            # sample positions biased towards the top
            r = R * math.sqrt(rng.random()) * 0.95
            a = rng.uniform(0, 2 * math.pi)
            x, y = r * math.cos(a), r * math.sin(a)
            s = rng.uniform(0.11, 0.26)
            size = (s * rng.uniform(1.0, 1.7), s * rng.uniform(0.8, 1.3), s * rng.uniform(0.5, 0.9))
            z = height(x, y) - size[2] * 0.45
            p.rbox("Stone", size, rng, bevel=s * 0.15, jitter=s * 0.12, freq=4.0,
                   m=M((x, y, z), (rng.uniform(-25, 25), rng.uniform(-25, 25), rng.uniform(0, 360))))
        # a few loose stones at the foot
        for k in range(4 + n // 10):
            a = rng.uniform(0, 2 * math.pi)
            r = R * rng.uniform(0.95, 1.2)
            s = rng.uniform(0.1, 0.2)
            p.rbox("Stone", (s * 1.3, s, s * 0.6), rng, bevel=s * 0.15, jitter=s * 0.12, freq=4.0,
                   m=M((r * math.cos(a), r * math.sin(a), -0.01), (0, rng.uniform(-8, 8), rng.uniform(0, 360))))
        ob = p.finish(parent=root, name=name + "_mesh")
        bake_ao(ob, dist=0.4)
        roots.append(root)
    return roots


# ---------------------------------------------------------------- timber

def log_into(p, length, r, rng, m):
    """A slightly irregular log along X, centred, axis at z=0 (local). Bark sides, sawn ends."""
    segs = 10
    n = 6
    taper = rng.uniform(0.8, 0.92)
    bend = Vector((0, rng.uniform(-0.03, 0.03), rng.uniform(-0.025, 0.025)))
    oval = rng.uniform(0.9, 1.0)
    off = rng.uniform(0, 100)
    path = []
    ts = [0.0, 0.01, 0.25, 0.5, 0.75, 0.99, 1.0]
    n = len(ts)
    for t in ts:
        # sin^2: no slope at the ends, so the sawn faces meet the bark tube squarely
        path.append(Vector((-length / 2 + length * t, 0, 0)) + bend * math.sin(math.pi * t) ** 2)

    def prof(t):
        t = ts[min(int(round(t * (n - 1))), n - 1)] if isinstance(t, float) and 0 < t < 1 else t
        rr = r * (1 + (taper - 1) * t)
        pts = []
        for k in range(segs):
            a = 2 * math.pi * k / segs
            bump = 1 + 0.05 * C.noise.noise(Vector((t * 3 + off, math.cos(a) * 1.3, math.sin(a) * 1.3)))
            pts.append((rr * bump * math.cos(a), rr * bump * oval * math.sin(a)))
        return pts

    # sweep: local frame with up=Z so the profile is in the YZ plane
    p.sweep("Bark", path, profile=prof, m=m, smooth=True, caps=False, up=(0, 0, 1))
    # ends: bark ring and sawn face, slightly off-square
    for end, t in ((0, 0.0), (n - 1, 1.0)):
        ring = prof(t)
        c = path[end]
        tilt = rng.uniform(-0.02, 0.02)
        outer = []
        inner = []
        for (a_, b_) in ring:
            # profile x -> local Y? sweep maps profile (x, y) onto (normal, binormal) = (Z, -Y)
            outer.append(c + Vector((0, -b_, a_)))
            inner.append(c + Vector((tilt * a_ / r * 0.0 + (0.006 if end == 0 else -0.006), -b_ * 0.84, a_ * 0.84)))
        k = len(ring)
        verts = outer + inner + [c + Vector((0.004 if end == 0 else -0.004, 0, 0))]
        faces_ring = []
        faces_disc = []
        for i in range(k):
            j = (i + 1) % k
            f = (i, j, k + j, k + i)
            faces_ring.append(f if end == n - 1 else tuple(reversed(f)))
            fd = (k + i, k + j, 2 * k)
            faces_disc.append(fd if end == n - 1 else tuple(reversed(fd)))
        p.add("Bark", verts, faces_ring, m, False)
        p.add("Wood", verts, faces_disc, m, False)


def log_pile():
    prep()
    roots = []
    L = 2.4
    rows = {"Fill0": [3], "Fill1": [4, 3, 2], "Fill2": [5, 4, 3, 2, 1]}
    for name, layers in rows.items():
        rng = random.Random(len(layers) * 13)
        root = node(name)
        p = Part(name + "_logs")
        base_r = 0.15
        pitch = 2 * base_r + 0.01
        for li, cnt in enumerate(layers):
            z = base_r + li * pitch * 0.87
            for k in range(cnt):
                y = (k - (cnt - 1) / 2) * pitch + rng.uniform(-0.015, 0.015)
                r = rng.uniform(0.12, 0.155)
                x = rng.uniform(-0.12, 0.12)
                zz = z - (base_r - r) * (1.0 if li == 0 else 0.6)
                log_into(p, L + rng.uniform(-0.15, 0.1), r, rng,
                         M((x, y, zz), (rng.uniform(-2, 2), 0, rng.uniform(-2.5, 2.5))))
        # stakes either side holding the pile
        half = (layers[0] - 1) / 2 * pitch + base_r + 0.05
        if len(layers) > 1:
            top = base_r + (len(layers) - 1) * pitch * 0.87 + 0.2
            for sx in (-0.75, 0.75):
                for sy in (-half, half):
                    p.cyl("Bark", 0.045, top, 7, m=M((sx, sy, 0), (rng.uniform(-3, 3), (4 if sy > 0 else -4), 0)), r2=0.035)
        ob = p.finish(parent=root, name=name + "_mesh")
        bake_ao(ob, dist=0.35, rays=20)
        roots.append(root)
    return roots


def plank_stack():
    prep()
    roots = []
    L, W, T = 2.8, 0.22, 0.035
    per_layer = 5
    for name, layers in (("Fill0", 1), ("Fill1", 4), ("Fill2", 9)):
        rng = random.Random(layers * 31)
        root = node(name)
        p = Part(name + "_planks")
        span = per_layer * W + (per_layer - 1) * 0.025
        bear_x = (-1.15, 0.0, 1.15)
        for bx in bear_x:
            p.box("Wood", (bx - 0.05, -span / 2 - 0.08, 0), (bx + 0.05, span / 2 + 0.08, 0.1), bevel=0.008)
        z = 0.1
        for li in range(layers):
            n = per_layer if not (name == "Fill0") else 3
            for k in range(n):
                y = -span / 2 + W / 2 + k * (W + 0.025) + rng.uniform(-0.01, 0.01)
                x = rng.uniform(-0.06, 0.06)
                p.box("Wood", (-L / 2, -W / 2, 0), (L / 2, W / 2, T), bevel=0.004,
                      m=M((x, y, z), (0, 0, rng.uniform(-0.6, 0.6))))
            z += T
            if li < layers - 1:
                for bx in bear_x:
                    p.box("Wood", (bx - 0.02, -span / 2 - 0.02, z), (bx + 0.02, span / 2 + 0.02, z + 0.025))
                z += 0.025
        ob = p.finish(parent=root, name=name + "_mesh")
        bake_ao(ob, dist=0.25, rays=16)
        roots.append(root)
    return roots


# ---------------------------------------------------------------- goods

CRATE = (0.6, 0.4, 0.36)


def crate_body(p, m, rng=None, bev=0.004):
    w, d, h = CRATE
    t = 0.018
    post = 0.04
    # corner posts
    for sx in (-1, 1):
        for sy in (-1, 1):
            x0 = sx * (w / 2 - post / 2)
            y0 = sy * (d / 2 - post / 2)
            p.box("Wood", (x0 - post / 2, y0 - post / 2, 0), (x0 + post / 2, y0 + post / 2, h), bevel=bev, m=m)
    # side slats (3 per side, gaps between)
    sl = (h - 0.02) / 3
    for k in range(3):
        z0 = 0.01 + k * sl + 0.006
        z1 = z0 + sl - 0.016
        for sy in (-1, 1):
            y = sy * (d / 2 - t / 2 - 0.003)
            p.box("Wood", (-w / 2 + post, y - t / 2, z0), (w / 2 - post, y + t / 2, z1), m=m)
        for sx in (-1, 1):
            x = sx * (w / 2 - t / 2 - 0.003)
            p.box("Wood", (x - t / 2, -d / 2 + post, z0), (x + t / 2, d / 2 - post, z1), m=m)
    # bottom boards
    for k in range(3):
        y0 = -d / 2 + 0.01 + k * (d - 0.02) / 3
        p.box("Wood", (-w / 2 + 0.01, y0 + 0.004, 0.0), (w / 2 - 0.01, y0 + (d - 0.02) / 3 - 0.004, 0.016), m=m)


def crate_lid(p, m, bev=0.003):
    w, d, h = CRATE
    for k in range(3):
        y0 = -d / 2 + k * d / 3
        p.box("Wood", (-w / 2, y0 + 0.004, h), (w / 2, y0 + d / 3 - 0.004, h + 0.018), bevel=bev, m=m)
    for sx in (-0.22, 0.22):
        p.box("Wood", (sx - 0.03, -d / 2 + 0.02, h + 0.018), (sx + 0.03, d / 2 - 0.02, h + 0.036), bevel=bev, m=m)


def crate():
    prep()
    body = Part("CrateBody")
    crate_body(body, None)
    bo = body.finish()
    bake_ao(bo, dist=0.25, rays=16)
    lid = Part("CrateLid")
    crate_lid(lid, None)
    lo = lid.finish()
    bake_ao(lo, dist=0.2, rays=12)
    op = node("Open")
    instance(bo, "Open_body", op)
    cl = node("Closed")
    bo.parent = cl
    bo.name = "Closed_body"
    lo.parent = cl
    lo.name = "Closed_lid"
    return [op, cl]


def crate_stack():
    prep()
    roots = []
    w, d, h = CRATE
    hh = h + 0.036
    plans = {
        "Fill0": [(-0.32, 0, 0, 4), (0.34, 0.05, 0, -9)],
        "Fill1": [(-0.31, -0.21, 0, 2), (0.31, -0.2, 0, -1), (-0.3, 0.22, 0, -2), (0.32, 0.21, 0, 3),
                  (-0.28, -0.2, 1, 6), (0.3, 0.0, 1, -4)],
        "Fill2": [],
    }
    for ix in (-0.62, 0.0, 0.62):
        for iy in (-0.21, 0.21):
            plans["Fill2"].append((ix, iy, 0, 0))
            plans["Fill2"].append((ix, iy, 1, 0))
    plans["Fill2"] += [(-0.31, -0.21, 2, 0), (0.31, -0.2, 2, 0), (0.02, 0.21, 2, 4)]
    for name, plan in plans.items():
        rng = random.Random(len(plan) * 5)
        root = node(name)
        p = Part(name + "_crates")
        for (x, y, lvl, rot) in plan:
            m = M((x + rng.uniform(-0.02, 0.02), y + rng.uniform(-0.015, 0.015), lvl * hh + 0.001),
                  (0, 0, rot + rng.uniform(-3, 3)))
            crate_body(p, m, bev=0.0)   # plain boxes in stacks: half the triangles
            crate_lid(p, m, bev=0.0)
        ob = p.finish(parent=root, name=name + "_mesh")
        bake_ao(ob, dist=0.3, rays=16)
        roots.append(root)
    return roots


def barrel_into(p, m, H=0.9, rb=0.31, re=0.26, staves=16, seed=7):
    """A coopered barrel: separate oak staves (each a curved slab with a small gap to its
    neighbours and its own shade), heads made of boards set into the staves below the rim,
    and flat iron hoops. Stands on z=0, axis along Z (before m)."""
    from mathutils import Matrix
    rng = random.Random(seed)
    m = m if m is not None else Matrix.Identity(4)
    rings = 12
    t = 0.024            # stave thickness
    chime = 0.04         # head sits this far inside the stave ends

    def rad(z):
        u = 2 * z / H - 1
        return re + (rb - re) * (1 - u * u)

    # stave widths vary like real hand-split staves
    w = [rng.uniform(0.8, 1.2) for _ in range(staves)]
    tot = sum(w)
    edges = [0.0]
    for x in w:
        edges.append(edges[-1] + 2 * math.pi * x / tot)
    a_off = rng.uniform(0, 2 * math.pi)
    cols = 3
    for k in range(staves):
        dr = rng.uniform(-0.0015, 0.0025)                      # some stand proud
        ztop = H + rng.uniform(-0.004, 0.003)
        gap = 0.0022 / rb
        a0, a1 = a_off + edges[k] + gap, a_off + edges[k + 1] - gap
        zs = [ztop * j / rings for j in range(rings + 1)]
        angs = [a0 + (a1 - a0) * c / (cols - 1) for c in range(cols)]
        p.tone = rng.choice((0.62, 0.78, 0.9, 1.0)) * rng.uniform(0.95, 1.0)
        outer, inner = [], []
        for z in zs:
            r = rad(min(z, H)) + dr
            for ang in angs:
                outer.append((r * math.cos(ang), r * math.sin(ang), z))
                inner.append(((r - t) * math.cos(ang), (r - t) * math.sin(ang), z))
        nz = len(zs)
        fo, fi = [], []
        for j in range(nz - 1):
            for c in range(cols - 1):
                q = (j * cols + c, j * cols + c + 1, (j + 1) * cols + c + 1, (j + 1) * cols + c)
                fo.append(q)
                fi.append(tuple(reversed(q)))
        p.add("Wood", outer, fo, m, True)
        p.add("Wood", inner, fi, m, True)
        # edges of the stave: the two long sides and the two end-grain ends
        verts = outer + inner
        n = len(outer)
        flat = []
        for j in range(nz - 1):
            lo, hi = j * cols, (j + 1) * cols
            flat.append((lo, n + lo, n + hi, hi))                            # side at a0
            flat.append((hi + cols - 1, n + hi + cols - 1, n + lo + cols - 1, lo + cols - 1))  # side at a1
        top = (nz - 1) * cols
        for c in range(cols - 1):
            flat.append((c + 1, n + c + 1, n + c, c))                         # bottom end
            flat.append((top + c, n + top + c, n + top + c + 1, top + c + 1))   # top end
        p.add("Wood", verts, flat, m, False)
    p.tone = None
    # dark liner hidden inside the stave thickness: closes the seams so they read as dark
    # joints instead of showing light through
    p.tone = 0.35
    p.lathe("Wood", [(rad(z) - t * 0.55, z) for z in [0.006] + [H * j / rings for j in range(1, rings)] + [H - 0.006]],
            32, m=m, smooth=True)
    p.tone = None

    # heads: boards across, set into the croze just inside the stave ends
    for zc, up in ((chime, False), (H - chime, True)):
        R = rad(zc) - t + 0.006            # tucked into the staves
        nb = 5
        bw = [rng.uniform(0.85, 1.15) for _ in range(nb)]
        xs = [-R]
        for x in bw:
            xs.append(xs[-1] + 2 * R * x / sum(bw))
        th = 0.022
        for k in range(nb):
            x0, x1 = xs[k] + 0.0016, xs[k + 1] - 0.0016
            steps = 5
            top_edge = []
            for i in range(steps + 1):
                x = x0 + (x1 - x0) * i / steps
                top_edge.append((x, math.sqrt(max(R * R - x * x, 0.0))))
            ring = top_edge + [(x, -y) for (x, y) in reversed(top_edge)]
            ring = [(x, y) for (x, y) in ring]
            nr = len(ring)
            z0, z1 = (zc - th, zc) if up else (zc, zc + th)
            verts = [(x, y, z1) for x, y in ring] + [(x, y, z0) for x, y in ring]
            faces = [tuple(reversed(range(nr))), tuple(nr + i for i in range(nr))]
            for i in range(nr):
                i2 = (i + 1) % nr
                faces.append((i, i2, nr + i2, nr + i))
            p.tone = rng.uniform(0.78, 0.95)
            p.add("Wood", verts, faces, m, False)
        p.tone = None

    # flat iron hoops, two near each end, hugging the barrel's taper
    for zc in (0.075, 0.22, H - 0.22, H - 0.075):
        hw = 0.024
        prof = []
        for z in (zc - hw, zc + hw):
            prof.append(rad(z))
        ring = [(prof[0] - 0.005, zc - hw), (prof[0] + 0.0045, zc - hw),
                (prof[1] + 0.0045, zc + hw), (prof[1] - 0.005, zc + hw)]
        p.lathe("Iron", ring + [ring[0]], 48, m=m, smooth=False)

    # bung: a wooden plug in the widest part of one stave
    k = 0
    ang = a_off + (edges[k] + edges[k + 1]) / 2
    d = Vector((math.cos(ang), math.sin(ang), 0))
    loc = d * (rb - 0.004) + Vector((0, 0, H / 2))
    rot = Vector((0, 0, 1)).rotation_difference(d).to_matrix().to_4x4()
    p.tone = 0.7
    p.cyl("Wood", 0.024, 0.012, 10, m=m @ Matrix.Translation(loc) @ rot)
    p.tone = None


def barrel():
    prep()
    p = Part("Barrel")
    barrel_into(p, None)
    ob = p.finish()
    bake_ao(ob, dist=0.3, rays=16)
    return [ob]


def barrel_group():
    prep()
    p = Part("BarrelSrc")
    barrel_into(p, None)
    src = p.finish(name="Barrel")
    bake_ao(src, dist=0.3, rays=16)
    roots = []
    plans = {
        "Fill0": [(0, 0, 0)],
        "Fill1": [(-0.34, -0.1, 0), (0.33, -0.12, 0), (0.0, 0.46, 0)],
        "Fill2": [(-0.66, -0.15, 0), (0.0, -0.17, 0), (0.66, -0.14, 0), (-0.33, 0.43, 0), (0.33, 0.45, 0),
                  (0.98, 0.43, 0)],
    }
    first = True
    for name, plan in plans.items():
        rng = random.Random(len(plan))
        root = node(name)
        for k, (x, y, z) in enumerate(plan):
            mtx = M((x + rng.uniform(-0.03, 0.03), y + rng.uniform(-0.03, 0.03), z), (0, 0, rng.uniform(0, 360)))
            if first:
                src.parent = root
                src.matrix_basis = mtx
                src.name = f"{name}_barrel{k}"
                first = False
            else:
                instance(src, f"{name}_barrel{k}", root, mtx)
        roots.append(root)
    return roots


def sack_into(p, m, rng, L=0.82, R=0.24):
    """A filled grain sack lying along X with a tied neck at +X. Bottom flattened on z=0."""
    stations = 15
    around = 14
    off = Vector((rng.uniform(0, 50), rng.uniform(0, 50), rng.uniform(0, 50)))
    rows = []
    lump = rng.uniform(0.85, 1.1)
    for i in range(stations + 1):
        t = i / stations
        x = -L / 2 + L * t
        if t < 0.08:
            r = R * (0.55 + 0.45 * math.sin(t / 0.08 * math.pi / 2))
        elif t < 0.72:
            r = R * (1.0 - 0.08 * (t - 0.08))
        elif t < 0.88:
            k = (t - 0.72) / 0.16
            r = R * (0.95 * (1 - k) + 0.14 * k)
        elif t < 0.93:
            r = R * 0.12
        else:
            k = (t - 0.93) / 0.07
            r = R * (0.12 + 0.18 * math.sin(k * math.pi * 0.8))
        if i == 0:
            r = R * 0.08
        elif i == 1:
            r = R * 0.8
        row = []
        for k_ in range(around):
            a = 2 * math.pi * k_ / around
            y = math.cos(a) * r
            z = math.sin(a) * r * 0.62
            n = C.noise.noise(Vector((x * 4, y * 4, z * 4)) + off)
            y *= 1 + 0.06 * n * lump
            z *= 1 + 0.08 * n * lump
            z = max(z, -r * 0.62 * 0.8)
            row.append((x, y, z))
        rows.append(row)
    # close the bottom end and the neck end
    zmin = min(pt[2] for row in rows for pt in row)
    rows = [[(x, y, z - zmin) for (x, y, z) in row] for row in rows]
    p.grid("Cloth", rows, m=m, close_u=False, smooth=True, flip=True)
    # grid is u = station, v = around (open): stitch the around seam and caps
    for i in range(stations):
        a, b = rows[i], rows[i + 1]
        p.add("Cloth", [a[-1], b[-1], b[0], a[0]], [(3, 2, 1, 0)], m, True)
    for row, rev in ((rows[0], True), (rows[-1], False)):
        idx = list(range(around))
        p.add("Cloth", row, [tuple(reversed(idx)) if rev else tuple(idx)], m, True)
    # tie string around the neck
    xn = -L / 2 + L * 0.9
    tie = [(xn, R * 0.135 * math.cos(2 * math.pi * k / 10), R * 0.135 * 0.62 * math.sin(2 * math.pi * k / 10) - zmin) for k in range(10)]
    p.sweep("Rope", tie, radius=0.008, segs=4, m=m, closed=True, caps=False)


def sack():
    prep()
    p = Part("Sack")
    sack_into(p, None, random.Random(3))
    ob = p.finish()
    bake_ao(ob, dist=0.25, rays=16)
    return [ob]


def sack_pile():
    prep()
    roots = []
    plans = {
        "Fill0": [(-0.05, -0.15, 0, 8), (0.1, 0.33, 0, -12)],
        "Fill1": [(0, -0.48, 0, 3), (0.05, 0.0, 0, -4), (-0.03, 0.47, 0, 6), (0.02, -0.24, 1, -8), (0.0, 0.24, 1, 5)],
        "Fill2": [(-0.45, -0.48, 0, 3), (-0.42, 0.0, 0, -4), (-0.47, 0.47, 0, 6),
                  (0.45, -0.46, 0, -2), (0.43, 0.02, 0, 4), (0.46, 0.49, 0, -6),
                  (-0.42, -0.24, 1, -8), (-0.44, 0.24, 1, 5), (0.43, -0.24, 1, 7), (0.45, 0.25, 1, -3),
                  (0.0, 0.0, 2, 92), (0.02, -0.3, 2, 85)],
    }
    for name, plan in plans.items():
        rng = random.Random(len(plan) * 3 + 1)
        root = node(name)
        p = Part(name + "_sacks")
        for (x, y, lvl, rot) in plan:
            flip = 180 if rng.random() < 0.5 else 0
            m = M((x, y, lvl * 0.2 - 0.02 * lvl), (rng.uniform(-3, 3) if lvl else 0, 0, rot + flip))
            sack_into(p, m, rng, L=rng.uniform(0.76, 0.86), R=rng.uniform(0.22, 0.25))
        ob = p.finish(parent=root, name=name + "_mesh")
        bake_ao(ob, dist=0.3, rays=16)
        roots.append(root)
    return roots


def wicker_basket(p, r0, r1, h, m=None, segs=48):
    """Open wicker basket: woven outer wall, plain inner wall, rolled rim, flat base."""
    rings = 12
    prof = [(r0 * 0.92, 0.0)] + [(r0 + (r1 - r0) * (j / rings) ** 0.8, h * j / rings) for j in range(rings + 1)]
    prof[1] = (r0, 0.015)

    def weave(i, j, a, r):
        return r + 0.0045 * math.cos(i * math.pi / 2 + (j % 2) * math.pi) * (1 if j > 1 else 0)

    p.lathe("Wicker", prof, segs, m=m, rfn=weave)
    inner = [(r0 - 0.012, 0.02)] + [(r - 0.012, z) for (r, z) in prof[2:]]
    p.lathe("Wicker", list(reversed(inner)), segs, m=m)
    # base
    p.add("Wicker", [(r0 * 0.92 * math.cos(2 * math.pi * i / segs), r0 * 0.92 * math.sin(2 * math.pi * i / segs), 0.0) for i in range(segs)],
          [tuple(reversed(range(segs)))], m, False)
    p.add("Wicker", [((r0 - 0.012) * math.cos(2 * math.pi * i / segs), (r0 - 0.012) * math.sin(2 * math.pi * i / segs), 0.02) for i in range(segs)],
          [tuple(range(segs))], m, False)
    # rolled rim
    rim = [((r1 - 0.006) * math.cos(2 * math.pi * i / 32), (r1 - 0.006) * math.sin(2 * math.pi * i / 32), h) for i in range(32)]
    p.sweep("Wicker", rim, radius=0.016, segs=6, m=m, closed=True, caps=False, twist=math.pi * 24)


def fruit_heap(p, rr, z0, dome, m, rng, fruit, n):
    """Domed fill surface plus individual fruit on top."""
    rows = []
    segs, rings = 24, 5
    for i in range(segs):
        a = 2 * math.pi * i / segs
        row = []
        for j in range(rings + 1):
            t = 1 - j / rings
            r = rr * t
            z = z0 + dome * (1 - t * t) + 0.008 * C.noise.noise(Vector((r * math.cos(a) * 20, r * math.sin(a) * 20, 0)))
            row.append((r * math.cos(a), r * math.sin(a), z))
        rows.append(row)
    p.grid("Fruit", rows, m=m, close_u=True, flip=False)
    for k in range(n):
        r = rr * 0.92 * math.sqrt(rng.random())
        a = rng.uniform(0, 2 * math.pi)
        t = r / rr
        z = z0 + dome * (1 - t * t)
        fruit(p, M((r * math.cos(a), r * math.sin(a), z), (rng.uniform(0, 90), rng.uniform(0, 90), rng.uniform(0, 360))) if m is None else m @ M((r * math.cos(a), r * math.sin(a), z), (rng.uniform(0, 90), rng.uniform(0, 90), rng.uniform(0, 360))))


def olive_basket():
    prep()
    C.set_preview_colour("Fruit", (0.10, 0.11, 0.06))
    rng = random.Random(5)
    p = Part("OliveBasket")
    wicker_basket(p, 0.21, 0.29, 0.24)
    # two side handles
    for s in (-1, 1):
        path = [(s * (0.27 + 0.05 * math.sin(math.pi * k / 8)), 0.07 * math.cos(math.pi * k / 8), 0.2 + 0.05 * math.sin(math.pi * k / 8)) for k in range(9)]
        p.sweep("Wicker", path, radius=0.011, segs=5)

    def olive(pp, m):
        pp.sphere("Fruit", (0.013, 0.01, 0.01), segs=5, rings=3, m=m)

    fruit_heap(p, 0.26, 0.2, 0.05, None, rng, olive, 80)
    ob = p.finish()
    bake_ao(ob, dist=0.15, rays=16, ground=True)
    return [ob]


def lemon_basket():
    prep()
    C.set_preview_colour("Fruit", (0.85, 0.66, 0.06))
    rng = random.Random(9)
    p = Part("LemonBasket")
    wicker_basket(p, 0.16, 0.22, 0.2)
    # arched handle
    path = [(0.215 * math.cos(math.pi * k / 16), 0.0, 0.2 + 0.24 * math.sin(math.pi * k / 16)) for k in range(17)]
    p.sweep("Wicker", path, radius=0.013, segs=6, twist=math.pi * 10)

    def lemon(pp, m):
        def pointy(d):
            return 1.0 + 0.22 * abs(d.z) ** 6
        pp.sphere("Fruit", (0.032, 0.032, 0.042), segs=9, rings=7, m=m, deform=pointy)

    fruit_heap(p, 0.2, 0.15, 0.04, None, rng, lemon, 18)
    for k in range(4):
        a = rng.uniform(0, 2 * math.pi)
        x, y = 0.14 * math.cos(a), 0.14 * math.sin(a)
        leaf = [(0, 0, 0), (0.03, 0.012, 0.002), (0.07, 0.0, 0.0), (0.03, -0.012, 0.002)]
        p.add("Plant", leaf, [(0, 1, 2, 3), (3, 2, 1, 0)], M((x, y, 0.22), (rng.uniform(-20, 5), rng.uniform(-20, 20), math.degrees(a) + 180)))
    ob = p.finish()
    bake_ao(ob, dist=0.15, rays=16)
    return [ob]


def wine_cask():
    prep()
    p = Part("WineCask")
    H, rb, re = 1.15, 0.46, 0.39
    lift = 0.17
    # cask lying along X
    barrel_into(p, M((-H / 2, 0, lift + rb), (0, 90, 0)), H=H, rb=rb, re=re, staves=20)
    # cradle: two transverse timbers with chocks
    for x in (-0.34, 0.34):
        p.box("Wood", (x - 0.06, -0.48, 0), (x + 0.06, 0.48, 0.12), bevel=0.01)
        u = 2 * (x + H / 2) / H - 1
        rx = re + (rb - re) * (1 - u * u)
        for s in (-1, 1):
            # chock: a wedge block against the belly
            yc = s * rx * 0.62
            p.box("Wood", (x - 0.055, yc - 0.09, 0.1), (x + 0.055, yc + 0.09, 0.27), bevel=0.008,
                  m=None)
    # front tap and top bung
    p.cyl("Wood", 0.025, 0.12, 8, m=M((-H / 2 + 0.03, 0, lift + rb - 0.18), (0, -90, 0)))
    p.box("Wood", (-H / 2 - 0.1, -0.012, lift + rb - 0.24), (-H / 2 - 0.075, 0.012, lift + rb - 0.17), bevel=0.004)
    p.cyl("Wood", 0.035, 0.03, 8, m=M((0, 0, lift + 2 * rb - 0.012)))
    ob = p.finish()
    bake_ao(ob, dist=0.35, rays=16)
    return [ob]


def platform():
    prep()
    rng = random.Random(2)
    p = Part("StockPlatform")
    W, D = 2.0, 1.4
    for x in (-0.86, 0.0, 0.86):
        p.box("Wood", (x - 0.05, -D / 2 + 0.02, 0), (x + 0.05, D / 2 - 0.02, 0.08), bevel=0.008)
    nb = 9
    bw = (D - (nb - 1) * 0.012) / nb
    for k in range(nb):
        y = -D / 2 + bw / 2 + k * (bw + 0.012)
        p.box("Wood", (-W / 2 + rng.uniform(0, 0.02), y - bw / 2, 0.08), (W / 2 - rng.uniform(0, 0.02), y + bw / 2, 0.08 + 0.03),
              bevel=0.004, m=M((0, 0, rng.uniform(-0.002, 0.002)), (0, 0, rng.uniform(-0.3, 0.3))))
    ob = p.finish()
    bake_ao(ob, dist=0.2, rays=12)
    return [ob]


def kerb():
    prep()
    rng = random.Random(4)
    p = Part("StoreKerb")
    L, W, H = 2.0, 0.3, 0.22
    x = -L / 2
    while x < L / 2 - 1e-6:
        seg = min(rng.uniform(0.42, 0.68), L / 2 - x)
        if L / 2 - (x + seg) < 0.25:
            seg = L / 2 - x
        h = H + rng.uniform(-0.015, 0.012)
        p.box("Stone", (x + 0.004, -W / 2, 0), (x + seg - 0.004, W / 2, h), bevel=0.025,
              m=None)
        x += seg
    ob = p.finish()
    return [ob]


PIECES = [
    Piece("stone_block", stone_block, "One rough quarried stone block, about 1.1 x 0.7 x 0.55 m."),
    Piece("stone_stack", stone_stack, "Stack of cut stone blocks (0.6 x 0.36 x 0.3 m each) in courses."),
    Piece("rubble_heap", rubble_heap, "Heap of broken rubble stone on a mound; grows with fill."),
    Piece("log_pile", log_pile, "Log pile, 2.4 m logs with bark and sawn ends; stakes hold the fuller piles."),
    Piece("plank_stack", plank_stack, "Sawn planks drying on three bearers with stickers between layers."),
    Piece("crate", crate, "Slatted wooden crate 0.6 x 0.4 x 0.36 m; Open shares the body mesh with Closed."),
    Piece("crate_stack", crate_stack, "Closed crates stacked up to three high."),
    Piece("barrel", barrel, "Oak barrel 0.9 m tall: separate staves in slightly different shades, board heads set below the rim, four flat iron hoops, a bung."),
    Piece("barrel_group", barrel_group, "Group of barrels; every barrel is an instance of one shared mesh."),
    Piece("sack", sack, "Filled grain/flour sack lying down, tied at the neck."),
    Piece("sack_pile", sack_pile, "Pile of sacks, up to three layers."),
    Piece("olive_basket", olive_basket, "Wide wicker olive basket with side handles, heaped with olives."),
    Piece("lemon_basket", lemon_basket, "Wicker basket with an arched handle, filled with lemons and a few leaves."),
    Piece("wine_cask", wine_cask, "Large wine cask lying on a timber cradle with chocks, tap and bung."),
    Piece("stock_platform", platform, "Plain wooden stockpile platform 2.0 x 1.4 m, boards on three bearers."),
    Piece("store_kerb", kerb, "Low stone storage-yard kerb, 2.0 m section, square ends so it tiles."),
]


def main():
    render_dir = C.run_group("resources", PIECES)
    if render_dir:
        C.render_group_sheet(PIECES, os.path.join(render_dir, "resources.jpg"), row_width=9.0,
                             res=(1800, 1100), samples=32, per_sheet=14)


if __name__ == "__main__":
    main()
