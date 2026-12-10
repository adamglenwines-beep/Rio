"""Borgo prop kit: lateen-rigged boats -- a sailing gozzo, a tartana and a leudo.

Run:  python3 tools/kit/props/boats_sail.py [--only leudo] [--render godot/screenshots/kit-boats]
Writes godot/kit/props/boats/<name>.glb and godot/data/kit_boats.json (its own manifest, so
kit_props.json is not touched). Reuses boat_gozzo.py for the gozzo hull (that file is not edited).

Every boat has three variant nodes (show one):
  Afloat   z=0 is the water; sail furled along the yard (moored / at anchor)
  Sailing  z=0 is the water; sail set and full of wind, sheeted to starboard
  Beached  z=0 is the ground; sail furled, hull on rollers, heeled a few degrees
The hull mesh and the furled rig are stored once and shared between nodes.

Sizes (checked, 10 Dec 2026):
- Leudo: from the restored leudo "Nuovo Aiuto di Dio" (1924, Sestri Levante): 15.10 m long
  excluding bowsprit, 5.30 m beam, 1.50 m draft. Mast raked forward (it doubled as a cargo
  derrick), strongly cambered deck, lateen main plus a jib on a bowsprit.
- Tartana: single mast with a big lateen sail, a bowsprit and a fore-sail. Made 13.5 m.
- Sailing gozzo: the 6.6 m gozzo hull with a short raked mast, lateen yard and a rudder.

Hull method: the same lofted-section surface as boat_gozzo.py, with parameters. Decked boats
get a cambered planked deck, bulwarks, wales, hatches and an outboard rudder with a tiller.
Sails use a new slot "Sail" (canvas; double-sided). Cloth seams are thin raised strips.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402
from common import M, Part, Piece, Vector, bake_ao, node, instance, mirror_x  # noqa: E402

C.MANIFEST = os.path.join(C.GODOT, "data", "kit_boats.json")
C.COLOURS.setdefault("Sail", ((0.86, 0.80, 0.68), 0.92, {}))
C.SLOT_NOTES["Sail"] = "canvas sail cloth (lateen sails and jibs); thin, draw double-sided"
GROUP = "boats"
RES = (1600, 1000) if "--final" in sys.argv else (960, 600)
SAMPLES = 40 if "--final" in sys.argv else 14


def ccw(prof):
    a = 0.0
    for i in range(len(prof)):
        x0, y0 = prof[i]
        x1, y1 = prof[(i + 1) % len(prof)]
        a += x0 * y1 - x1 * y0
    return prof if a > 0 else list(reversed(prof))


def rect(x0, x1, y0, y1, ch=0.0):
    if ch <= 0:
        return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
    return [(x0 + ch, y0), (x1 - ch, y0), (x1, y0 + ch), (x1, y1 - ch), (x1 - ch, y1), (x0 + ch, y1),
            (x0, y1 - ch), (x0, y0 + ch)]


def stations(n, s0, s1):
    out = []
    for i in range(n + 1):
        w = -1 + 2 * i / n
        s = math.sin(w * math.pi / 2)
        out.append(s0 + (s + 1) / 2 * (s1 - s0))
    return out


# =============================================================== decked hull

class Hull:
    def __init__(self, L, B, FB, DR, k2, k6b, k6s, BW, camber, planks=14, deadrise=0.35,
                 stem_head=0.6, stern_head=0.35, keel_w=0.09, ke=10, bow_p=1.9, stern_p=2.2):
        self.L, self.B, self.FB, self.DR = L, B, FB, DR
        self.k2, self.k6b, self.k6s = k2, k6b, k6s
        self.BW, self.camber, self.planks = BW, camber, planks
        self.deadrise, self.stem_head, self.stern_head = deadrise, stem_head, stern_head
        self.keel_w, self.ke, self.bow_p, self.stern_p = keel_w, ke, bow_p, stern_p
        self.TH = 0.05

    def sheer(self, s):
        return self.FB + self.k2 * s * s + (self.k6b if s < 0 else self.k6s) * s ** 6

    def half_beam(self, s):
        p = self.bow_p if s < 0 else self.stern_p
        return self.B / 2 * max(0.0, 1 - abs(s) ** p) ** 0.5

    def keel_z(self, s):
        end = self.sheer(-1.0 if s < 0 else 1.0)
        return end - (end + self.DR) * max(0.0, 1 - abs(s) ** self.ke) ** 0.5

    def P(self, s, u):
        b = self.half_beam(s)
        zk = self.keel_z(s)
        zs = self.sheer(s)
        H = zs - zk
        m = 1.35 + 1.25 * max(0.0, 1 - s * s) ** 1.5
        phi = u * math.pi / 2
        sx = math.sin(phi) ** (2 / m)
        cz = 1 - math.cos(phi) ** (2 / m)
        x = b * sx
        z = zk + H * cz
        z += self.deadrise * (x / (self.B / 2)) * (1 - u) ** 2 * max(0.0, 1 - s * s)
        return Vector((x, s * self.L / 2, z))

    def N(self, s, u):
        e = 1e-4
        ds = self.P(min(s + e, 1), u) - self.P(max(s - e, -1), u)
        du = self.P(s, min(u + e, 1)) - self.P(s, max(u - e, 0))
        n = ds.cross(du)
        if n.length < 1e-12:
            return Vector((0, 0, -1))
        return n.normalized()

    def Pin(self, s, u):
        return self.P(s, u) - self.N(s, u) * self.TH

    def u_at_z(self, s, z, inner=True):
        f = self.Pin if inner else self.P
        if f(s, 0).z >= z:
            return 0.0
        lo, hi = 0.0, 1.0
        for _ in range(32):
            mid = (lo + hi) / 2
            if f(s, mid).z < z:
                lo = mid
            else:
                hi = mid
        return lo

    def x_at_z(self, s, z, inner=True):
        f = self.Pin if inner else self.P
        return f(s, self.u_at_z(s, z, inner)).x

    def deck_edge_z(self, s):
        return self.sheer(s) - self.BW

    def deck_z(self, s, x):
        hb = self.B / 2
        xe = self.x_at_z(s, self.deck_edge_z(s))
        return self.deck_edge_z(s) + self.camber * max(0.0, xe * xe - x * x) / (hb * hb)

    def deck_centre(self, y):
        return self.deck_z(y / (self.L / 2), 0.0)


def girth_rows(planks):
    """Three rows per plank: the seam groove, the plank face, the plank's lower shoulder."""
    us = []
    for k in range(planks):
        a = k / planks
        w = 1 / planks
        if k == 0:
            us += [0.0, a + w * 0.5, a + w * 0.88]
        else:
            us += [a, a + w * 0.12, a + w * 0.88]
    us.append(1.0)
    return us


