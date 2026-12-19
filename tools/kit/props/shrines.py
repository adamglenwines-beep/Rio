"""Borgo shrines pack (19 Dec 2026): the wall shrine remade with the "gozzo treatment" (image textures,
baked contact shading, proper detail), and three more kinds of shrine.

From Adam's pictures (docs/reference/shrines/, made with Gemini):
  Shrine        the gable shrine: shelf on two corbels, stone jambs, a pale blue niche with worn plaster,
                stone lintel and plastered gable, timber barge boards under terracotta tiles, a clay finial,
                a praying Madonna and two groups of candles (their flames use the LampGlow slot, so they
                glow at night like the lamps).
  ShrineArch    a round-arched stone frame on a ledge with corbels: a mosaic icon (Madonna and Child, gold
                ground, painted by this script), an iron cross above it, a pot of pink flowers, a brass oil lamp.
  ShrineMarble  a green-and-white marble tabernacle with an arched pediment and roundel, a rusted iron glass
                door frame (open; no pane, so the figure shows), a standing Madonna with open hands, lavender
                sprigs in iron holders on both sides.
  ShrineBrick   an old brick-and-rubble niche with a carved stone lintel and a mossy stone sill, broken brick
                courses on top, a praying Madonna and two white pots of flowers.

All four keep the old kit piece's footprint and pivot, so the game can put any of them where the old one went:
  pivot = middle of the back, at the foot of the shelf (the corbels hang below it); the back is flat against
  the wall at y = 0 and the front faces -Y (= +Z in Godot). About 0.62 m wide, 0.9 m tall, 0.2 m deep.
Each is one mesh at the top of the file, named as above (Kit.mesh() reads the file's top nodes).

Run:  python3 tools/kit/props/shrines.py            (about a minute)
      python3 tools/kit/props/shrines_render.py OUT_DIR [--quick]
Writes godot/kit/props/buildings/shrines.glb, godot/kit/props/buildings/tex/ShrMosaic_c.jpg and
godot/data/kit_shrines.json.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import buildings as B  # noqa: E402  (imports bpy first)
from buildings import BPart, M, PI, arc, prism, rod  # noqa: E402
import common as C  # noqa: E402
import bpy  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Vector  # noqa: E402
import numpy as np  # noqa: E402
from PIL import Image, ImageDraw, ImageFilter  # noqa: E402

GROUP = "shrines"
MANIFEST = os.path.join(C.GODOT, "data", "kit_shrines.json")
OUT = os.path.join(B.OUT_DIR, "shrines.glb")
MOSAIC = os.path.join(B.TEX_OUT, "ShrMosaic_c.jpg")

_PL = B.MATS["BldPlasterWhite"]
B.MATS.update({
    # the niche: worn sky-blue paint on plaster (the same plaster texture as the houses, a blue factor)
    "ShrNicheBlue":   dict(_PL, factor=(0.30, 0.48, 0.82), tile=1.2),
    "ShrNicheRose":   dict(_PL, factor=(1.0, 0.84, 0.72), tile=1.2),
    "ShrPlasterBare": dict(_PL, factor=(0.74, 0.76, 0.76), tile=1.2),
    "ShrFieldTan":    dict(B.MATS["BldStone"], factor=(0.86, 0.66, 0.44), tile=0.8),
    "ShrFieldOchre":  dict(B.MATS["BldStone"], factor=(0.80, 0.58, 0.36), tile=0.8),
    "ShrFieldGrey":   dict(B.MATS["BldStone"], factor=(0.66, 0.63, 0.57), tile=0.8),
    "ShrFieldDamp":   dict(B.MATS["BldStone"], factor=(0.50, 0.52, 0.36), tile=0.8),
    "ShrSand":        dict(B.MATS["BldStone"], factor=(0.92, 0.72, 0.48), tile=0.8),
    "ShrSandPale":    dict(B.MATS["BldStone"], factor=(0.96, 0.84, 0.64), tile=0.8),
    "ShrBrickRed":    dict(c="tex/CotBrick_c.jpg", n="tex/CotBrick_n.jpg", rough=0.9, tile=0.6, src="Bricks094",
                           factor=(1.0, 0.42, 0.22)),
    "ShrPlasterCream": dict(_PL, factor=(0.90, 0.80, 0.64), tile=1.2),
    "ShrFresco":      dict(c="tex/ShrFresco_c.jpg", rough=0.9, tile=1.0, src="painted by shrines.py (fresco)", uv="keep"),
    "ShrMortar":      dict(_PL, factor=(0.64, 0.56, 0.44), tile=1.0),
    "ShrLimestone":   dict(B.MATS["BldStone"], factor=(0.98, 0.93, 0.82), tile=0.9),
    "ShrBrick":       dict(c="tex/CotBrick_c.jpg", n="tex/CotBrick_n.jpg", rough=0.9, tile=0.75, src="Bricks094"),
    "ShrMarbleGreen": dict(B.MATS["BldMarble"], factor=(0.55, 0.66, 0.58), tile=0.7),
    "ShrMarbleWhite": dict(B.MATS["BldMarble"], factor=(1.0, 0.98, 0.94), tile=0.7),
    "ShrStatue":      dict(B.MATS["BldMarble"], factor=(0.88, 0.84, 0.76), tile=0.5, nscale=0.25),
    "ShrRobe":        dict(factor=(0.10, 0.22, 0.52), rough=0.7, tile=1.0, src="flat colour (painted robe)"),
    "ShrWax":         dict(factor=(0.93, 0.88, 0.72), rough=0.55, tile=1.0, src="flat colour (candle wax)"),
    "LampGlow":       dict(factor=(1.0, 0.78, 0.40), rough=0.4, tile=1.0, src="flat colour (flame; the game makes it glow)"),
    "ShrMosaic":      dict(c="tex/ShrMosaic_c.jpg", rough=0.45, tile=1.0, src="painted by shrines.py (tesserae)", uv="keep"),
    "ShrRust":        dict(B.MATS["BldIron"], factor=(0.55, 0.33, 0.20)),
    "ShrFlowerPink":  dict(factor=(0.75, 0.06, 0.28), rough=0.8, tile=1.0, src="flat colour (petals)"),
    "ShrFlowerLilac": dict(factor=(0.50, 0.30, 0.72), rough=0.8, tile=1.0, src="flat colour (petals)"),
    "ShrLavender":    dict(factor=(0.22, 0.14, 0.50), rough=0.8, tile=1.0, src="flat colour (lavender)"),
    "ShrLeaf":        dict(factor=(0.06, 0.15, 0.04), rough=0.8, tile=1.0, src="flat colour (leaves)"),
    "ShrMoss":        dict(factor=(0.17, 0.22, 0.09), rough=0.95, tile=1.0, src="flat colour (moss)"),
    "ShrPotWhite":    dict(factor=(0.90, 0.88, 0.84), rough=0.6, tile=1.0, src="flat colour (glazed pot)"),
})

ROUGH_T = 0.0   # (kept for symmetry with the other packs)


# ================================================================ the mosaic icon (painted, own work)

def make_mosaic(path, w=256, h=320):
    """A Byzantine-style Madonna and Child in tesserae: drawn smooth, then cut into small tiles each of one
    colour with dark grout between them."""
    im = Image.new("RGB", (w, h), (196, 160, 62))
    d = ImageDraw.Draw(im)
    gold, gold2 = (214, 176, 70), (170, 130, 40)
    d.rectangle((0, 0, w, h), fill=gold)
    for x in (18, w - 30):                                   # two ornament bands at the sides
        d.rectangle((x, 20, x + 12, h - 20), fill=(190, 40, 40))
        for y in range(28, h - 24, 22):
            d.ellipse((x + 1, y, x + 11, y + 10), fill=(240, 220, 120))
    cx = w // 2
    d.ellipse((cx - 62, 28, cx + 62, 152), fill=(236, 204, 96), outline=gold2, width=4)          # her halo
    d.polygon([(cx - 92, h - 18), (cx - 70, 120), (cx - 34, 92), (cx + 34, 92), (cx + 70, 120), (cx + 92, h - 18)],
              fill=(34, 58, 140))                                                             # the blue mantle
    d.polygon([(cx - 38, 108), (cx + 38, 108), (cx + 26, 70), (cx, 56), (cx - 26, 70)], fill=(30, 50, 124))   # hood
    d.ellipse((cx - 24, 62, cx + 24, 118), fill=(214, 160, 112))                                  # her face
    d.line([(cx - 10, 84), (cx - 4, 84)], fill=(70, 40, 30), width=3)
    d.line([(cx + 4, 84), (cx + 10, 84)], fill=(70, 40, 30), width=3)
    d.line([(cx, 88), (cx, 98)], fill=(150, 100, 70), width=2)
    d.line([(cx - 5, 104), (cx + 5, 104)], fill=(150, 60, 50), width=2)
    d.ellipse((cx - 50, 150, cx + 2, 200), fill=(240, 210, 110), outline=gold2, width=3)          # the child's halo
    d.polygon([(cx - 56, 250), (cx - 44, 186), (cx - 8, 186), (cx + 8, 250)], fill=(176, 44, 34))  # red robe
    d.ellipse((cx - 38, 160, cx - 12, 192), fill=(220, 168, 120))                                 # the child's face
    d.ellipse((cx - 6, 196, cx + 30, 230), fill=(214, 160, 112))                                  # her hand
    for (sx, sy) in ((cx - 70, 150), (cx + 52, 150)):                                              # stars on the mantle
        d.regular_polygon((sx, sy, 7), 4, fill=(240, 220, 130))
    d.rectangle((0, 0, w - 1, h - 1), outline=(120, 96, 50), width=8)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(1.0))).astype(np.float32)
    rng = np.random.default_rng(5)
    t = 6                                                     # tesserae of 6 px, slightly shaded each
    out = np.zeros_like(a)
    for y in range(0, h, t):
        for x in range(0, w, t):
            blk = a[y:y + t, x:x + t]
            col = blk.reshape(-1, 3).mean(0) * rng.uniform(0.86, 1.1)
            out[y:y + t, x:x + t] = col
    grout = np.ones((h, w), np.float32)
    grout[::t, :] = 0.45
    grout[:, ::t] = 0.45
    out = out * grout[..., None]
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(path, quality=88)


def keep_uv(ob, slot, x0, x1, z0, z1):
    """Planar UVs over a rectangle (x0..x1, z0..z1) for the faces of one slot (the mosaic)."""
    me = ob.data
    names = [m.name.split(".")[0] for m in me.materials]
    if slot not in names:
        return
    k = names.index(slot)
    bm = bmesh.new()
    bm.from_mesh(me)
    uvl = bm.loops.layers.uv.active
    for f in bm.faces:
        if f.material_index == k:
            for lp in f.loops:
                lp[uvl].uv = ((lp.vert.co.x - x0) / (x1 - x0), (lp.vert.co.z - z0) / (z1 - z0))
    bm.to_mesh(me)
    bm.free()


# ================================================================ shared small pieces

def corbel(p, x, slot="ShrLimestone", w=0.07, d=0.13, h=0.11):
    """A stepped stone bracket under the shelf."""
    pts = [(x - w / 2, -h), (x + w / 2, -h), (x + w / 2, 0.0), (x - w / 2, 0.0)]
    # side profile: deep at the top, shallow at the bottom, cut as two steps
    p.box(slot, (x - w / 2, -d, -h * 0.45), (x + w / 2, 0.0, 0.0), bevel=0.006)
    p.box(slot, (x - w / 2 + 0.005, -d * 0.62, -h), (x + w / 2 - 0.005, 0.0, -h * 0.45), bevel=0.006)
    return pts


def slab(p, slot, x0, x1, y0, z0, z1, rng, chips=3):
    """A shelf stone with softened edges and a few chips knocked off the front edge."""
    p.box(slot, (x0, y0, z0), (x1, 0.0, z1), bevel=0.008)
    for _ in range(chips):
        x = rng.uniform(x0 + 0.04, x1 - 0.04)
        p.box(slot, (x - 0.012, y0 - 0.002, z1 - 0.006), (x + 0.012, y0 + 0.01, z1 + 0.001))


def candle(p, x, y, z, h, r, rng):
    p.tone = 1.0 + rng.uniform(-0.05, 0.04)
    p.cyl("ShrWax", r, h, segs=10, m=M((x, y, z)))
    for _ in range(2):                                        # drips down the side
        a = rng.uniform(0, 2 * PI)
        dl = rng.uniform(0.25, 0.6) * h
        rod(p, "ShrWax", (x + r * math.cos(a), y + r * math.sin(a), z + h),
            (x + r * 1.05 * math.cos(a), y + r * 1.05 * math.sin(a), z + h - dl), 0.0035, segs=4)
    p.tone = None
    rod(p, "BldDark", (x, y, z + h), (x, y, z + h + 0.008), 0.0015, segs=3)
    p.sphere("LampGlow", (0.0055, 0.0055, 0.014), segs=6, rings=4, m=M((x, y, z + h + 0.018)))


def candles(p, xc, yc, z, rng, n=5):
    spots = [(0, 0), (0.028, 0.012), (-0.026, 0.01), (0.012, -0.024), (-0.014, -0.022), (0.034, -0.016)]
    for k in range(n):
        dx, dy = spots[k]
        candle(p, xc + dx, yc + dy, z, rng.uniform(0.03, 0.07), rng.uniform(0.010, 0.014), rng)


def madonna(p, x, y, z, s, rng, pose="pray"):
    """A small painted statue, s = height in metres. Robe and veil lathed with an oval section, a blue
    mantle over the shoulders, the head, joined hands (pray) or open hands held low (open)."""
    def oval(_i, _j, a, r):
        return r * (1.0 if abs(math.sin(a)) < 0.2 else 1.0 - 0.32 * abs(math.sin(a)))
    m0 = M((x, y, z), scale=s)
    # robe: from the hem up to the neck (profile in units of the height)
    robe = [(0.17, 0.0), (0.18, 0.03), (0.16, 0.08), (0.13, 0.25), (0.12, 0.45), (0.125, 0.60), (0.13, 0.70),
            (0.10, 0.76), (0.05, 0.79)]
    p.lathe("ShrStatue", robe, segs=14, m=m0, rfn=oval, cap_bottom=True)
    # base disc
    p.cyl("ShrStatue", 0.19, 0.03, segs=14, m=M((x, y, z - 0.03 * s), scale=s))
    # mantle: an open shell from the shoulders down the back and sides, lifted slightly off the robe
    def mant(i, j, a, r):
        rr = oval(i, j, a, r) * 1.06
        return rr
    rows = []
    prof = [(0.175, 0.12), (0.15, 0.3), (0.14, 0.5), (0.145, 0.64), (0.14, 0.72), (0.11, 0.78)]
    for k in range(11):
        a = math.radians(40 + 280 * k / 10) + PI * 1.5      # opens towards the front (-Y)
        rows.append([(x + s * mant(0, 0, a, r) * math.cos(a), y + s * mant(0, 0, a, r) * math.sin(a), z + s * zz)
                     for r, zz in prof])
    p.grid("ShrRobe", rows, flip=True)
    rows2 = [[(q[0], q[1], q[2]) for q in row] for row in rows]
    for row in rows2:                                         # inside face too
        pass
    p.grid("ShrRobe", rows2, flip=False)
    # head and veil
    p.sphere("ShrStatue", (0.065 * s, 0.07 * s, 0.085 * s), segs=10, rings=7, m=M((x, y - 0.012 * s, z + 0.86 * s)))
    veil = [(0.115, 0.70), (0.10, 0.80), (0.085, 0.88), (0.07, 0.94), (0.035, 0.97), (0.0, 0.975)]
    rows = []
    for k in range(11):
        a = math.radians(50 + 260 * k / 10) + PI * 1.5
        rows.append([(x + s * r * math.cos(a), y + s * r * math.sin(a) + 0.008 * s, z + s * zz) for r, zz in veil])
    p.grid("ShrStatue", rows, flip=True)
    p.grid("ShrStatue", rows, flip=False)
    # hands
    if pose == "pray":
        rod(p, "ShrStatue", (x - 0.05 * s, y - 0.11 * s, z + 0.55 * s), (x, y - 0.15 * s, z + 0.62 * s), 0.022 * s, segs=6)
        rod(p, "ShrStatue", (x + 0.05 * s, y - 0.11 * s, z + 0.55 * s), (x, y - 0.15 * s, z + 0.62 * s), 0.022 * s, segs=6)
        p.box("ShrStatue", (x - 0.012 * s, y - 0.165 * s, z + 0.6 * s), (x + 0.012 * s, y - 0.135 * s, z + 0.7 * s), bevel=0.002)
    else:
        for sx in (-1, 1):
            rod(p, "ShrStatue", (x + sx * 0.1 * s, y - 0.06 * s, z + 0.66 * s), (x + sx * 0.2 * s, y - 0.12 * s, z + 0.45 * s), 0.024 * s, segs=6)
            p.sphere("ShrStatue", (0.028 * s, 0.02 * s, 0.035 * s), segs=6, rings=4, m=M((x + sx * 0.21 * s, y - 0.125 * s, z + 0.42 * s)))
    # a few folds down the front of the robe
    for dx in (-0.05, 0.0, 0.05):
        rod(p, "ShrStatue", (x + dx * s, y - 0.12 * s, z + 0.04 * s), (x + dx * 0.6 * s, y - 0.105 * s, z + 0.5 * s), 0.012 * s, segs=4)


def pot_flowers(p, x, y, z, rng, pot="Terracotta", flower="ShrFlowerPink", r=0.03, h=0.04, round_pot=False):
    slot = "BldCoppo" if pot == "Terracotta" else "ShrPotWhite"
    if round_pot:
        p.lathe(slot, [(r * 0.6, 0.0), (r, h * 0.4), (r * 0.95, h * 0.8), (r * 0.7, h)], segs=12, m=M((x, y, z)), cap_bottom=True)
    else:
        p.cyl(slot, r * 0.75, h, segs=10, r2=r, m=M((x, y, z)))
        p.cyl(slot, r * 1.08, h * 0.22, segs=10, m=M((x, y, z + h * 0.8)))
    for _ in range(7):                                        # leaves
        a = rng.uniform(0, 2 * PI)
        p.sphere("ShrLeaf", (0.016, 0.009, 0.006), segs=5, rings=3,
                 m=M((x + 0.6 * r * math.cos(a), y + 0.6 * r * math.sin(a), z + h + 0.008), (0, 0, math.degrees(a))))
    for _ in range(6):                                        # flower heads
        a = rng.uniform(0, 2 * PI)
        q = rng.uniform(0, 0.8) * r
        p.sphere(flower, (0.011, 0.011, 0.008), segs=6, rings=3,
                 m=M((x + q * math.cos(a), y + q * math.sin(a), z + h + rng.uniform(0.012, 0.03))))


def tile_slope(p, a, b, depth, rng, n_cols=None, r=0.016):
    """Terracotta tiles on one gable slope: a = eave end, b = ridge end (points at the back face, y = 0), the
    tiles run from the back (y = 0) out to y = -depth, laid as staggered half-round rows along the slope."""
    a, b = np.array(a), np.array(b)
    L = float(np.linalg.norm(b - a))
    d = (b - a) / L
    up = np.array([-d[2], 0.0, d[0]]) if d[0] > 0 else np.array([d[2], 0.0, -d[0]])
    rows = max(2, int(depth / 0.034))
    nt = max(3, int(L / 0.07))
    for j in range(rows):
        y = -depth * (j + 0.5) / rows
        for k in range(nt):
            t0 = (k + (0.5 if j % 2 else 0.0)) / nt
            t1 = min(1.0, t0 + 1.08 / nt)
            if t0 >= 1.0:
                continue
            p0 = a + d * L * t0 + up * r * 0.7
            p1 = a + d * L * t1 + up * r * 0.9
            p.tone = 1.0 + rng.uniform(-0.16, 0.1)
            rod(p, "BldCoppo", (p0[0], y, p0[2]), (p1[0], y, p1[2]), r * 0.92, r2=r, segs=6)
    p.tone = None


# ================================================================ the four shrines

def gable(rng):
    p = BPart("Shrine")
    W, D = 0.62, 0.17
    slab(p, "ShrLimestone", -0.3, 0.3, -D, 0.0, 0.055, rng)
    for x in (-0.19, 0.19):
        corbel(p, x)
    # back panel (the wall of the niche) and the jambs
    p.tone = 1.3                                               # the niche is deep: lift its baked shade a little
    p.box("ShrNicheBlue", (-0.2, -0.04, 0.055), (0.2, 0.0, 0.56))
    p.tone = None
    for k in range(3):                                         # worn spots near the edges: bare plaster under the blue
        x = rng.choice((-1, 1)) * rng.uniform(0.11, 0.17)
        z = rng.uniform(0.1, 0.52)
        pts = [(x + 0.013 * math.cos(t) * rng.uniform(0.4, 1.5), z + 0.02 * math.sin(t) * rng.uniform(0.4, 1.5))
               for t in [2 * PI * i / 9 for i in range(9)]]
        prism(p, "ShrPlasterBare", pts, -0.0405, -0.039)
    for sx in (-1, 1):
        x0 = sx * 0.2
        p.box("ShrLimestone", (min(x0, x0 + sx * 0.075), -0.11, 0.055), (max(x0, x0 + sx * 0.075), 0.0, 0.56), bevel=0.008)
    p.box("ShrLimestone", (-0.29, -0.13, 0.56), (0.29, 0.0, 0.6), bevel=0.008)     # lintel
    # gable: plastered triangle, timber barge boards, tiles, finial
    prism(p, "BldPlasterWhite", [(-0.26, 0.6), (0.26, 0.6), (0.0, 0.78)], -0.06, 0.0)
    for sx in (-1, 1):
        e = (sx * 0.34, -0.0, 0.565)
        r_ = (0.0, -0.0, 0.795)
        dx, dz = r_[0] - e[0], r_[2] - e[2]
        ln = math.hypot(dx, dz)
        B.beam(p, "BldTimber", (e[0], -0.165, e[2]), (r_[0], -0.165, r_[2]), 0.04, 0.05, bevel=0.004)
        B.beam(p, "BldTimberDark", (e[0], -0.07, e[2] + 0.005), (r_[0], -0.07, r_[2] + 0.005), 0.03, 0.14, bevel=0.003)
        tile_slope(p, (e[0], 0, e[2] + 0.02), (r_[0], 0, r_[2] + 0.02), 0.19, rng)
        n_ = (-(r_[2] - e[2]) * sx, (r_[0] - e[0]) * sx)               # slope's upward normal in x-z (unnormalised)
        nl = math.hypot(*n_)
        ox, oz = n_[0] / nl * 0.012, n_[1] / nl * 0.012
        p.tone = 0.7
        p.add("BldCoppo", [(e[0] + ox, 0.0, e[2] + 0.02 + oz), (r_[0] + ox, 0.0, r_[2] + 0.02 + oz),
                           (r_[0] + ox, -0.195, r_[2] + 0.02 + oz), (e[0] + ox, -0.195, e[2] + 0.02 + oz)],
              [(0, 1, 2, 3) if sx > 0 else (3, 2, 1, 0)])
        p.add("BldCoppo", [(e[0] + ox, -0.195, e[2] + 0.02 + oz), (r_[0] + ox, -0.195, r_[2] + 0.02 + oz),
                           (r_[0], -0.195, r_[2] - 0.005), (e[0], -0.195, e[2] - 0.005)], [(0, 1, 2, 3) if sx < 0 else (3, 2, 1, 0)])
        p.tone = None
        _ = ln, dx, dz
    rod(p, "BldCoppo", (0.0, 0.01, 0.825), (0.0, -0.2, 0.825), 0.022, segs=7)          # ridge tile
    p.lathe("BldCoppo", [(0.0, 0.0), (0.022, 0.0), (0.03, 0.03), (0.018, 0.05), (0.026, 0.075), (0.0, 0.09)], segs=8,
            m=M((0.0, -0.19, 0.835)))                                                # finial on the front end
    madonna(p, 0.0, -0.07, 0.055, 0.3, rng, "pray")
    candles(p, -0.12, -0.085, 0.055, rng, 5)
    candles(p, 0.12, -0.085, 0.055, rng, 5)
    return p


def arch(rng):
    p = BPart("ShrineArch")
    slab(p, "ShrLimestone", -0.29, 0.29, -0.16, 0.0, 0.05, rng)
    p.box("ShrLimestone", (-0.29, -0.162, 0.012), (0.29, -0.158, 0.04))                # moulded front of the ledge
    for x in (-0.21, 0.21):
        corbel(p, x)
    p.box("ShrNicheRose", (-0.19, -0.03, 0.05), (0.19, 0.0, 0.62))                     # plastered back
    pts = [(-0.19, 0.62)] + arc(0.0, 0.62, 0.19, PI, 0.0, 14)[1:]
    prism(p, "ShrNicheRose", pts + [(0.19, 0.62)], -0.03, 0.0)
    for sx in (-1, 1):                                                                  # pilasters with impost blocks
        xa, xb = sorted((sx * 0.19, sx * 0.255))
        p.box("ShrLimestone", (xa, -0.09, 0.05), (xb, 0.0, 0.6), bevel=0.006)
        for k, zz in enumerate((0.58, 0.61, 0.635)):
            ww = 0.075 + 0.008 * k
            xc = sx * (0.19 + 0.0325)
            p.box("ShrLimestone", (xc - ww / 2 - 0.004, -0.1 - 0.006 * k, zz - 0.012), (xc + ww / 2 + 0.004, 0.0, zz + 0.012), bevel=0.003)
    outer = arc(0.0, 0.64, 0.255, 0.0, PI, 16)
    inner = arc(0.0, 0.64, 0.19, PI, 0.0, 16)
    for i in range(16):                                                                 # voussoirs of the arch
        q = [outer[i], outer[i + 1], inner[15 - i], inner[16 - i]]
        p.tone = 1.0 + rng.uniform(-0.07, 0.05)
        prism(p, "ShrLimestone", [(a, b) for a, b in q], -0.1, 0.0)
    p.tone = None
    # the mosaic icon in a stone frame
    x0, x1, z0, z1 = -0.12, 0.12, 0.12, 0.42
    p.box("ShrLimestone", (x0 - 0.02, -0.05, z0 - 0.02), (x1 + 0.02, -0.03, z1 + 0.02), bevel=0.004)
    p.add("ShrMosaic", [(x0, -0.0505, z0), (x1, -0.0505, z0), (x1, -0.0505, z1), (x0, -0.0505, z1)], [(0, 1, 2, 3)])
    # iron cross above it
    p.box("BldIron", (-0.008, -0.045, 0.47), (0.008, -0.03, 0.62), bevel=0.002)
    p.box("BldIron", (-0.045, -0.045, 0.555), (0.045, -0.03, 0.571), bevel=0.002)
    for (cx, cz) in ((0, 0.625), (0, 0.47), (-0.048, 0.563), (0.048, 0.563)):
        p.sphere("BldIron", (0.011, 0.008, 0.011), segs=6, rings=4, m=M((cx, -0.038, cz)))
    pot_flowers(p, -0.13, -0.09, 0.05, rng, r=0.035, h=0.05)
    # brass oil lamp
    p.sphere("BldBronze", (0.035, 0.022, 0.016), segs=10, rings=5, m=M((0.14, -0.09, 0.066)))
    rod(p, "BldBronze", (0.17, -0.09, 0.068), (0.2, -0.09, 0.078), 0.006, segs=5)
    rod(p, "BldBronze", (0.11, -0.09, 0.07), (0.095, -0.09, 0.095), 0.004, segs=4)
    p.sphere("LampGlow", (0.005, 0.005, 0.012), segs=6, rings=4, m=M((0.203, -0.09, 0.092)))
    return p, (x0, x1, z0, z1)


def marble(rng):
    p = BPart("ShrineMarble")
    p.box("ShrMarbleWhite", (-0.28, -0.17, 0.0), (0.28, 0.0, 0.06), bevel=0.006)          # base moulding
    p.box("ShrMarbleWhite", (-0.27, -0.175, 0.045), (0.27, -0.165, 0.055))
    p.box("ShrMarbleGreen", (-0.26, -0.15, -0.12), (0.26, 0.0, 0.0), bevel=0.006)          # plinth panel
    p.box("ShrMarbleWhite", (-0.27, -0.16, -0.14), (0.27, 0.0, -0.12), bevel=0.004)
    p.box("BldDark", (-0.17, -0.03, 0.06), (0.17, 0.0, 0.58))                              # inside of the niche
    p.box("ShrMarbleWhite", (-0.17, -0.035, 0.06), (0.17, -0.03, 0.58))
    for sx in (-1, 1):                                                                       # green pilasters, white edges
        xa, xb = sorted((sx * 0.17, sx * 0.26))
        p.box("ShrMarbleGreen", (xa, -0.14, 0.06), (xb, 0.0, 0.6), bevel=0.006)
        p.box("ShrMarbleWhite", (xa + 0.012, -0.143, 0.09), (xb - 0.012, -0.14, 0.57))
        p.box("ShrMarbleGreen", (xa + 0.02, -0.146, 0.11), (xb - 0.02, -0.143, 0.55))
    # entablature and cornice
    p.box("ShrMarbleWhite", (-0.27, -0.15, 0.6), (0.27, 0.0, 0.64), bevel=0.004)
    p.box("ShrMarbleGreen", (-0.27, -0.152, 0.64), (0.27, 0.0, 0.67))
    p.box("ShrMarbleWhite", (-0.31, -0.18, 0.67), (0.31, 0.0, 0.7), bevel=0.006)
    # arched pediment with a roundel
    outer = [(-0.27, 0.7)] + arc(0.0, 0.7, 0.27, PI, 0.0, 18)[1:-1] + [(0.27, 0.7)]
    prism(p, "ShrMarbleWhite", outer, -0.12, 0.0)
    inner = [(-0.21, 0.715)] + arc(0.0, 0.715, 0.21, PI, 0.0, 16)[1:-1] + [(0.21, 0.715)]
    prism(p, "ShrMarbleGreen", inner, -0.125, -0.115)
    pts = arc(0.0, 0.81, 0.045, 0.0, 2 * PI, 14)[:-1]
    prism(p, "ShrMarbleWhite", pts, -0.135, -0.12)
    ring_out = arc(0.0, 0.7, 0.29, 0.0, PI, 18)
    ring_in = arc(0.0, 0.7, 0.265, PI, 0.0, 18)
    for i in range(18):
        prism(p, "ShrMarbleWhite", [ring_out[i], ring_out[i + 1], ring_in[17 - i], ring_in[18 - i]], -0.14, 0.0)
    # the iron glass door, open on the left (frame only: no pane, so the statue shows)
    dw, dz0, dz1 = 0.24, 0.09, 0.5
    ang = math.radians(-32)
    hx, hy = -0.12, -0.145
    pts = [(-dw / 2, dz0), (dw / 2, dz0)] + [(dw / 2 * math.cos(a), dz1 - dw / 2 + dw / 2 * math.sin(a)) for a in
                                             [PI * k / 10 for k in range(11)]] + [(-dw / 2, dz0)]
    frame = []
    for (u, z) in pts:
        t = u + dw / 2                                      # distance from the hinge side
        frame.append((hx + t * math.cos(ang), hy + t * math.sin(ang), z))
    for a_, b_ in zip(frame, frame[1:]):
        rod(p, "ShrRust", a_, b_, 0.009, segs=5)
    mid = ((frame[0][0] + frame[1][0]) / 2, (frame[0][1] + frame[1][1]) / 2)
    rod(p, "ShrRust", (mid[0], mid[1], dz0), (mid[0], mid[1], dz1 - 0.02), 0.005, segs=4)
    for z in (0.15, 0.42):                                  # hinges
        p.box("ShrRust", (hx - 0.012, hy - 0.012, z), (hx + 0.012, hy + 0.012, z + 0.03))
    madonna(p, 0.0, -0.08, 0.06, 0.34, rng, "open")
    # lavender in iron holders on the pilasters
    for sx in (-1, 1):
        x = sx * 0.215
        for z in (0.22, 0.42):
            p.box("ShrRust", (x - 0.018, -0.165, z), (x + 0.018, -0.14, z + 0.03))
            for k in range(5):
                a = math.radians(-30 + 15 * k)
                top = (x + 0.06 * math.sin(a) * sx, -0.17 - 0.01 * k, z + 0.1 + 0.02 * math.cos(a))
                rod(p, "ShrLeaf", (x, -0.155, z - 0.02), top, 0.0025, segs=3)
                for j in range(4):
                    t = 0.6 + 0.12 * j
                    q = (x + (top[0] - x) * t, -0.155 + (top[1] + 0.155) * t, z - 0.02 + (top[2] - z + 0.02) * t)
                    p.sphere("ShrLavender", (0.006, 0.006, 0.01), segs=5, rings=3, m=M(q))
    return p


def brick(rng):
    p = BPart("ShrineBrick")
    slab(p, "BldFieldstone", -0.3, 0.3, -0.18, -0.02, 0.06, rng, chips=5)
    for _ in range(10):                                                                 # moss on the sill
        x = rng.uniform(-0.28, 0.28)
        p.sphere("ShrMoss", (rng.uniform(0.015, 0.035), rng.uniform(0.01, 0.025), 0.006), segs=6, rings=3,
                 m=M((x, rng.uniform(-0.17, -0.02), 0.062)))
    p.box("ShrBrick", (-0.19, -0.025, 0.06), (0.19, 0.0, 0.62))                         # brick back of the niche
    # jambs: rough courses of brick with odd fieldstones, each its own block
    for sx in (-1, 1):
        z = 0.06
        while z < 0.6:
            hh = rng.uniform(0.045, 0.07)
            out = rng.uniform(0.0, 0.015)
            slot = "ShrBrick" if rng.random() < 0.72 else "BldFieldstone"
            xa, xb = sorted((sx * 0.19, sx * (0.29 + out)))
            p.tone = 1.0 + rng.uniform(-0.12, 0.1)
            p.box(slot, (xa, -0.12 - out, z), (xb, 0.0, z + hh - 0.006), bevel=0.006)
            z += hh
    p.tone = None
    # carved stone lintel with a relief band
    p.box("BldStone", (-0.31, -0.15, 0.6), (0.31, 0.0, 0.68), bevel=0.01)
    for k in range(9):
        x = -0.26 + k * 0.065
        p.sphere("BldStone", (0.022, 0.012, 0.022), segs=6, rings=4, m=M((x, -0.152, 0.64)))
        p.box("BldStone", (x + 0.025, -0.154, 0.62), (x + 0.04, -0.148, 0.66))
    p.box("BldStone", (-0.32, -0.16, 0.68), (0.32, 0.0, 0.70), bevel=0.006)
    for _ in range(8):
        p.sphere("ShrMoss", (rng.uniform(0.02, 0.04), 0.008, rng.uniform(0.008, 0.015)), segs=6, rings=3,
                 m=M((rng.uniform(-0.3, 0.3), -0.158, rng.uniform(0.6, 0.7))))
    # broken brick courses on top, stepped
    for row, (w, z) in enumerate(((0.28, 0.70), (0.22, 0.76), (0.13, 0.82))):
        x = -w
        while x < w - 0.02:
            bw = rng.uniform(0.09, 0.13)
            xb = min(w, x + bw)
            if rng.random() < 0.88:
                p.tone = 1.0 + rng.uniform(-0.14, 0.1)
                p.box("ShrBrick", (x, -0.11 + rng.uniform(0, 0.02), z), (xb - 0.006, 0.0, z + 0.054), bevel=0.006)
            x = xb
    p.tone = None
    madonna(p, 0.0, -0.06, 0.06, 0.34, rng, "pray")
    pot_flowers(p, -0.13, -0.09, 0.06, rng, pot="white", flower="ShrFlowerPink", r=0.035, h=0.045, round_pot=True)
    pot_flowers(p, 0.13, -0.09, 0.06, rng, pot="white", flower="ShrFlowerLilac", r=0.033, h=0.042, round_pot=True)
    return p


# ================================================================ the pillar under a roadside shrine

PW, PD, PH, CAP = 0.80, 0.50, 1.56, 0.12      # body width, depth, height; cap thickness (cap overhangs 4 cm)


def face_stone(p, slot, x0, x1, z0, z1, depth, rng, m):
    """One face stone in face coordinates: x along the face, z up, outer face at y = 0 going back to +y.
    Slightly out of true, a few millimetres proud or back, edges knocked off."""
    w, h = x1 - x0, z1 - z0
    proud = rng.uniform(-0.006, 0.016)
    tmp = bmesh.new()
    bmesh.ops.create_cube(tmp, size=1.0)
    if w > 0.28:
        bmesh.ops.subdivide_edges(tmp, edges=[e for e in tmp.edges if abs(e.verts[0].co.y - e.verts[1].co.y) < 1e-6 and
                                              e.verts[0].co.y < 0], cuts=1, use_grid_fill=True)
    for v in tmp.verts:
        front = v.co.y < 0
        jx = rng.uniform(-0.012, 0.012)
        jz = rng.uniform(-0.009, 0.009)
        bulge = 0.0
        if front and abs(v.co.x) < 0.1 and abs(v.co.z) < 0.1:
            bulge = rng.uniform(0.006, 0.016)                    # the middle of the face swells out
        v.co = Vector((x0 + w / 2 + v.co.x * w + jx, (v.co.y + 0.5) * depth - proud - bulge + (rng.uniform(-0.004, 0.004) if front else 0),
                       z0 + h / 2 + v.co.z * h + jz))
    bmesh.ops.bevel(tmp, geom=list(tmp.edges), offset=min(0.014, h * 0.22, w * 0.18), segments=1, affect="EDGES", profile=0.5)
    p.tone = 1.0 + rng.uniform(-0.14, 0.1)
    p.add_bm(slot, tmp, m)
    p.tone = None


def pick_slot(rng):
    r = rng.random()
    return "ShrFieldTan" if r < 0.42 else ("ShrFieldGrey" if r < 0.72 else "ShrFieldOchre")


def course(p, rng, length, z0, z1, m, own_ends, end_depth, lmin=0.13, lmax=0.3):
    """One course of stones along a face of the given length (x from -length/2 to +length/2). own_ends: this face's
    end stones run to the corner (and are deep, end_depth, so they show on the side face too); otherwise the course
    stops end_depth short of each corner, where the other face's stones are."""
    x0 = -length / 2 + (0 if own_ends else end_depth)
    x1 = length / 2 - (0 if own_ends else end_depth)
    gap = 0.012
    x = x0
    first = True
    while x < x1 - 0.03:
        w = rng.uniform(lmin, lmax)
        if x1 - (x + w) < lmin * 0.75:
            w = x1 - x
        end = first or abs(x + w - x1) < 1e-6
        d = end_depth if (own_ends and end) else rng.uniform(0.09, 0.15)
        xa = x + (0 if (first and own_ends) else gap / 2)
        xb = x + w - (0 if (abs(x + w - x1) < 1e-6 and own_ends) else gap / 2)
        za, zb = z0 + gap / 2, z1 - gap / 2
        slot = pick_slot(rng)
        if za < 0.2 and rng.random() < 0.55 - za * 2.0:
            slot = "ShrFieldDamp"
        if (zb - za) > 0.11 and rng.random() < 0.06 and not end:        # two thin stones stacked in one course
            mid = za + (zb - za) * rng.uniform(0.4, 0.6)
            face_stone(p, slot, xa, xb, za, mid - gap / 3, d, rng, m)
            face_stone(p, pick_slot(rng), xa, xb, mid + gap / 3, zb, d, rng, m)
        else:
            face_stone(p, slot, xa, xb, za, zb, d, rng, m)
        if not end and rng.random() < 0.08:                               # a small wedge stone packed into the joint
            face_stone(p, "ShrFieldGrey", xb - 0.004, xb + gap + 0.012, za + (zb - za) * 0.3, za + (zb - za) * 0.65,
                       0.05, rng, m)
        x += w
        first = False


