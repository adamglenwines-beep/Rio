"""Borgo country cottages (15 Dec 2026): three stand-alone houses for cistern ground, each at level 1 and level 2,
from Adam's six pictures. Fixed models: they are not fitted to a plot.

  cottage_leanto_1 / _2   plastered cottage with a tool lean-to; level 2 adds a floor and green shutters
  cottage_porch_1  / _2   long stone farmhouse with an open porch; level 2 raises the middle, plasters it, adds an oven
  cottage_stair_1  / _2   hillside house with an outside stair; level 2 adds a floor, a balcony rail and a pergola

Both levels of a pair share one footprint and pivot, so one can be swapped for the other. Each file has two nodes:
House (the building) and Props (loose things round it, which the game may hide).

Blender axes: X right, front faces -Y (= +Z in Godot), Z up.
Run:  python3 tools/kit/props/cottages_tex.py ; python3 tools/kit/props/cottages.py [--only name,name]
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import buildings3 as B3  # noqa: E402,F401
from buildings2 import (B, C, M, PI, BPart, bars, beam, blocks, cask, ext, frame, leaf_m, outline, plank_door,  # noqa: E402
                        plinth, prism, quad, quoins, ragged, rect, ridge_tiles, rod, rope, wall_poly, wf_back,
                        wf_front, wf_left, wf_right)
import bpy  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

GROUP = "cottages"
MANIFEST = os.path.join(C.GODOT, "data", "kit_cottages.json")
B.MATS.update({
    "CotPeelOchre": dict(c="tex/CotPeelOchre_c.jpg", n="tex/CotPeelOchre_n.jpg", rough=0.93, tile=4.8, src="Plaster003 over stone_wall (cottages_tex.py)"),
    "CotPeelCream": dict(c="tex/CotPeelCream_c.jpg", n="tex/CotPeelCream_n.jpg", rough=0.93, tile=4.8, src="Plaster003 over stone_wall (cottages_tex.py)"),
    "CotBrick": dict(c="tex/CotBrick_c.jpg", n="tex/CotBrick_n.jpg", rough=0.9, tile=1.5, src="Bricks094"),
    "CotLeaf": dict(c="tex/CotLeaf_c.png", rough=0.75, tile=1.0, src="drawn by cottages_tex.py", double=True, mask=True, keepuv=True),
    "CotCoppo": dict(c="tex/CotCoppo_c.jpg", n="tex/BldCoppo_n.jpg", rough=0.88, tile=0.9, src="GlazedTerracotta001"),
    "CotGlass": dict(factor=(0.028, 0.032, 0.032), rough=0.3, tile=1.0, src="flat colour (dark old window glass)"),
    "CotWater": dict(factor=(0.025, 0.05, 0.045), rough=0.22, tile=1.0, src="flat colour (still water)"),
})
OCHRE, CREAM = "CotPeelOchre", "CotPeelCream"
GREEN = (0.50, 0.54, 0.50)
STONE = (0.80, 0.77, 0.72)
OLIVE = (0.82, 0.74, 0.50)
OAK = (0.86, 0.80, 0.74)
WOOD = (0.92, 0.88, 0.84)

_gm = B.gltf_materials


def _materials(names):
    mats, tx, im = _gm(names)
    for m in mats:
        if B.MATS[m["name"]].get("mask"):
            m["alphaMode"], m["alphaCutoff"] = "MASK", 0.5
    for i in im:
        i["name"] = os.path.splitext(os.path.basename(i["uri"]))[0]
    return mats, tx, im


B.gltf_materials = _materials


class CPart(BPart):
    """BPart that also remembers a colour per face (multiplied into the baked shading) and keeps given UVs."""

    def __init__(self, name):
        super().__init__(name)
        self.tl = [self.bm.faces.layers.float.new("t" + c) for c in "rgb"]
        self.tint = None

    def add(self, mat, verts, faces, m=None, smooth=False, uvs=None):
        tint = self.tint or (STONE if mat == "BldStone" else None)
        bv = super().add(mat, verts, faces, m, smooth)
        if tint or uvs:
            idx = {v: i for i, v in enumerate(bv)}
            seen = set()
            for v in bv:
                for f in v.link_faces:
                    if f in seen:
                        continue
                    seen.add(f)
                    if tint:
                        for l, c in zip(self.tl, tint):
                            f[l] = c - 1.0
                    if uvs:
                        for lp in f.loops:
                            lp[self.uv].uv = uvs[idx[lp.vert]]
        return bv


def finish(p, parent, rng, name):
    ob = p.finish(parent, name)
    me = ob.data
    keep = {i for i, m in enumerate(me.materials) if B.MATS[m.name.split(".")[0]].get("keepuv")}
    uv = me.uv_layers.active.data
    saved = {q.index: [uv[l].uv.copy() for l in q.loop_indices] for q in me.polygons if q.material_index in keep}
    B.uv_map(ob, rng)
    uv = me.uv_layers.active.data
    for i, vals in saved.items():
        for l, v in zip(me.polygons[i].loop_indices, vals):
            uv[l].uv = v
    return ob


def bake(ob, **kw):
    me = ob.data
    t = []
    for c in "rgb":
        a = me.attributes["t" + c]
        t.append([d.value + 1.0 for d in a.data])
    B.bake(ob, **kw)
    for c in "rgb":
        me.attributes.remove(me.attributes["t" + c])
    col = me.color_attributes["AO"]
    for q in me.polygons:
        tr = [t[k][q.index] for k in range(3)]
        for l in q.loop_indices:
            a = col.data[l].color
            col.data[l].color = (min(1, a[0] * tr[0]), min(1, a[1] * tr[1]), min(1, a[2] * tr[2]), 1.0)


# ================================================================ parts of a house

def tbox(p, slot, lo, hi, tint=None, tone=None, bevel=0.0, m=None):
    t0, n0 = p.tint, p.tone
    p.tint, p.tone = tint, tone
    p.box(slot, lo, hi, bevel=bevel, m=m)
    p.tint, p.tone = t0, n0


def coppi(p, mt, width, run, rng, px=0.25, cl=0.44, na=3, moss=0.5):
    """Rows of half-round tiles: each tile its own baked clay colour, moss gathered in patches."""
    ncol = max(1, round(width / px))
    px = width / ncol
    ncr = max(1, round(run / cl))
    cl = run / ncr
    p.tone, p.tint = 0.45, (.8, .65, .6)
    p.add("CotCoppo", [(0, 0, 0.014), (width, 0, 0.014), (width, run, 0.014), (0, run, 0.014)], [(0, 1, 2, 3)], m=mt)
    clays = [(.86, .70, .62)] * 5 + [(.90, .76, .66)] * 4 + [(.82, .62, .54)] * 3 + [(.92, .90, .80)] * 3 + [(.88, .98, .96), (.66, .58, .56), (.56, .54, .56), (.74, .56, .48)]
    ph = Vector((rng.uniform(0, 60), rng.uniform(0, 60), 0))
    for c in range(ncol):
        xc = (c + 0.5) * px
        for j in range(ncr):
            yu = max(0.0, j * cl - 0.05)
            yl = (j + 1) * cl + (0.0 if j < ncr - 1 else 0.03 + rng.uniform(-.015, .02))
            ru, rl = 0.066, 0.092
            dx = rng.uniform(-0.011, 0.011)
            zl = 0.026 + rng.uniform(-0.004, 0.009)
            U = [(xc + dx * 0.3 + ru * math.cos(PI * i / na), yu, 0.012 + ru * math.sin(PI * i / na)) for i in range(na + 1)]
            Lw = [(xc + dx + rl * math.cos(PI * i / na), yl, zl + rl * math.sin(PI * i / na)) for i in range(na + 1)]
            Lw[0], Lw[na] = (Lw[0][0], yl, 0.012), (Lw[na][0], yl, 0.012)
            p.tone = 1.0 + rng.uniform(-0.14, 0.12)
            p.tint = rng.choice(clays)
            g = noise.noise(Vector((xc * .75, (yu + yl) * .45, 0)) + ph) + rng.uniform(-.22, .22)
            if g > 0.62 - moss * 0.6:
                p.tint = (.50, .66, .42) if g > .8 - moss * .6 else (.68, .76, .58)
            p.add("CotCoppo", U + Lw, [(i, na + 1 + i, na + 2 + i, i + 1) for i in range(na)] + [tuple(reversed(range(na + 1, 2 * na + 2)))],
                  m=mt, smooth=True)
    p.tone = p.tint = None
    tbox(p, "BldTimberDark", (0, 0, -0.06), (width, run - 0.02, 0.0), m=mt)


def gutter(p, a, b, down=None, zlow=0.15, wall=None):
    """Half-round gutter from a to b, with a pipe at the `down` end (0 = a, 1 = b) going back to the wall."""
    a, b = Vector(a), Vector(b)
    prof = [(0.07 * math.cos(PI + PI * k / 5), 0.07 * math.sin(PI + PI * k / 5)) for k in range(6)]
    prof += [(x * 0.84, y * 0.84) for x, y in reversed(prof)]
    p.tone = 0.8
    p.sweep("BldIron", [a, b], profile=[(y, x) for x, y in prof], up=(0, 0, 1))
    if down is not None:
        q = a if down == 0 else b
        q = q + (b - a).normalized() * (0.1 if down == 0 else -0.1)
        w = Vector((wall[0], wall[1], 0))
        pts = [q + Vector((0, 0, -0.05)), q + Vector((0, 0, -0.16)), Vector((w.x, w.y, q.z - 0.42)), Vector((w.x, w.y, zlow))]
        p.sweep("BldIron", pts, radius=0.042, segs=7)
        for z in (zlow + .5, (zlow + q.z) / 2, q.z - .6):
            p.cyl("BldIron", 0.052, 0.05, segs=7, m=M((w.x, w.y, z)))
    p.tone = None


def gable_roof(p, x0, x1, y0, y1, H, RISE, rng, oe=0.35, ov=0.4, left=True, right=True, gut=(True, True), down=None, moss=.5, rafters=True):
    """Ridge along X; left/right = the roof runs past that gable."""
    yc, half = (y0 + y1) / 2, (y1 - y0) / 2
    zr, pitch = H + RISE, math.atan2(RISE, half)
    xa, xb = x0 - (oe if left else 0), x1 + (oe if right else 0)
    for s in (-1, 1):
        mt, width = frame((xa, yc, zr + .05), (xb, yc, zr + .05), (0, s), pitch)
        run = (half + ov) / math.cos(pitch)
        coppi(p, mt, width, run, rng, moss=moss)
        if rafters:
            k = 0.12
            while k < width:
                tbox(p, "BldTimberDark", (k - .045, run - .8, -.19), (k + .045, run - .05, -.06), tone=1 + rng.uniform(-.1, .1), m=mt)
                k += .62
        for xe, on in ((0.0, left if mt.col[0].x > 0 else right), (width, right if mt.col[0].x > 0 else left)):
            if on:                                                    # barge boards under the verge
                sg = 1 if xe == 0 else -1
                xs = sorted((xe, xe + sg * .06))
                tbox(p, "BldTimberDark", (xs[0], 0, -.2), (xs[1], run - .04, -.04), tone=.95, m=mt)
        if gut[0 if s < 0 else 1]:
            ye, ze = yc + s * (half + ov + .05), zr + .05 - (half + ov) * math.tan(pitch) - .02
            gutter(p, (xa, ye, ze), (xb, ye, ze), down=(down if s < 0 else None),
                   wall=(x1 - .12 if down == 1 else x0 + .12, y0 - .07) if s < 0 else None)
    p.tint = (.88, .74, .66)
    ridge_tiles(p, (xa - .02, yc, zr + .11), (xb + .02, yc, zr + .11), rng, r=.125, slot="CotCoppo")
    p.tint = None
    for on, gx in ((left, x0), (right, x1)):                          # purlin ends in the gable
        if on:
            sg = -1 if gx == x0 else 1
            for yy, zz in ((yc, zr - .14), (yc - half * .62, H + RISE * .38 - .14), (yc + half * .62, H + RISE * .38 - .14)):
                xs = sorted((gx, gx + sg * .26))
                tbox(p, "BldTimberDark", (xs[0], yy - .07, zz - .08), (xs[1], yy + .07, zz + .08), bevel=.01)


def shed_roof(p, a, b, down, run_h, z_hi, z_lo, rng, gut=True, moss=.6, rafters=.55, boards=True):
    """One slope; a-b is its high edge on plan (x, y), falling towards `down` by run_h metres."""
    pitch = math.atan2(z_hi - z_lo, run_h)
    mt, width = frame((a[0], a[1], z_hi), (b[0], b[1], z_hi), down, pitch)
    run = run_h / math.cos(pitch)
    coppi(p, mt, width, run, rng, moss=moss)
    k = .07
    while k < width + .01 and rafters:
        tbox(p, "BldTimberDark", (min(k, width - .07) - .045, .02, -.17), (min(k, width - .07) + .045, run - .03, -.06), tone=1 + rng.uniform(-.1, .1), m=mt)
        k += rafters
    if gut:
        q0, q1 = mt @ Vector((0, run + .05, -.03)), mt @ Vector((width, run + .05, -.03))
        gutter(p, q0, q1)


def chimney(p, x, y, zb, zt, rng, slot=OCHRE, w=.56):
    h = w / 2
    f, p.fix = p.fix, 1
    p.box(slot, (x - h, y - h, zb), (x + h, y + h, zt))
    p.fix = f
    tbox(p, "CotCoppo", (x - h - .05, y - h - .05, zt), (x + h + .05, y + h + .05, zt + .05), bevel=.01)
    for sx in (-1, 1):
        for sy in (-1, 1):
            tbox(p, "CotBrick", (x + sx * (h - .07) - .065, y + sy * (h - .07) - .065, zt + .05), (x + sx * (h - .07) + .065, y + sy * (h - .07) + .065, zt + .33))
    p.box("BldDark", (x - h + .1, y - h + .1, zt + .051), (x + h - .1, y + h - .1, zt + .06))
    tbox(p, "BldTimberDark", (x - h - .04, y - h - .04, zt + .33), (x + h + .04, y + h + .04, zt + .38))
    for s in (-1, 1):
        mt, wd = frame((x - h - .12, y, zt + .56), (x + h + .12, y, zt + .56), (0, s), math.atan2(.2, h + .12))
        coppi(p, mt, wd, (h + .12) / math.cos(math.atan2(.2, h + .12)), rng, px=.2, cl=.4, moss=.1)
    ridge_tiles(p, (x - h - .13, y, zt + .6), (x + h + .13, y, zt + .6), rng, r=.08, slot="CotCoppo")
    prism(p, slot, [(y - h, zt + .36), (y + h, zt + .36), (y, zt + .54)], x - h, x + h, Matrix.Rotation(0, 4, "Z") @ Matrix(((0, 1, 0, 0), (1, 0, 0, 0), (0, 0, 1, 0), (0, 0, 0, 1))))


def leafz(p, lm, w, sgn, z0, z1, rng, slot, tint):
    """Plank shutter leaf with two ledges and a brace on its inner face (seen when it lies open)."""
    xa, xb = sorted((0.0, sgn * w))
    n = max(2, round(w / .125))
    for k in range(n):
        tbox(p, slot, (xa + (xb - xa) * k / n + .003, -.028, z0), (xa + (xb - xa) * (k + 1) / n - .003, 0, z1), tint, 1 + rng.uniform(-.12, .1), m=lm)
    za, zb = z0 + .13, z1 - .13
    for zz in (za, zb):
        tbox(p, slot, (xa + .015, 0, zz - .045), (xb - .015, .022, zz + .045), tint, .92, m=lm)
    p.tint, p.tone = tint, .95
    s = 1 if sgn > 0 else -1
    beam(p, slot, lm @ Vector((s * .05, .011, za + .04)), lm @ Vector((s * (w - .05), .011, zb - .04)), .022, .07, bevel=0)
    p.tint = p.tone = None
    for zz in (za, zb):
        xs = sorted((0, s * w * .55))
        p.box("BldIron", (xs[0], .022, zz - .014), (xs[1], .028, zz + .014), m=lm)


def cwindow(p, m, x, w, z0, z1, rng, shut="BldTimber", tint=OAK, lintel="BldStone", ang=(166, 172), leaves=True, proud=-.02):
    """Timber casement with six panes, stone sill, lintel and jambs, and plank shutters lying open."""
    xa, xb = x - w / 2, x + w / 2
    p.box("CotGlass", (xa - .02, .2, z0 - .02), (xb + .02, .215, z1 + .02), m=m)
    ft = (.66, .58, .50)
    for lo, hi in (((xa, z0), (xa + .06, z1)), ((xb - .06, z0), (xb, z1)), ((xa, z0), (xb, z0 + .07)), ((xa, z1 - .06), (xb, z1)), ((x - .04, z0), (x + .04, z1))):
        tbox(p, "BldTimber", (lo[0], .13, lo[1]), (hi[0], .2, hi[1]), ft, m=m)
    for k in (1, 2):
        zz = z0 + (z1 - z0) * k / 3
        tbox(p, "BldTimber", (xa + .05, .15, zz - .014), (xb - .05, .2, zz + .014), ft, m=m)
    tbox(p, "BldStone", (xa - .14, -.11, z0 - .11), (xb + .14, .14, z0), tone=1.02, bevel=.018, m=m)
    if lintel == "BldStone":
        tbox(p, "BldStone", (xa - .17, -.045, z1), (xb + .17, .12, z1 + .17), tone=.98, bevel=.018, m=m)
    else:
        tbox(p, "BldTimber", (xa - .2, -.06, z1), (xb + .2, .12, z1 + .15), WOOD, .9, bevel=.015, m=m)
    for sx, xj in ((1, xa), (-1, xb)):
        n = max(2, round((z1 - z0) / .3))
        for k in range(n):
            ww = .16 if k % 2 else .1
            xs = sorted((xj + sx * .012, xj - sx * ww))
            tbox(p, "BldStone", (xs[0], proud - .016, z0 + (z1 - z0) * k / n + .006), (xs[1], .2, z0 + (z1 - z0) * (k + 1) / n - .002), tone=1 + rng.uniform(-.1, .08), m=m)
    if leaves:
        yh = proud - .06
        leafz(p, leaf_m(m, xa - .015, yh, rng.uniform(*ang), 1), w / 2, 1, z0 + .01, z1 - .01, rng, shut, tint)
        leafz(p, leaf_m(m, xb + .015, yh, rng.uniform(*ang), -1), w / 2, -1, z0 + .01, z1 - .01, rng, shut, tint)


def cdoor(p, m, x, w, h, rng, z0=0.0, step=True, lintel="timber", proud=-.02):
    """Plank door under a heavy lintel, dressed stones up both jambs, a worn doorstep."""
    p.tint = WOOD
    plank_door(p, m, x, w, z0, z0 + h, rng, leaves=1, recess=.16)
    p.tint = None
    for sd in (-1, 1):
        blocks(p, "BldStone", m, x + sd * (w / 2 + .115), z0, z0 + h, .26, rng, h=.3, y0=proud - .035, y1=.22, alt=.16, side=sd, bevel=.02)
    if lintel == "timber":
        tbox(p, "BldTimber", (x - w / 2 - .38, proud - .06, z0 + h), (x + w / 2 + .38, .16, z0 + h + .24), WOOD, .88, bevel=.025, m=m)
    else:
        tbox(p, "BldStone", (x - w / 2 - .3, proud - .035, z0 + h), (x + w / 2 + .3, .14, z0 + h + .2), bevel=.02, m=m)
    if step:
        tbox(p, "BldStone", (x - w / 2 - .25, -.42, z0 - .3), (x + w / 2 + .25, .16, z0 + .09), tone=1.03, bevel=.03, m=m)


def coat(p, slot, m, L, prof, top, rng, holes=(), amp=.1, door=None):
    """Plaster on a wall from the ragged line `prof` [(x, z)...] up to `top` [(x, z)...] (given left to right)."""
    pts = ext(list(prof) + list(reversed(top)), L)
    flags = [1] * (len(prof) - 1) + [0] * (len(pts) - len(prof) + 1)
    if door:
        for i in range(len(prof) - 1):
            if all(door[0] - .04 < prof[k][0] < door[1] + .04 for k in (i, i + 1)):
                flags[i] = 0
    if amp == 0:
        flags = [0] * len(pts)
    wall_poly(p, slot, ragged(pts, rng, flags, step=.17, amp=amp), holes, m=m @ Matrix.Translation((0, -.022, 0)), rim=.024, reveal=.024, grid=.6, skip_bottom=False)


def hole(w):
    return rect(w[0] - w[1] / 2, w[0] + w[1] / 2, w[2], w[3])


def proud_stones(p, m, rng, boxes, n, avoid=()):
    """Single stones standing a little out of the rubble, for relief close up."""
    for _ in range(n):
        x0, x1, z0, z1 = rng.choice(boxes)
        x, z = rng.uniform(x0, x1), rng.uniform(z0, z1)
        w, h = rng.uniform(.2, .42), rng.uniform(.13, .24)
        if any(a - .25 < x < b + .25 and c - .2 < z < d + .25 for a, b, c, d in avoid):
            continue
        d, i = rng.uniform(.018, .045), .03
        j = [rng.uniform(-.025, .025) for _ in range(8)]
        o = [(x - w / 2 + j[0], z - h / 2 + j[1]), (x + w / 2 + j[2], z - h / 2 + j[3]), (x + w / 2 + j[4], z + h / 2 + j[5]), (x - w / 2 + j[6], z + h / 2 + j[7])]
        vs = [(a, .01, b) for a, b in o] + [(a + (i if a < x else -i), -d, b + (i if b < z else -i)) for a, b in o]
        p.fix, p.tone = 1, rng.uniform(.94, 1.0)
        p.add("BldRubble", vs, [(4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], m=m)
        p.fix, p.tone = 0, None


def corners(p, x0, x1, y0, y1, z0, z1, rng, which=(1, 1, 1, 1)):
    for on, (cx, cy, sx, sy) in zip(which, ((x0, y0, 1, 1), (x1, y0, -1, 1), (x1, y1, -1, -1), (x0, y1, 1, -1))):
        if on:
            quoins(p, "BldStone", cx, cy, sx, sy, z0, z1, rng, h=.33, long=.56, short=.3, proud=.045, bevel=.028)


# ================================================================ things round a house

def logs(p, o, L, rows, rng, r=.075, axis="y", n0=6):
    """Stacked logs lying along `axis`, pale sawn ends showing."""
    for j in range(rows):
        for i in range(n0 - (j if rows < n0 else 0)):
            rr = r * rng.uniform(.82, 1.1)
            u = (i + j * .5) * r * 2.02 + r
            z = r + j * r * 1.76
            a = Vector((o[0] + u, o[1] + rng.uniform(-.04, .04), o[2] + z)) if axis == "y" else Vector((o[0] + rng.uniform(-.04, .04), o[1] + u, o[2] + z))
            b = a + (Vector((0, L, 0)) if axis == "y" else Vector((L, 0, 0)))
            p.tint, p.tone = (.80, .66, .56), rng.uniform(.75, 1.05)
            rod(p, "BldTimber", a, b, rr, segs=7, cap=(False, False))
            d = (b - a).normalized()
            p.tint, p.tone = (.92, .74, .56), rng.uniform(.8, 1.05)
            uu = d.orthogonal().normalized()
            vv = d.cross(uu)
            for c, sg in ((a, 1), (b, -1)):
                p.add("BldSack", [c + (uu * math.cos(2 * PI * e * sg / 7) + vv * math.sin(2 * PI * e * sg / 7)) * rr for e in range(7)], [tuple(reversed(range(7)))])
    p.tint = p.tone = None


def tool(p, a, b, kind, rng):
    """Long-handled tool from its foot a to the top of its handle b."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    s = d.cross(Vector((0, 1, 0))) if abs(d.y) < .7 else d.cross(Vector((1, 0, 0)))
    s.normalize()
    p.tint = OAK
    rod(p, "BldTimber", a + d * .22, b, .017, segs=6)
    p.tint = None
    if kind == "fork":
        beam(p, "BldIron", a + d * .24 - s * .11, a + d * .24 + s * .11, .02, bevel=0)
        for k in range(4):
            q = a + s * (-.11 + .0733 * k)
            rod(p, "BldIron", q, q + d * .25, .007, segs=4)
    elif kind == "spade":
        quad(p, "BldIron", [a, a + s * .1 + d * .08, a + s * .1 + d * .3, a - s * .1 + d * .3, a - s * .1 + d * .08], s.cross(d))
        quad(p, "BldIron", [a, a + s * .1 + d * .08, a + s * .1 + d * .3, a - s * .1 + d * .3, a - s * .1 + d * .08], -s.cross(d))
    elif kind == "rake":
        p.tint = OAK
        beam(p, "BldTimber", a + d * .22 - s * .24, a + d * .22 + s * .24, .035, bevel=0)
        for k in range(7):
            q = a + d * .22 + s * (-.22 + .0733 * k)
            rod(p, "BldTimber", q, q - d * .07, .008, segs=4)
        p.tint = None
    elif kind == "broom":
        rod(p, "BldWicker", a, a + d * .36, .12, segs=8, r2=.03)