def outer_shell(h, p, wale_u=(0.86,)):
    import bmesh
    ss = stations(54, -0.997, 0.997)
    us = girth_rows(h.planks)
    seam = set(i for i, u in enumerate(us) if i > 0 and (i % 3 == 0) and u < 1.0)
    tmp = bmesh.new()
    lay = tmp.verts.layers.float.new("u")
    grid = []
    for s in ss:
        row = []
        for j, u in enumerate(us):
            q = h.P(s, u)
            if j in seam:
                q = q - h.N(s, u) * 0.008
            v = tmp.verts.new(q)
            v[lay] = u
            row.append(v)
        grid.append(row)
    for i in range(len(ss) - 1):
        for j in range(len(us) - 1):
            tmp.faces.new((grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]))
    geom = list(tmp.verts) + list(tmp.edges) + list(tmp.faces)
    bmesh.ops.bisect_plane(tmp, geom=geom, plane_co=(0, 0, 0.06), plane_no=(0, 0, 1))
    top = (h.planks - 1) / h.planks

    def mat(f):
        c = f.calc_center_median()
        if sum(v[lay] for v in f.verts) / len(f.verts) > top + 0.002:
            return "HullTrim"
        if c.z < 0.06:
            return "HullBottom"
        return "HullPaint"

    for f in tmp.faces:
        f.smooth = True
    p.add_bm("HullPaint", tmp, smooth=True, matfn=mat)
    # wales: heavy half-round strakes along the side
    ss2 = stations(60, -0.975, 0.975)
    for wu in wale_u:
        path = [h.P(s, wu) for s in ss2]
        hr = [(0.06 * math.sin(a), 0.06 * math.cos(a) - 0.01) for a in
              [-math.pi / 2 + math.pi * k / 6 for k in range(7)]]
        p.sweep("HullTrim", path, profile=ccw(hr), up=(0, 0, 1), smooth=True)


def bulwark_inside(h, p):
    ss = stations(48, -0.975, 0.975)
    rows = []
    for s in ss:
        u0 = h.u_at_z(s, h.deck_edge_z(s) - 0.02)
        rows.append([h.Pin(s, u0 + (1 - u0) * k / 4) for k in range(5)])
    p.grid("WoodPaint", rows, smooth=True, flip=True)
    # stanchions inside the bulwark
    for s in [-0.86 + 0.08 * k for k in range(23)]:
        u0 = h.u_at_z(s, h.deck_edge_z(s))
        a, b = h.Pin(s, u0), h.Pin(s, 1.0)
        n = -h.N(s, 0.95)
        path = [a + n * 0.04, b + n * 0.04]
        p.sweep("WoodPaint", path, profile=ccw(rect(-0.05, 0.05, -0.04, 0.04)), up=(0, 1, 0), smooth=False)


def cap_rail(h, p):
    ss = stations(56, -0.985, 0.985)
    path = [h.P(s, 1.0) for s in ss]
    p.sweep("Wood", path, profile=ccw(rect(0.0, 0.05, -h.TH - 0.08, 0.03, 0.01)), up=(0, 0, 1), smooth=False)


def deck(h, p, rng):
    """Cambered planked deck (starboard half), each plank its own shade."""
    s0, s1 = -0.985, 0.985
    ss = stations(30, s0, s1)
    bw, gap = 0.15, 0.008
    hb = h.B / 2
    edges = [(s, h.x_at_z(s, h.deck_edge_z(s))) for s in ss]
    k = 0
    while True:
        xa = gap / 2 + k * (bw + gap)
        if xa > hb:
            break
        xb = xa + bw
        rows = []
        for s, xe in edges:
            a, b = min(xa, xe), min(xb, xe)
            if b - a < 0.004:
                a = b = xe
            y = s * h.L / 2
            rows.append([(a, y, h.deck_z(s, a)), (b, y, h.deck_z(s, b))])
        p.tone = rng.uniform(0.86, 1.1)
        p.grid("Wood", rows, smooth=False, flip=True)
        k += 1
    p.tone = None
    # dark gap under the planks so the seams read
    rows = []
    for s, xe in edges:
        y = s * h.L / 2
        rows.append([(0.0, y, h.deck_z(s, 0.0) - 0.01), (xe, y, h.deck_edge_z(s) - 0.01)])
    p.tone = 0.35
    p.grid("Wood", rows, smooth=False, flip=True)
    p.tone = None


def keel_and_stems(h, p):
    ss = stations(80, -0.9995, 0.9995)
    path = [Vector((0.0, s * h.L / 2, h.keel_z(s))) for s in ss]
    bow_top = Vector((0.0, -h.L / 2, h.sheer(-1.0)))
    stern_top = Vector((0.0, h.L / 2, h.sheer(1.0)))
    sh = h.stem_head
    head = [bow_top + Vector((0, -0.12 * sh * t * t, sh * t)) for t in (1.0, 0.8, 0.6, 0.4, 0.2)]
    tail = [stern_top + Vector((0, 0.05 * t, h.stern_head * t)) for t in (0.33, 0.66, 1.0)]
    path = head + path + tail
    q = Part("tmp")
    w = h.keel_w
    q.sweep("HullTrim", path, profile=ccw(rect(-w, w, -0.03, 0.16, 0.02)), up=(1, 0, 0), smooth=False)
    q.sphere("HullTrim", (w * 1.1, w, w * 0.7), segs=8, rings=4, m=M(head[0] + Vector((0, -0.05, 0.0))))

    def mat(f):
        return "HullBottom" if f.calc_center_median().z < 0.06 else "HullTrim"

    p.add_bm("HullTrim", q.bm, matfn=mat)


def slab_yz(p, mat, outline, t):
    """Flat piece: polygon in the YZ plane (list of (y, z)), thickness t centred on x=0."""
    n = len(outline)
    verts = [(-t / 2, y, z) for (y, z) in outline] + [(t / 2, y, z) for (y, z) in outline]
    faces = [tuple(range(n)), tuple(n + i for i in reversed(range(n)))]
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, n + j, n + i))
    a = 0.0
    for i in range(n):
        y0, z0 = outline[i]
        y1, z1 = outline[(i + 1) % n]
        a += y0 * z1 - y1 * z0
    if a < 0:   # keep faces outward
        faces = [tuple(reversed(f)) for f in faces]
    p.add(mat, verts, faces, smooth=False)


def rudder(h, p, s_from=0.86, width=0.75, tiller=2.2, gap=0.06):
    """Outboard rudder on the sternpost, blade wider at the foot, tiller over the deck."""
    pts = []
    for k in range(9):
        s = s_from + (0.9995 - s_from) * k / 8
        pts.append((s * h.L / 2 + gap, h.keel_z(s)))
    top = (h.L / 2 + gap + 0.05, h.sheer(1.0) + 0.25)
    pts.append(top)
    aft = []
    for (y, z) in reversed(pts[:-1]):
        f = max(0.0, min(1.0, (h.sheer(1.0) - z) / (h.sheer(1.0) + h.DR)))
        aft.append((y + 0.1 + width * f ** 0.6, z))
    outline = [(pts[0][0], pts[0][1] - 0.02)] + pts[1:] + [(top[0] + 0.12, top[1])] + aft
    slab_yz(p, "HullTrim", outline, 0.07 if width < 0.5 else 0.11)
    # tiller: forward and a little down
    a = Vector((0, top[0] + 0.04, top[1] - 0.05))
    b = Vector((0, top[0] - tiller, top[1] - 0.18))
    p.sweep("Wood", [a, (a + b) / 2 + Vector((0, 0, 0.04)), b], radius=lambda t: 0.055 - 0.02 * t, segs=8)
    # pintle straps
    for f in (0.3, 0.6):
        s = 0.86 + 0.13 * f
        z = h.keel_z(s) * (1 - f) + h.sheer(1.0) * f
        p.box("Iron", (-0.07, s * h.L / 2 + 0.05, z - 0.03), (0.07, s * h.L / 2 + 0.3, z + 0.03))


