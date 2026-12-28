"""Borgo prop kit, group F: pot plants, window boxes and balcony flowers.

Run:  python3 tools/kit/props/plants.py [--render godot/screenshots/kit-plants] [--only name,name]
Writes godot/kit/props/plants/*.glb and godot/data/kit_plants.json (its own manifest, so
kit_props.json is not touched). Same conventions as the other prop groups: metres, front faces
-Y in Blender (+Z in Godot), material names are recolourable slots, AO baked into the vertex
colour "AO", variants are child nodes (show one).

Two kinds of piece:
- loose pots (pivot bottom-centre on the ground; clusters and wall pieces: pivot on the wall
  face, pots in front of it);
- kit-fit pieces, whose pivot is the pivot of the kit piece they dress (window sill centre,
  balcony bay origin, door centre). Sizes are in the manifest under "placing".

Leaves and petals are small single faces (the materials are double-sided). Their "AO" colour
also carries a light-to-dark gradient from the outside of each plant to its middle, which is
what makes a clump read as a mass of foliage without a texture.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402
from common import M, Part, Piece, Vector, Matrix, bake_ao, node  # noqa: E402

C.MANIFEST = os.path.join(C.GODOT, "data", "kit_plants.json")

NEW_SLOTS = {
    "PlantDark": ((0.12, 0.25, 0.10), 0.85, {}, "leaves deep inside a plant, bay, ivy, lemon"),
    "PlantLight": ((0.38, 0.55, 0.20), 0.8, {}, "young / sunlit leaves, basil"),
    "PlantGrey": ((0.45, 0.54, 0.44), 0.8, {}, "grey-green leaves: lavender, rosemary, agave, succulents"),
    "FlowerPink": ((0.88, 0.22, 0.56), 0.6, {}, "magenta-pink flowers (petunia, geranium)"),
    "FlowerRed": ((0.82, 0.10, 0.09), 0.6, {}, "red geraniums"),
    "FlowerPurple": ((0.55, 0.36, 0.80), 0.6, {}, "lilac / purple flowers, lavender"),
    "FlowerWhite": ((0.96, 0.95, 0.90), 0.6, {}, "white flowers (marguerites)"),
    "FlowerYellow": ((0.96, 0.76, 0.10), 0.6, {}, "yellow flowers and daisy centres"),
    "TerracottaAged": ((0.76, 0.55, 0.43), 0.9, {}, "old, lime-bloomed terracotta"),
    "PotBlue": ((0.15, 0.34, 0.62), 0.3, {}, "glazed / painted pot, blue"),
    "PotGreen": ((0.18, 0.46, 0.38), 0.3, {}, "glazed / painted pot, sea green"),
    "PotYellow": ((0.90, 0.68, 0.18), 0.3, {}, "glazed / painted pot, ochre yellow"),
    "PotWhite": ((0.92, 0.90, 0.82), 0.3, {}, "glazed / painted pot, cream white (also rims and bands)"),
}
for _k, (_c, _r, _e, _n) in NEW_SLOTS.items():
    C.COLOURS.setdefault(_k, (_c, _r, _e))
    C.SLOT_NOTES.setdefault(_k, _n)

GREENS = ("PlantDark", "Plant", "PlantLight")
TAU = 2 * math.pi

# kit sizes these pieces are fitted to (tools/kit/parts.py, godot/data/kit.json)
SILL_OW = {"760": 0.38, "1000": 0.50}        # window opening half-widths
BALC = {"1720": 0.86, "2200": 1.10}          # balcony slab half-widths
BALC_DEPTH, BALC_FLOOR, RAIL_H = 0.82, 0.05, 1.0
STEP_H, STEP_D = 0.16, 0.33


def prep():
    C.set_preview_colour("Plant", (0.22, 0.40, 0.15))
    C.set_preview_colour("Terracotta", (0.72, 0.38, 0.24))
    C.set_preview_colour("Fruit", (0.95, 0.80, 0.12))
    C.set_preview_colour("Soil", (0.16, 0.11, 0.08))


def T(x=0.0, y=0.0, z=0.0):
    return Matrix.Translation(Vector((x, y, z)))


def frame(pos, nrm, hint):
    """Matrix with local +Z along nrm and local +Y as close to hint as it can be."""
    z = Vector(nrm).normalized()
    y = Vector(hint)
    y = y - z * y.dot(z)
    if y.length < 1e-5:
        y = z.orthogonal()
    y.normalize()
    x = y.cross(z)
    return Matrix(((x.x, y.x, z.x, pos[0]), (x.y, y.y, z.y, pos[1]), (x.z, y.z, z.z, pos[2]), (0, 0, 0, 1)))


def jit(rng, k):
    return Vector((rng.uniform(-k, k), rng.uniform(-k, k), rng.uniform(-k, k)))


# ---------------------------------------------------------------- leaves and flowers
# local space: base at the origin, length along +Y, upper side +Z

def leaf_round(p, mat, mt, s):
    vs = [(0, 0, 0)]
    for q in range(7):
        a = -0.5 + (math.pi + 1.0) * q / 6
        vs.append((s * math.cos(a), s * math.sin(a) + s * 0.75, 0.3 * s * (1 - math.cos(2 * a)) * 0.5))
    p.add(mat, vs, [(0, q, q + 1) for q in range(1, 7)], mt)


def leaf_point(p, mat, mt, s, w=0.5, fold=0.3, droop=0.15):
    hw = s * w * 0.5
    vs = [(0, 0, 0), (hw, 0.42 * s, fold * hw), (0, s, -droop * s), (-hw, 0.42 * s, fold * hw)]
    p.add(mat, vs, [(0, 1, 2), (0, 2, 3)], mt)


def leaf_needle(p, mat, mt, s):
    leaf_point(p, mat, mt, s, w=0.085, fold=0.5, droop=0.0)


def rosette(p, mat, mt, r, n=5, rng=None):
    d = math.pi / n * 0.92
    vs = [(0, 0, -0.15 * r)]
    fs = []
    for k in range(n):
        a = TAU * k / n
        z = rng.uniform(0, 0.18) * r if rng else 0.0
        vs += [(r * math.cos(a - d), r * math.sin(a - d), z), (r * math.cos(a + d), r * math.sin(a + d), z)]
        fs.append((0, 2 * k + 1, 2 * k + 2))
    p.add(mat, vs, fs, mt)


def daisy(p, mat, mt, r, rng=None):
    n = 7
    d = math.pi / n * 0.62
    vs, fs = [(0, 0, 0)], []
    for k in range(n):
        a = TAU * k / n
        vs += [(r * math.cos(a - d), r * math.sin(a - d), 0.1 * r), (r * math.cos(a + d), r * math.sin(a + d), 0.1 * r)]
        fs.append((0, 2 * k + 1, 2 * k + 2))
    p.add(mat, vs, fs, mt)
    c = [(0, 0, 0.14 * r)] + [(0.34 * r * math.cos(TAU * k / 5), 0.34 * r * math.sin(TAU * k / 5), 0.06 * r) for k in range(5)]
    p.add("FlowerYellow", c, [(0, k + 1, (k + 1) % 5 + 1) for k in range(5)], mt)


def spike(p, mat, mt, length, w):
    vs = [(0, 0, 0), (w, 0, 0.35 * length), (0, w, 0.35 * length), (-w, 0, 0.35 * length), (0, -w, 0.35 * length), (0, 0, length)]
    p.add(mat, vs, [(0, 2, 1), (0, 3, 2), (0, 4, 3), (0, 1, 4), (5, 1, 2), (5, 2, 3), (5, 3, 4), (5, 4, 1)], mt)


def blade(p, mat, mt, length, w, rise=0.7, droop=0.5, stations=5):
    """Fleshy leaf (agave, aloe): V-shaped in section, tapering, arching up then out."""
    vs, fs = [], []
    for i in range(stations):
        t = i / (stations - 1)
        y = length * t * (1 - 0.25 * rise)
        z = length * (rise * t - droop * t * t)
        wt = max(0.0015, w * (1 - t) ** 0.7 * (0.65 + 0.35 * min(1.0, t * 4)))
        vs += [(-wt, y, z + 0.4 * wt), (0, y, z), (wt, y, z + 0.4 * wt)]
        if i:
            a, b = 3 * (i - 1), 3 * i
            fs += [(a, a + 1, b + 1, b), (a + 1, a + 2, b + 2, b + 1)]
    p.add(mat, vs, fs, mt, smooth=True)


def clump(p, rng, m, rx, ry, h, n, leaf, size, greens=GREENS, below=0.12, upright=0.0, tmin=0.4, dark=0.58, fill=0):
    """A mass of leaves filling a dome (below > 0 lets it hang past its base; below = 1 is a
    full ball). Leaves face outward; the middle is darker than the outside. fill: extra leaves
    lying low across the middle, so no soil shows from above."""
    for _ in range(fill):
        a = rng.uniform(0, TAU)
        rr = rng.random() ** 0.5 * 0.85
        pos = Vector((math.cos(a) * rr * rx, math.sin(a) * rr * ry, h * rng.uniform(0.15, 0.6) * (1 - rr * rr)))
        p.tone = dark * rng.uniform(0.95, 1.25)
        leaf(p, greens[0] if rng.random() < 0.6 else greens[1], m @ frame(pos, Vector((0, 0, 1)) + jit(rng, 0.45), jit(rng, 1.0)), size * rng.uniform(0.9, 1.3))
    for _ in range(n):
        z = rng.uniform(-below, 1.0)
        a = rng.uniform(0, TAU)
        rr = math.sqrt(max(0.0, 1 - z * z))
        d = Vector((rr * math.cos(a), rr * math.sin(a), z))
        u = rng.random() ** 0.5
        t = tmin + (1 - tmin) * u
        pos = Vector((d.x * rx * t, d.y * ry * t, d.z * h * t))
        nrm = d + jit(rng, 0.45) + Vector((0, 0, 0.25 + upright * 0.3))
        if upright:
            nrm = Vector((d.x, d.y, 0.15)) + jit(rng, 0.4)
        hint = Vector((d.x, d.y, -0.45 + 1.9 * upright)) + jit(rng, 0.5)
        mat = greens[0] if u < 0.45 else rng.choice(greens[1:])
        p.tone = (dark + (1 - dark) * u) * rng.uniform(0.88, 1.0)
        leaf(p, mat, m @ frame(pos, nrm, hint), size * rng.uniform(0.75, 1.25))
    p.tone = None


def blooms(p, rng, m, rx, ry, h, n, mats, r, zmin=0.05, lift=1.06, kind=rosette, side=None):
    """Flowers sitting on the outside of a clump. side: optional 2D direction they favour."""
    if isinstance(mats, str):
        mats = (mats,)
    k = 0
    while k < n:
        z = rng.uniform(zmin, 1.0)
        a = rng.uniform(0, TAU)
        rr = math.sqrt(max(0.0, 1 - z * z))
        d = Vector((rr * math.cos(a), rr * math.sin(a), z))
        if side is not None and d.x * side[0] + d.y * side[1] < -0.2:
            continue
        k += 1
        pos = Vector((d.x * rx, d.y * ry, d.z * h)) * (lift + rng.uniform(-0.03, 0.05))
        p.tone = rng.uniform(0.86, 1.0)
        kind(p, rng.choice(mats), m @ frame(pos, d + jit(rng, 0.3), jit(rng, 1.0)), r * rng.uniform(0.8, 1.2), rng=rng)
    p.tone = None


def umbels(p, rng, m, rx, ry, h, n, mat, r=0.03):
    """Geranium heads: a ball of little florets on a stalk above the leaves."""
    for _ in range(n):
        a = rng.uniform(0, TAU)
        z = rng.uniform(0.45, 1.0)
        rr = math.sqrt(1 - z * z)
        d = Vector((rr * math.cos(a), rr * math.sin(a), z))
        base = Vector((d.x * rx, d.y * ry, d.z * h)) * 0.75
        top = Vector((d.x * rx, d.y * ry, d.z * h)) * rng.uniform(1.12, 1.32) + Vector((0, 0, 0.02))
        p.tone = 0.9
        p.sweep("Plant", [base, top], radius=0.004, segs=3, m=m, caps=False)
        up = (top - base).normalized()
        side = up.orthogonal().normalized()
        p.tone = rng.uniform(0.88, 1.0)
        rosette(p, mat, m @ frame(top + up * r, up, side), r * 0.85, 5, rng)
        for q in range(5):
            ang = TAU * q / 5 + rng.uniform(-0.3, 0.3)
            dd = (up * 0.45 + (side * math.cos(ang) + up.cross(side) * math.sin(ang))).normalized()
            p.tone = rng.uniform(0.8, 1.0)
            rosette(p, mat, m @ frame(top + dd * r, dd, up), r * 0.8, 5, rng)
    p.tone = None


def trail(p, rng, m, start, out, length, leaf=leaf_point, size=0.05, greens=GREENS, flowers=None, fr=0.03,
          fchance=0.6, floor=None, wall_y=None, stiff=0.28):
    """A hanging strand: grows out over the rim, then falls. floor: lowest local z allowed;
    wall_y: local y it may not pass behind (things on walls)."""
    pos = Vector(start)
    o = Vector((out[0], out[1], 0)).normalized()
    v = o * stiff + Vector((0, 0, 0.25))
    pts = [pos.copy()]
    steps = max(2, int(length / 0.045))
    for i in range(steps):
        v.z -= 0.3
        v += jit(rng, 0.1)
        v.x *= 0.82
        v.y *= 0.82
        pos = pos + v.normalized() * 0.045
        if floor is not None and pos.z < floor:
            pos.z = floor
            v.z = 0
        if wall_y is not None and pos.y > wall_y:
            pos.y = wall_y
        pts.append(pos.copy())
        u = i / steps
        for _ in range(3):
            nrm = o + jit(rng, 0.7) + Vector((0, 0, 0.3))
            p.tone = rng.uniform(0.72, 1.0)
            leaf(p, rng.choice(greens[1:]) if rng.random() > 0.3 else greens[0],
                 m @ frame(pos + jit(rng, 0.02), nrm, Vector((o.x, o.y, -1.2)) + jit(rng, 0.6)), size * (1.25 - 0.35 * u) * rng.uniform(0.8, 1.2))
        if flowers and rng.random() < fchance:
            p.tone = rng.uniform(0.86, 1.0)
            rosette(p, rng.choice(flowers) if not isinstance(flowers, str) else flowers,
                    m @ frame(pos + o * 0.02 + jit(rng, 0.015), o + jit(rng, 0.5) + Vector((0, 0, 0.35)), jit(rng, 1)), fr * rng.uniform(0.95, 1.3), 5, rng)
    p.tone = 0.8
    p.sweep("Plant", pts, radius=0.0035, segs=3, m=m, caps=False)
    p.tone = None


# ---------------------------------------------------------------- pots

# (radius fraction, height fraction) outside bottom to top, then down the inside to the soil.
# 'rim' = index where the rim starts; soil = (z fraction, radius fraction)
POTS = {
    "classic": {"prof": [(0.60, 0), (0.64, 0.025), (0.92, 0.80), (1.0, 0.80), (1.02, 0.83), (1.02, 0.97), (0.99, 1.0), (0.90, 1.0), (0.88, 0.90)],
                "rim": 3, "soil": (0.92, 0.89)},
    "bowl": {"prof": [(0.45, 0), (0.50, 0.04), (0.80, 0.38), (0.96, 0.76), (1.0, 0.80), (1.03, 0.86), (1.03, 0.97), (1.0, 1.0), (0.92, 1.0), (0.90, 0.86)],
             "rim": 4, "soil": (0.88, 0.91)},
    "urn": {"prof": [(0.42, 0), (0.47, 0.025), (0.50, 0.06), (0.44, 0.09), (0.70, 0.28), (0.93, 0.48), (1.0, 0.62), (0.97, 0.72), (0.82, 0.83),
                     (0.73, 0.89), (0.78, 0.93), (0.87, 0.96), (0.87, 1.0), (0.75, 1.0), (0.71, 0.93)],
            "rim": 9, "soil": (0.94, 0.72)},
    "jar": {"prof": [(0.68, 0), (0.72, 0.02), (0.93, 0.45), (0.98, 0.84), (1.03, 0.87), (1.03, 0.97), (1.0, 1.0), (0.91, 1.0), (0.89, 0.90)],
            "rim": 3, "soil": (0.92, 0.90)},
    "belly": {"prof": [(0.50, 0), (0.55, 0.03), (0.90, 0.30), (1.0, 0.55), (0.93, 0.78), (0.80, 0.89), (0.86, 0.95), (0.86, 1.0), (0.76, 1.0), (0.74, 0.92)],
              "rim": 5, "soil": (0.94, 0.75)},
}


def pot(p, m, kind="classic", r=0.15, h=None, mat="Terracotta", rim=None, band=None, segs=14, saucer=False):
    """A pot standing at m. Returns the matrix of its soil centre and the soil radius."""
    spec = POTS[kind]
    h = h or {"classic": 1.75, "bowl": 1.0, "urn": 2.3, "jar": 2.0, "belly": 1.6}[kind] * r
    z0 = 0.0
    if saucer:
        p.tone = 0.9
        p.lathe(mat if not mat.startswith("Pot") else "Terracotta",
                [(0.70 * r, 0), (0.80 * r, 0.004), (0.84 * r, 0.022), (0.78 * r, 0.022), (0.72 * r, 0.012)], segs, m, cap_bottom=True)
        z0 = 0.012
    mm = m @ T(0, 0, z0)
    prof = [(a * r, b * h) for a, b in spec["prof"]]
    k = spec["rim"]
    p.tone = 0.93
    p.lathe(mat, prof[:k + 1], segs, mm, cap_bottom=True)
    p.tone = 1.0
    p.lathe(rim or mat, prof[k:], segs, mm)
    if band:
        # a painted or raised band round the widest part
        j = max(range(k + 1), key=lambda i: prof[i][0])
        zc = min(prof[j][1], h * 0.58)
        r0 = prof[0][0]
        for (ra, za), (rb, zb) in zip(prof[:k], prof[1:k + 1]):
            if za <= zc <= zb and zb > za:
                r0 = ra + (rb - ra) * (zc - za) / (zb - za)
        p.lathe(band, [(r0 * 0.97, zc - 0.05 * h), (r0 + 0.005, zc - 0.035 * h), (r0 + 0.007, zc + 0.02 * h), (r0 * 0.99, zc + 0.035 * h)], segs, mm)
    sz, sr = spec["soil"]
    p.tone = 0.8
    p.cyl("Soil", sr * r, 0.004, segs, m=mm @ T(0, 0, sz * h - 0.004), cap=(False, True))
    p.tone = None
    return mm @ T(0, 0, sz * h), sr * r


def trough(p, m, length, width, height, mat="Terracotta", feet=True):
    """Rectangular terracotta box, centred on m, bottom at m. Returns the soil matrix."""
    t = 0.02
    f = 0.03 if feet else 0.0

    def ring(w0, d0, w1, d1, z0, z1, inward=False):
        vs = []
        for (w, d, z) in ((w0, d0, z0), (w1, d1, z1)):
            vs += [(-w / 2, -d / 2, z), (w / 2, -d / 2, z), (w / 2, d / 2, z), (-w / 2, d / 2, z)]
        fs = [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        if inward:
            fs = [tuple(reversed(q)) for q in fs]
        p.add(mat, vs, fs, m)

    p.tone = 0.93
    ring(length - 0.05, width - 0.05, length, width, f, height - 0.045)
    b = [(-(length - 0.05) / 2, -(width - 0.05) / 2, f), ((length - 0.05) / 2, -(width - 0.05) / 2, f),
         ((length - 0.05) / 2, (width - 0.05) / 2, f), (-(length - 0.05) / 2, (width - 0.05) / 2, f)]
    p.add(mat, b, [(3, 2, 1, 0)], m)
    # raised panel on the front, like the moulded terracotta boxes
    p.tone = 0.86
    p.box(mat, (-length / 2 + 0.07, -width / 2 - 0.004, f + 0.03), (length / 2 - 0.07, -width / 2 + 0.02, height - 0.075), m=m)
    p.tone = 1.0
    p.box(mat, (-length / 2 - 0.012, -width / 2 - 0.012, height - 0.05), (length / 2 + 0.012, width / 2 + 0.012, height), bevel=0.008, m=m)
    ring(length - 2 * t, width - 2 * t, length - 2 * t, width - 2 * t, height - 0.07, height + 0.001, inward=True)
    if feet:
        for x in (-length / 2 + 0.1, length / 2 - 0.1):
            p.box(mat, (x - 0.05, -width / 2 + 0.03, 0), (x + 0.05, width / 2 - 0.03, f + 0.005), m=m)
    p.tone = 0.8
    p.box("Soil", (-length / 2 + t, -width / 2 + t, height - 0.08), (length / 2 - t, width / 2 - t, height - 0.03), m=m)
    p.tone = None
    return m @ T(0, 0, height - 0.03)


# ---------------------------------------------------------------- plants (m = soil centre, sr = soil radius)

def geranium(p, rng, m, sr, fl="FlowerRed", big=1.0):
    rx = sr * 1.45 * big
    h = sr * 1.5 * big + 0.03
    clump(p, rng, m, rx, rx, h, int(44 + 330 * sr * big), leaf_round, 0.044 + 0.05 * sr, tmin=0.3, fill=int(6 + 500 * (sr * big) ** 2))
    umbels(p, rng, m, rx, rx, h, 4 + int(28 * sr * big), fl, 0.03 + 0.03 * sr)


def mound(p, rng, m, sr, fls=("FlowerPink",), trails=0, tlen=0.35, big=1.0, fr=0.034, floor=None, wall_y=None, kind=rosette,
          greens=GREENS, side=None):
    rx = sr * 1.4 * big
    h = sr * 1.25 * big + 0.04
    clump(p, rng, m, rx, rx, h, int(50 + 300 * sr * big + 2600 * (sr * big) ** 2), lambda p_, mat, mt, s: leaf_point(p_, mat, mt, s, w=0.68), 0.068, greens=greens, tmin=0.25,
          fill=int(12 + 1500 * (sr * big) ** 2))
    blooms(p, rng, m, rx, rx, h, int(14 + 120 * sr * big + 900 * (sr * big) ** 2), fls, fr * 1.15, kind=kind, side=side, lift=1.02)
    for i in range(trails):
        a = TAU * (i + rng.uniform(-0.3, 0.3)) / trails
        o = (math.cos(a), math.sin(a))
        if side is not None and o[0] * side[0] + o[1] * side[1] < 0.0:
            o = (o[0] + 1.6 * side[0], o[1] + 1.6 * side[1])
        trail(p, rng, m, (o[0] * sr * 0.8, o[1] * sr * 0.8, 0.03), o, tlen * rng.uniform(0.6, 1.15), flowers=fls, fr=fr * 0.9,
              floor=floor, wall_y=wall_y)


def marguerite(p, rng, m, sr, big=1.0):
    rx = sr * 1.5 * big
    h = sr * 1.6 * big + 0.04
    clump(p, rng, m, rx, rx, h, int(60 + 300 * sr * big + 3000 * (sr * big) ** 2), lambda p_, mat, mt, s: leaf_point(p_, mat, mt, s, w=0.5), 0.066,
          greens=("PlantDark", "Plant", "PlantGrey"), tmin=0.25, fill=int(12 + 1700 * (sr * big) ** 2))
    blooms(p, rng, m, rx, rx, h, int(12 + 90 * sr * big + 900 * (sr * big) ** 2), "FlowerWhite", 0.042, kind=daisy, lift=1.05)


def basil(p, rng, m, sr):
    clump(p, rng, m, sr * 1.35, sr * 1.35, sr * 2.2 + 0.05, int(60 + 420 * sr), lambda p_, mat, mt, s: leaf_point(p_, mat, mt, s, w=0.7, fold=0.45),
          0.085, greens=("Plant", "PlantLight", "PlantLight"), dark=0.68, tmin=0.2, fill=10)


def sprigs(p, rng, m, sr, n, lo, hi, mats=("PlantDark", "PlantGrey", "PlantGrey"), lean=0.55):
    for _ in range(n):
        a = rng.uniform(0, TAU)
        rr = sr * 0.85 * rng.random() ** 0.5
        base = Vector((rr * math.cos(a), rr * math.sin(a), 0))
        d = Vector((math.cos(a) * rr / sr * lean, math.sin(a) * rr / sr * lean, 1)) + jit(rng, 0.12)
        length = rng.uniform(lo, hi)
        p.tone = rng.uniform(0.7, 1.0)
        # two needles back to back so a sprig is seen from every side
        b = rng.uniform(0, TAU)
        hz = Vector((math.cos(b), math.sin(b), 0))
        leaf_needle(p, rng.choice(mats), m @ frame(base, hz, d), length)
        leaf_needle(p, rng.choice(mats), m @ frame(base, hz.cross(Vector((0, 0, 1))), d), length * 0.9)
    p.tone = None


def rosemary(p, rng, m, sr):
    sprigs(p, rng, m, sr, int(60 + 560 * sr), 0.14, 0.34, lean=0.75)


def lavender(p, rng, m, sr):
    sprigs(p, rng, m, sr, int(50 + 420 * sr), 0.10, 0.20, lean=0.9)
    for _ in range(int(10 + 110 * sr)):
        a = rng.uniform(0, TAU)
        rr = sr * 0.7 * rng.random() ** 0.5
        base = Vector((rr * math.cos(a), rr * math.sin(a), 0.05))
        d = (Vector((math.cos(a) * rr / sr * 0.75, math.sin(a) * rr / sr * 0.75, 1)) + jit(rng, 0.1)).normalized()
        top = base + d * rng.uniform(0.26, 0.42)
        p.tone = 0.85
        p.sweep("PlantGrey", [base, top], radius=0.003, segs=3, m=m, caps=False)
        p.tone = rng.uniform(0.8, 1.0)
        spike(p, "FlowerPurple", m @ frame(top, d.orthogonal(), d) @ M(rot=(-90, 0, 0)), rng.uniform(0.06, 0.09), 0.014)
    p.tone = None


def agave(p, rng, m, sr, mat="PlantGrey", n=17, length=None, w=None, rise=0.75, droop=0.55):
    length = length or sr * 2.5
    w = w or sr * 0.42
    for i in range(n):
        a = i * 2.39996 + rng.uniform(-0.15, 0.15)
        u = i / (n - 1)                       # 0 = outer / lowest leaves, 1 = the upright middle
        o = Vector((math.cos(a), math.sin(a), 0))
        p.tone = 0.72 + 0.28 * (1 - u) * rng.uniform(0.85, 1.0) + 0.1 * u
        p.tone = min(1.0, p.tone)
        blade(p, mat, m @ frame(o * sr * 0.12 * (1 - u), Vector((0, 0, 1)) - o * (0.2 + 0.8 * u), o),
              length * (1.0 - 0.3 * u) * rng.uniform(0.9, 1.08), w * (1 - 0.3 * u), rise=rise + 1.6 * u, droop=droop * (1 - 0.8 * u))
    p.tone = None


def echeveria(p, rng, m, r, mat="PlantGrey"):
    for ring_i, (cnt, rad, tilt) in enumerate(((9, 1.0, 0.25), (7, 0.7, 0.7), (5, 0.42, 1.3))):
        for k in range(cnt):
            a = TAU * k / cnt + ring_i * 0.4
            o = Vector((math.cos(a), math.sin(a), 0))
            p.tone = (0.7 + 0.15 * ring_i) * rng.uniform(0.92, 1.0)
            leaf_point(p, mat if (k + ring_i) % 3 else "PlantLight", m @ frame((0, 0, 0.01 * ring_i), Vector((0, 0, 1)) - o * tilt * 0.4, o + Vector((0, 0, tilt))),
                       r * rad, w=0.62, fold=0.35, droop=-0.1)
    p.tone = None


def prickly_pear(p, rng, m, s=1.0):
    def pad(mt, rx, rz, tone):
        p.tone = tone
        p.sphere("Plant", (rx, rx * 0.22, rz), 8, 5, m=mt)
    base = m @ M((0, 0, 0.13 * s), (0, 0, rng.uniform(0, 180)))
    pad(base, 0.10 * s, 0.14 * s, 0.85)
    tips = []
    for sx, ang, zz in ((-1, 38, 0.21), (1, 30, 0.23), (1, -8, 0.26)):
        mt = base @ M((sx * 0.07 * s, 0.01 * sx, zz * s * 0.55), (rng.uniform(-12, 12), sx * ang, rng.uniform(-25, 25))) @ T(0, 0, 0.11 * s)
        pad(mt, 0.085 * s, 0.12 * s, 0.95)
        tips.append(mt)
    mt2 = tips[0] @ M((-0.03 * s, 0, 0.09 * s), (0, -25, 20)) @ T(0, 0, 0.08 * s)
    pad(mt2, 0.06 * s, 0.085 * s, 1.0)
    tips.append(mt2)
    for mt in tips:
        for k in range(rng.randint(1, 3)):
            a = rng.uniform(-0.9, 0.9)
            p.tone = 1.0
            p.sphere("FlowerPink", (0.016 * s, 0.016 * s, 0.024 * s), 5, 3,
                     m=mt @ T(math.sin(a) * 0.075 * s, 0, math.cos(a) * 0.11 * s))
    p.tone = None


def tree(p, rng, m, trunk_h, canopy, n, leaf_size, greens, fruit=0, ball=False):
    """A small standard tree: trunk, a few branches, a canopy of leaves."""
    rx, hz = canopy
    top = Vector((rng.uniform(-0.03, 0.03), rng.uniform(-0.03, 0.03), trunk_h))
    mid = top * 0.5 + Vector((0.02, -0.015, 0))
    p.tone = 0.9
    p.sweep("Bark", [(0, 0, -0.02), mid, top], radius=lambda t: 0.026 - 0.008 * t, segs=6, m=m)
    cz = trunk_h + hz * (0.55 if not ball else 0.8)
    for k in range(4):
        a = TAU * k / 4 + rng.uniform(-0.4, 0.4)
        tip = Vector((math.cos(a) * rx * 0.6, math.sin(a) * rx * 0.6, cz + rng.uniform(-0.1, 0.15) * hz))
        p.sweep("Bark", [top - Vector((0, 0, 0.04)), (top + tip) * 0.5 + Vector((0, 0, 0.04)), tip], radius=lambda t: 0.014 - 0.007 * t, segs=4, m=m, caps=False)
    mc = m @ T(0, 0, cz)
    clump(p, rng, mc, rx, rx, hz, n, lambda p_, mat, mt, s: leaf_point(p_, mat, mt, s, w=0.55), leaf_size, greens=greens, below=1.0 if ball else 0.75, tmin=0.45, dark=0.5)
    for _ in range(fruit):
        a = rng.uniform(0, TAU)
        z = rng.uniform(-0.6, 0.45)
        rr = math.sqrt(1 - z * z) * rng.uniform(0.8, 1.0)
        p.tone = 1.0
        p.sphere("Fruit", (0.034, 0.034, 0.045), 6, 4, m=mc @ T(math.cos(a) * rx * rr, math.sin(a) * rx * rr, z * hz))
    p.tone = None


def ivy(p, rng, m, sr, strands=9, length=0.55, floor=None, wall_y=None, side=None):
    clump(p, rng, m, sr * 1.25, sr * 1.25, sr * 0.9 + 0.03, int(40 + 300 * sr), lambda p_, mat, mt, s: leaf_point(p_, mat, mt, s, w=0.75), 0.07, greens=("PlantDark", "PlantDark", "Plant"))
    for i in range(strands):
        a = TAU * (i + rng.uniform(-0.3, 0.3)) / strands
        o = (math.cos(a), math.sin(a))
        if side is not None and o[0] * side[0] + o[1] * side[1] < 0.0:
            o = (o[0] + 1.6 * side[0], o[1] + 1.6 * side[1])
        trail(p, rng, m, (o[0] * sr * 0.8, o[1] * sr * 0.8, 0.02), o, length * rng.uniform(0.5, 1.2), size=0.06,
              greens=("PlantDark", "PlantDark", "Plant"), floor=floor, wall_y=wall_y)


# ---------------------------------------------------------------- potted plants (ready to place)

def potted(p, rng, m, what, r=0.15, mat=None, kind=None, **kw):
    """One pot with a plant, standing at m. what: plant name. Returns nothing."""
    mat = mat or ("TerracottaAged" if rng.random() < 0.3 else "Terracotta")
    floor = -1e9
    if what == "geranium":
        sm, sr = pot(p, m, kind or "classic", r, mat=mat, **kw)
        geranium(p, rng, sm, sr, fl=rng.choice(("FlowerRed", "FlowerRed", "FlowerPink")))
    elif what in ("petunia", "petunia_purple", "petunia_white"):
        sm, sr = pot(p, m, kind or "classic", r, mat=mat, **kw)
        fl = {"petunia": ("FlowerPink",), "petunia_purple": ("FlowerPurple", "FlowerPurple", "FlowerWhite"), "petunia_white": ("FlowerWhite",)}[what]
        mound(p, rng, sm, sr, fl, trails=4, tlen=min(0.4, sm.translation.z - m.translation.z), floor=-(sm.translation.z - m.translation.z) + 0.02)
    elif what == "marigold":
        sm, sr = pot(p, m, kind or "classic", r, mat=mat, **kw)
        mound(p, rng, sm, sr, ("FlowerYellow",), big=1.05)
    elif what == "marguerite":
        sm, sr = pot(p, m, kind or "classic", r, mat=mat, **kw)
        marguerite(p, rng, sm, sr)
    elif what == "basil":
        sm, sr = pot(p, m, kind or "classic", r, mat=mat, **kw)
        basil(p, rng, sm, sr)
    elif what == "rosemary":
        sm, sr = pot(p, m, kind or "classic", r, mat=mat, **kw)
        rosemary(p, rng, sm, sr)
    elif what == "lavender":
        sm, sr = pot(p, m, kind or "classic", r, mat=mat, **kw)
        lavender(p, rng, sm, sr)
    elif what == "agave":
        sm, sr = pot(p, m, kind or "belly", r, mat=mat, **kw)
        agave(p, rng, sm, sr)
    elif what == "aloe":
        sm, sr = pot(p, m, kind or "classic", r, mat=mat, **kw)
        agave(p, rng, sm, sr, mat="Plant", n=13, length=sr * 2.9, w=sr * 0.3, rise=1.3, droop=0.5)
    elif what == "echeveria":
        sm, sr = pot(p, m, kind or "bowl", r, mat=mat, **kw)
        echeveria(p, rng, sm @ T(0, 0, 0.01), sr * 0.62)
        for k in range(5):
            a = TAU * k / 5 + 0.3
            echeveria(p, rng, sm @ M((math.cos(a) * sr * 0.68, math.sin(a) * sr * 0.68, 0.005), (0, 0, k * 40)), sr * rng.uniform(0.3, 0.42),
                      mat="PlantLight" if k % 2 else "PlantGrey")
    elif what == "prickly_pear":
        sm, sr = pot(p, m, kind or "classic", r, mat=mat, **kw)
        prickly_pear(p, rng, sm, s=sr / 0.11)
    elif what == "ivy":
        sm, sr = pot(p, m, kind or "jar", r, mat=mat, **kw)
        h = sm.translation.z - m.translation.z
        ivy(p, rng, sm, sr, length=h * 1.1, floor=-h + 0.02)
    elif what == "lemon":
        sm, sr = pot(p, m, kind or "classic", r, mat=mat, **kw)
        tree(p, rng, sm, 0.62, (0.40, 0.42), 420, 0.125, ("PlantDark", "Plant", "PlantLight"), fruit=13)
    elif what == "bay":
        sm, sr = pot(p, m, kind or "classic", r, mat=mat, **kw)
        tree(p, rng, sm, 0.55, (0.27, 0.27), 420, 0.085, ("PlantDark", "Plant", "Plant"), ball=True)
    else:
        raise ValueError(what)
    del floor


def variant(name, build, ground=True):
    """One variant node with one mesh under it; AO baked."""
    n = node(name)
    p = Part(name + "_mesh")
    build(p)
    o = p.finish(parent=n)
    bake_ao(o, ground=ground, dist=0.28, rays=14, strength=0.85, floor=0.42)
    return n


def single(name, what, r, seed, **kw):
    return variant(name, lambda p: potted(p, random.Random(seed), T(), what, r, **kw))


# ---------------------------------------------------------------- loose pieces

def pot_geranium():
    prep()
    return [single("Small", "geranium", 0.10, 11, mat="Terracotta"),
            single("Medium", "geranium", 0.15, 12, mat="TerracottaAged"),
            single("Large", "geranium", 0.21, 13, mat="Terracotta")]


def pot_flowers():
    prep()
    return [single("Petunia", "petunia", 0.15, 21, mat="Terracotta"),
            single("PetuniaPurple", "petunia_purple", 0.17, 22, mat="TerracottaAged"),
            single("Marguerite", "marguerite", 0.16, 23, mat="Terracotta"),
            single("Marigold", "marigold", 0.12, 24, mat="Terracotta")]


def bowl_flowers():
    prep()

    def mixed(p):
        rng = random.Random(31)
        sm, sr = pot(p, T(), "bowl", 0.30, mat="Terracotta", segs=18)
        mound(p, rng, sm, sr, ("FlowerPink", "FlowerPink", "FlowerWhite", "FlowerPurple"), trails=7, tlen=0.3, big=0.95, floor=-0.24)

    def white(p):
        rng = random.Random(32)
        sm, sr = pot(p, T(), "bowl", 0.24, mat="TerracottaAged", segs=16)
        marguerite(p, rng, sm, sr, big=0.9)
    return [variant("Mixed", mixed), variant("White", white)]


def urn_flowers():
    """The big oil-jar planters of the favourite courtyard photo."""
    prep()

    def lilac(p):
        rng = random.Random(41)
        sm, sr = pot(p, T(), "urn", 0.30, mat="Terracotta", band="Terracotta", segs=18)
        mound(p, rng, sm, sr, ("FlowerPurple", "FlowerPurple", "FlowerPurple", "FlowerWhite"), trails=9, tlen=0.5, big=1.35, fr=0.036, floor=-0.6)

    def pink(p):
        rng = random.Random(42)
        sm, sr = pot(p, T(), "urn", 0.24, mat="TerracottaAged", band="TerracottaAged", segs=18)
        mound(p, rng, sm, sr, ("FlowerPink", "FlowerPink", "FlowerRed"), trails=7, tlen=0.4, big=1.3, floor=-0.45)

    def green(p):
        rng = random.Random(43)
        sm, sr = pot(p, T(), "urn", 0.27, mat="Terracotta", band="Terracotta", segs=18)
        agave(p, rng, sm, sr * 1.15)
    return [variant("Lilac", lilac), variant("Pink", pink), variant("Agave", green)]


def pot_herbs():
    prep()
    return [single("Basil", "basil", 0.12, 51, mat="Terracotta"),
            single("Rosemary", "rosemary", 0.14, 52, mat="TerracottaAged"),
            single("Lavender", "lavender", 0.15, 53, mat="Terracotta")]


def pot_succulents():
    prep()
    return [single("Agave", "agave", 0.20, 61, mat="Terracotta"),
            single("Aloe", "aloe", 0.14, 62, mat="TerracottaAged"),
            single("Echeveria", "echeveria", 0.19, 63, mat="Terracotta"),
            single("PricklyPear", "prickly_pear", 0.14, 64, mat="Terracotta")]


def pot_tree():
    prep()
    return [single("Lemon", "lemon", 0.27, 71, mat="Terracotta", band="Terracotta", segs=18),
            single("Bay", "bay", 0.21, 72, mat="TerracottaAged", segs=16)]


def pot_ivy():
    prep()
    return [single("Tall", "ivy", 0.15, 81, mat="Terracotta", kind="jar"),
            single("Urn", "ivy", 0.20, 82, mat="TerracottaAged", kind="urn")]


def pot_painted():
    """The colourful glazed pots: the game can recolour PotBlue / PotGreen / PotYellow / PotWhite."""
    prep()
    return [single("Blue", "petunia", 0.16, 91, mat="PotBlue", rim="PotWhite", kind="jar"),
            single("Yellow", "geranium", 0.17, 92, mat="PotYellow", kind="belly", band="PotBlue"),
            single("Green", "marguerite", 0.20, 93, mat="PotGreen", rim="PotWhite", kind="bowl"),
            single("White", "petunia_purple", 0.14, 94, mat="PotWhite", kind="classic", band="PotBlue"),
            single("BlueSmall", "marigold", 0.10, 95, mat="PotBlue", kind="belly", band="PotWhite"),
            single("GreenTall", "lavender", 0.13, 96, mat="PotGreen", kind="jar", band="PotYellow")]


# clusters: (plant, x, y, radius, extra). Pivot on the wall face; pots stand in front (y < 0).
CLUSTERS = {
    "A": [("geranium", -0.42, -0.24, 0.17, {}), ("petunia", 0.02, -0.20, 0.13, {}), ("lavender", 0.40, -0.25, 0.15, {"mat": "TerracottaAged"}),
          ("marigold", -0.16, -0.50, 0.10, {}), ("echeveria", 0.24, -0.52, 0.13, {})],
    "B": [("lemon", -0.55, -0.34, 0.26, {"band": "Terracotta", "segs": 18}), ("geranium", -0.02, -0.24, 0.18, {"mat": "TerracottaAged"}),
          ("petunia_purple", 0.45, -0.22, 0.15, {"mat": "PotBlue", "rim": "PotWhite", "kind": "jar"}), ("rosemary", 0.86, -0.22, 0.13, {}),
          ("marguerite", 0.24, -0.58, 0.14, {}), ("basil", -0.20, -0.68, 0.10, {}), ("petunia", 0.66, -0.56, 0.11, {"mat": "PotYellow", "kind": "belly"}),
          ("geranium", -0.92, -0.74, 0.11, {})],
    "C": [("agave", 0.0, -0.30, 0.22, {}), ("geranium", -0.46, -0.22, 0.14, {"mat": "PotGreen", "rim": "PotWhite"}),
          ("prickly_pear", 0.44, -0.22, 0.13, {"mat": "TerracottaAged"}), ("petunia_white", -0.26, -0.62, 0.12, {}),
          ("echeveria", 0.28, -0.62, 0.14, {}), ("marigold", 0.0, -0.80, 0.09, {"mat": "PotBlue", "kind": "belly"})],
    "Row": [("geranium", -0.78, -0.18, 0.13, {}), ("petunia", -0.44, -0.17, 0.11, {"mat": "TerracottaAged"}), ("geranium", -0.10, -0.19, 0.14, {"mat": "PotYellow", "kind": "belly"}),
            ("lavender", 0.26, -0.18, 0.12, {}), ("marguerite", 0.60, -0.19, 0.13, {}), ("basil", 0.90, -0.16, 0.09, {"mat": "PotBlue", "kind": "belly"})],
}


def pot_cluster():
    prep()
    out = []
    for name, items in CLUSTERS.items():
        def build(p, items=items, name=name):
            rng = random.Random(sum(map(ord, name)) + 100)
            for what, x, y, r, kw in items:
                potted(p, rng, M((x, y, 0), (0, 0, rng.uniform(0, 360))), what, r, **kw)
        out.append(variant(name, build))
    return out


def step_pots():
    """Small pots going up a flight of kit steps (0.16 m rise, 0.33 m going), one per tread.
    Pivot: foot of the first riser; the steps climb towards the back."""
    prep()
    rows = {"Row3": ["geranium", "petunia", "marigold"],
            "Row5": ["marguerite", "geranium", "basil", "petunia_purple", "geranium"],
            "Row5Mixed": ["echeveria", "geranium", "lavender", "marigold", "petunia"]}
    out = []
    for name, plants in rows.items():
        def build(p, plants=plants, name=name):
            rng = random.Random(len(name) * 7 + len(plants))
            for k, what in enumerate(plants):
                r = rng.uniform(0.085, 0.115)
                mat = rng.choice(("Terracotta", "Terracotta", "TerracottaAged", "PotBlue", "PotYellow"))
                kind = "belly" if mat.startswith("Pot") else None
                potted(p, rng, M((rng.uniform(-0.03, 0.03), STEP_D * k + STEP_D * 0.5, STEP_H * (k + 1)), (0, 0, rng.uniform(0, 360))), what, r, mat=mat, kind=kind)
        out.append(variant(name, build, ground=False))
    return out


def wall_pot():
    """A pot in an iron ring fixed to the wall. Pivot: on the wall face at the ring."""
    prep()

    def make(what, seed):
        def build(p):
            rng = random.Random(seed)
            r, yc = 0.105, -0.17
            mt = T(0, yc, -0.115)
            sm, sr = pot(p, mt, "classic", r, mat="Terracotta" if seed % 2 else "TerracottaAged")
            # ring, arm and wall plate
            p.tone = 0.9
            ring = [(math.cos(TAU * k / 12) * (r * 0.9 + 0.006), yc + math.sin(TAU * k / 12) * (r * 0.9 + 0.006), 0.0) for k in range(12)]
            p.sweep("Iron", ring, radius=0.006, segs=4, closed=True)
            p.box("Iron", (-0.008, yc + r * 0.9, -0.006), (0.008, 0.0, 0.006))
            p.sweep("Iron", [(0, -0.004, -0.11), (0, -0.03, -0.09), (0, yc + r * 0.9 + 0.01, -0.012)], radius=0.005, segs=4)
            p.box("Iron", (-0.022, -0.006, -0.13), (0.022, 0.0, 0.05), bevel=0.003)
            p.tone = None
            if what == "geranium":
                geranium(p, rng, sm, sr, fl="FlowerRed")
                for i in range(4):
                    a = -math.pi * (i + 0.5) / 4
                    trail(p, rng, sm, (math.cos(a) * sr * 0.8, math.sin(a) * sr * 0.8, 0.02), (math.cos(a), math.sin(a)), rng.uniform(0.2, 0.34),
                          leaf=leaf_round, size=0.04, flowers="FlowerRed", fchance=0.3, wall_y=-yc - 0.02)
            elif what == "petunia":
                mound(p, rng, sm, sr, ("FlowerPink", "FlowerPurple"), trails=6, tlen=0.4, wall_y=-yc - 0.02, side=(0, -1))
            else:
                ivy(p, rng, sm, sr, strands=8, length=0.6, wall_y=-yc - 0.02, side=(0, -1))
        return build
    return [variant("Geranium", make("geranium", 111), ground=False),
            variant("Petunia", make("petunia", 112), ground=False),
            variant("Ivy", make("ivy", 113), ground=False)]


# ---------------------------------------------------------------- kit-fit pieces

def bracket(p, x, depth, drop=0.2):
    p.tone = 0.9
    p.box("Iron", (x - 0.008, -depth, -0.012), (x + 0.008, 0.0, 0.0))
    p.box("Iron", (x - 0.008, -0.01, -drop), (x + 0.008, 0.0, 0.0))
    p.sweep("Iron", [(x, -0.006, -drop + 0.01), (x, -depth * 0.55, -drop * 0.45), (x, -depth + 0.02, -0.01)], radius=0.005, segs=4)
    p.tone = None


def box_planting(p, rng, sm, length, style, floor=None, wall_y=None, hang=0.4):
    """Plants along a trough. sm: soil matrix at the trough's centre."""
    n = max(2, round(length / 0.26))
    for k in range(n):
        x = -length / 2 + length * (k + 0.5) / n + rng.uniform(-0.02, 0.02)
        mk = sm @ T(x, 0, 0)
        sr = 0.085
        if style == "Geranium":
            geranium(p, rng, mk, sr, fl="FlowerRed" if k % 3 != 1 else "FlowerPink", big=1.1)
        elif style == "Trailing":
            mound(p, rng, mk, sr, ("FlowerPink", "FlowerPink", "FlowerPurple") if k % 2 == 0 else ("FlowerPurple", "FlowerWhite"),
                  trails=4, tlen=hang, big=1.05, floor=floor, wall_y=wall_y, side=(0, -1))
        elif style == "Mixed":
            if k % 3 == 0:
                geranium(p, rng, mk, sr, fl="FlowerRed", big=1.05)
            elif k % 3 == 1:
                mound(p, rng, mk, sr, ("FlowerWhite", "FlowerYellow"), trails=3, tlen=hang * 0.8, floor=floor, wall_y=wall_y, side=(0, -1))
            else:
                ivy(p, rng, mk, sr * 0.9, strands=5, length=hang * 1.1, floor=floor, wall_y=wall_y, side=(0, -1))
        elif style == "Herbs":
            (basil, rosemary, lavender)[k % 3](p, rng, mk, sr)


