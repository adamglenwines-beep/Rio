"""Borgo building kit: builds every piece in Blender and writes them to godot/kit/*.glb, and the
piece list to godot/data/kit.json.

Run:  python3 tools/kit/make_kit.py                 (all pieces)
      python3 tools/kit/make_kit.py --only window   (ids starting with "window")
      python3 tools/kit/make_kit.py --render /tmp/kit_renders [--sheet bays|ground|...]

Shared numbers are in kit_common.py, shapes in parts.py. Rules for using the pieces (which bay
where, shutters, balconies) are the hand-edited "rules" part of kit.json, read by
godot/scripts/facade.gd.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from kit_common import *  # noqa: F401,F403
from parts import *  # noqa: F401,F403

WEALTH_NODES = {"poor": ["SurroundPoor"], "middle": ["Surround"], "rich": ["SurroundRich"]}


def _mm(x):
    return int(round(x * 1000))


def _surrounds(ow, sill_z, head, narrow, apron=True, only=None):
    objs = []
    bands = {"SurroundPoor": 0.08 if narrow else 0.09, "Surround": 0.12 if narrow else 0.15,
             "SurroundRich": 0.13 if narrow else 0.16}
    for name, fn in SURROUNDS.items():
        if only and name not in only:
            continue
        s = Part(name)
        if name == "SurroundRich":
            fn(s, ow, sill_z, head, band=bands[name], apron=apron)
        else:
            fn(s, ow, sill_z, head, band=bands[name])
        objs.append(s.finish())
    return objs


def _plinth_node(spans):
    p = Part("Plinth")
    plinth(p, spans)
    return p.finish()


# ---------------------------------------------------------------- bays with windows

def build_window(width, level, small=False):
    h = HEIGHTS[level]
    narrow = width < 2.0
    ow = 0.38 if narrow else 0.5
    if small:
        sill_z, head = 1.0, 2.2
    elif level == "upper":
        sill_z, head = 0.85, 2.45
    else:
        sill_z, head = 1.0, 2.6
    wall = Part("Wall")
    out = outline_rect(ow, sill_z, head)
    wall_front(wall, width, h, out)
    reveals(wall, out, REVEAL)
    interior(wall, out, WALL_T)
    sill(wall, ow, sill_z)
    window_frame(wall, ow, sill_z, head, panes=2 if small else 3)
    objs = [wall.finish()] + _surrounds(ow, sill_z, head, narrow)
    meta = {
        "kind": "window_small" if small else "window", "base": ["Wall"], "wealth": WEALTH_NODES,
        "attach": {"shutter": {"piece": f"shutter_{_mm(ow * 2)}x{_mm(head - sill_z)}", "at": [0, sill_z]},
                   "window_box": {"piece": "windowbox", "node": "Box760" if narrow else "Box1000", "at": [0, sill_z]}},
        "opening": {"half_width": ow, "sill": sill_z, "head": head},
    }
    if level == "ground":
        objs.append(_plinth_node([(-width / 2, width / 2)]))
        meta["options"] = {"plinth": "Plinth"}
    return objs, meta


def build_balcony(width):
    h = UPPER_H
    narrow = width < 2.0
    ow = 0.40 if narrow else 0.525
    z0, head = 0.05, 2.35
    wall = Part("Wall")
    out = outline_rect(ow, 0.0, head)
    wall_front(wall, width, h, out)
    reveals(wall, out, REVEAL)
    interior(wall, out, WALL_T)
    wall.box("Stone", (-ow, -0.01, 0.0), (ow, REVEAL, z0), shade=0.9)
    window_frame(wall, ow, z0, head, panes=3, panel=0.42)
    b = Part("Balcony")
    balcony(b, ow, 1.72 if narrow else 2.2, corbels=2)
    objs = [wall.finish(), b.finish()] + _surrounds(ow, z0 + 0.02, head, narrow, apron=False)
    meta = {
        "kind": "balcony", "base": ["Wall", "Balcony"], "wealth": WEALTH_NODES,
        "attach": {"shutter": {"piece": f"shutter_{_mm(ow * 2)}x{_mm(head - z0)}", "at": [0, z0]}},
        "opening": {"half_width": ow, "sill": z0, "head": head},
    }
    return objs, meta


def build_plain(width, level):
    wall = Part("Wall")
    wall_front(wall, width, HEIGHTS[level])
    objs = [wall.finish()]
    meta = {"kind": "plain", "base": ["Wall"]}
    if level == "ground":
        objs.append(_plinth_node([(-width / 2, width / 2)]))
        meta["options"] = {"plinth": "Plinth"}
    return objs, meta


# ---------------------------------------------------------------- ground-floor doors and arches

def build_door(width):
    """Plank door with a stone surround and a barred fanlight."""
    h = GROUND_H
    narrow = width < 2.0
    ow = 0.45 if narrow else 0.52
    st = 0.15                     # step height
    door_top, fan_top = 2.18, 2.6
    y = DOOR_REVEAL
    wall = Part("Wall")
    out = outline_rect(ow, 0.0, fan_top)
    wall_front(wall, width, h, out)
    reveals(wall, out, y + 0.05, mat="Plaster", shade=0.8)
    interior(wall, out, WALL_T + 0.06)
    step(wall, ow, y + 0.05, h=st)
    plank_doors(wall, ow, st, door_top, y - 0.02)
    fanlight_rect(wall, ow, door_top + 0.05, fan_top, y)
    objs = [wall.finish()]
    # middle: dressed stone jambs and lintel
    s = Part("Surround")
    stone_jambs(s, ow, st - 0.02, fan_top)
    s.box("Stone", (-ow - 0.23, -0.065, fan_top), (ow + 0.23, 0.06, fan_top + 0.2), bevel=0.014)
    objs.append(s.finish())
    # poor: a rough timber lintel and a faded painted band
    s = Part("SurroundPoor")
    s.box("Wood", (-ow - 0.16, -0.03, fan_top), (ow + 0.16, 0.08, fan_top + 0.16), bevel=0.012, shade=0.9)
    for sx in (-1, 1):
        xa, xb = sorted((sx * ow, sx * (ow + 0.09)))
        s.box("Trim", (xa, -0.005, st), (xb, 0.002, fan_top), shade=0.9)
    objs.append(s.finish())
    # rich: stone jambs, a frieze and a moulded hood on two consoles
    s = Part("SurroundRich")
    stone_jambs(s, ow, st - 0.02, fan_top, width=0.19, out=0.06)
    s.box("Stone", (-ow - 0.25, -0.07, fan_top), (ow + 0.25, 0.06, fan_top + 0.16), bevel=0.012)
    s.box("Stone", (-ow - 0.19, -0.05, fan_top + 0.16), (ow + 0.19, 0.01, fan_top + 0.27), shade=0.95)
    for sx in (-1, 1):
        xa, xb = sorted((sx * (ow + 0.10), sx * (ow + 0.23)))
        s.box("Stone", (xa, -0.11, fan_top + 0.12), (xb, 0.01, fan_top + 0.27), bevel=0.014)
        s.box("Stone", (xa + 0.02, -0.08, fan_top + 0.02), (xb - 0.02, 0.01, fan_top + 0.12), bevel=0.014)
    s.box("Stone", (-ow - 0.30, -0.10, fan_top + 0.25), (ow + 0.30, 0.01, fan_top + 0.27), bevel=0.006)
    s.box("Stone", (-ow - 0.34, -0.15, fan_top + 0.27), (ow + 0.34, 0.01, fan_top + 0.34), bevel=0.014)
    objs.append(s.finish())
    objs.append(_plinth_node([(-width / 2, -ow - 0.20), (ow + 0.20, width / 2)]))
    meta = {"kind": "door", "base": ["Wall"], "wealth": WEALTH_NODES, "options": {"plinth": "Plinth"},
            "opening": {"half_width": ow, "sill": 0.0, "head": fan_top}}
    return objs, meta


def build_archdoor(width):
    """Round-headed doorway: plank doors, half-round barred fanlight, stone arch."""
    h = GROUND_H
    narrow = width < 2.0
    ow = 0.5 if narrow else 0.6
    st = 0.15
    spring = 1.9
    y = DOOR_REVEAL
    wall = Part("Wall")
    out = outline_arch(ow, 0.0, spring, segs=14)
    wall_front(wall, width, h, out)
    reveals(wall, out, y + 0.05, shade=0.8)
    interior(wall, out, WALL_T + 0.06)
    step(wall, ow, y + 0.05, h=st)
    plank_doors(wall, ow, st, spring - 0.05, y - 0.02)
    fanlight_round(wall, ow, spring, y)
    objs = [wall.finish()]
    s = Part("Surround")
    stone_jambs(s, ow, st - 0.02, spring - 0.1, width=0.18)
    for sx in (-1, 1):   # impost blocks the arch springs from
        xa, xb = sorted((sx * (ow - 0.01), sx * (ow + 0.22)))
        s.box("Stone", (xa, -0.07, spring - 0.1), (xb, 0.06, spring), bevel=0.012)
    voussoirs(s, ow, spring, ring=0.18, n=9)
    objs.append(s.finish())
    s = Part("SurroundPoor")
    archivolt(s, ow, spring, band=0.09, out=0.005)
    for sx in (-1, 1):
        xa, xb = sorted((sx * ow, sx * (ow + 0.09)))
        s.box("Trim", (xa, -0.005, st), (xb, 0.002, spring), shade=0.9)
    objs.append(s.finish())
    s = Part("SurroundRich")
    stone_jambs(s, ow, st - 0.02, spring - 0.12, width=0.2, out=0.06)
    for sx in (-1, 1):
        xa, xb = sorted((sx * (ow - 0.015), sx * (ow + 0.25)))
        s.box("Stone", (xa, -0.09, spring - 0.12), (xb, 0.06, spring), bevel=0.014)
    voussoirs(s, ow, spring, ring=0.2, out=0.06, n=11)
    archivolt(s, ow + 0.2, spring, band=0.05, out=0.085, mat="Stone")
    objs.append(s.finish())
    objs.append(_plinth_node([(-width / 2, -ow - 0.21), (ow + 0.21, width / 2)]))
    meta = {"kind": "archdoor", "base": ["Wall"], "wealth": WEALTH_NODES, "options": {"plinth": "Plinth"},
            "opening": {"half_width": ow, "sill": 0.0, "head": spring + ow}}
    return objs, meta


def build_shop():
    """Shopfront arch: glazed double doors under a glazed fanlight, one step up."""
    width, h = BAY_W, GROUND_H
    ow = 0.92
    st = 0.14
    spring, rise = 1.85, 0.62
    y = DOOR_REVEAL
    wall = Part("Wall")
    out = outline_arch(ow, 0.0, spring, rise=rise, segs=14)
    wall_front(wall, width, h, out)
    reveals(wall, out, y + 0.05, shade=0.8)
    interior(wall, out, WALL_T + 0.06)
    step(wall, ow, y + 0.05, h=st, extra=0.06)
    window_frame(wall, ow, st, spring - 0.04, panes=2, panel=0.55, y=y, mat="Door")
    fanlight_round(wall, ow, spring, y, rise=rise, bars=3, mat="Door")
    objs = [wall.finish()]
    s = Part("Surround")
    archivolt(s, ow, spring, rise=rise, band=0.15, out=0.02)
    for sx in (-1, 1):
        xa, xb = sorted((sx * ow, sx * (ow + 0.15)))
        s.box("Trim", (xa, -0.02, st), (xb, 0.002, spring), bevel=0.005)
        xa, xb = sorted((sx * (ow - 0.01), sx * (ow + 0.19)))
        s.box("Trim", (xa, -0.045, spring - 0.09), (xb, 0.002, spring), bevel=0.01)
    objs.append(s.finish())
    s = Part("SurroundPoor")
    archivolt(s, ow, spring, rise=rise, band=0.09, out=0.005)
    objs.append(s.finish())
    s = Part("SurroundRich")
    stone_jambs(s, ow, st - 0.02, spring - 0.1, width=0.2, out=0.05)
    for sx in (-1, 1):
        xa, xb = sorted((sx * (ow - 0.01), sx * (ow + 0.24)))
        s.box("Stone", (xa, -0.08, spring - 0.1), (xb, 0.06, spring), bevel=0.012)
    voussoirs(s, ow, spring, rise=rise, ring=0.2, n=11)
    objs.append(s.finish())
    meta = {"kind": "shop", "base": ["Wall"], "wealth": WEALTH_NODES,
            "opening": {"half_width": ow, "sill": 0.0, "head": spring + rise}}
    return objs, meta


def build_boat():
    """Boat-store arch for harbour fronts: a wide round-headed opening in rough stone with
    heavy plank doors."""
    width, h = BAY_W, GROUND_H
    ow = 0.98
    spring = 1.35
    y = DOOR_REVEAL
    wall = Part("Wall")
    out = outline_arch(ow, 0.0, spring, segs=16)
    wall_front(wall, width, h, out)
    reveals(wall, out, y + 0.05, mat="Stone", shade=0.75)
    interior(wall, out, WALL_T + 0.06)
    wall.box("Stone", (-ow, -0.04, 0.0), (ow, y + 0.05, 0.04), shade=0.85)
    plank_doors(wall, ow, 0.04, spring, y - 0.02, arch=(spring, None))
    # long strap hinges
    for sx in (-1, 1):
        for z in (0.45, 1.25):
            xa, xb = sorted((sx * (ow - 0.6), sx * ow))
            wall.box("Iron", (xa, y - 0.03, z - 0.03), (xb, y - 0.02, z + 0.03), bevel=0.003)
    objs = [wall.finish()]
    s = Part("Surround")
    stone_jambs(s, ow, 0.0, spring, width=0.2, out=0.045, course=0.34)
    voussoirs(s, ow, spring, ring=0.22, out=0.045, n=11)
    objs.append(s.finish())
    meta = {"kind": "boat", "base": ["Wall", "Surround"],
            "opening": {"half_width": ow, "sill": 0.0, "head": spring + ow}}
    return objs, meta


# ---------------------------------------------------------------- shutters, window box

def build_shutters(ow, lh):
    objs = shutter_set(ow, lh, "louvre")
    poor = shutter_set(ow, lh, "plank", "_Poor")
    meta = {"kind": "shutter", "leaf_nodes": "Shut{side}_{state}{suffix}", "suffix": {"poor": "_Poor", "middle": "", "rich": ""},
            "width": ow * 2, "height": lh}
    return objs + poor, meta


def build_windowbox():
    objs = []
    for name, half in (("Box1000", 0.43), ("Box760", 0.33)):
        p = Part(name)
        prof = [(-0.265, 0.15), (-0.085, 0.15), (-0.10, -0.02), (-0.25, -0.02)]
        p.prism("Terracotta", prof, "x", -half, half)
        p.box("Terracotta", (-half - 0.012, -0.275, 0.13), (half + 0.012, -0.075, 0.16), bevel=0.006, shade=1.06)
        p.quad("Plant", [(-half + 0.02, -0.255, 0.155), (half - 0.02, -0.255, 0.155), (half - 0.02, -0.095, 0.155),
                         (-half + 0.02, -0.095, 0.155)], facing=(0, 0, 1), shade=0.35)
        for sx in (-1, 1):
            x = sx * (half - 0.14)
            p.box("Iron", (x - 0.01, -0.27, -0.035), (x + 0.01, 0.0, -0.02))
            p.box("Iron", (x - 0.01, -0.02, -0.2), (x + 0.01, 0.0, -0.02))
            p.box("Iron", (x - 0.008, -0.14, -0.035), (x + 0.008, -0.125, 0.115), rot=Matrix.Rotation(0.95, 3, "X"),
                  pivot=(Matrix.Identity(3), Vector((0, 0, 0))))
        n = 5 if half > 0.4 else 4
        for i in range(n):
            x = -half + (half * 2) * (i + 0.5) / n
            p.blob("Plant", (x, -0.175, 0.22 + 0.02 * (i % 2)), (0.2, 0.2, 0.17), shade=0.85 + 0.1 * (i % 3), seed=i)
            p.blob("Plant", (x + 0.04, -0.27, 0.12 - 0.03 * (i % 2)), (0.15, 0.09, 0.16), shade=0.8, seed=i + 20)
            for j in range(3):
                p.blob("Flower", (x - 0.06 + 0.06 * j, -0.2 - 0.03 * ((i + j) % 2), 0.29 + 0.025 * ((i + j) % 3)),
                       (0.075, 0.075, 0.06), shade=1.0 - 0.12 * ((i + j) % 2), seed=i * 7 + j, subdiv=1)
        objs.append(p.finish())
    return objs, {"kind": "windowbox", "width": 1.0, "height": 0.4}


# ---------------------------------------------------------------- trim runs

def build_trim(width):
    hw = width / 2
    objs = []
    p = Part("String")
    run(p, "Trim", STRING_PROFILE, -hw, hw)
    objs.append(p.finish())
    for name, prof in CORNICE_PROFILES.items():
        p = Part(name)
        run(p, "Trim", prof, -hw, hw)
        if name == "CorniceRich":
            dentils(p, -hw, hw, 0.0)
        objs.append(p.finish())
    meta = {"kind": "trim", "anchors": {"String": "floor_line", "CornicePoor": "wall_top", "Cornice": "wall_top",
                                         "CorniceRich": "wall_top"},
            "cornice": {"poor": "CornicePoor", "middle": "Cornice", "rich": "CorniceRich"}, "string": "String"}
    return objs, meta


# ---------------------------------------------------------------- the list of pieces

def build_updoor(width):
    """A plain plank door for an upper floor (v1.43): where a house stands between two lanes at
    different heights, its door on the higher lane is a storey up."""
    h = UPPER_H
    narrow = width < 2.0
    ow = 0.45 if narrow else 0.52
    st = 0.15
    head = 2.32
    y = DOOR_REVEAL - 0.14          # upper walls are thinner: the door sits less deep
    wall = Part("Wall")
    out = outline_rect(ow, 0.0, head)
    wall_front(wall, width, h, out)
    reveals(wall, out, y + 0.05, mat="Plaster", shade=0.8)
    interior(wall, out, WALL_T + 0.06)
    step(wall, ow, y + 0.05, h=st)
    plank_doors(wall, ow, st, head, y - 0.02)
    objs = [wall.finish()]
    s = Part("Surround")
    stone_jambs(s, ow, st - 0.02, head)
    s.box("Stone", (-ow - 0.23, -0.065, head), (ow + 0.23, 0.06, head + 0.2), bevel=0.014)
    objs.append(s.finish())
    s = Part("SurroundPoor")
    s.box("Wood", (-ow - 0.16, -0.03, head), (ow + 0.16, 0.08, head + 0.16), bevel=0.012, shade=0.9)
    objs.append(s.finish())
    s = Part("SurroundRich")
    stone_jambs(s, ow, st - 0.02, head, width=0.19, out=0.06)
    s.box("Stone", (-ow - 0.25, -0.07, head), (ow + 0.25, 0.06, head + 0.18), bevel=0.012)
    s.box("Stone", (-ow - 0.32, -0.13, head + 0.18), (ow + 0.32, 0.01, head + 0.25), bevel=0.014)
    objs.append(s.finish())
    meta = {"kind": "door", "base": ["Wall"], "wealth": WEALTH_NODES,
            "opening": {"half_width": ow, "sill": 0.0, "head": head}}
    return objs, meta


def registry():
    reg = []

    def add(pid, fn, args, width, level):
        reg.append({"id": pid, "fn": fn, "args": args, "width": width, "level": level})

    for w in (BAY_W, BAY_N):
        mm = _mm(w)
        for level in ("upper", "ground"):
            add(f"window_{mm}_{level}", build_window, (w, level), w, level)
            add(f"plain_{mm}_{level}", build_plain, (w, level), w, level)
        add(f"windowsmall_{mm}_upper", build_window, (w, "upper", True), w, "upper")
        add(f"balcony_{mm}_upper", build_balcony, (w,), w, "upper")
        add(f"door_{mm}_ground", build_door, (w,), w, "ground")
        add(f"door_{mm}_upper", build_updoor, (w,), w, "upper")
        add(f"archdoor_{mm}_ground", build_archdoor, (w,), w, "ground")
        add(f"trim_{mm}", build_trim, (w,), w, "any")
    add("shop_2400_ground", build_shop, (), BAY_W, "ground")
    add("boat_2400_ground", build_boat, (), BAY_W, "ground")
    for ow, lh in ((0.5, 1.6), (0.38, 1.6), (0.5, 1.2), (0.38, 1.2), (0.525, 2.3), (0.40, 2.3)):
        add(f"shutter_{_mm(ow * 2)}x{_mm(lh)}", build_shutters, (ow, lh), ow * 2, "any")
    add("windowbox", build_windowbox, (), 1.0, "any")
    try:
        import corners
        corners.register(add)
    except ImportError:
        pass
    try:
        import fixings
        fixings.register(add)
    except ImportError:
        pass
    try:
        import hillside
        hillside.register(add)
    except ImportError:
        pass
    try:
        import terrace
        terrace.register(add)
    except ImportError:
        pass
    try:
        import rocks
        rocks.register(add)
    except ImportError:
        pass
    return reg


def build_piece(entry):
    """Build one piece in the current (empty) scene; returns (objects, kit.json entry)."""
    objs, meta = entry["fn"](*entry["args"])
    level = entry["level"]
    # baked shading: by the piece's own always-shown parts; pieces with no wall of their own
    # (shutters, trim, fixings, window boxes) are also shaded by the wall they hang on
    base = meta.get("base", [])
    bake_ao(objs, base, wall=not any(b in ("Wall", "Corner") for b in base) and meta.get("ao_wall", True))
    # where the opening is, for the wall paint (v1.51): written on every plaster face as two
    # texture coordinates, in quarter metres: (half width, sill), (head, half width of the bay).
    # A corner piece says 0.95 for the last, a plain bay has a zero opening.
    if entry["id"].split("_")[0] in STAIN_KINDS:
        op = meta.get("opening", {})
        bay = 0.95 if entry["id"].startswith("corner") else entry["width"] * 0.5 / 4.0
        # the glTF exporter turns the second number upside down (1 - v), so store it that way round
        uv_a = (op.get("half_width", 0.0) / 4.0, 1.0 - op.get("sill", 0.0) / 4.0)
        uv_b = (op.get("head", 0.0) / 4.0, 1.0 - bay)
        for o in objs:
            names = [m.name for m in o.data.materials]
            if "Plaster" not in names:
                continue
            la = o.data.uv_layers.new(name="UVMap")
            lb = o.data.uv_layers.new(name="Stain")
            for poly in o.data.polygons:
                if names[poly.material_index] != "Plaster":
                    continue
                for li in poly.loop_indices:
                    la.data[li].uv = uv_a
                    lb.data[li].uv = uv_b
    out = {
        "id": entry["id"], "file": f"res://kit/{entry['id']}.glb", "width": round(entry["width"], 3),
        "height": HEIGHTS.get(level, meta.get("height", 0.0)), "level": level,
        "nodes": [o.name for o in objs], "slots": slots_of(objs), "tris": tri_count(objs),
    }
    for k, v in meta.items():
        out[k] = v
    return objs, out


STAIN_KINDS = ("window", "windowsmall", "door", "archdoor", "balcony", "boat", "shop", "plain", "corner")


def main():
    only = sys.argv[sys.argv.index("--only") + 1] if "--only" in sys.argv else ""
    pieces = []
    total = 0
    for entry in registry():
        if only and not entry["id"].startswith(only):
            continue
        clear_scene()
        objs, out = build_piece(entry)
        export(objs, os.path.join(OUT_DIR, entry["id"] + ".glb"))
        pieces.append(out)
        total += out["tris"]
        print(f"wrote {entry['id']:28s} {out['tris']:6d} tris  nodes: {', '.join(out['nodes'])}")
    write_kit_json(pieces)
    print(f"{len(pieces)} pieces, {total} triangles in all; kit.json updated")
    if "--render" in sys.argv:
        import preview
        sheet = sys.argv[sys.argv.index("--sheet") + 1] if "--sheet" in sys.argv else ""
        preview.render_all(sys.argv[sys.argv.index("--render") + 1], sheet)


if __name__ == "__main__":
    main()
