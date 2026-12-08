"""Borgo prop kit, group B: one boat, a traditional wooden Ligurian gozzo (rowing/fishing).

Run:  python3 tools/kit/props/boat_gozzo.py [--render godot/screenshots/kit-props]
Writes godot/kit/props/boat/gozzo.glb and the "boat" section of godot/data/kit_props.json.

The hull is lofted from cross-sections: every station along the boat has a section curve from
the keel to the gunwale (a superellipse that is round-bilged amidships and V-shaped at the
ends), and the stations are joined into one smooth surface. Plank seams are shallow grooves
pressed into the surface along the girth lines. The outer shell is split at the waterline
(HullBottom below) and the top strake is HullTrim. A second, plain surface offset inwards by
the plank thickness is the varnished inside (Wood).

Nodes: "Afloat" (z=0 is the water surface) and "Beached" (z=0 is the ground; the boat sits on
two wooden rollers, heeled a few degrees on its keel). Both use the same boat mesh (stored once).
Bow faces -Y in Blender, +Z in Godot.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402
from common import M, Part, Piece, Vector, bake_ao, node, instance, mirror_x  # noqa: E402

L = 6.6            # hull length, stem to stern at the sheer
B = 2.12           # beam
FREEBOARD = 0.50   # gunwale above water, amidships
DRAFT = 0.36       # underside of the planking at the keel, amidships
TH = 0.03          # planking thickness
PLANKS = 9
S_MAX = 0.997


def sheer(s):
    """Gunwale height: rises to the bow (s=-1) more than to the stern (s=+1)."""
    return FREEBOARD + 0.16 * s * s + 0.30 * s ** 6 - 0.10 * s ** 5


def half_beam(s):
    p = 2.0 if s < 0 else 2.3
    return B / 2 * max(0.0, 1 - abs(s) ** p) ** 0.5


def keel_z(s):
    end = sheer(-1.0 if s < 0 else 1.0)
    return end - (end + DRAFT) * max(0.0, 1 - abs(s) ** 8) ** 0.5


def P(s, u):
    """Outer hull surface, starboard (x >= 0). s: -1 bow .. +1 stern; u: 0 keel .. 1 gunwale."""
    b = half_beam(s)
    zk = keel_z(s)
    zs = sheer(s)
    H = zs - zk
    m = 1.35 + 1.25 * max(0.0, 1 - s * s) ** 1.5
    phi = u * math.pi / 2
    sx = math.sin(phi) ** (2 / m)
    cz = 1 - math.cos(phi) ** (2 / m)
    x = b * sx
    z = zk + H * cz
    z += 0.17 * (x / (B / 2)) * (1 - u) ** 2 * max(0.0, 1 - s * s)   # deadrise
    return Vector((x, s * L / 2, z))


def N(s, u):
    e = 1e-4
    ds = P(min(s + e, 1), u) - P(max(s - e, -1), u)
    du = P(s, min(u + e, 1)) - P(s, max(u - e, 0))
    n = ds.cross(du)
    if n.length < 1e-12:
        return Vector((0, 0, -1))
    return n.normalized()


def Pin(s, u):
    return P(s, u) - N(s, u) * TH


def inner_x_at_z(s, z):
    lo, hi = 0.0, 1.0
    if Pin(s, 0).z >= z:
        return 0.0
    for _ in range(30):
        mid = (lo + hi) / 2
        if Pin(s, mid).z < z:
            lo = mid
        else:
            hi = mid
    return Pin(s, lo).x


def stations(n, s0=-S_MAX, s1=S_MAX):
    """Stations closer together towards the ends, where the hull curves fastest."""
    out = []
    for i in range(n + 1):
        w = -1 + 2 * i / n
        s = math.sin(w * math.pi / 2)
        out.append(s0 + (s + 1) / 2 * (s1 - s0))
    return out


def girth_rows():
    """u values: each plank has a groove row at its lower seam and shoulders either side."""
    us = []
    for k in range(PLANKS):
        a = k / PLANKS
        w = 1 / PLANKS
        if k == 0:
            us += [0.0, a + w * 0.35, a + w * 0.7, a + w * 0.9]
        else:
            us += [a, a + w * 0.1, a + w * 0.5, a + w * 0.9]
    us.append(1.0)
    return us


# ---------------------------------------------------------------- hull shell

def outer_shell(p):
    import bmesh
    ss = stations(64)
    us = girth_rows()
    seam = set(i for i, u in enumerate(us) if i > 0 and (i % 4 == 0) and u < 1.0)
    tmp = bmesh.new()
    lay = tmp.verts.layers.float.new("u")
    grid = []
    for s in ss:
        row = []
        for j, u in enumerate(us):
            q = P(s, u)
            if j in seam:
                q = q - N(s, u) * 0.005          # plank seam groove
            v = tmp.verts.new(q)
            v[lay] = u
            row.append(v)
        grid.append(row)
    for i in range(len(ss) - 1):
        for j in range(len(us) - 1):
            f = tmp.faces.new((grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]))
            f.smooth = True
    # cut exactly along the waterline (boot top a little above it)
    geom = list(tmp.verts) + list(tmp.edges) + list(tmp.faces)
    bmesh.ops.bisect_plane(tmp, geom=geom, plane_co=(0, 0, 0.04), plane_no=(0, 0, 1))
    top = (PLANKS - 1) / PLANKS

    def mat(f):
        c = f.calc_center_median()
        if sum(v[lay] for v in f.verts) / len(f.verts) > top + 0.002:
            return "HullTrim"
        if c.z < 0.04:
            return "HullBottom"
        return "HullPaint"

    for f in tmp.faces:
        f.smooth = True
    p.add_bm("HullPaint", tmp, smooth=True, matfn=mat)


def inner_shell(p):
    ss = stations(40, -0.9, 0.9)
    us = [i / 16 for i in range(17)]
    rows = [[Pin(s, u) for u in us] for s in ss]
    p.grid("Wood", rows, smooth=True, flip=True)


def rect(x0, x1, y0, y1, ch=0.0):
    """CCW rectangle profile (in the sweep's normal/binormal plane), optional chamfer."""
    if ch <= 0:
        return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
    return [(x0 + ch, y0), (x1 - ch, y0), (x1, y0 + ch), (x1, y1 - ch), (x1 - ch, y1), (x0 + ch, y1),
            (x0, y1 - ch), (x0, y0 + ch)]


def ccw(prof):
    a = 0.0
    for i in range(len(prof)):
        x0, y0 = prof[i]
        x1, y1 = prof[(i + 1) % len(prof)]
        a += x0 * y1 - x1 * y0
    return prof if a > 0 else list(reversed(prof))


def gunwale(p):
    ss = stations(48, -0.975, 0.975)
    # cap rail on top of the planking: varnished wood
    path = [P(s, 1.0) for s in ss]
    p.sweep("Wood", path, profile=ccw(rect(0.0, 0.032, -TH - 0.035, 0.022, 0.006)), up=(0, 0, 1), smooth=False)
    # rubbing strip (half-round), just under the cap, outside
    path = [P(s, 0.985) for s in ss]
    hr = [(0.03 * math.sin(a), 0.026 * math.cos(a) - 0.004) for a in
          [-math.pi / 2 + math.pi * k / 6 for k in range(7)]]
    p.sweep("HullTrim", path, profile=ccw(hr), up=(0, 0, 1), smooth=True)


def ribs(p):
    for s in [-0.72 + 0.12 * k for k in range(13)]:
        us = [0.1 + 0.85 * k / 10 for k in range(11)]
        path = [Pin(s, u) - N(s, u) * 0.002 for u in us]
        p.sweep("Wood", path, profile=ccw(rect(-0.022, 0.022, -0.004, 0.026)), up=(0, 1, 0), smooth=False, caps=False)


def risers(p):
    """Stringer along the inside that the thwarts rest on."""
    ss = [-0.72 + 1.44 * k / 24 for k in range(25)]
    path = []
    for s in ss:
        z = sheer(s) - 0.245
        x = inner_x_at_z(s, z)
        path.append(Vector((x - 0.012, s * L / 2, z)))
    p.sweep("Wood", path, profile=ccw(rect(-0.03, 0.03, -0.02, 0.0)), up=(0, 0, 1), smooth=False)


def thwart_list():
    return [(-0.44, 0.22), (0.02, 0.26), (0.5, 0.22)]   # (s, fore-aft width)


def thwarts(p):
    """Full-width seats (built here for the starboard half, mirrored with the rest)."""
    for s, w in thwart_list():
        z = sheer(s) - 0.215
        x = inner_x_at_z(s, z) + 0.005
        y = s * L / 2
        p.box("Wood", (0.0, y - w / 2, z - 0.035), (x, y + w / 2, z), bevel=0.006)


def thole_pins(p):
    for s in (-0.2, 0.2):
        g = P(s, 1.0)
        x = g.x - 0.03
        z = g.z + 0.032
        p.cyl("Wood", 0.02, 0.15, 8, m=M((x, g.y, z)), r2=0.016)
        # rope grommet (stroppo) round the pin
        loop = [Vector((x + 0.035 * math.cos(a) * 0.6, g.y + 0.035 * math.sin(a), z + 0.05 + 0.02 * math.cos(a)))
                for a in [2 * math.pi * k / 10 for k in range(10)]]
        p.sweep("Rope", loop, radius=0.008, segs=5, closed=True, caps=False)


def floorboards(p):
    """Bottom boards following the hull outline (starboard half)."""
    zf = keel_z(0) + 0.17
    s0, s1 = -0.62, 0.66
    n = 20
    boards = 4
    bw = 0.12
    gap = 0.014
    for k in range(boards):
        xa = gap / 2 + k * (bw + gap)
        xb = xa + bw
        rows = []
        for i in range(n + 1):
            s = s0 + (s1 - s0) * i / n
            xm = inner_x_at_z(s, zf + 0.02) - 0.01
            a, b = min(xa, xm), min(xb, xm)
            if b - a < 0.005:
                a = b = xm
            y = s * L / 2
            rows.append([(a, y, zf + 0.02), (b, y, zf + 0.02)])
        p.grid("Wood", rows, smooth=False, flip=True)
    # bearers under the boards are hidden; the edge of the boards is shown by the gaps


def decks(p):
    for (sa, sb, step) in ((-0.995, -0.79, 10), (0.80, 0.995, 10)):
        rows = []
        for i in range(step + 1):
            s = sa + (sb - sa) * i / step
            zd = sheer(s) - 0.012
            xin = Pin(s, 1.0).x
            y = s * L / 2
            rows.append([(0.0, y, zd + 0.012), (xin * 0.5, y, zd + 0.008), (xin + 0.005, y, zd)])
        p.grid("Wood", rows, smooth=False, flip=True)
        # deck beam on the inner edge and a bulkhead under it
        se = sb if sa < 0 else sa
        zd = sheer(se) - 0.012
        y = se * L / 2
        xin = Pin(se, 1.0).x
        dy = 0.04 if sa < 0 else -0.04
        y0, y1 = sorted((y, y + dy))
        p.box("Wood", (0.0, y0, zd - 0.05), (xin, y1, zd + 0.01), bevel=0.006)
        sec = [Pin(se, u / 16) for u in range(17)]
        pts = [Vector((q.x, y + dy / 2, q.z)) for q in sec if q.z < zd - 0.045]
        pts.append(Vector((0.0, y + dy / 2, zd - 0.05)))
        face = list(range(len(pts)))
        if sa < 0:
            face = list(reversed(face))
        p.add("Wood", pts, [tuple(face)], smooth=False)


def keel_and_stems(p):
    """Keel, stem and sternpost as one timber along the centreline; the stem head stands
    up above the bow, the classic gozzo profile. Above the waterline it is HullTrim."""
    import bmesh
    ss = stations(70, -0.9995, 0.9995)
    path = [Vector((0.0, s * L / 2, keel_z(s))) for s in ss]
    bow_top = Vector((0.0, -L / 2, sheer(-1.0)))
    stern_top = Vector((0.0, L / 2, sheer(1.0)))
    head = [bow_top + Vector((0, -0.04 * t * t, 0.30 * t)) for t in (1.0, 0.8, 0.6, 0.4, 0.2)]
    tail = [stern_top + Vector((0, 0.02 * t, 0.13 * t)) for t in (0.33, 0.66, 1.0)]
    path = head + path + tail
    q = Part("tmp")

    def prof(t):
        # stem head a little thicker than the keel
        w = 0.05 if t < 0.04 else 0.045
        return ccw(rect(-w, w, -0.012, 0.075, 0.012))

    q.sweep("HullTrim", path, profile=prof, up=(1, 0, 0), smooth=False)
    # rounded cap on the stem head
    top = head[0]
    q.sphere("HullTrim", (0.05, 0.045, 0.03), segs=8, rings=4, m=M(top + Vector((0, -0.03, 0.0))))
    tmpbm = q.bm

    def mat(f):
        return "HullBottom" if f.calc_center_median().z < 0.04 else "HullTrim"

    p.add_bm("HullTrim", tmpbm, matfn=mat)


def bitt(p):
    s = -0.9
    y = s * L / 2
    z = sheer(s) - 0.004
    p.box("Wood", (-0.04, y - 0.04, z), (0.04, y + 0.04, z + 0.15), bevel=0.01)
    p.box("Wood", (-0.1, y - 0.015, z + 0.09), (0.1, y + 0.015, z + 0.12), bevel=0.006)


def oar_into(p, m, length=3.3, rng=None):
    """An oar along +X from the handle (x=0) to the blade tip, axis at z=0."""
    n = 26
    blade = 0.72

    def prof(t):
        x = t * length
        if x < 0.12:
            r = 0.022
        elif x < length - blade - 0.25:
            r = 0.032 + 0.006 * math.sin(math.pi * (x - 0.12) / (length - blade))
        else:
            r = 0.03
        k = max(0.0, (x - (length - blade - 0.25)) / 0.25)
        k = min(k, 1.0)
        w = r + (0.075 - r) * k          # blade half width
        th = r + (0.011 - r) * k          # blade half thickness
        if x > length - 0.08:
            w *= 0.85 + 0.15 * (length - x) / 0.08
        return [(th * math.cos(2 * math.pi * j / 8), w * math.sin(2 * math.pi * j / 8)) for j in range(8)]

    path = [Vector((length * i / n, 0, 0)) for i in range(n + 1)]
    # grip knob and leather at the oarlock
    p.sweep("Wood", path, profile=prof, m=m, up=(0, 0, 1), smooth=True)
    p.cyl("Rope", 0.037, 0.3, 8, m=(m @ M((1.0, 0, 0), (0, 90, 0))) if m is not None else M((1.0, 0, 0), (0, 90, 0)))


def build_boat_mesh():
    C.set_preview_colour("Wood", (0.62, 0.42, 0.24))
    half = Part("Gozzo")
    outer_shell(half)
    inner_shell(half)
    gunwale(half)
    ribs(half)
    risers(half)
    thwarts(half)
    thole_pins(half)
    floorboards(half)
    decks(half)
    mirror_x(half)
    keel_and_stems(half)
    bitt(half)
    rng = random.Random(7)
    # oars lying fore-and-aft on the thwarts, blades aft
    zt = min(sheer(s) - 0.215 for s, _ in thwart_list())
    oar_into(half, M((0.28, -1.75, zt + 0.035), (0, -1.2, 88.5)), rng=rng)
    oar_into(half, M((0.42, -1.70, zt + 0.035 + 0.0), (0, -1.0, 89.5)), rng=rng)
    # rope coil forward and a crate of fish aft on the floorboards
    zf = keel_z(0) + 0.19
    C.rope_coil_into(half, M((-0.05, -1.75, zf)), r_out=0.16, turns=4, rope_r=0.012, seed=3)
    C.fish_crate_into(half, M((0.05, 1.15, zf), (0, 0, 84)), rng=rng, fish=7, w=0.56, d=0.36, h=0.13)
    ob = half.finish(name="Gozzo")
    return ob


def beached_matrix():
    """Raise the boat onto rollers at y = +-1.2 and heel it 5 degrees."""
    roll = math.radians(5.0)
    keel_low = min(keel_z(s) for s in (-1.2 / (L / 2), 1.2 / (L / 2))) - 0.075
    roller_top = 0.18
    return M((0.0, 0.0, roller_top - keel_low * math.cos(roll)), (0, math.degrees(roll), 0))


def rollers(parent):
    p = Part("Rollers")
    rng = random.Random(4)
    for y in (-1.2, 1.2):
        p.cyl("Wood", 0.09, 1.9, 12, m=M((-0.95, y + rng.uniform(-0.05, 0.05), 0.09), (0, 90, rng.uniform(-4, 4))))
    # a short prop under the low bilge
    p.box("Wood", (-0.04, -0.04, 0), (0.04, 0.04, 0.62), bevel=0.008, m=M((0.78, 0.2, 0.0), (0, -18, 0)))
    ob = p.finish(parent=parent, name="Beached_rollers")
    bake_ao(ob, dist=0.3)
    return ob


def water_mask(parent):
    """Flat cap across the hull at z=0, so the game can keep the sea out of the boat."""
    p = Part("WaterMask")
    ss = stations(40, -0.99, 0.99)
    rows = []
    for s in ss:
        lo, hi = 0.0, 1.0
        if P(s, 0).z >= 0:
            x = 0.0
        else:
            for _ in range(30):
                mid = (lo + hi) / 2
                if P(s, mid).z < 0:
                    lo = mid
                else:
                    hi = mid
            x = P(s, lo).x
        rows.append([(-x, s * L / 2, 0.0), (x, s * L / 2, 0.0)])
    p.grid("WaterMask", rows, smooth=False, flip=False)
    return p.finish(parent=parent, name="Afloat_watermask")


def gozzo():
    boat = build_boat_mesh()
    bake_ao(boat, ground=False, dist=0.45, rays=24)
    af = node("Afloat")
    boat.parent = af
    boat.name = "Afloat_boat"
    water_mask(af)
    be = node("Beached")
    instance(boat, "Beached_boat", be, beached_matrix())
    rollers(be)
    return [af, be]


PIECES = [Piece("gozzo", gozzo,
                "Ligurian gozzo, 6.6 m x 2.1 m wooden rowing/fishing boat: double-ended, raised stem "
                "post, rubbing strip, three thwarts, floorboards, thole pins with grommets, two oars, "
                "rope coil and a fish crate aboard. Afloat: z=0 is the water. Beached: z=0 is the "
                "ground, on two rollers, heeled 5 degrees. One shared boat mesh.")]


def render_views(out_dir, tag=""):
    """Bow three-quarter, side and above of both variants, plus a close look inside."""
    C.clear_scene()
    roots = gozzo()
    af, be = roots
    be.location = (0, 0, 0)
    af.location = (0, 0, 0)
    be.hide_render = False
    co = C.setup_render_scene((1600, 900), 40)
    C._ao_preview_materials()
    # water: a translucent-ish blue plane for the afloat views
    outs = []
    views = {
        "bow34": (-1.0, -1.25, 0.55),
        "side": (-1.0, 0.0, 0.08),
        "above": (-0.15, 0.2, 1.0),
        "inside": (-0.55, 0.65, 0.75),
    }
    import bpy
    for variant, show, hide in (("beached", be, af), ("afloat", af, be)):
        for o in C._descendants(hide):
            o.hide_render = True
        for o in C._descendants(show):
            o.hide_render = o.name.endswith("watermask")
        pts = C._corner_points([o for o in C._descendants(show) if o.type == "MESH"])
        for vname, d in views.items():
            if variant == "afloat" and vname in ("above", "inside"):
                continue
            C.aim_and_fit(co, pts, d, lens=50, margin=0.04 if vname != "inside" else -0.1)
            path = os.path.join(out_dir, f"gozzo{tag}-{variant}-{vname}.jpg")
            bpy.context.scene.render.filepath = path
            bpy.ops.render.render(write_still=True)
            C.resave_jpeg(path)
            outs.append(path)
            print("rendered", path)
    try:
        from PIL import Image
        names = [os.path.join(out_dir, f"gozzo{tag}-beached-{v}.jpg") for v in ("bow34", "side", "above", "inside")]
        grid = Image.new("RGB", (1600, 900))
        for i, n in enumerate(names):
            grid.paste(Image.open(n).resize((800, 450)), ((i % 2) * 800, (i // 2) * 450))
        grid.save(os.path.join(out_dir, f"gozzo{tag}-sheet.jpg"), "JPEG", quality=85)
    except ImportError:
        pass
    return outs


def main():
    render_dir = C.run_group("boat", PIECES)
    if render_dir:
        tag = ""
        if "--tag" in sys.argv:
            tag = "-" + sys.argv[sys.argv.index("--tag") + 1]
        render_views(render_dir, tag)


if __name__ == "__main__":
    main()
