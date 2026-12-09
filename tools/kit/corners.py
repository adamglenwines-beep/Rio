"""Borgo building kit: corner pieces.

A corner piece stands at a corner of the house's footprint and covers CORNER_LEG (0.3 m) of
each of the two walls that meet there; the bays fill the wall between corner pieces.
Made for interior angles of 90, 105, 120 and 135 degrees, in ground and upper heights.

Blender layout: the corner is at the origin. Leg A is the end of the wall you are looking at
(it runs from x = -leg to 0 on the y = 0 plane, facing -Y like every bay). Leg B is the start
of the next wall round the corner to the right.

Nodes: Corner (the two plaster faces), Quoins (painted corner stones), Plinth and String
(ground pieces only), CornicePoor / Cornice / CorniceRich (shown on the top floor only).
The trim nodes use the same profiles as the bays' plinth and the trim runs, so they join up.
"""
import math

from kit_common import *  # noqa: F401,F403
from parts import PLINTH_PROFILE, STRING_PROFILE, CORNICE_PROFILES


def _frame(theta):
    th = math.radians(theta)
    d_b = Vector((-math.cos(th), math.sin(th)))      # direction leg B runs from the corner
    n_b = Vector((math.sin(th), math.cos(th)))       # leg B's outward normal
    return d_b, n_b, -math.cos(th)                    # last: nA . nB


def sweep_corner(p, mat, profile, theta, la, lb, z=0.0, shade=1.0):
    """Run a moulding (profile = [(out, up), ...]) along leg A, round the corner with a mitre,
    and along leg B. la, lb: how far it runs along each leg."""
    d_b, n_b, dot = _frame(theta)
    n_a = Vector((0.0, -1.0))
    co = sum(q[0] for q in profile) / len(profile)
    cu = sum(q[1] for q in profile) / len(profile)

    def a_end(o):
        return Vector((-la, -o))

    def mitre(o):
        return (n_a + n_b) * (o / (1.0 + dot))

    def b_end(o):
        return d_b * lb + n_b * o

    def P(v2, u):
        return Vector((v2.x, v2.y, z + u))

    ref_a = P(Vector((-la / 2, -co)), cu)
    ref_b = P(d_b * (lb / 2) + n_b * co, cu)
    n = len(profile)
    for i in range(n):
        (o0, u0), (o1, u1) = profile[i], profile[(i + 1) % n]
        if o0 < 1e-6 and o1 < 1e-6:
            continue        # the face against the wall is never seen
        qa = [P(a_end(o0), u0), P(mitre(o0), u0), P(mitre(o1), u1), P(a_end(o1), u1)]
        p.poly(mat, qa, facing=sum(qa, Vector()) / 4 - ref_a, shade=shade)
        qb = [P(mitre(o0), u0), P(b_end(o0), u0), P(b_end(o1), u1), P(mitre(o1), u1)]
        p.poly(mat, qb, facing=sum(qb, Vector()) / 4 - ref_b, shade=shade)
    p.poly(mat, [P(a_end(o), u) for (o, u) in profile], facing=(-1, 0, 0), shade=shade)
    p.poly(mat, [P(b_end(o), u) for (o, u) in profile], facing=(d_b.x, d_b.y, 0), shade=shade)