def basket(p, at, rng, r=.22, h=.3, fill=None, tint=(1, 1, 1)):
    mt = M(at)
    p.tone, p.tint = rng.uniform(.78, .95), (1.0, .84, 1.0)
    p.lathe("BldWicker", [(0, .01), (r * .8, 0), (r * .92, h * .35), (r * .96, h * .7), (r, h), (r * .9, h), (r * .86, h * .75)], segs=12, m=mt,
            rfn=lambda i, j, a, rr: rr * (1 + (.03 if (i + j) % 2 else 0)))
    p.tone = p.tint = None
    if fill is None:
        p.cyl("BldDark", r * .86, .004, segs=10, m=mt @ M((0, 0, h * .6)))
        return
    slot, tnt, rr = fill
    p.tint, p.tone = tnt, .7
    p.cyl(slot, r * .88, .004, segs=10, m=mt @ M((0, 0, h * .82)))
    for _ in range(14):
        a, q = rng.uniform(0, 2 * PI), r * .72 * math.sqrt(rng.random())
        p.tone = rng.uniform(.8, 1.2)
        p.sphere(slot, rr * rng.uniform(.85, 1.1), segs=6, rings=4, m=mt @ M((q * math.cos(a), q * math.sin(a), h * .88 + rr * .6 * (1 - q / r))))
    p.tone = p.tint = None


