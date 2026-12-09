"""Borgo prop kit, group E: goods from the game framework (branch `kit-goods`).

The things households need and workshops make that groups A to D did not cover: pottery,
roof tiles, charcoal, lime, clay, salt, firewood, linen, baskets of grapes and chestnuts,
bread, vegetables, and the two presses. See claude/game-framework.md for the list they
come from.

Run:  python3 tools/kit/props/goods.py [--render godot/screenshots/kit-goods] [--only name,name]
Writes godot/kit/props/goods/*.glb and godot/data/kit_goods.json (its own manifest, so this
branch never edits kit_props.json). Stockpiles have child nodes Fill0, Fill1, Fill2: show one.
Nothing here is placed in the Godot scene.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402  (imports bpy first)
from common import M, Part, Piece, Vector, bake_ao, node, instance  # noqa: E402
import resources as R  # noqa: E402  (basket, mound and crate helpers; nothing is run on import)

# own manifest; common.py is not edited
C.MANIFEST = os.path.join(C.GODOT, "data", "kit_goods.json")

# slots this group adds
C.COLOURS.update({
    "Charcoal": ((0.045, 0.045, 0.05), 0.7, {}),
    "Lime": ((0.90, 0.89, 0.85), 0.95, {}),
    "Clay": ((0.50, 0.36, 0.27), 0.7, {}),
    "Salt": ((0.93, 0.93, 0.92), 0.6, {}),
    "Glaze": ((0.30, 0.20, 0.08), 0.2, {}),
    "Oil": ((0.42, 0.40, 0.06), 0.1, {}),
    "Linen": ((0.80, 0.76, 0.66), 0.95, {}),
    "Bread": ((0.72, 0.50, 0.24), 0.8, {}),
    "Veg": ((0.62, 0.12, 0.08), 0.5, {}),
})
C.SLOT_NOTES.update({
    "Charcoal": "charcoal lumps and dust",
    "Lime": "slaked lime / quicklime, chalky white",
    "Clay": "raw dug clay",
    "Salt": "coarse sea salt",
    "Glaze": "dark glazed band and inside of oil jars",
    "Oil": "olive oil surface in an open jar",
    "Linen": "linen cloth (Cloth is sacking)",
    "Bread": "baked crust",
    "Veg": "second vegetable colour (tomatoes, onions); Plant is the green",
})

TAU = 2 * math.pi


def prep():
    C.set_preview_colour("Wood", R.WOOD_SAWN)


def disc(p, mat, r, z, segs=16, m=None, up=True):
    pts = [(r * math.cos(TAU * i / segs), r * math.sin(TAU * i / segs), z) for i in range(segs)]
    p.add(mat, pts, [tuple(range(segs)) if up else tuple(reversed(range(segs)))], m, False)


def vessel(p, mat, prof, wall=0.012, depth=0.12, segs=20, m=None, inner=None, floor=None):
    """A pot: outside from a profile [(r, z)] bottom to top, a rounded lip, and the inside
    going down `depth` from the lip to a floor disc. The inside follows the outside, one wall
    thickness in, so it never pokes through a narrow neck."""
    inner = inner or mat
    p.lathe(mat, prof, segs, m=m, cap_bottom=True)
    rt, zt = prof[-1]

    def r_out(z):
        for (ra, za), (rb, zb) in zip(prof, prof[1:]):
            if za <= z <= zb and zb > za:
                return ra + (rb - ra) * (z - za) / (zb - za)
        return rt

    zs = sorted({zt - depth} | {z for (_, z) in prof if zt - depth < z < zt - 0.012})
    ins = [(max(r_out(z) - wall, 0.004), z) for z in zs]
    ins += [(rt - wall, zt - 0.01), (rt - wall * 0.5, zt + 0.004), (rt, zt)]
    p.lathe(inner, list(reversed(ins)), segs, m=m)
    disc(p, floor or inner, ins[0][0], ins[0][1], segs, m)


def lumps(p, mat, R_, height, rng, n, lo=0.05, hi=0.11, long=1.0, foot=4):
    """Rough lumps scattered over a mound whose surface is height(x, y)."""
    for k in range(n):
        r = R_ * math.sqrt(rng.random()) * 0.95
        a = rng.uniform(0, TAU)
        x, y = r * math.cos(a), r * math.sin(a)
        s = rng.uniform(lo, hi)
        size = (s * rng.uniform(1.0, 1.6) * long, s * rng.uniform(0.7, 1.1), s * rng.uniform(0.5, 0.9))
        p.rbox(mat, size, rng, bevel=s * 0.15, jitter=s * 0.12, freq=5.0,
               m=M((x, y, height(x, y) - size[2] * 0.4), (rng.uniform(-30, 30), rng.uniform(-30, 30), rng.uniform(0, 360))))
    for k in range(foot):
        a = rng.uniform(0, TAU)
        r = R_ * rng.uniform(0.95, 1.2)
        s = rng.uniform(lo, hi) * 0.9
        p.rbox(mat, (s * 1.3 * long, s, s * 0.6), rng, bevel=s * 0.15, jitter=s * 0.12, freq=5.0,
               m=M((r * math.cos(a), r * math.sin(a), -0.01), (0, rng.uniform(-8, 8), rng.uniform(0, 360))))


# ---------------------------------------------------------------- pottery

AMPHORA = [(0.075, 0.0), (0.085, 0.02), (0.13, 0.12), (0.185, 0.26), (0.20, 0.36), (0.185, 0.46),
           (0.13, 0.55), (0.075, 0.60), (0.062, 0.66), (0.07, 0.71), (0.085, 0.725)]


def amphora_into(p, m=None):
    vessel(p, "Terracotta", AMPHORA, wall=0.014, depth=0.1, segs=20, m=m)
    for s in (-1, 1):
        path = [(s * 0.075, 0, 0.69), (s * 0.13, 0, 0.705), (s * 0.175, 0, 0.66), (s * 0.19, 0, 0.58), (s * 0.165, 0, 0.5)]
        p.sweep("Terracotta", path, radius=0.016, segs=6, m=m)


def amphora():
    prep()
    p = Part("Amphora")
    amphora_into(p)
    ob = p.finish()
    bake_ao(ob, dist=0.25, rays=16)
    return [ob]


def amphora_group():
    prep()
    p = Part("AmphoraSrc")
    amphora_into(p)
    src = p.finish(name="Amphora")
    bake_ao(src, dist=0.25, rays=16)
    plans = {
        "Fill0": [(0, 0, 0)],
        "Fill1": [(-0.22, -0.05, 0), (0.22, -0.06, 0), (0.0, 0.33, 0)],
        "Fill2": [(-0.44, -0.1, 0), (0.0, -0.12, 0), (0.44, -0.1, 0), (-0.22, 0.28, 0), (0.22, 0.28, 0), (0.66, 0.27, 0)],
    }
    roots, first = [], True
    for name, plan in plans.items():
        rng = random.Random(len(plan) + 3)
        root = node(name)
        for k, (x, y, z) in enumerate(plan):
            mtx = M((x + rng.uniform(-0.02, 0.02), y + rng.uniform(-0.02, 0.02), z), (0, 0, rng.uniform(0, 360)))
            if first:
                src.parent, src.matrix_basis, src.name, first = root, mtx, f"{name}_amphora{k}", False
            else:
                instance(src, f"{name}_amphora{k}", root, mtx)
        roots.append(root)
    return roots


ORCIO = [(0.19, 0.0), (0.21, 0.03), (0.31, 0.2), (0.38, 0.42), (0.385, 0.55), (0.34, 0.72), (0.25, 0.84),
         (0.215, 0.88), (0.23, 0.91), (0.245, 0.92)]


def oil_jar():
    """Orcio: the big-bellied jar olive oil was kept in. Closed (wooden lid) and Open."""
    prep()
    roots = []
    for name in ("Closed", "Open"):
        root = node(name)
        p = Part(name + "_jar")
        p.lathe("Terracotta", ORCIO[:6], 24, cap_bottom=True)
        p.lathe("Glaze", ORCIO[5:], 24)
        ins = [(0.305, 0.74), (0.232, 0.84), (0.2, 0.88), (0.215, 0.905), (0.232, 0.925), (0.245, 0.92)]
        p.lathe("Glaze", list(reversed(ins)), 24)
        disc(p, "Oil" if name == "Open" else "Glaze", 0.305, 0.74, 24)
        # two lug handles and a rope round the shoulder
        for s in (-1, 1):
            path = [(s * 0.3, -0.07, 0.78), (s * 0.36, -0.04, 0.8), (s * 0.375, 0.0, 0.8), (s * 0.36, 0.04, 0.8), (s * 0.3, 0.07, 0.78)]
            p.sweep("Terracotta", path, radius=0.02, segs=6)
        band = [(0.385 + 0.012 * math.cos(TAU * k / 8 - math.pi / 2) + 0.01, 0.5 + 0.012 * math.sin(TAU * k / 8 - math.pi / 2)) for k in range(9)]

        def strands(i, j, a, r):
            return r + 0.003 * math.sin(a * 40 + j)
        p.lathe("Rope", band, 80, rfn=strands)
        if name == "Closed":
            p.cyl("Wood", 0.27, 0.03, 20, m=M((0, 0, 0.922)))
            p.box("Wood", (-0.2, -0.03, 0.952), (0.2, 0.03, 0.985), bevel=0.006)
        ob = p.finish(parent=root, name=name + "_mesh")
        bake_ao(ob, dist=0.3, rays=16)
        roots.append(root)
    return roots


def flowerpot(p, m, r=0.1, h=0.17):
    prof = [(r * 0.62, 0.0), (r * 0.9, h * 0.8), (r * 1.02, h * 0.82), (r * 1.04, h)]
    vessel(p, "Terracotta", prof, wall=0.009, depth=h * 0.45, segs=14, m=m)


def bowl(p, m, r=0.14, h=0.07):
    prof = [(r * 0.4, 0.0), (r * 0.7, h * 0.25), (r * 0.95, h * 0.75), (r, h)]
    vessel(p, "Terracotta", prof, wall=0.008, depth=h * 0.7, segs=14, m=m, inner="Glaze")


def jug(p, m, s=1.0):
    prof = [(0.07 * s, 0.0), (0.11 * s, 0.1 * s), (0.115 * s, 0.17 * s), (0.07 * s, 0.26 * s), (0.06 * s, 0.3 * s), (0.075 * s, 0.33 * s)]
    vessel(p, "Terracotta", prof, wall=0.008, depth=0.07 * s, segs=14, m=m, inner="Glaze")
    path = [(0.07 * s, 0, 0.31 * s), (0.13 * s, 0, 0.3 * s), (0.15 * s, 0, 0.22 * s), (0.115 * s, 0, 0.15 * s)]
    p.sweep("Terracotta", path, radius=0.011 * s, segs=5, m=m)


def pot_stack():
    """Potter's stock: nested flowerpots, bowls and jugs."""
    prep()
    roots = []
    for name, stacks in (("Fill0", 1), ("Fill1", 3), ("Fill2", 6)):
        rng = random.Random(stacks * 7)
        root = node(name)
        p = Part(name + "_pots")
        cols = 3
        for k in range(stacks):
            x = (k % cols - (min(stacks, cols) - 1) / 2) * 0.3 + rng.uniform(-0.02, 0.02)
            y = (k // cols) * 0.32 + rng.uniform(-0.02, 0.02)
            r = rng.uniform(0.09, 0.115)
            for j in range(rng.randint(3, 6)):   # nested: each sits a little higher than the last
                flowerpot(p, M((x + rng.uniform(-0.004, 0.004), y, j * 0.045), (rng.uniform(-1.5, 1.5), 0, rng.uniform(0, 360))), r=r, h=r * 1.7)
        if stacks > 1:
            for j in range(4):
                bowl(p, M((-0.02, -0.33, j * 0.028), (0, 0, rng.uniform(0, 360))))
            jug(p, M((0.3, -0.31, 0), (0, 0, 200)))
        if stacks > 3:
            jug(p, M((-0.33, -0.33, 0), (0, 0, 20)), 1.25)
            for j in range(3):
                bowl(p, M((0.6, -0.3, j * 0.035), (0, 0, rng.uniform(0, 360))), r=0.18, h=0.09)
        ob = p.finish(parent=root, name=name + "_mesh")
        bake_ao(ob, dist=0.15, rays=16)
        roots.append(root)
    return roots


def tile_into(p, m, rng, L=0.45, r0=0.095, r1=0.075, t=0.012):
    """One coppo (curved clay roof tile) lying hump-up along X, wide end at -X."""
    n = 8
    rows_o, rows_i = [], []
    for (x, r) in ((-L / 2, r0), (L / 2, r1)):
        ro, ri = [], []
        for k in range(n + 1):
            a = math.pi * k / n
            ro.append((x, r * math.cos(a), r * math.sin(a)))
            ri.append((x, (r - t) * math.cos(a), (r - t) * math.sin(a) - 0.0))
        rows_o.append(ro)
        rows_i.append(ri)
    p.tone = rng.uniform(0.85, 1.12)
    p.grid("Terracotta", rows_o, m=m, flip=True)
    p.grid("Terracotta", rows_i, m=m, flip=False)
    # ends and the two long edges
    for e, flip in ((0, False), (1, True)):
        p.grid("Terracotta", [rows_o[e], rows_i[e]], m=m, smooth=False, flip=flip)
    for k, flip in ((0, True), (n, False)):
        p.grid("Terracotta", [[rows_o[0][k], rows_o[1][k]], [rows_i[0][k], rows_i[1][k]]], m=m, smooth=False, flip=flip)
    p.tone = None


def roof_tile_stack():
    """Coppi stacked nested in rows, as a potter or a builder would leave them."""
    prep()
    roots = []
    for name, rows_, high in (("Fill0", 1, 4), ("Fill1", 3, 8), ("Fill2", 5, 14)):
        rng = random.Random(rows_ * 17 + high)
        root = node(name)
        p = Part(name + "_tiles")
        for b in (-0.14, 0.14):   # two bearers
            p.box("Wood", (b - 0.03, -0.12, 0), (b + 0.03, (rows_ - 1) * 0.21 + 0.12, 0.04), bevel=0.005)
        for r in range(rows_):
            hh = high - rng.randint(0, 2) if r else high
            for j in range(hh):
                tile_into(p, M((rng.uniform(-0.008, 0.008), r * 0.21, 0.04 + j * 0.02), (0, 0, rng.uniform(-1.2, 1.2))), rng)
        ob = p.finish(parent=root, name=name + "_mesh")
        bake_ao(ob, dist=0.12, rays=14)
        roots.append(root)
    return roots


# ---------------------------------------------------------------- heaps

def heap(name, mat, sizes, lump_n, lo, hi, long=1.0, seed=0, extra=None):
    roots = []
    for fill, (R_, h, n) in zip(("Fill0", "Fill1", "Fill2"), zip(*sizes, lump_n)):
        rng = random.Random(seed + int(R_ * 100))
        root = node(fill)
        p = Part(f"{fill}_{name}")
        height = R.mound_part(p, R_, h, rng, mat=mat)
        lumps(p, mat, R_, height, rng, n, lo, hi, long, foot=3 + n // 12)
        if extra:
            extra(p, fill, R_, h, rng)
        ob = p.finish(parent=root, name=fill + "_mesh")
        bake_ao(ob, dist=0.35)
        roots.append(root)
    return roots


def charcoal_heap():
    prep()

    def sacks(p, fill, R_, h, rng):
        if fill != "Fill0":
            R.sack_into(p, M((R_ + 0.3, 0.1, 0.0), (0, 0, 80)), rng, L=0.7, R=0.2)
    return heap("charcoal", "Charcoal", ((0.45, 0.75, 1.05), (0.12, 0.32, 0.55)), (24, 64, 120), 0.07, 0.15, long=1.5, seed=3, extra=sacks)


def clay_heap():
    prep()

    def spade(p, fill, R_, h, rng):
        if fill == "Fill0":
            return
        m = M((R_ * 0.55, -R_ * 0.5, h * 0.35), (0, -18, 60))
        p.cyl("Wood", 0.017, 0.95, 8, m=m @ M((0, 0, 0.22)))
        p.box("Iron", (-0.09, -0.004, 0.0), (0.09, 0.004, 0.24), bevel=0.002, m=m)
    return heap("clay", "Clay", ((0.5, 0.8, 1.1), (0.15, 0.35, 0.55)), (8, 20, 36), 0.1, 0.2, seed=8, extra=spade)


def lime_bin():
    """Slaked lime kept in a low three-sided plank bin."""
    prep()
    roots = []
    W, D, H = 1.5, 1.1, 0.5
    for fill, h in (("Fill0", 0.1), ("Fill1", 0.3), ("Fill2", 0.52)):
        rng = random.Random(int(h * 100))
        root = node(fill)
        p = Part(fill + "_lime")
        for k in range(3):   # plank walls: back and two sides
            z0 = k * (H / 3) + 0.004
            p.tone = rng.uniform(0.88, 1.08)
            p.box("Wood", (-W / 2, D / 2 - 0.035, z0), (W / 2, D / 2, z0 + H / 3 - 0.008), bevel=0.004)
            for sx in (-1, 1):
                p.tone = rng.uniform(0.88, 1.08)
                x = sx * (W / 2 - 0.0175)
                p.box("Wood", (x - 0.0175, -D / 2, z0), (x + 0.0175, D / 2 - 0.035, z0 + H / 3 - 0.008), bevel=0.004)
        p.tone = None
        for sx in (-1, 1):
            for y in (-D / 2 + 0.04, D / 2 + 0.03):
                p.box("Wood", (sx * (W / 2 + 0.03) - 0.035, y - 0.035, 0), (sx * (W / 2 + 0.03) + 0.035, y + 0.035, H + 0.08), bevel=0.006)
        # the lime: a slumped mound filling the bin and spilling out of the open front
        rows = []
        nx, ny = 14, 12
        off = rng.uniform(0, 50)
        for i in range(nx + 1):
            row = []
            for j in range(ny + 1):
                u, v = i / nx, j / ny
                x = (-W / 2 + 0.036) + u * (W - 0.072)
                y = -D / 2 - 0.25 * (h / 0.5) + v * (D - 0.036 + 0.25 * (h / 0.5))
                edge = min(1.0, (v / 0.25)) ** 0.6           # falls away at the open front
                back = 0.75 + 0.25 * v
                z = h * edge * back * (0.85 + 0.15 * math.sin(math.pi * u)) + 0.025 * C.noise.noise(Vector((x * 3 + off, y * 3, 0)))
                row.append((x, y, max(z, 0.004)))
            rows.append(row)
        p.grid("Lime", rows, flip=False)
        ob = p.finish(parent=root, name=fill + "_mesh")
        bake_ao(ob, dist=0.3, rays=18)
        roots.append(root)
    return roots


def salt_tub():
    """A coopered half-barrel tub of coarse salt with a wooden scoop."""
    prep()
    roots = []
    r0, r1, H = 0.3, 0.34, 0.42
    for fill, z in (("Fill0", 0.08), ("Fill1", 0.24), ("Fill2", 0.38)):
        rng = random.Random(int(z * 100))
        root = node(fill)
        p = Part(fill + "_tub")
        staves = 16

        def gaps(i, j, a, r):
            return r - 0.004 * (abs(math.sin(a * staves / 2)) ** 12)
        p.lathe("Wood", [(r0, 0.0), (r1, H)], staves * 4, rfn=gaps, cap_bottom=True)
        p.lathe("Wood", [(r1 - 0.025, H), (r0 - 0.022, 0.03)], staves * 2)
        ring = [((r1 - 0.0125) * math.cos(-TAU * i / 32), (r1 - 0.0125) * math.sin(-TAU * i / 32), H) for i in range(32)]
        p.sweep("Wood", ring, profile=[(0.0125, 0), (0, 0.004), (-0.0125, 0), (0, -0.004)], closed=True, caps=False, up=(0, 0, 1))
        for hz in (0.07, 0.33):
            rr = r0 + (r1 - r0) * hz / H + 0.003
            p.lathe("Iron", [(rr, hz - 0.02), (rr + (r1 - r0) * 0.04 / H, hz + 0.02)], 32)
        # salt surface: a low dome with a rough top
        rin = r0 + (r1 - r0) * z / H - 0.024
        rows = []
        for i in range(24):
            a = TAU * i / 24
            row = []
            for j in range(6):
                t = 1 - j / 5
                r = rin * t
                zz = z + 0.05 * (1 - t * t) + 0.01 * C.noise.noise(Vector((r * math.cos(a) * 14, r * math.sin(a) * 14, z)))
                row.append((r * math.cos(a), r * math.sin(a), zz))
            rows.append(row)
        p.grid("Salt", rows, close_u=True)
        # scoop stuck in the salt
        m = M((0.08, -0.05, z + 0.03), (0, 50, 30))
        p.box("Wood", (-0.05, -0.04, 0), (0.05, 0.04, 0.012), bevel=0.003, m=m)
        p.cyl("Wood", 0.012, 0.16, 6, m=m @ M((0.05, 0, 0.006), (0, 90, 0)))
        ob = p.finish(parent=root, name=fill + "_mesh")
        bake_ao(ob, dist=0.2, rays=16)
        roots.append(root)
    return roots


# ---------------------------------------------------------------- fuel and cloth

def billet(p, m, rng, L=0.45):
    """A split piece of firewood: a wedge of a log along X, bark on the curved side."""
    r = rng.uniform(0.07, 0.11)
    ang = rng.uniform(1.2, 2.0)
    n = 4
    arc = [(r * math.cos(-ang / 2 + ang * k / n), r * math.sin(-ang / 2 + ang * k / n)) for k in range(n + 1)]
    L = L * rng.uniform(0.9, 1.08)
    x0, x1 = -L / 2, L / 2
    # centre the wedge roughly on its own middle so it stacks
    cy = r * 0.55
    def P(x, q):
        return (x, q[1], q[0] - cy)
    bark = [[P(x0, q) for q in arc], [P(x1, q) for q in arc]]
    p.grid("Bark", bark, m=m, flip=False)
    apex0, apex1 = (x0, 0, -cy), (x1, 0, -cy)
    p.tone = rng.uniform(0.85, 1.12)
    p.add("Wood", [apex0, apex1, P(x1, arc[0]), P(x0, arc[0])], [(0, 1, 2, 3)], m)
    p.add("Wood", [apex0, P(x0, arc[-1]), P(x1, arc[-1]), apex1], [(0, 1, 2, 3)], m)
    p.add("Wood", [apex0] + [P(x0, q) for q in arc], [tuple(range(n + 2))], m)
    p.add("Wood", [apex1] + [P(x1, q) for q in reversed(arc)], [tuple(range(n + 2))], m)
    p.tone = None


def firewood_stack():
    """Split firewood stacked between stakes; the household fuel."""
    prep()
    roots = []
    for fill, cols, layers in (("Fill0", 5, 2), ("Fill1", 9, 5), ("Fill2", 12, 9)):
        rng = random.Random(cols * 5 + layers)
        root = node(fill)
        p = Part(fill + "_firewood")
        pitch_y, pitch_z = 0.135, 0.105
        W = cols * pitch_y
        for b in (-0.14, 0.14):
            p.cyl("Bark", 0.035, W + 0.2, 7, m=M((b, -W / 2 - 0.1, 0.035), (-90, 0, 0)))
        for li in range(layers):
            for k in range(cols - (li % 2)):
                y = -W / 2 + pitch_y / 2 + k * pitch_y + (li % 2) * pitch_y / 2 + rng.uniform(-0.012, 0.012)
                z = 0.07 + 0.05 + li * pitch_z + rng.uniform(-0.008, 0.008)
                billet(p, M((rng.uniform(-0.025, 0.025), y, z), (rng.uniform(0, 360), rng.uniform(-2, 2), rng.uniform(-3, 3))), rng)
        top = 0.07 + layers * pitch_z + 0.18
        for sy in (-1, 1):
            for sx in (-0.12, 0.12):
                p.cyl("Bark", 0.03, top, 7, m=M((sx, sy * (W / 2 + 0.05), 0), (sy * 2.5, 0, 0)), r2=0.024)
        ob = p.finish(parent=root, name=fill + "_mesh")
        bake_ao(ob, dist=0.18, rays=16)
        roots.append(root)
    return roots


def bolt(p, m, rng, L=0.62, r=0.065):
    """A bolt of linen rolled on a flat board: an oval roll along X with a spiral end."""
    p.tone = rng.uniform(0.86, 1.1)
    n, segs = 3, 14
    rows = []
    for x in (-L / 2, L / 2):
        rows.append([(x, 1.5 * r * math.cos(TAU * k / segs), r * math.sin(TAU * k / segs) * (1 + 0.04 * math.sin(k * 2.1))) for k in range(segs)])
    # grid with close_u would close along X, so write the tube by hand
    verts = rows[0] + rows[1]
    faces = [(k, (k + 1) % segs, segs + (k + 1) % segs, segs + k) for k in range(segs)]
    p.add("Linen", verts, faces, m, True)
    for e, x in ((0, -L / 2), (1, L / 2)):
        ring = rows[e]
        # the end: concentric layers of cloth suggested by an inset step
        inner = [(x + (0.006 if e == 0 else -0.006), q[1] * 0.55, q[2] * 0.55) for q in ring]
        vs = ring + inner + [(x + (0.006 if e == 0 else -0.006), 0, 0)]
        f1 = [(k, (k + 1) % segs, segs + (k + 1) % segs, segs + k) for k in range(segs)]
        f2 = [(segs + k, segs + (k + 1) % segs, 2 * segs) for k in range(segs)]
        fs = f1 + f2
        p.add("Linen", vs, fs if e == 1 else [tuple(reversed(f)) for f in fs], m, False)
    # loose end of cloth lying over the roll
    p.box("Linen", (-L / 2 + 0.01, -1.5 * r - 0.004, -0.004), (L / 2 - 0.01, -1.5 * r + 0.05, 0.004), m=m)
    p.tone = None


def linen_bolts():
    prep()
    roots = []
    plans = {"Fill0": [2], "Fill1": [3, 2], "Fill2": [4, 3, 2, 1]}
    for fill, layers in plans.items():
        rng = random.Random(len(layers) * 11)
        root = node(fill)
        p = Part(fill + "_linen")
        w = layers[0] * 0.21 + 0.1
        p.box("Wood", (-0.36, -w / 2, 0), (0.36, w / 2, 0.03), bevel=0.005)
        for b in (-0.25, 0.25):
            p.box("Wood", (b - 0.03, -w / 2 + 0.02, -0.05), (b + 0.03, w / 2 - 0.02, 0), bevel=0.005)
        for li, cnt in enumerate(layers):
            for k in range(cnt):
                y = (k - (cnt - 1) / 2) * 0.205 + rng.uniform(-0.01, 0.01)
                bolt(p, M((rng.uniform(-0.03, 0.03), y, 0.03 + 0.066 + li * 0.118), (0, 0, rng.uniform(-3, 3))), rng)
        p.drop_to_ground()
        ob = p.finish(parent=root, name=fill + "_mesh")
        bake_ao(ob, dist=0.15, rays=16)
        roots.append(root)
    return roots


# ---------------------------------------------------------------- food

def grape_basket():
    prep()
    C.set_preview_colour("Fruit", (0.16, 0.07, 0.20))
    rng = random.Random(21)
    p = Part("GrapeBasket")
    R.wicker_basket(p, 0.2, 0.27, 0.3)
    for s in (-1, 1):
        path = [(s * (0.25 + 0.05 * math.sin(math.pi * k / 8)), 0.07 * math.cos(math.pi * k / 8), 0.26 + 0.05 * math.sin(math.pi * k / 8)) for k in range(9)]
        p.sweep("Wicker", path, radius=0.011, segs=5)

    def bunch(pp, m):
        for k in range(9):
            t = k / 8
            a = k * 2.4
            rr = 0.03 * (1 - t) + 0.006
            pp.sphere("Fruit", 0.014, segs=6, rings=4, m=m @ M((rr * math.cos(a), rr * math.sin(a), -0.07 * t + 0.02)))
        pp.cyl("Wood", 0.003, 0.03, 4, m=m @ M((0, 0, 0.025)))

    R.fruit_heap(p, 0.24, 0.26, 0.06, None, rng, bunch, 16)
    for k in range(5):   # a few vine leaves
        a = rng.uniform(0, TAU)
        x, y = 0.17 * math.cos(a), 0.17 * math.sin(a)
        leaf = [(0, 0, 0), (0.03, 0.035, 0.004), (0.075, 0.02, 0.0), (0.09, 0.0, -0.004), (0.075, -0.02, 0.0), (0.03, -0.035, 0.004)]
        p.add("Plant", leaf, [(0, 1, 2, 3, 4, 5), (5, 4, 3, 2, 1, 0)], M((x, y, 0.33), (rng.uniform(-25, 5), rng.uniform(-20, 20), math.degrees(a) + 180)))
    ob = p.finish()
    bake_ao(ob, dist=0.15, rays=16)
    return [ob]


def chestnut_basket():
    prep()
    C.set_preview_colour("Fruit", (0.30, 0.13, 0.06))
    rng = random.Random(22)
    p = Part("ChestnutBasket")
    R.wicker_basket(p, 0.17, 0.24, 0.2)
    path = [(0.235 * math.cos(math.pi * k / 16), 0.0, 0.2 + 0.24 * math.sin(math.pi * k / 16)) for k in range(17)]
    p.sweep("Wicker", path, radius=0.013, segs=6, twist=math.pi * 10)

    def nut(pp, m):
        def flat(d):
            return 1.0 + 0.3 * max(d.z, 0) ** 5
        pp.sphere("Fruit", (0.018, 0.014, 0.014), segs=7, rings=5, m=m, deform=flat)

    R.fruit_heap(p, 0.22, 0.16, 0.05, None, rng, nut, 70)
    ob = p.finish()
    bake_ao(ob, dist=0.15, rays=16)
    return [ob]


def bread_board():
    """Baker's board: rounds of focaccia and a few loaves."""
    prep()
    roots = []
    for fill, n_round, n_loaf in (("Fill0", 1, 1), ("Fill1", 2, 3), ("Fill2", 3, 6)):
        rng = random.Random(n_loaf * 3)
        root = node(fill)
        p = Part(fill + "_bread")
        p.box("Wood", (-0.5, -0.22, 0), (0.5, 0.22, 0.025), bevel=0.006)
        p.box("Wood", (0.5, -0.04, 0.0), (0.66, 0.04, 0.025), bevel=0.006)
        for k in range(n_round):
            x = -0.34 + k * 0.33
            prof = [(0.0, 0.0), (0.13, 0.0), (0.15, 0.012), (0.145, 0.03), (0.1, 0.04), (0.0, 0.042)]

            def dimple(i, j, a, r, x=x):
                return r * (1 + 0.03 * math.sin(a * 5 + x * 9))
            p.tone = rng.uniform(0.9, 1.1)
            p.lathe("Bread", prof, 18, m=M((x, rng.uniform(-0.03, 0.03), 0.025)), rfn=dimple)
        for k in range(n_loaf):
            col, lay = k % 3, k // 3
            x = -0.3 + col * 0.3 + (0.15 if lay else 0) - (0.34 if n_round > 2 and not lay else 0) * 0
            p.tone = rng.uniform(0.85, 1.08)
            p.sphere("Bread", (0.12, 0.065, 0.05), segs=10, rings=6,
                     m=M((x, 0.0 if lay else rng.uniform(-0.02, 0.02), 0.025 + 0.085 + (0.06 if lay else 0.0) + (0.0 if n_round == 0 else 0.0)),
                         (0, 0, rng.uniform(70, 110))))
        p.tone = None
        ob = p.finish(parent=root, name=fill + "_mesh")
        bake_ao(ob, dist=0.12, rays=16)
        roots.append(root)
    return roots


def vegetable_crate():
    """A market crate of orto vegetables: cabbages, tomatoes and onions."""
    prep()
    rng = random.Random(31)
    p = Part("VegCrate")
    R.crate_body(p, None, rng)
    w, d, h = R.CRATE
    # a bed so the crate reads as full
    p.box("Plant", (-w / 2 + 0.03, -d / 2 + 0.03, h * 0.55), (w / 2 - 0.03, d / 2 - 0.03, h * 0.6))
    for (x, y) in ((-0.17, 0.07), (-0.16, -0.09)):
        def crinkle(dv, x=x):
            return 1.0 + 0.05 * math.sin(dv.x * 9 + x) * math.sin(dv.y * 8) + 0.04 * max(dv.z, 0)
        p.sphere("Plant", (0.095, 0.095, 0.085), segs=10, rings=7, m=M((x, y, h * 0.6 + 0.07), (rng.uniform(-15, 15), 0, rng.uniform(0, 360))), deform=crinkle)
    for k in range(14):
        x = rng.uniform(-0.04, 0.26)
        y = rng.uniform(-0.15, 0.15)
        p.sphere("Veg", (0.034, 0.034, 0.028), segs=8, rings=5, m=M((x, y, h * 0.6 + 0.028 + rng.uniform(0, 0.035)), (rng.uniform(-20, 20), rng.uniform(-20, 20), 0)))
    ob = p.finish()
    bake_ao(ob, dist=0.15, rays=16)
    return [ob]


# ---------------------------------------------------------------- presses

def wine_press():
    """Torchio: a basket press. Stone tray with a spout, a slatted oak cage with iron hoops,
    an iron screw, a pressing head and a turning bar."""
    prep()
    rng = random.Random(41)
    p = Part("WinePress")
    # four short legs and the tray
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.box("Wood", (sx * 0.5 - 0.06, sy * 0.5 - 0.06, 0), (sx * 0.5 + 0.06, sy * 0.5 + 0.06, 0.34), bevel=0.01)
    p.box("Stone", (-0.68, -0.68, 0.34), (0.68, 0.68, 0.5), bevel=0.02, segments=2)
    # rim of the tray: four low kerbs, front one has a gap for the spout
    for (lo, hi) in (((-0.68, 0.6, 0.5), (0.68, 0.68, 0.56)), ((-0.68, -0.6, 0.5), (-0.6, 0.6, 0.56)), ((0.6, -0.6, 0.5), (0.68, 0.6, 0.56)),
                     ((-0.68, -0.68, 0.5), (-0.07, -0.6, 0.56)), ((0.07, -0.68, 0.5), (0.68, -0.6, 0.56))):
        p.box("Stone", lo, hi, bevel=0.012)
    p.box("Stone", (-0.07, -0.86, 0.44), (0.07, -0.66, 0.5), bevel=0.01)          # spout lip
    # a tub under the spout
    p.lathe("Wood", [(0.2, 0.0), (0.23, 0.26)], 20, m=M((0, -1.0, 0)), cap_bottom=True)
    p.lathe("Wood", [(0.23, 0.26), (0.21, 0.26), (0.185, 0.03)], 20, m=M((0, -1.0, 0)))
    disc(p, "Wood", 0.185, 0.03, 20, M((0, -1.0, 0)))
    for hz in (0.06, 0.21):
        p.lathe("Iron", [(0.205 + hz * 0.115, hz - 0.012), (0.208 + hz * 0.115, hz + 0.012)], 20, m=M((0, -1.0, 0)))
    # the cage: vertical staves with gaps
    n, rc, z0, hc = 26, 0.44, 0.5, 0.72
    for k in range(n):
        a = TAU * k / n
        p.tone = rng.uniform(0.85, 1.1)
        p.box("Wood", (-0.04, -0.016, 0), (0.04, 0.016, hc), bevel=0.004,
              m=M((rc * math.cos(a), rc * math.sin(a), z0), (0, 0, math.degrees(a) + 90)))
    p.tone = None
    for hz in (0.12, 0.38, 0.62):
        p.lathe("Iron", [(rc + 0.017, z0 + hz - 0.025), (rc + 0.017, z0 + hz + 0.025)], 40)
        p.lathe("Iron", [(rc + 0.022, z0 + hz + 0.025), (rc + 0.022, z0 + hz - 0.025)][::-1], 40)
    # pressing head: boards inside the cage, cross blocks on top
    p.cyl("Wood", rc - 0.03, 0.05, 28, m=M((0, 0, z0 + 0.52)))
    p.box("Wood", (-0.36, -0.07, z0 + 0.57), (0.36, 0.07, z0 + 0.67), bevel=0.01)
    p.box("Wood", (-0.07, -0.3, z0 + 0.67), (0.07, 0.3, z0 + 0.76), bevel=0.01)
    # screw: iron shaft with a thread, nut and turning bar
    top = 1.95
    p.cyl("Iron", 0.035, top - z0, 10, m=M((0, 0, z0)))
    turns, steps = 14, 14 * 10
    thread = [(0.045 * math.cos(TAU * turns * s / steps), 0.045 * math.sin(TAU * turns * s / steps), z0 + 0.8 + (top - z0 - 0.9) * s / steps) for s in range(steps + 1)]
    p.sweep("Iron", thread, radius=0.012, segs=4, up=(0, 0, 1))
    p.cyl("Iron", 0.085, 0.1, 6, m=M((0, 0, z0 + 0.78)), smooth=False)
    p.cyl("Iron", 0.02, 1.5, 8, m=M((-0.75, 0, z0 + 0.83), (0, 90, 0)))
    for sx in (-0.75, 0.75):
        p.sphere("Iron", 0.035, segs=8, rings=5, m=M((sx, 0, z0 + 0.83)))
    ob = p.finish()
    bake_ao(ob, dist=0.4, rays=18)
    return [ob]


def olive_mill():
    """Frantoio: a round stone basin, an upright post, and a stone wheel on a beam that is
    pushed round to crush the olives."""
    prep()
    C.set_preview_colour("Fruit", (0.12, 0.12, 0.05))
    rng = random.Random(43)
    p = Part("OliveMill")
    Rb = 1.0
    # basin: outer wall, rim, inner wall, floor
    prof = [(Rb, 0.0), (Rb + 0.01, 0.52), (Rb - 0.03, 0.56), (Rb - 0.17, 0.56), (Rb - 0.2, 0.52), (Rb - 0.26, 0.36)]

    def rough(i, j, a, r):
        return r + 0.012 * C.noise.noise(Vector((math.cos(a) * 3, math.sin(a) * 3, j * 0.7)))
    p.lathe("Stone", prof, 36, rfn=rough)
    disc(p, "Fruit", Rb - 0.25, 0.37, 36)                       # crushed olive paste on the floor
    # raised centre the post stands on
    p.lathe("Stone", [(0.3, 0.37), (0.27, 0.5), (0.2, 0.52)], 20, cap_top=True)
    p.cyl("Wood", 0.085, 1.25, 10, m=M((0, 0, 0.52)))
    p.lathe("Iron", [(0.09, 1.05), (0.09, 1.11)], 12)
    # the wheel: a thick stone disc on edge, standing on the basin floor
    rw, tw = 0.5, 0.26
    wm = M((0.5, 0, 0.37 + rw), (0, 90, 0))
    wprof = [(0.09, -tw / 2), (rw - 0.03, -tw / 2), (rw, -tw / 2 + 0.03), (rw, tw / 2 - 0.03), (rw - 0.03, tw / 2), (0.09, tw / 2)]
    p.lathe("Stone", wprof, 28, m=wm, rfn=rough)
    p.lathe("Stone", [(0.09, tw / 2), (0.09, -tw / 2)], 12, m=wm)
    # beam through the wheel, from the post out past the basin, with a push handle
    p.box("Wood", (-0.05, -0.055, 0.37 + rw - 0.055), (1.75, 0.055, 0.37 + rw + 0.055), bevel=0.01)
    p.cyl("Wood", 0.025, 0.5, 8, m=M((1.68, 0, 0.37 + rw - 0.25)))
    p.box("Iron", (0.66, -0.07, 0.37 + rw - 0.07), (0.7, 0.07, 0.37 + rw + 0.07), bevel=0.004)   # collar holding the wheel
    # a wooden shovel leaning on the rim, and a stack of pressing mats (fiscoli)
    for j in range(6):
        p.tone = rng.uniform(0.9, 1.08)
        p.cyl("Rope", 0.3, 0.035, 20, m=M((0.2 + rng.uniform(-0.015, 0.015), -1.5 + rng.uniform(-0.015, 0.015), j * 0.036)))
    p.tone = None
    ob = p.finish()
    bake_ao(ob, dist=0.45, rays=18)
    return [ob]


PIECES = [
    Piece("amphora", amphora, "Two-handled terracotta amphora, 0.73 m, flat foot so it stands."),
    Piece("amphora_group", amphora_group, "Group of amphorae; every one is an instance of one shared mesh."),
    Piece("oil_jar", oil_jar, "Orcio: big-bellied olive oil jar 0.92 m, glazed shoulder, rope band. Closed has a wooden lid; Open shows the oil."),
    Piece("pot_stack", pot_stack, "Potter's stock: nested flowerpots, bowls and jugs."),
    Piece("roof_tile_stack", roof_tile_stack, "Curved clay roof tiles (coppi) nested in rows on two bearers."),
    Piece("charcoal_heap", charcoal_heap, "Heap of charcoal; a sack beside the larger heaps."),
    Piece("clay_heap", clay_heap, "Heap of dug clay in lumps; a spade stuck in the larger heaps."),
    Piece("lime_bin", lime_bin, "Slaked lime in a three-sided plank bin 1.5 x 1.1 m, spilling out of the open front."),
    Piece("salt_tub", salt_tub, "Coopered tub of coarse salt, 0.68 m across, with a wooden scoop."),
    Piece("firewood_stack", firewood_stack, "Split firewood stacked on two rails between stakes."),
    Piece("linen_bolts", linen_bolts, "Bolts of linen on a low board."),
    Piece("grape_basket", grape_basket, "Wicker basket of dark grapes with vine leaves."),
    Piece("chestnut_basket", chestnut_basket, "Wicker basket with an arched handle, heaped with chestnuts."),
    Piece("bread_board", bread_board, "Baker's board with rounds of focaccia and loaves."),
    Piece("vegetable_crate", vegetable_crate, "Market crate of cabbages, tomatoes and onions."),
    Piece("wine_press", wine_press, "Torchio (basket wine press) on a stone tray with a spout and tub, about 1.95 m tall."),
    Piece("olive_mill", olive_mill, "Frantoio: stone basin 2 m across with an edge-runner wheel on a push beam, and a stack of pressing mats."),
]


def main():
    render_dir = C.run_group("goods", PIECES)
    # the shared manifest text names the other branch: say what this file is
    with open(C.MANIFEST) as f:
        data = json.load(f)
    data["about"] = ("Borgo goods props (branch kit-goods). Made by tools/kit/props/goods.py in Blender. "
                     "Same conventions as kit_props.json: metres, pivot bottom-centre on the ground, pieces "
                     "face +Z in Godot, material names are slots the game recolours, 'AO' is baked ambient "
                     "occlusion in COLOR_0, variants and fill levels are child nodes (show one).")
    with open(C.MANIFEST, "w") as f:
        json.dump(data, f, indent=1)
    if render_dir:
        C.render_group_sheet(PIECES, os.path.join(render_dir, "goods.jpg"), row_width=9.0,
                             res=(1800, 1100), samples=32, per_sheet=12)


if __name__ == "__main__":
    main()