def hatch(p, y0, y1, half_w, zd, rng, cover=True):
    """Raised coaming with a planked cover (on the deck centreline, deck height zd)."""
    ch = 0.32
    t = 0.08
    p.box("WoodPaint", (-half_w, y0, zd - 0.05), (half_w, y0 + t, zd + ch), bevel=0.015)
    p.box("WoodPaint", (-half_w, y1 - t, zd - 0.05), (half_w, y1, zd + ch), bevel=0.015)
    p.box("WoodPaint", (-half_w, y0, zd - 0.05), (-half_w + t, y1, zd + ch), bevel=0.015)
    p.box("WoodPaint", (half_w - t, y0, zd - 0.05), (half_w, y1, zd + ch), bevel=0.015)
    if cover:
        n = int((y1 - y0 - 2 * t) / 0.42)
        bw = (y1 - y0 - 2 * t) / n
        for i in range(n):
            ya = y0 + t + i * bw
            p.tone = rng.uniform(0.85, 1.1)
            p.box("Wood", (-half_w + t, ya + 0.006, zd + ch - 0.06), (half_w - t, ya + bw - 0.006, zd + ch - 0.005),
                  bevel=0.01)
        p.tone = None
        # tarpaulin battens
        p.box("Iron", (-half_w - 0.01, y0 + 0.03, zd + ch - 0.07), (-half_w + 0.01, y1 - 0.03, zd + ch - 0.02))
        p.box("Iron", (half_w - 0.01, y0 + 0.03, zd + ch - 0.07), (half_w + 0.01, y1 - 0.03, zd + ch - 0.02))


def windlass(p, y, zd, w):
    """Hand windlass (argano) between two bitts, across the deck."""
    for x in (-w / 2, w / 2):
        p.box("Wood", (x - 0.09, y - 0.11, zd - 0.05), (x + 0.09, y + 0.11, zd + 0.75), bevel=0.02)
    p.cyl("Wood", 0.13, w - 0.2, 12, m=M((-(w - 0.2) / 2, y, zd + 0.5), (0, 90, 0)))
    for k in range(3):
        x = -0.3 + 0.3 * k
        p.cyl("Iron", 0.135, 0.04, 12, m=M((x, y, zd + 0.5), (0, 90, 0)))
    # bars resting in the holes
    p.box("Wood", (-0.03, y - 0.6, zd + 0.48), (0.03, y + 0.02, zd + 0.53), m=M((0.45, 0, 0), (0, 0, 8)))


def bitts(p, y, zd, x=0.35):
    for xx in (-x, x):
        p.box("Wood", (xx - 0.08, y - 0.08, zd - 0.05), (xx + 0.08, y + 0.08, zd + 0.55), bevel=0.02)
    p.box("Wood", (-x - 0.1, y - 0.04, zd + 0.38), (x + 0.1, y + 0.04, zd + 0.48), bevel=0.01)


# =============================================================== lateen rig

def lerp(a, b, t):
    return a + (b - a) * t


