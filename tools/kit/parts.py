"""Borgo building kit: the shapes pieces are assembled from (walls with openings, frames,
shutters, surrounds, balcony, doors, arches, plinth, trim profiles).

Coordinates (Blender): X along the wall, -Y out of the wall, Z up. A bay's origin is the
bottom-centre of the wall's outer face.
"""
import math

from kit_common import *  # noqa: F401,F403  (bpy first, then the shared numbers and Part)

OUT = (0, -1, 0)


# ---------------------------------------------------------------- outlines of openings

def outline_rect(ow, z0, z1):
    """Opening outline from bottom-left, over the head, to bottom-right. ow = half width."""
    return [(-ow, z0), (-ow, z1), (0.0, z1), (ow, z1), (ow, z0)]


def outline_arch(ow, z0, spring, rise=None, segs=12):
    """Round-headed (rise = None) or segmental opening; the jambs run from z0 to spring."""
    rise = ow if rise is None else rise
    R = (ow * ow + rise * rise) / (2 * rise)
    cz = spring + rise - R
    a0 = math.atan2(spring - cz, -ow)
    a1 = math.atan2(spring - cz, ow)
    pts = [(-ow, z0)]
    for k in range(segs + 1):
        a = a0 + (a1 - a0) * k / segs
        x = R * math.cos(a)
        if k == segs // 2:
            x = 0.0
        pts.append((x, cz + R * math.sin(a)))
    pts.append((ow, z0))
    return pts


def arch_z(x, ow, spring, rise=None):
    """Height of the arch soffit at x."""
    rise = ow if rise is None else rise
    R = (ow * ow + rise * rise) / (2 * rise)
    cz = spring + rise - R
    return cz + math.sqrt(max(R * R - x * x, 0.0))


# ---------------------------------------------------------------- wall, reveals

def wall_front(p, w, h, outline=None, mat="Plaster", shade=1.0, y=0.0):
    """The outer wall face of a bay, with the opening cut out of it."""
    hw = w / 2
    if outline is None:
        p.quad(mat, [(-hw, y, 0), (hw, y, 0), (hw, y, h), (-hw, y, h)], facing=OUT, shade=shade)
        return
    grounded = outline[0][1] <= 1e-6
    mid = max(range(len(outline)), key=lambda i: (abs(outline[i][0]) < 1e-9, outline[i][1]))
    left = outline[:mid + 1]
    right = list(reversed(outline[mid:]))
    z0 = outline[0][1]
    for half, sx in ((left, -1), (right, 1)):
        pts = [(sx * hw, 0.0)]
        if not grounded:
            pts += [(0.0, 0.0), (0.0, z0)]
        pts += half
        pts += [(0.0, h), (sx * hw, h)]
        # drop repeated points
        clean = []
        for q in pts:
            if not clean or abs(clean[-1][0] - q[0]) > 1e-7 or abs(clean[-1][1] - q[1]) > 1e-7:
                clean.append(q)
        p.poly(mat, [(q[0], y, q[1]) for q in clean], facing=OUT, shade=shade)


def reveals(p, outline, depth, mat="Plaster", shade=0.86, bottom=False, y0=0.0):
    """The thickness of the wall showing round an opening."""
    zs = [q[1] for q in outline]
    cx, cz = 0.0, (min(zs) + max(zs)) * 0.5
    for i in range(len(outline) - 1):
        a, b = outline[i], outline[i + 1]
        mx, mz = (a[0] + b[0]) * 0.5, (a[1] + b[1]) * 0.5
        p.quad(mat, [(a[0], y0, a[1]), (b[0], y0, b[1]), (b[0], depth, b[1]), (a[0], depth, a[1])],
               facing=(cx - mx, 0, cz - mz), shade=shade)
    if bottom:
        a, b = outline[0], outline[-1]
        p.quad(mat, [(a[0], y0, a[1]), (b[0], y0, b[1]), (b[0], depth, b[1]), (a[0], depth, a[1])],
               facing=(0, 0, 1), shade=shade)