def course_range(p, rng, xa0, xb0, z0, z1, m, own_l, own_r, end_depth, lmin=0.16, lmax=0.4, slots=None,
                 skip=None):
    """A course of face stones from x = xa0 to xb0 (face coordinates). own_l/own_r: the end stone at that side runs to
    the corner and is end_depth deep. skip(xmid, zmid) -> True leaves a stone out (the niche, the arch)."""
    gap = 0.011
    x = xa0
    first = True
    while x < xb0 - 0.03:
        w = rng.uniform(lmin, lmax)
        if xb0 - (x + w) < lmin * 0.7:
            w = xb0 - x
        last = abs(x + w - xb0) < 1e-6
        if skip and skip(x + w / 2, (z0 + z1) / 2):
            x += w
            first = False
            continue
        corner = (first and own_l) or (last and own_r)
        d = end_depth if corner else rng.uniform(0.09, 0.15)
        xa = x + (0 if (first and own_l) else gap / 2)
        xb = x + w - (0 if (last and own_r) else gap / 2)
        slot = rng.choice(slots) if slots else pick_slot(rng)
        face_stone(p, slot, xa, xb, z0 + gap / 2, z1 - gap / 2, d, rng, m)
        x += w
        first = False


def make_fresco(path, w=256, h=256):
    """Two half-length saints with haloes on an ochre ground, faded and flaking (drawn by this script)."""
    rng = np.random.default_rng(11)
    im = Image.new("RGB", (w, h), (176, 140, 96))
    d = ImageDraw.Draw(im)
    d.ellipse((-40, -60, w + 40, h + 120), fill=(150, 120, 84))                 # darker round field behind them
    for cx, robe, mantle in ((84, (120, 40, 34), (150, 54, 40)), (170, (30, 44, 104), (40, 60, 130))):
        d.ellipse((cx - 30, 40, cx + 30, 100), fill=(206, 170, 92))             # halo
        d.polygon([(cx - 52, h), (cx - 44, 150), (cx - 20, 118), (cx + 20, 118), (cx + 44, 150), (cx + 52, h)], fill=robe)
        d.polygon([(cx - 30, 124), (cx + 30, 124), (cx + 40, h), (cx + 6, h), (cx - 14, 150)], fill=mantle)
        d.ellipse((cx - 17, 56, cx + 17, 98), fill=(210, 166, 128))             # face
        d.ellipse((cx - 19, 50, cx + 19, 74), fill=(70, 46, 34))                # hair
        d.line([(cx - 7, 78), (cx - 2, 78)], fill=(80, 50, 40), width=2)
        d.line([(cx + 2, 78), (cx + 7, 78)], fill=(80, 50, 40), width=2)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(1.4))).astype(np.float32)
    # fade, grain and flaking: patches of bare cream plaster
    a = a * 0.86 + 30
    a += rng.normal(0, 7, a.shape[:2])[..., None]
    yy, xx = np.mgrid[0:h, 0:w]
    for _ in range(18):
        cx, cy, r = rng.uniform(0, w), rng.uniform(0, h), rng.uniform(4, 18)
        mask = ((xx - cx) ** 2 / (r * rng.uniform(0.5, 1.5)) ** 2 + (yy - cy) ** 2 / r ** 2) < 1
        a[mask] = a[mask] * 0.25 + np.array([214, 200, 172]) * 0.75
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(path, quality=88)