class Rig:
    """Lateen main (and optional jib). All in boat coordinates, bow -Y."""

    def __init__(self, mast_foot, mast_h, rake_deg, yard_len, tack, mast_r=0.13, yard_r=0.11,
                 clew_set=None, swing_deg=8.0, bowsprit=None, jib_clew=None, shrouds=None,
                 billow=0.085, seam=0.7):
        self.foot = Vector(mast_foot)
        r = math.radians(rake_deg)
        self.mast_h = mast_h
        self.top = self.foot + Vector((0, -math.sin(r), math.cos(r))) * mast_h
        self.mast_r, self.yard_r = mast_r, yard_r
        self.hoist = self.top + Vector((0, -mast_r * 1.6, -0.35))
        self.tack_pt = Vector(tack)
        self.yard_len = yard_len
        self.clew_set = Vector(clew_set) if clew_set else None
        self.swing = math.radians(swing_deg)
        self.bowsprit = bowsprit          # (start Vector, end Vector, radius)
        self.jib_clew = Vector(jib_clew) if jib_clew else None
        self.shrouds = shrouds or []      # list of deck anchor points (starboard side; mirrored)
        self.billow, self.seam = billow, seam

    def yard_ends(self, set_sail):
        """Front (tack) end and aft (peak) end of the yard. Sailing: swung about the mast."""
        F = self.tack_pt.copy()
        d = (self.hoist - F).normalized()
        A = F + d * self.yard_len
        if set_sail:
            # swing the yard about the mast axis so it follows the sail out to starboard
            ax = (self.top - self.foot).normalized()
            from mathutils import Matrix
            R = Matrix.Rotation(-self.swing, 4, ax)
            piv = self.foot
            F = piv + R.to_3x3() @ (F - piv)
            A = piv + R.to_3x3() @ (A - piv)
        return F, A

    # ---------------------------------------------------------- spars
    def mast(self, p):
        path = [lerp(self.foot - Vector((0, 0, 0.2)), self.top, t / 8) for t in range(9)]
        p.sweep("Wood", path, radius=lambda t: self.mast_r * (1 - 0.35 * t ** 1.5), segs=12)
        # masthead block with sheave cheeks
        d = (self.top - self.foot).normalized()
        c = self.top - d * 0.35
        p.sweep("Wood", [c - d * 0.3, c + d * 0.3], profile=ccw(rect(-0.12, 0.12, -0.09, 0.09, 0.02)),
                up=(1, 0, 0), smooth=False)
        p.sphere("Wood", 0.09, segs=8, rings=4, m=M(self.top + d * 0.02))
        # mast partner wedge ring at deck
        p.cyl("Wood", self.mast_r * 1.5, 0.12, 12, m=M(self.foot), r2=self.mast_r * 1.15)

    def yard(self, p, F, A):
        L = (A - F).length
        d = (A - F).normalized()

        def rad(t):
            return self.yard_r * (0.45 + 0.55 * math.sin(math.pi * min(1.0, max(0.0, t))) ** 0.7)

        path = [F + d * (L * k / 20) for k in range(21)]
        p.sweep("Wood", path, radius=rad, segs=8)
        # the yard is two spars overlapped and lashed (the carro and the penna)
        side = d.cross(Vector((0, 0, 1)))
        if side.length < 1e-6:
            side = Vector((1, 0, 0))
        side.normalize()
        up = side.cross(d).normalized()
        a0, a1 = 0.33, 0.58
        path2 = [F + d * (L * (a0 + (a1 - a0) * k / 8)) + up * self.yard_r * 1.35 for k in range(9)]
        p.sweep("Wood", path2, radius=lambda t: self.yard_r * 0.75 * (0.5 + 0.5 * math.sin(math.pi * t)), segs=8)
        for k in range(5):
            t = a0 + 0.03 + (a1 - a0 - 0.06) * k / 4
            c = F + d * (L * t) + up * self.yard_r * 0.65
            ring = [c + (side * math.cos(a) * self.yard_r * 1.25 + up * math.sin(a) * self.yard_r * 2.1)
                    for a in [2 * math.pi * j / 10 for j in range(10)]]
            p.sweep("Rope", ring, radius=0.018, segs=4, closed=True, caps=False)
        return side, up

    # ---------------------------------------------------------- sails
    def sail_surface(self, p, F, A, Cw, billow_dir_x=1.0, nt=40, nv=16, inset=0.25, seams=True,
                     bolt=True):
        """Triangular sail: luff laced along F..A, clew at Cw, bellied to +x."""
        L0 = F + (A - F).normalized() * inset
        L1 = A - (A - F).normalized() * inset
        n = (L1 - L0).cross(Cw - L0).normalized()
        if n.x * billow_dir_x < 0:
            n = -n
        span = max((L1 - L0).length, (Cw - L0).length)
        D = self.billow * span

        def flat(t, v):
            return lerp(lerp(L0, L1, t), Cw, v)

        def bil(t, v):
            return D * math.sin(math.pi * t) ** 0.55 * math.sin(math.pi * min(1.0, v) ** 0.85) * (1 - 0.25 * v)

        def S(t, v, off=0.0):
            return flat(t, v) + n * (bil(t, v) + off)

        verts, faces = [], []
        idx = {}
        for j in range(nv + 1):
            v = j / nv
            cols = nt if j < nv else 0
            for i in range(cols + 1):
                t = i / nt if cols else 0.5
                idx[(i, j)] = len(verts)
                verts.append(S(t, v))
        for j in range(nv):
            for i in range(nt):
                if j + 1 < nv:
                    faces.append((idx[(i, j)], idx[(i + 1, j)], idx[(i + 1, j + 1)], idx[(i, j + 1)]))
                else:
                    faces.append((idx[(i, j)], idx[(i + 1, j)], idx[(0, nv)]))
        p.add("Sail", verts, faces, smooth=True)
        # cloth seams parallel to the leech, raised a little on both faces
        if seams:
            import mathutils
            e1 = (L1 - L0).normalized()
            e2 = (Cw - L0) - e1 * (Cw - L0).dot(e1)
            e2.normalize()

            def to2(q):
                r = q - L0
                return (r.dot(e1), r.dot(e2))

            def inv(q2):
                """flat 2D point -> (t, v) of the sail map."""
                c2 = to2(Cw)
                l0 = (0.0, 0.0)
                l1 = to2(L1)
                dx, dy = q2[0] - c2[0], q2[1] - c2[1]
                # ray from clew through q hits the luff (y=0 line in this basis)
                if abs(dy) < 1e-9:
                    return None
                k = -c2[1] / dy
                xl = c2[0] + k * dx
                t = (xl - l0[0]) / (l1[0] - l0[0])
                v = 1 - 1 / k
                return t, v

            leech = (to2(Cw)[0] - to2(L1)[0], to2(Cw)[1] - to2(L1)[1])
            ln = math.hypot(*leech)
            ld = (leech[0] / ln, leech[1] / ln)
            perp = (ld[1], -ld[0])
            # walk seams across the sail from the leech towards the tack
            pL1 = to2(L1)
            for k in range(1, 60):
                off = k * self.seam
                # base point on the luff line at distance along -e1
                base = (pL1[0] - off / max(abs(perp[0]), 0.2), 0.0)
                if base[0] < 0.3:
                    break
                pts = []
                for m in range(0, 41):
                    q2 = (base[0] + ld[0] * ln * 1.6 * m / 40, base[1] + ld[1] * ln * 1.6 * m / 40)
                    r = inv(q2)
                    if r is None:
                        break
                    t, v = r
                    if not (0.0 <= t <= 1.0 and 0.0 <= v <= 0.985):
                        break
                    pts.append((t, v))
                if len(pts) < 3:
                    continue
                for side in (1, -1):
                    rows = []
                    for (t, v) in pts:
                        c = S(t, v, 0.01 * side)
                        tng = (S(min(t + 0.01, 1), v) - S(t, v))
                        w = tng.cross(n).normalized() if tng.length > 1e-6 else Vector((1, 0, 0))
                        rows.append([c - w * 0.022, c + w * 0.022])
                    p.tone = 0.82
                    p.grid("Sail", rows, smooth=False, flip=(side < 0))
                    p.tone = None
        if bolt:
            foot = [S(0.0, j / 24) for j in range(25)]
            leech_pts = [S(1.0, j / 24) for j in range(25)]
            p.sweep("Rope", foot, radius=0.016, segs=5)
            p.sweep("Rope", leech_pts, radius=0.016, segs=5)
            # lacing along the luff
            for i in range(0, nt + 1, 2):
                q = S(i / nt, 0.0)
                p.sphere("Rope", 0.03, segs=6, rings=3, m=M(q))
        return S

    def furled(self, p, F, A, side, up, seed=3):
        """Sail bundled under the yard, lashed with gaskets."""
        rng = random.Random(seed)
        d = (A - F).normalized()
        L = (A - F).length
        off = Vector((rng.uniform(0, 9), rng.uniform(0, 9), 0))

        kscale = (L / 7.0) ** 0.5

        def r(t):
            return kscale * (0.05 + 0.15 * math.sin(math.pi * min(1, max(0, (t - 0.04) / 0.92))) ** 0.6)

        n = 44
        rows = []
        segs = 10
        for i in range(n + 1):
            t = i / n
            c = F + d * (L * (0.03 + 0.94 * t)) - up * (self.yard_r + r(t) * 0.55)
            row = []
            for k in range(segs):
                a = 2 * math.pi * k / segs
                bump = 1 + 0.18 * C.noise.noise(Vector((t * 14, a * 1.3, 0)) + off)
                row.append(c + side * math.cos(a) * r(t) * bump * 0.85 + up * math.sin(a) * r(t) * bump)
            rows.append(row)
        cols = [[rows[i][k] for i in range(len(rows))] for k in range(segs)]
        p.grid("Sail", cols, close_u=True, smooth=True, flip=True)
        # gaskets
        k = 0.06
        while k < 0.95:
            t = k
            c = F + d * (L * (0.03 + 0.94 * t))
            rr = r(t)
            mid = c - up * (self.yard_r + rr * 0.55)
            ring = [mid + side * math.cos(a) * (rr * 0.88 + 0.012) + up * math.sin(a) * (rr * 0.65 + self.yard_r + 0.02)
                    + up * (self.yard_r * 0.35)
                    for a in [2 * math.pi * j / 10 for j in range(10)]]
            p.sweep("Rope", ring, radius=0.011, segs=4, closed=True, caps=False)
            k += 0.09

    def furled_tube_fix(self, p):
        pass

    # ---------------------------------------------------------- rigging
    def line(self, p, a, b, sag=0.0, r=0.012, n=6):
        pts = []
        for k in range(n + 1):
            t = k / n
            q = lerp(a, b, t) - Vector((0, 0, sag * 4 * t * (1 - t)))
            pts.append(q)
        p.sweep("Rope", pts, radius=r, segs=4)

    def block(self, p, at, r=0.07):
        p.sphere("Wood", (r, r * 0.7, r * 1.25), segs=6, rings=4, m=M(at))

    def standing(self, p):
        d = (self.top - self.foot).normalized()
        hd = self.top - d * 0.55
        for a in self.shrouds:
            for sx in (1, -1):
                anc = Vector((a.x * sx, a.y, a.z))
                dead = anc + (hd - anc).normalized() * 0.6
                self.line(p, Vector((hd.x + 0.08 * sx, hd.y, hd.z)), dead, r=0.016, n=2)
                # deadeyes and lanyard
                p.cyl("Wood", 0.07, 0.05, 8, m=M(dead) @ (hd - anc).to_track_quat("Z", "Y").to_matrix().to_4x4())
                self.line(p, dead, anc, r=0.01, n=1)
        if self.bowsprit:
            s0, s1, br = self.bowsprit
            dd = (s1 - s0)
            p.sweep("Wood", [s0 + dd * (k / 6) for k in range(7)], radius=lambda t: br * (1 - 0.4 * t), segs=8)
            # forestay to the masthead, bobstay to the stem
            self.line(p, s1, hd + Vector((0, -0.05, 0)), r=0.014, n=2)

    def running(self, p, F, A, set_sail, clew=None, stem=None, stern_q=None):
        # halyard: hoist point -> masthead -> tackle down aft of the mast
        self.block(p, self.hoist)
        aft = self.foot + Vector((0.45, 0.9, 0.45))
        self.line(p, self.hoist, self.top - Vector((0, 0, 0.1)), r=0.02, n=1)
        self.line(p, self.top + Vector((0, 0.1, -0.2)), aft, r=0.02, n=2)
        self.block(p, aft + Vector((0, 0, 0.12)))
        # tack line to the stem head
        if stem is not None:
            self.line(p, F, stem, r=0.018, n=2)
        # brace from the peak to the quarter (orza / ostino)
        if stern_q is not None:
            self.line(p, A, stern_q, sag=0.3, r=0.012, n=10)
            self.line(p, A, Vector((-stern_q.x, stern_q.y, stern_q.z)), sag=0.4, r=0.012, n=10)
        if set_sail and clew is not None and stern_q is not None:
            self.block(p, clew + Vector((0, 0.05, -0.1)), r=0.06)
            self.line(p, clew, Vector((stern_q.x, stern_q.y - 0.3, stern_q.z)), sag=0.05, r=0.016, n=4)

    def jib_set(self, p, S_dir=1.0):
        s0, s1, br = self.bowsprit
        d = (self.top - self.foot).normalized()
        hd = self.top - d * 0.55
        head = lerp(s1, hd, 0.78)
        tack = s1 + (hd - s1).normalized() * 0.25
        old = self.billow
        self.billow = 0.07
        # luff along the forestay: reuse the lateen surface with the stay as the "luff"
        S = self.sail_surface(p, tack, head, self.jib_clew, billow_dir_x=S_dir, nt=18, nv=10, inset=0.05,
                              seams=True, bolt=True)
        self.billow = old
        self.line(p, self.jib_clew, Vector((self.jib_clew.x + 0.6, self.jib_clew.y + 2.0, self.foot.z + 0.6)),
                  sag=0.05, r=0.013, n=3)

    def jib_furled(self, p):
        s0, s1, br = self.bowsprit
        d = (s1 - s0)
        c0 = s0 + d * 0.15
        c1 = s1 - d * 0.04
        rows = []
        for i in range(17):
            t = i / 16
            c = lerp(c0, c1, t) + Vector((0, 0, br + 0.09 * math.sin(math.pi * t) ** 0.5))
            r = 0.04 + 0.08 * math.sin(math.pi * t) ** 0.6
            rows.append([c + Vector((math.cos(a) * r, 0, math.sin(a) * r * 0.8))
                         for a in [2 * math.pi * k / 8 for k in range(8)]])
        cols = [[rows[i][k] for i in range(len(rows))] for k in range(8)]
        p.grid("Sail", cols, close_u=True, smooth=True, flip=True)
        for k in range(4):
            t = 0.15 + 0.22 * k
            c = lerp(c0, c1, t)
            rr = 0.04 + 0.08 * math.sin(math.pi * t) ** 0.6 + br
            ring = [c + Vector((math.cos(a) * rr, 0, math.sin(a) * rr * 0.9 + 0.06))
                    for a in [2 * math.pi * j / 8 for j in range(8)]]
            p.sweep("Rope", ring, radius=0.012, segs=4, closed=True, caps=False)


