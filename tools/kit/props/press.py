"""Borgo prop kit: what makes a house an olive press (chunk O2, 28 Dec 2026).

Adam: the press is a house like any other; "add new assets ... for this". Four pieces, small enough to stand
beside an ordinary house: the stone mill, the screw press, the pressing mats, and a worn millstone against the wall;
and for a front that stands right on the lane, a board over the wide door and mats hung on the wall.

Run:  python3 tools/kit/props/press.py [--render DIR]
Writes godot/kit/props/press/*.glb and godot/data/kit_press.json (its own manifest).
Pieces face +Z in Godot (-Y here); what stands against a wall has its back at +Y, on the wall at y = 0.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402
from common import M, Part, Piece, Vector, bake_ao  # noqa: E402
import goods as G  # noqa: E402  (its colours and its flat disc)

C.MANIFEST = os.path.join(C.GODOT, "data", "kit_press.json")
TAU = 2 * math.pi
PASTE = (0.16, 0.13, 0.07)
# "Oak" and "Esparto" are not repainted by the game: weathered wood and dark, oil-soaked mats, apart from the goods' pale rope and sawn wood
C.COLOURS.update({
    "Oak": ((0.44, 0.33, 0.23), 0.9, {}),
    "PressOlives": ((0.20, 0.13, 0.10), 0.95, {}),
    "Esparto": ((0.47, 0.37, 0.21), 0.95, {}),
    "EspartoDark": ((0.24, 0.20, 0.11), 0.8, {}),
    "PressCream": ((0.86, 0.80, 0.66), 0.85, {}),
    "PressInk": ((0.20, 0.13, 0.22), 0.7, {}),
    "PressLeaf": ((0.30, 0.38, 0.18), 0.8, {}),
})
C.SLOT_NOTES.update({
    "Oak": "weathered oak of the press and the mill",
    "PressOlives": "ripe olives and their paste in the mill",
    "Esparto": "woven pressing mats (fiscoli)",
    "EspartoDark": "the oil-soaked middle and edge of a pressing mat",
    "PressCream": "the painted ground of the press's board",
    "PressInk": "its letters, the violet of ripe olives",
    "PressLeaf": "the olive leaves on it",
})


def rough(seed, much=0.012):
    def fn(i, j, a, r):
        return r + much * C.noise.noise(Vector((math.cos(a) * 3 + seed, math.sin(a) * 3, j * 0.7)))
    return fn


def mat_at(p, m, rng, r=0.3, top=True):
    """One pressing mat: a round woven pad with a hole, its rings showing (top = False: another lies on it)."""
    p.tone = rng.uniform(0.85, 1.12)
    t = 0.042
    r *= rng.uniform(0.95, 1.03)
    p.lathe("EspartoDark", [(r - 0.012, 0.0), (r, t * 0.3), (r, t * 0.7), (r - 0.012, t)], 24, m=m)
    if not top:
        p.lathe("Esparto", [(r - 0.012, t), (r - 0.06, t)], 24, m=m)
        p.tone = None
        return
    prof = [(r - 0.012, t)]
    for k in range(5):                                              # the weave's rings
        a = (r - 0.012) - (k + 0.5) * (r - 0.09) / 5
        b = (r - 0.012) - (k + 1.0) * (r - 0.09) / 5
        prof += [(a, t + 0.006), (b, t - 0.002)]
    p.lathe("Esparto", prof, 24, m=m)
    p.lathe("EspartoDark", [(prof[-1][0], t - 0.002), (prof[-1][0] - 0.01, 0.004)], 16, m=m)
    p.lathe("Esparto", [(0.05, 0.0), (r - 0.012, 0.0)], 24, m=m)
    p.tone = None


def press_mill():
    """The mill: a basin of dressed blocks, a post and two stone wheels on edge that crush the olives."""
    C.set_preview_colour("PressOlives", PASTE)
    rng = random.Random(7)
    p = Part("PressMill")
    n, ro, ri, h = 11, 0.98, 0.76, 0.52
    for k in range(n):                                              # the basin's wall: eleven blocks with open joints
        a0, a1 = TAU * (k + 0.018) / n, TAU * (k + 0.982) / n
        hh, oo = h + rng.uniform(-0.018, 0.018), ro + rng.uniform(-0.02, 0.02)
        pts, seg = [], 4
        for s in range(seg + 1):
            a = a0 + (a1 - a0) * s / seg
            c, d = math.cos(a), math.sin(a)
            for (r, z) in ((oo + 0.02, 0.0), (oo, hh - 0.05), (oo - 0.04, hh), (ri + 0.03, hh), (ri, hh - 0.03), (ri - 0.03, 0.2)):
                r += 0.01 * C.noise.noise(Vector((c * 5, d * 5, z * 6)))
                pts.append((r * c, r * d, z))
        faces = []
        for s in range(seg):
            for j in range(5):
                faces.append((s * 6 + j, (s + 1) * 6 + j, (s + 1) * 6 + j + 1, s * 6 + j + 1))
        faces += [tuple(range(5, -1, -1)), tuple(seg * 6 + j for j in range(6))]
        p.tone = rng.uniform(0.86, 1.08)
        p.add("Stone", pts, faces)
    p.tone = None
    p.cyl("Stone", ro - 0.05, 0.46, 24, cap=(False, False), m=M((0, 0, 0)))      # behind the joints
    G.disc(p, "PressOlives", ri + 0.02, 0.31, 32)
    for k in range(150):                                            # olives not crushed yet
        a, r = rng.uniform(0, TAU), rng.uniform(0.3, ri - 0.05)
        p.tone = rng.uniform(0.7, 1.9)
        p.sphere("PressOlives", (0.022, 0.022, 0.028), segs=5, rings=3, m=M((r * math.cos(a), r * math.sin(a), 0.318), (rng.uniform(0, 90), 0, rng.uniform(0, 360))))
    p.tone = None
    p.lathe("Stone", [(0.22, 0.3), (0.2, 0.44), (0.14, 0.47)], 16, cap_top=True)
    p.cyl("Oak", 0.075, 1.12, 10, m=M((0, 0, 0.45)))
    p.lathe("Iron", [(0.08, 1.38), (0.08, 1.44)], 12)
    turn = M((0, 0, 0), (0, 0, 24))
    rw, tw = 0.47, 0.22
    for sx in (-1, 1):                                              # the wheels, one a little further out than the other
        wm = turn @ M((sx * (0.44 if sx > 0 else 0.5), 0, 0.31 + rw), (0, 90, 0))
        prof = [(0.07, -tw / 2), (rw - 0.03, -tw / 2), (rw, -tw / 2 + 0.03), (rw, tw / 2 - 0.03), (rw - 0.03, tw / 2), (0.07, tw / 2)]
        p.lathe("Stone", prof, 26, m=wm, rfn=rough(sx * 4.0), smooth=False)
        p.lathe("Iron", [(0.1, tw / 2 + 0.004), (0.07, tw / 2 + 0.012)], 12, m=wm)
        p.lathe("Iron", [(0.07, -tw / 2 - 0.012), (0.1, -tw / 2 - 0.004)], 12, m=wm)
    z = 0.31 + rw
    p.box("Oak", (-0.72, -0.05, z - 0.05), (1.3, 0.05, z + 0.05), bevel=0.012, m=turn)
    p.cyl("Oak", 0.022, 0.46, 8, m=turn @ M((1.22, 0, z - 0.2)))
    ob = p.finish()
    bake_ao(ob, dist=0.45, rays=18)
    return [ob]


def press_screw():
    """The screw press: two oak posts and a beam, a thick wooden screw, and a pile of mats squeezed on a stone bed; the
    oil runs into a tub."""
    C.set_preview_colour("Oil", (0.42, 0.40, 0.06))
    rng = random.Random(11)
    p = Part("PressScrew")
    p.rbox("Stone", (1.36, 0.8, 0.34), rng, bevel=0.03, jitter=0.012, cuts=2)
    p.lathe("Stone", [(0.4, 0.33), (0.4, 0.4), (0.37, 0.41), (0.36, 0.365)], 28)      # the raised ring that catches the oil
    G.disc(p, "Oil", 0.37, 0.368, 28)
    p.box("Stone", (-0.06, -0.52, 0.3), (0.06, -0.38, 0.37), bevel=0.01)              # its lip
    for sx in (-1, 1):
        p.tone = rng.uniform(0.92, 1.05)
        p.box("Oak", (sx * 0.55 - 0.08, -0.09, 0.3), (sx * 0.55 + 0.08, 0.09, 1.98), bevel=0.014)
        p.box("Oak", (sx * 0.55 - 0.1, -0.12, 1.98), (sx * 0.55 + 0.1, 0.12, 2.04), bevel=0.012)
        for zz in (0.36, 1.52, 1.9):
            p.box("Iron", (sx * 0.55 - 0.086, -0.096, zz), (sx * 0.55 + 0.086, 0.096, zz + 0.035), bevel=0.003)
    p.tone = 0.96
    p.box("Oak", (-0.7, -0.13, 1.58), (0.7, 0.13, 1.84), bevel=0.02)                  # the beam the screw goes through
    p.tone = None
    z = 0.37
    for k in range(9):
        mat_at(p, M((rng.uniform(-0.012, 0.012), rng.uniform(-0.012, 0.012), z)), rng, 0.31, top=k == 8)
        z += 0.043
    p.cyl("Oak", 0.31, 0.06, 24, m=M((0, 0, z + 0.004)))                              # the board on the mats
    p.box("Oak", (-0.46, -0.1, z + 0.064), (0.46, 0.1, z + 0.2), bevel=0.014)
    zs = z + 0.2
    p.cyl("Oak", 0.13, 0.16, 12, m=M((0, 0, zs)), smooth=False)                       # the head, with its bar
    p.cyl("Oak", 0.028, 1.34, 8, m=M((-0.62, 0.24, zs + 0.08), (0, 90, -21)))
    top = 2.22
    p.cyl("Oak", 0.06, top - zs, 12, m=M((0, 0, zs)))
    turns, per = 13, 12
    thread = [(0.066 * math.cos(TAU * s / per), 0.066 * math.sin(TAU * s / per), zs + 0.17 + (top - zs - 0.2) * s / (turns * per)) for s in range(turns * per + 1)]
    p.sweep("Oak", thread, radius=0.019, segs=5, up=(0, 0, 1))
    # the tub under the lip
    tm = M((0, -0.66, 0))
    p.lathe("Oak", [(0.18, 0.0), (0.21, 0.24), (0.19, 0.24), (0.175, 0.17)], 18, m=tm, cap_bottom=True)
    G.disc(p, "Oil", 0.178, 0.175, 18, tm)
    for hz in (0.05, 0.19):
        p.lathe("Iron", [(0.184 + hz * 0.125, hz - 0.012), (0.187 + hz * 0.125, hz + 0.012)], 18, m=tm)
    ob = p.finish()
    bake_ao(ob, dist=0.4, rays=18)
    return [ob]


def press_mats():
    """Pressing mats waiting by the wall: a pile, and two leaning on it."""
    rng = random.Random(5)
    p = Part("PressMats")
    z = 0.0
    for k in range(13):
        mat_at(p, M((rng.uniform(-0.02, 0.02), -0.33 + rng.uniform(-0.02, 0.02), z), (0, 0, rng.uniform(0, 360))), rng, top=k == 12)
        z += 0.043
    mat_at(p, M((0.42, -0.24, 0.285), (74, 0, 8)), rng)
    mat_at(p, M((0.5, -0.31, 0.283), (71, 0, 14)), rng)
    ob = p.finish()
    bake_ao(ob, dist=0.3, rays=18)
    return [ob]


def press_wheel():
    """A worn wheel of the mill, leaning on the wall: what tells the press from far along the lane."""
    rng = random.Random(3)
    p = Part("PressWheel")
    r, t = 0.54, 0.16
    lean = M((0, -0.115, 0.0), (90 - 6, 0, 0)) @ M((0, r, -t / 2))
    prof = [(0.1, -t / 2), (r - 0.05, -t / 2), (r, -t / 2 + 0.04), (r, t / 2 - 0.04), (r - 0.05, t / 2), (0.3, t / 2 + 0.008), (0.1, t / 2)]
    p.lathe("Stone", prof, 30, m=lean, rfn=rough(2.0, 0.016), smooth=False)
    p.lathe("Stone", [(0.1, t / 2), (0.1, -t / 2)], 12, m=lean)
    for k in range(10):                                             # the grooves cut in its face
        a = TAU * k / 10
        q = lean @ M((0, 0, t / 2), (0, 0, math.degrees(a)))
        p.tone = 0.6
        p.box("Stone", (0.16, -0.009, -0.01), (r - 0.09, 0.009, 0.011), m=q)
    p.tone = None
    for sx in (-1, 1):                                              # a wedge on each side, so that it does not roll
        p.rbox("Stone", (0.16, 0.18, 0.09), rng, bevel=0.02, jitter=0.02, m=M((sx * 0.3, -0.18, 0), (0, 0, sx * 12)))
    p.drop_to_ground()
    ob = p.finish()
    bake_ao(ob, dist=0.3, rays=18)
    return [ob]


def press_hung():
    """Mats hung up to dry on two pegs, flat on the wall: where the front stands right on the lane."""
    rng = random.Random(9)
    p = Part("PressHung")
    for (x, z, k) in ((0.02, 1.62, 0), (-0.03, 1.16, 1), (0.03, 0.72, 2)):
        mat_at(p, M((x, -0.028 - 0.012 * k, z), (90 - 2, 0, rng.uniform(-20, 20))), rng, 0.27)
        p.cyl("Oak", 0.017, 0.17, 7, m=M((x, 0.0, z + 0.055), (84, 0, 0)))
    ob = p.finish()
    bake_ao(ob, others=(), ground=False, dist=0.25, rays=18)
    return [ob]


def press_board():
    """The board over the wide work door: FRANTOIO, with a spot of green on either side."""
    import buildings9 as B9
    p = Part("PressBoard")
    W, H, Z = 1.62, 0.36, 2.7
    p.box("Oak", (-W / 2, -0.06, Z), (W / 2, 0.0, Z + H), bevel=0.01)
    p.tone = 0.7
    for (x0, z0, x1, z1) in ((-W / 2, Z, W / 2, Z + 0.04), (-W / 2, Z + H - 0.04, W / 2, Z + H), (-W / 2, Z, -W / 2 + 0.04, Z + H), (W / 2 - 0.04, Z, W / 2, Z + H)):
        p.box("Oak", (x0, -0.085, z0), (x1, -0.05, z1), bevel=0.006)
    p.tone = None
    p.box("PressCream", (-W / 2 + 0.05, -0.066, Z + 0.05), (W / 2 - 0.05, -0.058, Z + H - 0.05))
    B9.letters(p, "FRANTOIO", 0.23, M((0, -0.067, Z + H / 2)), slot="PressInk", width=W - 0.46)
    for sx in (-1, 1):                                              # two olives and their leaves
        for (dx, dz, a) in ((0.0, 0.05, 50), (0.0, -0.05, -50), (0.05, 0.0, 0)):
            p.sphere("PressLeaf", (0.045, 0.006, 0.013), segs=8, rings=5, m=M((sx * (W / 2 - 0.13 + dx * 0.6), -0.07, Z + H / 2 + dz), (0, -sx * a, 0)))
        p.sphere("PressInk", (0.017, 0.012, 0.022), segs=8, rings=6, m=M((sx * (W / 2 - 0.15), -0.074, Z + H / 2)))
    ob = p.finish()
    bake_ao(ob, ground=False, dist=0.15, rays=16)
    return [ob]


PIECES = [
    Piece("press_mill", press_mill, "Olive mill: a basin of dressed blocks 2 m across, two stone wheels on edge and a push beam."),
    Piece("press_screw", press_screw, "Screw press for olive oil: oak posts and screw, a pile of pressing mats on a stone bed, a tub of oil."),
    Piece("press_mats", press_mats, "A pile of round pressing mats (fiscoli), two leaning on it. Back to the wall."),
    Piece("press_wheel", press_wheel, "A worn millstone leaning on the wall, wedged with two stones. Back to the wall."),
    Piece("press_hung", press_hung, "Three pressing mats hung on pegs, flat on the wall."),
    Piece("press_board", press_board, "Painted board FRANTOIO for over the wide door; its place in height is in the model."),
]


if __name__ == "__main__":
    out = C.run_group("press", PIECES)
    if out:
        C.render_group_sheet(PIECES, os.path.join(out, "press.jpg"), row_width=7.0, res=(1500, 900), samples=24)