def interior(p, outline, depth):
    xs = [q[0] for q in outline]
    zs = [q[1] for q in outline]
    p.quad("Interior", [(min(xs), depth, min(zs)), (max(xs), depth, min(zs)),
                        (max(xs), depth, max(zs)), (min(xs), depth, max(zs))], facing=OUT)


# ---------------------------------------------------------------- windows

def sill(p, ow, z, depth=REVEAL):
    p.box("Sill", (-ow - 0.12, -0.075, z - 0.065), (ow + 0.12, depth, z + 0.005), bevel=0.012)


def window_frame(p, ow, z0, z1, panes=3, panel=0.0, y=REVEAL, mat="Frame"):
    """Two casements meeting in the middle, glazing bars, glass. panel > 0: a solid bottom
    panel that high (French doors)."""
    fy0, fy1 = y - 0.03, y + 0.045
    fw = 0.065
    p.box(mat, (-ow, fy0, z0), (-ow + fw, fy1, z1), bevel=0.006)
    p.box(mat, (ow - fw, fy0, z0), (ow, fy1, z1), bevel=0.006)
    p.box(mat, (-ow, fy0, z1 - fw), (ow, fy1, z1), bevel=0.006)
    p.box(mat, (-ow, fy0, z0), (ow, fy1, z0 + fw + 0.02), bevel=0.006)
    p.box(mat, (-0.045, fy0 - 0.01, z0), (0.045, fy1, z1), bevel=0.006)
    cy0, cy1 = y - 0.012, y + 0.02
    gz0, gz1 = z0 + fw + 0.02, z1 - fw
    if panel > 0:
        p.box(mat, (-ow + fw, cy0, gz0), (ow - fw, cy1 - 0.008, gz0 + panel), shade=0.95)
        for side in (-1, 1):
            xa, xb = sorted((side * (ow - fw - 0.05), side * 0.095))
            p.box(mat, (xa, cy0 - 0.006, gz0 + 0.06), (xb, cy0, gz0 + panel - 0.06), bevel=0.004, shade=0.9)
        gz0 += panel
    for side in (-1, 1):
        xa, xb = sorted((side * (ow - fw), side * 0.045))
        p.box(mat, (xa, cy0, gz0), (xb, cy1, gz0 + 0.045), bevel=0.004)
        p.box(mat, (xa, cy0, gz1 - 0.045), (xb, cy1, gz1), bevel=0.004)
        for k in range(1, panes):
            z = gz0 + (gz1 - gz0) * k / panes
            p.box(mat, (xa, cy0 + 0.004, z - 0.013), (xb, cy1 - 0.004, z + 0.013), bevel=0.003)
    gy = y + 0.004
    p.quad("Glass", [(-ow + fw, gy, gz0), (ow - fw, gy, gz0), (ow - fw, gy, gz1), (-ow + fw, gy, gz1)],
           facing=OUT)


# ---------------------------------------------------------------- painted surrounds (three wealths)

def surround_middle(p, ow, sill_z, head, band=0.15):
    """Flat painted band round the opening with a small moulded cap (what most houses have)."""
    y0, y1 = -0.016, 0.002
    cap = 0.06
    p.box("Trim", (-ow - band, y0, sill_z - 0.02), (-ow, y1, head + band), bevel=0.006)
    p.box("Trim", (ow, y0, sill_z - 0.02), (ow + band, y1, head + band), bevel=0.006)
    p.box("Trim", (-ow, y0, head), (ow, y1, head + band), bevel=0.006)
    p.box("Trim", (-ow - band - 0.07, -0.06, head + band), (ow + band + 0.07, y1, head + band + cap), bevel=0.012)
    p.box("Trim", (-ow - band - 0.03, -0.035, head + band - 0.025), (ow + band + 0.03, y0, head + band), bevel=0.006)


def surround_poor(p, ow, sill_z, head, band=0.09):
    """A thin, faded painted band, barely proud of the wall. No cap."""
    y0, y1 = -0.005, 0.002
    p.box("Trim", (-ow - band, y0, sill_z - 0.02), (-ow, y1, head + band), shade=0.9)
    p.box("Trim", (ow, y0, sill_z - 0.02), (ow + band, y1, head + band), shade=0.9)
    p.box("Trim", (-ow, y0, head), (ow, y1, head + band), shade=0.9)