def closed_tube_rows(rows):
    """grid() over rows of rings wants rings closed: append first point to each ring."""
    return [r + [r[0]] for r in rows]


# =============================================================== boats

def sail_ao_fix(ob):
    """The baked AO speckles the thin sail (rays catch the seam strips a centimetre away).
    Sail cloth gets flat AO 1.0; seam strips (narrow faces) keep a darker 0.8 so they read."""
    me = ob.data
    attr = me.color_attributes.get("AO")
    if attr is None:
        return
    sail_idx = [i for i, m in enumerate(me.materials) if m and m.name.startswith("Sail")]
    vals = [0.0] * (4 * len(me.loops))
    attr.data.foreach_get("color", vals)
    for poly in me.polygons:
        if poly.material_index not in sail_idx:
            continue
        vs = [me.vertices[v].co for v in poly.vertices]
        e = min((vs[i] - vs[(i + 1) % len(vs)]).length for i in range(len(vs)))
        a = 0.8 if (len(vs) == 4 and e < 0.06) else 1.0
        for li in poly.loop_indices:
            vals[4 * li:4 * li + 3] = [a, a, a]
    attr.data.foreach_set("color", vals)


def beached(roots_shared, keel_low, roll_deg, parent, roller_y, width):
    roll = math.radians(roll_deg)
    roller_top = 0.22
    mtx = M((0.0, 0.0, roller_top - keel_low * math.cos(roll)), (0, roll_deg, 0))
    for src, name in roots_shared:
        instance(src, name, parent, mtx)
    p = Part("Rollers")
    rng = random.Random(4)
    for y in roller_y:
        p.cyl("Wood", 0.11, width, 12, m=M((-width / 2, y + rng.uniform(-0.05, 0.05), 0.11), (0, 90, rng.uniform(-4, 4))))
    # props under the low bilge
    for y in (roller_y[0] * 0.5, roller_y[-1] * 0.5):
        p.box("Wood", (-0.06, -0.06, 0), (0.06, 0.06, width * 0.42), bevel=0.01, m=M((width * 0.36, y, 0.0), (0, -20, 0)))
    ob = p.finish(parent=parent, name="Beached_rollers")
    bake_ao(ob, dist=0.3)


def finish_three(name, hull_ob, rig_furled_ob, rig_set_ob, beach, extra_afloat=None):
    af = node("Afloat")
    hull_ob.parent = af
    hull_ob.name = "Afloat_boat"
    rig_furled_ob.parent = af
    rig_furled_ob.name = "Afloat_rig"
    if extra_afloat:
        for o in extra_afloat:
            o.parent = af
    sa = node("Sailing")
    instance(hull_ob, "Sailing_boat", sa)
    rig_set_ob.parent = sa
    rig_set_ob.name = "Sailing_rig"
    if extra_afloat:
        for o in extra_afloat:
            instance(o, "Sailing_" + o.name.split("_", 1)[-1], sa)
    be = node("Beached")
    beach([(hull_ob, "Beached_boat"), (rig_furled_ob, "Beached_rig")], be)
    return [af, sa, be]


