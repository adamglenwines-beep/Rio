"""Borgo buildings pack 11 (30 Dec 2026, chunk GOAT1): the goat pen's pieces and the cheese. Made the same way as packs 2 to 10. Drawn by script, nothing from elsewhere.
The look: Adam's sheet of 31 Dec 2026 (private repo Rio-reference, briefs/goats-2026-12-31), modelled anew.

  goat_shed      a low shed of rough honey stone, 5.2 x 3 m, open in front between posts, a slate roof with plain slate along its ridge
  goat_gate      Post and Leaf: upright slats between two posts; the leaf swings (scripts/goats_view.gd)
  goat_trough    one worn block of stone, hollowed out, with water in it
  cheese_crate   a crate of slats with six pale round goat cheeses
  goat_rock      A, B, C: a block of the hill to climb on, its top nearly level, its foot meant to stand deep in the ground

Blender axes: X right, front faces -Y (= +Z in Godot), Z up. Run: python3 tools/kit/props/buildings11.py
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import buildings3 as B3  # noqa: E402
from buildings2 import B, C, BPart, rod, room, quad  # noqa: E402,F401
from common import M  # noqa: E402
import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

GROUP = "buildings11"
MANIFEST = os.path.join(C.GODOT, "data", "kit_buildings11.json")


def honey_wall(p, rng, m, L, h0, h1, T, back=True):
    """A wall of rough honey-coloured stones along x from 0 to L, its face at y = 0 looking to -y, T thick, h0 high at x = 0 and h1 at x = L: a core, and stones laid in rows on its face (back: on the other one too; without it the core, a wall of rubble, is seen from there)."""
    inner = T - .06 if back else T
    p.add("BldRubble", [(0, .06, 0), (L, .06, 0), (L, inner, 0), (0, inner, 0), (0, .06, h0), (L, .06, h1), (L, inner, h1), (0, inner, h0)],
          [(0, 1, 5, 4), (2, 3, 7, 6), (1, 2, 6, 5), (3, 0, 4, 7), (4, 5, 6, 7)], m=m)
    top_at = lambda x: h0 + (h1 - h0) * x / L
    z = 0.0
    while z < max(h0, h1) - .08:
        h = rng.uniform(.13, .23)
        x = rng.uniform(-.14, 0)
        while x < L - .05:
            w = rng.uniform(.20, .50) if rng.random() < .8 else rng.uniform(.12, .2)
            x0, x1 = max(x, 0), min(x + w, L)
            x += w
            hh = min(h, min(top_at(x0), top_at(x1)) - z + .01)
            if x1 - x0 < .09 or hh < .06:
                continue
            for y, turn in ((.06, 0), (T - .06, 180)) if back else ((.06, 0),):
                slot = rng.choices(("BldFieldstone", "BldStone", "BldFieldstoneGrey"), (62, 26, 12))[0]
                had = len(p.bm.faces)
                B.rock(p, slot, (x1 - x0 - .014, .17 * rng.uniform(.8, 1.1), hh - .014), rng, m=m @ M(((x0 + x1) / 2, y, z), (rng.uniform(-2, 2), rng.uniform(-3, 3), turn + rng.uniform(-3, 3))), jitter=.018,
                       bevel=.045, tone=.16)
                p.bm.faces.ensure_lookup_table()                 # (what looks into the wall is never seen)
                into = (m.to_3x3() @ Vector((0, 1 if turn == 0 else -1, 0))).normalized()
                hid = [q for q in p.bm.faces[had:] if (q.normal_update() or q.normal).dot(into) > .35]
                bmesh.ops.delete(p.bm, geom=hid, context="FACES")
        z += h


def goat_shed(parent, rng):
    """Adam's sheet, 31 Dec 2026 (picture 7): low, open in front between posts, rough honey stone, a slate roof with plain slate along its ridge."""
    p = BPart("goat_shed")
    W, D, HB, HR, T = 5.2, 3.0, 1.60, 2.46, .36                 # (HB: where the roof meets the long walls, HR: its ridge)
    x0, x1, y0, y1 = -W / 2, W / 2, -D / 2, D / 2
    k = (HR - HB) / (D / 2)
    under = .10                                                  # (so far under the slates the walls end)
    honey_wall(p, rng, M((x1, y1, 0), (0, 0, 180)), W, HB - under, HB - under, T, back=False)
    for x, turn in ((x0, -90), (x1, 90)):                        # the two gables, each in two halves
        a, b = (y1, y0) if turn < 0 else (y0, y1)
        honey_wall(p, rng, M((x, a, 0), (0, 0, turn)), D / 2, HB - under, HR - under, T, back=False)
        honey_wall(p, rng, M((x, 0, 0), (0, 0, turn)), D / 2, HR - under, HB - under, T, back=False)
        s = -1 if turn < 0 else 1                                # a small opening for air, high in it
        p.box("BldDark", (x + s * .03 - .06, -.13, 1.28), (x + s * .03 + .06, .13, 1.62))
        for lo, hi in (((-.24, 1.62), (.24, 1.74)), ((-.22, 1.20), (.22, 1.28))):
            p.box("BldTimberDark" if lo[1] > 1.5 else "BldStone", (x + s * .02 - .09, lo[0], lo[1]), (x + s * .02 + .09, hi[0], hi[1]), bevel=.012)
    pier = .52
    honey_wall(p, rng, M((x0, y0, 0)), pier, HB - .16, HB - .16, T)
    honey_wall(p, rng, M((x1 - pier, y0, 0)), pier, HB - .16, HB - .16, T)
    # the open front: a beam from pier to pier on two posts, with braces
    yb = y0 + .18
    p.tone = .95
    B.beam(p, "BldTimberDark", (x0 + .10, yb, HB - .10), (x1 - .10, yb, HB - .10), .17, .15, bevel=.012)
    for x in (-.70, .70):
        B.rock(p, "BldFieldstone", (.32, .32, .12), rng, m=M((x, yb, 0)))
        B.beam(p, "BldTimberDark", (x, yb, .08), (x, yb, HB - .15), .13, .13, bevel=.012)
        for s in (-1, 1):
            B.beam(p, "BldTimberDark", (x + s * .04, yb, HB - .52), (x + s * .40, yb, HB - .16), .075, .07, bevel=.008)
    for x in (x0 + pier, x1 - pier):
        s = 1 if x < 0 else -1
        B.beam(p, "BldTimberDark", (x + s * .06, yb, 0), (x + s * .06, yb, HB - .15), .12, .12, bevel=.012)
    # rafters, boards and slates
    ov, side = .30, .16
    run = math.hypot(D / 2 + ov, k * (D / 2 + ov))
    c, s = (D / 2 + ov) / run, k * (D / 2 + ov) / run
    p.tone = .9
    for i in range(7):
        x = x0 + .20 + (W - .4) * i / 6
        for d in (-1, 1):
            B.beam(p, "BldTimberDark", (x, d * .03, HR - .12), (x, d * (D / 2 + ov - .06), HB - k * (ov - .06) - .12), .075, .09, bevel=.006)
    p.tone = None
    w = W + 2 * side
    front = Matrix(((-1, 0, 0, x1 + side), (0, -c, -s, 0), (0, -s, c, HR), (0, 0, 0, 1)))
    rear = Matrix(((1, 0, 0, x0 - side), (0, c, s, 0), (0, -s, c, HR), (0, 0, 0, 1)))
    for mt in (front, rear):
        B.slate_slope(p, mt, w, run, rng, cw=.36, ch=.25)
    # the ridge: plain slates laid over it on both sides, each a little over the next
    n = 15
    for i in range(n):
        xa = x0 - side - .01 + (w + .02) * i / n
        xb = xa + (w + .02) / n + .035
        lift = .036 + .012 * (i % 2) + rng.uniform(0, .006)
        for d in (-1, 1):
            q = rng.uniform(.165, .19)
            p.tone = rng.uniform(.80, 1.06)
            y, z = d * q * c, HR - q * s + lift / c
            top = HR + lift / c + .004
            v = [(xa, 0, top), (xb, 0, top), (xb, y, z), (xa, y, z), (xa, 0, top - .022), (xb, 0, top - .022), (xb, y, z - .022), (xa, y, z - .022)]
            f = [(3, 2, 1, 0), (4, 5, 6, 7), (2, 3, 7, 6), (1, 2, 6, 5), (3, 0, 4, 7)]
            p.add("BldSlate", v, f if d > 0 else [t[::-1] for t in f])
    p.tone = None
    slate = p._mi("BldSlate")                                    # darker than the church's: slate of the hill, weathered
    for q in p.bm.faces:
        if q.material_index == slate:
            q[p._tone] = (1 + q[p._tone]) * .62 - 1               # (kept as what is over 1)
    # inside: a bed of hay, a rack at the back
    p.tone = .75
    p.box("BldHay", (x0 + T, y0 + .40, 0), (x1 - T, y1 - T, .03))
    p.tone = None
    for i in range(13):
        x = -1.5 + 3.0 * i / 12
        rod(p, "BldTimberDark", (x, y1 - T - .05, .72), (x, y1 - T - .30, 1.15), .014, segs=4)
    rod(p, "BldTimberDark", (-1.55, y1 - T - .05, .72), (1.55, y1 - T - .05, .72), .026, segs=5)
    rod(p, "BldTimberDark", (-1.55, y1 - T - .30, 1.15), (1.55, y1 - T - .30, 1.15), .026, segs=5)
    B3.loose_hay(p, M((0, 0, 0)), rng, -1.4, 1.4, y1 - T - .22, y1 - T - .08, .86, n=26, h=.22)
    return B.finish(p, parent, rng)


