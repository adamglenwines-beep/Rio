"""Borgo building kit: small fixings, hung on a finished wall by rule (the composer decides
where: see godot/data/kit.json -> rules.fixings).

Layout as for every kit piece: x along the wall, the wall's outer face is the y = 0 plane and
-y points out into the street, z is up. Each piece's origin is where it is fixed to the wall
(or stands on the ground).

  drainpipe   PipeGround / PipeUpper / PipeUpperTop: one node per floor; the top one bends out
              to the gutter under the eaves
  gutter      Gutter: 1 m of half-round gutter, stretched to the length of the eave
  walllamp    Lamp: iron bracket lantern
  pots        PotS / PotM / PotL / PotJar: terracotta pots with plants, standing on the ground,
              a step or a balcony
  washing     LineA / LineB: a washing line 2.4 m long from window to window (stretched to fit)
  shrine      Shrine: a small wall shrine (shelf, painted panel, figure, tiled gable)
"""
import math
import random

from kit_common import *  # noqa: F401,F403

EAVE_OUT = 0.62     # how far out from the wall the gutter hangs (roof overhang 0.55 + its own width)
PIPE_Y = -0.085
PIPE_R = 0.045


def _pipe(p, pts, r=PIPE_R, shade=1.0):
    for a, b in zip(pts, pts[1:]):
        p.cyl("Copper", a, b, r, segs=8, shade=shade)


def _bracket(p, z):
    p.box("Iron", (-PIPE_R - 0.012, PIPE_Y - PIPE_R - 0.01, z - 0.018), (PIPE_R + 0.012, 0.0, z + 0.018))


def build_drainpipe():
    objs = []
    p = Part("PipeGround")
    _pipe(p, [(0, PIPE_Y - 0.13, 0.05), (0, PIPE_Y, 0.24), (0, PIPE_Y, GROUND_H)])
    p.cyl("Copper", (0, PIPE_Y - 0.13, 0.05), (0, PIPE_Y - 0.16, 0.01), PIPE_R * 1.15, segs=8, shade=0.85)
    for z in (0.75, 2.5):
        _bracket(p, z)
    objs.append(p.finish())
    p = Part("PipeUpper")
    _pipe(p, [(0, PIPE_Y, 0), (0, PIPE_Y, UPPER_H)])
    for z in (0.5, 2.1):
        _bracket(p, z)
    p.cyl("Copper", (0, PIPE_Y, 1.28), (0, PIPE_Y, 1.34), PIPE_R * 1.18, segs=8, shade=0.9)   # a joint collar
    objs.append(p.finish())
    p = Part("PipeUpperTop")
    top = UPPER_H + 0.03
    _pipe(p, [(0, PIPE_Y, 0), (0, PIPE_Y, 2.05), (0, -EAVE_OUT, 2.62), (0, -EAVE_OUT, top)])
    p.cyl("Copper", (0, -EAVE_OUT, top - 0.12), (0, -EAVE_OUT, top), PIPE_R * 1.1, PIPE_R * 1.5, segs=8, shade=0.9)
    for z in (0.5, 1.8):
        _bracket(p, z)
    objs.append(p.finish())
    return objs, {"kind": "fixing", "height": UPPER_H, "eave_out": EAVE_OUT,
                  "floors": {"ground": "PipeGround", "upper": "PipeUpper", "top": "PipeUpperTop"}}