# ---------------------------------------------------------------- leudo

def leudo_hull():
    return Hull(L=15.1, B=5.3, FB=1.05, DR=1.45, k2=0.32, k6b=0.62, k6s=0.38, BW=0.42, camber=0.73,
                planks=16, deadrise=0.35, stem_head=0.75, stern_head=0.45, keel_w=0.11, ke=12,
                bow_p=1.85, stern_p=2.05)


def leudo_rig(h):
    yd = -0.2 * h.L / 2
    foot = Vector((0, yd, h.deck_centre(yd)))
    stem = Vector((0, -h.L / 2 - 0.1, h.sheer(-1) + 0.35))
    return Rig(mast_foot=foot, mast_h=8.6, rake_deg=10, yard_len=1.12 * h.L,
               tack=(0, -h.L / 2 - 0.55, h.sheer(-1) + 1.6), mast_r=0.17, yard_r=0.13,
               clew_set=(1.9, h.L / 2 - 1.2, h.deck_centre(h.L / 2 - 1.2) + 1.5), swing_deg=7,
               bowsprit=(Vector((0, -h.L / 2 + 0.9, h.sheer(-1) - 0.05)),
                         Vector((0, -h.L / 2 - 3.6, h.sheer(-1) + 0.55)), 0.1),
               jib_clew=(1.5, yd - 2.4, h.deck_centre(yd - 2.4) + 1.7),
               shrouds=[Vector((h.half_beam(-0.16) - 0.05, yd + 1.0, h.sheer(-0.16) + 0.02)),
                        Vector((h.half_beam(-0.08) - 0.05, yd + 1.7, h.sheer(-0.08) + 0.02))],
               billow=0.08, seam=0.75), stem


def light_barrel(p, m, rng, H=0.9, rb=0.31, re=0.26):
    """Deck-cargo barrel, light: one lathe body (shaded stave by stave), two iron hoop pairs
    and a head. About 400 triangles (resources.barrel_into is ~5,500: fine for a market,
    too heavy for ten on a boat)."""
    segs = 14
    prof = []
    for j in range(9):
        z = H * j / 8
        t = 2 * z / H - 1
        prof.append((re + (rb - re) * (1 - t * t), z))
    base = p.tone
    p.tone = rng.uniform(0.85, 1.05)
    p.lathe("Wood", prof, segs=segs, m=m, rfn=lambda i, j, a, r: r * (1.0 + 0.012 * ((i * 7) % 3 - 1)))
    p.tone = base
    for z in (0.07, 0.2, H - 0.2, H - 0.07):
        t = 2 * z / H - 1
        r = re + (rb - re) * (1 - t * t)
        p.cyl("Iron", r + 0.006, 0.035, segs, m=m @ M((0, 0, z - 0.017)), cap=(False, False))
    p.cyl("Wood", re - 0.01, 0.02, segs, m=m @ M((0, 0, H - 0.04)), cap=(False, True))


def light_sack(p, m, rng, Lx=0.8, R=0.22):
    def deform(d):
        return 1.0 + 0.08 * C.noise.noise(d * 3 + Vector((rng.random() * 9, 0, 0)))
    p.sphere("Cloth", (Lx / 2, R, R * 0.75), segs=10, rings=6, m=m @ M((0, 0, R * 0.7)), deform=deform)


def leudo_cargo(h, p, rng):
    yh0, yh1 = -0.2, 2.3
    hatch(p, yh0, yh1, 1.05, h.deck_centre((yh0 + yh1) / 2) - 0.02, rng)
    windlass(p, -h.L / 2 + 2.9, h.deck_centre(-h.L / 2 + 2.9), 1.7)
    bitts(p, h.L / 2 - 1.6, h.deck_centre(h.L / 2 - 1.6))
    # barrels of wine/oil lashed along the side decks, two rows aft of the hatch
    k = 0
    for row, y0 in enumerate((2.8, 3.75)):
        for x in (-1.6, -0.75, 0.75, 1.6):
            zd = h.deck_z(y0 / (h.L / 2), abs(x))
            light_barrel(p, M((x, y0 + rng.uniform(-0.05, 0.05), zd - 0.02), (rng.uniform(-3, 3), 0, rng.uniform(0, 90))), rng)
            k += 1
    # sacks forward of the hatch
    for i, (x, y) in enumerate([(-1.2, -1.2), (-0.4, -1.25), (0.5, -1.2), (1.25, -1.15)]):
        zd = h.deck_z(y / (h.L / 2), abs(x))
        light_sack(p, M((x, y, zd), (0, 0, 90 + rng.uniform(-8, 8))), rng)
    # cargo derrick tackle hanging from the masthead
    C.rope_coil_into(p, M((1.1, 4.9, h.deck_z(4.9 / (h.L / 2), 1.1))), r_out=0.28, turns=3, rope_r=0.018, seed=5)
    C.rope_coil_into(p, M((-1.0, -5.3, h.deck_z(-5.3 / (h.L / 2), 1.0))), r_out=0.26, turns=3, rope_r=0.018, seed=6)


def decked_hull_mesh(h, name, cargo, rng, wales=(0.86,)):
    half = Part(name)
    outer_shell(h, half, wales)
    bulwark_inside(h, half)
    cap_rail(h, half)
    deck(h, half, rng)
    mirror_x(half)
    keel_and_stems(h, half)
    rudder(h, half)
    cargo(h, half, rng)
    return half.finish(name=name)


def rig_meshes(h, rig, stem, name, stern_q, jib=True, seed=3):
    # furled
    p = Part(name + "_rig_furled")
    rig.mast(p)
    F, A = rig.yard_ends(False)
    side, up = rig.yard(p, F, A)
    rig.furled(p, F, A, side, up, seed=seed)
    rig.standing(p)
    rig.running(p, F, A, False, stem=stem, stern_q=stern_q)
    if jib and rig.bowsprit:
        rig.jib_furled(p)
    furled = p.finish(name=name + "_rig_furled")
    # set
    p = Part(name + "_rig_set")
    rig.mast(p)
    F, A = rig.yard_ends(True)
    rig.yard(p, F, A)
    rig.sail_surface(p, F, A, rig.clew_set)
    rig.standing(p)
    rig.running(p, F, A, True, clew=rig.clew_set, stem=stem, stern_q=stern_q)
    if jib and rig.bowsprit:
        rig.jib_set(p)
    sset = p.finish(name=name + "_rig_set")
    return furled, sset


def build_decked(h, rig, stem, name, cargo, preview, wales=(0.86,), roll=3.5):
    rng = random.Random(21)
    for k, v in preview.items():
        C.set_preview_colour(k, v)
    hull_ob = decked_hull_mesh(h, name, cargo, rng, wales)
    bake_ao(hull_ob, ground=False, dist=0.8, rays=20)
    sq = Vector((h.half_beam(0.86) - 0.1, 0.86 * h.L / 2, h.sheer(0.86) + 0.05))
    furled, sset = rig_meshes(h, rig, stem, name, sq)
    for o in (furled, sset):
        bake_ao(o, ground=False, dist=0.3, rays=12)
        sail_ao_fix(o)

    def beach(shared, parent):
        keel_low = min(h.keel_z(s) for s in (-0.45, 0.45)) - 0.03
        beached(shared, keel_low, roll, parent, (-0.3 * h.L, 0.0, 0.3 * h.L), h.B * 1.05)

    return finish_three(name, hull_ob, furled, sset, beach)