def roadside(rng):
    """The freestanding roadside shrine (Adam's photo of a Ligurian edicola, 19 Dec): a tall pillar of sandy
    limestone courses, an arched niche with a red brick arch and brick quoins, a painted niche (two saints above
    worn blue paint), a small statue, a stone shelf, a plastered panel below, a brick cornice, a low stone gable
    with brick coping and an iron cross."""
    from mathutils import Matrix
    W, D, H = 1.16, 0.78, 2.02          # body width, depth, height to the cornice
    NX, NZ0, NSP, ND = 0.31, 0.92, 1.52, 0.42     # niche half width, sill, arch spring, depth
    NTOP = NSP + NX
    p = BPart("ShrineRoadside")
    inset = 0.022
    fy = -D / 2 + inset
    # mortar core with the niche left open
    p.box("ShrMortar", (-W / 2 + inset, fy, 0.0), (W / 2 - inset, D / 2 - inset, NZ0))
    p.box("ShrMortar", (-W / 2 + inset, fy, NZ0), (-NX, D / 2 - inset, H))
    p.box("ShrMortar", (NX, fy, NZ0), (W / 2 - inset, D / 2 - inset, H))
    p.box("ShrMortar", (-NX, -D / 2 + ND, NZ0), (NX, D / 2 - inset, H))
    arch_pts = arc(0.0, NSP, NX, 0.0, PI, 16)
    prism(p, "ShrMortar", [(NX, NSP), (NX, H), (-NX, H), (-NX, NSP)] + [(x, z) for x, z in arch_pts[1:-1]][::-1],
          fy, -D / 2 + ND)
    faces = [(Matrix.Translation((0, -D / 2, 0)), W, True), (Matrix.Translation((0, D / 2, 0)) @ Matrix.Rotation(PI, 4, "Z"), W, False),
             (Matrix.Translation((W / 2, 0, 0)) @ Matrix.Rotation(PI / 2, 4, "Z"), D, False),
             (Matrix.Translation((-W / 2, 0, 0)) @ Matrix.Rotation(-PI / 2, 4, "Z"), D, False)]
    sand = ["ShrSand", "ShrSand", "ShrSandPale", "ShrFieldOchre", "ShrFieldTan"]

    def niche_skip(x, z):
        if abs(x) < NX + 0.02 and NZ0 - 0.01 < z < NSP:
            return True
        return z >= NSP and math.hypot(x, z - NSP) < NX + 0.085            # the brick arch ring takes these

    def quoin(face_i, z):
        return z > 1.42 and face_i in (0, 2, 3)                           # brick quoins high on the corners
    def front_cut(z0, z1):
        """Half width of the opening (niche, or niche plus brick arch) across this course; 0 if none."""
        if z1 <= NZ0 - 0.005:
            return 0.0
        c = 0.0
        for zz in (z0, z1):
            if zz < NSP:
                c = max(c, NX + 0.004)
            elif zz - NSP < NX + 0.085:
                c = max(c, math.sqrt((NX + 0.085) ** 2 - (zz - NSP) ** 2) + 0.004)
        return c

    def run(fi, mt, xa0, xb0, z0, z1, own_l, own_r, end_depth):
        c = front_cut(z0, z1) if fi == 0 else 0.0
        if c <= 0.0 or xb0 <= -c or xa0 >= c:
            course_range(p, rng, xa0, xb0, z0, z1, mt, own_l, own_r, end_depth, slots=sand)
            return
        if xa0 < -c - 0.05:
            course_range(p, rng, xa0, -c, z0, z1, mt, own_l, False, end_depth, slots=sand)
        if xb0 > c + 0.05:
            course_range(p, rng, c, xb0, z0, z1, mt, False, own_r, end_depth, slots=sand)
    z, k = 0.0, 0
    while z < H - 0.04:
        h = rng.uniform(0.075, 0.13) if z < 1.4 else rng.uniform(0.07, 0.1)
        if H - (z + h) < 0.05:
            h = H - z
        for fi, (mt, ln, front) in enumerate(faces):
            long_face = fi < 2
            own = long_face == (k % 2 == 0)
            if quoin(fi, z) and not (fi == 1):
                # red bricks at the two front corners (front face) and the front end of the side faces
                for side in ((-1, 1) if fi == 0 else ((-1,) if fi == 2 else (1,))):
                    bl = rng.uniform(0.17, 0.24) if (k % 2 == 0) == long_face else rng.uniform(0.1, 0.13)
                    if fi == 0:
                        xa, xb = (-ln / 2, -ln / 2 + bl) if side < 0 else (ln / 2 - bl, ln / 2)
                    else:
                        xa, xb = (-ln / 2, -ln / 2 + bl) if fi == 2 else (ln / 2 - bl, ln / 2)
                    face_stone(p, "ShrBrickRed", xa, xb, z + 0.006, z + h - 0.006, 0.12, rng, mt)
                inner = 0.25
                xa0 = -ln / 2 + (inner if fi in (0, 2) else 0)
                xb0 = ln / 2 - (inner if fi in (0, 3) else 0)
                run(fi, mt, xa0, xb0, z, z + h, False, False, 0.15)
            else:
                run(fi, mt, -ln / 2, ln / 2, z, z + h, own, own, 0.16 if long_face else 0.17)
        z += h
        k += 1
    # the plastered panel on the lower front, flaking at its edges
    pts = []
    for i in range(28):
        t = i / 28
        if t < 0.25:
            x, zz = -0.34 + 0.68 * t / 0.25, 0.1
        elif t < 0.5:
            x, zz = 0.34, 0.1 + 0.68 * (t - 0.25) / 0.25
        elif t < 0.75:
            x, zz = 0.34 - 0.68 * (t - 0.5) / 0.25, 0.78
        else:
            x, zz = -0.34, 0.78 - 0.68 * (t - 0.75) / 0.25
        pts.append((x + rng.uniform(-0.025, 0.025), zz + rng.uniform(-0.025, 0.025)))
    prism(p, "ShrPlasterCream", pts, -D / 2 - 0.02, -D / 2 + 0.01)
    for _ in range(9):                                                     # scraps of old plaster on the stones
        x, zz = rng.uniform(-0.5, 0.5), rng.uniform(0.9, 1.9)
        if abs(x) < NX + 0.1:
            continue
        q = [(x + 0.05 * math.cos(t) * rng.uniform(0.5, 1.4), zz + 0.04 * math.sin(t) * rng.uniform(0.5, 1.4))
             for t in [2 * PI * i / 8 for i in range(8)]]
        prism(p, "ShrPlasterCream", q, -D / 2 - 0.019, -D / 2 + 0.005)
    # old lime plaster behind the stones round the arch (shows where stones are small or missing); the niche stays open
    R = NX + 0.09
    for sx in (-1, 1):
        xa, xb = sorted((sx * (W / 2 - 0.03), sx * R))
        q = [(xa, NZ0 + 0.2 + rng.uniform(-0.04, 0.06)), (xb, NZ0 + 0.25 + rng.uniform(-0.04, 0.06)), (xb, H - 0.01), (xa, H - 0.01)]
        prism(p, "ShrPlasterCream", q, -D / 2 + 0.003, -D / 2 + 0.02)
    top = [(R, NSP), (R, H - 0.01), (-R, H - 0.01), (-R, NSP)] + [(x, z) for x, z in arc(0.0, NSP, R, 0.0, PI, 16)[1:-1]][::-1]
    prism(p, "ShrPlasterCream", top, -D / 2 + 0.003, -D / 2 + 0.02)
    # the shelf: a long stone slab across the front, a little proud, with the sill inside
    slab(p, "ShrSandPale", -0.46, 0.46, -D / 2 - 0.06, NZ0 - 0.07, NZ0, rng, chips=5)
    p.box("ShrSandPale", (-NX, -D / 2, NZ0 - 0.07), (NX, -D / 2 + ND, NZ0), bevel=0.006)
    # inside the niche: blue painted plaster on the sides and back, the fresco on the back, cream vault
    by = -D / 2 + ND
    p.tone = 1.25
    p.box("ShrNicheBlue", (-NX, by - 0.012, NZ0), (NX, by, NSP))
    for sx in (-1, 1):
        xa, xb = sorted((sx * NX, sx * (NX - 0.012)))
        p.box("ShrNicheBlue", (xa, -D / 2, NZ0), (xb, by, NSP))
    p.tone = None
    rows = []
    for i in range(13):                                                    # the vault: a half cylinder ending in a flat back
        a = PI * i / 12
        rows.append([(NX * math.cos(a) * 0.995, y, NSP + NX * math.sin(a) * 0.995) for y in (-D / 2, by - 0.012)])
    p.grid("ShrPlasterCream", rows, flip=True)
    fx0, fx1, fz0, fz1 = -0.2, 0.2, NSP - 0.25, NSP + 0.2
    q = [(fx0, fz0), (fx1, fz0), (fx1, fz1), (fx0, fz1)]
    p.add("ShrFresco", [(x, by - 0.0125, z) for x, z in q], [(0, 1, 2, 3)])
    back_top = [(-NX, NSP)] + arc(0.0, NSP, NX * 0.995, PI, 0.0, 16)[1:-1] + [(NX, NSP)]
    prism(p, "ShrPlasterCream", back_top, by - 0.012, by)
    for _ in range(10):                                                    # worn blue: patches of bare plaster
        x, zz = rng.uniform(-NX + 0.04, NX - 0.04), rng.uniform(NZ0 + 0.05, NSP - 0.28)
        q = [(x + 0.03 * math.cos(t) * rng.uniform(0.4, 1.6), zz + 0.025 * math.sin(t) * rng.uniform(0.4, 1.6))
             for t in [2 * PI * i / 9 for i in range(9)]]
        prism(p, "ShrPlasterBare", q, by - 0.0135, by - 0.011)
    # the brick arch over the niche
    ring_o = arc(0.0, NSP, NX + 0.08, 0.0, PI, 13)
    ring_i = arc(0.0, NSP, NX, PI, 0.0, 13)
    for i in range(13):
        p.tone = 1.0 + rng.uniform(-0.12, 0.08)
        prism(p, "ShrBrickRed", [ring_o[i], ring_o[i + 1], ring_i[12 - i], ring_i[13 - i]], -D / 2 - 0.012, -D / 2 + 0.11)
    p.tone = None
    # the cornice: a band of bricks round the top, then a projecting stone course
    p.box("ShrBrickRed", (-W / 2 - 0.02, -D / 2 - 0.02, H), (W / 2 + 0.02, D / 2 + 0.02, H + 0.06), bevel=0.006)
    p.box("ShrSandPale", (-W / 2 - 0.07, -D / 2 - 0.07, H + 0.06), (W / 2 + 0.07, D / 2 + 0.07, H + 0.12), bevel=0.012)
    # the gable: front and back of stone courses in a triangle, a stone roof, brick coping on the rakes and ridge
    G0, RISE = H + 0.12, 0.46
    HW = W / 2 + 0.03
    prism(p, "ShrMortar", [(-HW + 0.02, G0), (HW - 0.02, G0), (0.0, G0 + RISE - 0.03)], -D / 2 + 0.05, D / 2 - 0.05)
    for mt in (faces[0][0], faces[1][0]):
        z = G0
        while z < G0 + RISE - 0.08:
            h = rng.uniform(0.06, 0.09)
            half = HW * (1 - (z + h - G0) / RISE) - 0.02
            if half < 0.08:
                break
            course_range(p, rng, -half, half, z, z + h, mt @ Matrix.Translation((0, 0.03, 0)), False, False, 0.12,
                         lmin=0.1, lmax=0.26, slots=sand)
            z += h
    for sx in (-1, 1):
        e = (sx * (HW + 0.05), G0 - 0.02)
        r_ = (0.0, G0 + RISE)
        dx, dz = r_[0] - e[0], r_[1] - e[1]
        ln = math.hypot(dx, dz)
        nx, nz = -dz / ln * sx * -1, dx / ln * sx * -1
        if nz < 0:
            nx, nz = -nx, -nz
        pts = [(e[0], e[1]), (r_[0], r_[1]), (r_[0] + nx * 0.05, r_[1] + nz * 0.05), (e[0] + nx * 0.05, e[1] + nz * 0.05)]
        prism(p, "BldStone", pts, -D / 2 - 0.06, D / 2 + 0.06)
        n = int(ln / 0.11)
        for yv in (-D / 2 - 0.06, D / 2 + 0.06 - 0.12):                     # bricks laid along each rake, front and back
            for j in range(n):
                t0, t1 = j / n, (j + 1) / n - 0.08 / n
                a0 = (e[0] + dx * t0 + nx * 0.05, e[1] + dz * t0 + nz * 0.05)
                a1 = (e[0] + dx * t1 + nx * 0.05, e[1] + dz * t1 + nz * 0.05)
                q = [a0, a1, (a1[0] + nx * 0.055, a1[1] + nz * 0.055), (a0[0] + nx * 0.055, a0[1] + nz * 0.055)]
                p.tone = 1.0 + rng.uniform(-0.15, 0.08)
                prism(p, "ShrBrickRed", q, yv, yv + 0.12)
        p.tone = None
    rod(p, "ShrBrickRed", (0.0, -D / 2 - 0.06, G0 + RISE + 0.07), (0.0, D / 2 + 0.06, G0 + RISE + 0.07), 0.045, segs=6)
    # the iron cross on the front of the ridge, its arms ending in small crosses
    cz = G0 + RISE + 0.1
    cy = -D / 2 + 0.02
    rod(p, "BldIron", (0, cy, cz), (0, cy, cz + 0.34), 0.008, segs=5)
    rod(p, "BldIron", (-0.12, cy, cz + 0.22), (0.12, cy, cz + 0.22), 0.007, segs=5)
    for (ax, az, hor) in ((-0.12, 0.22, False), (0.12, 0.22, False), (0.0, 0.34, True)):
        if hor:
            rod(p, "BldIron", (-0.03, cy, cz + az), (0.03, cy, cz + az), 0.005, segs=4)
        else:
            rod(p, "BldIron", (ax, cy, cz + az - 0.03), (ax, cy, cz + az + 0.03), 0.005, segs=4)
    for k2 in range(4):                                                    # small rays between the arms
        a = PI / 4 + k2 * PI / 2
        rod(p, "BldIron", (0, cy, cz + 0.22), (0.06 * math.cos(a), cy, cz + 0.22 + 0.06 * math.sin(a)), 0.003, segs=3)
    # in the niche: a small statue on a stone block, flowers, a dark lamp box
    p.box("ShrSandPale", (-0.06, by - 0.12, NZ0), (0.06, by - 0.02, NZ0 + 0.06), bevel=0.006)
    madonna(p, 0.0, by - 0.07, NZ0 + 0.06, 0.3, rng, "pray")
    pot_flowers(p, -0.15, by - 0.1, NZ0, rng, pot="white", flower="ShrFlowerPink", r=0.03, h=0.04, round_pot=True)
    p.box("BldDark", (0.13, by - 0.13, NZ0), (0.25, by - 0.02, NZ0 + 0.1), bevel=0.008)
    p.sphere("BldDark", (0.06, 0.055, 0.03), segs=8, rings=4, m=M((0.19, by - 0.075, NZ0 + 0.1)))
    p.box("ShrSandPale", (0.11, -D / 2 + 0.02, NZ0), (0.27, by - 0.13, NZ0 + 0.06), bevel=0.006)   # a loose stone on the sill
    return p, (fx0, fx1, fz0, fz1)