def goat_gate(parent, rng):
    """Picture 8: simple upright slats between two posts. Leaf: its hinge at the middle, it reaches 1.3 m along +X, both sides alike. Post: one post, deep enough for a slope."""
    post = BPart("Post")
    B.beam(post, "BldTimberDark", (0, 0, -.60), (0, 0, 1.24), .13, .13, bevel=.014)
    B.beam(post, "BldTimberDark", (0, 0, 1.235), (0, 0, 1.275), .105, .105, bevel=.012)
    leaf = BPart("Leaf")
    L = 1.30
    n = 8
    for i in range(n):
        x = .05 + (L - .10) * i / (n - 1)
        leaf.tone = rng.uniform(.86, 1.12)
        B.beam(leaf, "BldTimber", (x, -.030, .09 + rng.uniform(-.01, .01)), (x + rng.uniform(-.006, .006), -.030, 1.02 + rng.uniform(-.025, .025)), .075, .022, bevel=.004, roll=math.pi / 2)
    leaf.tone = .95
    for z in (.27, .83):
        B.beam(leaf, "BldTimberDark", (0, 0, z), (L, 0, z), .035, .085, bevel=.005)
    B.beam(leaf, "BldTimberDark", (.06, .002, .30), (L - .06, .002, .80), .030, .075, bevel=.005)
    for z in (.27, .83):
        leaf.box("BldIron", (-.045, .017, z - .018), (.34, .024, z + .018))
    leaf.tone = None
    return {"Post": B.finish(post, C.node("Post", parent), rng, "Post_mesh"), "Leaf": B.finish(leaf, C.node("Leaf", parent), rng, "Leaf_mesh")}