LEMONS = ("BldLemon", (1, 1.05, 1), .05)
LIMES = ("BldLemon", (.62, .95, .9), .052)
PLUMS = ("BldGrape", (1.6, 1.2, 1.5), .042)
NUTS = ("BldSack", (.72, .55, .38), .045)
GRAIN = ("BldWicker", (1.05, 1, .85), .0)


def sackup(p, at, rng, s=1.0, grain=True):
    ph = rng.uniform(0, 6)
    prof = [(0, 0), (.19, .01), (.225, .12), (.21, .3), (.19, .42), (.215, .47), (.19, .485), (.165, .44)]
    p.tone = rng.uniform(.9, 1.1)
    p.lathe("BldSack", [(r * s, z * s) for r, z in prof], segs=12, m=M(at), rfn=lambda i, j, a, r: r * (1 + .05 * math.sin(3 * a + ph) + .03 * math.sin(5 * a + j)))
    p.tone, p.tint = 1.0, (1.05, 1.0, .86)
    p.lathe("BldWicker", [(.175 * s, .435 * s), (.1 * s, .475 * s), (0, .49 * s)], segs=10, m=M(at))
    p.tone = p.tint = None


def amphora(p, at, rng, s=1.0, tint=(.82, .68, .58), handles=True):
    mt = M(at)
    prof = [(0, 0), (.12, 0), (.2, .12), (.235, .28), (.2, .43), (.13, .5), (.12, .54), (.155, .58), (.14, .585), (.105, .54), (.1, .45)]
    p.tone, p.tint = rng.uniform(.92, 1.08), tint
    p.lathe("CotCoppo", [(r * s, z * s) for r, z in prof], segs=14, m=mt)
    if handles:
        a = rng.uniform(0, PI)
        for sd in (0, PI):
            c, q = math.cos(a + sd), math.sin(a + sd)
            p.sweep("CotCoppo", [(r * c * s, r * q * s, z * s) for r, z in ((.125, .55), (.22, .56), (.25, .48), (.2, .42))], radius=.016 * s, segs=5, m=mt, caps=False)
    p.tone = p.tint = None
    p.cyl("BldDark", .1 * s, .004, segs=10, m=mt @ M((0, 0, .47 * s)))


def tub(p, at, rng, r=.3, h=.42, water=False):
    mt = M(at)
    p.tint, p.tone = OAK, rng.uniform(.85, 1)
    p.lathe("BldTimber", [(r * .84, 0), (r, h), (r * .9, h), (r * .8, .06), (0, .06)], segs=16, m=mt, rfn=lambda i, j, a, rr: rr * (1 - .016 * (i % 2)))
    p.tint = p.tone = None
    for z in (.14, .72):
        p.cyl("BldIron", r * (.84 + .16 * z) + .006, .035, segs=16, m=mt @ M((0, 0, h * z)), cap=(False, False), r2=r * (.84 + .16 * z) + .01)
    if water:
        p.cyl("CotWater", r * .88, .004, segs=14, m=mt @ M((0, 0, h * .8)))


def trough(p, at, L, W, H, rot=0, wood=False, rng=None, full=True):
    mt = M(at, (0, 0, rot))
    t = .05 if wood else .1
    slot, tn = ("BldTimber", OAK) if wood else ("BldStone", (.74, .74, .73))
    b = .006 if wood else .025
    for lo, hi in (((-L / 2 + t, -W / 2 + t, 0), (L / 2 - t, W / 2 - t, .1)), ((-L / 2, -W / 2, 0), (L / 2, -W / 2 + t, H)), ((-L / 2, W / 2 - t, 0), (L / 2, W / 2, H)),
                   ((-L / 2 + .006, -W / 2 + t, .05), (-L / 2 + t, W / 2 - t, H - .006)), ((L / 2 - t, -W / 2 + t, .05), (L / 2 - .006, W / 2 - t, H - .006))):
        tbox(p, slot, lo, hi, tn, rng.uniform(.9, 1.05), bevel=b, m=mt)
    if full:
        p.box("CotWater", (-L / 2 + t * .9, -W / 2 + t * .9, H * .74), (L / 2 - t * .9, W / 2 - t * .9, H * .76), m=mt)


def fountain(p, at, rng):
    """A stone post with an iron spout over a trough; back to +Y."""
    trough(p, at, 1.25, .62, .55, rng=rng)
    x, y, z = at
    tbox(p, "BldStone", (x - .5, y + .2, z), (x - .14, y + .5, z + 1.35), (.74, .74, .73), bevel=.025)
    tbox(p, "BldStone", (x - .56, y + .14, z + 1.35), (x - .08, y + .56, z + 1.5), (.74, .74, .73), bevel=.04)
    p.sweep("BldIron", [(x - .32, y + .22, z + 1.0), (x - .32, y + .05, z + 1.02), (x - .32, y - .04, z + .92)], radius=.025, segs=6)


def wheel(p, m, r, rng, n=10):
    """Spoked cart wheel in the x-z plane of m, centred on its origin."""
    p.tint, p.tone = OAK, .8
    ring = [(r * math.cos(2 * PI * k / 20), 0, r * math.sin(2 * PI * k / 20)) for k in range(20)]
    p.sweep("BldTimber", ring, profile=[(-.03, -.035), (.03, -.035), (.03, .035), (-.03, .035)], m=m, closed=True, smooth=False)
    for k in range(n):
        a = 2 * PI * k / n
        rod(p, "BldTimber", m @ Vector((.05 * math.cos(a), 0, .05 * math.sin(a))), m @ Vector(((r - .02) * math.cos(a), 0, (r - .02) * math.sin(a))), .02, segs=5, cap=(False, False))
    p.cyl("BldTimber", .085, .16, segs=10, m=m @ M((0, .08, 0), (90, 0, 0)))
    p.tint = p.tone = None
    p.cyl("BldIron", .05, .18, segs=8, m=m @ M((0, .09, 0), (90, 0, 0)))