def windowbox_flowers():
    """Terracotta window boxes on iron brackets, planted. Same pivot and node sizes as the kit's
    plain 'windowbox' (centre of the opening at sill level, on the wall's outer face), so the
    facade composer can use these in its place: nodes Box760_* and Box1000_*."""
    prep()
    out = []
    for style in ("Geranium", "Trailing", "Mixed", "Herbs"):
        for wname, ow in SILL_OW.items():
            def build(p, style=style, ow=ow, wname=wname):
                rng = random.Random(sum(map(ord, style)) + int(wname))
                length, width, height = 2 * ow + 0.14, 0.20, 0.17
                yc = -0.09 - width / 2
                for x in (-ow + 0.08, ow - 0.08):
                    bracket(p, x, 0.09 + width - 0.02)
                sm = trough(p, T(0, yc, 0.0), length, width, height, mat="Terracotta" if style != "Herbs" else "TerracottaAged", feet=False)
                box_planting(p, rng, sm, length - 0.12, style, wall_y=-yc - 0.03, hang=0.42)
            out.append(variant(f"Box{wname}_{style}", build, ground=False))
    return out


def sill_pots():
    """A row of little pots standing on the stone sill, inside the window reveal. Same pivot as
    the window box. Use with open shutters (closed leaves would pass through them)."""
    prep()
    out = []
    sets = {"A": ["geranium", "basil", "petunia", "echeveria"], "B": ["marigold", "geranium", "lavender", "petunia_white"]}
    for sname, plants in sets.items():
        for wname, ow in SILL_OW.items():
            def build(p, plants=plants, ow=ow, wname=wname, sname=sname):
                rng = random.Random(ord(sname) + int(wname))
                n = 3 if ow < 0.45 else 4
                for k in range(n):
                    x = -ow + 0.09 + (2 * ow - 0.18) * k / (n - 1) + rng.uniform(-0.015, 0.015)
                    mat = rng.choice(("Terracotta", "TerracottaAged", "PotBlue", "PotYellow", "Terracotta"))
                    potted(p, rng, M((x, 0.035, 0.005), (0, 0, rng.uniform(0, 360))), plants[k], rng.uniform(0.06, 0.072), mat=mat,
                           kind="belly" if mat.startswith("Pot") else "classic", saucer=True, segs=10)
            out.append(variant(f"Sill{wname}_{sname}", build, ground=False))
    return out