def surround_rich(p, ow, sill_z, head, band=0.16, apron=True):
    """Moulded architrave, frieze and a triangular pediment on two small consoles."""
    y1 = 0.002
    # architrave: flat band with a raised outer fillet
    for sx in (-1, 1):
        xa, xb = sorted((sx * ow, sx * (ow + band)))
        p.box("Trim", (xa, -0.02, sill_z - 0.02), (xb, y1, head + band), bevel=0.005)
        xa, xb = sorted((sx * (ow + band - 0.04), sx * (ow + band)))
        p.box("Trim", (xa, -0.04, sill_z - 0.02), (xb, -0.02, head + band), bevel=0.008)
    p.box("Trim", (-ow, -0.02, head), (ow, y1, head + band), bevel=0.005)
    p.box("Trim", (-ow - band, -0.04, head + band - 0.04), (ow + band, -0.02, head + band), bevel=0.008)
    # frieze
    fz0 = head + band
    fz1 = fz0 + 0.10
    pw = ow + band + 0.02
    p.box("Trim", (-pw + 0.03, -0.028, fz0), (pw - 0.03, y1, fz1), shade=0.96)
    # consoles under the cornice
    for sx in (-1, 1):
        xa, xb = sorted((sx * (pw - 0.11), sx * (pw - 0.01)))
        p.box("Trim", (xa, -0.075, fz0 - 0.03), (xb, y1, fz1), bevel=0.012)
        p.box("Trim", (xa + 0.015, -0.055, fz0 - 0.10), (xb - 0.015, y1, fz0 - 0.03), bevel=0.012)
    # cornice
    cz0, cz1 = fz1, fz1 + 0.055
    pc = pw + 0.07
    p.box("Trim", (-pc + 0.03, -0.075, cz0 - 0.02), (pc - 0.03, y1, cz0), bevel=0.006)
    p.box("Trim", (-pc, -0.105, cz0), (pc, y1, cz1), bevel=0.012)
    # pediment: recessed tympanum and raking mouldings
    ph = 0.20
    t = 0.062
    d = t * pc / ph
    p.prism("Trim", [(-pc + 0.03, cz1), (pc - 0.03, cz1), (0.0, cz1 + ph - 0.02)], "y", -0.03, y1, shade=0.95)
    p.prism("Trim", [(-pc, cz1), (0.0, cz1 + ph), (pc, cz1), (pc - d, cz1), (0.0, cz1 + ph - t), (-pc + d, cz1)],
            "y", -0.105, y1)
    if apron:
        # panel under the sill with two little brackets
        p.box("Trim", (-ow - band, -0.02, sill_z - 0.30), (ow + band, y1, sill_z - 0.06), bevel=0.005, shade=0.97)
        for sx in (-1, 1):
            xa, xb = sorted((sx * (ow + 0.02), sx * (ow + band - 0.02)))
            p.box("Trim", (xa, -0.06, sill_z - 0.22), (xb, y1, sill_z - 0.065), bevel=0.012)


SURROUNDS = {"SurroundPoor": surround_poor, "Surround": surround_middle, "SurroundRich": surround_rich}


# ---------------------------------------------------------------- shutters

def _leaf_xform(x_hinge, y_hinge, z_top, side, open_angle, sag):
    """Rotations for one leaf built closed: an in-plane droop about its top hinge, then the
    swing about the hinge line. side = -1: hinged on the left jamb."""
    out = []
    if sag:
        out.append((Matrix.Rotation(math.radians(sag * -side), 3, "Y"), Vector((x_hinge, y_hinge, z_top))))
    if open_angle:
        ang = 180.0 - (180.0 - open_angle) * side
        out.append((Matrix.Rotation(math.radians(ang), 3, "Z"), Vector((x_hinge, y_hinge, 0))))
    return out or None