def pillar(rng):
    from mathutils import Matrix
    p = BPart("ShrinePillar")
    inset = 0.022
    p.box("ShrMortar", (-PW / 2 + inset, -PD / 2 + inset, 0.0), (PW / 2 - inset, PD / 2 - inset, PH + 0.01))
    faces = [  # (matrix from face coordinates, face length)
        (Matrix.Translation((0, -PD / 2, 0)), PW),                                              # front (-Y)
        (Matrix.Translation((0, PD / 2, 0)) @ Matrix.Rotation(PI, 4, "Z"), PW),                  # back
        (Matrix.Translation((PW / 2, 0, 0)) @ Matrix.Rotation(PI / 2, 4, "Z"), PD),              # right
        (Matrix.Translation((-PW / 2, 0, 0)) @ Matrix.Rotation(-PI / 2, 4, "Z"), PD),            # left
    ]
    z = 0.0
    k = 0
    while z < PH - 0.04:
        h = rng.uniform(0.09, 0.135)
        if PH - (z + h) < 0.06:
            h = PH - z
        for fi, (mt, ln) in enumerate(faces):
            long_face = fi < 2
            own = long_face == (k % 2 == 0)                    # corners alternate between the faces, course by course
            course(p, rng, ln, z, z + h, mt, own, 0.16 if long_face else 0.17)
        z += h
        k += 1
    # the cap: two pale slabs meeting along the middle (front to back), chipped, overhanging 4 cm
    for sx in (-1, 1):
        xa, xb = sorted((sx * 0.004, sx * (PW / 2 + 0.04)))
        p.tone = 1.0 + rng.uniform(-0.06, 0.04)
        B.rock(p, "ShrLimestone", (xb - xa, PD + 0.08, CAP), rng, m=M(((xa + xb) / 2, 0, PH), (0, 0, rng.uniform(-0.6, 0.6))),
               jitter=0.004, bevel=0.03, cuts=1, tone=0.05)
    # moss: low flat cushions in the joints of the bottom courses, a little on the cap
    for _ in range(26):
        side = rng.randrange(4)
        z = abs(rng.gauss(0, 0.07)) + 0.01
        u = rng.uniform(-0.48, 0.48)
        pos = [(u * PW, -PD / 2 - 0.004, z), (u * PW, PD / 2 + 0.004, z), (PW / 2 + 0.004, u * PD, z), (-PW / 2 - 0.004, u * PD, z)][side]
        rx, rz = rng.uniform(0.025, 0.06), rng.uniform(0.008, 0.018)
        sz = [(rx, 0.008, rz), (rx, 0.008, rz), (0.008, rx, rz), (0.008, rx, rz)][side]
        p.sphere("ShrMoss", sz, segs=6, rings=3, m=M(pos))
    for _ in range(8):
        p.sphere("ShrMoss", (rng.uniform(0.02, 0.05), rng.uniform(0.015, 0.035), 0.004), segs=6, rings=3,
                 m=M((rng.choice((-1, 1)) * rng.uniform(0.2, PW / 2), rng.choice((-1, 1)) * rng.uniform(0.1, PD / 2), PH + CAP - 0.004)))
    return p