def balcony_rail_boxes():
    """Flower boxes hooked over the outside of the balcony railing, spilling down in front of it.
    Pivot = the balcony bay's pivot (bottom-centre of the bay on the wall face): place it with
    the same transform as balcony_1800_upper (Rail1720_*) or balcony_2400_upper (Rail2200_*)."""
    prep()
    out = []
    for style in ("Trailing", "Geranium", "Mixed"):
        for bname, hw in BALC.items():
            def build(p, style=style, hw=hw, bname=bname):
                rng = random.Random(sum(map(ord, style)) * 3 + int(bname))
                yrail = -BALC_DEPTH + 0.04
                rail_top = BALC_FLOOR + RAIL_H + 0.03
                n = 2 if hw < 1.0 else 3
                span = 2 * hw - 0.16
                length = span / n - 0.08
                width, height = 0.19, 0.17
                zb = BALC_FLOOR + 0.79
                yc = yrail - 0.035 - width / 2
                for k in range(n):
                    xc = -span / 2 + span * (k + 0.5) / n
                    for x in (xc - length * 0.32, xc + length * 0.32):
                        # strap: under the box, up its back, over the handrail
                        p.tone = 0.9
                        p.box("Iron", (x - 0.012, yc - width / 2 - 0.004, zb - 0.006), (x + 0.012, yrail - 0.02, zb))
                        p.box("Iron", (x - 0.012, yrail - 0.036, zb - 0.006), (x + 0.012, yrail - 0.03, rail_top + 0.006))
                        p.box("Iron", (x - 0.012, yrail - 0.036, rail_top), (x + 0.012, yrail + 0.04, rail_top + 0.006))
                        p.box("Iron", (x - 0.012, yrail + 0.034, rail_top - 0.05), (x + 0.012, yrail + 0.04, rail_top + 0.006))
                        p.tone = None
                    sm = trough(p, T(xc, yc, zb), length, width, height, mat="Terracotta" if (k + len(style)) % 2 else "TerracottaAged", feet=False)
                    st = style if style != "Mixed" else ("Trailing", "Geranium", "Mixed")[k % 3]
                    box_planting(p, rng, sm, length - 0.1, st, hang=0.62)
            out.append(variant(f"Rail{bname}_{style}", build, ground=False))
    return out