def goat_trough(parent, rng):
    """Picture 9: one worn block of stone, hollowed out, with water in it."""
    p = BPart("goat_trough")
    LX, LY, H = 1.50, .66, .50
    nx, ny = 40, 20
    wob = lambda x, y, z, k: noise.noise(Vector((x * k + 7.3, y * k, z * k)))
    def out(u, v):                                               # a rounded oblong, u and v from -1 to 1
        r = max(abs(u), abs(v))
        if r < 1e-6:
            return 0., 0.
        l = (abs(u / r) ** 7 + abs(v / r) ** 7) ** (1 / 7)
        return u / l, v / l
    grid = {}
    v, f = [], []
    for j in range(ny + 1):
        for i in range(nx + 1):
            a, b = out(2 * i / nx - 1, 2 * j / ny - 1)
            x, y = a * LX / 2, b * LY / 2
            edge = min(LX / 2 - abs(x), LY / 2 - abs(y))         # metres from the block's edge
            t = min(max((edge - .085) / .055, 0), 1)
            t = t * t * (3 - 2 * t)
            worn = .030 * max(0, 1 - edge / .05) ** 2
            z = H - worn + .016 * wob(x, y, 0, 3.1) + .007 * wob(x, y, 2, 11) - t * .30
            if 0 < i < nx and 0 < j < ny:
                x, y = x + .010 * wob(x, y, 5, 5), y + .010 * wob(x, y, 9, 5)
            grid[i, j] = len(v)
            v.append((x, y, z))
    for j in range(ny):
        for i in range(nx):
            f.append((grid[i, j], grid[i + 1, j], grid[i + 1, j + 1], grid[i, j + 1]))
    rim = [(i, 0) for i in range(nx)] + [(nx, j) for j in range(ny)] + [(i, ny) for i in range(nx, 0, -1)] + [(0, j) for j in range(ny, 0, -1)]
    was = [grid[q] for q in rim]
    for m_ in range(1, 7):
        row = []
        for q in rim:
            x, y, z = v[grid[q]]
            g = 1 - m_ / 6
            s = 1 + .05 * math.sin(math.pi * g) + .035 * wob(x * 1.3, y * 1.3, g * 1.4, 3.3) + .015 * wob(x, y, g * 2, 11) - .05 * (1 - g)
            row.append(len(v))
            v.append((x * s, y * s, z * g - (.12 if m_ == 6 else 0)))
        for i in range(len(rim)):
            j = (i + 1) % len(rim)
            f.append((was[i], row[i], row[j], was[j]))
        was = row
    p.add("BldFieldstoneGrey", v, f, smooth=True)
    X, Y = LX / 2 - .10, LY / 2 - .10
    p.add("BldGlass", [(-X, -Y, H - .10), (X, -Y, H - .10), (X, Y, H - .10), (-X, Y, H - .10)], [(0, 1, 2, 3)])
    return B.finish(p, parent, rng)