PIECES = [
    ("Shrine", "Gable shrine: stone shelf and jambs, blue niche, tiled gable, praying Madonna, candles"),
    ("ShrineArch", "Round-arched stone frame with a mosaic icon, iron cross, pink flowers and a brass oil lamp"),
    ("ShrineMarble", "Green-and-white marble tabernacle, arched pediment, open iron door, standing Madonna, lavender"),
    ("ShrineBrick", "Old brick and rubble niche, carved lintel, mossy sill, praying Madonna, two white pots of flowers"),
    ("ShrineRoadside", "The freestanding roadside shrine for a basic town: sandy limestone pillar, arched niche with a red brick arch and quoins, painted saints above worn blue, statue, plastered panel, brick cornice, stone gable with brick coping, iron cross. 1.3 x 0.9 m, about 2.95 m to the cross; pivot at the middle of its foot"),
    ("ShrinePillar", "The pillar under a roadside shrine: hand-laid tan and grey stones, recessed mortar, two pale cap slabs, moss low down. 0.8 x 0.5 m, 1.68 m tall; pivot at the middle of its foot"),
]


def main():
    os.makedirs(B.TEX_OUT, exist_ok=True)
    make_mosaic(MOSAIC)
    make_fresco(os.path.join(B.TEX_OUT, "ShrFresco_c.jpg"))
    B.register_slots()
    C.clear_scene()
    B.register_slots()
    objs = []
    for name, _desc in PIECES:
        rng = random.Random(sum(map(ord, name)) * 31 + 7)
        if name == "Shrine":
            p, rect_ = gable(rng), None
        elif name == "ShrineArch":
            p, rect_ = arch(rng)
        elif name == "ShrineMarble":
            p, rect_ = marble(rng), None
        elif name == "ShrineRoadside":
            p, rect_ = roadside(rng)
        elif name == "ShrineBrick":
            p, rect_ = brick(rng), None
        else:
            p, rect_ = pillar(rng), None
        ob = B.finish(p, None, rng, name)
        if rect_:
            keep_uv(ob, "ShrMosaic" if name == "ShrineArch" else "ShrFresco", *rect_)
        big = name in ("ShrinePillar", "ShrineRoadside")
        B.bake(ob, ground=big, dist=0.06 if big else 0.12, rays=32)
        objs.append(ob)
    B.export(objs, OUT)
    ents = {}
    for (name, desc), ob in zip(PIECES, objs):
        ents[name] = {"node": name, "description": desc, "size_m": B._size([ob]), "tris": C.tri_count([ob]),
                      "materials": C.slots_of([ob])}
        print(name, ents[name]["tris"], ents[name]["size_m"]["w"], ents[name]["size_m"]["d"], ents[name]["size_m"]["h"])
    used = set()
    for e in ents.values():
        used.update(e["materials"])
    mats = {k: v for k, v in B.MATS.items() if k in used}
    data = {
        "about": "Shrines pack (tools/kit/props/shrines.py, 19 Dec 2026): the wall shrine with the gozzo treatment, and "
                 "three more kinds. One file, four top meshes. Pivot: middle of the back at the foot of the shelf; the back "
                 "lies on the wall (z = 0 in Godot), the front faces +Z. Contact shading in the vertex colour (COLOR_0). "
                 "Textures shared with the buildings packs, plus the painted mosaic ShrMosaic_c.jpg. Candle flames and the "
                 "lamp use the LampGlow slot.",
        "textured_slots": sorted(k for k, v in mats.items() if "c" in v),
        "texture_sources": {k: v["src"] for k, v in mats.items()},
        "material_factors": {k: list(v["factor"]) for k, v in mats.items() if "factor" in v},
        "new_textures": ["kit/props/buildings/tex/ShrMosaic_c.jpg", "kit/props/buildings/tex/ShrFresco_c.jpg"],
        "groups": {GROUP: {"shrines": {"file": os.path.relpath(OUT, C.GODOT).replace(os.sep, "/"),
                                       "file_kb": round(os.path.getsize(OUT) / 1024), "variants": ents,
                                       "description": "Wall shrines", "pivot": "middle of the back, foot of the shelf"}}},
    }
    with open(MANIFEST, "w") as f:
        json.dump(data, f, indent=1)
        f.write("\n")
    print("wrote", OUT, os.path.getsize(OUT) // 1024, "KB")


if __name__ == "__main__":
    main()