def handcart(p, m, rng):
    p.tint = OAK
    for k in range(4):
        p.tone = rng.uniform(.85, 1.05)
        p.box("BldTimber", (-.6, -.36 + .18 * k, .5), (.6, -.185 + .18 * k, .53), m=m)
    for s in (-1, 1):
        for z in (.55, .68):
            p.tone = rng.uniform(.85, 1.05)
            p.box("BldTimber", (-.62, s * .37 - .012, z), (.62, s * .37 + .012, z + .115), m=m)
        p.box("BldTimber", (s * .61 - .012, -.37, .55), (s * .61 + .012, .37, .79), m=m)
        beam(p, "BldTimber", m @ Vector((.6, s * .3, .47)), m @ Vector((-1.75, s * .3, .06)), .05, .06, bevel=0)
    p.tint = p.tone = None
    for s in (-1, 1):
        wheel(p, m @ M((.12, s * .47, .39)), .37, rng, 8)
    rod(p, "BldIron", m @ Vector((.12, -.5, .39)), m @ Vector((.12, .5, .39)), .02, segs=6)


def crate(p, at, rng, rot=0, s=(.62, .42, .3)):
    mt = M(at, (0, 0, rot))
    sx, sy, sz = s
    p.tint = WOOD
    for k in range(3):
        z0, z1 = sz * k / 3 + .008, sz * (k + 1) / 3 - .012
        for lo, hi in (((-sx / 2, -sy / 2, z0), (sx / 2, -sy / 2 + .018, z1)), ((-sx / 2, sy / 2 - .018, z0), (sx / 2, sy / 2, z1)),
                       ((-sx / 2, -sy / 2, z0), (-sx / 2 + .018, sy / 2, z1)), ((sx / 2 - .018, -sy / 2, z0), (sx / 2, sy / 2, z1))):
            p.tone = rng.uniform(.82, 1.08)
            p.box("BldTimber", lo, hi, m=mt)
    for x in (-1, 1):
        for y in (-1, 1):
            p.box("BldTimber", (x * (sx / 2 - .03) - .02, y * (sy / 2 - .03) - .02, 0), (x * (sx / 2 - .03) + .02, y * (sy / 2 - .03) + .02, sz), m=mt)
    p.box("BldTimberDark", (-sx / 2 + .01, -sy / 2 + .01, 0), (sx / 2 - .01, sy / 2 - .01, .03), m=mt)
    p.tint = p.tone = None


def ladder(p, a, b, w, rng):
    a, b = Vector(a), Vector(b)
    s = Vector((w / 2, 0, 0))
    p.tint = OAK
    for q in (-s, s):
        rod(p, "BldTimber", a + q, b + q, .025, segs=6)
    n = int((b - a).length / .3)
    for k in range(1, n):
        c = a.lerp(b, k / n)
        rod(p, "BldTimber", c - s, c + s, .016, segs=5, cap=(False, False))
    p.tint = None


def lantern(p, m, x, z):
    """Wall lantern on an iron bracket."""
    p.sweep("BldIron", [(x, 0, z + .3), (x, -.2, z + .36), (x, -.3, z + .3), (x, -.3, z + .2)], radius=.013, segs=5, m=m)
    p.box("BldIron", (x - .03, -.03, z + .12), (x + .03, 0, z + .4), m=m)
    q = m @ M((x, -.3, z - .16))
    p.lathe("BldIron", [(.0, 0), (.055, 0), (.06, .02)], segs=6, m=q, smooth=False)
    p.tint = (3.5, 2.6, 1.6)
    p.lathe("CotGlass", [(.05, .02), (.085, .24)], segs=6, m=q, smooth=False)
    p.tint = None
    p.lathe("BldIron", [(.1, .235), (.1, .25), (.03, .33), (0, .36)], segs=6, m=q, smooth=False)
    for k in range(6):
        a = PI * k / 3
        rod(p, "BldIron", q @ Vector((.052 * math.cos(a), .052 * math.sin(a), .02)), q @ Vector((.088 * math.cos(a), .088 * math.sin(a), .24)), .006, segs=4, cap=(False, False))


def card(p, c, n, s, rng, kind="vine", shade=(.7, 1.25), roll=None):
    """One cut-out spray of leaves centred at c, facing n, bent along its middle."""
    n = Vector(n).normalized()
    u = n.orthogonal().normalized()
    u = Matrix.Rotation(rng.uniform(0, 2 * PI) if roll is None else roll, 3, n) @ u
    v = n.cross(u)
    c = Vector(c)
    a = s * .5
    u0 = 0.0 if kind == "vine" else .5
    bend = n * s * rng.uniform(.06, .2)
    pts = [c - u * a - v * s - bend, c - v * s + bend * .3, c + u * a - v * s - bend, c - u * a + v * s - bend, c + v * s + bend * .3, c + u * a + v * s - bend]
    uv = [(u0 + .01, .01), (u0 + .25, .01), (u0 + .49, .01), (u0 + .01, .99), (u0 + .25, .99), (u0 + .49, .99)]
    p.tone = rng.uniform(*shade)
    p.tint = (rng.uniform(.9, 1.2), 1, .9)
    p.add("CotLeaf", pts, [(0, 1, 4, 3), (1, 2, 5, 4)], smooth=True, uvs=uv)
    p.tone = p.tint = None


def lemon_pot(p, at, rng, h=1.35):
    x, y, z = at
    p.tint = (.84, .72, .62)
    p.lathe("CotCoppo", [(0, 0), (.19, 0), (.27, .36), (.31, .37), (.31, .45), (.27, .45), (.26, .4)], segs=16, m=M(at))
    p.tint = None
    p.cyl("BldEarth", .26, .004, segs=12, m=M((x, y, z + .4)))
    p.tint = OAK
    top = Vector((x + rng.uniform(-.04, .04), y, z + h - .25))
    rod(p, "BldTimberDark", (x, y, z + .38), top, .026, segs=6, r2=.018)
    p.tint = None
    for _ in range(24):
        d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, .9))).normalized()
        c = top + Vector((0, 0, .12)) + Vector((d.x * .27, d.y * .27, d.z * .3)) * rng.uniform(.55, 1)
        card(p, c, d + Vector((0, 0, .35)), rng.uniform(.17, .23), rng, "lemon", (.75, 1.5))
    for _ in range(9):
        d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(-.2, .8))).normalized()
        c = top + Vector((0, 0, .1)) + Vector((d.x * .35, d.y * .35, d.z * .34))
        p.sphere("BldLemon", (.04, .04, .052), segs=7, rings=5, m=Matrix.Translation(c))


def climber(p, m, pts, rng, n, spread=.28, s=(.16, .26)):
    """Leaves climbing a wall along pts [(x, z)...] in wall frame m, with a stem."""
    P = [Vector((x, -.05, z)) for x, z in pts]
    p.sweep("BldTimberDark", [m @ q for q in P], radius=lambda t: .022 - .014 * t, segs=5)
    for _ in range(n):
        t = rng.random() * (len(P) - 1)
        q = P[int(t)].lerp(P[min(int(t) + 1, len(P) - 1)], t % 1) + Vector((rng.gauss(0, spread * .5), -rng.uniform(.02, .1), rng.gauss(0, spread * .5)))
        card(p, m @ q, m.to_3x3() @ Vector((rng.uniform(-.4, .4), -1, rng.uniform(0, .5))), rng.uniform(*s), rng, "vine")


def onions(p, m, x, z, rng, tint):
    rope(p, [m @ Vector((x, -.05, z)), m @ Vector((x, -.06, z - .85))])
    for k in range(15):
        p.tint, p.tone = tint, rng.uniform(.85, 1.15)
        p.sphere("BldSack", (.052, .05, .05), segs=7, rings=5, m=m @ M((x + (-1) ** k * .045, -.09 - .02 * (k % 3), z - .12 - k * .05)))
    p.tint = p.tone = None


def benchw(p, c, L, rng, stone=False, rot=0):
    mt = M((c[0], c[1], 0), (0, 0, rot))
    if stone:
        tbox(p, "BldStone", (-L / 2, -.2, .38), (L / 2, .2, .48), (.74, .74, .73), bevel=.03, m=mt)
        for s in (-1, 1):
            tbox(p, "BldStone", (s * (L / 2 - .2) - .1, -.16, 0), (s * (L / 2 - .2) + .1, .16, .38), (.74, .74, .73), bevel=.02, m=mt)
        return
    for k in range(2):
        tbox(p, "BldTimber", (-L / 2, -.2 + .2 * k + .004, .46), (L / 2, .2 * k - .004, .52), WOOD, rng.uniform(.85, 1.02), bevel=.008, m=mt)
    for s in (-1, 1):
        for y in (-1, 1):
            p.tint = WOOD
            beam(p, "BldTimber", mt @ Vector((s * (L / 2 - .12), y * .17, 0)), mt @ Vector((s * (L / 2 - .25), y * .11, .46)), .06, bevel=0)
        tbox(p, "BldTimber", (s * (L / 2 - .2) - .03, -.15, .2), (s * (L / 2 - .2) + .03, .15, .26), WOOD, m=mt)
    tbox(p, "BldTimber", (-L / 2 + .2, -.03, .21), (L / 2 - .2, .03, .25), WOOD, m=mt)
    p.tint = None


def post(p, x, y, zt, rng, w=.17, depth=.5):
    tbox(p, "BldTimber", (x - w / 2, y - w / 2, -depth), (x + w / 2, y + w / 2, zt), WOOD, rng.uniform(.85, .98), bevel=.02)


def tbeam(p, a, b, w, h, rng, bevel=.015):
    p.tint, p.tone = WOOD, rng.uniform(.85, .98)
    beam(p, "BldTimber", a, b, w, h, bevel=bevel)
    p.tint = p.tone = None


# ================================================================ 1. cottage with a lean-to