def louvre_leaf(p, ow, z0, lh, side, open_angle, y_hinge, sag=0.0, missing=()):
    """One louvred leaf (persiana). Built closed across the opening, then swung."""
    x_hinge = side * ow
    lw = ow + 0.01
    t = 0.04
    st = 0.055
    rail = 0.07
    sgn = -side
    zb = z0 + 0.005
    xf = _leaf_xform(x_hinge, y_hinge, zb + lh, side, open_angle, sag)

    def X(u):
        return x_hinge + sgn * u

    def add(u0, u1, v0, v1, y0, y1, bevel=0.004, mat="Shutter", rot=None, shade=1.0):
        a, b = sorted((X(u0), X(u1)))
        p.box(mat, (a, y0, zb + v0), (b, y1, zb + v1), bevel=bevel, rot=rot, pivot=xf, shade=shade)

    yb, yf = y_hinge, y_hinge + t
    add(0, st, 0, lh, yb, yf)
    add(lw - st, lw, 0, lh, yb, yf)
    add(st, lw - st, 0, rail, yb, yf)
    add(st, lw - st, lh - rail, lh, yb, yf)
    # one mid rail for window leaves, two for tall door leaves
    mids = [lh * 0.42] if lh < 1.9 else [lh * 0.30, lh * 0.64]
    for m in mids:
        add(st, lw - st, m - 0.035, m + 0.035, yb, yf)
    edges = [rail] + [e for m in mids for e in (m - 0.035, m + 0.035)] + [lh - rail]
    rot = Matrix.Rotation(math.radians(45), 3, "X")
    k = 0
    for i in range(0, len(edges), 2):
        v0, v1 = edges[i], edges[i + 1]
        n = max(1, int((v1 - v0) / 0.038))
        step = (v1 - v0) / n
        for j in range(n):
            k += 1
            if k in missing:
                continue
            vc = v0 + step * (j + 0.5)
            add(st - 0.004, lw - st + 0.004, vc - 0.0045, vc + 0.0045, yb + t * 0.5 - 0.026,
                yb + t * 0.5 + 0.026, bevel=0.0, rot=rot, shade=0.9)
    # a dark backing in the middle of the leaf, so you never see through between the slats
    add(st, lw - st, rail, lh - rail, yb + t * 0.5 - 0.002, yb + t * 0.5 + 0.002, bevel=0.0, shade=0.35)
    for v in (0.16, lh - 0.16):
        add(0.0, 0.22, v - 0.016, v + 0.016, yb - 0.004, yb, bevel=0.002, mat="Iron")


def plank_leaf(p, ow, z0, lh, side, open_angle, y_hinge, sag=0.0, missing=(), boards=3):
    """One rough boarded leaf (poor houses): vertical boards, two ledges and a brace on the
    inside face (which shows when the leaf is folded back)."""
    x_hinge = side * ow
    lw = ow + 0.01
    t = 0.028
    sgn = -side
    zb = z0 + 0.005
    xf = _leaf_xform(x_hinge, y_hinge, zb + lh, side, open_angle, sag)

    def X(u):
        return x_hinge + sgn * u

    def add(u0, u1, v0, v1, y0, y1, bevel=0.003, mat="Shutter", rot=None, shade=1.0):
        a, b = sorted((X(u0), X(u1)))
        p.box(mat, (a, y0, zb + v0), (b, y1, zb + v1), bevel=bevel, rot=rot, pivot=xf, shade=shade)

    yb, yf = y_hinge, y_hinge + t
    bw = lw / boards
    shades = [1.0, 0.9, 0.96, 0.87, 0.93]
    for i in range(boards):
        if i in missing:
            # a board broken off short: only its top part is left
            add(i * bw + 0.004, (i + 1) * bw - 0.004, lh * 0.55, lh, yb, yf, shade=shades[i % 5] * 0.9)
            continue
        drop = 0.012 * ((i * 7) % 3)
        add(i * bw + 0.004, (i + 1) * bw - 0.004, drop, lh - 0.006 * ((i * 5) % 3), yb, yf, shade=shades[i % 5])
    # ledges and brace on the inside face
    for v in (0.22, lh - 0.22):
        add(0.02, lw - 0.02, v - 0.045, v + 0.045, yf, yf + 0.022, shade=0.84)
    ang = math.atan2(lh - 0.44 - 0.09, lw - 0.1)
    length = math.hypot(lh - 0.53, lw - 0.1)
    cu, cv = lw * 0.5, lh * 0.5
    a, b = sorted((X(cu - length / 2), X(cu + length / 2)))
    p.box("Shutter", (a, yf, zb + cv - 0.04), (b, yf + 0.02, zb + cv + 0.04), bevel=0.003,
          rot=Matrix.Rotation(-ang * sgn, 3, "Y"), pivot=xf, shade=0.84)
    for v in (0.22, lh - 0.22):
        add(0.0, 0.26, v - 0.018, v + 0.018, yb - 0.004, yb, bevel=0.002, mat="Iron")