def build_gutter():
    p = Part("Gutter")
    r0, r1 = 0.075, 0.06
    n = 7
    outer = [(-r0 * math.cos(math.pi * k / n), -r0 * math.sin(math.pi * k / n)) for k in range(n + 1)]
    inner = [(-r1 * math.cos(math.pi * k / n), -r1 * math.sin(math.pi * k / n)) for k in range(n + 1)]
    # built as two skins (outside and inside) so the open trough shades properly
    for k in range(n):
        (y0, z0), (y1, z1) = outer[k], outer[k + 1]
        p.quad("Copper", [(-0.5, y0, z0), (0.5, y0, z0), (0.5, y1, z1), (-0.5, y1, z1)],
               facing=(0, (y0 + y1) / 2, (z0 + z1) / 2))
        (y0, z0), (y1, z1) = inner[k], inner[k + 1]
        p.quad("Copper", [(-0.5, y0, z0), (0.5, y0, z0), (0.5, y1, z1), (-0.5, y1, z1)],
               facing=(0, -(y0 + y1) / 2, -(z0 + z1) / 2), shade=0.55)
    for sx in (-1, 1):
        p.poly("Copper", [(sx * 0.5, y, z) for (y, z) in outer], facing=(sx, 0, 0), shade=0.9)
    p.box("Copper", (-0.5, -r0 - 0.006, -0.012), (0.5, -r0 + 0.008, 0.006), shade=1.1)     # rolled front lip
    return [p.finish()], {"kind": "fixing", "height": 0.1, "eave_out": EAVE_OUT, "stretch": "free"}


def build_walllamp():
    p = Part("Lamp")
    p.box("Iron", (-0.03, -0.014, -0.12), (0.03, 0.0, 0.12), bevel=0.004)
    p.cyl("Iron", (0, 0, 0.07), (0, -0.34, 0.13), 0.011, segs=6)
    p.cyl("Iron", (0, 0, -0.09), (0, -0.2, 0.1), 0.009, segs=6)
    lx, ly, lz = 0.0, -0.34, 0.085
    p.cyl("Iron", (lx, ly, lz), (lx, ly, lz + 0.045), 0.006, segs=4)                     # hanger
    p.cyl("Iron", (lx, ly, lz - 0.05), (lx, ly, lz + 0.01), 0.085, 0.012, segs=4, smooth=False)   # cap
    p.cyl("Lamp", (lx, ly, lz - 0.21), (lx, ly, lz - 0.05), 0.045, 0.066, segs=4, smooth=False, caps=False)
    p.cyl("Iron", (lx, ly, lz - 0.225), (lx, ly, lz - 0.21), 0.05, segs=4, smooth=False)
    for k in range(4):                                                                   # corner bars
        a = math.tau * k / 4
        u, w = math.cos(a), math.sin(a)
        # cyl's ring starts along its own u axis; these directions match a 4-sided ring about z
        p.cyl("Iron", (lx + w * 0.045, ly + u * 0.045, lz - 0.21), (lx + w * 0.066, ly + u * 0.066, lz - 0.05), 0.005, segs=4)
    return [p.finish()], {"kind": "fixing", "height": 0.4, "reach": 0.42}


def _pot(p, rb, rt, h, shade=1.0, segs=10):
    p.cyl("Terracotta", (0, 0, 0), (0, 0, h), rb, rt, segs=segs, shade=shade)
    p.cyl("Terracotta", (0, 0, h - 0.03), (0, 0, h), rt * 1.1, rt * 1.12, segs=segs, shade=shade * 1.06)
    p.cyl("Plant", (0, 0, h - 0.005), (0, 0, h + 0.004), rt * 0.9, segs=segs, shade=0.3, smooth=False)