def leanto(p, q, rng, lv):
    W, D, T, RISE = 6.8, 4.6, .42, 1.2
    H = 2.75 if lv == 1 else 5.25
    x0, x1, y0, y1 = -W / 2, W / 2, -D / 2, D / 2
    plinth(p, x0, x1, y0, y1)
    mf, mr, mb, ml = wf_front(x0, y0), wf_right(x1, y0), wf_back(x1, y1), wf_left(x0, y1)
    DOOR, WIN = (1.55, 1.08, 0, 2.12), (4.75, .86, 1.0, 2.12)
    fh = [hole(WIN)] + ([hole((1.75, .92, 3.5, 4.66)), hole((5.2, .92, 3.5, 4.66))] if lv == 2 else [])
    kw = dict(rim=T, reveal=.3, grid=.9, skip_sides=True)
    dl, dr = DOOR[0] - DOOR[1] / 2, DOOR[0] + DOOR[1] / 2
    wall_poly(p, "BldRubble", [(0, 0), (dl, 0), (dl, 2.12), (dr, 2.12), (dr, 0), (W, 0), (W, H), (0, H)], fh, m=mf, **kw)
    coat(p, OCHRE, mf, W, [(0, 1.15), (.7, 1.55), (dl - .02, 1.5), (dl, 2.13), (dr, 2.13), (dr + .03, 1.35), (3.1, 1.2), (3.7, .75), (4.3, .62), (5.3, .5), (5.9, 1.0), (6.3, 1.55), (W, 1.7)],
         [(0, H), (W, H)], rng, fh, door=(dl, dr))
    back = [hole((2.0, .8, 1.05, 2.0)), hole((5.0, .5, 1.3, 1.9))] + ([hole((2.0, .85, 3.5, 4.6)), hole((4.9, .85, 3.5, 4.6))] if lv == 2 else [])
    wall_poly(p, "BldRubble", outline(W, H), back, m=mb, **kw)
    coat(p, OCHRE, mb, W, [(0, 1.0), (1.2, .7), (2.8, .85), (4.2, 1.2), (5.6, .8), (W, 1.1)], [(0, H), (W, H)], rng, back)
    lh = [hole((2.75, .78, 3.55, 4.6))] if lv == 2 else []
    rh = [hole((2.3, .8, 3.5, 4.6))] if lv == 2 else [hole((2.3, .6, 1.2, 2.0))]
    for m, hs in ((ml, lh), (mr, rh)):
        wall_poly(p, "BldRubble", outline(D, H, gable=RISE), hs, m=m, **kw)
        coat(p, OCHRE, m, D, [(0, .9), (1.2, .6), (2.4, .75), (3.6, .55), (D, 1.2)], [(0, H), (D / 2, H + RISE), (D, H)], rng, hs)
    proud_stones(p, mf, rng, [(3.0, 6.6, .15, .7), (2.5, 3.6, .15, 1.1), (.3, .8, .2, 1.2)], 16)
    corners(p, x0, x1, y0, y1, 0, H - .05, rng)
    cdoor(p, mf, DOOR[0], DOOR[1], DOOR[3], rng)
    cwindow(p, mf, *WIN, rng)
    cwindow(p, mb, 2.0, .8, 1.05, 2.0, rng)
    p.box("BldDark", (4.73, .24, 1.28), (5.27, .26, 1.92), m=mb)
    bars(p, mb, 5.0, 1.3, .5, .6, nv=2, nh=1)
    if lv == 2:
        g = dict(shut="BldDoorGreen", tint=GREEN)
        for a in (1.75, 5.2):
            cwindow(p, mf, a, .92, 3.5, 4.66, rng, **g)
        for a in (2.0, 4.9):
            cwindow(p, mb, a, .85, 3.5, 4.6, rng, **g)
        cwindow(p, ml, 2.75, .78, 3.55, 4.6, rng, **g)
        cwindow(p, mr, 2.3, .8, 3.5, 4.6, rng, **g)
    else:
        cwindow(p, mr, 2.3, .6, 1.2, 2.0, rng, leaves=False)
    gable_roof(p, x0, x1, y0, y1, H, RISE, rng, down=1)
    chimney(p, 1.9, .75, H + RISE - .75, H + RISE + .85, rng)
    # the lean-to on the left gable
    ya, yb, xo = y0 + .1, y0 + 3.1, x0 - 1.9
    shed_roof(p, (x0, ya - .2), (x0, yb + .2), (-1, 0), 2.15, 2.62, 1.98, rng, gut=False, rafters=.5)
    for yy in (ya + .08, yb - .08):
        post(p, xo, yy, 1.92, rng)
        tbeam(p, (xo - .12, yy, 2.0), (x0, yy, 2.0), .13, .17, rng)
        tbeam(p, (xo, yy, 1.35), (xo + .55, yy, 1.94), .09, .11, rng)
    tbeam(p, (xo, ya - .15, 1.98), (xo, yb + .15, 1.98), .15, .17, rng)
    tbeam(p, (x0 - .07, ya - .1, 2.42), (x0 - .07, yb + .1, 2.42), .12, .16, rng)
    # ---- props
    logs(q, (x0 - .95, y0 + 1.15, 0), 1.75, 5, rng, axis="y", n0=6)
    beam(q, "BldTimber", (x0 - .06, y0 + .3, 1.75), (x0 - .06, y0 + 1.6, 1.75), .05, .1)
    for yy, k, dz in ((.5, "fork", 1.7), (.85, "spade", 1.72), (1.15, "rake", 1.8)):
        tool(q, (x0 - .34, y0 + yy + .1, .02), (x0 - .09, y0 + yy, dz), k, rng)
    coil = [(x0 - .12, y0 + 1.45 + .13 * math.sin(2 * PI * k / 10), 1.55 + .2 * math.cos(2 * PI * k / 10)) for k in range(24)]
    rope(q, coil, r=.016, segs=5)
    tub(q, (x0 - .95, y0 + .1, 0), rng, .33, .55)
    tub(q, (x0 - 1.5, y0 - .15, 0), rng, .16, .26)
    tub(q, (xo + .1, yb - .5, 0), rng, .24, .48)
    tool(q, (x0 + .62, y0 - .34, .02), (x0 + .5, y0 - .05, 1.45), "fork", rng)
    benchw(q, (x0 + 3.95, y0 - .42), 1.75, rng)
    amphora(q, (x0 + 2.72, y0 - .42, 0), rng, .95)
    logs(q, (x0 + 5.05, y0 - .72, 0), .62, 4, rng, axis="y", n0=5, r=.08)
    wheel(q, M((x1 - .52, y0 - .17, .56), (-12, 0, 0)), .52, rng, 12)
    trough(q, (x1 + 1.0, y0 + .6, 0), 1.3, .6, .48, rot=90, rng=rng)
    amphora(q, (x1 + 1.0, y0 - .5, 0), rng, .9, handles=False)
    if lv == 2:
        for dx, h in ((-.5, .34), (-.05, .26)):
            at = (x0 + 3.95 + dx, y0 - .42, .52)
            q.tint = (.84, .72, .62)
            q.lathe("CotCoppo", [(0, 0), (.09, 0), (.13, .2), (.145, .2), (.145, .24), (.12, .24)], segs=12, m=M(at))
            q.tint = None
            for _ in range(7):
                card(q, (at[0] + rng.gauss(0, .05), at[1] + rng.gauss(0, .05), at[2] + .25 + rng.uniform(0, h * .5)), (rng.gauss(0, .6), rng.gauss(0, .6), 1), .13, rng, "lemon", (1.2, 2.0))
        trough(q, (x0 + 4.5, y0 - .42, .52), .6, .3, .16, wood=True, rng=rng)
        climber(q, mf, [(6.45, .1), (6.3, 1.2), (6.4, 2.3)], rng, 12, .25)


# ================================================================ 2. long farmhouse with a porch