def cheese(p, rng, at, r, h):
    prof = [(r * .86, 0), (r * .97, h * .10), (r, h * .30), (r, h * .70), (r * .97, h * .90), (r * .86, h)]
    n = 16
    v = []
    for q, z in prof:
        for i in range(n):
            t = 2 * math.pi * i / n
            v.append((at[0] + q * math.cos(t), at[1] + q * math.sin(t), at[2] + z))
    k_ = len(prof) - 1
    f = [tuple(range(n))[::-1], tuple(range(k_ * n, k_ * n + n))]
    for k in range(k_):
        for i in range(n):
            j = (i + 1) % n
            f.append((k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i))
    p.tone = rng.uniform(.94, 1.10)
    p.add("BldPlasterWhite" if rng.random() < .65 else "BldPlasterCream", v, f)
    p.tone = None


def cheese_crate(parent, rng):
    """Picture 10: a crate of slats with pale round cheeses in it, hardly any straw."""
    p = BPart("cheese_crate")
    W, D, H = .60, .42, .165
    p.box("BldTimber", (-W / 2, -D / 2, .012), (W / 2, D / 2, .030))
    rows = [(.016, .058), (.066, .108), (.116, .158)]
    for a, b in rows:
        for s in (-1, 1):
            p.tone = rng.uniform(.88, 1.10)
            p.box("BldTimber", (-W / 2, s * D / 2 - .008, a), (W / 2, s * D / 2 + .008, b), bevel=.002)
            p.tone = rng.uniform(.88, 1.10)
            p.box("BldTimber", (s * W / 2 - .008, -D / 2, a), (s * W / 2 + .008, D / 2, b), bevel=.002)
    p.tone = .95
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.box("BldTimberDark", (sx * (W / 2 - .022) - .015, sy * (D / 2 - .022) - .015, 0), (sx * (W / 2 - .022) + .015, sy * (D / 2 - .022) + .015, H + .022), bevel=.003)
    p.tone = .8
    p.box("BldHay", (-W / 2 + .012, -D / 2 + .012, .03), (W / 2 - .012, D / 2 - .012, .118))
    p.tone = None
    for i in range(3):
        for j in range(2):
            cheese(p, rng, (-.176 + .176 * i + rng.uniform(-.004, .004), -.091 + .182 * j + rng.uniform(-.004, .004), .116 + rng.uniform(0, .006)), .083, .076)
    return B.finish(p, parent, rng)