def build_pots():
    objs = []
    rnd = random.Random(5)

    p = Part("PotS")                       # small: a tuft of flowers
    _pot(p, 0.07, 0.10, 0.17)
    p.blob("Plant", (0, 0, 0.25), (0.22, 0.22, 0.17), shade=0.9, seed=1)
    for k in range(5):
        a = math.tau * k / 5
        p.blob("Flower", (0.07 * math.cos(a), 0.07 * math.sin(a), 0.31 + 0.02 * (k % 2)), (0.07, 0.07, 0.055),
               shade=1.0 - 0.1 * (k % 2), seed=k)
    objs.append(p.finish())

    p = Part("PotM")                       # medium: a geranium
    _pot(p, 0.10, 0.15, 0.26, shade=0.95)
    for k in range(4):
        a = math.tau * k / 4 + 0.4
        p.blob("Plant", (0.08 * math.cos(a), 0.08 * math.sin(a), 0.36 + 0.03 * (k % 2)), (0.24, 0.24, 0.2),
               shade=0.8 + 0.08 * (k % 3), seed=10 + k)
    p.blob("Plant", (0, 0, 0.47), (0.24, 0.24, 0.2), shade=0.95, seed=15)
    for k in range(7):
        a = math.tau * k / 7
        rr = 0.13 if k % 2 else 0.06
        p.blob("Flower", (rr * math.cos(a), rr * math.sin(a), 0.5 + 0.05 * ((k * 3) % 3) / 2), (0.085, 0.085, 0.065),
               shade=1.0 - 0.12 * (k % 2), seed=20 + k)
    objs.append(p.finish())

    p = Part("PotL")                       # large: a clipped bush on a short stem
    _pot(p, 0.15, 0.22, 0.38, shade=0.9, segs=12)
    p.cyl("Wood", (0, 0, 0.36), (0.01, 0.0, 0.72), 0.022, 0.016, segs=6, shade=0.8)
    p.blob("Plant", (0.01, 0, 0.95), (0.56, 0.56, 0.58), shade=0.8, seed=31, subdiv=2)
    p.blob("Plant", (0.12, -0.08, 1.05), (0.3, 0.3, 0.3), shade=0.95, seed=32)
    p.blob("Plant", (-0.1, 0.09, 0.85), (0.3, 0.3, 0.28), shade=0.68, seed=33)
    objs.append(p.finish())

    p = Part("PotJar")                     # an old oil jar with a spiky agave
    prof = [(0.0, 0.11), (0.14, 0.2), (0.3, 0.235), (0.42, 0.2), (0.5, 0.135), (0.54, 0.15)]
    for (z0, r0), (z1, r1) in zip(prof, prof[1:]):
        p.cyl("Terracotta", (0, 0, z0), (0, 0, z1), r0, r1, segs=12, shade=0.86, caps=z0 == 0.0)
    p.cyl("Plant", (0, 0, 0.53), (0, 0, 0.535), 0.13, segs=12, shade=0.3, smooth=False)
    for k in range(9):
        a = math.tau * k / 9 + rnd.uniform(-0.2, 0.2)
        lean = 0.25 + 0.5 * (k % 3) / 2
        ln = 0.42 - 0.08 * (k % 2)
        d = Vector((math.cos(a) * math.sin(lean), math.sin(a) * math.sin(lean), math.cos(lean)))
        b = Vector((0.04 * math.cos(a), 0.04 * math.sin(a), 0.52))
        p.cyl("Plant", b, b + d * ln, 0.04, 0.004, segs=4, shade=0.75 + 0.1 * (k % 3), smooth=False)
    objs.append(p.finish())
    return objs, {"kind": "fixing", "height": 1.2,
                  "sizes": {"PotS": 0.12, "PotM": 0.17, "PotL": 0.3, "PotJar": 0.25}}


WHITE = (1.0, 1.0, 1.0)
CREAM_C = (0.98, 0.93, 0.80)
BLUE = (0.25, 0.42, 0.75)
RED = (0.75, 0.22, 0.20)
YELLOW = (0.90, 0.72, 0.30)
STRIPE = (0.40, 0.62, 0.58)
DARK = (0.30, 0.36, 0.50)


def _sheet(p, x, w, z, drop, y, tint, rnd, cols=3, rows=3):
    """A hanging cloth: a small grid of quads, pushed in and out a little so it folds."""
    def P(i, j):
        fx = i / cols
        fz = j / rows
        wob = 0.022 * math.sin(fx * 5.0 + rnd.random() * 0.6) * (0.3 + fz) + 0.012 * rnd.uniform(-1, 1) * fz
        return Vector((x - w / 2 + w * fx, y + wob, z - drop * fz))
    grid = [[P(i, j) for i in range(cols + 1)] for j in range(rows + 1)]
    for j in range(rows):
        for i in range(cols):
            sh = 0.9 + 0.1 * math.sin(i * 2.1 + j * 0.7)
            p.quad("Cloth", [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]],
                   facing=(0, -1, 0), shade=tuple(c * sh for c in tint))
    # two pegs
    for px in (x - w * 0.32, x + w * 0.32):
        p.box("Wood", (px - 0.008, y - 0.012, z - 0.035), (px + 0.008, y + 0.012, z + 0.02))