def shutter_set(ow, lh, style, suffix=""):
    """The four leaf nodes for one opening size and style: ShutL_Open, ShutR_Open, ShutL_Closed,
    ShutR_Closed. Origin: centre of the opening at sill level, on the wall's outer face."""
    objs = []
    for state in ("Open", "Closed"):
        for side, tag in ((-1, "L"), (1, "R")):
            p = Part(f"Shut{tag}_{state}{suffix}")
            opened = state == "Open"
            y_h = -0.036 if opened else 0.004
            ang = 176.0 if opened else 0.0
            if style == "louvre":
                louvre_leaf(p, ow, 0.0, lh - 0.01, side, ang, y_h)
            elif style == "louvre_worn":
                louvre_leaf(p, ow, 0.0, lh - 0.01, side, ang if side < 0 else (171.0 if opened else 0.0), y_h,
                            sag=1.6 if side > 0 else 0.0, missing=(4, 5, 17) if side < 0 else (9,))
            else:
                plank_leaf(p, ow, 0.0, lh - 0.01, side, ang if side > 0 else (170.0 if opened else 0.0), y_h,
                           sag=2.4 if side < 0 else 0.0, missing=(1,) if side > 0 else ())
            x_h = side * ow
            # hinge pins on the jamb, and the catch that holds an open leaf
            p.box("Iron", (x_h - 0.008, -0.03, 0.14), (x_h + 0.008, -0.004, 0.19), bevel=0.003)
            p.box("Iron", (x_h - 0.008, -0.03, lh - 0.19), (x_h + 0.008, -0.004, lh - 0.14), bevel=0.003)
            if opened:
                cx = side * (ow * 2 + 0.06)
                p.box("Iron", (cx - 0.012, -0.07, 0.25), (cx + 0.012, 0.0, 0.29), bevel=0.003)
            objs.append(p.finish())
    return objs


# ---------------------------------------------------------------- plinth and trim profiles

# (out, up) outlines; "out" is how far the moulding stands proud of the wall.
PLINTH_PROFILE = [(0.0, 0.0), (0.045, 0.0), (0.045, 0.555), (0.065, 0.565), (0.065, 0.615), (0.05, 0.635), (0.0, 0.635)]
PLINTH_H = 0.635
# string course: up is measured from the floor line between ground and first floor
STRING_PROFILE = [(0.0, -0.11), (0.052, -0.11), (0.06, -0.10), (0.06, 0.045), (0.09, 0.05), (0.10, 0.06),
                  (0.10, 0.092), (0.088, 0.105), (0.0, 0.105)]
# cornices: up is measured from the top of the wall (so all values are negative)
CORNICE_PROFILES = {
    "CornicePoor": [(0.0, -0.20), (0.05, -0.20), (0.06, -0.19), (0.06, -0.01), (0.05, 0.0), (0.0, 0.0)],
    "Cornice": [(0.0, -0.42), (0.065, -0.42), (0.07, -0.41), (0.07, -0.27), (0.13, -0.255), (0.14, -0.245),
                (0.14, -0.012), (0.128, 0.0), (0.0, 0.0)],
    "CorniceRich": [(0.0, -0.52), (0.04, -0.52), (0.05, -0.51), (0.05, -0.42), (0.09, -0.40), (0.09, -0.30),
                    (0.11, -0.29), (0.16, -0.24), (0.19, -0.225), (0.19, -0.012), (0.178, 0.0), (0.0, 0.0)],
}


def run(p, mat, profile, x0, x1, z=0.0, shade=1.0):
    """A moulding running along the wall from x0 to x1."""
    p.prism(mat, [(-o, z + u) for (o, u) in profile], "x", x0, x1, shade=shade)


