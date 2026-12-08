"""Borgo building kit: 2.4 m window bay, built in Blender (bpy) from code.

Run:  python3 tools/kit/make_bay.py [--render /tmp/kit_renders]
Writes godot/kit/bay_2400_upper.glb and godot/kit/bay_2400_ground.glb.

Kit rules (decided 8 Dec 2026):
- Bays are 2.4 m (normal) or 1.8 m (narrow) wide; the game stretches them up to ~7% to fit.
- Floor heights: ground 3.3 m, upper 2.95 m.
- Pivot: bottom-centre of the wall's OUTER face. In Blender the piece faces -Y (front view),
  wall body runs into +Y. After glTF export that is: faces +Z in Godot, body runs into -Z.
- Depths: shutters almost flush with the wall, frame and glass set back 0.25 m.
- Material names are slots the game overrides: Plaster (house wall shader), Trim (painted
  surround), Sill (stone), Frame, Glass, Interior, Shutter (house shutter colour), Iron.

Nodes in each .glb: "Bay" (wall, surround, sill, frame, glass), "ShuttersOpen", "ShuttersClosed".
The game shows one of the two shutter nodes per window.
"""
import math
import os
import sys

import bpy  # must come first: it makes bmesh and mathutils importable
import bmesh
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT, "godot", "kit")

BAY_W = 2.4
WALL_T = 0.45        # wall thickness (only the reveal shows it)
REVEAL = 0.25        # frame and glass sit this far back
WIN_W = 1.0          # clear opening width
SURR_W = 0.15        # painted surround band
SURR_OUT = 0.016     # how proud the surround stands

VARIANTS = {
    # name: (bay height, sill height, head height)
    "upper": (2.95, 0.85, 2.45),
    "ground": (3.3, 1.0, 2.6),
}

COLOURS = {
    "Plaster": ((0.80, 0.30, 0.22), 0.9),
    "Trim": ((0.82, 0.78, 0.68), 0.75),
    "Sill": ((0.72, 0.70, 0.66), 0.8),
    "Frame": ((0.86, 0.84, 0.78), 0.55),
    "Glass": ((0.03, 0.04, 0.05), 0.08),
    "Interior": ((0.05, 0.04, 0.035), 1.0),
    "Shutter": ((0.25, 0.47, 0.27), 0.6),
    "Iron": ((0.06, 0.06, 0.06), 0.5),
}


# ---------------------------------------------------------------- helpers

def material(name):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    col, rough = COLOURS[name]
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*col, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    if name == "Iron":
        bsdf.inputs["Metallic"].default_value = 0.6
    return m