def balcony_pots():
    """Pots standing on the balcony floor, inside the railing, clear of the door and its open
    shutters. Same pivot as balcony_rail_boxes."""
    prep()
    out = []
    for sname in ("A", "B"):
        for bname, hw in BALC.items():
            def build(p, sname=sname, hw=hw, bname=bname):
                rng = random.Random(ord(sname) * 5 + int(bname))
                z = BALC_FLOOR
                big = 0.15 if hw < 1.0 else 0.17
                xc = hw - 0.08 - big - 0.02
                yfront = -BALC_DEPTH + 0.08
                if sname == "A":
                    items = [("geranium", -xc, yfront + big + 0.02, big, {}), ("petunia_purple", xc, yfront + big + 0.02, big, {"mat": "TerracottaAged"}),
                             ("marigold", -xc + 0.27, yfront + 0.11, 0.09, {"mat": "PotBlue", "kind": "belly"}),
                             ("basil", xc - 0.27, yfront + 0.11, 0.09, {}),
                             ("lavender", -xc - 0.02, -0.26, 0.11, {})]
                    if hw > 1.0:
                        items += [("echeveria", xc - 0.02, -0.25, 0.11, {}), ("geranium", 0.05, yfront + 0.11, 0.10, {"mat": "PotYellow", "kind": "belly"})]
                else:
                    items = [("bay", -xc + 0.02, yfront + 0.22, 0.17, {"segs": 16}), ("geranium", xc, yfront + big + 0.02, big, {"mat": "PotGreen", "rim": "PotWhite"}),
                             ("petunia", xc - 0.28, yfront + 0.11, 0.09, {}), ("rosemary", xc, -0.26, 0.11, {"mat": "TerracottaAged"})]
                    if hw > 1.0:
                        items += [("marguerite", -0.15, yfront + 0.13, 0.11, {}), ("agave", 0.32, yfront + 0.13, 0.10, {})]
                for what, x, y, r, kw in items:
                    potted(p, rng, M((x, y, z), (0, 0, rng.uniform(0, 360))), what, r, saucer=True, **kw)
            out.append(variant(f"Floor{bname}_{sname}", build, ground=False))
    return out