def porch(p, q, rng, lv):
    W, D, H, T, RISE = 8.8, 5.0, 2.75, .45, 1.3
    x0, x1, y0, y1 = -W / 2, W / 2, -D / 2, D / 2
    plinth(p, x0, x1, y0, y1)
    mf, mr, mb, ml = wf_front(x0, y0), wf_right(x1, y0), wf_back(x1, y1), wf_left(x0, y1)
    DX, DW, DH = 2.35, 1.1, 2.1
    WIN = (4.35, .84, 1.0, 2.1)
    kw = dict(rim=T, reveal=.32, grid=.9, skip_sides=True)
    dl, dr = DX - DW / 2, DX + DW / 2
    door = [(0, 0), (dl, 0), (dl, DH), (dr, DH), (dr, 0), (W, 0), (W, H)] + ([(7.25, H), (7.25, 5.0), (2.95, 5.0), (2.95, H)] if lv == 2 else []) + [(0, H)]
    fhs = [hole(WIN)] + ([hole((4.1, .9, 3.4, 4.5)), hole((6.15, .9, 3.4, 4.5))] if lv == 2 else [])
    wall_poly(p, "BldRubble", door, fhs, m=mf, **kw)
    bh = [hole((2.2, .8, 1.05, 2.05)), hole((6.4, .8, 1.05, 2.05))]
    if lv == 2:
        bh += [hole((2.7, .9, 3.4, 4.5)), hole((4.75, .9, 3.4, 4.5))]
    wall_poly(p, "BldRubble", outline(W, H) if lv == 1 else [(0, 0), (W, 0), (W, H), (5.85, H), (5.85, 5.0), (1.55, 5.0), (1.55, H), (0, H)], bh, m=mb, **kw)
    LW, VENT = (1.75, .6, 1.15, 2.15), (D / 2, .32, 2.75, 3.3)
    lh = [hole(LW), hole(VENT)] if lv == 1 else [hole(VENT)]
    wall_poly(p, "BldRubble", outline(D, H, gable=RISE), lh, m=ml, **kw)
    wall_poly(p, "BldRubble", outline(D, H, gable=RISE), [hole(VENT)], m=mr, **kw)
    corners(p, x0, x1, y0, y1, 0, H - .05, rng)
    cdoor(p, mf, DX, DW, DH, rng)
    sh = dict(shut="BldDoorGreen", tint=GREEN) if lv == 2 else {}
    cwindow(p, mf, *WIN, rng, lintel="timber", **sh)
    for b in (2.2, 6.4):
        cwindow(p, mb, b, .8, 1.05, 2.05, rng, lintel="timber", **sh)
    for m in (ml, mr):
        p.box("BldDark", (VENT[0] - .18, .24, VENT[2] - .02), (VENT[0] + .18, .26, VENT[3] + .02), m=m)
        tbox(p, "BldStone", (VENT[0] - .3, -.05, VENT[3]), (VENT[0] + .3, .1, VENT[3] + .13), bevel=.015, m=m)
        tbox(p, "BldStone", (VENT[0] - .26, -.07, VENT[2] - .09), (VENT[0] + .26, .1, VENT[2]), bevel=.015, m=m)
    if lv == 1:
        cwindow(p, ml, *LW, rng, lintel="timber", leaves=False)
        proud_stones(p, mf, rng, [(.6, W - .3, .2, 2.55)], 46, [(dl - .3, dr + .3, 0, 2.4), (3.4, 5.3, .85, 2.3)])
        proud_stones(p, ml, rng, [(.5, D - .5, .2, 2.7)], 26, [(1.3, 2.2, 1, 2.3)])
        proud_stones(p, mr, rng, [(.5, D - .5, .2, 2.7)], 20)
        proud_stones(p, mb, rng, [(.5, W - .5, .2, 2.5)], 24, [(1.4, 3.0, .9, 2.2), (5.6, 7.2, .9, 2.2)])
        gable_roof(p, x0, x1, y0, y1, H, RISE, rng, gut=(True, True))
        chimney(p, x0 + 1.75, -1.05, H + RISE - 1.15, H + RISE + .55, rng, CREAM)
    else:
        ta, tb, TH = x0 + 2.95, x0 + 7.25, 5.0                        # the raised middle
        coat(p, CREAM, mf, W, [(0, .5), (.8, .85), (dl - .02, 1.0), (dl, DH + .01), (dr, DH + .01), (dr + .03, 1.1), (3.6, .75), (4.5, .5), (5.2, 1.0), (6.6, 1.25), (7.8, .9), (W, 1.2)],
             [(0, H), (2.95, H), (2.95, TH), (7.25, TH), (7.25, H), (W, H)], rng, fhs, door=(dl, dr))
        coat(p, CREAM, mb, W, [(0, .7), (2, .5), (4, .9), (6, .55), (W, .9)], [(0, H), (1.55, H), (1.55, TH), (5.85, TH), (5.85, H), (W, H)], rng, bh)
        for m in (ml, mr):
            coat(p, CREAM, m, D, [(0, .8), (1.2, .45), (2.8, .6), (4, .4), (D, .8)], [(0, H), (D / 2, H + RISE), (D, H)], rng, [hole(VENT)])
        for m, xs in ((mf, (4.1, 6.15)), (mb, (2.7, 4.75))):
            for a in xs:
                cwindow(p, m, a, .9, 3.4, 4.5, rng, **sh)
        for m in (wf_left(ta, y1), wf_right(tb, y0)):
            g = [(0, H - .05), (D, H - .05), (D, TH), (D / 2, TH + RISE), (0, TH)]
            wall_poly(p, "BldRubble", g, [], m=m, rim=T, grid=.9, skip_sides=True)
            coat(p, CREAM, m, D, [(0, H - .02), (D, H - .02)], [(0, TH), (D / 2, TH + RISE), (D, TH)], rng, amp=0)
        corners(p, ta, tb, y0, y1, H, TH - .05, rng)
        gable_roof(p, x0, ta, y0, y1, H, RISE, rng, right=False)
        gable_roof(p, tb, x1, y0, y1, H, RISE, rng, left=False)
        gable_roof(p, ta, tb, y0, y1, TH, RISE, rng, down=1)
        chimney(p, tb - .95, .8, TH + RISE - .8, TH + RISE + .8, rng, CREAM)
    # ---- the porch
    pa, pb, OUT = x0 + 5.35, x1 + .25, 3.1
    shed_roof(p, (pa - .15, y0 - .02), (pb + .15, y0 - .02), (0, -1), OUT + .35, 2.66, 2.08, rng, gut=False, rafters=.55)
    yo = y0 - OUT
    for xx in (pa + .05, pb - .05):
        post(p, xx, yo, 2.0, rng, .2)
        tbeam(p, (xx, yo - .12, 2.06), (xx, y0, 2.06), .15, .18, rng)
        tbeam(p, (xx, yo + .02, 1.35), (xx, yo + .68, 2.0), .1, .12, rng)
        sg = 1 if xx < 0 or xx == pa + .05 else -1
        tbeam(p, (xx, yo, 1.35), (xx + sg * .65, yo, 2.0), .1, .12, rng)
        post(p, xx, y0 - .12, 2.5, rng, .16)
    tbeam(p, (pa - .12, yo, 2.06), (pb + .12, yo, 2.06), .17, .2, rng)
    tbeam(p, (pa - .1, y0 - .08, 2.46), (pb + .1, y0 - .08, 2.46), .14, .18, rng)
    if lv == 2:                                                        # ---- the bread oven on the left gable
        ox, oy = x0 - .62, y0 + 1.3
        f, p.fix = p.fix, 1
        p.box("CotBrick", (ox - .68, oy - .72, -.4), (ox + .62, oy + .72, .28))
        p.box("CotBrick", (ox - .68, oy - .72, .28), (ox - .42, oy + .72, .86))
        p.box("CotBrick", (ox + .36, oy - .72, .28), (ox + .62, oy + .72, .86))
        p.box("CotBrick", (ox - .68, oy + .5, .28), (ox + .62, oy + .72, .86))
        p.fix = f
        p.box("BldDark", (ox - .42, oy + .42, .28), (ox + .36, oy + .5, .86))
        tbox(p, "BldStone", (ox - .76, oy - .84, .86), (ox + .62, oy + .74, .97), bevel=.02)
        p.tone = 1.0
        p.sphere(CREAM, (.66, .68, .74), segs=18, rings=10, m=M((ox - .02, oy + .05, .97)))
        p.tone = None
        B.vring(p, "CotBrick", ox - .02, .99, .27, .43, 0, PI, 11, M((0, oy - .62, 0)), y0=-.14, y1=.3, rng=rng)
        p.cyl("BldDark", .28, .02, segs=16, m=M((ox - .02, oy - .6, 1.0), (90, 0, 0)))
        logs(p, (ox - .38, oy - .5, .28), .7, 3, rng, n0=5, r=.07)
        tbox(p, CREAM, (ox - .02 - .17, oy + .0, 1.55), (ox + .15, oy + .34, 2.12))
        shed_roof(p, (x0, oy - .95), (x0, oy + .95), (-1, 0), 1.35, 2.52, 2.05, rng, gut=False, rafters=.45)
        for yy in (oy - .85, oy + .85):
            tbeam(p, (x0, yy, 1.5), (x0 - 1.0, yy, 2.02), .09, .1, rng)
            tbeam(p, (x0, yy, 2.04), (x0 - 1.25, yy, 2.04), .09, .11, rng)
    # ---- props
    lantern(p, mf, 1.05, 1.85)
    tool(q, (x0 + .98, y0 - .34, .02), (x0 + .85, y0 - .06, 1.45), "fork", rng)
    tub(q, (x0 + 3.45, y0 - .42, 0), rng, .22, .36)
    basket(q, (x0 + 3.98, y0 - .4, 0), rng, .24, .36, NUTS)
    sackup(q, (x0 + 4.55, y0 - .38, 0), rng)
    for xx in (5.05, 5.6):
        tool(q, (x0 + xx + .1, y0 - .45, .02), (x0 + xx, y0 - .06, 1.5), "spade", rng)
    logs(q, (x0 + 5.75, y0 - 1.0, 0), .9, 5, rng, axis="y", n0=8, r=.072)
    beam(q, "BldTimber", (x0 + 5.5, y0 - .06, 1.75), (x0 + 7.4, y0 - .06, 1.75), .05, .1)
    for k in range(2):
        cask(q, M((x0 + 7.15 + k * .72, y0 - .18, .34), (90, 0, 0)), rng, h=.85, r=.32)
    B.barrel(q, M((x1 - .1, y0 - .55, 0)), rng, h=.95, r=.33)
    B.barrel(q, M((x1 + .75, y0 - 1.9, 0)), rng, h=.85, r=.31)
    tx, ty = x1 - .5, y0 - 1.75
    for k in range(3):
        tbox(q, "BldTimber", (tx - .42 + .28 * k, ty - .7, .74), (tx - .15 + .28 * k, ty + .7, .8), WOOD, rng.uniform(.85, 1), bevel=.006)
    for sx in (-1, 1):
        for sy in (-1, 1):
            tbox(q, "BldTimber", (tx + sx * .34 - .045, ty + sy * .58 - .045, 0), (tx + sx * .34 + .045, ty + sy * .58 + .045, .74), WOOD)
    tbox(q, "BldTimber", (tx - .36, ty - .56, .18), (tx + .36, ty + .56, .22), WOOD)
    tbox(q, "BldTimberDark", (tx - .2, ty - .1, .8), (tx + .12, ty, .9))
    crate(q, (tx, ty + .2, .22), rng)
    xp = pa + .05
    basket(q, (xp + .75, yo + .35, 0), rng, .27, .42, LEMONS)
    basket(q, (xp + .95, yo + .95, 0), rng, .27, .42, LIMES)
    basket(q, (xp + 1.4, yo + .3, 0), rng, .26, .36, PLUMS)
    basket(q, (xp - .42, yo + .1, 0), rng, .26, .26)
    sackup(q, (pb - .45, yo + .25, 0), rng, 1.1)
    trough(q, (x1 - .6, yo - 1.4, 0), 1.7, .55, .42, rot=-14, wood=True, rng=rng)
    if lv == 1:
        trough(q, (x0 - .42, y0 + .7, 0), 1.5, .5, .48, rot=90, wood=True, rng=rng)
        climber(q, ml, [(4.0, .1), (3.6, 1.0), (3.75, 1.9), (3.5, 2.5)], rng, 16, .25)
    else:
        lemon_pot(q, (x0 - .15, y0 - .65, 0), rng)
        lemon_pot(q, (x0 + 1.2, y0 - .75, 0), rng, 1.45)
        lemon_pot(q, (x0 - 1.75, y0 + 1.6, 0), rng, 1.2)


# ================================================================ 3. hillside house with an outside stair