def goat_rock(parent, rng):
    out = {}
    for name, sx, sy, sz, seed in (("A", 1.45, 1.10, .72, 3), ("B", 1.25, 1.20, .92, 11), ("C", 1.70, 1.00, .60, 23)):
        p = BPart(name)
        for j, (ox, oy, k) in enumerate(((0, 0, 1.0), (.42 * sx, -.30 * sy, .50))):
            bm = bmesh.new()
            bmesh.ops.create_icosphere(bm, subdivisions=4, radius=1.0)
            r2 = random.Random(seed * 7 + j)
            planes = [(Vector((r2.uniform(-.10, .10), r2.uniform(-.10, .10), 1)).normalized(), .62)]
            for i in range(9):
                a = math.tau * (i + r2.uniform(-.3, .3)) / 9
                planes.append((Vector((math.cos(a), math.sin(a), r2.uniform(-.1, .65))).normalized(), r2.uniform(.66, .84)))
            for v in bm.verts:
                c = v.co.copy()
                for n, d in planes:
                    over = c.dot(n) - d
                    if over > 0:
                        c -= n * over
                c *= 1.0 + .045 * noise.noise(c * 2.3 + Vector((seed, 0, 0))) + .022 * noise.noise(c * 6.1 + Vector((0, seed, 0)))
                v.co = Vector((c.x * sx * .70 * k + ox, c.y * sy * .70 * k + oy, c.z * sz / .62 * k if c.z > 0 else c.z * 1.3 * k))
            bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -.60], context="VERTS")
            p.add_bm("BldFieldstoneGrey" if j else "BldFieldstone", bm, None)
        out[name] = B.finish(p, C.node(name, parent), rng, name + "_mesh")
    return out


PIECES = [
    ("goat_shed", goat_shed, dict(desc="A low goat shed of rough honey stone, 5.2 x 3 m, open in front, a slate roof with plain slate along its ridge.", pivot="middle of the floor at ground level; the open side faces +Z", ground=True, ao_dist=.7)),
    ("goat_gate", goat_gate, dict(desc="A gate of upright slats and its post.", pivot="Leaf: its hinge at ground level, it reaches 1.3 m along +X; Post: its middle at ground level", ground=False, ao_dist=.10,
                                  variant_desc={"Post": "one post, 0.6 m of it in the ground", "Leaf": "the leaf that swings"})),
    ("goat_trough", goat_trough, dict(desc="A trough: one worn block of stone with water in it.", pivot="middle of its foot", ground=True, ao_dist=.3)),
    ("cheese_crate", cheese_crate, dict(desc="A crate of slats with six pale round goat cheeses.", pivot="middle of its foot", ground=True, ao_dist=.12)),
    ("goat_rock", goat_rock, dict(desc="A block of the hill for goats to climb on, nearly level on top; it goes 0.6 m into the ground.", pivot="its middle at ground level", ground=True, ao_dist=.5,
                                  variant_desc={"A": "long", "B": "high", "C": "low and long"})),
]


def main():
    import json
    import buildings9 as B9
    B9.PIECES[:] = PIECES
    B9.MANIFEST = MANIFEST
    B9.GROUP = GROUP
    B9.main()
    d = json.load(open(MANIFEST))
    d["about"] = "Buildings pack 11 (GOAT1, 30 Dec 2026): the goat pen's shed, gate, trough and rocks, and the crate of cheese (tools/kit/props/buildings11.py). Same conventions as the other packs: metres, +Y up, fronts face +Z, contact shading in the vertex colour, shared outside textures (no new texture files)."
    json.dump(d, open(MANIFEST, "w"), indent=1)


if __name__ == "__main__":
    main()