def doorstep_pots():
    """Pots either side of a house door. Pivot: centre of the door on the ground, on the wall
    face. Narrow suits the 0.8-1.0 m doors, Wide the 1.2 m arch doors and boat-store arches."""
    prep()
    out = []
    for wname, x0 in (("Narrow", 0.80), ("Wide", 1.02)):
        def pair(p, x0=x0):
            rng = random.Random(int(x0 * 100))
            potted(p, rng, M((-x0, -0.27, 0), (0, 0, 30)), "geranium", 0.20, mat="Terracotta", band="Terracotta", segs=16)
            potted(p, rng, M((x0, -0.27, 0), (0, 0, 200)), "geranium", 0.20, mat="Terracotta", band="Terracotta", segs=16)

        def bays(p, x0=x0):
            rng = random.Random(int(x0 * 100) + 1)
            potted(p, rng, M((-x0, -0.27, 0), (0, 0, 30)), "bay", 0.20, mat="TerracottaAged", segs=16)
            potted(p, rng, M((x0, -0.27, 0), (0, 0, 200)), "bay", 0.20, mat="TerracottaAged", segs=16)

        def jumble(p, x0=x0):
            rng = random.Random(int(x0 * 100) + 2)
            potted(p, rng, M((-x0 - 0.02, -0.30, 0), (0, 0, 30)), "petunia_purple", 0.22, kind="urn", mat="Terracotta", band="Terracotta", segs=18)
            potted(p, rng, M((-x0 + 0.24, -0.58, 0)), "marigold", 0.10, mat="PotBlue", kind="belly")
            potted(p, rng, M((-x0 - 0.36, -0.20, 0)), "basil", 0.10)
            potted(p, rng, M((x0 + 0.03, -0.24, 0), (0, 0, 80)), "geranium", 0.17, mat="TerracottaAged")
            potted(p, rng, M((x0 + 0.36, -0.20, 0)), "lavender", 0.13)
            potted(p, rng, M((x0 + 0.20, -0.52, 0)), "echeveria", 0.12, mat="PotYellow")
        out += [variant(f"{wname}_Pair", pair), variant(f"{wname}_Bay", bays), variant(f"{wname}_Jumble", jumble)]
    return out