def stair(p, q, rng, lv):
    W, D, T, RISE, F = 6.6, 4.8, .45, 1.2, 2.72
    H = 5.35 if lv == 1 else 7.95
    x0, x1, y0, y1 = -W / 2, W / 2, -D / 2, D / 2
    WX, wy1 = x0 - 2.9, y1 - .6                                        # the wing: x WX..x0
    wl = x0 - WX
    ZH, ZL = 3.3, 2.2
    plinth(p, x0, x1, y0, y1)
    plinth(p, WX, x0, y0, wy1)
    mf, mr, mb, ml = wf_front(x0, y0), wf_right(x1, y0), wf_back(x1, y1), wf_left(x0, y1)
    kw = dict(rim=T, reveal=.3, grid=.9, skip_sides=True)
    DX, DW, DH = .78, 1.0, 2.1
    UX, UW = 3.6, .98                                                  # the upper door
    UW1 = [(1.75, .88, 3.65, 4.75), (5.6, .88, 3.65, 4.75)]
    UW2 = [(1.75, .88, 6.25, 7.35), (5.6, .88, 6.25, 7.35)]
    fh = [hole(w) for w in UW1] + [hole((UX, UW, F, F + 2.08))] + ([hole(w) for w in UW2] if lv == 2 else [])
    dl, dr = DX - DW / 2, DX + DW / 2
    wall_poly(p, "BldRubble", [(0, 0), (dl, 0), (dl, DH), (dr, DH), (dr, 0), (W, 0), (W, H), (0, H)], fh, m=mf, **kw)
    coat(p, OCHRE, mf, W, [(0, 2.3), (.9, 2.5), (1.6, 1.3), (2.2, .9), (3.0, 1.4), (4.6, 2.9), (5.4, 2.6), (W, 3.2)], [(0, H), (W, H)], rng, fh, amp=.14)
    bh = [hole((1.8, .85, 3.65, 4.75)), hole((4.8, .85, 3.65, 4.75)), hole((4.8, .6, 1.2, 1.9))] + ([hole((1.8, .85, 6.25, 7.35)), hole((4.8, .85, 6.25, 7.35))] if lv == 2 else [])
    wall_poly(p, "BldRubble", outline(W, H), bh, m=mb, **kw)
    coat(p, OCHRE, mb, W, [(0, 2.4), (1.6, 2.1), (3.2, 2.6), (5, 2.2), (W, 2.5)], [(0, H), (W, H)], rng, [h_ for i_, h_ in enumerate(bh) if i_ != 2], amp=.14)
    zt = 4.35 if lv == 1 else 6.45
    lh = [hole((2.6, .6, zt - .5, zt + .35))]
    rh = [hole((2.4, .8, 3.65, 4.75))]
    wall_poly(p, "BldRubble", outline(D, H, gable=RISE), lh, m=ml, **kw)
    coat(p, OCHRE, ml, D, [(0, 2.6), (1.4, 2.9), (3, 3.1), (D, 3.3)], [(0, H), (D / 2, H + RISE), (D, H)], rng, lh, amp=.12)
    wall_poly(p, "BldRubble", outline(D, H, gable=RISE), rh, m=mr, **kw)
    coat(p, OCHRE, mr, D, [(0, 2.5), (1.4, 1.9), (3, 2.4), (D, 2.1)], [(0, H), (D / 2, H + RISE), (D, H)], rng, rh, amp=.12)
    # ---- the wing
    ww = (1.35, .86, 1.0, 1.95)
    mw, mwl, mwb = wf_front(WX, y0), wf_left(WX, wy1), wf_back(x0, wy1)
    wd = wy1 - y0
    wall_poly(p, "BldRubble", [(0, 0), (wl, 0), (wl, ZH), (0, ZL)], [hole(ww)], m=mw, **kw)
    coat(p, OCHRE, mw, wl, [(0, 1.9), (.6, 1.2), (.95, .75), (1.8, .6), (2.3, 1.0), (wl, 1.9)], [(0, ZL), (wl, ZH)], rng, [hole(ww)], amp=.12)
    wall_poly(p, "BldRubble", outline(wd, ZL), [], m=mwl, **kw)
    coat(p, OCHRE, mwl, wd, [(0, .9), (1.5, .7), (3, 1.1), (wd, 1.3)], [(0, ZL), (wd, ZL)], rng)
    wall_poly(p, "BldRubble", [(0, 0), (wl, 0), (wl, ZL), (0, ZH)], [], m=mwb, **kw)
    coat(p, OCHRE, mwb, wl, [(0, 1.5), (1.4, 1.0), (wl, 1.3)], [(0, ZH), (wl, ZL)], rng)
    cwindow(p, mw, *ww, rng, lintel="timber")
    corners(p, WX, x0, y0, wy1, 0, ZL - .03, rng, (1, 0, 0, 1))
    corners(p, x0, x1, y0, y1, 0, H - .05, rng, (0, 1, 1, 1))
    quoins(p, "BldStone", x0, y0, 1, 1, ZH + .1, H - .05, rng, h=.33, long=.56, short=.3, proud=.045, bevel=.028)
    k = (ZH - ZL) / wl
    shed_roof(p, (x0, y0 - .3), (x0, wy1 + .3), (-1, 0), wl + .38, ZH + .12, ZH + .12 - k * (wl + .38), rng, gut=True, rafters=.6)
    # ---- doors and windows
    cdoor(p, mf, DX, DW, DH, rng)
    cdoor(p, mf, UX, UW, 2.08, rng, z0=F, step=False, lintel="timber" if lv == 1 else "stone")
    for w in UW1 + (UW2 if lv == 2 else []):
        cwindow(p, mf, *w, rng, tint=OLIVE if w[0] < 3 or lv == 2 else OAK)
    for hx, z in [(1.8, 3.65), (4.8, 3.65)] + ([(1.8, 6.25), (4.8, 6.25)] if lv == 2 else []):
        cwindow(p, mb, hx, .85, z, z + 1.1, rng, tint=OLIVE)
    p.box("BldDark", (4.48, .24, 1.18), (5.12, .26, 1.92), m=mb)
    bars(p, mb, 4.8, 1.2, .6, .7, nv=3, nh=1)
    cwindow(p, ml, 2.6, .6, zt - .5, zt + .35, rng, tint=OLIVE)
    cwindow(p, mr, 2.4, .8, 3.65, 4.75, rng, tint=OLIVE)
    gable_roof(p, x0, x1, y0, y1, H, RISE, rng, down=1)
    chimney(p, 1.85, .75, H + RISE - .75, H + RISE + .7, rng)
    # ---- the stair block: landing in front of the upper door, steps down to +X
    la, lb, dp = x0 + 2.35, x0 + 4.85, 1.6
    ys = y0 - dp
    n, tr = 16, .285
    rz = F / n
    xe = lb + (n - 1) * tr
    ms = wf_front(la, ys)
    L = xe - la
    wt = .24
    V = (1.25, .5, 1.35, 1.95)
    if lv == 1:
        side = [(0, 0), (L, 0), (L, .85), (lb - la + .1, F + .85), (0, F + .85)]
    else:
        side = [(0, 0), (L, 0), (L, .85), (lb - la + .1, F + .85), (lb - la - .4, F + .85), (lb - la - .4, F), (0, F)]
    wall_poly(p, "BldRubble", side, [hole(V)], m=ms, rim=wt, reveal=wt, grid=.8)
    quad(p, "BldRubble", [(la + L, ys + wt, 0), (la + L, ys + wt, .85), (lb + .1, ys + wt, F + .85), (lb + .1, ys + wt, 0)], (0, 1, 0))
    if lv == 1:
        quad(p, "BldRubble", [(la, ys + wt, F), (la, ys + wt, F + .85), (lb + .1, ys + wt, F + .85), (lb + .1, ys + wt, F)], (0, 1, 0))
    else:
        quad(p, "BldRubble", [(lb - .4, ys + wt, F), (lb - .4, ys + wt, F + .85), (lb + .1, ys + wt, F + .85), (lb + .1, ys + wt, F)], (0, 1, 0))
    msl = wf_left(la, y0)
    zl = F + .85 if lv == 1 else F
    wall_poly(p, "BldRubble", outline(dp, zl), [], m=msl, rim=wt, grid=.8, skip_sides=True)
    if lv == 1:
        quad(p, "BldRubble", [(la + wt, ys, F), (la + wt, y0, F), (la + wt, y0, zl), (la + wt, ys, zl)], (1, 0, 0))
    plinth(p, la, xe, ys, y0)
    p.fix = 1
    for k_ in range(int((xe - x1) / tr) + 1):                          # the stair's back face, where it passes the house corner
        xb_, zz_ = xe - k_ * tr + .03, (k_ + 1) * rz - .03
        p.add("BldRubble", [(xb_, y0 - .004, 0), (xb_ - tr, y0 - .004, 0), (xb_ - tr, y0 - .004, zz_), (xb_, y0 - .004, zz_)], [(0, 1, 2, 3)])
    p.fix = 0
    if lv == 1:
        tbox(p, "BldStone", (la + wt - .02, ys + wt - .02, F - .12), (lb, y0, F))
        tbox(p, "BldStone", (la - .045, ys - .045, F - .16), (la + wt + .05, ys + wt + .05, zl + .11), tone=.97, bevel=.03)
    else:
        tbox(p, "BldStone", (la - .05, ys - .05, F - .14), (lb, y0, F), tone=1.0, bevel=.025)
    for i in range(1, n):
        xa = lb + (i - 1) * tr
        tbox(p, "BldStone", (xa, ys + wt - .02, max(F - i * rz - .4, -.2)), (xa + tr + .03, y0, F - i * rz), (.74, .73, .70), rng.uniform(.9, 1.06), bevel=.015)
    for a, z, sx, sy, fr in ((la, zl, 1, 1, 1),):                       # quoins on the block's free corner
        quoins(p, "BldStone", a, ys, 1, 1, 0, F - .15, rng, h=.33, long=.5, short=.28, proud=.04, bevel=.025)
    quoins(p, "BldStone", xe, ys, -1, 1, 0, .83, rng, h=.28, long=.4, short=.25, proud=.04, bevel=.025)
    # coping
    def cope(a, b, w=.34):
        a, b = Vector(a), Vector(b)
        m_ = max(1, round((b - a).length / .62))
        for k_ in range(m_):
            p.tone = rng.uniform(.95, 1.1)
            beam(p, "BldStone", a.lerp(b, (k_ + .012) / m_), a.lerp(b, (k_ + .988) / m_), w, .1, bevel=.02)
        p.tone = None
    yc = ys + wt / 2
    cope((lb + .1, yc, F + .9), (xe + .05, yc, .9))
    if lv == 1:
        cope((la - .04, yc, F + .9), (lb + .1, yc, F + .9))
        cope((la + wt / 2, ys + .05, F + .9), (la + wt / 2, y0, F + .9))
    else:
        cope((lb - .44, yc, F + .9), (lb + .1, yc, F + .9))
        for a, b in (((la + .06, ys + .06), (lb - .42, ys + .06)), ((la + .06, ys + .06), (la + .06, y0 - .03))):   # wrought-iron rail
            a, b = Vector((*a, F)), Vector((*b, F))
            up = Vector((0, 0, 1))
            for z in (.08, .7, .86):
                rod(p, "BldIron", a + up * z, b + up * z, .014 if z < .8 else .02, segs=5)
            ln = (b - a).length
            nb = max(2, round(ln / .13))
            for i in range(nb + 1):
                c = a.lerp(b, i / nb)
                big = i in (0, nb)
                rod(p, "BldIron", c, c + up * .86, .018 if big else .008, segs=4, cap=(False, False))
                if i < nb:
                    cc = a.lerp(b, (i + .5) / nb) + up * .78
                    d = (b - a).normalized()
                    p.sweep("BldIron", [cc + d * .05 * math.cos(2 * PI * t / 8) + up * .05 * math.sin(2 * PI * t / 8) for t in range(8)], radius=.006, segs=3, closed=True)
    p.box("BldDark", (V[0] - .27, wt + .01, V[2] - .02), (V[0] + .27, wt + .02, V[3] + .02), m=ms)
    bars(p, ms, V[0], V[2], V[1], V[3] - V[2], y=.08, nv=3, nh=2)
    tbox(p, "BldStone", (V[0] - .4, -.04, V[3]), (V[0] + .4, .1, V[3] + .15), bevel=.015, m=ms)
    tbox(p, "BldStone", (V[0] - .36, -.06, V[2] - .1), (V[0] + .36, .1, V[2]), bevel=.015, m=ms)
    proud_stones(p, ms, rng, [(.5, 2.5, .2, 2.5), (2.5, 4.0, .2, 1.4)], 22, [(.8, 1.7, 1.1, 2.2)])
    # ---- awning or pergola over the lower door
    xd = x0 + DX
    if lv == 1:
        shed_roof(p, (xd - .85, y0), (xd + .85, y0), (0, -1), .95, 2.92, 2.6, rng, gut=False, rafters=0)
        for s in (-1, 1):
            tbeam(p, (xd + s * .7, y0, 2.25), (xd + s * .7, y0 - .72, 2.58), .09, .1, rng)
            tbeam(p, (xd + s * .7, y0, 2.62), (xd + s * .7, y0 - .88, 2.55), .09, .1, rng)
    else:
        pa, pb, po, pz = xd - .85, la + .5, ys - .5, 2.42
        for xx in (pa, pb):
            post(p, xx, po, pz, rng, .14)
            tbeam(p, (xx, po - .25, pz + .07), (xx, y0 if xx < la else ys, pz + .07), .12, .15, rng)
        tbeam(p, (pa - .25, po, pz - .06), (pb + .25, po, pz - .06), .12, .14, rng)
        k_ = pa - .15
        while k_ < pb + .2:
            tbeam(p, (k_, po - .4, pz + .2), (k_, y0 if k_ < la - .1 else ys, pz + .2), .07, .11, rng, 0)
            k_ += .33
        for xx, n_ in ((pa, 22), (pb, 22)):
            st = [(xx + .1 * math.cos(t * .9), po + .1 * math.sin(t * .9), pz * t / 12) for t in range(13)]
            q.sweep("BldTimberDark", st, radius=lambda t: .03 - .014 * t, segs=5)
            for _ in range(n_):
                z, a = rng.uniform(.5, pz), rng.uniform(0, 2 * PI)
                card(q, (xx + .13 * math.cos(a), po + .13 * math.sin(a), z), (math.cos(a), math.sin(a), .4), rng.uniform(.13, .2), rng)
        for _ in range(95):
            x, y = rng.uniform(pa - .3, pb + .3), rng.uniform(po - .4, ys - .05)
            if x < la:
                y = rng.uniform(po - .4, y0 - .15)
            card(q, (x, y, pz + .3 + rng.uniform(0, .14)), (rng.uniform(-.6, .6), rng.uniform(-.6, .6), 1), rng.uniform(.22, .34), rng, shade=(.8, 1.5))
        for _ in range(30):
            card(q, (rng.uniform(pa - .3, pb + .3), po - .42, pz + .16 - rng.uniform(0, .25)), (rng.uniform(-.4, .4), -1, .2), rng.uniform(.14, .22), rng)
    # ---- wood shelter on the wing's outer wall
    sy0, sy1 = y0 + .7, y0 + 2.6
    shed_roof(p, (WX, sy0 - .12), (WX, sy1 + .12), (-1, 0), 1.05, 1.98, 1.62, rng, gut=False, rafters=.45)
    for yy in (sy0, sy1):
        post(p, WX - .88, yy, 1.58, rng, .11)
        tbeam(p, (WX - .95, yy, 1.6), (WX, yy, 1.6), .09, .1, rng)
    logs(q, (WX - .8, sy0 + .1, 0), 1.7, 8, rng, axis="y", n0=5, r=.078)
    # ---- props
    lantern(p, mf, .22, 3.75)
    ws = wl
    for xx, kd, h in ((.28, "rake", 1.75), (.62, "broom", 1.6)):
        tool(q, (WX + xx, y0 - .4, .02), (WX + xx - .1, y0 - .06, h), kd, rng)
    tool(q, (WX - .34, y0 + .25, .02), (WX - .06, y0 + .3, 1.6), "fork", rng)
    sackup(q, (WX - .25, y0 - .35, 0), rng, 1.1)
    basket(q, (WX + .28, y0 - .72, 0), rng, .27, .4, PLUMS)
    trough(q, (WX + 1.55, y0 - .5, 0), 1.35, .62, .48, rng=rng, full=False)
    basket(q, (WX + 2.45, y0 - .36, 0), rng, .2, .32)
    onions(q, mf, 1.62, 1.95, rng, (.95, .72, .40))
    onions(q, mf, 1.95, 1.95, rng, (.62, .25, .36))
    benchw(q, (x0 + 1.75, y0 - .3), .95, rng, stone=True)
    amphora(q, (la - .25, ys + .45, 0), rng, .85)
    amphora(q, (la - .3, ys - .12, 0), rng, .6, handles=False)
    amphora(q, (la + .35, ys - .45, 0), rng, .85, handles=False)
    fountain(q, (la + 1.75, ys - .55, 0), rng)
    basket(q, (la + 2.6, ys - .4, 0), rng, .22, .36, NUTS)
    crate(q, (la + 3.15, ys - .35, 0), rng, 4)
    crate(q, (la + 3.2, ys - .33, .3), rng, -6)
    ladder(q, (la + 3.75, ys - .5, 0), (la + 3.75, ys - .06, 1.75), .4, rng)
    B.barrel(q, M((la + 4.45, ys - .42, 0)), rng, h=.75, r=.27)
    handcart(q, M((la + 5.0, ys - 1.15, 0), (0, 0, 14)), rng)
    sackup(q, (xe + .1, ys - .5, 0), rng)
    climber(q, mr, [(.35, .1), (.5, 1.6), (.3, 3.2)], rng, 18, .3)
    climber(q, ml, [(4.2, 3.35), (3.7, 4.2), (4.1, 5.0)], rng, 18, .35)