def build_corner(theta, level):
    h = HEIGHTS[level]
    L = CORNER_LEG
    d_b, n_b, _ = _frame(theta)
    objs = []
    c = Part("Corner")
    c.quad("Plaster", [(-L, 0, 0), (0, 0, 0), (0, 0, h), (-L, 0, h)], facing=(0, -1, 0))
    bx, by = d_b.x * L, d_b.y * L
    c.quad("Plaster", [(0, 0, 0), (bx, by, 0), (bx, by, h), (0, 0, h)], facing=(n_b.x, n_b.y, 0))
    objs.append(c.finish())

    q = Part("Quoins")
    n = 8
    ch = h / n
    prof = [(0.0, 0.012), (0.02, 0.012), (0.028, 0.022), (0.028, ch - 0.022), (0.02, ch - 0.012), (0.0, ch - 0.012)]
    for k in range(n):
        la, lb = (0.42, 0.27) if k % 2 == 0 else (0.27, 0.42)
        sweep_corner(q, "Trim", prof, theta, la, lb, z=k * ch, shade=1.0 - 0.04 * (k % 3))
    objs.append(q.finish())

    if level == "ground":
        s = Part("Plinth")
        sweep_corner(s, "Stone", PLINTH_PROFILE, theta, L, L, shade=0.9)
        objs.append(s.finish())
        s = Part("String")
        sweep_corner(s, "Trim", STRING_PROFILE, theta, L, L, z=GROUND_H)
        objs.append(s.finish())
    for name, prof in CORNICE_PROFILES.items():
        s = Part(name)
        sweep_corner(s, "Trim", prof, theta, L, L, z=h)
        if name == "CorniceRich":
            # two dentils on each leg, like the runs
            phi = math.atan2(d_b.y, d_b.x)
            for k in range(2):
                xc = 0.075 + 0.15 * k
                s.box("Trim", (-xc - 0.045, -0.085, h - 0.395), (-xc + 0.045, 0.0, h - 0.31), shade=0.97)
                s.box("Trim", (xc - 0.045, -0.085, h - 0.395), (xc + 0.045, 0.0, h - 0.31), shade=0.97,
                      pivot=(Matrix.Rotation(phi, 3, "Z"), Vector((0, 0, 0))))
        objs.append(s.finish())
    meta = {
        "kind": "corner", "angle": theta, "leg": L, "base": ["Corner"],
        "options": {"quoins": "Quoins", "plinth": "Plinth", "string": "String"} if level == "ground"
        else {"quoins": "Quoins"},
        "cornice": {"poor": "CornicePoor", "middle": "Cornice", "rich": "CorniceRich"},
    }
    return objs, meta


def register(add):
    for theta in CORNER_ANGLES + CORNER_ANGLES_SHARP:
        for level in ("ground", "upper"):
            add(f"corner_{int(theta)}_{level}", build_corner, (theta, level), CORNER_LEG, level)


# ---------------------------------------------------------------- preview

def sheet_corners(out_dir):
    """Each corner angle as a two-storey corner with a bay on either side, quoins on some."""
    import os
    import preview
    clear_scene()
    x = 0.0
    for i, theta in enumerate(CORNER_ANGLES):
        d_b, n_b, _ = _frame(theta)
        phi = math.atan2(d_b.y, d_b.x)
        rich = i % 2 == 1
        for lvl, (level, z) in enumerate((("ground", 0.0), ("upper", GROUND_H))):
            show = ["Corner"]
            if i != 2:
                show.append("Quoins")
            if level == "ground":
                show += ["Plinth", "String"]
            else:
                show.append("CorniceRich" if rich else "Cornice")
            preview.place(f"corner_{theta}_{level}", x, z, show)
            # wall A: one bay to the left; wall B: one bay round the corner
            a_id = "window_2400_ground" if level == "ground" else "window_2400_upper"
            preview.bay(a_id, x - CORNER_LEG - 1.2, z)
            cb = d_b * (CORNER_LEG + 1.2)
            objs_before = set(bpy.data.objects)
            preview.bay(a_id, 0.0, z, shut="CC" if lvl else "OO")
            for o in set(bpy.data.objects) - objs_before:
                o.rotation_euler = (0, 0, phi)
                # the bay was built at local (0, 0, z); move it to its place on wall B
                off = Vector((o.location.x, o.location.y))
                o.location = (x + cb.x + off.x * math.cos(phi), cb.y + off.x * math.sin(phi), o.location.z)
            for node, zz in ((("String", GROUND_H),) if level == "ground" else ((("CorniceRich" if rich else "Cornice"), z + UPPER_H),)):
                preview.place("trim_2400", x - CORNER_LEG - 1.2, zz, [node])
                before = set(bpy.data.objects)
                preview.place("trim_2400", 0.0, zz, [node])
                for o in set(bpy.data.objects) - before:
                    o.rotation_euler = (0, 0, phi)
                    o.location = (x + cb.x, cb.y, zz)
        x += 6.2
    cam = render_setup(res=(1800, 800), samples=40, sun_rot=(58, 0, -20))
    os.makedirs(out_dir, exist_ok=True)
    render_shot(cam, (x / 2 + 3.0, -21.0, 5.5), (x / 2 - 3.6, 0, 3.0), os.path.join(out_dir, "corners.jpg"), 50)
    render_shot(cam, (4.0, -6.5, 4.6), (0.2, 0.3, 4.4), os.path.join(out_dir, "corner-90-close.jpg"), 40)
    render_shot(cam, (16.6, -6.5, 4.6), (12.8, 0.6, 4.4), os.path.join(out_dir, "corner-120-close.jpg"), 40)


SHEETS = {"corners": sheet_corners}