def leudo():
    h = leudo_hull()
    rig, stem = leudo_rig(h)
    return build_decked(h, rig, stem, "Leudo", leudo_cargo,
                        {"Wood": (0.60, 0.44, 0.28), "HullPaint": (0.15, 0.16, 0.17),
                         "HullTrim": (0.80, 0.74, 0.62), "WoodPaint": (0.62, 0.22, 0.14),
                         "HullBottom": (0.48, 0.14, 0.09)}, wales=(0.8, 0.9))


# ---------------------------------------------------------------- tartana

def tartana_hull():
    return Hull(L=13.5, B=4.3, FB=1.0, DR=1.3, k2=0.3, k6b=0.5, k6s=0.32, BW=0.38, camber=0.35,
                planks=15, deadrise=0.45, stem_head=0.55, stern_head=0.4, keel_w=0.1, ke=11,
                bow_p=1.75, stern_p=1.95)


def tartana_rig(h):
    yd = -0.06 * h.L / 2
    foot = Vector((0, yd, h.deck_centre(yd)))
    stem = Vector((0, -h.L / 2 - 0.1, h.sheer(-1) + 0.3))
    return Rig(mast_foot=foot, mast_h=10.2, rake_deg=4, yard_len=1.3 * h.L,
               tack=(0, -h.L / 2 - 1.0, h.sheer(-1) + 1.5), mast_r=0.16, yard_r=0.12,
               clew_set=(2.0, h.L / 2 - 0.9, h.deck_centre(h.L / 2 - 0.9) + 1.4), swing_deg=8,
               bowsprit=(Vector((0, -h.L / 2 + 0.8, h.sheer(-1) - 0.05)),
                         Vector((0, -h.L / 2 - 4.2, h.sheer(-1) + 0.45)), 0.09),
               jib_clew=(1.4, yd - 3.2, h.deck_centre(yd - 3.2) + 1.5),
               shrouds=[Vector((h.half_beam(0.0) - 0.05, yd + 0.9, h.sheer(0.0) + 0.02)),
                        Vector((h.half_beam(0.08) - 0.05, yd + 1.6, h.sheer(0.08) + 0.02)),
                        Vector((h.half_beam(0.16) - 0.05, yd + 2.3, h.sheer(0.16) + 0.02))],
               billow=0.085, seam=0.7), stem


def net_heap_into(p, m, rng, scale=1.0, seed=1):
    """Heap of drift net on deck: rope core under net mesh, a cork float line over it."""
    from harbour import NET_UV
    segs, rings = 20, 7
    off = Vector((seed * 7.1, seed * 3.3, 0))
    for (sc, lift, mat, uv_on) in ((0.92, 0.0, "Rope", False), (1.0, 0.03, "Net", True), (1.05, 0.06, "Net", True)):
        rows, uvs = [], []
        for i in range(segs):
            a = 2 * math.pi * i / segs
            row, uvr = [], []
            for j in range(rings + 1):
                t = 1 - j / rings
                rx, ry = 0.75 * scale * sc * t, 0.55 * scale * sc * t
                x, y = rx * math.cos(a), ry * math.sin(a)
                n = C.noise.noise(Vector((x * 4, y * 4, 0)) + off)
                hgt = 0.34 * scale * sc * (1 - t * t) ** 0.9 + 0.05 * n * (1 - t) + lift * (1 - t ** 4)
                row.append(m @ Vector((x * (1 + 0.12 * n), y * (1 + 0.12 * n), max(hgt, 0.0) + 0.004)))
                uvr.append((x * NET_UV + a, y * NET_UV + j))
            rows.append(row)
            uvs.append(uvr)
        p.grid(mat, rows, close_u=True, smooth=True, uvs=uvs if uv_on else None)
    pts = []
    for k in range(24):
        t = k / 23
        a = t * 5.0 + seed
        r = 0.6 * scale * (1 - t * 0.7)
        x, y = r * math.cos(a) * 1.25, r * math.sin(a) * 0.92
        tt = math.hypot(x / (0.79 * scale), y / (0.58 * scale))
        z = 0.36 * scale * max(0.0, 1 - tt * tt) ** 0.9 + 0.075
        pts.append(m @ Vector((x, y, z)))
    p.sweep("Rope", pts, radius=0.008, segs=4)
    for i in range(2, 23, 3):
        p.sphere("Cork", (0.05, 0.035, 0.035), segs=6, rings=3, m=M(pts[i]))


def tartana_cargo(h, p, rng):
    yh0, yh1 = 1.2, 2.9
    hatch(p, yh0, yh1, 0.8, h.deck_centre((yh0 + yh1) / 2) - 0.02, rng)
    windlass(p, -h.L / 2 + 2.4, h.deck_centre(-h.L / 2 + 2.4), 1.4)
    bitts(p, h.L / 2 - 1.4, h.deck_centre(h.L / 2 - 1.4))
    # drift nets heaped aft, ready to shoot over the stern
    for (x, y, sc, sd) in ((-0.75, 4.1, 1.35, 1), (0.8, 4.3, 1.25, 2), (0.0, 3.4, 1.1, 3)):
        zd = h.deck_z(y / (h.L / 2), abs(x))
        net_heap_into(p, M((x, y, zd), (0, 0, 90 + rng.uniform(-10, 10))), rng, sc, sd)
    # fish crates stacked by the hatch
    k = 0
    for (x, y, lvl) in ((-1.3, 0.3, 0), (-1.3, 0.3, 1), (-1.3, -0.35, 0), (1.3, 0.25, 0), (1.3, -0.4, 0)):
        zd = h.deck_z(y / (h.L / 2), abs(x))
        C.fish_crate_into(p, M((x, y, zd + lvl * 0.15), (0, 0, 90 + rng.uniform(-6, 6))), rng=rng,
                          fish=6 if lvl or k % 2 else 0, w=0.56, d=0.36, h=0.13)
        k += 1
    C.rope_coil_into(p, M((-0.9, -4.3, h.deck_z(-4.3 / (h.L / 2), 0.9))), r_out=0.24, turns=3, rope_r=0.016, seed=8)


def tartana():
    h = tartana_hull()
    rig, stem = tartana_rig(h)
    return build_decked(h, rig, stem, "Tartana", tartana_cargo,
                        {"Wood": (0.62, 0.45, 0.28), "HullPaint": (0.86, 0.84, 0.78),
                         "HullTrim": (0.12, 0.30, 0.52), "WoodPaint": (0.20, 0.36, 0.30),
                         "HullBottom": (0.52, 0.13, 0.09)}, wales=(0.85,))


# ---------------------------------------------------------------- sailing gozzo