PIECES = [
    Piece("pot_geranium", pot_geranium, "Geraniums in a terracotta pot. Small / Medium / Large (pot radius 0.10 / 0.15 / 0.21 m)."),
    Piece("pot_flowers", pot_flowers, "Flowering pots: Petunia (pink, trailing), PetuniaPurple, Marguerite (white daisies), Marigold (small, yellow)."),
    Piece("bowl_flowers", bowl_flowers, "Wide low terracotta bowls: Mixed (pink, white and lilac, spilling over the rim), White (marguerites)."),
    Piece("urn_flowers", urn_flowers, "Big terracotta oil-jar planters (0.55-0.7 m tall): Lilac and Pink overflow with flowers, Agave holds one large agave."),
    Piece("pot_herbs", pot_herbs, "Kitchen herbs: Basil, Rosemary, Lavender."),
    Piece("pot_succulents", pot_succulents, "Dry-garden pots: Agave, Aloe, Echeveria (a bowl of rosettes), PricklyPear."),
    Piece("pot_tree", pot_tree, "Small trees in big pots: Lemon (1.8 m, with fruit in slot Fruit), Bay (a clipped ball on a stem, 1.4 m)."),
    Piece("pot_ivy", pot_ivy, "Ivy trailing down the sides of a tall jar (Tall) or an urn (Urn)."),
    Piece("pot_painted", pot_painted, "The colourful glazed pots: Blue, Yellow, Green, White, BlueSmall, GreenTall. Pot colours are slots PotBlue / PotGreen / PotYellow / PotWhite."),
    Piece("pot_cluster", pot_cluster, "Ready-made groups to stand against a wall (pivot on the wall face): A (5 pots, 1.1 m wide), B (8 pots with a lemon tree, 2.2 m), C (6 pots, dry garden), Row (6 pots in a line, 2 m)."),
    Piece("step_pots", step_pots, "One small pot per tread going up kit steps (0.16 m rise, 0.33 m going). Row3, Row5, Row5Mixed. Pivot at the foot of the first riser, pots on the centre line: slide sideways to the edge of the flight."),
    Piece("wall_pot", wall_pot, "A pot in an iron ring fixed to the wall: Geranium, Petunia, Ivy. Pivot on the wall face at ring height (hang at 1.2-2.0 m)."),
    Piece("windowbox_flowers", windowbox_flowers, "Planted terracotta window boxes on iron brackets, for the kit's 0.76 m and 1.0 m windows: Box760_* / Box1000_* in styles Geranium, Trailing, Mixed, Herbs. Same pivot as the kit's plain windowbox."),
    Piece("sill_pots", sill_pots, "A row of little pots on the window sill inside the reveal: Sill760_A/B, Sill1000_A/B. Same pivot as the window box. For windows with open shutters."),
    Piece("balcony_rail_boxes", balcony_rail_boxes, "Flower boxes hooked over the outside of the balcony railing: Rail1720_* (1.8 m bay) / Rail2200_* (2.4 m bay) in styles Trailing, Geranium, Mixed. Pivot = the balcony bay's pivot."),
    Piece("balcony_pots", balcony_pots, "Pots on the balcony floor inside the railing, clear of the door: Floor1720_A/B, Floor2200_A/B. Pivot = the balcony bay's pivot. Can be shown together with balcony_rail_boxes."),
    Piece("doorstep_pots", doorstep_pots, "Pots flanking a door: Narrow_* (doors up to 1.0 m) / Wide_* (1.2 m arches) in Pair (two big geraniums), Bay (two clipped bay trees), Jumble (a mixed gathering). Pivot: door centre on the ground, on the wall face."),
]