def build_washing():
    objs = []
    half = BAY_W / 2
    y = -0.24
    sets = {
        "LineA": [(-0.86, 0.42, 0.62, WHITE), (-0.36, 0.34, 0.44, BLUE), (0.06, 0.30, 0.74, CREAM_C),
                  (0.50, 0.38, 0.50, RED), (0.92, 0.26, 0.36, WHITE)],
        "LineB": [(-0.80, 0.50, 0.80, CREAM_C), (-0.22, 0.30, 0.40, YELLOW), (0.22, 0.34, 0.58, DARK),
                  (0.70, 0.44, 0.66, STRIPE)],
    }
    for name, items in sets.items():
        rnd = random.Random(len(name) + len(items))
        p = Part(name)
        # the two iron arms the line runs between, and the line with a little sag
        for sx in (-1, 1):
            p.cyl("Iron", (sx * half, 0.0, 0.03), (sx * half, y - 0.02, 0.0), 0.009, segs=5)
            p.box("Iron", (sx * half - 0.02, -0.012, -0.03), (sx * half + 0.02, 0.0, 0.08))

        def line_z(x):
            return -0.07 * (1 - (x / half) ** 2)
        n = 8
        pts = [(-half + BAY_W * k / n, y, line_z(-half + BAY_W * k / n)) for k in range(n + 1)]
        for a, b in zip(pts, pts[1:]):
            p.cyl("Cloth", a, b, 0.005, segs=4, shade=0.6, caps=False)
        for (x, w, drop, tint) in items:
            _sheet(p, x, w, line_z(x) + 0.005, drop, y, tint, rnd)
        objs.append(p.finish())
    return objs, {"kind": "fixing", "height": 0.85, "span": BAY_W, "drop": 0.85, "stretch": "free"}


def build_shrine():
    p = Part("Shrine")
    p.box("Stone", (-0.27, -0.15, 0.0), (0.27, 0.0, 0.05), bevel=0.008)
    for sx in (-1, 1):
        p.box("Stone", (sx * 0.2 - 0.03, -0.09, -0.1), (sx * 0.2 + 0.03, 0.0, 0.0), bevel=0.01, shade=0.9)
        p.box("Stone", (sx * 0.2 - 0.035, -0.075, 0.05), (sx * 0.2 + 0.035, 0.0, 0.56), bevel=0.006)
    p.quad("Frame", [(-0.17, -0.012, 0.05), (0.17, -0.012, 0.05), (0.17, -0.012, 0.56), (-0.17, -0.012, 0.56)],
           facing=(0, -1, 0), shade=(0.30, 0.46, 0.80))
    p.box("Stone", (-0.25, -0.08, 0.56), (0.25, 0.0, 0.585))
    p.poly("Stone", [(-0.25, -0.07, 0.585), (0.25, -0.07, 0.585), (0.0, -0.07, 0.75)], facing=(0, -1, 0), shade=0.95)
    # tiled gable: each slope is a prism along the slope direction
    for sx in (-1, 1):
        e = Vector((sx * 0.31, 0, 0.565))
        r = Vector((0.0, 0, 0.775))
        d = (r - e).normalized()
        up = Vector((-d.z * sx, 0, d.x * sx))          # the slope's upward normal
        t = 0.035
        for (y0, y1, sh) in ((-0.18, 0.0, 0.92 if sx > 0 else 0.8),):
            a, b = e, r
            pts = [a, b, b + up * t, a + up * t]
            front = [Vector((q.x, y0, q.z)) for q in pts]
            back = [Vector((q.x, y1, q.z)) for q in pts]
            p.poly("Terracotta", front, facing=(0, -1, 0), shade=sh)
            p.poly("Terracotta", [front[3], front[2], back[2], back[3]], facing=up, shade=sh * 1.08)
            p.poly("Terracotta", [front[0], front[1], back[1], back[0]], facing=-up, shade=sh * 0.6)
            p.poly("Terracotta", [front[0], front[3], back[3], back[0]], facing=(sx, 0, 0), shade=sh * 0.9)
    p.box("Terracotta", (-0.035, -0.185, 0.765), (0.035, 0.0, 0.815), bevel=0.01, shade=1.0)      # ridge tile
    # the figure: a robed shape and a head, and a small pot of flowers on the shelf
    p.cyl("Frame", (0, -0.06, 0.05), (0, -0.06, 0.33), 0.062, 0.03, segs=8, shade=(0.96, 0.95, 0.92))
    p.cyl("Frame", (0, -0.06, 0.05), (0, -0.06, 0.22), 0.07, 0.045, segs=8, shade=(0.42, 0.58, 0.88), caps=False)
    p.blob("Frame", (0, -0.06, 0.365), (0.075, 0.075, 0.085), shade=(0.92, 0.80, 0.70), seed=3)
    p.cyl("Terracotta", (0.14, -0.1, 0.05), (0.14, -0.1, 0.11), 0.028, 0.04, segs=6)
    p.blob("Flower", (0.14, -0.1, 0.15), (0.09, 0.09, 0.07), seed=4)
    p.cyl("Terracotta", (-0.14, -0.1, 0.05), (-0.14, -0.1, 0.1), 0.025, 0.035, segs=6, shade=0.9)
    p.blob("Flower", (-0.14, -0.1, 0.135), (0.075, 0.075, 0.06), shade=0.85, seed=6)
    return [p.finish()], {"kind": "fixing", "height": 0.9, "width": 0.62}