PAIRS = [
    ("cottage_leanto", leanto, "centre of the house walls at ground level: x -3.4 to 3.4, z -2.3 to 2.3 (Godot)",
     ("One-room Ligurian cottage: peeling ochre plaster over rubble, dressed corners, plank door, one shuttered window, tiled roof with moss, "
      "a lean-to for logs and tools on the left.",
      "The same cottage with a second floor, two more front windows and green plank shutters; pots on the bench.")),
    ("cottage_porch", porch, "centre of the house walls at ground level: x -4.4 to 4.4, z -2.5 to 2.5 (Godot); the porch reaches z 5.95",
     ("Long single-storey farmhouse in bare rubble stone with a big open timber porch sheltering casks, logs and a work bench.",
      "The same farmhouse plastered cream with its middle raised a floor, green shutters, a brick bread oven on the left gable and lemon trees in pots.")),
    ("cottage_stair", stair, "centre of the main block at ground level: x -3.3 to 3.3, z -2.4 to 2.4 (Godot); the wing reaches x -6.2, the stair x 5.8 and z 4.0",
     ("Hillside house: living floor over a cellar, reached by an outside stone stair to a walled landing; low wing, wood shelter, wall fountain.",
      "The same house a floor higher, with a wrought-iron rail on the landing and a vine pergola over the lower door.")),
]


def main():
    only = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else None
    entries = json.load(open(MANIFEST))["groups"][GROUP] if os.path.exists(MANIFEST) else {}
    for base, fn, pivot, descs in PAIRS:
        for lv in (1, 2):
            name = "%s_%d" % (base, lv)
            if only and name not in only and base not in only:
                continue
            B.register_slots()
            C.clear_scene()
            B.register_slots()
            rng = random.Random(sum(map(ord, base)) * 31 + 7)
            root = C.node(name)
            p, q = CPart("House"), CPart("Props")
            fn(p, q, rng, lv)
            house = finish(p, root, rng, "House")
            props = finish(q, root, rng, "Props")
            bake(house, ground=True, dist=.9, rays=32)
            bake(props, ground=True, dist=.5, rays=20)
            path = os.path.join(B.OUT_DIR, name + ".glb")
            B.export([root], path)
            entries[name] = {
                "file": os.path.relpath(path, C.GODOT).replace(os.sep, "/"), "description": descs[lv - 1], "level": lv,
                "pivot": pivot, "front": "+Z in Godot", "size_m": B._size([root]), "walls_m": B._size([house]),
                "tris": C.tri_count([root]), "tris_house": C.tri_count([house]), "tris_props": C.tri_count([props]),
                "file_kb": round(os.path.getsize(path) / 1024), "materials": C.slots_of([root]), "nodes": ["House", "Props"],
                "plinth": "plain stone base from y = -1.2 to 0; on a slope the game adds its own rubble base below that",
            }
            e = entries[name]
            print(name, "house", e["tris_house"], "props", e["tris_props"], "kb", e["file_kb"], e["size_m"]["w"], e["size_m"]["d"], e["size_m"]["h"], flush=True)
    entries = {"%s_%d" % (b[0], l): entries["%s_%d" % (b[0], l)] for b in PAIRS for l in (1, 2) if "%s_%d" % (b[0], l) in entries}
    used = {m for e in entries.values() for m in e["materials"]}
    mats = {k: v for k, v in B.MATS.items() if k in used}
    json.dump({
        "about": "Country cottages for cistern ground (tools/kit/props/cottages.py, 15 Dec 2026): three houses at level 1 and level 2. Fixed models that stand "
                 "alone, not fitted to a plot. A pair shares footprint and pivot. Nodes: House, Props (may be hidden). Same conventions as the other building "
                 "packs: metres, +Y up, fronts face +Z; the vertex colour holds the contact shading AND each tile's and board's own colour.",
        "textured_slots": sorted(k for k, v in mats.items() if "c" in v),
        "cutout_slots": ["CotLeaf"],
        "texture_sources": {k: v["src"] for k, v in mats.items()},
        "texture_files": {k: {x: os.path.normpath(os.path.join("kit/props/buildings", v[x])).replace(os.sep, "/") for x in ("c", "n", "r") if x in v} for k, v in mats.items()},
        "material_factors": {k: list(v["factor"]) for k, v in mats.items() if "factor" in v},
        "tile_m": {k: v["tile"] for k, v in mats.items() if "c" in v},
        "new_textures": ["CotPeelOchre", "CotPeelCream", "CotBrick", "CotCoppo", "CotLeaf"],
        "groups": {GROUP: entries}}, open(MANIFEST, "w"), indent=1)


if __name__ == "__main__":
    main()