class Part:
    """Collects boxes into one bmesh, one material index per material name."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.mats = []

    def _mi(self, mat):
        if mat not in self.mats:
            self.mats.append(mat)
        return self.mats.index(mat)

    def box(self, mat, lo, hi, bevel=0.0, rot=None, pivot=None):
        """Axis-aligned box from lo to hi (Blender coords), optional chamfer and rotation."""
        tmp = bmesh.new()
        bmesh.ops.create_cube(tmp, size=1.0)
        size = Vector(hi) - Vector(lo)
        centre = (Vector(hi) + Vector(lo)) * 0.5
        bmesh.ops.scale(tmp, vec=size, verts=tmp.verts)
        if bevel > 0:
            b = min(bevel, min(size) * 0.45)
            bmesh.ops.bevel(tmp, geom=list(tmp.edges), offset=b, segments=1,
                            affect="EDGES", profile=0.5)
        if rot is not None:
            bmesh.ops.rotate(tmp, verts=tmp.verts, cent=(0, 0, 0), matrix=rot)
        bmesh.ops.translate(tmp, vec=centre, verts=tmp.verts)
        if pivot is not None:   # (matrix, about) extra transform about a point
            mtx, about = pivot
            bmesh.ops.rotate(tmp, verts=tmp.verts, cent=about, matrix=mtx)
        mi = self._mi(mat)
        for f in tmp.faces:
            f.material_index = mi
        me = bpy.data.meshes.new("tmp")
        tmp.to_mesh(me)
        tmp.free()
        self.bm.from_mesh(me)
        bpy.data.meshes.remove(me)

    def quad(self, mat, pts):
        vs = [self.bm.verts.new(p) for p in pts]
        f = self.bm.faces.new(vs)
        f.material_index = self._mi(mat)

    def finish(self):
        me = bpy.data.meshes.new(self.name)
        self.bm.normal_update()
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.mats:
            me.materials.append(material(m))
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


# ---------------------------------------------------------------- the bay

def build_wall(p, h, sill, head):
    """Plaster wall with a rectangular hole, as four blocks, plus the reveal."""
    hw = BAY_W / 2
    ow = WIN_W / 2
    p.box("Plaster", (-hw, 0, 0), (-ow, WALL_T, h))          # left of opening
    p.box("Plaster", (ow, 0, 0), (hw, WALL_T, h))            # right
    p.box("Plaster", (-ow, 0, 0), (ow, WALL_T, sill))        # below
    p.box("Plaster", (-ow, 0, head), (ow, WALL_T, h))        # above
    # dark room behind the glass
    p.quad("Interior", [(-ow, WALL_T, sill), (ow, WALL_T, sill), (ow, WALL_T, head), (-ow, WALL_T, head)])


def build_surround(p, sill, head):
    ow = WIN_W / 2
    y0, y1 = -SURR_OUT, 0.002
    cap = 0.06
    p.box("Trim", (-ow - SURR_W, y0, sill - 0.02), (-ow, y1, head + SURR_W), bevel=0.006)
    p.box("Trim", (ow, y0, sill - 0.02), (ow + SURR_W, y1, head + SURR_W), bevel=0.006)
    p.box("Trim", (-ow, y0, head), (ow, y1, head + SURR_W), bevel=0.006)
    # small moulded cap over the head: a projecting band and a thinner step under it
    p.box("Trim", (-ow - SURR_W - 0.07, -0.06, head + SURR_W), (ow + SURR_W + 0.07, y1, head + SURR_W + cap), bevel=0.012)
    p.box("Trim", (-ow - SURR_W - 0.03, -0.035, head + SURR_W - 0.025), (ow + SURR_W + 0.03, y0, head + SURR_W), bevel=0.006)


def build_sill(p, sill):
    ow = WIN_W / 2
    p.box("Sill", (-ow - 0.12, -0.075, sill - 0.065), (ow + 0.12, REVEAL, sill + 0.005), bevel=0.012)


def build_frame(p, sill, head):
    ow = WIN_W / 2
    fy0, fy1 = REVEAL - 0.03, REVEAL + 0.045
    fw = 0.065
    p.box("Frame", (-ow, fy0, sill), (-ow + fw, fy1, head), bevel=0.006)
    p.box("Frame", (ow - fw, fy0, sill), (ow, fy1, head), bevel=0.006)
    p.box("Frame", (-ow, fy0, head - fw), (ow, fy1, head), bevel=0.006)
    p.box("Frame", (-ow, fy0, sill), (ow, fy1, sill + fw + 0.02), bevel=0.006)
    # two casements meeting in the middle
    p.box("Frame", (-0.045, fy0 - 0.01, sill), (0.045, fy1, head), bevel=0.006)
    # casement edges and glazing bars (three panes per casement)
    cy0, cy1 = REVEAL - 0.012, REVEAL + 0.02
    gz0, gz1 = sill + fw + 0.02, head - fw
    for side in (-1, 1):
        x_out = side * (ow - fw)
        x_in = side * 0.045
        xa, xb = sorted((x_out, x_in))
        p.box("Frame", (xa, cy0, gz0), (xb, cy1, gz0 + 0.045), bevel=0.004)
        p.box("Frame", (xa, cy0, gz1 - 0.045), (xb, cy1, gz1), bevel=0.004)
        for k in (1, 2):
            z = gz0 + (gz1 - gz0) * k / 3
            p.box("Frame", (xa, cy0 + 0.004, z - 0.013), (xb, cy1 - 0.004, z + 0.013), bevel=0.003)
    gy = REVEAL + 0.004
    p.quad("Glass", [(-ow + fw, gy, gz0), (ow - fw, gy, gz0), (ow - fw, gy, gz1), (-ow + fw, gy, gz1)])


def shutter_leaf(p, x_hinge, side, sill, head, open_angle, y_hinge):
    """One louvred leaf. side=-1 hinges on the left jamb, +1 on the right.
    open_angle: 0 = closed across the opening, 180 = folded flat against the wall."""
    lw = WIN_W / 2 + 0.01
    lh = head - sill - 0.01
    t = 0.04
    st = 0.055      # stile width
    rail = 0.07
    z0 = sill + 0.005
    # build closed, with the hinge edge at x_hinge, leaf running towards the centre
    sgn = -side
    def X(u):
        return x_hinge + sgn * u
    parts = []
    def add(u0, u1, v0, v1, y0, y1, bevel=0.004, mat="Shutter"):
        a, b = sorted((X(u0), X(u1)))
        parts.append((mat, (a, y0, z0 + v0), (b, y1, z0 + v1), bevel))
    yb, yf = y_hinge, y_hinge + t
    add(0, st, 0, lh, yb, yf)
    add(lw - st, lw, 0, lh, yb, yf)
    add(st, lw - st, 0, rail, yb, yf)
    add(st, lw - st, lh - rail, lh, yb, yf)
    mid = lh * 0.42
    add(st, lw - st, mid - 0.035, mid + 0.035, yb, yf)
    # louvres: thin slats tilted 45 degrees, overlapping when seen straight on;, each panel filled
    slats = []
    for (v0, v1) in ((rail, mid - 0.035), (mid + 0.035, lh - rail)):
        n = max(1, int((v1 - v0) / 0.038))
        step = (v1 - v0) / n
        for i in range(n):
            vc = v0 + step * (i + 0.5)
            slats.append(vc)
    rot = Matrix.Rotation(math.radians(45), 3, "X")
    for vc in slats:
        a, b = sorted((X(st - 0.004), X(lw - st + 0.004)))
        parts.append(("Shutter_slat", (a, yb + t * 0.5 - 0.026, z0 + vc - 0.0045), (b, yb + t * 0.5 + 0.026, z0 + vc + 0.0045), 0.0, rot))
    # iron hinge straps on the outer face
    for v in (0.16, lh - 0.16):
        add(0.0, 0.22, v - 0.016, v + 0.016, yb - 0.004, yb, bevel=0.002, mat="Iron")
    # folding back: 180 degrees, minus a few so the free edge stands slightly off the wall
    ang = (180.0 - (180.0 - open_angle) * side) if open_angle else 0.0
    pivot = Matrix.Rotation(math.radians(ang), 3, "Z")
    about = Vector((x_hinge, y_hinge, 0))
    for part in parts:
        mat, lo, hi, bev = part[0], part[1], part[2], part[3]
        rot_ = part[4] if len(part) > 4 else None
        m = "Shutter" if mat == "Shutter_slat" else mat
        p.box(m, lo, hi, bevel=bev, rot=rot_, pivot=(pivot, about) if open_angle else None)


def build_shutters(name, sill, head, opened):
    p = Part(name)
    ow = WIN_W / 2
    for side in (-1, 1):
        x_h = side * ow
        if opened:
            # folded back against the wall, just proud of the surround, a touch off flat
            shutter_leaf(p, x_h, side, sill, head, 176.0, -0.036)
        else:
            # closed inside the outer edge of the opening, nearly flush with the wall
            shutter_leaf(p, x_h, side, sill, head, 0.0, 0.004)
        # hinge pins
        p.box("Iron", (x_h - 0.008, -0.03, sill + 0.14), (x_h + 0.008, -0.004, sill + 0.19), bevel=0.003)
        p.box("Iron", (x_h - 0.008, -0.03, head - 0.19), (x_h + 0.008, -0.004, head - 0.14), bevel=0.003)
        if opened:
            # shutter catch on the wall that holds the open leaf
            cx = side * (ow + WIN_W / 2 + 0.06)
            p.box("Iron", (cx - 0.012, -0.07, sill + 0.25), (cx + 0.012, 0.0, sill + 0.29), bevel=0.003)
    return p.finish()


def build_variant(tag):
    h, sill, head = VARIANTS[tag]
    bay = Part("Bay")
    build_wall(bay, h, sill, head)
    build_surround(bay, sill, head)
    build_sill(bay, sill)
    build_frame(bay, sill, head)
    objs = [bay.finish(), build_shutters("ShuttersOpen", sill, head, True),
            build_shutters("ShuttersClosed", sill, head, False)]
    return objs


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def export(objs, path):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True)


# ---------------------------------------------------------------- preview render

def render_preview(out_dir):
    """A 3 x 3 test wall (ground + two upper floors) with mixed shutters, two camera angles."""
    clear_scene()
    sc = bpy.context.scene
    rows = [("ground", 0.0), ("upper", 3.3), ("upper", 6.25)]
    pattern = [[True, False, True], [False, True, True], [True, True, False]]
    for r, (tag, z) in enumerate(rows):
        for c in range(3):
            objs = build_variant(tag)
            keep = "ShuttersOpen" if pattern[r][c] else "ShuttersClosed"
            for o in objs:
                if o.name.startswith("Shutters") and not o.name.startswith(keep):
                    bpy.data.objects.remove(o)
                    continue
                o.location = ((c - 1) * BAY_W, 0, z)
    # ground plane
    bpy.ops.mesh.primitive_plane_add(size=20, location=(0, -4, 0))
    sun = bpy.data.lights.new("Sun", "SUN")
    sun.energy = 4.0
    sun.angle = math.radians(1.5)
    sun.color = (1.0, 0.92, 0.80)
    so = bpy.data.objects.new("Sun", sun)
    so.rotation_euler = (math.radians(55), 0, math.radians(-40))
    sc.collection.objects.link(so)
    world = bpy.data.worlds.new("W")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.68, 0.85, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.8
    sc.world = world
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 48
    sc.cycles.device = "CPU"
    sc.render.resolution_x = 1000
    sc.render.resolution_y = 1000
    sc.view_settings.view_transform = "AgX"
    cam = bpy.data.cameras.new("Cam")
    cam.lens = 50
    co = bpy.data.objects.new("Cam", cam)
    sc.collection.objects.link(co)
    sc.camera = co
    shots = {
        "wall-front": ((2.5, -13.5, 4.6), (0, 0, 4.4)),
        "wall-angle": ((-7.5, -8.5, 3.0), (0, 0, 4.0)),
        "window-close": ((1.6, -3.2, 5.4), (0, 0, 4.9)),
    }
    os.makedirs(out_dir, exist_ok=True)
    for name, (loc, target) in shots.items():
        co.location = loc
        d = Vector(target) - Vector(loc)
        co.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(out_dir, name + ".png")
        bpy.ops.render.render(write_still=True)


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for tag in VARIANTS:
        clear_scene()
        objs = build_variant(tag)
        export(objs, os.path.join(OUT_DIR, f"bay_2400_{tag}.glb"))
        print("wrote", tag)
    if "--render" in sys.argv:
        render_preview(sys.argv[sys.argv.index("--render") + 1])


if __name__ == "__main__":
    main()