def register(add):
    add("drainpipe", build_drainpipe, (), 0.2, "any")
    add("gutter", build_gutter, (), 1.0, "any")
    add("walllamp", build_walllamp, (), 0.3, "any")
    add("pots", build_pots, (), 0.6, "any")
    add("washing", build_washing, (), BAY_W, "any")
    add("shrine", build_shrine, (), 0.62, "any")


# ---------------------------------------------------------------- preview

def sheet_fixings(out_dir):
    """A two-storey wall with every fixing hung on it."""
    import os
    import preview
    clear_scene()
    O = dict
    rows = [
        [("window_2400_ground", O(shut="CC")), ("door_2400_ground", O()), ("plain_2400_ground", O()),
         ("archdoor_2400_ground", O())],
        [("window_2400_upper", O()), ("window_2400_upper", O(shut="OC")), ("plain_2400_upper", O()),
         ("balcony_2400_upper", O())],
    ]
    w, h = preview.wall(rows)
    preview.place("drainpipe", 0.14, 0.0, ["PipeGround"])
    preview.place("drainpipe", 0.14, GROUND_H, ["PipeUpperTop"])
    preview.place("gutter", w / 2, h + 0.06, ["Gutter"], y=-EAVE_OUT, sx=w + 0.6)
    preview.place("walllamp", 3.6, 2.75, ["Lamp"])
    preview.place("washing", 2.4, GROUND_H + 0.72, ["LineA"])
    preview.place("shrine", 6.0, 1.75, ["Shrine"])
    preview.place("pots", 2.55, 0.0, ["PotL"], y=-0.3)
    preview.place("pots", 4.75, 0.0, ["PotM"], y=-0.25)
    preview.place("pots", 5.15, 0.0, ["PotS"], y=-0.2)
    preview.place("pots", 7.05, 0.0, ["PotJar"], y=-0.32)
    preview.place("pots", 8.0, GROUND_H + 0.12, ["PotM"], y=-0.5)
    preview.place("pots", 8.9, GROUND_H + 0.12, ["PotS"], y=-0.55)
    cam = render_setup(res=(1800, 1000), samples=40)
    os.makedirs(out_dir, exist_ok=True)
    render_shot(cam, (w / 2 + 1.0, -13.0, 3.0), (w / 2, 0, 3.2), os.path.join(out_dir, "fixings.jpg"), 40)
    render_shot(cam, (3.0, -4.6, 1.9), (5.4, 0, 1.7), os.path.join(out_dir, "fixings-ground.jpg"), 40)
    render_shot(cam, (0.6, -5.0, 4.4), (2.3, 0, 4.6), os.path.join(out_dir, "fixings-washing.jpg"), 40)


SHEETS = {"fixings": sheet_fixings}