def plinth(p, spans):
    for x0, x1 in spans:
        if x1 - x0 > 0.12:
            run(p, "Stone", PLINTH_PROFILE, x0, x1, shade=0.9)


def dentils(p, x0, x1, z, mat="Trim"):
    """Little blocks under a rich cornice, four to the 0.6 m."""
    n = max(1, round((x1 - x0) / 0.15))
    step = (x1 - x0) / n
    for i in range(n):
        xc = x0 + step * (i + 0.5)
        p.box(mat, (xc - step * 0.3, -0.085, z - 0.395), (xc + step * 0.3, 0.0, z - 0.31), shade=0.97)


# ---------------------------------------------------------------- balcony

def balcony(p, door_ow, slab_w, depth=0.82, corbels=2):
    """Stone slab on corbels with an iron railing. The slab's top is the floor line (z = 0.05);
    the corbels hang below the bay, in front of the floor beneath."""
    hw = slab_w / 2
    top = 0.05
    p.box("Stone", (-hw, -depth, top - 0.12), (hw, 0.0, top), bevel=0.015)
    p.box("Stone", (-hw + 0.05, -depth + 0.05, top - 0.17), (hw - 0.05, 0.0, top - 0.12), bevel=0.01, shade=0.92)
    xs = [-(hw - 0.15), hw - 0.15] if corbels == 2 else [-(hw - 0.15), 0.0, hw - 0.15]
    for x in xs:
        # scrolled corbel: a tall block against the wall tapering out under the slab
        prof = [(0.0, top - 0.17), (-depth + 0.16, top - 0.17), (-depth + 0.16, top - 0.23), (-0.30, top - 0.33),
                (-0.14, top - 0.40), (-0.11, top - 0.56), (0.0, top - 0.60)]
        p.prism("Stone", prof, "x", x - 0.07, x + 0.07, shade=0.95)
    # railing
    rh = 1.0
    x0, x1 = -hw + 0.04, hw - 0.04
    yf = -depth + 0.04
    for z in (top + rh, top + 0.09):
        p.box("Iron", (x0 - 0.016, yf - 0.016, z - 0.016), (x1 + 0.016, yf + 0.016, z + 0.016))
        for x in (x0, x1):
            p.box("Iron", (x - 0.016, yf, z - 0.016), (x + 0.016, 0.0, z + 0.016))
    # a flat handrail on top
    p.box("Iron", (x0 - 0.03, yf - 0.03, top + rh + 0.016), (x1 + 0.03, yf + 0.03, top + rh + 0.03))
    n = int((x1 - x0) / 0.115)
    for k in range(n + 1):
        x = x0 + (x1 - x0) * k / n
        p.box("Iron", (x - 0.009, yf - 0.009, top + 0.09), (x + 0.009, yf + 0.009, top + rh))
    m = int(-yf / 0.115)
    for k in range(1, m):
        y = yf * k / m
        for x in (x0, x1):
            p.box("Iron", (x - 0.009, y - 0.009, top + 0.09), (x + 0.009, y + 0.009, top + rh))
    # corner posts, a touch thicker
    for x in (x0, x1):
        p.box("Iron", (x - 0.014, yf - 0.014, top), (x + 0.014, yf + 0.014, top + rh + 0.02))


# ---------------------------------------------------------------- doors

