"""Borgo prop kit, group E: the market pack (stalls, goods displays, extras).

Run:  python3 tools/kit/props/market.py [--render godot/screenshots/kit-market] [--only name,name]
Writes godot/kit/props/market/*.glb and godot/data/kit_market.json (its own manifest, so the
props manifest kit_props.json is not touched). Same conventions as the other prop groups:
metres, pivot bottom-centre, front faces -Y in Blender (+Z in Godot), material names are
recolourable slots, AO baked into the vertex colour "AO", variants are child nodes.

Displays (display_*) are made to sit on a table: pivot at their base, footprint about
0.95 x 0.70 m, so two fit side by side on stall_table or stall_canopy. Table-top heights are
in the manifest under "placing".
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402
from common import M, Part, Piece, Vector, bake_ao, node, instance  # noqa: E402
import resources as RES  # noqa: E402  (wicker baskets)
import street as STREET  # noqa: E402  (the handcart under the hawker's cart)

C.MANIFEST = os.path.join(C.GODOT, "data", "kit_market.json")

NEW_SLOTS = {
    "CanopyA": ((0.60, 0.16, 0.13), 0.95, {}, "canvas canopy, first stripe colour"),
    "CanopyB": ((0.90, 0.85, 0.72), 0.95, {}, "canvas canopy, second stripe colour"),
    "ProduceRed": ((0.74, 0.13, 0.08), 0.45, {}, "tomatoes, peppers"),
    "ProduceGreen": ((0.24, 0.42, 0.13), 0.6, {}, "courgettes, greens"),
    "ProduceYellow": ((0.88, 0.70, 0.10), 0.5, {}, "lemons, onions"),
    "ProducePurple": ((0.26, 0.10, 0.26), 0.4, {}, "aubergines, figs"),
    "ProduceOrange": ((0.90, 0.45, 0.08), 0.5, {}, "oranges, apricots"),
    "Bread": ((0.70, 0.47, 0.22), 0.85, {}, "loaves and focaccia"),
    "GlazeA": ((0.88, 0.84, 0.72), 0.3, {}, "glazed pottery, cream"),
    "GlazeB": ((0.14, 0.30, 0.55), 0.3, {}, "glazed pottery, blue"),
    "GlazeC": ((0.80, 0.58, 0.14), 0.3, {}, "glazed pottery, ochre"),
    "BottleGlass": ((0.07, 0.17, 0.09), 0.12, {}, "dark green wine bottles"),
    "Brass": ((0.72, 0.55, 0.22), 0.35, {"metallic": 0.8}, "scale pans"),
}
for _k, (_c, _r, _e, _n) in NEW_SLOTS.items():
    C.COLOURS.setdefault(_k, (_c, _r, _e))
    C.SLOT_NOTES.setdefault(_k, _n)

TABLE_H = 0.84          # top of stall_table and of the table in stall_canopy
SLAB_FRONT_H = 0.80     # fish slab: top at its front edge (it tilts up towards the back)


def prep():
    C.set_preview_colour("Wood", (0.46, 0.34, 0.23))


def sq(r):
    return [(-r, -r), (r, -r), (r, r), (-r, r)]


def mm(m, local):
    return local if m is None else m @ local


# ---------------------------------------------------------------- timber

def planks(p, x0, x1, y0, y1, z0, z1, n, rng, along="x", bevel=0.006, m=None):
    """A boarded surface: n planks side by side, each a slightly different shade."""
    for k in range(n):
        p.tone = rng.uniform(0.86, 1.08)
        if along == "x":      # planks run along x, laid side by side in y
            a = y0 + (y1 - y0) * k / n
            b = y0 + (y1 - y0) * (k + 1) / n
            p.box("Wood", (x0, a + 0.003, z0), (x1, b - 0.003, z1), bevel=bevel, m=m)
        else:
            a = x0 + (x1 - x0) * k / n
            b = x0 + (x1 - x0) * (k + 1) / n
            p.box("Wood", (a + 0.003, y0, z0), (b - 0.003, y1, z1), bevel=bevel, m=m)
    p.tone = 1.0


def trestle(p, x, depth, h, m=None):
    """A sawhorse: top rail along y at height h, four splayed legs, two stretchers."""
    p.tone = 0.95
    p.box("Wood", (x - 0.04, -depth / 2, h - 0.07), (x + 0.04, depth / 2, h), bevel=0.008, m=m)
    for sy in (-1, 1):
        yt = sy * (depth / 2 - 0.09)
        feet = []
        for sx in (-1, 1):
            top = Vector((x + sx * 0.012, yt, h - 0.06))
            foot = Vector((x + sx * 0.17, yt + sy * 0.05, 0.012))
            feet.append(foot)
            p.sweep("Wood", [top, foot], profile=sq(0.024), up=(0, 1, 0), m=m, smooth=False)
        za = 0.30
        a = feet[0].lerp(Vector((x - 0.012, yt, h - 0.06)), za / h)
        b = feet[1].lerp(Vector((x + 0.012, yt, h - 0.06)), za / h)
        p.sweep("Wood", [a, b], profile=sq(0.016), up=(0, 0, 1), m=m, smooth=False)
    p.box("Wood", (x - 0.02, -depth / 2 + 0.09, 0.27), (x + 0.02, depth / 2 - 0.09, 0.33), bevel=0.005, m=m)
    p.tone = 1.0


def table_into(p, w, d, rng, h=TABLE_H, n=4):
    for s in (-1, 1):
        trestle(p, s * (w / 2 - 0.32), d - 0.06, h - 0.04)
    planks(p, -w / 2, w / 2, -d / 2, d / 2, h - 0.04, h, n, rng)


# ---------------------------------------------------------------- canvas

def cloth_sheet(p, zfn, x0, x1, y0, y1, stripe, nu_per=2, nv=8, thick=0.006):
    """Striped canvas between x0..x1 and y0 (back) .. y1 (front). zfn(u, v) -> height.
    Both faces are made (the underside sits a few mm lower) so it is never see-through."""
    n = max(1, round((x1 - x0) / stripe))
    for k in range(n):
        slot = "CanopyA" if k % 2 == 0 else "CanopyB"
        rows_top, rows_bot = [], []
        for i in range(nu_per + 1):
            u = (k + i / nu_per) / n
            x = x0 + (x1 - x0) * u
            rt, rb = [], []
            for j in range(nv + 1):
                v = j / nv
                y = y0 + (y1 - y0) * v
                z = zfn(u, v)
                rt.append((x, y, z))
                rb.append((x, y, z - thick))
            rows_top.append(rt)
            rows_bot.append(rb)
        up = (y1 < y0)            # rows run +x; v runs towards -y when the front is at -y
        p.grid(slot, rows_top, smooth=True, flip=up)
        p.grid(slot, rows_bot, smooth=True, flip=not up)
    return n


def valance(p, x0, x1, y, zfn_top, stripe, drop=0.11, scallop=0.07, face=-1, thick=0.005, seg=6):
    """Scalloped flap hanging from a straight edge at y. face: -1 looks towards -y."""
    n = max(1, round((x1 - x0) / stripe))
    for k in range(n):
        slot = "CanopyA" if k % 2 == 0 else "CanopyB"
        for side in (0, 1):
            yy = y + (0 if side == 0 else -face * thick)
            top, bot = [], []
            for i in range(seg + 1):
                t = i / seg
                u = (k + t) / n
                x = x0 + (x1 - x0) * u
                zt = zfn_top(u)
                top.append((x, yy, zt))
                bot.append((x, yy, zt - drop - scallop * math.sin(math.pi * t)))
            outward = (side == 0)
            # rows[0] = top, rows[1] = bottom, along +x
            front_is_minus_y = face < 0
            flip = (outward != front_is_minus_y)
            p.grid(slot, [top, bot], smooth=False, flip=flip)


# ---------------------------------------------------------------- stalls

def stall_table():
    prep()
    rng = random.Random(11)
    w, d = 2.0, 0.8
    p = Part("Table")
    table_into(p, w, d, rng)
    tab = p.finish(name="Plain_table")
    bake_ao(tab, dist=0.3, rays=12)
    plain = node("Plain")
    tab.parent = plain
    cl = node("Cloth")
    instance(tab, "Cloth_table", cl)
    q = Part("Cover")
    # a cloth thrown over the table: top sheet and four hanging sides with a wavy hem
    ov, hang = 0.035, 0.34
    X0, X1, Y0, Y1 = -w / 2 - ov, w / 2 + ov, -d / 2 - ov, d / 2 + ov
    zt = TABLE_H + 0.006
    nx, ny = 24, 10
    rows = [[(X0 + (X1 - X0) * i / nx, Y0 + (Y1 - Y0) * j / ny,
              zt + 0.003 * math.sin(i * 1.7) * math.sin(j * 2.1)) for j in range(ny + 1)] for i in range(nx + 1)]
    q.grid("Cloth", rows, smooth=True, flip=False)

    def side(pts, nrm):
        top, bot, top2, bot2 = [], [], [], []
        L = len(pts) - 1
        for i, (x, y) in enumerate(pts):
            ph = i / L * math.pi * 7 + nrm[0] * 2 + nrm[1]
            bulge = 0.022 + 0.018 * math.sin(ph)
            hem = hang + 0.03 * math.sin(ph * 0.6 + 1.0)
            top.append((x, y, zt))
            bot.append((x + nrm[0] * bulge, y + nrm[1] * bulge, zt - hem))
            top2.append((x - nrm[0] * 0.004, y - nrm[1] * 0.004, zt))
            bot2.append((x + nrm[0] * (bulge - 0.004), y + nrm[1] * (bulge - 0.004), zt - hem))
        mid = [tuple(a[k] * 0.5 + b[k] * 0.5 + (nrm[k] * 0.012 if k < 2 else 0) for k in range(3)) for a, b in zip(top, bot)]
        q.grid("Cloth", [top, mid, bot], smooth=True, flip=False)

    side([(X0 + (X1 - X0) * i / 24, Y0) for i in range(25)], (0, -1))
    side([(X1 - (X1 - X0) * i / 24, Y1) for i in range(25)], (0, 1))
    side([(X1, Y0 + (Y1 - Y0) * i / 10) for i in range(11)], (1, 0))
    side([(X0, Y1 - (Y1 - Y0) * i / 10) for i in range(11)], (-1, 0))
    co = q.finish(parent=cl, name="Cloth_cover")
    bake_ao(co, dist=0.25, rays=12)
    return [plain, cl]


def canopy_frame(p, hw, y_back, y_front, zb, zf, post=0.03):
    """Four posts and the rails the canvas is tied to."""
    p.tone = 0.92
    for sx in (-1, 1):
        p.box("Wood", (sx * hw - post, y_back - post, 0), (sx * hw + post, y_back + post, zb), bevel=0.006)
        p.box("Wood", (sx * hw - post, y_front - post, 0), (sx * hw + post, y_front + post, zf), bevel=0.006)
        p.sweep("Wood", [(sx * hw, y_back, zb - 0.03), (sx * hw, y_front, zf - 0.03)], profile=sq(0.022),
                up=(0, 0, 1), smooth=False)
        # low side rail ties the posts together
        p.box("Wood", (sx * hw - 0.018, y_front, 0.52), (sx * hw + 0.018, y_back, 0.57), bevel=0.004)
    p.box("Wood", (-hw - 0.06, y_back - 0.022, zb - 0.055), (hw + 0.06, y_back + 0.022, zb - 0.01), bevel=0.005)
    p.box("Wood", (-hw - 0.06, y_front - 0.022, zf - 0.055), (hw + 0.06, y_front + 0.022, zf - 0.01), bevel=0.005)
    p.tone = 1.0


def stall_canopy():
    prep()
    rng = random.Random(4)
    w, d = 2.4, 0.9
    p = Part("Stall")
    table_into(p, w, d, rng, n=5)
    hw, yb, yf, zb, zf = 1.28, 0.50, -0.50, 2.46, 2.12
    canopy_frame(p, hw, yb, yf, zb, zf)
    frame = p.finish(name="Stall_frame")
    q = Part("Canvas")
    over_b, over_f, over_x = 0.10, 0.34, 0.10
    Y0, Y1 = yb + over_b, yf - over_f
    slope = (zb - zf) / (yb - yf)

    def zc(u, v):
        y = Y0 + (Y1 - Y0) * v
        base = zf + (y - yf) * slope + 0.012
        return base - 0.045 * math.sin(math.pi * u) * math.sin(math.pi * min(1.0, v * 1.15))

    cloth_sheet(q, zc, -hw - over_x, hw + over_x, Y0, Y1, stripe=0.31)
    valance(q, -hw - over_x, hw + over_x, Y1, lambda u: zc(u, 1.0), stripe=0.31)
    canvas = q.finish(name="Stall_canvas")
    bake_ao(frame, others=[canvas], dist=0.35, rays=12)
    bake_ao(canvas, others=[frame], dist=0.3, rays=10, floor=0.55)
    root = node("Stall")
    frame.parent = root
    canvas.parent = root
    return [root]


def umbrella():
    prep()
    p = Part("UmbrellaFrame")
    rng = random.Random(2)
    p.rbox("Stone", (0.5, 0.5, 0.2), rng, bevel=0.03, jitter=0.008, cuts=1)
    za, zr, R = 2.62, 2.18, 1.45
    p.cyl("Wood", 0.028, za + 0.06, 10)
    p.sphere("Wood", 0.045, m=M((0, 0, za + 0.08)))
    p.cyl("Iron", 0.04, 0.06, 10, m=M((0, 0, 0.2)))

    def rib(t):
        return zr + (za - zr) * (1 - t) ** 1.0 - 0.05 * math.sin(math.pi * t)

    for k in range(8):
        a = 2 * math.pi * k / 8
        ca, sa = math.cos(a), math.sin(a)
        p.sweep("Wood", [(R * t * ca, R * t * sa, rib(t) - 0.016) for t in (0.03, 0.25, 0.5, 0.75, 1.0)],
                profile=sq(0.011), up=(0, 0, 1), smooth=False)
        p.sweep("Wood", [(0.03 * ca, 0.03 * sa, za - 0.62), (R * 0.5 * ca, R * 0.5 * sa, rib(0.5) - 0.025)],
                profile=sq(0.009), up=(0, 0, 1), smooth=False)
    p.cyl("Wood", 0.045, 0.07, 10, m=M((0, 0, za - 0.66)))
    frame = p.finish(name="Umbrella_frame")
    q = Part("UmbrellaCanvas")
    ns, nt = 4, 6
    for k in range(8):
        slot = "CanopyA" if k % 2 == 0 else "CanopyB"
        a0, a1 = 2 * math.pi * k / 8, 2 * math.pi * (k + 1) / 8
        p0 = Vector((math.cos(a0), math.sin(a0), 0))
        p1 = Vector((math.cos(a1), math.sin(a1), 0))
        top, bot = [], []
        for i in range(ns + 1):
            s = i / ns
            rt, rb = [], []
            for j in range(nt + 1):
                t = 0.03 + 0.97 * j / nt
                xy = p0.lerp(p1, s) * (R * t)          # straight panel edge between ribs
                z = rib(t) - 0.035 * math.sin(math.pi * s) * t
                rt.append((xy.x, xy.y, z))
                rb.append((xy.x, xy.y, z - 0.006))
            top.append(rt)
            bot.append(rb)
        q.grid(slot, top, smooth=True, flip=True)
        q.grid(slot, bot, smooth=True, flip=False)
        # hanging flap along the rim of this panel
        for side in (0, 1):
            tp, bt = [], []
            for i in range(7):
                s = i / 6
                xy = p0.lerp(p1, s) * (R * (1.0 - 0.003 * side))
                z = rib(1.0) - 0.035 * math.sin(math.pi * s)
                tp.append((xy.x, xy.y, z))
                bt.append((xy.x, xy.y, z - 0.09 - 0.05 * math.sin(math.pi * s)))
            q.grid(slot, [tp, bt], smooth=False, flip=(side == 1))
    canvas = q.finish(name="Umbrella_canvas")
    bake_ao(frame, others=[canvas], dist=0.3, rays=10)
    bake_ao(canvas, others=[frame], dist=0.3, rays=10, floor=0.55)
    root = node("Umbrella")
    frame.parent = root
    canvas.parent = root
    return [root]


# ---------------------------------------------------------------- goods helpers

def fill_variants(base_fn, goods_fn, levels=3, ao_dist=0.15):
    """Fill0..FillN nodes sharing one base mesh (linked copies), each with its own goods."""
    base = None
    if base_fn is not None:
        bp = Part("Base")
        base_fn(bp)
        base = bp.finish(name="Fill0_base")
        bake_ao(base, dist=0.2, rays=12)
    roots = []
    for L in range(levels):
        nd = node(f"Fill{L}")
        if base is not None:
            if L == 0:
                base.parent = nd
            else:
                instance(base, f"Fill{L}_base", nd)
        q = Part("Goods")
        goods_fn(q, L)
        ob = q.finish(parent=nd, name=f"Fill{L}_goods")
        bake_ao(ob, others=[base] if base is not None else (), dist=ao_dist, rays=12)
        roots.append(nd)
    return roots


def tray(p, m=None, w=0.44, d=0.32, h=0.085, t=0.012):
    p.tone = 0.97
    p.box("Wood", (-w / 2, -d / 2, 0), (w / 2, d / 2, t), m=m)
    for s in (-1, 1):
        p.box("Wood", (-w / 2, s * (d / 2 - t / 2) - t / 2, t), (w / 2, s * (d / 2 - t / 2) + t / 2, h), bevel=0.003, m=m)
        p.box("Wood", (s * (w / 2 - t / 2) - t / 2, -d / 2 + t, t), (s * (w / 2 - t / 2) + t / 2, d / 2 - t, h), bevel=0.003, m=m)
    p.tone = 1.0


def tray_heap(p, slot, m, rng, item, n, dome, w=0.44, d=0.32, z0=0.03, t=0.014):
    """Goods in a tray: a low mound (so no bare wood shows when full) with items on it."""
    iw, idp = w / 2 - t, d / 2 - t

    def zf(x, y):
        return z0 + dome * (1 - (x / iw) ** 2) * (1 - (y / idp) ** 2)

    if dome > 0.012:
        nu, nv = 8, 6
        rows = [[(-iw + 2 * iw * i / nu, -idp + 2 * idp * j / nv,
                  zf(-iw + 2 * iw * i / nu, -idp + 2 * idp * j / nv)
                  + 0.006 * C.noise.noise(Vector((i * 1.3, j * 1.7, dome * 40)))) for j in range(nv + 1)] for i in range(nu + 1)]
        p.grid(slot, rows, m=m, smooth=True, flip=False)
    for k in range(n):
        x = rng.uniform(-iw * 0.82, iw * 0.82)
        y = rng.uniform(-idp * 0.8, idp * 0.8)
        z = (zf(x, y) if dome > 0.012 else 0.012)
        item(p, mm(m, M((x, y, z), (rng.uniform(-25, 25), rng.uniform(-25, 25), rng.uniform(0, 360)))))


def round_heap(p, slot, rr, z0, dome, m, rng, item, n):
    """Like resources.fruit_heap, for any slot: domed fill plus individual items on top."""
    if dome > 0.01:
        rows = []
        segs, rings = 18, 4
        for i in range(segs):
            a = 2 * math.pi * i / segs
            row = []
            for j in range(rings + 1):
                t = 1 - j / rings
                r = rr * t
                z = z0 + dome * (1 - t * t)
                row.append((r * math.cos(a), r * math.sin(a), z))
            rows.append(row)
        p.grid(slot, rows, m=m, close_u=True, flip=False)
    for k in range(n):
        r = rr * 0.86 * math.sqrt(rng.random())
        a = rng.uniform(0, 2 * math.pi)
        t = r / rr
        z = z0 + max(dome, 0.0) * (1 - t * t)
        item(p, mm(m, M((r * math.cos(a), r * math.sin(a), z), (rng.uniform(0, 60), rng.uniform(0, 60), rng.uniform(0, 360)))))


def ball(slot, r, squash=1.0):
    def f(p, m):
        p.sphere(slot, (r, r, r * squash), segs=7, rings=5, m=mm(m, M((0, 0, r * squash * 0.8))))
    return f


def long_veg(slot, length, r, bend=0.0):
    def f(p, m):
        pts = [(-length / 2 + length * i / 5, bend * math.sin(math.pi * i / 5), r) for i in range(6)]
        p.sweep(slot, pts, radius=lambda t: r * (0.55 + 0.6 * math.sin(math.pi * min(1.0, 0.15 + t * 0.8))), segs=6, m=m)
    return f


def lemon(p, m):
    p.sphere("ProduceYellow", (0.03, 0.03, 0.04), segs=7, rings=5, m=mm(m, M((0, 0, 0.028), (90, 0, 0))),
             deform=lambda d: 1.0 + 0.22 * abs(d.z) ** 6)


# ---------------------------------------------------------------- displays

def display_vegetables():
    prep()
    # four trays, the back pair propped up on a batten so the goods face the customer
    spots = [(-0.235, -0.18, 0.0, 0.0), (0.235, -0.18, 0.0, 0.0), (-0.235, 0.17, 0.045, 14.0), (0.235, 0.17, 0.045, 14.0)]

    def tm(k):
        x, y, z, tilt = spots[k]
        return M((x, y, z), (tilt, 0, 0))

    def base(p):
        p.box("Wood", (-0.46, 0.27, 0.0), (0.46, 0.32, 0.085), bevel=0.005)
        for k in range(4):
            tray(p, tm(k))

    goods = [("ProduceRed", ball("ProduceRed", 0.034, 0.85), (5, 14, 22)),
             ("ProduceGreen", long_veg("ProduceGreen", 0.19, 0.021, 0.012), (3, 9, 14)),
             ("ProducePurple", long_veg("ProducePurple", 0.17, 0.032, 0.02), (2, 7, 11)),
             ("ProduceYellow", ball("ProduceYellow", 0.037, 0.8), (4, 12, 19))]

    def fill(p, L):
        rng = random.Random(20 + L)
        for k, (slot, item, counts) in enumerate(goods):
            tray_heap(p, slot, tm(k), rng, item, counts[L], dome=(0.0, 0.03, 0.06)[L])

    return fill_variants(base, fill)


def display_fruit():
    prep()
    spots = [(-0.30, -0.12, 0.20, 0.26, 0.19), (0.02, 0.14, 0.21, 0.28, 0.22), (0.31, -0.13, 0.19, 0.25, 0.18)]

    def base(p):
        for (x, y, r0, r1, h) in spots:
            RES.wicker_basket(p, r0 * 0.8, r1 * 0.8, h, m=M((x, y, 0)), segs=28)

    items = [("ProduceYellow", lemon, (4, 10, 16)),
             ("ProduceOrange", ball("ProduceOrange", 0.036), (4, 10, 16)),
             ("ProducePurple", ball("ProducePurple", 0.026, 1.15), (5, 14, 22))]

    def fill(p, L):
        rng = random.Random(30 + L)
        for (x, y, r0, r1, h), (slot, item, counts) in zip(spots, items):
            frac = (0.12, 0.55, 0.9)[L]
            rr = (r0 + (r1 - r0) * frac) * 0.8 - 0.02
            round_heap(p, slot, rr, h * frac - 0.02, (0.0, 0.03, 0.05)[L], M((x, y, 0)), rng, item, counts[L])
        if L == 2:   # a few lemons with leaves on the table in front
            for (x, y) in ((-0.06, -0.24), (0.03, -0.27), (0.10, -0.22)):
                lemon(p, M((x, y, 0), (0, 0, rng.uniform(0, 360))))
            for (x, y, a) in ((-0.02, -0.25, 30), (0.08, -0.25, 160)):
                leaf = [(0, 0, 0.004), (0.03, 0.013, 0.008), (0.075, 0.0, 0.004), (0.03, -0.013, 0.008)]
                p.add("Plant", leaf, [(3, 2, 1, 0)], M((x, y, 0.0), (0, 0, a)))

    return fill_variants(base, fill)


def loaf(p, m, rng, r=0.115):
    off = Vector((rng.uniform(-9, 9), rng.uniform(-9, 9), rng.uniform(-9, 9)))
    p.tone = rng.uniform(0.82, 1.08)
    p.sphere("Bread", (r, r, r * 0.52), segs=12, rings=7, m=mm(m, M((0, 0, r * 0.47))),
             deform=lambda d: 1.0 + 0.05 * C.noise.noise(d * 2.2 + off) - (0.10 if d.z < -0.2 else 0.0))
    p.tone = 1.0


def long_loaf(p, m, rng, length=0.36, r=0.05):
    p.tone = rng.uniform(0.82, 1.08)
    pts = [(-length / 2 + length * i / 7, 0, r * 0.8) for i in range(8)]
    p.sweep("Bread", pts, radius=lambda t: r * (0.35 + 0.75 * math.sin(math.pi * min(1.0, 0.1 + t * 0.85)) ** 0.6), segs=8, m=m)
    p.tone = 1.0


def focaccia(p, m, rng):
    p.tone = rng.uniform(0.88, 1.1)
    p.cbox("Bread", (0.40, 0.27, 0.028), bevel=0.012, m=m, segments=2)
    p.tone = 1.0


def display_bread():
    prep()

    def base(p):
        rng = random.Random(5)
        planks(p, -0.46, 0.46, -0.33, 0.33, 0.0, 0.022, 3, rng)
        for x in (-0.3, 0.3):
            p.box("Wood", (x - 0.03, -0.31, 0.022), (x + 0.03, 0.31, 0.0225), bevel=0.0)
        RES.wicker_basket(p, 0.13, 0.18, 0.13, m=M((0.28, 0.14, 0.022)), segs=28)

    def fill(p, L):
        rng = random.Random(40 + L)
        z = 0.022
        rounds = [(-0.30, -0.17), (-0.06, -0.19), (-0.29, 0.10), (-0.05, 0.08), (-0.18, -0.05), (-0.17, 0.2)]
        for i, (x, y) in enumerate(rounds[: (2, 4, 5)[L]]):
            loaf(p, M((x, y, z), (0, 0, rng.uniform(0, 360))), rng)
        if L == 2:   # one more round loaf resting on the others
            loaf(p, M((-0.17, -0.02, z + 0.085), (6, -5, 20)), rng, r=0.105)
        for i in range((0, 1, 3)[L]):
            long_loaf(p, M((0.24 + 0.03 * (i % 2), -0.25 + 0.075 * i, z + (0.0 if i < 2 else 0.07)), (0, 0, 8 - 9 * i)), rng)
        round_heap(p, "Bread", 0.15, z + (0.03, 0.07, 0.10)[L], (0.0, 0.02, 0.035)[L], M((0.28, 0.14, 0)), rng,
                   lambda pp, m: loaf(pp, m, rng, r=0.045), (2, 6, 10)[L])

    return fill_variants(base, fill)


def display_focaccia():
    prep()

    def base(p):
        rng = random.Random(6)
        planks(p, -0.46, 0.46, -0.33, 0.33, 0.0, 0.022, 3, rng)

    def fill(p, L):
        rng = random.Random(45 + L)
        z = 0.022
        stacks = [(-0.23, -0.15, (1, 2, 4)), (0.22, -0.16, (0, 2, 3)), (-0.22, 0.16, (0, 1, 3)), (0.23, 0.15, (1, 1, 2))]
        for (x, y, cnt) in stacks:
            for i in range(cnt[L]):
                focaccia(p, M((x + rng.uniform(-0.012, 0.012), y + rng.uniform(-0.01, 0.01), z + 0.029 * i),
                              (0, 0, rng.uniform(-6, 6))), rng)

    return fill_variants(base, fill)


def pot_lathe(p, slot, prof, m, segs=14):
    """prof runs up the outside, over the lip and down the inside; the last point is the
    inside floor, closed with a disc."""
    p.lathe(slot, prof, segs, m=m)
    r, z = prof[-1]
    p.add(slot, [(r * math.cos(2 * math.pi * i / segs), r * math.sin(2 * math.pi * i / segs), z) for i in range(segs)],
          [tuple(range(segs))], m, False)
    r, z = prof[0]
    p.add(slot, [(r * math.cos(2 * math.pi * i / segs), r * math.sin(2 * math.pi * i / segs), z) for i in range(segs)],
          [tuple(reversed(range(segs)))], m, False)


JUG = [(0.05, 0), (0.078, 0.02), (0.098, 0.10), (0.088, 0.17), (0.052, 0.215), (0.046, 0.24), (0.06, 0.268),
       (0.052, 0.266), (0.04, 0.24), (0.04, 0.2)]
BOWL = [(0.035, 0), (0.05, 0.008), (0.10, 0.05), (0.118, 0.078), (0.110, 0.077), (0.09, 0.046), (0.045, 0.016)]
PLATE = [(0.06, 0), (0.11, 0.014), (0.118, 0.022), (0.105, 0.022), (0.06, 0.011)]
JAR = [(0.07, 0), (0.10, 0.03), (0.15, 0.16), (0.15, 0.24), (0.11, 0.33), (0.075, 0.37), (0.088, 0.40),
       (0.078, 0.398), (0.065, 0.37), (0.065, 0.33)]
FLOWERPOT = [(0.065, 0), (0.098, 0.15), (0.108, 0.15), (0.108, 0.18), (0.097, 0.18), (0.066, 0.02)]


def jug(p, slot, m):
    pot_lathe(p, slot, JUG, m)
    path = [(0.05 + 0.075 * math.sin(math.pi * k / 8) + 0.04 * (1 - k / 8), 0, 0.235 - 0.13 * k / 8) for k in range(9)]
    p.sweep(slot, path, radius=0.011, segs=5, m=m)


def display_pottery():
    prep()
    order = [  # (kind, slot, x, y, count per fill level)
        ("jar", "Terracotta", -0.30, 0.16, (1, 1, 1)),
        ("jug", "GlazeA", -0.05, 0.19, (0, 1, 1)),
        ("jug", "GlazeB", 0.14, 0.17, (1, 1, 1)),
        ("jug", "GlazeC", 0.33, 0.20, (0, 0, 1)),
        ("pots", "Terracotta", 0.33, -0.02, (0, 2, 4)),
        ("bowls", "GlazeA", -0.33, -0.13, (1, 3, 5)),
        ("bowls", "GlazeB", -0.08, -0.16, (0, 2, 4)),
        ("plates", "GlazeC", 0.15, -0.18, (2, 4, 7)),
        ("pots", "GlazeB", 0.36, -0.22, (0, 0, 2)),
        ("bowl1", "GlazeC", -0.10, 0.0, (0, 1, 1)),
    ]

    def fill(p, L):
        rng = random.Random(50)
        for (kind, slot, x, y, cnt) in order:
            n = cnt[L]
            rot = rng.uniform(0, 360)
            if n == 0:
                continue
            if kind == "jar":
                pot_lathe(p, slot, JAR, M((x, y, 0)), segs=16)
            elif kind == "jug":
                jug(p, slot, M((x, y, 0), (0, 0, rot)))
            elif kind == "pots":
                for i in range(n):
                    pot_lathe(p, slot, FLOWERPOT, M((x, y, i * 0.05), (0, 0, rot)), segs=12)
            elif kind in ("bowls", "bowl1"):
                for i in range(n):
                    pot_lathe(p, slot, BOWL, M((x + rng.uniform(-0.004, 0.004), y, i * 0.028)), segs=14)
            elif kind == "plates":
                for i in range(n):
                    pot_lathe(p, slot, PLATE, M((x + rng.uniform(-0.004, 0.004), y, i * 0.012)), segs=14)

    return fill_variants(None, fill, ao_dist=0.2)


BOTTLE = [(0.034, 0), (0.038, 0.012), (0.038, 0.17), (0.017, 0.235), (0.014, 0.288), (0.018, 0.293), (0.018, 0.30)]


def bottle(p, m):
    p.lathe("BottleGlass", BOTTLE, 9, m=m, cap_bottom=True, cap_top=True)
    p.cyl("Cork", 0.011, 0.016, 6, m=mm(m, M((0, 0, 0.30))))


def demijohn(p, m):
    body = [(0.10, 0.0), (0.16, 0.05), (0.19, 0.17), (0.17, 0.30), (0.10, 0.37), (0.075, 0.385)]
    p.lathe("Wicker", body, 24, m=m, cap_bottom=True,
            rfn=lambda i, j, a, r: r + 0.004 * math.cos(i * math.pi / 2 + (j % 2) * math.pi))
    p.lathe("BottleGlass", [(0.078, 0.38), (0.045, 0.43), (0.036, 0.50), (0.046, 0.512), (0.046, 0.52)], 10, m=m, cap_top=True)
    p.cyl("Cork", 0.03, 0.03, 8, m=mm(m, M((0, 0, 0.52))))
    for s in (-1, 1):
        path = [(s * (0.165 + 0.05 * math.sin(math.pi * k / 6)), 0.0, 0.27 + 0.09 * k / 6) for k in range(7)]
        p.sweep("Wicker", path, radius=0.009, segs=5, m=m)


def display_wine_oil():
    prep()

    def fill(p, L):
        rng = random.Random(60)
        demijohn(p, M((-0.28, 0.14, 0)))
        if L >= 1:
            demijohn(p, M((-0.30, -0.20, 0), (0, 0, 40), 0.72))
            pot_lathe(p, "Terracotta", JAR, M((0.33, 0.16, 0), (0, 0, 0), 0.9), segs=16)
        rows = (1, 2, 3)[L]
        for r in range(rows):
            for c in range((3, 4, 5)[L]):
                bottle(p, M((-0.06 + c * 0.085 + rng.uniform(-0.006, 0.006), 0.20 - r * 0.09, 0), (0, 0, rng.uniform(0, 360))))
        if L == 2:   # small oil cruets in front
            for c in range(4):
                pot_lathe(p, "GlazeA", JUG, M((0.0 + c * 0.11, -0.22, 0), (0, 0, 0), 0.5), segs=10)

    return fill_variants(None, fill, ao_dist=0.2)


# ---------------------------------------------------------------- fish slab

def stall_fish():
    prep()
    tilt = 7.0
    w, d = 1.7, 0.78
    zc = SLAB_FRONT_H + math.sin(math.radians(tilt)) * d / 2      # slab top at its centre line
    sm = M((0, 0, zc), (tilt, 0, 0))

    def base(p):
        rng = random.Random(8)
        # a stout timber stand: four legs, rails, a low shelf for crates
        for sx in (-1, 1):
            for sy in (-1, 1):
                top = zc + sy * math.sin(math.radians(tilt)) * (d / 2 - 0.08) - 0.05
                p.box("Wood", (sx * (w / 2 - 0.1) - 0.04, sy * (d / 2 - 0.08) - 0.04, 0),
                      (sx * (w / 2 - 0.1) + 0.04, sy * (d / 2 - 0.08) + 0.04, top), bevel=0.008)
            p.box("Wood", (sx * (w / 2 - 0.1) - 0.025, -d / 2 + 0.08, 0.2), (sx * (w / 2 - 0.1) + 0.025, d / 2 - 0.08, 0.26), bevel=0.005)
        planks(p, -w / 2 + 0.1, w / 2 - 0.1, -d / 2 + 0.07, d / 2 - 0.07, 0.26, 0.285, 4, rng)
        # the marble slab, tilted towards the customer so it drains, with a timber lip
        p.box("Marble", (-w / 2, -d / 2, -0.05), (w / 2, d / 2, 0.0), bevel=0.008, m=sm)
        p.box("Wood", (-w / 2, -d / 2 - 0.03, -0.05), (w / 2, -d / 2, 0.035), bevel=0.006, m=sm)
        for sx in (-1, 1):
            p.box("Wood", (sx * w / 2 - (0.03 if sx < 0 else 0), -d / 2 - 0.03, -0.05),
                  (sx * w / 2 + (0.03 if sx > 0 else 0), d / 2, 0.035), bevel=0.006, m=sm)
        C.fish_crate_into(p, M((-0.38, 0.0, 0.285), (0, 0, 4)), rng)
        C.fish_crate_into(p, M((0.36, 0.02, 0.285), (0, 0, -3)), rng)
        C.fish_crate_into(p, M((0.37, 0.02, 0.285 + 0.162), (0, 0, 2)), rng)

    def fill(p, L):
        rng = random.Random(70 + L)
        # fish laid in rows, heads all one way within a row, each overlapping the next a little
        cols, rws = (2, 4, 5)[L], (2, 4, 6)[L]
        for r in range(rws):
            for c in range(cols):
                if L == 0 and (r + c) % 2 == 1:
                    continue
                Lf = rng.uniform(0.24, 0.31)
                x = -w / 2 + 0.24 + (w - 0.48) * (c + 0.25 * (r % 2)) / max(cols - 0.5, 1) + rng.uniform(-0.02, 0.02)
                y = -d / 2 + 0.11 + r * 0.105 + rng.uniform(-0.01, 0.01)
                rot = (0 if r % 2 == 0 else 180) + rng.uniform(-9, 9)
                C.fish_into(p, mm(sm, M((x, y, 0.001 + 0.002 * c), (0, 0, rot))), Lf, rng, plump=rng.uniform(0.9, 1.25))
        if L >= 1:   # a few leaves for colour along the back edge
            for k in range(3 + L):
                x = -w / 2 + 0.2 + (w - 0.4) * (k + rng.uniform(0.2, 0.8)) / (3 + L)
                leaf = [(0, 0, 0.004), (0.035, 0.016, 0.008), (0.09, 0.0, 0.004), (0.035, -0.016, 0.008)]
                p.add("Plant", leaf, [(3, 2, 1, 0)], mm(sm, M((x, d / 2 - 0.05, 0.0), (0, 0, rng.uniform(0, 360)))))

    return fill_variants(base, fill, ao_dist=0.12)


# ---------------------------------------------------------------- extras

def scales():
    prep()
    p = Part("Scales")
    p.cbox("Wood", (0.32, 0.15, 0.03), bevel=0.006)
    p.cyl("Iron", 0.011, 0.5, 8, m=M((0, 0, 0.03)))
    p.sphere("Iron", 0.02, m=M((0, 0, 0.545)))
    lean = 6.0
    bm_ = M((0, 0, 0.5), (0, lean, 0))
    p.box("Iron", (-0.23, -0.006, -0.012), (0.23, 0.006, 0.012), bevel=0.003, m=bm_)
    for s in (-1, 1):
        end = bm_ @ Vector((s * 0.22, 0, -0.012))
        pan_z = end.z - 0.26
        pm = M((end.x, 0, pan_z))
        prof = [(0.0, 0.0), (0.05, 0.004), (0.085, 0.03), (0.08, 0.031), (0.048, 0.009), (0.0, 0.006)]
        p.lathe("Brass", prof, 14, m=pm)
        for k in range(3):
            a = 2 * math.pi * k / 3 + 0.5
            p.sweep("Iron", [end, Vector((end.x + 0.083 * math.cos(a), 0.083 * math.sin(a), pan_z + 0.03))],
                    radius=0.0028, segs=3, smooth=False)
    for i, r in enumerate((0.022, 0.018, 0.014, 0.011)):
        p.cyl("Iron", r, r * 1.5, 8, m=M((-0.11 + i * 0.047, -0.045, 0.03)))
        p.sphere("Iron", r * 0.4, m=M((-0.11 + i * 0.047, -0.045, 0.03 + r * 1.7)), segs=5, rings=3)
    ob = p.finish()
    bake_ao(ob, dist=0.12, rays=12)
    return [ob]


def basket_stack():
    prep()
    p = Part("BasketStack")
    for i in range(3):
        RES.wicker_basket(p, 0.19, 0.27, 0.22, m=M((0, 0, i * 0.075), (0, 0, i * 37)), segs=28)
    RES.wicker_basket(p, 0.16, 0.22, 0.2, m=M((0.44, -0.05, 0.255), (0, 96, 20)), segs=28)
    ob = p.finish()
    bake_ao(ob, dist=0.2, rays=12)
    return [ob]


def hawker_cart():
    prep()
    parts = STREET.handcart()
    cart = None
    for r in parts:
        for o in list(C._descendants(r)):
            if o.name == "Empty_cart":
                cart = o
    for r in parts:
        for o in list(C._descendants(r)):
            if o is not cart:
                C.bpy.data.objects.remove(o, do_unlink=True)
    # (no prep() here: keep the handcart's own Wood preview colour, so there is one Wood slot)
    root = node("Cart")
    cart.parent = root
    cart.name = "Cart_body"
    z0 = 0.48 + 0.06 + 0.095          # top of the cart bed (see street.handcart)
    q = Part("CartCanopy")
    # a light canopy lashed to four poles at the corners of the bed
    hw, yb, yf, zb, zf = 0.37, 0.50, -0.66, 2.02, 1.86
    q.tone = 0.92
    for sx in (-1, 1):
        q.cyl("Wood", 0.017, zb - z0, 7, m=M((sx * hw, yb, z0)))
        q.cyl("Wood", 0.017, zf - z0, 7, m=M((sx * hw, yf, z0)))
        q.sweep("Wood", [(sx * hw, yb, zb - 0.02), (sx * hw, yf, zf - 0.02)], radius=0.013, segs=6)
    for (y, z) in ((yb, zb), (yf, zf)):
        q.sweep("Wood", [(-hw - 0.05, y, z - 0.02), (hw + 0.05, y, z - 0.02)], radius=0.013, segs=6)
    q.tone = 1.0
    slope = (zb - zf) / (yb - yf)
    Y0, Y1 = yb + 0.08, yf - 0.14

    def zc(u, v):
        y = Y0 + (Y1 - Y0) * v
        return zf + (y - yf) * slope + 0.004 - 0.03 * math.sin(math.pi * u) * math.sin(math.pi * v)

    cloth_sheet(q, zc, -hw - 0.13, hw + 0.13, Y0, Y1, stripe=0.25, nv=6)
    valance(q, -hw - 0.13, hw + 0.13, Y1, lambda u: zc(u, 1.0), stripe=0.25, drop=0.07, scallop=0.05)
    can = q.finish(parent=root, name="Cart_canopy")
    g = Part("CartGoods")
    rng = random.Random(90)
    tray(g, M((0, -0.47, z0), (10, 0, 0)), w=0.62, d=0.36)
    tray_heap(g, "ProduceRed", M((0, -0.47, z0), (10, 0, 0)), rng, ball("ProduceRed", 0.034, 0.85), 26, 0.05, w=0.62, d=0.36)
    tray(g, M((0, -0.07, z0 + 0.03), (12, 0, 0)), w=0.62, d=0.36)
    tray_heap(g, "ProduceGreen", M((0, -0.07, z0 + 0.03), (12, 0, 0)), rng, long_veg("ProduceGreen", 0.19, 0.021, 0.012), 16, 0.05, w=0.62, d=0.36)
    RES.wicker_basket(g, 0.15, 0.2, 0.19, m=M((-0.16, 0.33, z0)), segs=24)
    round_heap(g, "ProduceYellow", 0.17, z0 + 0.15, 0.04, M((-0.16, 0.33, 0)), rng, lemon, 14)
    RES.wicker_basket(g, 0.15, 0.2, 0.19, m=M((0.17, 0.34, z0)), segs=24)
    round_heap(g, "ProduceOrange", 0.17, z0 + 0.15, 0.04, M((0.17, 0.34, 0)), rng, ball("ProduceOrange", 0.036), 14)
    goods = g.finish(parent=root, name="Cart_goods")
    bake_ao(can, others=[cart], dist=0.3, rays=10, floor=0.55)
    bake_ao(goods, others=[cart], dist=0.15, rays=12)
    return [root]


PIECES = [
    Piece("stall_canopy", stall_canopy, "Market stall: 2.4 x 0.9 m trestle table (top 0.84 m) under a striped canvas canopy on "
          "four posts, scalloped flap at the front. Stripes are slots CanopyA / CanopyB."),
    Piece("stall_table", stall_table, "Plain trestle table 2.0 x 0.8 m, top 0.84 m. Plain / Cloth (a cloth thrown over it)."),
    Piece("stall_fish", stall_fish, "Fishmonger's stand: marble slab 1.7 x 0.78 m tilted towards the front, timber lip, fish "
          "crates on a low shelf. Fill0-2 = how much fish is laid out."),
    Piece("umbrella", umbrella, "Market umbrella, 2.9 m across, eight striped canvas panels (CanopyA / CanopyB), wooden pole and "
          "ribs, stone foot."),
    Piece("display_vegetables", display_vegetables, "Table display: four trays (tomatoes, courgettes, aubergines, onions), back pair "
          "propped up. Fill0-2."),
    Piece("display_fruit", display_fruit, "Table display: three wicker baskets (lemons, oranges, figs). Fill0-2."),
    Piece("display_bread", display_bread, "Table display: bread board with round loaves, long loaves and a basket of rolls. Fill0-2."),
    Piece("display_focaccia", display_focaccia, "Table display: board with stacks of focaccia slabs. Fill0-2."),
    Piece("display_pottery", display_pottery, "Table display: oil jar, jugs, bowls, plates and flowerpots, terracotta and three "
          "glaze colours (GlazeA/B/C). Fill0-2."),
    Piece("display_wine_oil", display_wine_oil, "Table display: wicker-covered demijohns, wine bottles, an oil jar, small cruets. Fill0-2."),
    Piece("scales", scales, "Balance scales for a table top: iron post and beam, two brass pans, a row of weights. 0.55 m high."),
    Piece("basket_stack", basket_stack, "Three empty wicker baskets stacked, a fourth lying on its side. Stands on the ground."),
    Piece("hawker_cart", hawker_cart, "The street handcart rigged as a hawker's cart: small striped canopy on four poles, two trays "
          "of vegetables and two baskets of fruit. Shafts towards -Y."),
]

PLACING = {
    "table_top_m": {"stall_canopy": TABLE_H, "stall_table": TABLE_H},
    "fish_slab": "stall_fish carries its own fish; do not put displays on it",
    "display_footprint_m": [0.95, 0.70],
    "displays_per_table": {"stall_canopy": 2, "stall_table": 2},
    "display_offsets_x_m": [-0.52, 0.52],
    "on_table": ["display_vegetables", "display_fruit", "display_bread", "display_focaccia", "display_pottery",
                 "display_wine_oil", "scales"],
    "on_ground": ["stall_canopy", "stall_table", "stall_fish", "umbrella", "basket_stack", "hawker_cart"],
}


def dressed_scene(out_path):
    """Preview only (not exported): stalls with displays on them, as the game would place them."""
    C.clear_scene()
    by = {pc.name: pc for pc in PIECES}

    def put(name, loc, variant=None, rot=0.0):
        roots = by[name].build()
        keep = roots
        if variant is not None and len(roots) > 1:
            keep = [r for r in roots if r.name.split(".")[0] == variant]
            for r in roots:
                if r not in keep:
                    for o in list(C._descendants(r)):
                        C.bpy.data.objects.remove(o, do_unlink=True)
        for r in keep:
            r.location = Vector(loc)
            r.rotation_euler = (0, 0, math.radians(rot))
        return keep

    objs = []
    objs += put("stall_canopy", (0, 0, 0))
    objs += put("display_vegetables", (-0.55, 0, TABLE_H), "Fill2")
    objs += put("display_fruit", (0.55, 0, TABLE_H), "Fill2")
    objs += put("scales", (1.2, -0.27, TABLE_H))
    objs += put("basket_stack", (1.8, 0.35, 0))
    objs += put("stall_table", (3.4, 0, 0), "Cloth")
    objs += put("display_bread", (2.9, 0, TABLE_H + 0.008), "Fill2")
    objs += put("display_focaccia", (3.9, 0, TABLE_H + 0.008), "Fill1")
    objs += put("stall_table", (6.2, 0, 0), "Plain")
    objs += put("display_pottery", (5.7, 0, TABLE_H), "Fill2")
    objs += put("display_wine_oil", (6.72, 0, TABLE_H), "Fill2")
    objs += put("stall_fish", (-3.0, 0, 0), "Fill2")
    objs += put("umbrella", (-3.0, 0.8, 0))
    objs += put("hawker_cart", (-5.6, 0.3, 0), rot=25)
    C.bpy.context.view_layer.update()
    return _render_fixed(objs, out_path)


def _render_fixed(objs, out_path):
    co = C.setup_render_scene((1800, 1100), 48)
    p = Part("_person")
    p.cbox("Stone", (0.45, 0.28, 1.8), bevel=0.02)
    po = p.finish(name="_person")
    po.location = (4.8, 0.9, 0)
    C.bpy.context.view_layer.update()
    C._ao_preview_materials()
    allo = [po]
    for r in objs:
        allo.extend(C._descendants(r))
    pts = C._corner_points(allo)
    outs = []
    for suffix, direction in {"front": (-0.35, -1.0, 0.55), "above": (0.5, -0.8, 1.3)}.items():
        C.aim_and_fit(co, pts, direction, lens=50)
        name = out_path[:-4] + "-" + suffix + ".jpg"
        C.bpy.context.scene.render.filepath = name
        C.bpy.ops.render.render(write_still=True)
        C.resave_jpeg(name)
        outs.append(name)
        print("rendered", name)
    return outs


def main():
    render_dir = C.run_group("market", PIECES)
    with open(C.MANIFEST) as f:
        data = json.load(f)
    data["about"] = ("Borgo market pack (branch kit-market). Made by tools/kit/props/market.py in Blender. Same "
                     "conventions as kit_props.json: metres, pivot bottom-centre, pieces face +Z in Godot, material "
                     "names are slots the game recolours, 'AO' vertex colour is baked ambient occlusion, variants and "
                     "fill levels are child nodes (show one). size_m: w = x, d = depth, h = height.")
    data["placing"] = PLACING
    with open(C.MANIFEST, "w") as f:
        json.dump(data, f, indent=1)
    if render_dir:
        only = "--only" in sys.argv
        if "--dressed-only" not in sys.argv:
            pcs = PIECES if not only else [pc for pc in PIECES if pc.name in sys.argv[sys.argv.index("--only") + 1].split(",")]
            C.render_group_sheet(pcs, os.path.join(render_dir, "market.jpg"), row_width=9.0,
                                 res=(1800, 1100), samples=32, per_sheet=8, label_size=0.13)
        if not only:
            dressed_scene(os.path.join(render_dir, "market-dressed.jpg"))


if __name__ == "__main__":
    main()
