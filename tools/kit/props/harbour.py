"""Borgo prop kit, group C: fishing gear and harbour props.

Run:  python3 tools/kit/props/harbour.py [--render godot/screenshots/kit-props] [--only name,name]
Writes godot/kit/props/harbour/*.glb and the "harbour" section of godot/data/kit_props.json.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402
from common import M, Matrix, Part, Piece, Vector, bake_ao, node, instance  # noqa: E402
import boat_gozzo as G  # noqa: E402  (shares the oar)


def prep():
    C.set_preview_colour("Wood", (0.50, 0.40, 0.30))   # weathered harbour timber


# ---------------------------------------------------------------- mooring

def rope_eye_and_tail(p, cz, r, front_y, seed=1, ground_len=0.9):
    """A rope eye round a post at height cz, radius r, its standing part running off to -Y
    and lying on the ground."""
    rng = random.Random(seed)
    eye = []
    for k in range(24):
        a = 2 * math.pi * k / 24
        eye.append(Vector((r * math.cos(a), r * math.sin(a), cz + 0.012 * math.sin(2 * a))))
    p.sweep("Rope", eye, radius=0.016, segs=6, closed=True, caps=False, twist=math.pi * 20)
    # standing part: from the front of the eye, down to the ground and away
    start = Vector((0.03, -r - 0.01, cz - 0.01))
    pts = []
    drop_y = front_y
    for k in range(9):
        t = k / 8
        y = start.y + (drop_y - start.y) * t
        z = start.z * (1 - t) ** 1.6 + 0.016 * t
        pts.append(Vector((start.x + 0.05 * math.sin(t * 2), y, max(z, 0.016))))
    for k in range(1, 8):
        t = k / 7
        pts.append(Vector((pts[8].x + 0.07 * math.sin(t * 3.5), drop_y - ground_len * t, 0.016)))
    p.sweep("Rope", pts, radius=0.016, segs=6, twist=math.pi * 24)


def bollard_stone():
    prep()
    p = Part("Bollard")
    prof = [(0.21, 0.0), (0.215, 0.06), (0.17, 0.12), (0.145, 0.22), (0.14, 0.33), (0.16, 0.41),
            (0.215, 0.47), (0.225, 0.5), (0.2, 0.55), (0.13, 0.6), (0.0, 0.615)]
    rng = random.Random(3)

    def rough(i, j, a, r):
        return r * (1 + 0.012 * C.noise.noise(Vector((math.cos(a) * 3, math.sin(a) * 3, j * 0.7))))

    p.lathe("Stone", prof, 20, rfn=rough, cap_bottom=True)
    # square plinth set in the paving
    p.box("Stone", (-0.29, -0.29, 0.0), (0.29, 0.29, 0.05), bevel=0.02)
    bo = p.finish(name="Plain_bollard")
    bake_ao(bo, dist=0.3, rays=16)
    plain = node("Plain")
    bo.parent = plain
    roped = node("Roped")
    instance(bo, "Roped_bollard", roped)
    r = Part("Rope")
    rope_eye_and_tail(r, 0.29, 0.165, -0.9)
    ro = r.finish(parent=roped, name="Roped_rope")
    bake_ao(ro, others=[bo], dist=0.2, rays=12)
    return [plain, roped]


def mooring_post():
    prep()
    p = Part("Post")
    H = 1.05
    rr = 0.12
    p.cyl("Wood", rr, H - 0.05, 12, r2=rr * 0.96, cap=(True, False))
    # cut top: shallow pyramid
    p.cyl("Wood", rr * 0.96, 0.05, 12, m=M((0, 0, H - 0.05)), r2=rr * 0.55, cap=(False, True))
    # iron band and a few spikes of weathering: two bands
    for z in (H - 0.16, 0.35):
        p.cyl("Iron", rr + 0.006, 0.05, 12, m=M((0, 0, z)), cap=(False, False))
    po = p.finish(name="Plain_post")
    bake_ao(po, dist=0.3, rays=12)
    plain = node("Plain")
    po.parent = plain
    roped = node("Roped")
    instance(po, "Roped_post", roped)
    r = Part("Rope")
    rope_eye_and_tail(r, H - 0.3, rr + 0.02, -1.0, seed=5)
    ro = r.finish(parent=roped, name="Roped_rope")
    bake_ao(ro, others=[po], dist=0.2, rays=12)
    return [plain, roped]


# ---------------------------------------------------------------- nets

NET_UV = 8.0   # texture repeats per metre (about 6 cm mesh)


def net_drape(p, x0, x1, rail_z, front_len, back_len, rng, folds=5, floats=True):
    """A net hung over a rail along X at height rail_z: front side towards -Y."""
    nu, nv = 36, 18
    ph = rng.uniform(0, 6)
    rows, uvs = [], []
    edges = {"front": [], "back": []}
    for i in range(nu + 1):
        u = i / nu
        x = x0 + (x1 - x0) * u
        lf = front_len + 0.18 * math.sin(u * 7.3 + ph) + 0.08 * math.sin(u * 17 + 1)
        lb = back_len + 0.15 * math.sin(u * 5.1 + ph * 2)
        tot = lf + lb
        row, uvr = [], []
        for j in range(nv + 1):
            d = tot * j / nv
            if d <= lf:
                k = (lf - d) / lf            # 1 at the hem, 0 at the rail
                y = -0.035 - 0.10 * k * k
                z = rail_z + 0.03 - (lf - d)
            else:
                k = (d - lf) / lb
                y = 0.035 + 0.12 * k * k
                z = rail_z + 0.03 - (d - lf)
            fold = 0.06 * math.sin(u * folds * 2 * math.pi + ph + k * 1.5) * k
            row.append((x + 0.02 * math.sin(k * 5 + u * 9) * k, y + fold * (1 if d <= lf else -1), z))
            uvr.append((x * NET_UV, d * NET_UV))
        rows.append(row)
        uvs.append(uvr)
        edges["front"].append(Vector(row[0]))
        edges["back"].append(Vector(row[-1]))
    p.grid("Net", rows, smooth=True, uvs=uvs)
    if floats:
        # float line along both hems, with cork floats on the front one
        for key in ("front", "back"):
            p.sweep("Rope", edges[key], radius=0.006, segs=4, smooth=True)
        pts = edges["front"]
        for i in range(1, len(pts) - 1, 3):
            q = pts[i]
            p.cyl("Cork", 0.034, 0.07, 8, m=M((q.x - 0.035, q.y, q.z), (0, 90, 0)))
        pts = edges["back"]
        for i in range(2, len(pts) - 1, 6):
            q = pts[i]
            p.box("Iron", (-0.025, -0.012, -0.03), (0.025, 0.012, 0.0), m=M((q.x, q.y, q.z)))  # lead sinkers


def net_rack():
    prep()
    rng = random.Random(8)
    p = Part("NetRack")
    W, H = 3.0, 2.0
    for x in (-W / 2, W / 2):
        p.cyl("Wood", 0.055, H + 0.08, 10, m=M((x, 0, 0), (rng.uniform(-1.5, 1.5), rng.uniform(-1.5, 1.5), 0)), r2=0.05)
    # rail lashed on top
    p.cyl("Wood", 0.04, W + 0.3, 10, m=M((-W / 2 - 0.15, 0, H), (0, 90, 0)))
    for x in (-W / 2, W / 2):
        lash = [Vector((x + 0.06 * math.cos(a) * 0.3, 0.07 * math.cos(a), H + 0.07 * math.sin(a))) for a in
                [2 * math.pi * k / 10 for k in range(10)]]
        p.sweep("Rope", lash, radius=0.008, segs=4, closed=True, caps=False)
    net_drape(p, -W / 2 + 0.12, W / 2 - 0.12, H + 0.04, 1.25, 1.05, rng)
    ob = p.finish()
    bake_ao(ob, dist=0.3, rays=12)
    return [ob]


def net_heap():
    prep()
    rng = random.Random(12)
    p = Part("NetHeap")
    # dense core: what you see through the mesh
    segs, rings = 24, 8

    def mound(scale, lift, mat, uvs_on, seed):
        off = Vector((seed * 7.1, seed * 3.3, 0))
        rows, uvs = [], []
        for i in range(segs):
            a = 2 * math.pi * i / segs
            row, uvr = [], []
            for j in range(rings + 1):
                t = 1 - j / rings
                rx, ry = 0.75 * scale * t, 0.55 * scale * t
                x, y = rx * math.cos(a), ry * math.sin(a)
                n = C.noise.noise(Vector((x * 4, y * 4, 0)) + off)
                h = 0.34 * scale * (1 - t * t) ** 0.9 + 0.05 * n * (1 - t) + lift * (1 - t ** 4)
                row.append((x * (1 + 0.12 * n), y * (1 + 0.12 * n), max(h, 0.0) + 0.004))
                uvr.append((x * NET_UV + a, y * NET_UV + j))
            rows.append(row)
            uvs.append(uvr)
        p.grid(mat, rows, close_u=True, smooth=True, uvs=uvs if uvs_on else None, flip=False)

    mound(0.92, 0.0, "Rope", False, 1)
    mound(1.0, 0.03, "Net", True, 2)
    mound(1.05, 0.06, "Net", True, 3)
    # float line with corks wandering over the heap
    pts = []
    for k in range(30):
        t = k / 29
        a = t * 5.5
        r = 0.6 * (1 - t * 0.7)
        x, y = r * math.cos(a) * 0.75 / 0.6, r * math.sin(a) * 0.55 / 0.6
        tt = math.hypot(x / 0.79, y / 0.58)
        z = 0.36 * max(0.0, 1 - tt * tt) ** 0.9 + 0.075
        pts.append(Vector((x, y, z)))
    p.sweep("Rope", pts, radius=0.007, segs=4)
    for i in range(2, 29, 3):
        q = pts[i]
        d = pts[i + 1] - pts[i - 1]
        ang = math.degrees(math.atan2(d.y, d.x))
        p.cyl("Cork", 0.034, 0.07, 8, m=M((q.x, q.y, q.z), (0, 90, ang)) @ M((0, 0, -0.035)))
    ob = p.finish()
    bake_ao(ob, dist=0.3, rays=16)
    return [ob]


# ---------------------------------------------------------------- traps

def withy(p, pts, r=0.006):
    p.sweep("Wicker", pts, radius=r, segs=4, smooth=True)


def lobster_pot():
    prep()
    p = Part("LobsterPot")
    R0, Hh, Rt = 0.29, 0.42, 0.11

    def rad(t):
        return Rt + (R0 - Rt) * math.cos(t * math.pi / 2) ** 0.7

    n = 22
    for k in range(n):
        a = 2 * math.pi * k / n
        pts = []
        for j in range(9):
            t = j / 8
            r = rad(t)
            pts.append(Vector((r * math.cos(a), r * math.sin(a), 0.03 + (Hh - 0.03) * t)))
        # continue over the lip and down into the funnel
        for j in range(1, 5):
            t = j / 4
            r = Rt - (Rt - 0.055) * t
            pts.append(Vector((r * math.cos(a), r * math.sin(a), Hh - 0.03 * math.sin(t * math.pi / 2) - 0.2 * t)))
        withy(p, pts)
    for j in range(8):
        t = j / 7
        r = rad(t) + 0.004
        ring = [Vector((r * math.cos(b), r * math.sin(b), 0.03 + (Hh - 0.03) * t)) for b in
                [2 * math.pi * i / 36 for i in range(36)]]
        p.sweep("Wicker", ring, radius=0.0075 if j in (0, 7) else 0.005, segs=4, closed=True, caps=False)
    # woven base
    p.lathe("Wicker", [(R0 - 0.01, 0.0), (R0, 0.03)], 36, cap_bottom=True, cap_top=True,
            rfn=lambda i, j, a, r: r + 0.004 * math.cos(i * math.pi / 2 + j * math.pi))
    # rope bridle on top
    loop = [Vector((0.12 * math.cos(a), 0.035 * math.sin(a), Hh + 0.09 * math.sin(a / 2 + math.pi / 2) ** 2)) for a in
            [math.pi * k / 10 for k in range(11)]]
    p.sweep("Rope", loop, radius=0.008, segs=5)
    ob = p.finish()
    bake_ao(ob, dist=0.2, rays=12)
    return [ob]


def eel_trap():
    prep()
    p = Part("EelTrap")
    Lg = 1.05

    def rad(x):
        t = x / Lg
        if t < 0.3:
            return 0.13 + 0.04 * math.sin(t / 0.3 * math.pi / 2)
        return 0.035 + (0.17 - 0.035) * math.cos((t - 0.3) / 0.7 * math.pi / 2) ** 0.8

    rmax = 0.17
    n = 16
    for k in range(n):
        a = 2 * math.pi * k / n
        pts = [Vector((x, rad(x) * math.cos(a), rmax + rad(x) * math.sin(a))) for x in
               [Lg * j / 12 for j in range(13)]]
        # mouth funnel inside, turned back from the rim
        fun = [Vector((-0.01 + 0.3 * t, (0.13 - 0.1 * t) * math.cos(a), rmax + (0.13 - 0.1 * t) * math.sin(a))) for t in
               (0.15, 0.4, 0.7, 1.0)]
        withy(p, list(reversed(fun)) + pts, r=0.0055)
    for j in range(13):
        x = Lg * (0.02 + 0.94 * j / 12)
        r = rad(x) + 0.004
        ring = [Vector((x, r * math.cos(b), rmax + r * math.sin(b))) for b in [2 * math.pi * i / 24 for i in range(24)]]
        p.sweep("Wicker", ring, radius=0.0075 if j == 0 else 0.0045, segs=4, closed=True, caps=False)
    # tied tail
    p.cyl("Rope", 0.04, 0.06, 8, m=M((Lg - 0.08, 0, rmax), (0, 90, 0)))
    p.transform(M((-Lg / 2, 0, 0), (0, 0, 0)))
    p.drop_to_ground()
    ob = p.finish()
    bake_ao(ob, dist=0.2, rays=12)
    return [ob]


# ---------------------------------------------------------------- small gear

def fish_crate():
    prep()
    rng = random.Random(21)
    p = Part("FishCrate")
    C.fish_crate_into(p, None, rng, fish=0)
    cr = p.finish(name="Empty_crate")
    bake_ao(cr, dist=0.2, rays=12)
    empty = node("Empty")
    cr.parent = empty
    full = node("Full")
    instance(cr, "Full_crate", full)
    f = Part("Fish")
    for k in range(11):
        L = rng.uniform(0.2, 0.29)
        x = rng.uniform(-0.3 + L / 2 + 0.02, 0.3 - L / 2 - 0.02)
        y = rng.uniform(-0.13, 0.13)
        z = 0.014 + (k // 5) * 0.025
        C.fish_into(f, M((x, y, z), (0, 0, rng.uniform(-25, 25) + (180 if rng.random() < 0.5 else 0))), L, rng,
                    plump=rng.uniform(0.85, 1.1))
    fo = f.finish(parent=full, name="Full_fish")
    bake_ao(fo, others=[cr], dist=0.12, rays=12)
    return [empty, full]


def rope_coil():
    prep()
    p = Part("RopeCoil")
    C.rope_coil_into(p, None, r_out=0.24, turns=6, rope_r=0.013, layers=2, seed=4)
    ob = p.finish()
    bake_ao(ob, dist=0.1, rays=12)
    return [ob]


def grapnel():
    prep()
    p = Part("Grapnel")
    p.cyl("Iron", 0.018, 0.46, 8, m=M((0, 0, 0.05)))
    ring = [Vector((0.0, 0.045 * math.cos(a), 0.55 + 0.045 * math.sin(a))) for a in [2 * math.pi * k / 12 for k in range(12)]]
    p.sweep("Iron", ring, radius=0.009, segs=5, closed=True, caps=False)
    Rr = 0.15
    for k in range(4):
        rot = Matrix.Rotation(math.radians(90 * k + 45), 4, "Z")
        pts = []
        for j in range(9):
            th = math.radians(125 * j / 8)
            pts.append(Vector((Rr * math.sin(th), 0, 0.05 + Rr * (1 - math.cos(th)))))
        p.sweep("Iron", pts, radius=lambda t: 0.016 * (1 - 0.45 * t), segs=6, m=rot)
        tip = pts[-1]
        p.sphere("Iron", (0.03, 0.008, 0.045), 6, 4, m=rot @ M(tip, (0, -35, 0)))
    p.cyl("Iron", 0.03, 0.05, 8, m=M((0, 0, 0.03)))
    # lay it down on two flukes
    p.transform(Matrix.Rotation(math.radians(90 - 18), 4, "Y") @ Matrix.Rotation(math.radians(45), 4, "Z"))
    p.drop_to_ground()
    lo = min(v.co.x for v in p.bm.verts)
    hi = max(v.co.x for v in p.bm.verts)
    p.transform(M((-(lo + hi) / 2, 0, 0)))
    ob = p.finish()
    bake_ao(ob, dist=0.15, rays=12)
    return [ob]


def oars_leaning():
    prep()
    C.set_preview_colour("Wood", (0.62, 0.42, 0.24))
    p = Part("OarsLeaning")
    Lo = 3.2
    lean = math.radians(11)
    for k, (x, dl, spin) in enumerate(((-0.11, 0.0, 88), (0.12, math.radians(1.5), 95))):
        a = lean + dl
        m = (Matrix.Translation((x, -Lo * math.sin(a) / 2, 0.03)) @ Matrix.Rotation(-a, 4, "X")
             @ Matrix.Rotation(math.radians(-90), 4, "Y") @ Matrix.Rotation(math.radians(spin), 4, "X"))
        G.oar_into(p, m, length=Lo)
    ob = p.finish()
    return [ob]


PIECES = [
    Piece("bollard_stone", bollard_stone, "Stone mooring bollard on a square plinth; Roped adds a mooring "
          "rope eye with its line running off and lying on the ground (-Y)."),
    Piece("mooring_post", mooring_post, "Timber mooring post 1.05 m with iron bands; Roped adds a rope eye and line."),
    Piece("net_rack", net_rack, "Net drying rack: two poles and a lashed rail, a net hung over it with a cork "
          "float line on the front hem and lead sinkers on the back. 3.3 m wide, 2.1 m high."),
    Piece("net_heap", net_heap, "Heap of net on the ground with a float line and corks."),
    Piece("lobster_pot", lobster_pot, "Domed wicker pot (nassa) with a funnel entrance on top and a rope bridle."),
    Piece("eel_trap", eel_trap, "Long wicker eel trap lying down, conical mouth turned inwards, tail tied."),
    Piece("fish_crate", fish_crate, "Shallow wooden fish crate with hand slots; Empty / Full (fish are a separate mesh)."),
    Piece("rope_coil", rope_coil, "Loose coil of rope, about 0.5 m across."),
    Piece("grapnel", grapnel, "Small four-pronged grapnel anchor with a ring, lying on two flukes."),
    Piece("oars_leaning", oars_leaning, "A pair of 3.2 m oars leaning blade-up; their tops rest against a wall "
          "along the back of the bounding box (Blender +Y, Godot -Z)."),
]


def main():
    render_dir = C.run_group("harbour", PIECES)
    if render_dir:
        C.render_group_sheet(PIECES, os.path.join(render_dir, "harbour.jpg"), row_width=6.0,
                             res=(1800, 1100), samples=32, per_sheet=7, label_size=0.12)


if __name__ == "__main__":
    main()