def plank_doors(p, ow, z0, z1, y, arch=None, mat="Door", leaves=2):
    """Boarded door leaves filling an opening. arch = (spring, rise): the boards follow the
    arch. y is the door's outer face."""
    n = max(4, int(round(ow * 2 / 0.17)))
    if leaves == 2 and n % 2:
        n += 1
    bw = ow * 2 / n
    shades = [1.0, 0.92, 0.97, 0.88, 0.95, 0.9]
    for i in range(n):
        xa = -ow + i * bw + 0.004
        xb = -ow + (i + 1) * bw - 0.004
        if arch:
            za = arch_z(xa, ow, arch[0], arch[1]) - 0.01
            zb = arch_z(xb, ow, arch[0], arch[1]) - 0.01
            zm = arch_z((xa + xb) / 2, ow, arch[0], arch[1]) - 0.01
            p.prism(mat, [(xa, z0), (xb, z0), (xb, zb), ((xa + xb) / 2, zm), (xa, za)], "y", y, y + 0.05,
                    shade=shades[i % 6])
        else:
            p.box(mat, (xa, y, z0), (xb, y + 0.05, z1), bevel=0.004, shade=shades[i % 6])
    # rails across, bottom and lock height
    for z in (z0 + 0.12, z0 + 1.02):
        for sx in ((-1, 1) if leaves == 2 else (0,)):
            if leaves == 2:
                xa, xb = sorted((sx * 0.02, sx * (ow - 0.02)))
            else:
                xa, xb = -ow + 0.02, ow - 0.02
            p.box(mat, (xa, y - 0.018, z - 0.06), (xb, y, z + 0.06), bevel=0.006, shade=0.85)
    if leaves == 2:
        p.box(mat, (-0.022, y - 0.022, z0), (0.022, y, min(z1, arch_z(0, ow, *arch) - 0.02) if arch else z1),
              bevel=0.006, shade=0.8)
    # ring handle and studs
    hx = 0.11 if leaves == 2 else ow - 0.14
    p.box("Iron", (hx - 0.02, y - 0.04, z0 + 1.0), (hx + 0.02, y - 0.018, z0 + 1.12), bevel=0.006)
    for sx in (-1, 1):
        for z in (z0 + 0.3, z0 + 1.6 if z1 > z0 + 1.7 else z1 - 0.26):      # (a low cellar door: the upper strap stays on the leaf)
            xa, xb = sorted((sx * (ow - 0.3), sx * ow))
            p.box("Iron", (xa, y - 0.008, z - 0.02), (xb, y, z + 0.02), bevel=0.002)


def stone_jambs(p, ow, z0, z1, width=0.17, out=0.05, depth=0.06, course=0.36):
    """Stone blocks up both sides of a door, alternating a little in tone."""
    for sx in (-1, 1):
        z = z0
        k = 0
        while z < z1 - 0.01:
            zz = min(z + course, z1)
            xa, xb = sorted((sx * (ow - 0.0), sx * (ow + width + (0.02 if k % 2 == 0 else 0.0))))
            p.box("Stone", (xa, -out, z), (xb, depth, zz), bevel=0.012, shade=1.0 - 0.05 * (k % 3))
            z = zz
            k += 1


def voussoirs(p, ow, spring, rise=None, ring=0.2, out=0.05, depth=0.06, n=9, mat="Stone", key=True):
    """Arch stones round a round or segmental head."""
    rise = ow if rise is None else rise
    R = (ow * ow + rise * rise) / (2 * rise)
    cz = spring + rise - R
    a0 = math.atan2(spring - cz, -ow)
    a1 = math.atan2(spring - cz, ow)
    for k in range(n):
        b0 = a0 + (a1 - a0) * k / n
        b1 = a0 + (a1 - a0) * (k + 1) / n
        is_key = key and k == n // 2
        r1 = R + ring * (1.22 if is_key else 1.0)
        pts = []
        for a in (b0, (b0 + b1) / 2, b1):
            pts.append((R * math.cos(a), cz + R * math.sin(a)))
        for a in (b1, (b0 + b1) / 2, b0):
            pts.append((r1 * math.cos(a), cz + r1 * math.sin(a)))
        p.prism(mat, pts, "y", -out * (1.5 if is_key else 1.0), depth, shade=1.0 - 0.05 * (k % 2))


def archivolt(p, ow, spring, rise=None, band=0.14, out=0.02, segs=14, mat="Trim"):
    """A painted band following an arch (and down the jambs is done by the caller)."""
    rise = ow if rise is None else rise
    R = (ow * ow + rise * rise) / (2 * rise)
    cz = spring + rise - R
    a0 = math.atan2(spring - cz, -ow)
    a1 = math.atan2(spring - cz, ow)
    for k in range(segs):
        b0 = a0 + (a1 - a0) * k / segs
        b1 = a0 + (a1 - a0) * (k + 1) / segs
        pts = [(R * math.cos(b0), cz + R * math.sin(b0)), (R * math.cos(b1), cz + R * math.sin(b1)),
               ((R + band) * math.cos(b1), cz + (R + band) * math.sin(b1)),
               ((R + band) * math.cos(b0), cz + (R + band) * math.sin(b0))]
        p.prism(mat, pts, "y", -out, 0.002)