def gozzo_vela():
    import boat_gozzo as G
    rng = random.Random(9)
    G.C.set_preview_colour("Wood", (0.62, 0.42, 0.24))
    hull_ob = G.build_boat_mesh()
    # add a rudder and tiller to the gozzo hull (on its own part, merged into the boat object)
    p = Part("GozzoRudder")
    hg = Hull(L=G.L, B=G.B, FB=G.FREEBOARD, DR=G.DRAFT, k2=0.16, k6b=0.30, k6s=-0.10, BW=0.2, camber=0.0)
    hg.sheer = G.sheer
    hg.keel_z = G.keel_z
    rudder(hg, p, s_from=0.9, width=0.34, tiller=1.1, gap=0.07)
    # mast step on the forward thwart
    ms = -0.44
    zt = G.sheer(ms) - 0.215
    p.box("Wood", (-0.1, ms * G.L / 2 - 0.13, zt), (0.1, ms * G.L / 2 + 0.13, zt + 0.04), bevel=0.01)
    rud = p.finish(name="GozzoRudder")
    import bpy
    bpy.ops.object.select_all(action="DESELECT")
    rud.select_set(True)
    hull_ob.select_set(True)
    bpy.context.view_layer.objects.active = hull_ob
    bpy.ops.object.join()
    bake_ao(hull_ob, ground=False, dist=0.45, rays=24)
    foot = Vector((0, ms * G.L / 2, G.keel_z(ms) + 0.2))
    stem = Vector((0, -G.L / 2 - 0.02, G.sheer(-1.0) + 0.25))
    rig = Rig(mast_foot=foot, mast_h=3.6, rake_deg=7, yard_len=7.0,
              tack=(0, -G.L / 2 - 0.15, G.sheer(-1.0) + 0.45), mast_r=0.065, yard_r=0.05,
              clew_set=(0.95, G.L / 2 - 0.35, G.sheer(1.0) + 0.25), swing_deg=10,
              billow=0.085, seam=0.55)
    sq = Vector((G.half_beam(0.85) - 0.05, 0.85 * G.L / 2, G.sheer(0.85) + 0.03))
    rig.shrouds = []
    furled, sset = rig_meshes(None, rig, stem, "GozzoVela", sq, jib=False)
    for o in (furled, sset):
        bake_ao(o, ground=False, dist=0.2, rays=12)
        sail_ao_fix(o)
    wm = G.water_mask(None)

    def beach(shared, parent):
        mtx = G.beached_matrix()
        for src, name in shared:
            instance(src, name, parent, mtx)
        G.rollers(parent)

    roots = finish_three("GozzoVela", hull_ob, furled, sset, beach, extra_afloat=[wm])
    wm.name = "Afloat_watermask"
    return roots


# =============================================================== pieces / render

PIECES = [
    Piece("gozzo_vela", gozzo_vela,
          "Sailing gozzo: the 6.6 m gozzo hull with a short forward-raked mast stepped through the "
          "forward thwart, a 7.2 m lateen yard and sail, rudder and tiller. Oars, rope coil and fish "
          "crate aboard. Afloat: sail furled under the yard; Sailing: sail set, sheeted to starboard; "
          "Beached: on two rollers, heeled 5 degrees. Afloat/Sailing have a WaterMask cap."),
    Piece("tartana", tartana,
          "Tartana, 13.5 m x 4.3 m decked fishing boat: one big lateen sail on a tall mast, bowsprit "
          "and jib, three shrouds a side, cambered planked deck with bulwarks, hatch, windlass, "
          "drift nets heaped aft, fish crates, outboard rudder and tiller. Afloat (furled), Sailing "
          "(set, sheeted to starboard), Beached (on rollers, heeled)."),
    Piece("leudo", leudo,
          "Leudo, 15.1 m x 5.3 m Ligurian coastal trader (sized from the 1924 leudo Nuovo Aiuto di "
          "Dio): mast raked forward (also the cargo derrick), long two-piece lateen yard, bowsprit "
          "and jib, strongly cambered deck, cargo hatch, windlass, wine/oil barrels and sacks on "
          "deck, outboard rudder and tiller. Afloat (furled), Sailing (set), Beached (on rollers)."),
]


def render_boat(pc, out_dir, tag=""):
    import bpy
    C.clear_scene()
    roots = pc.build()
    co = C.setup_render_scene(RES, SAMPLES)
    C._ao_preview_materials()
    outs = []
    views = [("Sailing", "bow34", (-1.0, -1.1, 0.42)), ("Sailing", "side", (-1.0, 0.05, 0.1)),
             ("Afloat", "bow34", (-1.0, -1.2, 0.55)), ("Beached", "stern34", (-1.0, 1.1, 0.6)),
             ("Afloat", "deck", (-0.5, 0.35, 1.0)), ("Sailing", "lee", (1.0, -0.5, 0.25))]
    for variant, vname, d in views:
        for r in roots:
            show = r.name.startswith(variant)
            for o in C._descendants(r):
                o.hide_render = (not show) or o.name.endswith("watermask")
        show = [r for r in roots if r.name.startswith(variant)][0]
        pts = C._corner_points([o for o in C._descendants(show) if o.type == "MESH"])
        if vname == "deck":
            # aim at the hull only (not the rig) for a close look at the deck
            pts = C._corner_points([o for o in C._descendants(show) if o.type == "MESH" and o.name.endswith("boat")])
        C.aim_and_fit(co, pts, d, lens=50, margin=0.04)
        path = os.path.join(out_dir, f"{pc.name}{tag}-{variant.lower()}-{vname}.jpg")
        bpy.context.scene.render.filepath = path
        bpy.ops.render.render(write_still=True)
        C.resave_jpeg(path)
        outs.append(path)
        print("rendered", path)
    try:
        from PIL import Image
        grid = Image.new("RGB", (2400, 1000))
        for i, n in enumerate(outs[:6]):
            grid.paste(Image.open(n).resize((800, 500)), ((i % 3) * 800, (i // 3) * 500))
        grid.save(os.path.join(out_dir, f"{pc.name}{tag}-sheet.jpg"), "JPEG", quality=85)
    except ImportError:
        pass
    return outs


def render_lineup(out_dir, tag=""):
    """All four boats side by side (the plain gozzo too) for scale, sails set."""
    import bpy
    import boat_gozzo as G
    C.clear_scene()
    items = []
    g = G.gozzo()
    items.append(("gozzo", [g[0]]))
    for pc in PIECES:
        roots = pc.build()
        sa = [r for r in roots if r.name.startswith("Sailing")][0]
        for r in roots:
            if r is not sa:
                for o in C._descendants(r):
                    o.hide_render = True
                r.location = (0, 0, -500)
        items.append((pc.name, [sa]))
    for o in bpy.data.objects:
        if o.name.endswith("watermask"):
            o.hide_render = True
    C.layout_and_render(items, os.path.join(out_dir, f"lineup{tag}.jpg"),
                        views={"": (-0.15, -1.0, 0.22)}, row_width=80, res=(2400, 900), gap=2.0,
                        label_size=0.6)


def main():
    render_dir = C.run_group(GROUP, PIECES)
    if render_dir:
        os.makedirs(render_dir, exist_ok=True)
        tag = ""
        if "--tag" in sys.argv:
            tag = "-" + sys.argv[sys.argv.index("--tag") + 1]
        only = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else None
        for pc in PIECES:
            if only and pc.name not in only:
                continue
            render_boat(pc, render_dir, tag)
        if "--lineup" in sys.argv:
            render_lineup(render_dir, tag)


if __name__ == "__main__":
    main()