PLACING = {
    "about": "How the kit-fit pieces line up with godot/data/kit.json. u = along the wall, v = up, as in kit.json 'attach'.",
    "windowbox_flowers": {"replaces": "windowbox", "nodes_by_window": {"Box760": ["window_1800_ground", "window_1800_upper"], "Box1000": ["window_2400_ground", "window_2400_upper"]},
                          "at": "the window's attach.window_box.at", "styles": ["Geranium", "Trailing", "Mixed", "Herbs"], "sticks_out_m": 0.32, "hangs_below_sill_m": 0.45},
    "sill_pots": {"nodes_by_window": {"Sill760": ["window_1800_ground", "window_1800_upper"], "Sill1000": ["window_2400_ground", "window_2400_upper"]},
                  "at": "the window's attach.window_box.at", "needs": "shutters open; not together with a window box"},
    "balcony_rail_boxes": {"nodes_by_bay": {"Rail1720": "balcony_1800_upper", "Rail2200": "balcony_2400_upper"}, "at": "the bay's own origin", "styles": ["Trailing", "Geranium", "Mixed"],
                           "sticks_out_past_railing_m": 0.3, "hangs_to_m_above_bay_bottom": 0.1},
    "balcony_pots": {"nodes_by_bay": {"Floor1720": "balcony_1800_upper", "Floor2200": "balcony_2400_upper"}, "at": "the bay's own origin", "sets": ["A", "B"],
                     "door_clear_half_width_m": 0.55},
    "doorstep_pots": {"Narrow": ["door_1800_ground", "door_2400_ground", "archdoor_1800_ground"], "Wide": ["archdoor_2400_ground", "boat_2400_ground", "shop_2400_ground"],
                      "at": "bay centre, ground level", "sticks_out_m": {"Pair": 0.5, "Bay": 0.55, "Jumble": 0.7}},
    "step_pots": {"rise_m": STEP_H, "going_m": STEP_D, "pot_radius_max_m": 0.115},
    "wall_pot": {"hang_height_m": [1.2, 2.0], "sticks_out_m": 0.3},
    "pot_cluster": {"pivot": "wall face", "width_m": {"A": 1.1, "B": 2.2, "C": 1.2, "Row": 2.0}},
    "flower_colours": "FlowerPink / FlowerRed / FlowerPurple / FlowerWhite / FlowerYellow are separate slots so a house can repaint its flowers; leaves are Plant / PlantDark / PlantLight / PlantGrey.",
}


