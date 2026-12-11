"""Borgo buildings pack 2 (11 Dec 2026): four more Blender-built models, made the same way as
the first pack (buildings.py; see BUILDINGS.md and BUILDINGS2.md).

  osteria            small two-storey osteria fronting a piazza, with a vine pergola, table and cask
  cellar_door        prop for a winemaker's house front: arched cellar doors, casks on a rack, bottles
  display_shellfish  market-table display: a tray of mussels and a tray of scallops
  trade_post         harbour customs shed: loft door and hoist on the gable, lean-to, goods, flagpole

Everything (walls with real holes, roof tiles, doors, the UV rules, the contact-shading bake, the
export with shared outside textures) comes from buildings.py. This file adds the four models, a
few flat-colour materials, louvred shutters, doors that stand open and a cask with two heads.
No new texture files.

Blender axes: X right, front faces -Y (= +Z in Godot), Z up.

Run:  python3 tools/kit/props/buildings2.py [--only osteria,trade_post]
Writes godot/kit/props/buildings/{osteria,cellar_door,display_shellfish,trade_post}.glb and
godot/data/kit_buildings2.json. New files only.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import buildings as B  # noqa: E402  (imports bpy first)
from buildings import (BPart, M, PI, arc, bars, barrel, beam, blob, blocks, coppo_slope, crate, door_notch,  # noqa: E402
                       finish, frame, lash, outline, plank_door, plinth, pole, prism, quoins, ragged, rect,
                       ridge_tiles, rod, sack, seg_arc, shutter, vring, wall_poly, wf_back, wf_front, wf_left,
                       wf_right)
import common as C  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

GROUP = "buildings2"
MANIFEST = os.path.join(C.GODOT, "data", "kit_buildings2.json")

# ---------------------------------------------------------------- materials added by this pack
# (no new texture files: flat colours, or a shared texture with another colour factor)
_DH = "../dockhouse/dockhouse_Dock%s_%s.jpg"
NEW_MATS = {
    "BldWicker":  dict(c=_DH % ("Rope", "c"), n=_DH % ("Rope", "n"), rough=0.9, tile=0.22, src="Rope001",
                       factor=(0.92, 0.74, 0.46)),
    "BldPlasterAmber": dict(B._PL, factor=(0.84, 0.50, 0.22)),
    "BldVine":    dict(factor=(0.13, 0.26, 0.05), rough=0.75, tile=1.0, src="flat colour (vine leaves)", double=True),
    "BldGrape":   dict(factor=(0.09, 0.035, 0.11), rough=0.45, tile=1.0, src="flat colour (dark grapes)"),
    "BldBottle":  dict(factor=(0.025, 0.075, 0.035), rough=0.18, tile=1.0, src="flat colour (green bottle glass)"),
    "BldMussel":  dict(factor=(0.022, 0.028, 0.06), rough=0.32, tile=1.0, src="flat colour (mussel shell)"),
    "BldScallop": dict(factor=(0.86, 0.62, 0.47), rough=0.6, tile=1.0, src="flat colour (scallop shell)", double=True),
    "BldSeaweed": dict(factor=(0.07, 0.13, 0.035), rough=0.4, tile=1.0, src="flat colour (seaweed)", double=True),
    "BldLemon":   dict(factor=(0.86, 0.66, 0.06), rough=0.55, tile=1.0, src="flat colour (lemon)"),
}
B.MATS.update(NEW_MATS)


# ================================================================ helpers

def quad(p, slot, pts, nrm, m=None):
    """One flat face through pts, turned to face `nrm`."""
    a, b, c = Vector(pts[0]), Vector(pts[1]), Vector(pts[2])
    idx = list(range(len(pts)))
    if (b - a).cross(c - a).dot(Vector(nrm)) < 0:
        idx.reverse()
    p.add(slot, pts, [tuple(idx)], m=m)


def room(p, m, lo, hi, wall, tone=0.5):
    """What is seen through an open door: the inside of a box (back, sides, floor, ceiling), with
    the face at y = lo[1] left open."""
    (xa, ya, za), (xb, yb, zb) = lo, hi
    p.tone = tone
    quad(p, wall, [(xa, yb, za), (xb, yb, za), (xb, yb, zb), (xa, yb, zb)], (0, -1, 0), m)
    quad(p, wall, [(xa, ya, za), (xa, yb, za), (xa, yb, zb), (xa, ya, zb)], (1, 0, 0), m)
    quad(p, wall, [(xb, ya, za), (xb, yb, za), (xb, yb, zb), (xb, ya, zb)], (-1, 0, 0), m)
    p.tone = tone * 0.8
    quad(p, "BldStoneDark", [(xa, ya, za), (xb, ya, za), (xb, yb, za), (xa, yb, za)], (0, 0, 1), m)
    quad(p, "BldTimberDark", [(xa, ya, zb), (xb, ya, zb), (xb, yb, zb), (xa, yb, zb)], (0, 0, -1), m)
    p.tone = None


def leaf_m(m, hx, yh, ang, sgn):
    """Frame of a door or shutter leaf hung at x = hx in wall frame m. The leaf is built from its
    hinge towards sgn * x with its outer face at y = -t; `ang` (degrees) swings it outwards."""
    return (m or Matrix()) @ Matrix.Translation((hx, yh, 0)) @ Matrix.Rotation(math.radians(-sgn * ang), 4, "Z")


def persiana(p, lm, w, sgn, z0, z1, rng, slot="BldDoorGreen", t=0.035, pitch=0.085):
    """One louvred shutter leaf (persiana): stiles, three rails and sloping slats."""
    xa, xb = sorted((0.0, sgn * w))
    st = 0.05
    p.tone = 1.0 + rng.uniform(-0.1, 0.06)
    tone = p.tone
    p.box(slot, (xa, -t, z0), (xa + st, 0, z1), m=lm)
    p.box(slot, (xb - st, -t, z0), (xb, 0, z1), m=lm)
    zm = (z0 + z1) / 2
    for za, zb in ((z0, z0 + 0.07), (zm - 0.03, zm + 0.03), (z1 - 0.06, z1)):
        p.box(slot, (xa + st, -t, za), (xb - st, 0, zb), m=lm)
    for za, zb in ((z0 + 0.07, zm - 0.03), (zm + 0.03, z1 - 0.06)):
        n = max(1, round((zb - za) / pitch))
        for k in range(n):
            zc = za + (zb - za) * (k + 0.5) / n
            hh = (zb - za) / n * 0.62
            p.tone = tone * (0.86 + 0.1 * (k % 2))
            vs = [(xa + st, -t + 0.003, zc - hh), (xb - st, -t + 0.003, zc - hh), (xb - st, -0.003, zc + hh), (xa + st, -0.003, zc + hh)]
            p.add(slot, vs, [(0, 1, 2, 3)], m=lm)
            p.add(slot, vs, [(3, 2, 1, 0)], m=lm)
    p.tone = tone
    p.tone = None


def door_leaf(p, lm, w, sgn, z0, top, rng, slot="BldTimber", t=0.045, brace=True):
    """One plank door leaf built from its hinge: boards, two ledges and a brace on the inside,
    iron straps on the outside. top(local x) -> height of the leaf there."""
    xa, xb = sorted((0.0, sgn * w))
    n = max(2, round(w / 0.17))
    for k in range(n):
        a = xa + (xb - xa) * k / n + 0.004
        b = xa + (xb - xa) * (k + 1) / n - 0.004
        mid = (a + b) / 2
        p.tone = 1.0 + rng.uniform(-0.14, 0.09)
        prism(p, slot, [(a, z0), (b, z0), (b, max(top(b), z0 + 0.05)), (mid, max(top(mid), z0 + 0.05)), (a, max(top(a), z0 + 0.05))],
              -t, 0.0, lm)
    low = min(top(xa + 0.02), top(xb - 0.02))
    zl = (z0 + 0.22, low - 0.2)
    p.tone = 0.88
    for zz in zl:
        p.box(slot, (xa + 0.04, 0.0, zz - 0.06), (xb - 0.04, 0.03, zz + 0.06), bevel=0.006, m=lm)
    if brace:
        a = Vector((xa + 0.08 if sgn > 0 else xb - 0.08, 0.015, zl[0] + 0.06))
        b = Vector((xb - 0.08 if sgn > 0 else xa + 0.08, 0.015, zl[1] - 0.06))
        beam(p, slot, lm @ a, lm @ b, 0.03, 0.1, bevel=0.0)
    p.tone = None
    for zz in zl:
        ha, hb = (xa, xa + w * 0.7) if sgn > 0 else (xb - w * 0.7, xb)
        p.box("BldIron", (ha, -t - 0.012, zz - 0.028), (hb, -t, zz + 0.028), m=lm)
        hx = xa if sgn > 0 else xb
        rod(p, "BldIron", lm @ Vector((hx, -t - 0.012, zz - 0.07)), lm @ Vector((hx, -t - 0.012, zz + 0.07)), 0.016, segs=6)


def cask(p, m, rng, h=0.8, r=0.3, segs=14, slot="BldTimber", tap=False):
    """Wine cask along +Z from 0 to h with both heads set in (so it can lie on its side)."""
    prof = [(r * 0.82, 0), (r * 0.94, h * 0.18), (r, h * 0.5), (r * 0.94, h * 0.82), (r * 0.82, h)]
    p.tone = 1.0 + rng.uniform(-0.08, 0.06)
    p.lathe(slot, prof, segs=segs, m=m, rfn=lambda i, j, a, rr: rr * (1.0 - 0.014 * (i % 2)))
    ri, d = r * 0.79, 0.035
    p.lathe(slot, [(ri, d), (ri, 0.0)], segs=segs, m=m, smooth=False)                 # inside of the rims
    p.lathe(slot, [(ri, h), (ri, h - d)], segs=segs, m=m, smooth=False)
    ring = [(ri * math.cos(2 * PI * i / segs), ri * math.sin(2 * PI * i / segs)) for i in range(segs)]
    p.tone = 0.9 + rng.uniform(-0.05, 0.05)
    p.add(slot, [(x, y, h - d) for x, y in ring], [tuple(range(segs))], m=m)
    p.add(slot, [(x, y, d) for x, y in ring], [tuple(reversed(range(segs)))], m=m)
    for i, (r0, z0) in enumerate(((ri, 0.0), (ri, h))):                                        # rim tops
        r1 = r * 0.82
        vs = [(rr * math.cos(2 * PI * k / segs), rr * math.sin(2 * PI * k / segs), z0) for k in range(segs) for rr in (r0, r1)]
        fs = [(2 * k, 2 * k + 1, 2 * ((k + 1) % segs) + 1, 2 * ((k + 1) % segs)) for k in range(segs)]
        if i == 0:
            fs = [tuple(reversed(f)) for f in fs]
        p.add(slot, vs, fs, m=m)
    p.tone = None
    for zf in (0.09, 0.28, 0.72, 0.91):
        rr = r * (0.82 + 0.18 * math.sin(PI * zf)) + 0.004
        p.cyl("BldIron", rr, 0.04, segs=segs, m=m @ Matrix.Translation((0, 0, h * zf - 0.02)), cap=(False, False))
    p.cyl(slot, 0.028, 0.03, segs=6, m=m @ M((r * 0.99, 0, h * 0.5), (0, 90, 0)))            # bung
    if tap:
        rod(p, "BldTimberDark", m @ Vector((0, -ri * 0.6, h - d)), m @ Vector((0, -ri * 0.6, h + 0.1)), 0.018, segs=6)
        rod(p, "BldTimberDark", m @ Vector((-0.04, -ri * 0.6, h + 0.07)), m @ Vector((0.04, -ri * 0.6, h + 0.07)), 0.012, segs=5)


def bottle(p, at, rng, s=1.0, slot="BldBottle", cork=True):
    mt = Matrix.Translation(Vector(at)) @ Matrix.Rotation(rng.uniform(0, 6), 4, "Z")
    prof = [(0.0, 0.0), (0.041, 0.0), (0.042, 0.17), (0.03, 0.215), (0.014, 0.25), (0.014, 0.305)]
    p.tone = 1.0 + rng.uniform(-0.15, 0.25)
    p.lathe(slot, [(r * s, z * s) for r, z in prof], segs=7, m=mt)
    p.tone = None
    if cork:
        p.cyl("BldSack", 0.011 * s, 0.022 * s, segs=6, m=mt @ Matrix.Translation((0, 0, 0.3 * s)))


def demijohn(p, at, rng, s=1.0):
    """A damigiana: big green glass bottle in a wicker jacket."""
    mt = Matrix.Translation(Vector(at))
    wick = [(0.0, 0.0), (0.15, 0.0), (0.19, 0.04), (0.215, 0.16), (0.2, 0.27), (0.14, 0.345), (0.085, 0.375)]
    p.lathe("BldWicker", [(r * s, z * s) for r, z in wick], segs=12, m=mt,
            rfn=lambda i, j, a, rr: rr * (1.0 + (0.018 if (i + j) % 2 else 0.0)))
    glass = [(0.082, 0.37), (0.05, 0.42), (0.036, 0.47), (0.036, 0.53), (0.045, 0.535), (0.045, 0.55), (0.0, 0.55)]
    p.lathe("BldBottle", [(r * s, z * s) for r, z in glass], segs=10, m=mt)
    p.cyl("BldSack", 0.028 * s, 0.03 * s, segs=6, m=mt @ Matrix.Translation((0, 0, 0.55 * s)))
    for sd in (-1, 1):                                     # two wicker handles
        pts = [(sd * 0.15 * s, 0, 0.33 * s), (sd * 0.2 * s, 0, 0.37 * s), (sd * 0.2 * s, 0, 0.3 * s), (sd * 0.185 * s, 0, 0.26 * s)]
        p.sweep("BldWicker", pts, radius=0.012 * s, segs=4, m=mt, caps=False)


def jug(p, at, rng, s=1.0, slot="BldCoppo"):
    mt = Matrix.Translation(Vector(at)) @ Matrix.Rotation(rng.uniform(0, 6), 4, "Z")
    prof = [(0.0, 0.0), (0.05, 0.0), (0.075, 0.06), (0.07, 0.12), (0.042, 0.17), (0.05, 0.2), (0.042, 0.2), (0.036, 0.17)]
    p.tone = 1.1
    p.lathe(slot, [(r * s, z * s) for r, z in prof], segs=9, m=mt)
    p.sweep(slot, [(0.07 * s, 0, 0.12 * s), (0.11 * s, 0, 0.15 * s), (0.1 * s, 0, 0.19 * s), (0.048 * s, 0, 0.19 * s)],
            radius=0.009 * s, segs=4, m=mt, caps=False)
    p.tone = None
    p.lathe("BldDark", [(0.0, 0.165 * s), (0.036 * s, 0.165 * s)], segs=9, m=mt, smooth=False)


def cup(p, at, slot="BldCoppo"):
    mt = Matrix.Translation(Vector(at))
    p.tone = 1.15
    p.lathe(slot, [(0.0, 0.0), (0.024, 0.0), (0.034, 0.065), (0.028, 0.065), (0.022, 0.012), (0.0, 0.012)], segs=7, m=mt)
    p.tone = None


def table(p, c, L, Wd, h, rng, along="x", slot="BldTimber", trestle=True):
    """Plain plank table centred at c (ground level): three boards on two trestles or four legs."""
    rot = 0 if along == "x" else 90
    mt = M((c[0], c[1], c[2] if len(c) > 2 else 0.0), (0, 0, rot))
    for k in range(3):
        p.tone = 1.0 + rng.uniform(-0.1, 0.08)
        p.box(slot, (-L / 2, -Wd / 2 + Wd * k / 3 + 0.004, h - 0.04), (L / 2, -Wd / 2 + Wd * (k + 1) / 3 - 0.004, h), m=mt)
    p.tone = 0.9
    for sx in (-1, 1):
        x = sx * (L / 2 - 0.22)
        p.box(slot, (x - 0.03, -Wd / 2 + 0.03, h - 0.1), (x + 0.03, Wd / 2 - 0.03, h - 0.04), m=mt)
        for sy in (-1, 1):
            if trestle:
                beam(p, slot, mt @ Vector((x, sy * (Wd / 2 - 0.02), 0.0)), mt @ Vector((x, sy * 0.08, h - 0.07)), 0.055, 0.055, bevel=0.0)
            else:
                p.box(slot, (x - 0.035, sy * (Wd / 2 - 0.09) - 0.035, 0.0), (x + 0.035, sy * (Wd / 2 - 0.09) + 0.035, h - 0.04), m=mt)
        if trestle:
            p.box(slot, (x - 0.02, -Wd / 2 + 0.16, 0.26), (x + 0.02, Wd / 2 - 0.16, 0.32), m=mt)
    if trestle:
        p.box(slot, (-L / 2 + 0.22, -0.02, 0.26), (L / 2 - 0.22, 0.02, 0.32), m=mt)
    p.tone = None


def bench(p, c, L, rng, along="x", h=0.45, w=0.26, slot="BldTimber"):
    mt = M((c[0], c[1], 0.0), (0, 0, 0 if along == "x" else 90))
    p.tone = 1.0 + rng.uniform(-0.1, 0.06)
    p.box(slot, (-L / 2, -w / 2, h - 0.04), (L / 2, w / 2, h), m=mt)
    p.tone = 0.88
    for sx in (-1, 1):
        x = sx * (L / 2 - 0.2)
        p.box(slot, (x - 0.02, -w / 2 + 0.02, 0.0), (x + 0.02, w / 2 - 0.02, h - 0.04), m=mt)
    p.box(slot, (-L / 2 + 0.2, -0.015, h - 0.2), (L / 2 - 0.2, 0.015, h - 0.12), m=mt)
    p.tone = None


def vine_leaf(p, c, n, rng, s=0.075, slot="BldVine"):
    """One vine leaf: a diamond folded a little along its middle (two triangles)."""
    n = Vector(n).normalized()
    u = n.orthogonal().normalized()
    u = (Matrix.Rotation(rng.uniform(0, 2 * PI), 3, n) @ u)
    v = n.cross(u)
    c = Vector(c)
    s *= rng.uniform(0.8, 1.25)
    f = n * s * rng.uniform(-0.35, -0.05)
    vs = [c + u * s, c + v * s * 0.85 + f, c - u * s * 0.9, c - v * s * 0.85 + f]
    p.tone = rng.uniform(0.6, 1.5)
    p.add(slot, vs, [(0, 1, 2), (0, 2, 3)], smooth=True)
    p.tone = None


def window(p, m, x, w, z0, z1, rng, mode="open", face=-0.02, glass=True, sill=True):
    """Dressing for a rectangular window hole: dark glass with painted glazing bars, a stone sill
    and louvred shutters: 'open' flat on the wall, 'closed' in the opening, 'ajar' one leaf swung."""
    xa, xb = x - w / 2, x + w / 2
    if glass:
        p.box("BldGlass", (xa - 0.02, 0.2, z0), (xb + 0.02, 0.22, z1), m=m)
        if mode != "closed":
            p.box("BldPlasterWhite", (x - 0.022, 0.17, z0), (x + 0.022, 0.2, z1), m=m)
            p.box("BldPlasterWhite", (xa, 0.17, z0 + (z1 - z0) * 0.62 - 0.02), (xb, 0.2, z0 + (z1 - z0) * 0.62 + 0.02), m=m)
    if sill:
        p.box("BldStone", (xa - 0.1, -0.1, z0 - 0.08), (xb + 0.1, 0.12, z0), bevel=0.012, m=m)
    t = 0.035
    if mode == "open":
        yh = face - t - 0.014
        persiana(p, leaf_m(m, xa, yh, rng.uniform(168, 177), 1), w / 2, 1, z0, z1, rng)
        persiana(p, leaf_m(m, xb, yh, rng.uniform(168, 177), -1), w / 2, -1, z0, z1, rng)
    elif mode in ("closed", "ajar"):
        yh = 0.07
        persiana(p, leaf_m(m, xa, yh, 0, 1), w / 2 - 0.004, 1, z0 + 0.005, z1 - 0.005, rng)
        persiana(p, leaf_m(m, xb, yh, 38 if mode == "ajar" else 0, -1), w / 2 - 0.004, -1, z0 + 0.005, z1 - 0.005, rng)


def coppo_slope2(p, mt, width, run, rng, slot="BldCoppo", px=0.25, cl=0.42, na=3):
    """buildings.coppo_slope with `na` faces across each tile instead of four (saves a quarter of
    the roof's triangles; the tiles are the same size and laid the same way)."""
    ncol = max(1, round(width / px))
    px = width / ncol
    ncr = max(1, round(run / cl))
    cl = run / ncr
    p.tone = 0.58
    p.add(slot, [(0, 0, 0.014), (width, 0, 0.014), (width, run, 0.014), (0, run, 0.014)], [(0, 1, 2, 3)], m=mt)
    for c in range(ncol):
        xc = (c + 0.5) * px
        for j in range(ncr):
            yu = max(0.0, j * cl - 0.05)
            yl = (j + 1) * cl + (0.0 if j < ncr - 1 else 0.03)
            ru, rl = 0.062, 0.085
            dx = rng.uniform(-0.008, 0.008)
            zl = 0.022 + rng.uniform(-0.003, 0.006)
            U = [(xc + dx * 0.3 + ru * math.cos(PI * i / na), yu, 0.012 + ru * 0.9 * math.sin(PI * i / na)) for i in range(na + 1)]
            Lw = [(xc + dx + rl * math.cos(PI * i / na), yl, zl + rl * 0.9 * math.sin(PI * i / na)) for i in range(na + 1)]
            Lw[0] = (Lw[0][0], yl, 0.012)
            Lw[na] = (Lw[na][0], yl, 0.012)
            p.tone = 1.0 + rng.uniform(-0.16, 0.12)
            p.add(slot, U + Lw, [(i, na + 1 + i, na + 2 + i, i + 1) for i in range(na)] + [tuple(reversed(range(na + 1, 2 * na + 2)))],
                  m=mt, smooth=True)
    p.tone = None
    p.box("BldTimber", (0, 0, -0.075), (width, run - 0.02, 0.0), m=mt)


def ext(pts, L, d=0.02):
    """Run a plaster outline d past both ends of its wall, so the coats of two walls meet at the corner."""
    return [((-d if x <= 1e-6 else (L + d if x >= L - 1e-6 else x)), z) for x, z in pts]


def rope(p, pts, r=0.013, segs=5):
    p.sweep("BldRope", [Vector(q) for q in pts], radius=r, segs=segs, caps=True)


def sag(a, b, drop, n=8):
    a, b = Vector(a), Vector(b)
    return [a.lerp(b, i / n) - Vector((0, 0, drop * 4 * (i / n) * (1 - i / n))) for i in range(n + 1)]


# ================================================================ osteria

def osteria(parent, rng):
    p = BPart("osteria")
    W, D, H, RISE, T, F1 = 6.0, 5.0, 5.8, 1.0, 0.4, 3.0
    x0, x1, y0, y1 = -W / 2, W / 2, -D / 2, D / 2
    plinth(p, x0, x1, y0, y1)
    mf, mr, mb, ml = wf_front(x0, y0), wf_right(x1, y0), wf_back(x1, y1), wf_left(x0, y1)
    mo = Matrix.Translation((0, -0.02, 0))
    DX, DW, DS = 2.05, 1.7, 1.75
    DR = DW / 2
    GW = (4.75, 0.9, 1.05, 2.25)                 # ground-floor window: x, width, sill, head
    U1, U2 = (1.5, 0.9, 3.85, 5.15), (4.5, 0.9, 3.85, 5.15)

    def hole(wn, g=0.0):
        return rect(wn[0] - wn[1] / 2 - g, wn[0] + wn[1] / 2 + g, wn[2] - g, wn[3] + g)
    kw = dict(rim=T, reveal=0.3, grid=0.9, skip_sides=True, rim_slot="BldPlasterWhite")
    pk = dict(rim=0.02, reveal=0.02, grid=0.9, skip_bottom=False)
    # ---- front: rubble wall, then the plaster as a thin layer that stops in a ragged line above
    #      the stone foot and has one bare patch
    wall_poly(p, "BldRubble", outline(W, H, doors=[door_notch(DX, DW, DS, "arch")]), [hole(GW), hole(U1), hole(U2)], m=mf, **kw)
    notch = door_notch(DX, DW + 0.5, DS, "arch", z0=0.66)
    pts = [(0.0, 1.15)] + notch + [(W, 1.05), (W, H), (0.0, H)]
    flags = [1] + [0] * (len(notch) - 1) + [1, 0, 0, 0]
    wall_poly(p, "BldPlasterAmber", ragged(ext(pts, W), rng, flags), [hole(GW), hole(U1), hole(U2)],
              m=mf @ mo, **pk)
    # ---- right side (gable): a small barred window below, a shuttered one above
    RG, RU = (1.5, 0.6, 1.35, 2.0), (2.5, 0.9, 3.85, 5.15)
    wall_poly(p, "BldRubble", outline(D, H, gable=RISE), [hole(RG), hole(RU)], m=mr, **kw)
    wall_poly(p, "BldPlasterAmber", ragged(ext([(0.0, 1.05), (1.3, 0.6), (3.5, 0.74), (D, 1.5), (D, H), (D / 2, H + RISE), (0, H)], D), rng,
                                             [1, 1, 1, 0, 0, 0, 0]),
              [hole(RG), hole(RU)], m=mr @ mo, **pk)
    # ---- back: a plain door and one window
    BD, BU, BU2, BG = (4.5, 0.95, 2.0), (1.7, 0.9, 3.85, 5.15), (4.4, 0.9, 3.85, 5.15), (2.0, 0.6, 1.4, 2.05)
    wall_poly(p, "BldRubble", outline(W, H, doors=[door_notch(BD[0], BD[1], BD[2], "flat")]), [hole(BU), hole(BU2), hole(BG)], m=mb, **kw)
    notch = door_notch(BD[0], BD[1] + 0.3, BD[2] + 0.2, "flat", z0=0.7)
    pts = [(0.0, 1.5)] + [(1.6, 0.62)] + notch + [(W, 0.95), (W, H), (0.0, H)]
    flags = [1, 1] + [0] * (len(notch) - 1) + [1, 0, 0, 0]
    wall_poly(p, "BldPlasterAmber", ragged(ext(pts, W), rng, flags), [hole(BU), hole(BU2), hole(BG)], m=mb @ mo, **pk)
    # ---- left side (gable)
    LU = (2.5, 0.9, 3.85, 5.15)
    wall_poly(p, "BldRubble", outline(D, H, gable=RISE), [hole(LU)], m=ml, **kw)
    wall_poly(p, "BldPlasterAmber", ragged(ext([(0.0, 0.95), (1.4, 0.62), (3.4, 0.7), (D, 1.25), (D, H), (D / 2, H + RISE), (0, H)], D), rng,
                                             [1, 1, 1, 0, 0, 0, 0]),
              [hole(LU)], m=ml @ mo, **pk)
    # ---- painted band between the floors, round all four sides
    for m, L in ((mf, W), (mr, D), (mb, W), (ml, D)):
        p.tone = 1.0
        p.box("BldPlasterCream", (-0.05, -0.055, F1 - 0.06), (L + 0.05, -0.015, F1 + 0.1), m=m)
    p.tone = None
    # ---- the arched door: stone arch and jambs, plank leaves standing open flat against the wall
    vring(p, "BldStone", DX, DS, DR, DR + 0.3, 0, PI, 11, mf, rng=rng, alt=0.05)
    blocks(p, "BldStone", mf, DX - DR - 0.15, 0.0, DS, 0.3, rng, side=-1, bevel=0.0)      # (the open leaves hide most of these)
    blocks(p, "BldStone", mf, DX + DR + 0.15, 0.0, DS, 0.3, rng, side=1, bevel=0.0)

    def dtop(xx):
        return DS + math.sqrt(max(DR * DR - (xx - DX) ** 2, 0.0)) - 0.015
    yh = -0.03 - 0.045 - 0.03
    door_leaf(p, leaf_m(mf, DX - DR + 0.01, yh, 163, 1), DR - 0.015, 1, 0.1, lambda lx: dtop(DX - DR + 0.01 + lx), rng, slot="BldDoorGreen")
    door_leaf(p, leaf_m(mf, DX + DR - 0.01, yh, 171, -1), DR - 0.015, -1, 0.1, lambda lx: dtop(DX + DR - 0.01 + lx), rng, slot="BldDoorGreen")
    room(p, mf, (DX - 1.45, T - 0.01, 0.06), (DX + 1.45, T + 1.5, 2.8), "BldPlasterCream", tone=0.62)
    cask(p, mf @ M((DX - 0.75, T + 1.15, 0.5), (90, 0, 0)), rng, h=0.75, r=0.3, segs=12)     # a cask on a stand inside
    p.box("BldTimberDark", (DX - 1.15, T + 0.5, 0.06), (DX - 0.35, T + 1.1, 0.22), m=mf)
    p.box("BldTimberDark", (DX + 0.2, T + 1.2, 0.95), (DX + 1.4, T + 1.5, 1.0), m=mf)           # a shelf with a jug
    jug(p, mf @ Vector((DX + 0.6, T + 1.35, 1.0)), rng)
    p.box("BldStone", (DX - DR - 0.25, -0.42, -0.3), (DX + DR + 0.25, T * 0.6, 0.08), bevel=0.02, m=mf)   # threshold
    # ---- windows
    window(p, mf, *GW, rng, mode="open")
    window(p, mf, *U1, rng, mode="ajar")
    window(p, mf, *U2, rng, mode="open")
    window(p, mr, *RU, rng, mode="closed")
    window(p, mb, *BU, rng, mode="closed")
    window(p, mb, *BU2, rng, mode="ajar")
    for mm, wn in ((mb, BG),):
        p.box("BldDark", (wn[0] - wn[1] / 2 - 0.02, 0.26, wn[2]), (wn[0] + wn[1] / 2 + 0.02, 0.28, wn[3]), m=mm)
        bars(p, mm, wn[0], wn[2], wn[1], wn[3] - wn[2], y=0.1, nv=3, nh=1)
        p.box("BldStone", (wn[0] - wn[1] / 2 - 0.1, -0.09, wn[2] - 0.08), (wn[0] + wn[1] / 2 + 0.1, 0.12, wn[2]), bevel=0.012, m=mm)
    window(p, ml, *LU, rng, mode="open")
    xa, xb = RG[0] - RG[1] / 2, RG[0] + RG[1] / 2
    p.box("BldDark", (xa - 0.02, 0.26, RG[2]), (xb + 0.02, 0.28, RG[3]), m=mr)
    bars(p, mr, RG[0], RG[2], RG[1], RG[3] - RG[2], y=0.1, nv=3, nh=1)
    p.box("BldStone", (xa - 0.1, -0.09, RG[2] - 0.08), (xb + 0.1, 0.12, RG[2]), bevel=0.012, m=mr)
    plank_door(p, mb, BD[0], BD[1], 0.05, BD[2], rng, slot="BldDoorGreen", recess=0.22, leaves=1, ledges=3)
    p.box("BldStone", (BD[0] - BD[1] / 2 - 0.14, -0.05, BD[2]), (BD[0] + BD[1] / 2 + 0.14, 0.2, BD[2] + 0.2), bevel=0.012, m=mb)
    p.box("BldStone", (BD[0] - BD[1] / 2 - 0.1, -0.3, -0.3), (BD[0] + BD[1] / 2 + 0.1, 0.2, 0.06), bevel=0.02, m=mb)
    # ---- sign bracket: iron arm with a scroll brace, a plain painted board hanging from it
    sx = 3.3
    rod(p, "BldIron", mf @ Vector((sx, 0.0, 3.62)), mf @ Vector((sx, -0.86, 3.62)), 0.016, segs=6)
    curl = [(sx, -0.02, 3.3), (sx, -0.2, 3.36), (sx, -0.42, 3.52), (sx, -0.5, 3.6), (sx, -0.44, 3.6), (sx, -0.4, 3.56)]
    p.sweep("BldIron", curl, radius=0.011, segs=5, m=mf)
    p.sphere("BldIron", 0.03, segs=6, rings=4, m=mf @ Matrix.Translation((sx, -0.87, 3.62)))
    for yy in (-0.74, -0.3):
        rod(p, "BldIron", mf @ Vector((sx, yy, 3.62)), mf @ Vector((sx, yy, 3.5)), 0.007, segs=4, cap=(False, False))
    p.box("BldTimberDark", (sx - 0.018, -0.82, 3.12), (sx + 0.018, -0.22, 3.5), bevel=0.006, m=mf)
    for sd in (-1, 1):
        xa, xb = sorted((sx + sd * 0.018, sx + sd * 0.023))
        p.box("BldPlasterCream", (xa, -0.78, 3.16), (xb, -0.26, 3.46), m=mf)
        xa, xb = sorted((sx + sd * 0.023, sx + sd * 0.027))
        p.box("BldCloth", (xa, -0.6, 3.25), (xb, -0.44, 3.37), m=mf)      # a plain red lozenge, no lettering
    # ---- roof: low pitch, rows of coppi, rafter ends under the eaves, a chimney
    zr = H + RISE
    pitch = math.atan2(RISE, D / 2)
    for s in (-1, 1):
        mt, width = frame((x0 - 0.3, 0, zr), (x1 + 0.3, 0, zr), (0, s), pitch)
        run = (D / 2 + 0.45) / math.cos(pitch)
        coppo_slope2(p, mt, width, run, rng, px=0.26, cl=0.44)
        k = 0.3
        while k < width - 0.2:
            p.tone = 1.0 + rng.uniform(-0.1, 0.06)
            p.box("BldTimber", (k - 0.045, run - 0.85, -0.2), (k + 0.045, run - 0.04, -0.075), m=mt)
            k += 0.6
        p.tone = None
    ridge_tiles(p, (x0 - 0.32, 0, zr + 0.06), (x1 + 0.32, 0, zr + 0.06), rng)
    cx, cy = -1.9, 0.95
    p.box("BldPlasterAmber", (cx - 0.27, cy - 0.24, zr - 0.75), (cx + 0.27, cy + 0.24, zr + 0.42))
    p.box("BldStone", (cx - 0.32, cy - 0.29, zr + 0.42), (cx + 0.32, cy + 0.29, zr + 0.48), bevel=0.01)
    for sx_, sy_ in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        p.box("BldCoppo", (cx + sx_ * 0.2 - 0.06, cy + sy_ * 0.17 - 0.06, zr + 0.48), (cx + sx_ * 0.2 + 0.06, cy + sy_ * 0.17 + 0.06, zr + 0.66))
    p.box("BldDark", (cx - 0.14, cy - 0.11, zr + 0.481), (cx + 0.14, cy + 0.11, zr + 0.49))
    p.box("BldStoneDark", (cx - 0.36, cy - 0.33, zr + 0.66), (cx + 0.36, cy + 0.33, zr + 0.71), bevel=0.01)
    # ---- in front: a cask by the door, a vine pergola over a table and two benches
    cask(p, M((x0 + 3.28, y0 - 0.5, 0.0), (0, 0, 40)), rng, h=0.95, r=0.33, tap=True)
    jug(p, (x0 + 3.2, y0 - 0.52, 0.95 - 0.035), rng, s=0.9)
    PXA, PXB, PYF, PYB, PZ = 0.9, 2.7, y0 - 1.9, y0 - 0.2, 2.5
    for px, py in ((PXA, PYF), (PXB, PYF), (PXA, PYB), (PXB, PYB)):
        pole(p, (px, py, -0.6), (px, py, PZ + 0.02), 0.06, rng, taper=0.9)
    for px in (PXA, PXB):
        pole(p, (px + 0.0, y0 - 0.04, PZ + 0.06), (px, PYF - 0.2, PZ + 0.06), 0.055, rng, taper=0.9)
        lash(p, (px, PYF, PZ + 0.0), (0, 0, 1), 0.07, rng, turns=2)
    ncr = 6
    for k in range(ncr):
        py = PYB - 0.05 + (PYF + 0.1 - PYB) * k / (ncr - 1)
        pole(p, (PXA - 0.3, py, PZ + 0.15 + rng.uniform(-0.01, 0.01)), (PXB + 0.3, py + rng.uniform(-0.04, 0.04), PZ + 0.15), 0.033, rng, taper=0.8, segs=6)
    # the vine: a stem up the front right post, arms along the top, leaves, a few bunches
    stem = []
    for i in range(15):
        t = i / 14
        a = t * 5.2
        stem.append((PXB + 0.085 * math.cos(a) + 0.02, PYF + 0.085 * math.sin(a) - 0.01, 0.0 + (PZ + 0.18) * t))
    p.tone = 0.72
    p.sweep("BldTimberDark", stem, radius=lambda t: 0.034 - 0.014 * t, segs=5)
    for arm in ([(PXB, PYF, PZ + 0.2), (PXB - 0.7, PYF + 0.35, PZ + 0.22), (PXB - 1.5, PYF + 0.6, PZ + 0.2), (PXA, PYF + 1.0, PZ + 0.21)],
                [(PXB, PYF, PZ + 0.2), (PXB - 0.2, PYF + 0.8, PZ + 0.22), (PXB - 0.5, PYF + 1.5, PZ + 0.2), (PXB - 1.2, PYB - 0.1, PZ + 0.21)]):
        p.sweep("BldTimberDark", arm, radius=lambda t: 0.02 - 0.01 * t, segs=4)
    p.tone = None
    for _ in range(30):                                   # leaves in bunches over the top
        cc = Vector((rng.uniform(PXA - 0.25, PXB + 0.25), rng.uniform(PYF - 0.12, PYB + 0.05), PZ + 0.24))
        for _k in range(11):
            c = cc + Vector((rng.gauss(0, 0.15), rng.gauss(0, 0.15), rng.uniform(-0.04, 0.12)))
            c.x, c.y = min(max(c.x, PXA - 0.42), PXB + 0.42), max(c.y, PYF - 0.3)
            vine_leaf(p, c, (rng.uniform(-0.7, 0.7), rng.uniform(-0.7, 0.7), 1.0), rng)
    for _ in range(70):                                   # leaves hanging over the edges and down the post
        side = rng.random()
        if side < 0.45:
            c = (rng.uniform(PXA - 0.35, PXB + 0.35), PYF - 0.26 + rng.uniform(-0.05, 0.05), PZ + 0.2 - rng.uniform(0.0, 0.36))
            n = (rng.uniform(-0.4, 0.4), -1.0, rng.uniform(0.0, 0.7))
        elif side < 0.7:
            c = (PXB + 0.36 + rng.uniform(-0.06, 0.06), rng.uniform(PYF - 0.3, PYB), PZ + 0.2 - rng.uniform(0.0, 0.34))
            n = (1.0, rng.uniform(-0.4, 0.4), rng.uniform(0.0, 0.7))
        else:
            z = rng.uniform(0.7, PZ)
            a = rng.uniform(0, 2 * PI)
            c = (PXB + 0.13 * math.cos(a), PYF + 0.13 * math.sin(a), z)
            n = (math.cos(a), math.sin(a), 0.5)
        vine_leaf(p, c, n, rng)
    for _ in range(6):
        c = Vector((rng.uniform(PXA, PXB), rng.uniform(PYF, PYB - 0.3), PZ - 0.06))
        ph = rng.uniform(0, 6)
        p.tone = rng.uniform(0.8, 1.3)
        p.sphere("BldGrape", (0.05, 0.05, 0.085), segs=6, rings=4, m=Matrix.Translation(c),
                 deform=lambda d: (1.0 + 0.16 * math.sin(d.x * 9 + ph) * math.cos(d.y * 9)) * (1.0 - 0.4 * max(-d.z, 0.0)))
        p.tone = None
        rod(p, "BldTimberDark", c + Vector((0, 0, 0.07)), c + Vector((0, 0, 0.2)), 0.006, segs=4, cap=(False, False))
    tc = ((PXA + PXB) / 2, (PYF + PYB) / 2 - 0.05)
    table(p, tc, 1.6, 0.72, 0.76, rng)
    bench(p, (tc[0], tc[1] - 0.56), 1.5, rng)
    bench(p, (tc[0] + 0.05, tc[1] + 0.56), 1.5, rng)
    jug(p, (tc[0] - 0.2, tc[1] + 0.05, 0.76), rng)
    bottle(p, (tc[0] + 0.25, tc[1] - 0.1, 0.76), rng)
    cup(p, (tc[0] - 0.45, tc[1] - 0.2, 0.76))
    cup(p, (tc[0] + 0.05, tc[1] + 0.22, 0.76))
    cup(p, (tc[0] + 0.5, tc[1] + 0.12, 0.76))
    return finish(p, parent, rng)


# ================================================================ cellar door (prop)

def cellar_door(parent, rng):
    p = BPart("cellar_door")
    DW, DS, RISE_A = 1.4, 0.95, 0.5
    arcp, cz, R, ha = seg_arc(0.0, DW, DS, RISE_A, 10)
    # the dark of the cellar (first, so the one material Godot leaves without vertex shading is this one)
    prism(p, "BldDark", [(-DW / 2 - 0.02, 0.0), (DW / 2 + 0.02, 0.0)] + seg_arc(0.0, DW + 0.04, DS, RISE_A + 0.01, 10)[0], -0.02, 0.0)
    # stone surround: arch stones and jamb blocks, closed all round (it is a free-standing prop)
    vring(p, "BldStone", 0.0, cz, R, R + 0.25, PI / 2 - ha, PI / 2 + ha, 9, None, y0=-0.25, y1=0.0, rng=rng, alt=0.05, closed=True)
    blocks(p, "BldStone", None, -DW / 2 - 0.125, 0.0, DS, 0.25, rng, h=0.32, y0=-0.25, y1=0.0, alt=0.04, side=-1, bevel=0.014)
    blocks(p, "BldStone", None, DW / 2 + 0.125, 0.0, DS, 0.25, rng, h=0.32, y0=-0.25, y1=0.0, alt=0.04, side=1, bevel=0.014)
    p.tone = 0.92
    p.box("BldStone", (-DW / 2 - 0.3, -0.36, -0.2), (DW / 2 + 0.3, 0.0, 0.07), bevel=0.018)       # threshold slab
    p.tone = None

    def top(xx):
        return cz + math.sqrt(max(R * R - xx * xx, 0.0)) - 0.012
    yh = -0.085
    door_leaf(p, leaf_m(None, -DW / 2 + 0.008, yh, 27, 1), DW / 2 - 0.014, 1, 0.085, lambda lx: top(-DW / 2 + 0.008 + lx), rng,
              slot="BldDoorGreen")
    door_leaf(p, leaf_m(None, DW / 2 - 0.008, yh, 0, -1), DW / 2 - 0.014, -1, 0.085, lambda lx: top(DW / 2 - 0.008 + lx), rng,
              slot="BldDoorGreen")
    p.box("BldIron", (0.08, yh - 0.057, 0.68), (0.16, yh - 0.045, 0.82))
    ring = [(0.12 + 0.05 * math.cos(2 * PI * i / 10), yh - 0.072, 0.72 + 0.05 * math.sin(2 * PI * i / 10)) for i in range(10)]
    p.sweep("BldIron", ring, radius=0.008, segs=4, closed=True)
    # ---- two casks lying on a low rack, to +X
    RX0, RX1, YB, YF = 1.16, 2.62, -0.2, -0.62
    for yy in (YB, YF):
        p.tone = 0.9 + rng.uniform(-0.05, 0.05)
        p.box("BldTimberDark", (RX0, yy - 0.045, 0.1), (RX1, yy + 0.045, 0.19), bevel=0.008)
    for xx in (RX0 + 0.12, (RX0 + RX1) / 2, RX1 - 0.12):
        p.box("BldTimberDark", (xx - 0.05, YF - 0.12, 0.0), (xx + 0.05, YB + 0.1, 0.1), bevel=0.008)
    p.tone = None
    r, L = 0.3, 0.74
    for k, cx in enumerate((RX0 + 0.38, RX1 - 0.38)):
        zc = 0.19 + r * 0.955
        cask(p, M((cx, -0.045 - L, zc), (-90, 0, 0)) @ Matrix.Rotation(rng.uniform(-0.5, 0.5), 4, 'Z'), rng, h=L, r=r, segs=14, tap=False)
        for yy in (YB, YF):                                   # wedges
            for sd in (-1, 1):
                prism(p, "BldTimber", [(cx + sd * 0.08, 0.19), (cx + sd * 0.3, 0.19), (cx + sd * 0.3, 0.34)], yy - 0.04, yy + 0.04)
    c0 = RX0 + 0.38
    rod(p, "BldTimberDark", (c0, -0.045 - L + 0.035, 0.19 + r * 0.955 - 0.17), (c0, -0.045 - L - 0.09, 0.19 + r * 0.955 - 0.17), 0.017, segs=6)   # tap
    rod(p, "BldTimberDark", (c0, -0.045 - L - 0.06, 0.19 + r * 0.955 - 0.21), (c0, -0.045 - L - 0.06, 0.19 + r * 0.955 - 0.12), 0.011, segs=5)
    # ---- a demijohn, bottles and a wicker-covered flask, to -X
    demijohn(p, (-1.32, -0.33, 0.0), rng)
    demijohn(p, (-1.72, -0.24, 0.0), rng, s=0.74)
    for q in ((-1.05, -0.52), (-1.2, -0.66), (-1.5, -0.58)):
        bottle(p, (q[0], q[1], 0.0), rng)
    return finish(p, parent, rng)


# ================================================================ shellfish display (prop)

def mussel(p, mt, rng, s=1.0, whole=False):
    L, w, t = 0.036 * s, 0.017 * s, 0.012 * s
    ring = [(-L, 0, 0), (-L * 0.1, w, 0), (L * 0.75, w * 0.8, 0), (L, 0, 0), (L * 0.75, -w * 0.75, 0), (-L * 0.1, -w * 0.9, 0)]
    vs = ring + [(L * 0.15, 0, t), (L * 0.15, 0, -t)]
    fs = [((k + 1) % 6, k, 6) for k in range(6)]
    if whole:
        fs += [(k, (k + 1) % 6, 7) for k in range(6)]
    p.tone = rng.uniform(0.6, 1.7)
    p.add("BldMussel", vs, fs, m=mt, smooth=True)
    p.tone = None


def scallop(p, mt, rng, R=0.05, seg=7):
    """Fan shell: ribs shown by alternate shades; hinge at the origin, fan opens along +x."""
    a0, a1 = -1.12, 1.12
    base = rng.uniform(0.8, 1.12)
    hinge = (0.0, 0.0, 0.004)
    for k in range(seg):
        b0 = a0 + (a1 - a0) * k / seg
        b1 = a0 + (a1 - a0) * (k + 1) / seg
        vs = [hinge]
        for b in (b0, b1):
            vs.append((R * 0.55 * math.cos(b), R * 0.55 * math.sin(b), R * 0.26))
            vs.append((R * (1.0 + 0.04 * math.cos(b * 2)) * math.cos(b), R * math.sin(b), 0.003))
        p.tone = base * (1.0 if k % 2 else 0.74)
        p.add("BldScallop", vs, [(0, 1, 3), (1, 2, 4, 3)], m=mt)
    e = R * 0.3
    p.tone = base * 0.85
    p.add("BldScallop", [(-e * 0.8, -e * 1.5, 0.003), (e, -e, 0.005), (0.0, 0.0, 0.006), (e, e, 0.005), (-e * 0.8, e * 1.5, 0.003)],
          [(0, 1, 2), (2, 3, 4), (0, 2, 4)], m=mt)
    p.tone = None


def tray(p, cx, w, d, rng, h=0.06, t=0.012):
    xa, xb, ya, yb = cx - w / 2, cx + w / 2, -d / 2, d / 2
    p.tone = 0.85
    p.box("BldTimber", (xa, ya, 0.0), (xb, yb, t))
    for lo, hi in (((xa, ya, t), (xb, ya + t, h)), ((xa, yb - t, t), (xb, yb, h)), ((xa, ya + t, t), (xa + t, yb - t, h)),
                   ((xb - t, ya + t, t), (xb, yb - t, h))):
        p.tone = 1.0 + rng.uniform(-0.1, 0.08)
        p.box("BldTimber", lo, hi)
    p.tone = None


def display_shellfish(parent, rng):
    p = BPart("display_shellfish")
    TW, TD = 0.455, 0.68
    cxs = (-0.24, 0.24)
    # dark under the heaps (first material: see BUILDINGS.md on the vertex-colour quirk)
    for cx in cxs:
        p.box("BldDark", (cx - TW / 2 + 0.012, -TD / 2 + 0.012, 0.012), (cx + TW / 2 - 0.012, TD / 2 - 0.012, 0.018))
    for cx in cxs:
        tray(p, cx, TW, TD, rng)
    # ---- mussels: a heap, highest in the middle (a dark mound with the shells lying on it)
    hw, hd = TW / 2 - 0.02, TD / 2 - 0.02

    def mh(u, v):
        return 0.02 + 0.085 * (max(1 - u * u, 0.0) ** 0.7) * (max(1 - v * v, 0.0) ** 0.7)
    nu, nv = 6, 8
    p.tone = 0.8
    p.grid("BldMussel", [[(cxs[0] + (2 * i / nu - 1) * hw, (2 * j / nv - 1) * hd, mh(2 * i / nu - 1, 2 * j / nv - 1) - 0.006)
                          for j in range(nv + 1)] for i in range(nu + 1)], smooth=True)
    p.tone = None
    for i in range(150):
        u, v = rng.uniform(-0.93, 0.93), rng.uniform(-0.95, 0.95)
        mt = M((cxs[0] + u * hw, v * hd, mh(u, v) + rng.uniform(0.0, 0.012)), (rng.uniform(-30, 30), rng.uniform(-28, 28), rng.uniform(0, 360)))
        mussel(p, mt, rng, s=rng.uniform(0.9, 1.25))
    # ---- scallops: a bed of seaweed, overlapping rows of shells leaning on each other, a few loose on top
    bw, bd = TW / 2 - 0.014, TD / 2 - 0.014
    p.tone = 0.7
    p.grid("BldSeaweed", [[(cxs[1] + (2 * i / 4 - 1) * bw, (2 * j / 6 - 1) * bd, 0.02 + 0.006 * math.sin(i * 2.3 + j * 1.7))
                           for j in range(7)] for i in range(5)], smooth=True)
    p.tone = None
    rows, per = 5, 5
    for i in range(rows):
        for j in range(per):
            R = rng.uniform(0.062, 0.072)
            x = cxs[1] - TW / 2 + 0.03 + (TW - 0.065 - 0.068) * i / (rows - 1) + rng.uniform(-0.006, 0.006)
            y = -TD / 2 + 0.085 + (TD - 0.17) * j / (per - 1) + rng.uniform(-0.01, 0.01)
            scallop(p, M((x, y, 0.03 + 0.005 * ((i + j) % 2)), (rng.uniform(-8, 8), -17 + rng.uniform(-6, 6), rng.uniform(-20, 20))), rng, R=R)
    for q in ((0.19, 0.08), (0.3, -0.17), (0.2, -0.24)):
        scallop(p, M((q[0], q[1], 0.062), (rng.uniform(-10, 10), rng.uniform(-14, 0), rng.uniform(0, 360))), rng, R=0.07)
    # ---- seaweed laid over the tray edges, lemons
    def weed(pts, w=0.022):
        rows_ = []
        n = len(pts)
        for i, q in enumerate(pts):
            q = Vector(q)
            d = (Vector(pts[min(i + 1, n - 1)]) - Vector(pts[max(i - 1, 0)])).normalized()
            sdir = d.cross(Vector((0, 0, 1)))
            sdir = sdir.normalized() if sdir.length > 1e-4 else Vector((1, 0, 0))
            ww = w * (0.5 + math.sin(PI * i / (n - 1))) * (1.0 + 0.3 * math.sin(i * 2.1))
            rows_.append([q - sdir * ww, q + Vector((0, 0, 0.004)), q + sdir * ww])
        p.tone = rng.uniform(0.75, 1.5)
        p.grid("BldSeaweed", rows_, smooth=True)
        p.tone = None
    weed([(-0.05, -0.2, 0.03), (-0.02, -0.22, 0.066), (0.0, -0.24, 0.07), (0.02, -0.2, 0.066), (0.06, -0.17, 0.05), (0.1, -0.2, 0.046)])
    weed([(-0.3, -0.28, 0.05), (-0.32, -0.33, 0.066), (-0.34, -0.345, 0.062), (-0.37, -0.35, 0.03), (-0.41, -0.345, 0.006)], w=0.026)
    weed([(0.36, 0.2, 0.05), (0.44, 0.22, 0.062), (0.468, 0.24, 0.066), (0.472, 0.27, 0.04), (0.47, 0.3, 0.02)])
    weed([(-0.12, 0.26, 0.07), (-0.06, 0.3, 0.075), (-0.01, 0.31, 0.068), (0.04, 0.29, 0.068), (0.1, 0.27, 0.058)], w=0.028)
    weed([(-0.44, 0.1, 0.05), (-0.462, 0.14, 0.066), (-0.47, 0.19, 0.066), (-0.45, 0.24, 0.07), (-0.4, 0.27, 0.075)])
    for q, rz in (((0.0, 0.02, 0.085), 20), ((-0.07, -0.26, 0.082), 70)):
        p.tone = rng.uniform(0.9, 1.1)
        p.sphere("BldLemon", (0.04, 0.03, 0.03), segs=7, rings=5, m=M(q, (0, 0, rz)),
                 deform=lambda d: 1.0 + 0.25 * max(abs(d.x) - 0.75, 0.0))
        p.tone = None
    return finish(p, parent, rng)


# ================================================================ trade post

def trade_post(parent, rng):
    p = BPart("trade_post")
    W, D, H, RISE, T = 6.0, 4.5, 3.2, 1.5, 0.45
    x0, x1, y0, y1 = -W / 2, W / 2, -D / 2, D / 2
    plinth(p, x0, x1, y0, y1)
    mf, mr, mb, ml = wf_front(x0, y0), wf_right(x1, y0), wf_back(x1, y1), wf_left(x0, y1)
    zr = H + RISE
    kw = dict(rim=T, reveal=0.28, grid=0.9, skip_sides=True)
    DXc, DWd, DH = 3.0, 2.0, 2.25
    LOFT = rect(2.55, 3.45, 3.3, 4.2)
    FWN = (4.9, 0.6, 1.3, 1.95)
    # ---- walls of rubble stone
    wall_poly(p, "BldRubble", outline(W, H, gable=RISE, doors=[door_notch(DXc, DWd, DH, "flat")]),
              [LOFT, rect(FWN[0] - FWN[1] / 2, FWN[0] + FWN[1] / 2, FWN[2], FWN[3])], m=mf, **kw)
    SD = (3.05, 0.9, 2.0)                               # side door under the lean-to
    wall_poly(p, "BldRubble", outline(D, H, doors=[door_notch(SD[0], SD[1], SD[2], "flat")]), [], m=mr, **kw)
    BW = (1.7, 0.6, 1.3, 1.95)
    wall_poly(p, "BldRubble", outline(W, H, gable=RISE), [rect(BW[0] - BW[1] / 2, BW[0] + BW[1] / 2, BW[2], BW[3])], m=mb, **kw)
    LW = (2.25, 0.6, 1.3, 1.95)
    wall_poly(p, "BldRubble", outline(D, H), [rect(LW[0] - LW[1] / 2, LW[0] + LW[1] / 2, LW[2], LW[3])], m=ml, **kw)
    for cx, cy, sx, sy in ((x0, y0, 1, 1), (x1, y0, -1, 1), (x1, y1, -1, -1), (x0, y1, 1, -1)):
        quoins(p, "BldStone", cx, cy, sx, sy, 0.0, H - 0.16, rng, h=0.5, long=0.6, short=0.34)
    # ---- timber: tie beams, boarded gables, the loft door and its frame
    def gtop(xx):
        return H + RISE * (1.0 - abs(xx - W / 2) / (W / 2)) - 0.04
    for m, is_front in ((mf, True), (mb, False)):
        p.tone = 0.95
        p.box("BldTimberDark", (-0.02, -0.075, H - 0.16), (W + 0.02, 0.02, H + 0.02), bevel=0.012, m=m)
        spans = [(0.0, 2.5, H + 0.02), (2.5, 3.0, 4.3), (3.0, 3.5, 4.3), (3.5, W, H + 0.02)] if is_front else \
                [(0.0, 3.0, H + 0.02), (3.0, W, H + 0.02)]
        for xa, xb, zb in spans:
            n = max(1, round((xb - xa) / 0.21))
            for k in range(n):
                a = xa + (xb - xa) * k / n + 0.004
                b = xa + (xb - xa) * (k + 1) / n - 0.004
                ta, tb = gtop(a), gtop(b)
                if max(ta, tb) - zb < 0.06:
                    continue
                p.tone = 1.0 + rng.uniform(-0.15, 0.09)
                prism(p, "BldTimber", [(a, zb), (b, zb), (b, max(tb, zb + 0.01)), (a, max(ta, zb + 0.01))], -0.04, 0.0, m)
        p.tone = None
    p.tone = 0.9
    p.box("BldTimberDark", (2.46, -0.07, 3.26), (2.55, 0.1, 4.3), m=mf)
    p.box("BldTimberDark", (3.45, -0.07, 3.26), (3.54, 0.1, 4.3), m=mf)
    p.box("BldTimberDark", (2.46, -0.07, 4.2), (3.54, 0.1, 4.3), m=mf)
    p.box("BldTimberDark", (2.38, -0.16, 3.22), (3.62, 0.1, 3.3), bevel=0.008, m=mf)
    p.tone = None
    p.box("BldDark", (2.53, 0.12, 3.3), (3.47, 0.14, 4.22), m=mf)
    door_leaf(p, leaf_m(mf, 2.56, 0.1, 0, 1), 0.88, 1, 3.32, lambda lx: 4.19, rng, brace=False)
    # ---- the wide door: stone jambs, a heavy timber lintel, two plank leaves
    blocks(p, "BldStone", mf, DXc - DWd / 2 - 0.16, 0.0, DH, 0.32, rng, side=-1, h=0.38)
    blocks(p, "BldStone", mf, DXc + DWd / 2 + 0.16, 0.0, DH, 0.32, rng, side=1, h=0.38)
    p.tone = 0.92
    p.box("BldTimberDark", (DXc - DWd / 2 - 0.36, -0.07, DH), (DXc + DWd / 2 + 0.36, 0.22, DH + 0.26), bevel=0.015, m=mf)
    p.tone = None
    p.box("BldDark", (DXc - DWd / 2 - 0.02, 0.3, 0.0), (DXc + DWd / 2 + 0.02, 0.32, DH + 0.02), m=mf)
    door_leaf(p, leaf_m(mf, DXc - DWd / 2 + 0.01, 0.245, 0, 1), DWd / 2 - 0.015, 1, 0.08, lambda lx: DH - 0.01, rng, brace=False)
    door_leaf(p, leaf_m(mf, DXc + DWd / 2 - 0.01, 0.245, 13, -1), DWd / 2 - 0.015, -1, 0.08, lambda lx: DH - 0.01, rng, brace=False)
    p.box("BldIron", (DXc - 0.2, 0.188, 1.0), (DXc - 0.12, 0.2, 1.14), m=mf)
    p.sweep("BldIron", [(DXc - 0.16 + 0.055 * math.cos(2 * PI * i / 10), 0.172, 1.03 + 0.055 * math.sin(2 * PI * i / 10)) for i in range(10)],
            radius=0.008, segs=4, m=mf, closed=True)
    p.box("BldStone", (DXc - DWd / 2 - 0.3, -0.5, -0.3), (DXc + DWd / 2 + 0.3, 0.2, 0.07), bevel=0.02, m=mf)
    # ---- small windows: barred on the front, shuttered on the left
    xa, xb = FWN[0] - FWN[1] / 2, FWN[0] + FWN[1] / 2
    p.box("BldDark", (xa - 0.02, 0.24, FWN[2]), (xb + 0.02, 0.26, FWN[3]), m=mf)
    bars(p, mf, FWN[0], FWN[2], FWN[1], FWN[3] - FWN[2], y=0.1, nv=3, nh=1)
    p.box("BldStone", (xa - 0.1, -0.07, FWN[2] - 0.09), (xb + 0.1, 0.14, FWN[2]), bevel=0.012, m=mf)
    p.box("BldTimberDark", (xa - 0.14, -0.04, FWN[3]), (xb + 0.14, 0.12, FWN[3] + 0.15), bevel=0.01, m=mf)
    for mm, wn in ((ml, LW), (mb, BW)):
        xa, xb = wn[0] - wn[1] / 2, wn[0] + wn[1] / 2
        p.box("BldDark", (xa - 0.02, 0.24, wn[2]), (xb + 0.02, 0.26, wn[3]), m=mm)
        p.box("BldStone", (xa - 0.1, -0.07, wn[2] - 0.09), (xb + 0.1, 0.14, wn[2]), bevel=0.012, m=mm)
        p.box("BldTimberDark", (xa - 0.14, -0.04, wn[3]), (xb + 0.14, 0.12, wn[3] + 0.15), m=mm)
        shutter(p, mm, xa - 0.62, xa - 0.03, wn[2] - 0.02, wn[3] + 0.02, rng, slot="BldTimber", y1=0.0)
        bars(p, mm, wn[0], wn[2], wn[1], wn[3] - wn[2], y=0.1, nv=2, nh=1)
    # side door
    p.box("BldDark", (SD[0] - SD[1] / 2 - 0.02, 0.26, 0.0), (SD[0] + SD[1] / 2 + 0.02, 0.28, SD[2] + 0.02), m=mr)
    door_leaf(p, leaf_m(mr, SD[0] - SD[1] / 2 + 0.01, 0.24, 0, 1), SD[1] - 0.02, 1, 0.06, lambda lx: SD[2] - 0.01, rng, brace=False)
    p.box("BldTimberDark", (SD[0] - SD[1] / 2 - 0.2, -0.05, SD[2]), (SD[0] + SD[1] / 2 + 0.2, 0.2, SD[2] + 0.18), bevel=0.012, m=mr)
    p.box("BldStone", (SD[0] - SD[1] / 2 - 0.1, -0.3, -0.3), (SD[0] + SD[1] / 2 + 0.1, 0.2, 0.05), bevel=0.02, m=mr)
    # ---- roof: ridge runs front to back, coppi, rafter ends along the sides, purlin ends on the gable
    pitch = math.atan2(RISE, W / 2)
    FO = 0.42
    for s in (-1, 1):
        mt, width = frame((0, y0 - FO, zr), (0, y1 + 0.3, zr), (s, 0), pitch)
        run = (W / 2 + 0.4) / math.cos(pitch)
        coppo_slope2(p, mt, width, run, rng, px=0.26, cl=0.44)
        k = 0.3
        while k < width - 0.2:
            p.tone = 1.0 + rng.uniform(-0.1, 0.06)
            p.box("BldTimber", (k - 0.045, run - 0.8, -0.2), (k + 0.045, run - 0.04, -0.075), m=mt)
            k += 0.62
        p.tone = None
        ze = zr - (W / 2 + 0.38) * math.tan(pitch)
        beam(p, "BldTimberDark", (s * (W / 2 + 0.38), y0 - FO + 0.015, ze - 0.11), (s * 0.02, y0 - FO + 0.015, zr - 0.11), 0.035, 0.2, bevel=0.0)
        for px in (1.55, W / 2 - 0.12):                                    # purlin and wall-plate ends
            pz = zr - px * math.tan(pitch) - 0.17
            p.tone = 0.9
            p.box("BldTimberDark", (s * px - 0.07, y0 - FO + 0.04, pz - 0.08), (s * px + 0.07, y0 + 0.1, pz + 0.08))
            p.tone = None
    ridge_tiles(p, (0, y0 - FO - 0.02, zr + 0.06), (0, y1 + 0.32, zr + 0.06), rng)
    # ---- hoist: the ridge beam run out over the loft door, a block, a rope with a hook, the fall tied off
    BZ = zr - 0.2
    BY = y0 - 1.3
    p.tone = 0.9
    beam(p, "BldTimberDark", (0, y0 + 0.3, BZ), (0, BY, BZ), 0.17, 0.2, bevel=0.012)
    p.tone = None
    for yy in (BY + 0.06, BY + 0.34):
        p.box("BldIron", (-0.092, yy, BZ - 0.107), (0.092, yy + 0.05, BZ + 0.107))
    PY = BY + 0.2
    rod(p, "BldIron", (0, PY, BZ - 0.1), (0, PY, BZ - 0.2), 0.012, segs=5)
    p.box("BldTimberDark", (-0.035, PY - 0.07, BZ - 0.4), (0.035, PY + 0.07, BZ - 0.2), bevel=0.012)
    p.cyl("BldIron", 0.06, 0.08, segs=10, m=M((-0.04, PY, BZ - 0.3), (0, 90, 0)))
    HZ = 1.75
    rope(p, [(0.0, PY - 0.055, BZ - 0.3), (0.0, PY - 0.055, HZ + 0.2)])
    hook = [(0, PY - 0.055, HZ + 0.2), (0, PY - 0.055, HZ + 0.06), (0, PY - 0.02, HZ - 0.02), (0, PY - 0.06, HZ - 0.075),
            (0, PY - 0.115, HZ - 0.04), (0, PY - 0.12, HZ + 0.01)]
    p.sweep("BldIron", hook, radius=0.013, segs=5)
    p.sphere("BldIron", 0.032, segs=6, rings=4, m=Matrix.Translation((0, PY - 0.055, HZ + 0.2)))
    cl = Vector((1.56, y0 - 0.06, 0.98))                                    # cleat on the wall right of the door
    rope(p, sag((0.0, PY + 0.055, BZ - 0.3), cl, 0.22, 9))
    p.box("BldIron", (cl.x - 0.02, y0 - 0.09, cl.z - 0.1), (cl.x + 0.02, y0 + 0.02, cl.z + 0.1))
    coil = [(cl.x + 0.11 * math.sin(2 * PI * k / 10), y0 - 0.1 - 0.012 * (k // 10), cl.z - 0.13 + 0.14 * math.cos(2 * PI * k / 10))
            for k in range(21)]
    rope(p, coil, r=0.012, segs=4)
    # ---- lean-to on the right side with the counting table
    LA, LB, LD, LZ = y0 + 0.35, y0 + 3.85, 1.85, 2.72
    lp = math.radians(12)
    mt, width = frame((x1 + 0.02, LA, LZ), (x1 + 0.02, LB, LZ), (1, 0), lp)
    run = (LD + 0.2) / math.cos(lp)
    coppo_slope2(p, mt, width, run, rng, px=0.26, cl=0.44)
    k = 0.12
    while k < width:
        p.tone = 1.0 + rng.uniform(-0.1, 0.06)
        p.box("BldTimber", (k - 0.04, 0.0, -0.17), (k + 0.04, run - 0.04, -0.075), m=mt)
        k += (width - 0.24) / 5
    p.tone = None
    PXo = x1 + LD - 0.08
    bt = LZ - (LD - 0.1) * math.tan(lp) - 0.175
    p.tone = 0.9
    p.box("BldTimberDark", (PXo - 0.07, LA - 0.05, bt - 0.15), (PXo + 0.07, LB + 0.05, bt), bevel=0.01)
    p.box("BldTimberDark", (x1 - 0.01, LA, LZ - 0.3), (x1 + 0.1, LB, LZ - 0.17), bevel=0.008)
    for py in (LA + 0.1, (LA + LB) / 2, LB - 0.1):
        p.tone = 1.0 + rng.uniform(-0.1, 0.05)
        p.box("BldTimber", (PXo - 0.065, py - 0.065, -1.0), (PXo + 0.065, py + 0.065, bt - 0.15))
        for sd in (-1, 1):
            if (py < LA + 0.2 and sd < 0) or (py > LB - 0.2 and sd > 0):
                continue
            beam(p, "BldTimber", (PXo, py + sd * 0.06, bt - 0.6), (PXo, py + sd * 0.5, bt - 0.16), 0.07, 0.07, bevel=0.0)
    p.tone = None
    tcx, tcy = x1 + 0.95, y0 + 1.45
    table(p, (tcx, tcy), 1.4, 0.7, 0.8, rng, along="y", trestle=False)
    # a ledger lying open, a balance, a coin box, an inkpot; a stool behind
    p.box("BldTimberDark", (tcx - 0.14, tcy + 0.02, 0.8), (tcx + 0.14, tcy + 0.38, 0.808))
    for ya, yb, zt in ((0.03, 0.195, 0.83), (0.205, 0.37, 0.824)):
        p.tone = 1.25
        p.box("BldPlasterWhite", (tcx - 0.125, tcy + ya, 0.808), (tcx + 0.125, tcy + yb, zt))
        p.tone = None
    bx, by = tcx + 0.1, tcy - 0.42
    p.cyl("BldBronze", 0.07, 0.02, segs=8, m=M((bx, by, 0.8)))
    rod(p, "BldBronze", (bx, by, 0.82), (bx, by, 1.16), 0.011, segs=5)
    rod(p, "BldBronze", (bx, by - 0.2, 1.15), (bx, by + 0.2, 1.11), 0.008, segs=4)
    for sd, dz in ((-1, 0.02), (1, -0.02)):
        py = by + sd * 0.19
        for a in (0, 2.1, 4.2):
            rod(p, "BldIron", (bx, py, 1.13 + dz), (bx + 0.06 * math.cos(a), py + 0.06 * math.sin(a), 0.93 + dz), 0.003, segs=3, cap=(False, False))
        p.lathe("BldBronze", [(0.0, 0.915 + dz), (0.05, 0.92 + dz), (0.066, 0.935 + dz)], segs=8, m=Matrix.Translation((bx, py, 0)))
    p.box("BldTimberDark", (tcx - 0.28, tcy - 0.2, 0.8), (tcx - 0.06, tcy - 0.06, 0.9), bevel=0.006)
    for xx in (tcx - 0.24, tcx - 0.1):
        p.box("BldIron", (xx - 0.012, tcy - 0.204, 0.8), (xx + 0.012, tcy - 0.056, 0.904))
    p.cyl("BldStoneDark", 0.025, 0.04, segs=6, m=M((tcx + 0.25, tcy + 0.5, 0.8)))
    sx_, sy_ = x1 + 0.36, tcy + 0.05
    p.cyl("BldTimber", 0.16, 0.035, segs=9, m=M((sx_, sy_, 0.43)))
    for a in (0.3, 2.4, 4.5):
        rod(p, "BldTimber", (sx_ + 0.15 * math.cos(a), sy_ + 0.15 * math.sin(a), 0.0), (sx_ + 0.08 * math.cos(a), sy_ + 0.08 * math.sin(a), 0.43), 0.02, segs=5)
    crate(p, M((x1 + 0.5, LB - 0.4, 0.0), (0, 0, 6)), rng, s=(0.7, 0.5, 0.45))
    sack(p, M((x1 + 1.2, LB - 0.45, 0.0), (0, 0, 25)), rng)
    # ---- goods on the left of the door: crates, barrels, sacks
    crate(p, M((x0 + 0.55, y0 - 0.45, 0.0), (0, 0, 4)), rng, s=(0.75, 0.58, 0.5))
    crate(p, M((x0 + 0.5, y0 - 0.43, 0.5), (0, 0, -9)), rng, s=(0.55, 0.45, 0.36))
    crate(p, M((x0 + 1.38, y0 - 0.4, 0.0), (0, 0, -3)), rng, s=(0.62, 0.5, 0.44))
    crate(p, M((x0 + 0.62, y0 - 1.12, 0.0), (0, 0, 14)), rng, s=(0.6, 0.48, 0.4))
    barrel(p, M((x0 + 1.42, y0 - 1.1, 0.0), (0, 0, 10)), rng, h=0.9, r=0.3)
    barrel(p, M((x0 - 0.02, y0 - 1.25, 0.0), (0, 0, 50)), rng, h=0.86, r=0.28)
    sack(p, M((x0 + 1.4, y0 - 0.4, 0.44), (0, 0, 12)), rng)
    sack(p, M((x0 + 1.72, y0 - 0.75, 0.0), (0, 0, -30)), rng)
    sack(p, M((x1 - 0.75, y0 - 0.4, 0.0), (0, 0, 6)), rng)
    sack(p, M((x1 - 0.7, y0 - 0.45, 0.24), (3, 0, 30)), rng, s=0.9)
    # ---- flagpole with a plain red pennant
    fx, fy, fz = x0 - 0.55, y0 - 0.45, 6.6
    p.box("BldStone", (fx - 0.24, fy - 0.24, -0.5), (fx + 0.24, fy + 0.24, 0.28), bevel=0.03)
    pole(p, (fx, fy, 0.0), (fx, fy, fz), 0.06, rng, taper=0.55, segs=8)
    p.sphere("BldBronze", 0.06, segs=8, rings=5, m=Matrix.Translation((fx, fy, fz + 0.04)))
    rows = []
    n = 9
    for i in range(n + 1):
        t = i / n
        xx = fx + 0.045 + 1.5 * t
        yy = fy + 0.09 * math.sin(t * 7.5) * (0.3 + t) - 0.12 * t
        zt = fz - 0.1 - 0.16 * t - 0.2 * t * t
        zb = fz - 0.62 + 0.1 * t - 0.2 * t * t
        zb = zb + (zt - zb) * (t ** 1.5) * 0.96
        rows.append([(xx, yy + 0.03 * math.sin(t * 9 + 1.0), zb), (xx, yy, (zt + zb) / 2), (xx, yy - 0.02 * math.sin(t * 8), zt)])
    p.grid("BldCloth", rows, smooth=True)
    rope(p, [(fx + 0.045, fy, fz - 0.05), (fx + 0.05, fy, fz - 0.65), (fx + 0.062, fy - 0.01, 1.2)], r=0.007, segs=4)
    p.box("BldIron", (fx + 0.04, fy - 0.025, 1.12), (fx + 0.085, fy + 0.005, 1.26))
    return finish(p, parent, rng)


# ================================================================ list of pieces

PIECES = [
    ("osteria", osteria, dict(
        desc="A small Ligurian osteria that fronts a piazza: two storeys (ground floor 3 m, upper 2.8 m), 6 x 5 m, "
             "ochre plaster over rubble stone with a ragged bare-stone foot, a painted band between the floors, a wide "
             "round-arched door in a stone surround with green plank leaves standing open against the wall (a cask and "
             "a shelf show inside), green louvred shutters (one window beside the door, two above, one in "
             "each other wall), an iron sign bracket with a plain painted board (no lettering), a low roof of "
             "half-round terracotta tiles with rafter ends and a chimney. In front, within 2.4 m of the wall: a cask "
             "by the door and a pergola of chestnut poles with a vine over one table and two benches.",
        pivot="centre of the 6 x 5 m footprint at ground level (the pergola and furniture stand outside it on +Z)",
        ground=True, ao_dist=0.8,
        plinth="plain stone base from y = -1.2 to 0 under the whole 6 x 5 m footprint (not under the pergola: its posts go "
               "0.6 m into the ground, the table, benches and cask need level ground)",
        notes="The 2.4 m in front of the wall (z = 2.5 to 4.9 in Godot) is the terrace: keep it clear and level. The "
              "pergola stands right of the door (posts x = 0.9 to 2.7, top at 2.7 m, leaves out to x = 3.2); the door is "
              "at x = -0.95; the sign sticks out 0.87 m at 3.6 m up; the roof overhangs 0.3 m at the sides and 0.45 m "
              "front and back. There is a plain door and a window in the back wall too.")),
    ("cellar_door", cellar_door, dict(
        desc="Prop for the front wall of a winemaker's house, to show its ground floor is a cellar: a pair of low, wide "
             "arched plank doors (green) in a stone surround 1.95 m wide and 1.72 m high, the left leaf ajar; two casks "
             "lying on a low timber rack to +X; two demijohns in wicker and three bottles to -X.",
        pivot="ground level, centre of the door, ON THE WALL FACE: the back of the surround is flat at z = 0 and the prop "
              "stands out to +Z",
        ground=True, ao_dist=0.5,
        notes="The stone surround is 0.25 m deep; the threshold slab reaches 0.36 m, the ajar leaf 0.42 m, the casks "
              "0.83 m and the bottles 0.7 m out from the wall. Casks: x = 1.16 to 2.62. Demijohns and bottles: x = -1.9 "
              "to -1.0. Nothing is behind z = 0. It does not cut a hole: the dark behind the doors is a black panel, so "
              "put it on a plain stretch of wall at least 4.6 m long, or scale nothing and let the casks pass the corner.")),
    ("display_shellfish", display_shellfish, dict(
        desc="Market-table display of shellfish: two shallow wooden trays side by side, the left heaped with blue-black "
             "mussels, the right laid with rows of pale fan-shaped scallop shells; strands of seaweed over the edges and "
             "two lemons.",
        pivot="centre of its underside (stand it on a table top); the long side of the pair of trays runs along X",
        ground=True, ao_dist=0.12, front="either long side; it looks the same from +Z and -Z",
        notes="Footprint 0.95 x 0.7 m, 0.11 m high. The shells are flat colours with the shading in the vertex colour.")),
    ("trade_post", trade_post, dict(
        desc="Harbour trading post (customs shed) for the shore end of a dock: one storey of rubble stone, 6 x 4.5 m, "
             "with dressed corner stones, timber tie beams and boarded gables; on the gable facing +Z a wide plank "
             "double door under a timber lintel, a loft door above it and a hoist: the ridge beam run out 1.3 m with a "
             "block, a rope and an iron hook, the fall tied off beside the door. Terracotta tile roof. On the +X side a "
             "tiled lean-to on three posts over a counting table (ledger, balance, coin box) with a side door; crates, "
             "barrels and sacks left of the main door; a 6.6 m flagpole with a plain red pennant at the front left corner.",
        pivot="centre of the 6 x 4.5 m shed footprint at ground level (the lean-to stands outside it on +X, the goods and "
              "flagpole outside it on +Z and -X)",
        ground=True, ao_dist=0.8,
        plinth="plain stone base from y = -1.2 to 0 under the shed's 6 x 4.5 m footprint; the lean-to posts go 1.0 m and "
               "the flagpole's stone 0.5 m into the ground; the goods and the counting table need level ground",
        notes="Lean-to: x = 3.0 to 5.1, z = -1.9 to 1.6 (Godot). Goods: up to 1.6 m in front of the wall. Flagpole at "
              "x = -3.55, z = 2.7; the pennant flies towards +X. Turn the whole piece so +Z looks along the dock.")),
]

ABOUT = ("Buildings pack 2: four more Blender-built models made the same way as the first pack (kit_buildings.json, "
         "tools/kit/props/BUILDINGS.md): an osteria, a cellar-door prop for a winemaker's house front, a shellfish "
         "display for a market table and a harbour trading post. Nothing in the game uses them yet. Metres; +Y up; "
         "fronts face +Z in Godot. Each entry says where its pivot is. 'size_m': w = x, d = depth (Godot z), h = height; "
         "'aabb_godot' is the box Godot reports for the file. The two buildings stand on a plain stone base that goes "
         "1.2 m below the ground. Material names are exact (no .001). Textures are separate shared .jpg files, not "
         "inside the .glb, and this pack adds NO texture files: it reuses kit/props/buildings/tex/ (terracotta tile), "
         "kit/props/dockhouse/, kit/props/harbour_tex/, kit/props/wells/tex/ and textures/, so do not delete or rename "
         "those. Several materials share one texture and differ only in a colour factor ('material_factors'); the new "
         "ones here (BldVine, BldGrape, BldBottle, BldMussel, BldScallop, BldSeaweed, BldLemon) are flat colours and "
         "BldWicker is the rope texture with a straw colour. BldVine, BldScallop, BldSeaweed and BldCloth are "
         "double-sided. Keep the imported materials: do not repaint with flat colours. Contact shading is baked into "
         "the vertex colour (COLOR_0), to be multiplied into the albedo: set vertex_color_use_as_albedo on every "
         "material of a loaded piece (Godot leaves it off for the first surface's material: here that is always the "
         "buried base or the black panel, see BUILDINGS.md).")


def main():
    only = None
    if "--only" in sys.argv:
        only = sys.argv[sys.argv.index("--only") + 1].split(",")
    entries = {}
    if os.path.exists(MANIFEST):
        entries = json.load(open(MANIFEST)).get("groups", {}).get(GROUP, {})
    used = set()
    for name, fn, info in PIECES:
        if only and name not in only:
            continue
        B.register_slots()
        C.clear_scene()
        B.register_slots()
        rng = random.Random(sum(map(ord, name)) * 31 + 7)
        root = C.node(name)
        ob = fn(root, rng)
        B.bake(ob, ground=info.get("ground", True), dist=info.get("ao_dist", 0.7), rays=info.get("rays", 32))
        path = os.path.join(B.OUT_DIR, name + ".glb")
        B.export([root], path)
        ent = {
            "file": os.path.relpath(path, C.GODOT).replace(os.sep, "/"),
            "description": info["desc"],
            "pivot": info["pivot"],
            "front": info.get("front", "+Z in Godot"),
            "size_m": B._size([root]),
            "tris": C.tri_count([root]),
            "file_kb": round(os.path.getsize(path) / 1024),
            "materials": C.slots_of([root]),
        }
        for k in ("notes", "plinth"):
            if k in info:
                ent[k] = info[k]
        ent["node"] = ob.name
        entries[name] = ent
        print(name, "tris", ent["tris"], "kb", ent["file_kb"], ent["size_m"]["w"], ent["size_m"]["d"], ent["size_m"]["h"], flush=True)
    order = [n for n, _, _ in PIECES]
    entries = {k: entries[k] for k in order if k in entries}
    for e in entries.values():
        used.update(e["materials"])
    mats = {k: v for k, v in B.MATS.items() if k in used}
    data = {
        "about": ABOUT,
        "textured_slots": sorted(k for k, v in mats.items() if "c" in v),
        "texture_sources": {k: v["src"] for k, v in mats.items()},
        "texture_files": {k: {x: os.path.normpath(os.path.join("kit/props/buildings", v[x])).replace(os.sep, "/")
                              for x in ("c", "n", "r") if x in v} for k, v in mats.items()},
        "material_factors": {k: list(v["factor"]) for k, v in mats.items() if "factor" in v},
        "tile_m": {k: v["tile"] for k, v in mats.items() if "c" in v},
        "paving_height_maps": {},
        "new_textures": [],
        "groups": {GROUP: entries},
    }
    with open(MANIFEST, "w") as f:
        json.dump(data, f, indent=1)
        f.write("\n")


if __name__ == "__main__":
    main()
