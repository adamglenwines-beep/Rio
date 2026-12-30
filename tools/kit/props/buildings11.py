"""Borgo buildings pack 11 (30 Dec 2026, chunk GOAT1): the goat pen's pieces and the cheese. Made the same way as packs 2 to 10. Drawn by script, nothing from elsewhere.

  goat_shed      a low dry-stone shed, 5.2 x 3 m, open in front between posts of round wood, one slope of old tiles with stones on them
  cheese_crate   a flat wooden tray of small round goat cheeses, two layers on straw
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


def dry_wall(p, rng, m, L, h0, h1, T):
    """A dry-stone wall along x from 0 to L, its face at y = 0 looking to -y, T thick, h0 high at x = 0 and h1 at x = L: a core with rough stones laid in rows on both faces."""
    p.add("BldRubble", [(0, .05, 0), (L, .05, 0), (L, T - .05, 0), (0, T - .05, 0), (0, .05, h0), (L, .05, h1), (L, T - .05, h1), (0, T - .05, h0)],
          [(0, 1, 5, 4), (2, 3, 7, 6), (1, 2, 6, 5), (3, 0, 4, 7), (4, 5, 6, 7)], m=m)
    z = 0.0
    while z < max(h0, h1) - 0.08:
        h = rng.uniform(.15, .23)
        x = rng.uniform(-.12, 0)
        while x < L - .05:
            w = rng.uniform(.26, .52)
            mid = min(max(x + w / 2, 0), L)
            top = h0 + (h1 - h0) * mid / L
            if z + h * .6 < top:
                hh = min(h, top - z + .05)
                for y, turn in ((.05, 0), (T - .05, 180)):
                    x0, x1 = max(x, 0), min(x + w, L)
                    if x1 - x0 > .1:
                        B.rock(p, "BldFieldstone" if rng.random() < .7 else "BldFieldstoneGrey", (x1 - x0 - .012, .15, hh - .012), rng, m=m @ M(((x0 + x1) / 2, y, z), (0, 0, turn)), jitter=.012, bevel=.03)
            x += w
        z += h


def goat_shed(parent, rng):
    p = BPart("goat_shed")
    W, D, HB, HF, T = 5.2, 3.0, 1.62, 2.12, .35
    x0, x1, y0, y1 = -W / 2, W / 2, -D / 2, D / 2
    dry_wall(p, rng, M((x1, y1, 0), (0, 0, 180)), W, HB, HB, T)
    side = lambda y: HB + (HF - HB) * (y1 - y) / D
    dry_wall(p, rng, M((x0, y1 - T, 0), (0, 0, -90)), D - T, side(y1 - T), HF, T)
    dry_wall(p, rng, M((x1, y0, 0), (0, 0, 90)), D - T, HF, side(y1 - T), T)
    # posts of round wood in the open front, a beam on them, poles up the slope
    for x in (-.70, .74):
        B.rock(p, "BldFieldstone", (.34, .34, .14), rng, m=M((x, y0 + .20, 0)))
        rod(p, "BldTimber", (x, y0 + .20, .10), (x + rng.uniform(-.03, .03), y0 + .20, HF - .02), .075, segs=8, r2=.066)
    p.tone = .9
    rod(p, "BldTimberDark", (x0 + .02, y0 + .20, HF + .05), (x1 - .02, y0 + .20, HF + .03), .095, segs=8, r2=.082)
    rod(p, "BldTimberDark", (x0 + .05, y1 - .2, HB + .05), (x1 - .05, y1 - .2, HB + .05), .07, segs=6)
    slope = (HF - HB) / D
    zz = lambda y: HF + .13 - (y - y0) * slope
    for k in range(8):
        x = x0 + .25 + (W - .5) * k / 7
        rod(p, "BldTimberDark", (x, y0 - .24, zz(y0 - .24)), (x, y1 + .16, zz(y1 + .16)), .05, segs=6)
    p.tone = None
    # the roof: boards, and rows of half-round tiles laid by hand on them
    ya, yb = y0 - .32, y1 + .22
    xa, xb = x0 - .16, x1 + .16
    lift = .055
    pts = [(xa, ya, zz(ya) + lift), (xb, ya, zz(ya) + lift), (xb, yb, zz(yb) + lift), (xa, yb, zz(yb) + lift)]
    p.tone = .72
    p.add("BldTimberDark", pts, [(3, 2, 1, 0)])
    p.add("BldCoppo", [(x, y, z + .02) for x, y, z in pts], [(0, 1, 2, 3)])
    p.tone = None
    n = 26
    rows = 7
    for k in range(n):
        x = xa + .09 + (xb - xa - .18) * k / (n - 1)
        for r in range(rows):
            y = ya + (yb - ya) * r / rows
            l = (yb - ya) / rows + .06
            dx = rng.uniform(-.012, .012)
            p.tone = rng.uniform(.80, 1.12)
            half_tile(p, Vector((x + dx, y - .02, zz(y) + lift + .045 + rng.uniform(0, .010))), Vector((x + dx * .3, y + l, zz(y + l) + lift + .022)), .088, .070)
    p.tone = None
    for k in range(7):                                    # stones against the wind
        x = xa + .3 + (xb - xa - .6) * k / 6 + rng.uniform(-.14, .14)
        y = (ya + .30) if k % 2 == 0 else (yb - .28)
        B.rock(p, "BldFieldstone", (rng.uniform(.22, .32), rng.uniform(.17, .24), rng.uniform(.10, .15)), rng, m=M((x, y, zz(y) + lift + .10), (math.degrees(-slope), 0, rng.uniform(0, 90))))
    # inside: straw, a hay rack at the back
    floor = M((0, 0, 0))
    p.tone = .75
    p.box("BldHay", (x0 + T, y0 + .45, 0), (x1 - T, y1 - T, .025))
    p.tone = None
    B3.loose_hay(p, floor, rng, x0 + .5, x1 - .5, y0 + .5, y1 - .5, .02, n=60, h=.07)
    for k in range(13):
        x = -1.5 + 3.0 * k / 12
        rod(p, "BldTimberDark", (x, y1 - T - .05, .80), (x, y1 - T - .30, 1.25), .013, segs=4)
    rod(p, "BldTimberDark", (-1.55, y1 - T - .05, .80), (1.55, y1 - T - .05, .80), .025, segs=5)
    rod(p, "BldTimberDark", (-1.55, y1 - T - .30, 1.25), (1.55, y1 - T - .30, 1.25), .025, segs=5)
    B3.loose_hay(p, floor, rng, -1.4, 1.4, y1 - T - .22, y1 - T - .06, .95, n=40, h=.24)
    return B.finish(p, parent, rng)


def half_tile(p, a, b, r0, r1):
    """A round tile, its hollow side down, from a (the lower end) to b."""
    d = (b - a).normalized()
    s = Vector((1, 0, 0))
    u = s.cross(d).normalized()
    if u.z < 0:
        u = -u
    v = []
    n = 5
    for at, r in ((a, r0), (b, r1)):
        for i in range(n + 1):
            t = math.pi * i / n
            v.append(tuple(at + s * (r * math.cos(t)) + u * (r * .72 * math.sin(t))))
    f = [(i, i + n + 1, i + n + 2, i + 1) for i in range(n)]
    e = [tuple(a + s * (r0 * .72 * math.cos(math.pi * i / n)) + u * (r0 * .46 * math.sin(math.pi * i / n))) for i in range(n + 1)]
    base = len(v)
    v += e
    f += [(i, i + 1, base + i + 1, base + i) for i in range(n)]
    p.add("BldCoppo", v, f)


def cheese(p, rng, at, r, h):
    prof = [(0, 0), (r * .90, 0), (r, h * .22), (r, h * .78), (r * .90, h), (0, h * .985)]
    n = 12
    v = []
    for q, z in prof[1:5]:
        for i in range(n):
            t = 2 * math.pi * i / n
            v.append((at[0] + q * math.cos(t), at[1] + q * math.sin(t), at[2] + z))
    f = [tuple(range(n))[::-1], tuple(range(3 * n, 4 * n))]
    for k in range(3):
        for i in range(n):
            j = (i + 1) % n
            f.append((k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i))
    p.tone = rng.uniform(.93, 1.10)
    p.add("BldPlasterCream", v, f)
    p.tone = None


def cheese_crate(parent, rng):
    p = BPart("cheese_crate")
    W, D, H = .60, .42, .15
    p.box("BldTimber", (-W / 2, -D / 2, .015), (W / 2, D / 2, .035))
    for sy in (-1, 1):
        for z in (.03, .095):
            p.tone = rng.uniform(.9, 1.08)
            p.box("BldTimber", (-W / 2, sy * D / 2 - .008, z), (W / 2, sy * D / 2 + .008, z + .055), bevel=.002)
    for sx in (-1, 1):
        for z in (.03, .095):
            p.tone = rng.uniform(.9, 1.08)
            p.box("BldTimber", (sx * W / 2 - .008, -D / 2, z), (sx * W / 2 + .008, D / 2, z + .055), bevel=.002)
        for sy in (-1, 1):
            p.box("BldTimberDark", (sx * (W / 2 - .02) - .014, sy * (D / 2 - .02) - .014, 0), (sx * (W / 2 - .02) + .014, sy * (D / 2 - .02) + .014, H + .012))
    p.tone = None
    p.box("BldHay", (-W / 2 + .012, -D / 2 + .012, .03), (W / 2 - .012, D / 2 - .012, .085))
    B3.loose_hay(p, M((0, 0, 0)), rng, -W / 2 + .05, W / 2 - .05, -D / 2 + .05, D / 2 - .05, .08, n=16, h=.03)
    for i in range(4):
        for j in range(3):
            cheese(p, rng, (-.206 + .137 * i + rng.uniform(-.004, .004), -.132 + .132 * j + rng.uniform(-.004, .004), .088), .063, .056)
    for i in range(3):
        for j in range(2):
            cheese(p, rng, (-.137 + .137 * i + rng.uniform(-.008, .008), -.066 + .132 * j + rng.uniform(-.008, .008), .145), .063, .056)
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
    ("goat_shed", goat_shed, dict(desc="A low dry-stone goat shed, 5.2 x 3 m, open in front, one slope of round tiles with stones on them.", pivot="middle of the floor at ground level; the open side faces +Z", ground=True, ao_dist=.7)),
    ("cheese_crate", cheese_crate, dict(desc="A flat wooden tray of small round goat cheeses on straw.", pivot="middle of its foot", ground=True, ao_dist=.12)),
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
    d["about"] = "Buildings pack 11 (GOAT1, 30 Dec 2026): the goat pen's shed and rocks, and the crate of cheese (tools/kit/props/buildings11.py). Same conventions as the other packs: metres, +Y up, fronts face +Z, contact shading in the vertex colour, shared outside textures (no new texture files)."
    json.dump(d, open(MANIFEST, "w"), indent=1)


if __name__ == "__main__":
    main()