def fanlight_rect(p, ow, z0, z1, y):
    """A glazed light over a door with upright iron bars."""
    p.box("Frame", (-ow, y - 0.03, z0 - 0.05), (ow, y + 0.04, z0 + 0.03), bevel=0.006)   # transom
    p.box("Frame", (-ow, y - 0.02, z1 - 0.045), (ow, y + 0.04, z1), bevel=0.005)
    for sx in (-1, 1):
        xa, xb = sorted((sx * (ow - 0.045), sx * ow))
        p.box("Frame", (xa, y - 0.02, z0), (xb, y + 0.04, z1), bevel=0.005)
    p.quad("Glass", [(-ow, y + 0.01, z0), (ow, y + 0.01, z0), (ow, y + 0.01, z1), (-ow, y + 0.01, z1)], facing=OUT)
    n = max(3, int(ow * 2 / 0.16))
    for k in range(1, n):
        x = -ow + ow * 2 * k / n
        p.box("Frame", (x - 0.011, y - 0.022, z0 + 0.03), (x + 0.011, y + 0.012, z1 - 0.045))


def fanlight_round(p, ow, spring, y, rise=None, bars=5, mat="Frame"):
    """A half-round (or segmental) glazed light with radiating bars."""
    rise = ow if rise is None else rise
    out = outline_arch(ow, spring, spring, rise, segs=14)[1:-1]
    p.poly("Glass", [(x, y + 0.01, z) for (x, z) in out], facing=OUT)
    p.box(mat, (-ow, y - 0.03, spring - 0.05), (ow, y + 0.04, spring + 0.03), bevel=0.006)   # transom
    # frame following the arch
    R = (ow * ow + rise * rise) / (2 * rise)
    cz = spring + rise - R
    a0 = math.atan2(spring - cz, -ow)
    a1 = math.atan2(spring - cz, ow)
    segs = 14
    for k in range(segs):
        b0 = a0 + (a1 - a0) * k / segs
        b1 = a0 + (a1 - a0) * (k + 1) / segs
        pts = [((R - 0.05) * math.cos(b0), cz + (R - 0.05) * math.sin(b0)),
               ((R - 0.05) * math.cos(b1), cz + (R - 0.05) * math.sin(b1)),
               (R * math.cos(b1), cz + R * math.sin(b1)), (R * math.cos(b0), cz + R * math.sin(b0))]
        p.prism(mat, pts, "y", y - 0.02, y + 0.04)
    # radiating glazing bars from a small half-round hub
    hub = 0.075
    for k in range(1, bars + 1):
        a = math.pi * k / (bars + 1)
        ex, ez = math.cos(a), math.sin(a)
        # how far the arch is along this ray from the middle of the transom
        b = ez * (spring - cz)
        c = (spring - cz) ** 2 - R * R
        tmax = -b + math.sqrt(max(b * b - c, 0.0)) - 0.04
        mid = (hub + tmax) / 2
        ln = tmax - hub + 0.02
        cx, czz = ex * mid, spring + ez * mid
        p.box(mat, (cx - 0.012, y - 0.022, czz - ln / 2), (cx + 0.012, y + 0.012, czz + ln / 2),
              rot=Matrix.Rotation(math.pi / 2 - a, 3, "Y"))
    p.prism(mat, [(hub * math.cos(math.pi * k / 8), spring + 0.02 + hub * math.sin(math.pi * k / 8)) for k in range(9)],
            "y", y - 0.026, y + 0.012)


def step(p, ow, depth_in, h=0.15, out=0.30, extra=0.14):
    """Stone door step: a slab through the reveal and a wider tread in front."""
    p.box("Stone", (-ow, -0.02, 0.0), (ow, depth_in, h), bevel=0.008, shade=0.92)
    p.box("Stone", (-ow - extra, -out, 0.0), (ow + extra, 0.0, h - 0.02), bevel=0.012, shade=0.88)