def dressed_scene(out_path):
    """The pieces on real kit bays (imported from godot/kit/*.glb): proves the fit."""
    C.clear_scene()
    prep()
    bpy = C.bpy
    objs = []
    builders = {pc.name: pc.build for pc in PIECES}

    def kit(name, x, z, hide=("SurroundPoor", "SurroundRich", "Plinth")):
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(C.GODOT, "kit", name + ".glb"))
        new = [o for o in bpy.data.objects if o not in before]
        for o in new:
            if o.parent is None:
                o.location = o.location + Vector((x, 0, z))
            if any(o.name.split(".")[0] == h or (o.parent and o.parent.name.split(".")[0] == h) for h in hide):
                o.hide_render = True
            else:
                objs.append(o)

    def put(name, var, x, y=0.0, z=0.0):
        for r in builders[name]():
            keep = r.name.split(".")[0] == var
            for o in C._descendants(r):
                o.hide_render = not keep
            if keep:
                r.location = (x, y, z)
                objs.extend(C._descendants(r))

    G, U = 3.3, 2.95
    kit("window_1800_ground", -2.1, 0)
    kit("door_2400_ground", 0, 0)
    kit("window_2400_ground", 2.4, 0)
    kit("balcony_1800_upper", -2.1, G)
    kit("balcony_2400_upper", 0, G)
    kit("window_2400_upper", 2.4, G)
    for o in bpy.data.objects:
        if o.type == "MESH":
            for ms in o.material_slots:
                if ms.material and ms.material.name.split(".")[0] == "Plaster" and ms.material.use_nodes:
                    ms.material.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.78, 0.50, 0.24, 1)
    put("windowbox_flowers", "Box760_Geranium", -2.1, z=1.0)
    put("sill_pots", "Sill1000_A", 2.4, z=1.0)
    put("windowbox_flowers", "Box1000_Trailing", 2.4, z=G + 0.85)
    put("balcony_rail_boxes", "Rail1720_Geranium", -2.1, z=G)
    put("balcony_pots", "Floor1720_B", -2.1, z=G)
    put("balcony_rail_boxes", "Rail2200_Trailing", 0, z=G)
    put("balcony_pots", "Floor2200_A", 0, z=G)
    put("doorstep_pots", "Narrow_Jumble", 0)
    put("wall_pot", "Geranium", 1.22, z=1.75)
    put("wall_pot", "Ivy", -1.0, z=1.9)
    put("pot_cluster", "A", -2.1)
    put("pot_cluster", "Row", 2.5)
    put("urn_flowers", "Lilac", 1.5, -1.5)
    put("pot_tree", "Lemon", -3.4, -0.9)
    put("pot_painted", "Blue", 0.9, -1.9)
    put("bowl_flowers", "Mixed", 3.2, -1.3)
    bpy.context.view_layer.update()
    co = C.setup_render_scene((1500, 1300), 48)
    p = Part("_person")
    p.cbox("Stone", (0.45, 0.28, 1.8), bevel=0.02)
    po = p.finish(name="_person")
    po.location = (4.1, -1.2, 0)
    bpy.context.view_layer.update()
    C._ao_preview_materials()
    pts = C._corner_points(objs + [po])
    outs = []
    for suffix, direction in {"front": (-0.25, -1.0, 0.28), "side": (0.75, -1.0, 0.5)}.items():
        C.aim_and_fit(co, pts, direction, lens=50)
        name = out_path[:-4] + "-" + suffix + ".jpg"
        bpy.context.scene.render.filepath = name
        bpy.ops.render.render(write_still=True)
        C.resave_jpeg(name)
        outs.append(name)
        print("rendered", name)
    return outs


def main():
    if "--dressed-only" in sys.argv:
        dressed_scene(os.path.join(sys.argv[sys.argv.index("--render") + 1], "plants-dressed.jpg"))
        return
    render_dir = C.run_group("plants", PIECES)
    with open(C.MANIFEST) as f:
        data = json.load(f)
    data["about"] = ("Borgo pot plants and balcony flowers (branch kit-plants). Made by tools/kit/props/plants.py in Blender. "
                     "Same conventions as kit_props.json: metres, pieces face +Z in Godot, material names are slots the game "
                     "recolours, 'AO' vertex colour is baked shading (leaves also carry an outside-light, inside-dark gradient in it), "
                     "variants are child nodes (show one). Leaf and petal materials are double-sided: keep back-face culling off. "
                     "Loose pots pivot bottom-centre; kit-fit pieces pivot where 'placing' says.")
    data["placing"] = PLACING
    with open(C.MANIFEST, "w") as f:
        json.dump(data, f, indent=1)
    if render_dir:
        only = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else None
        pcs = [pc for pc in PIECES if not only or pc.name in only]
        C.render_group_sheet(pcs, os.path.join(render_dir, "plants.jpg"), row_width=7.0, res=(1800, 1100), samples=32,
                             per_sheet=10, label_size=0.09, person=True, gap=0.35)
        if not only and "--no-dressed" not in sys.argv:
            dressed_scene(os.path.join(render_dir, "plants-dressed.jpg"))


if __name__ == "__main__":
    main()
