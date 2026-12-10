"""Borgo harbour kit, part 1: the modular wooden dock ("gozzo treatment": modelled timber,
painted timber texture, wet and weed bands at the waterline, several check rounds).

Run:  python3 tools/kit/props/dock.py [--render godot/screenshots/kit-harbour] [--only a,b]
Writes godot/kit/props/dock/*.glb and godot/data/kit_dock.json.

Conventions for the dock pieces (differ from the other props on purpose, see DOCK.md):
- Origin = deck top (z = 0) at the centre of the piece's shore-side joint. The dock runs out
  to sea along Blender -Y (Godot +Z). A piece of length L joins the next one at Godot (0, 0, L).
- Water line at z = -1.2 (the scene's Pier.WATER_Y with the deck at 0, as the code pier).
- Piles are modelled down to PILE_CUT (z = -2.0). Below that the game adds `dock_pile_shaft`
  (1 m long, scaled in height) from PILE_CUT down to the sea bed at each point listed under
  "piles" in kit_dock.json. That is where depth costs timber.
"""
import math
import os
import random
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402
from common import M, Part, Vector, bake_ao, node, instance  # noqa: E402
import bpy  # noqa: E402
import numpy as np  # noqa: E402

GROUP = "dock"
OUT_DIR = os.path.join(C.OUT_ROOT, GROUP)
MANIFEST = os.path.join(C.GODOT, "data", "kit_dock.json")
TEX_DIR = os.path.join(tempfile.gettempdir(), "kit_dock_tex")
TAU = math.tau

WATER = -1.2
PILE_CUT = -2.0
W = 2.4                 # walkway deck width
PLANK_T = 0.05
STR_H = 0.20            # stringer (joist) depth
CAP_H = 0.22            # paired clamp beams either side of each pile row
PILE_X = 1.36           # walkway piles stand just outside the deck edge

# extra slots for this kit (preview colours; Timber carries its own textures)
C.COLOURS.update({
    "Timber": ((0.62, 0.58, 0.52), 0.85, {}),
    "TimberWet": ((0.22, 0.20, 0.17), 0.45, {}),
    "Weed": ((0.24, 0.27, 0.13), 0.5, {}),
    "Shell": ((0.50, 0.48, 0.42), 0.9, {}),
    "Bloom": ((0.80, 0.16, 0.50), 0.7, {}),
    "StoneWet": ((0.30, 0.30, 0.27), 0.5, {}),
})
SLOT_NOTES = {
    "Timber": "weathered timber: TEXTURED (colour, normal, roughness embedded). Keep its material.",
    "TimberWet": "timber in the splash zone just above and at the water line (dark, wet)",
    "Weed": "green-brown algae on piles and stone below the water line",
    "Shell": "barnacles and small shells at the water line",
    "Bloom": "bougainvillea flowers (magenta; the game may vary it)",
    "QuayStone": "dressed stone of quays and landings: TEXTURED (assets/textures/rock_face_03, greyed). Wet stones are darkened in the baked colour.",
    "Stone": "dry stone", "Iron": "bolts, straps, cleats, rings", "Rope": "rope",
    "Plant": "leaves", "Terracotta": "pots", "LampGlow": "lantern glass (emissive)",
}


# ================================================================ timber texture

TEX_U = 2.0      # metres of grain covered by one repeat (along the timber)
TEX_V = 0.5      # metres across
TEX_W, TEX_H = 1024, 256


def _noise(h, w, phys_w, phys_h, beta, fmin, fmax, seed):
    rs = np.random.RandomState(seed)
    fy = np.fft.fftfreq(h, d=phys_h / h)[:, None]
    fx = np.fft.fftfreq(w, d=phys_w / w)[None, :]
    f = np.sqrt(fx * fx + fy * fy)
    amp = np.where(f > 0, np.power(np.maximum(f, 1e-9), -beta), 0.0)
    amp *= (f >= fmin) & (f <= fmax)
    n = np.real(np.fft.ifft2(amp * np.exp(1j * TAU * rs.rand(h, w))))
    return ((n - n.mean()) / (n.std() + 1e-12)).astype(np.float32)


def _img(name, arr, colour=True):
    os.makedirs(TEX_DIR, exist_ok=True)
    h, w, _ = arr.shape
    img = bpy.data.images.new(name, w, h, alpha=False)
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[..., :3] = np.clip(arr, 0, 1)
    if not colour:
        img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(rgba.ravel())
    img.filepath_raw = os.path.join(TEX_DIR, name + ".png")
    img.file_format = "PNG"
    img.save()
    return img


_TEX = {}


def timber_textures():
    """Weathered, sun-greyed softwood: long grain lines (u = along the timber), drying checks,
    a few knots, warm brown left in the grooves. All from one height field."""
    if "albedo" in _TEX:
        return _TEX
    h, w = TEX_H, TEX_W
    u = (np.arange(w) + 0.5) / w * TEX_U
    v = (np.arange(h) + 0.5) / h * TEX_V
    U, V = np.meshgrid(u, v)
    # the grain: rings seen on the face, wandering slowly along the length
    warp = _noise(h, w, TEX_U / 12, TEX_V, 1.6, 1, 40, 1) * 0.006 + _noise(h, w, TEX_U / 4, TEX_V, 1.4, 1, 30, 2) * 0.004
    ring = np.sin((V + warp) * TAU * 70)                          # about 14 mm ring pitch
    late = np.clip(ring, 0, 1) ** 6                                # sharp latewood lines
    fine = _noise(h, w, TEX_U / 30, TEX_V, 1.0, 20, 400, 3)       # fibre streaks
    # weathering erodes earlywood: latewood stands proud
    hgt = 0.0006 * late + 0.00012 * fine
    # drying checks: long thin cracks along the grain
    cracks = np.zeros((h, w), np.float32)
    rs = np.random.RandomState(7)
    for _ in range(26):
        cv = rs.uniform(0, TEX_V)
        cu = rs.uniform(0, TEX_U)
        ln = rs.uniform(0.08, 0.55)
        wid = rs.uniform(0.0007, 0.0018)
        du = (U - cu + TEX_U / 2) % TEX_U - TEX_U / 2
        dv = (V - cv - warp * 1.5 - 0.004 * np.sin(du * 9 + cu) + TEX_V / 2) % TEX_V - TEX_V / 2
        taper = np.clip(1 - (du / (ln / 2)) ** 2, 0, 1)
        cracks = np.maximum(cracks, taper * np.exp(-(dv / (wid * (0.4 + taper))) ** 2))
    hgt -= 0.0025 * cracks
    # knots: dark oval with rings bending round it
    knot = np.zeros((h, w), np.float32)
    for (ku, kv, ks) in [(0.35, 0.13, 0.016), (1.31, 0.37, 0.011), (1.78, 0.08, 0.009), (0.92, 0.42, 0.013)]:
        du = (U - ku + TEX_U / 2) % TEX_U - TEX_U / 2
        dv = (V - kv + TEX_V / 2) % TEX_V - TEX_V / 2
        r = np.sqrt((du / (ks * 2.2)) ** 2 + (dv / ks) ** 2)
        knot = np.maximum(knot, np.clip(1.3 - r, 0, 1))
    knot_core = np.clip((knot - 0.55) * 3, 0, 1)
    hgt += 0.0008 * knot_core
    # colour: silver-grey surface, warm brown where protected (grooves, cracks), patchy
    patch = _noise(h, w, TEX_U / 3, TEX_V, 2.0, 1, 30, 11)
    silver = np.array([0.60, 0.585, 0.55])
    warm = np.array([0.47, 0.37, 0.27])
    dark = np.array([0.20, 0.16, 0.12])
    t_warm = np.clip(0.30 + 0.18 * patch - 0.35 * late + 0.25 * (1 - ring) * 0.3, 0, 1)
    col = silver[None, None] * (1 - t_warm[..., None]) + warm[None, None] * t_warm[..., None]
    col *= (0.93 + 0.05 * late + 0.03 * fine)[..., None]
    col = col * (1 - 0.75 * cracks[..., None]) + dark[None, None] * 0.75 * cracks[..., None] * 0.5
    col = col * (1 - 0.5 * knot_core[..., None]) + np.array([0.30, 0.22, 0.15])[None, None] * 0.5 * knot_core[..., None]
    # grime streaks (rain runs down the sides)
    col *= (1 - 0.06 * np.clip(_noise(h, w, TEX_U / 20, TEX_V, 1.5, 2, 60, 13), 0, 2))[..., None]
    # normal from height (metres per pixel)
    pxw, pxh = TEX_U / w, TEX_V / h
    dx = (np.roll(hgt, -1, 1) - np.roll(hgt, 1, 1)) / (2 * pxw)
    dy = (np.roll(hgt, -1, 0) - np.roll(hgt, 1, 0)) / (2 * pxh)
    n = np.stack([-dx, -dy, np.ones_like(hgt)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    rough = np.clip(0.80 + 0.12 * cracks - 0.06 * late, 0, 1)
    orm = np.stack([np.ones_like(rough), rough, np.zeros_like(rough)], -1)
    _TEX["albedo"] = _img("dock_timber_albedo", col)
    _TEX["normal"] = _img("dock_timber_normal", n * 0.5 + 0.5, colour=False)
    _TEX["orm"] = _img("dock_timber_orm", orm, colour=False)
    return _TEX


def timber_material():
    tx = timber_textures()
    m = _TEX.get("mat")
    if m:
        return m
    m = bpy.data.materials.new("Timber_tex")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = tx["albedo"]
    nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    tn = nt.nodes.new("ShaderNodeTexImage")
    tn.image = tx["normal"]
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nm.inputs["Strength"].default_value = 1.0
    nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    to = nt.nodes.new("ShaderNodeTexImage")
    to.image = tx["orm"]
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(to.outputs["Color"], sep.inputs["Color"])
    nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
    _TEX["mat"] = m
    return m


def use_timber_texture(objs):
    """Part.finish gives every slot a flat material; swap the textured timber in."""
    tm = timber_material()
    for m in list(bpy.data.materials):
        if m is not tm and m.name.split(".")[0] == "Timber":
            m.name = "_flat_timber"
    for r in objs:
        for o in C._descendants(r):
            if o.type != "MESH":
                continue
            for i, m in enumerate(o.data.materials):
                if m and m is not tm and m.name.startswith("_flat_timber"):
                    o.data.materials[i] = tm
    tm.name = "Timber"


# ================================================================ library textures (assets/textures)

LIB = os.path.join(C.ROOT, "assets", "textures")
LIB_SIZE = 1024          # textures are scaled down to this before they go in the .glb


def _grey(rgb, tint=(0.50, 0.50, 0.48), keep=0.18, contrast=1.15):
    """Shift a texture to Cinque Terre grey: keep its light and dark pattern, drop most colour."""
    lum = rgb[..., 0] * 0.3 + rgb[..., 1] * 0.59 + rgb[..., 2] * 0.11
    m = lum.mean()
    lum = m + (lum - m) * contrast
    g = (lum / m)[..., None] * np.array(tint)[None, None]
    return np.clip(g * (1 - keep) + rgb * keep * (np.array(tint).mean() / m), 0, 1)


def lib_material(slot, folder, grey=None):
    key = ("lib", slot)
    if key in _TEX:
        return _TEX[key]
    from PIL import Image
    base = os.path.join(LIB, folder, folder)
    def load(suffix, colour):
        p = base + "_" + suffix + ".jpg"
        if not os.path.exists(p):
            return None
        size = LIB_SIZE if colour else LIB_SIZE // 2        # normal and roughness maps at half size
        im = Image.open(p).convert("RGB").resize((size, size), Image.LANCZOS)
        a = np.asarray(im, dtype=np.float32) / 255.0
        a = a[::-1].copy()                   # Blender pixels start at the bottom row
        if colour and grey is not None:
            lin = a ** 2.2
            a = _grey(lin, **grey) ** (1 / 2.2)
        return _img(f"{slot}_{suffix}", a, colour=colour)
    col = load("color", True)
    nrm = load("normal", False)
    rough = load("roughness", False)
    m = bpy.data.materials.new(slot + "_lib")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = col
    nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    if nrm is not None:
        tn = nt.nodes.new("ShaderNodeTexImage")
        tn.image = nrm
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    if rough is not None:
        tr = nt.nodes.new("ShaderNodeTexImage")
        tr.image = rough
        sep = nt.nodes.new("ShaderNodeSeparateColor")
        nt.links.new(tr.outputs["Color"], sep.inputs["Color"])
        nt.links.new(sep.outputs["Red"], bsdf.inputs["Roughness"])
    _TEX[key] = m
    return m


# slot in the model -> (textured slot it becomes, library folder, grey shift, metres per repeat)
QUAY_STONE = ("QuayStone", "rock_face_03", {"tint": (0.55, 0.54, 0.51), "keep": 0.15}, 1.6)
LIB_MAP = {
    "Stone": QUAY_STONE,
    "StoneWet": QUAY_STONE,
}


def use_lib(objs, mapping=None, uv=True):
    """Swap flat slots for library-textured materials and give those faces box-projected UVs
    in metres. Wet slots share the dry material: their darkness is in the baked colour (tone)."""
    import bmesh
    mapping = mapping if mapping is not None else LIB_MAP
    for r in objs:
        for o in C._descendants(r):
            if o.type != "MESH":
                continue
            me = o.data
            tiles = {}
            for i, m in enumerate(me.materials):
                base = m.name.split(".")[0] if m else ""
                if base in mapping:
                    slot, folder, grey, tile = mapping[base]
                    lm = lib_material(slot, folder, grey)
                    me.materials[i] = lm
                    tiles[i] = tile
            if not tiles or not uv:
                continue
            bm = bmesh.new()
            bm.from_mesh(me)
            layer = bm.loops.layers.uv.active or bm.loops.layers.uv.new("UVMap")
            for f in bm.faces:
                if f.material_index not in tiles:
                    continue
                tile = tiles[f.material_index]
                n = f.normal
                ax = max(range(3), key=lambda k: abs(n[k]))
                for lp in f.loops:
                    c = lp.vert.co
                    if ax == 2:
                        u, v = c.x, c.y
                    elif ax == 0:
                        u, v = c.y, c.z
                    else:
                        u, v = c.x, c.z
                    lp[layer].uv = (u / tile, v / tile)
            bm.to_mesh(me)
            bm.free()
    for slot in {v[0] for v in mapping.values()}:
        m = _TEX.get(("lib", slot))
        if m:
            m.name = slot


# ================================================================ timber geometry

class Tally:
    """Materials used, for the game's cost: timber m3, stone m3, iron pieces."""
    def __init__(self):
        self.timber = 0.0
        self.stone = 0.0
        self.iron = 0

    def as_dict(self):
        return {"timber_m3": round(self.timber, 3), "stone_m3": round(self.stone, 3), "iron_pieces": self.iron}


T = Tally()


def _rect_profile(w, h, ch):
    """Chamfered rectangle, closed (last point repeats the first for the texture seam)."""
    x, y = w / 2, h / 2
    c = min(ch, x * 0.45, y * 0.45)
    pts = [(x, -y + c), (x, y - c), (x - c, y), (-x + c, y), (-x, y - c), (-x, -y + c), (-x + c, -y), (x - c, -y)]
    return pts + [pts[0]]


def _round_profile(r, n=10, rng=None, rough=0.0):
    pts = []
    for k in range(n):
        a = TAU * k / n
        rr = r * (1 + (rng.uniform(-rough, rough) if rng else 0))
        pts.append((rr * math.cos(a), rr * math.sin(a)))
    return pts + [pts[0]]


def timber(p, a, b, prof, up=(0, 0, 1), slot="Timber", rng=None, segs=1, bow=0.0, twist=0.0,
           uoff=None, voff=None, end_slot=None, tone=None, profn=None):
    """Extrude a cross-section (local x = 'side', y = 'up') from a to b, with UVs in metres of
    the timber texture (u along the grain). bow: sag at the middle (m, along -up).
    twist: radians end to end. profn(t, prof) -> prof lets a pile taper or change slot."""
    rng = rng or random.Random(0)
    a, b = Vector(a), Vector(b)
    ax = b - a
    L = ax.length
    d = ax.normalized()
    upv = Vector(up)
    upv = (upv - d * upv.dot(d))
    if upv.length < 1e-6:
        upv = Vector((1, 0, 0)) - d * d.x
    upv.normalize()
    side = d.cross(upv)
    uoff = rng.uniform(0, TEX_U) if uoff is None else uoff
    voff = rng.uniform(0, TEX_V) if voff is None else voff
    if tone is not None:
        p.tone = tone
    verts, uvs, faces = [], [], []
    rings = []
    for i in range(segs + 1):
        t = i / segs
        c = a + ax * t - upv * (bow * 4 * t * (1 - t))
        tw = twist * (t - 0.5)
        ct, st = math.cos(tw), math.sin(tw)
        pr = profn(t, prof) if profn else prof
        ring = []
        per = 0.0
        for k, (x, y) in enumerate(pr):
            if k > 0:
                per += math.dist(pr[k - 1], pr[k])
            xr, yr = x * ct - y * st, x * st + y * ct
            verts.append(c + side * xr + upv * yr)
            uvs.append(((L * t) / TEX_U + uoff / TEX_U, per / TEX_V + voff / TEX_V))
            ring.append(len(verts) - 1)
        rings.append(ring)
    n = len(prof)
    for i in range(segs):
        for k in range(n - 1):
            faces.append((rings[i][k], rings[i + 1][k], rings[i + 1][k + 1], rings[i][k + 1]))
    p.add(slot, verts, faces, uvs=uvs)
    # end grain caps: dark-ish (texture region squeezed so it reads as end grain)
    es = end_slot or slot
    for ring, rev in ((rings[0], True), (rings[-1], False)):
        pts = [verts[j] for j in ring[:-1]]
        cu = [(0.05 + 0.02 * k / len(pts), 0.5 + 0.3 * math.sin(k)) for k in range(len(pts))]
        f = tuple(reversed(range(len(pts)))) if rev else tuple(range(len(pts)))
        p.add(es, pts, [f], uvs=cu)
    p.tone = None
    # cost: area of the section times length
    area = 0.0
    for k in range(n - 1):
        x0, y0 = prof[k]
        x1, y1 = prof[k + 1]
        area += x0 * y1 - x1 * y0
    if slot in ("Timber", "TimberWet"):
        T.timber += abs(area) / 2 * L


def beam(p, a, b, w, h, up=(0, 0, 1), ch=0.006, **kw):
    timber(p, a, b, _rect_profile(w, h, ch), up=up, **kw)


def bolt_head(p, at, normal, r=0.014, slot="Iron"):
    """Square nut on a washer, facing along normal."""
    n = Vector(normal).normalized()
    t = Vector((1, 0, 0)) if abs(n.x) < 0.9 else Vector((0, 1, 0))
    t = (t - n * t.dot(n)).normalized()
    b2 = n.cross(t)
    c = Vector(at)
    vs = []
    for (x, y) in ((1, 1), (-1, 1), (-1, -1), (1, -1)):
        vs.append(c + (t * x + b2 * y) * r)
    for (x, y) in ((1, 1), (-1, 1), (-1, -1), (1, -1)):
        vs.append(c + (t * x + b2 * y) * r * 0.75 + n * r * 0.7)
    p.add(slot, vs, [(4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])
    T.iron += 1


def nail(p, at, r=0.008):
    c = Vector(at)
    vs = [c + Vector((r, 0, 0)), c + Vector((0, r, 0)), c + Vector((-r, 0, 0)), c + Vector((0, -r, 0)), c + Vector((0, 0, 0.003))]
    p.add("Iron", vs, [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)])


# ---------------------------------------------------------------- piles

def pile(p, rng, x, y, top, bottom=PILE_CUT, r=None, cap="cut"):
    """Round timber pile from bottom up to top, with the splash zone dark and wet, weed below
    the water line and barnacles in a band at it. Returns the pile point for the manifest."""
    r = r or rng.uniform(0.135, 0.165)
    lean = Vector((rng.uniform(-0.012, 0.012), rng.uniform(-0.012, 0.012), 0))
    base = Vector((x, y, bottom)) - lean * (top - bottom) * 0.5
    def at(z):
        return base + Vector((0, 0, z - bottom)) + lean * (z - bottom)
    prof = _round_profile(r, 11, rng, 0.04)
    bands = [(bottom, WATER - 0.08, "Weed"), (WATER - 0.08, WATER + 0.28, "TimberWet"), (WATER + 0.28, top, "Timber")]
    for (z0, z1, slot) in bands:
        z1 = min(z1, top)
        if z1 <= z0:
            continue
        k = 1.03 if slot == "Weed" else 1.0
        timber(p, at(z0), at(z1), [(px * k, py * k) for px, py in prof], up=(1, 0, 0), slot=slot, rng=rng,
               tone=rng.uniform(0.85, 1.05), uoff=0, voff=0)
        if slot != "Timber":
            T.timber += math.pi * r * r * (z1 - z0)
    # top: weathered cut with a chamfer, sometimes split; tar on old tops
    if cap == "cut":
        timber(p, at(top), at(top + 0.03), prof, up=(1, 0, 0), rng=rng,
               profn=lambda t, pr: [(px * (1 - 0.25 * t), py * (1 - 0.25 * t)) for px, py in pr])
    # barnacles round the water line
    for _ in range(40):
        a = rng.uniform(0, TAU)
        z = WATER + 0.05 + abs(rng.gauss(0.0, 0.09))
        c = at(z) + Vector((math.cos(a), math.sin(a), 0)) * (r + 0.002)
        s = rng.uniform(0.005, 0.011)
        nrm = Vector((math.cos(a), math.sin(a), 0))
        t1 = Vector((-math.sin(a), math.cos(a), 0))
        vs = [c + (t1 * math.cos(k * TAU / 5) + Vector((0, 0, 1)) * math.sin(k * TAU / 5)) * s for k in range(5)]
        vs.append(c + nrm * s * 0.9)
        p.add("Shell", vs, [(k, (k + 1) % 5, 5) for k in range(5)])
    # a ragged skirt of weed hanging at the water line
    if bottom < WATER - 0.2:
        rows = []
        nseg = 22
        for k in range(nseg + 1):
            a = TAU * k / nseg
            hang = WATER - 0.1 - rng.uniform(0.05, 0.3) if k < nseg else rows[0][1][2] if False else None
            rows.append(a)
        tops, bots = [], []
        for k in range(nseg):
            a = rows[k]
            d = Vector((math.cos(a), math.sin(a), 0))
            tops.append(at(WATER + 0.04) + d * (r * 1.06))
            bots.append(at(WATER - 0.12 - rng.uniform(0.0, 0.28)) + d * (r * 1.09))
        tops.append(tops[0]); bots.append(bots[0])
        p.tone = rng.uniform(0.9, 1.25)
        p.grid("Weed", [[tops[k], bots[k]] for k in range(nseg + 1)], smooth=True, flip=True)
        p.tone = None
    # an iron band near the top on some piles
    if rng.random() < 0.5 and top > -0.3:
        z = top - rng.uniform(0.12, 0.25)
        timber(p, at(z), at(z + 0.05), _round_profile(r + 0.006, 11), up=(1, 0, 0), slot="Iron")
        T.iron += 1
    return [round(x, 3), round(y, 3), round(bottom, 3)]


# ================================================================ deck pieces

def deck(p, rng, x0, x1, y0, y1, stringers, missing=(), newer=(), sister=False):
    """Planks across X from y0 down to y1 (y1 < y0), nailed to stringers at the given x."""
    y = y0
    k = 0
    while y > y1 + 0.03:
        pw = rng.uniform(0.15, 0.23)
        if y - pw < y1 + 0.06:
            pw = y - y1
        gap = rng.uniform(0.008, 0.016)
        yc = y - pw / 2
        if k not in missing:
            o0, o1 = rng.uniform(0.0, 0.05), rng.uniform(0.0, 0.05)
            newp = k in newer
            tone = rng.uniform(1.12, 1.22) if newp else rng.uniform(0.78, 1.06)
            z = rng.uniform(-0.004, 0.003)
            beam(p, (x0 - o0, yc, z - PLANK_T / 2), (x1 + o1, yc, z - PLANK_T / 2), pw - gap, PLANK_T,
                 ch=0.007 if not newp else 0.003, rng=rng, segs=4, bow=-rng.uniform(0.0, 0.006),
                 twist=rng.uniform(-0.015, 0.015), tone=tone)
            for sx in stringers:
                for dy in (-pw * 0.27, pw * 0.27):
                    nail(p, (sx + rng.uniform(-0.01, 0.01), yc + dy, z + 0.0005))
        y -= pw
        k += 1
    return k


def stringers_under(p, rng, xs, y0, y1, w=0.10):
    for x in xs:
        beam(p, (x, y0, -PLANK_T - STR_H / 2), (x, y1, -PLANK_T - STR_H / 2), w, STR_H, ch=0.01, rng=rng,
             up=(0, 0, 1), tone=rng.uniform(0.72, 0.9))


def bent(p, rng, y, xs_piles, x_span, piles, brace=True, face=-1):
    """A pile row across the dock at y: paired clamp beams bolted either side of the piles,
    under the stringers, and an X brace on the seaward face."""
    zc = -PLANK_T - STR_H - CAP_H / 2
    for side in (-1, 1):
        yy = y + side * 0.13
        beam(p, (x_span[0], yy, zc), (x_span[1], yy, zc), 0.075, CAP_H, ch=0.01, rng=rng, tone=rng.uniform(0.75, 0.92))
    for x in xs_piles:
        piles.append(pile(p, rng, x, y, top=-PLANK_T - STR_H + rng.uniform(-0.03, 0.02)))
        for zb in (zc + 0.05, zc - 0.05):
            bolt_head(p, (x + rng.uniform(-0.02, 0.02), y + face * 0.17, zb), (0, face, 0))
            bolt_head(p, (x, y - face * 0.17, zb), (0, -face, 0))
    if brace and len(xs_piles) >= 2:
        yb = y + face * 0.2
        for (xa, xb) in zip(xs_piles[:-1], xs_piles[1:]):
            za, zb = zc - 0.05, WATER + 0.35
            for (pa, pb) in (((xa, za), (xb, zb)), ((xb, za), (xa, zb))):
                beam(p, (pa[0], yb, pa[1]), (pb[0], yb, pb[1]), 0.18, 0.05, up=(0, 1, 0), ch=0.006, rng=rng,
                     tone=rng.uniform(0.7, 0.9))
                yb += face * 0.05
            yb -= face * 0.1
            bolt_head(p, (xa, y + face * 0.29, za), (0, face, 0))
            bolt_head(p, (xb, y + face * 0.29, za), (0, face, 0))
            bolt_head(p, ((xa + xb) / 2, y + face * 0.29, (za + zb) / 2), (0, face, 0))


def fascia(p, rng, x, y0, y1, side):
    """Edge board along the side of the deck covering the stringer ends, with its top a little
    below the planks."""
    beam(p, (x, y0, -0.15), (x, y1, -0.15), 0.035, 0.2, up=(0, 0, 1), ch=0.006, rng=rng, segs=3,
         bow=rng.uniform(0, 0.01), tone=rng.uniform(0.8, 0.98))
    yy = y0
    while yy > y1 + 0.3:
        yy -= rng.uniform(0.55, 0.75)
        bolt_head(p, (x + side * 0.018, yy, -0.15), (side, 0, 0), r=0.011)


def walkway(name, L, seed, missing=(), newer=()):
    rng = random.Random(seed)
    p = Part(name)
    piles = []
    sx = [-1.1, -0.37, 0.37, 1.1]
    stringers_under(p, rng, sx, 0.0, -L)
    deck(p, rng, -W / 2 + 0.03, W / 2 - 0.03, 0.0, -L, sx, missing=missing, newer=newer)
    for x, s in ((-W / 2 - 0.02, -1), (W / 2 + 0.02, 1)):
        fascia(p, rng, x, 0.0, -L, s)
    ys = [-L] if L <= 2.5 else [-L / 2, -L]
    for y in ys:
        bent(p, rng, y, [-PILE_X, PILE_X], (-PILE_X - 0.2, PILE_X + 0.2), piles)
    return p, piles


def _finish(p, parent, name):
    ob = p.finish(parent=parent, name=name)
    use_timber_texture([ob])
    bake_ao(ob, ground=False, dist=0.35, rays=14)
    return ob


def make_walkway(L):
    def build():
        global T
        roots, meta = [], {}
        for vi, (vname, seed, missing, newer) in enumerate([
                ("A", 11 + int(L * 10), (), ()),
                ("B", 23 + int(L * 10), (5,), (2,)),
                ("C", 37 + int(L * 10), (), (4, 9))]):
            T = Tally()
            n = node(vname)
            p, piles = walkway(f"walk{int(L * 1000)}_{vname}", L, seed, missing, newer)
            _finish(p, n, f"{vname}_deck")
            roots.append(n)
            meta[vname] = {"piles": piles, **T.as_dict()}
        return roots, {"length_m": L, "variants_meta": meta, "join_out": [0, 0, L]}
    return build


# ---------------------------------------------------------------- shore abutment

def stone_courses(p, rng, x0, x1, y_face, depth, z_top, z_bot, face=-1, course=(0.32, 0.5), cuts=0):
    """Rough coursed stone wall: face at y_face, running back `depth` (towards +y)."""
    # dark mortar set back behind the faces, so the joints read as joints, not holes
    p.tone = 0.35
    p.add("Stone", [Vector((x0, y_face - face * 0.05, z_bot)), Vector((x1, y_face - face * 0.05, z_bot)),
                    Vector((x1, y_face - face * 0.05, z_top)), Vector((x0, y_face - face * 0.05, z_top))], [(0, 1, 2, 3)])
    p.tone = None
    z = z_top
    row = 0
    while z > z_bot + 0.05:
        ch = rng.uniform(*course)
        z0 = max(z - ch, z_bot)
        x = x0 - (rng.uniform(0.1, 0.4) if row % 2 else 0.0)
        while x < x1 - 0.05:
            ln = rng.uniform(0.45, 0.95)
            xa, xb = max(x, x0), min(x + ln, x1)
            if xb - xa > 0.08:
                slot = "StoneWet" if (z0 + ch / 2) < WATER - 0.1 else "Stone"
                p.tone = rng.uniform(0.62, 1.0) * (0.55 if slot == "StoneWet" else 1.0)
                d = depth + rng.uniform(-0.03, 0.03)
                out = rng.uniform(-0.015, 0.02)
                hh = (z - z0) - 0.02 - rng.uniform(0, 0.04)
                p.rbox(slot, (xb - xa - 0.025, d, hh), rng, bevel=0.05 if z0 > WATER - 0.8 else 0.03, jitter=0.022, cuts=cuts if z0 > WATER - 0.8 else 0, freq=4.5,
                       m=M(((xa + xb) / 2, y_face - face * d / 2 + face * out, z0 + 0.012), (rng.uniform(-1.5, 1.5), 0, 0)))
                p.tone = None
                C_ST = (xb - xa) * d * (z - z0)
                T.stone += C_ST
            x += ln
        z = z0
        row += 1


def abutment():
    global T
    T = Tally()
    rng = random.Random(5)
    p = Part("abutment")
    piles = []
    # the landing: coursed stone block from the sea bed up, coping slabs on top
    stone_courses(p, rng, -1.75, 1.75, 0.0, 1.5, -0.18, -2.9, course=(0.22, 0.42))

    x = -1.8
    while x < 1.78:
        ln = rng.uniform(0.6, 1.0)
        xb = min(x + ln, 1.8)
        p.tone = rng.uniform(0.9, 1.08)
        p.rbox("Stone", (xb - x - 0.02, 0.62, 0.18), rng, bevel=0.05, jitter=0.012, cuts=1, freq=4.0, m=M(((x + xb) / 2, 0.29, -0.18)))
        p.tone = rng.uniform(0.88, 1.05)
        p.rbox("Stone", (xb - x - 0.02, 0.95, 0.16), rng, bevel=0.05, jitter=0.012, cuts=1, freq=4.0, m=M(((x + xb) / 2, 1.08, -0.16)))
        p.tone = None
        T.stone += (xb - x) * 1.6 * 0.17
        x = xb
    # timber ledger bolted to the stone face carries the stringers
    beam(p, (-1.35, -0.06, -PLANK_T - STR_H - 0.09), (1.35, -0.06, -PLANK_T - STR_H - 0.09), 0.12, 0.18, rng=rng, tone=0.8)
    for xx in (-1.1, -0.37, 0.37, 1.1):
        bolt_head(p, (xx + 0.2, -0.125, -PLANK_T - STR_H - 0.09), (0, -1, 0))
    # an iron mooring ring on the face, and a worn step notch at one side
    ring = [Vector((1.45 + 0.07 * math.cos(a), -0.03, -0.75 + 0.07 * math.sin(a))) for a in [TAU * k / 14 for k in range(14)]]
    p.sweep("Iron", ring, radius=0.011, segs=6, closed=True, caps=False)
    bolt_head(p, (1.45, -0.01, -0.67), (0, -1, 0), r=0.025)
    # weed skirt on the stones at the water line
    rngw = random.Random(9)
    for _ in range(140):
        xx = rngw.uniform(-1.72, 1.72)
        zz = WATER + 0.02 - rngw.uniform(0.0, 0.3) ** 1.5
        p.sphere("Weed", (rngw.uniform(0.04, 0.11), 0.018, rngw.uniform(0.02, 0.05)), 5, 3, m=M((xx, -0.012, zz)))
    ob = p.finish(name="Abutment")
    use_timber_texture([ob])
    use_lib([ob])
    bake_ao(ob, ground=False, dist=0.1, rays=12, strength=0.8)
    return [ob], {"length_m": 0.0, "piles": piles, **T.as_dict(), "join_out": [0, 0, 0],
                  "note": "Stands on the shore: its back (Godot -Z, 1.5 m) goes into the quay or rock; "
                          "a walkway section joins at its origin. Stone goes 2.9 m below the deck; deeper water needs a taller one or rubble."}


# ---------------------------------------------------------------- pier head

def head():
    global T
    T = Tally()
    rng = random.Random(101)
    p = Part("head")
    piles = []
    HW = 4.8
    HL = 4.8
    sx = [-2.25, -1.5, -0.75, 0.0, 0.75, 1.5, 2.25]
    stringers_under(p, rng, sx, 0.0, -HL)
    deck(p, rng, -HW / 2 + 0.03, HW / 2 - 0.03, 0.0, -HL, sx, newer=(8,))
    for x, s in ((-HW / 2 - 0.02, -1), (HW / 2 + 0.02, 1)):
        fascia(p, rng, x, 0.0, -HL, s)
    # end fascia across the seaward edge and the shore edge outside the walkway
    beam(p, (-HW / 2, -HL - 0.02, -0.15), (HW / 2, -HL - 0.02, -0.15), 0.035, 0.2, up=(0, 0, 1), rng=rng, segs=3, tone=0.9)
    for xa, xb in ((-HW / 2, -W / 2), (W / 2, HW / 2)):
        beam(p, (xa, 0.02, -0.15), (xb, 0.02, -0.15), 0.035, 0.2, rng=rng, tone=0.88)
    xs = [-2.48, -0.8, 0.8, 2.48]
    for y in (-0.35, -2.4, -HL + 0.15):
        bent(p, rng, y, xs, (-2.7, 2.7), piles)
    # corner fender piles (dolphins): taller, rope-lashed, standing proud of the deck
    for (fx, fy) in ((-2.62, -HL - 0.12), (2.62, -HL - 0.12), (2.62, -2.0)):
        piles.append(pile(p, rng, fx, fy, top=rng.uniform(0.75, 0.95), r=0.17))
        lash = []
        for k in range(30):
            a = TAU * k / 10
            lash.append(Vector((fx + 0.19 * math.cos(a), fy + 0.19 * math.sin(a), 0.35 + 0.018 * k / 3)))
        p.sweep("Rope", lash, radius=0.013, segs=5)
    # a ladder down the seaward edge, with grab rails above the deck
    lx = 1.2
    ly = -HL - 0.09
    for s in (-0.24, 0.24):
        beam(p, (lx + s, ly, -2.3), (lx + s, ly, -0.02), 0.07, 0.07, up=(0, 1, 0), rng=rng, tone=0.85,
             segs=2)
        rail = [Vector((lx + s, ly + 0.02, -0.04)), Vector((lx + s, ly + 0.02, 0.55)), Vector((lx + s, ly + 0.25, 0.85)),
                Vector((lx + s, ly + 0.45, 0.85)), Vector((lx + s, ly + 0.47, 0.0))]
        p.sweep("Iron", rail, radius=0.017, segs=6)
        T.iron += 1
    for k in range(7):
        z = -0.32 - k * 0.3
        slot = "Timber" if z > WATER + 0.28 else ("TimberWet" if z > WATER - 0.08 else "Weed")
        beam(p, (lx - 0.27, ly - 0.01, z), (lx + 0.27, ly - 0.01, z), 0.06, 0.04, rng=rng, slot=slot)
    # iron cleats on the edges
    for (cx, cy, rot) in ((-2.3, -1.2, 90), (-2.3, -3.6, 90), (2.3, -3.2, 90), (-0.6, -HL + 0.12, 0)):
        cleat(p, cx, cy, rot)
    ob = p.finish(name="Head_deck")
    use_timber_texture([ob])
    q = Part("pergola")
    pergola(q, rng)
    qo = q.finish(name="Pergola_frame")
    use_timber_texture([qo])
    bake_ao(ob, ground=False, dist=0.35, rays=12)
    bake_ao(qo, others=[ob], ground=False, dist=0.35, rays=10)
    plain = node("Plain")
    ob.parent = plain
    perg = node("Pergola")
    instance(ob, "Pergola_deck", perg)
    qo.parent = perg
    roots = [plain, perg]
    return roots, {"length_m": HL, "piles": piles, **T.as_dict(), "join_out": None,
                   "note": "End of the dock: 4.8 x 4.8 m. Fender piles at the seaward corners, ladder, cleats."}


def cleat(p, x, y, rot):
    m = M((x, y, 0.0), (0, 0, rot))
    p.box("Iron", (-0.05, -0.03, 0), (0.05, 0.03, 0.05), bevel=0.012, m=m)
    p.box("Iron", (-0.16, -0.022, 0.05), (0.16, 0.022, 0.08), bevel=0.012, m=m)
    T.iron += 1


def pergola(q, rng):
    px0, px1, py0, py1 = -2.0, 1.4, -0.9, -3.9
    ph = 2.55
    for x in (px0, px1):
        for y in (py0, py1):
            beam(q, (x, y, 0.0), (x, y, ph), 0.14, 0.14, up=(0, 1, 0), ch=0.012, rng=rng, tone=rng.uniform(0.75, 0.9),
                 twist=rng.uniform(-0.03, 0.03))
            # knee braces
            for (dx, dy) in ((0.45 * (1 if x == px0 else -1), 0), (0, 0.45 * (-1 if y == py0 else 1))):
                beam(q, (x + dx * 0.15, y + dy * 0.15, ph - 0.62), (x + dx, y + dy, ph - 0.12), 0.07, 0.09, rng=rng, tone=0.8)
            bolt_head(q, (x, y - 0.075, ph - 0.1), (0, -1, 0), r=0.012)
    for y in (py0, py1):
        beam(q, (px0 - 0.35, y, ph + 0.07), (px1 + 0.35, y, ph + 0.07), 0.12, 0.16, up=(0, 0, 1), ch=0.01, rng=rng, tone=0.82,
             segs=3, bow=0.012)
    for k in range(10):
        x = px0 - 0.2 + (px1 - px0 + 0.4) * k / 9
        beam(q, (x, py0 + 0.35, ph + 0.21), (x, py1 - 0.35, ph + 0.21), 0.06, 0.1, rng=rng, tone=rng.uniform(0.8, 1.0),
             segs=3, bow=rng.uniform(0.0, 0.02))
    # bougainvillea: a twisting trunk out of a big pot, branches along the beams, a thick
    # canopy of leaf clumps flecked with magenta bracts, trailing down the front corner
    pot_at = Vector((px0 - 0.32, py0 - 0.05, 0.0))
    q.lathe("Terracotta", [(0.22, 0.0), (0.33, 0.06), (0.38, 0.5), (0.42, 0.56), (0.40, 0.6), (0.0, 0.6)], 16,
            m=M(pot_at), cap_bottom=True)
    trunk = [pot_at + Vector((0, 0, 0.55)), pot_at + Vector((0.08, 0.05, 1.1)), pot_at + Vector((0.2, -0.02, 1.7)),
             Vector((px0 + 0.05, py0, ph - 0.1)), Vector((px0 + 0.1, py0 - 0.2, ph + 0.35))]
    q.sweep("Timber", trunk, radius=lambda t: 0.06 * (1 - 0.6 * t), segs=7)
    leaf = ["Plant"]
    for k in range(9):
        a = Vector((px0 + 0.1, py0 - 0.2, ph + 0.35))
        b = Vector((rng.uniform(px0, px1), rng.uniform(py1, py0), ph + 0.3 + rng.uniform(0, 0.15)))
        q.sweep("Timber", [a, (a + b) / 2 + Vector((0, 0, 0.15)), b], radius=0.018, segs=5)
    # canopy: clusters of many small blobs; density follows a noise field so it is clumpy,
    # with a few gaps where the rafters show
    centres = []
    for k in range(190):
        c = Vector((rng.uniform(px0 - 0.45, px1 + 0.45), rng.uniform(py1 - 0.45, py0 + 0.45), ph + 0.3 + rng.uniform(-0.04, 0.22)))
        if C.noise.noise(c * 0.9) < -0.25:
            continue
        centres.append((c, rng.uniform(0.18, 0.32)))
    for k in range(40):          # trailing down the front-left corner and hanging off the front beam
        v = rng.random() ** 1.2
        if rng.random() < 0.6:
            c = Vector((px0 + rng.uniform(-0.3, 0.3), py0 + rng.uniform(-0.25, 0.25), ph + 0.1 - v * 1.9))
        else:
            c = Vector((rng.uniform(px0, px1), py0 + rng.uniform(-0.15, 0.15), ph + 0.05 - v * 0.7))
        centres.append((c, rng.uniform(0.12, 0.22)))
    for c, cr in centres:
        bloom_share = 0.55 + 0.3 * C.noise.noise(c * 1.7)
        for j in range(8):
            o = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 0.6))) * cr * 0.6
            if j == 0:
                o = Vector((0, 0, 0))
            flower = rng.random() < bloom_share and (o.z > -0.05 or rng.random() < 0.5)
            rad = rng.uniform(0.045, 0.08) if flower else rng.uniform(0.055, 0.10)
            q.tone = rng.uniform(0.78, 1.15)
            q.sphere("Bloom" if flower else "Plant", (rad, rad * rng.uniform(0.8, 1.1), rad * 0.7), 4, 3,
                     m=M(c + o, (rng.uniform(0, 60), rng.uniform(0, 60), rng.uniform(0, 360))))
        q.tone = None
    # a few fallen bracts on the deck under it
    for k in range(40):
        c = Vector((rng.uniform(px0, px1), rng.uniform(py1, py0), 0.004))
        q.add("Bloom", [c + Vector((0.02, 0, 0)), c + Vector((-0.012, 0.018, 0.003)), c + Vector((-0.012, -0.018, 0))], [(0, 1, 2)])
    # a string of lamps along the front beam
    lamps = [Vector((px0 + (px1 - px0) * t, py0 - 0.02, ph - 0.05 - 0.25 * math.sin(t * math.pi))) for t in [k / 12 for k in range(13)]]
    q.sweep("Rope", lamps, radius=0.006, segs=4)
    for c in lamps[1:-1]:
        q.sphere("LampGlow", (0.035, 0.035, 0.045), 6, 4, m=M(c - Vector((0, 0, 0.06))))


# ---------------------------------------------------------------- small add-ons

def end_cap():
    global T
    T = Tally()
    rng = random.Random(77)
    p = Part("end")
    piles = []
    beam(p, (-W / 2 - 0.04, -0.02, -0.15), (W / 2 + 0.04, -0.02, -0.15), 0.035, 0.2, rng=rng, tone=0.88)
    for fx in (-1.42, 1.42):
        piles.append(pile(p, rng, fx, -0.3, top=rng.uniform(0.8, 1.0), r=0.165))
        lash = [Vector((fx + 0.18 * math.cos(TAU * k / 10), -0.3 + 0.18 * math.sin(TAU * k / 10), 0.4 + 0.02 * k / 3)) for k in range(30)]
        p.sweep("Rope", lash, radius=0.013, segs=5)
    lx, ly = 0.0, -0.07
    for s in (-0.24, 0.24):
        beam(p, (lx + s, ly, -2.3), (lx + s, ly, -0.02), 0.07, 0.07, up=(0, 1, 0), rng=rng, tone=0.85, segs=2)
        rail = [Vector((lx + s, ly + 0.02, -0.04)), Vector((lx + s, ly + 0.02, 0.55)), Vector((lx + s, ly + 0.25, 0.85)),
                Vector((lx + s, ly + 0.45, 0.85)), Vector((lx + s, ly + 0.47, 0.0))]
        p.sweep("Iron", rail, radius=0.017, segs=6)
    for k in range(7):
        z = -0.32 - k * 0.3
        slot = "Timber" if z > WATER + 0.28 else ("TimberWet" if z > WATER - 0.08 else "Weed")
        beam(p, (lx - 0.27, ly - 0.01, z), (lx + 0.27, ly - 0.01, z), 0.06, 0.04, rng=rng, slot=slot)
    cleat(p, 0.85, 0.25, 0)
    cleat(p, -0.85, 0.25, 0)
    ob = p.finish(name="End_cap")
    use_timber_texture([ob])
    bake_ao(ob, ground=False, dist=0.3, rays=12)
    return [ob], {"length_m": 0.45, "piles": piles, **T.as_dict(), "join_out": None,
                  "note": "Closes a walkway without a head: end board, two tall mooring piles, ladder, cleats. "
                          "Place at the last joint."}


def rail(variant):
    """Rope rail on the left side (Godot -X). Mirror by rotating 180 and placing at the far joint."""
    global T
    T = Tally()
    rng = random.Random(55)
    p = Part("rail")
    L = 2.4
    x = -W / 2 - 0.08
    posts = [-L] if variant == "Run" else [0.0, -L]
    for y in posts:
        yy = y + (0.12 if y == 0 else -0.12) * (-1 if y else 1) * -1
        beam(p, (x, y, -0.3), (x, y, 1.05), 0.1, 0.1, up=(0, 1, 0), ch=0.01, rng=rng, tone=rng.uniform(0.8, 0.95),
             twist=rng.uniform(-0.05, 0.05))
        timber(p, (x, y, 1.05), (x, y, 1.1), _rect_profile(0.1, 0.1, 0.01), up=(0, 1, 0), rng=rng,
               profn=lambda t, pr: [(a * (1 - 0.4 * t), b * (1 - 0.4 * t)) for a, b in pr])
        bolt_head(p, (x - 0.052, y, -0.1), (-1, 0, 0), r=0.012)
        bolt_head(p, (x - 0.052, y, -0.24), (-1, 0, 0), r=0.012)
    for z, sag in ((0.98, 0.16), (0.55, 0.12)):
        pts = []
        for k in range(15):
            t = k / 14
            pts.append(Vector((x, -L * t, z - sag * math.sin(t * math.pi))))
        p.sweep("Rope", pts, radius=0.018, segs=8, twist=math.pi * 5)
    ob = p.finish(name=f"Rail_{variant}")
    use_timber_texture([ob])
    bake_ao(ob, ground=False, dist=0.2, rays=10)
    return [ob]


def rail_piece():
    roots = []
    for v in ("Run", "Start"):
        n = node(v)
        for o in rail(v):
            o.parent = n
        roots.append(n)
    return roots, {"length_m": 2.4, "piles": [], **T.as_dict(), "join_out": [0, 0, 2.4],
                   "note": "Rope rail along the left edge of a 2.4 m length. 'Start' has a post at both ends, "
                           "'Run' only at the far end (chain Start, Run, Run...). Rotate 180 for the right side."}


def lamp():
    global T
    T = Tally()
    rng = random.Random(66)
    p = Part("lamp")
    x = -W / 2 - 0.09
    beam(p, (x, 0, -0.3), (x, 0, 2.9), 0.12, 0.12, up=(0, 1, 0), ch=0.012, rng=rng, tone=0.85, twist=0.04)
    bolt_head(p, (x - 0.062, 0, -0.1), (-1, 0, 0))
    bolt_head(p, (x - 0.062, 0, -0.24), (-1, 0, 0))
    arm = [Vector((x, 0, 2.6)), Vector((x + 0.25, 0, 2.8)), Vector((x + 0.5, 0, 2.82))]
    beam(p, arm[0], arm[1], 0.06, 0.06, rng=rng, tone=0.8)
    p.sweep("Iron", [Vector((x, 0, 2.75)), Vector((x + 0.3, 0, 2.85)), Vector((x + 0.55, 0, 2.85))], radius=0.012, segs=5)
    c = Vector((x + 0.55, 0, 2.5))
    p.box("Iron", (-0.12, -0.12, 0.26), (0.12, 0.12, 0.29), bevel=0.01, m=M(c))
    p.lathe("Iron", [(0.13, 0.29), (0.05, 0.38), (0.0, 0.4)], 4, m=M(c, (0, 0, 45)))
    p.lathe("LampGlow", [(0.07, 0.0), (0.10, 0.1), (0.11, 0.24), (0.11, 0.26)], 4, m=M(c, (0, 0, 45)), cap_bottom=True)
    p.box("Iron", (-0.08, -0.08, -0.03), (0.08, 0.08, 0.0), m=M(c))
    for (a, b) in (((-0.1, -0.1), (-0.11, -0.11)), ((0.1, -0.1), (0.11, -0.11)), ((0.1, 0.1), (0.11, 0.11)), ((-0.1, 0.1), (-0.11, 0.11))):
        p.box("Iron", (min(a[0], b[0]) - 0.008, min(a[1], b[1]) - 0.008, 0.0), (max(a[0], b[0]) + 0.008, max(a[1], b[1]) + 0.008, 0.27), m=M(c))
    p.sweep("Iron", [Vector((x + 0.55, 0, 2.85)), Vector((x + 0.55, 0, 2.79))], radius=0.008, segs=4)
    T.iron += 3
    ob = p.finish(name="Lamp")
    use_timber_texture([ob])
    bake_ao(ob, ground=False, dist=0.2, rays=10)
    return [ob], {"length_m": 0, "piles": [], **T.as_dict(), "join_out": None,
                  "note": "Lamp post bolted to the left edge board at the piece origin (put it at a joint or "
                          "mid-section). Light point: Godot (-0.65, 2.65, 0)."}


def pile_shaft():
    global T
    T = Tally()
    rng = random.Random(3)
    p = Part("shaft")
    prof = _round_profile(0.152, 11, rng, 0.04)
    timber(p, (0, 0, -1.0), (0, 0, 0.0), [(a * 1.03, b * 1.03) for a, b in prof], up=(1, 0, 0), slot="Weed", rng=rng,
           uoff=0, voff=0)
    T.timber += math.pi * 0.15 ** 2 * 1.0
    ob = p.finish(name="Shaft")
    return [ob], {"length_m": 0, "piles": [], **T.as_dict(), "join_out": None,
                  "note": "One metre of pile below the modelled part. Origin at its top: put it at each pile "
                          "point (x, PILE_CUT, z) and scale its height to (PILE_CUT - sea bed). Timber per metre "
                          "of depth per pile: timber_m3 here."}


def mooring_pile():
    """A free-standing pile in the water to tie boats to (no deck)."""
    global T
    T = Tally()
    rng = random.Random(88)
    p = Part("mpile")
    pts = [pile(p, rng, 0, 0, top=0.4, r=0.17)]
    lash = [Vector((0.19 * math.cos(TAU * k / 10), 0.19 * math.sin(TAU * k / 10), -0.05 + 0.02 * k / 3)) for k in range(30)]
    p.sweep("Rope", lash, radius=0.013, segs=5)
    ob = p.finish(name="Mooring_pile")
    use_timber_texture([ob])
    bake_ao(ob, ground=False, dist=0.2, rays=10)
    return [ob], {"length_m": 0, "piles": pts, **T.as_dict(), "join_out": None,
                  "note": "Free-standing mooring pile; origin at deck height (z 0), top 0.4 m above it."}


PIECES = [
    ("dock_abutment", abutment, "Stone shore landing where a dock starts: coursed stone, coping slabs, timber ledger "
     "that carries the stringers, iron ring, weed at the water line."),
    ("dock_walk_2400", make_walkway(2.4), "Walkway section 2.4 m wide, 2.4 m long: loose-laid planks nailed to four "
     "stringers, edge boards, one pile row (paired clamp beams, X brace, bolts) at the far end. Variants A, B (a "
     "missing plank, a newer plank), C (two newer planks)."),
    ("dock_walk_4800", make_walkway(4.8), "Walkway section 2.4 m wide, 4.8 m long, pile rows at 2.4 and 4.8 m. "
     "Variants A, B, C."),
    ("dock_head", head, "Pier head 4.8 x 4.8 m with three pile rows, fender piles at the seaward "
     "corners, ladder, cleats. Variants Plain and Pergola (bougainvillea, string of lamps)."),
    ("dock_end_cap", end_cap, "End of a walkway without a head: end board, two tall mooring piles, ladder."),
    ("dock_rail_2400", rail_piece, "Rope rail on posts, left edge, 2.4 m. Variants Run and Start."),
    ("dock_lamp", lamp, "Timber lamp post with an iron lantern, bolted to the left edge."),
    ("dock_mooring_pile", mooring_pile, "Free-standing mooring pile with a rope lashing."),
    ("dock_pile_shaft", pile_shaft, "One metre of weedy pile; the game stretches it down to the sea bed."),
]


def _two(fn):
    roots, meta = [], None
    for v in ("Plain", "Pergola"):
        r, m = fn(v)
        roots += r
        if meta is None:
            meta = m
        else:
            meta["timber_m3_pergola"] = m["timber_m3"]
    return roots, meta


# ================================================================ export, manifest

def triangulate(roots):
    import bmesh
    for r in roots:
        for o in C._descendants(r):
            if o.type == "MESH" and not o.get("tri_done"):
                bm = bmesh.new()
                bm.from_mesh(o.data)
                bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
                bm.to_mesh(o.data)
                bm.free()
                o["tri_done"] = True


def export(roots, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    triangulate(roots)
    bpy.ops.object.select_all(action="DESELECT")
    for r in roots:
        for o in C._descendants(r):
            o.select_set(True)
    # .gltf with its textures in one shared folder (godot/kit/props/harbour_tex), so every piece
    # uses the same few texture files: Godot imports each image once instead of once per piece.
    path = path[:-4] + ".gltf" if path.endswith(".glb") else path
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLTF_SEPARATE", use_selection=True,
                              export_texture_dir="../harbour_tex",
                              export_apply=True, export_yup=True,
                              export_vertex_color="NAME", export_vertex_color_name="AO",
                              export_all_vertex_colors=False,
                              export_active_vertex_color_when_no_material=False,
                              export_image_format="JPEG", export_image_quality=88,
                              export_tangents=True)
    return path


def _godot_pts(pts):
    # Blender (x, y, z) -> Godot (x, z, -y)
    return [[p[0], p[2], round(-p[1], 3)] for p in pts]


def build_all(only=None):
    import json
    entries = {}
    if os.path.exists(MANIFEST):
        entries = json.load(open(MANIFEST)).get("groups", {}).get(GROUP, {})
    for name, fn, desc in PIECES:
        if only and name not in only:
            continue
        C.clear_scene()
        _TEX.clear()
        res = fn()
        roots, meta = res if isinstance(res, tuple) else (res, {})
        path = export(roots, os.path.join(OUT_DIR, name + ".glb"))
        bpy.context.view_layer.update()
        ent = {"file": os.path.relpath(path, C.GODOT).replace(os.sep, "/"), "description": desc,
               "slots": C.slots_of(roots), "size_m": C.describe(roots), "tris": C.tri_count(roots),
               "file_kb": round(os.path.getsize(path) / 1024)}
        meta = dict(meta)
        if "variants_meta" in meta:
            vm = meta.pop("variants_meta")
            ent["variants"] = {}
            for r in roots:
                v = vm.get(r.name, {})
                ent["variants"][r.name] = {"tris": C.tri_count([r]), "piles": _godot_pts(v.get("piles", [])),
                                          "timber_m3": v.get("timber_m3"), "iron_pieces": v.get("iron_pieces")}
        else:
            if len(roots) > 1 or roots[0].type == "EMPTY":
                ent["variants"] = {r.name: {"tris": C.tri_count([r])} for r in roots}
            if "piles" in meta:
                meta["piles"] = _godot_pts(meta["piles"])
        ent.update(meta)
        entries[name] = ent
        print(f"wrote {name}.glb  tris={ent['tris']}  kb={ent['file_kb']}  {meta.get('timber_m3', '')}")
    data = {
        "about": ("Borgo harbour kit: the wooden dock (tools/kit/props/dock.py, notes in DOCK.md). Metres. "
                  "Origin = deck top at the centre of the shore-side joint; the dock runs along Godot +Z, and a "
                  "piece joins the next at join_out. Water line at y = -1.2 (deck at 0). 'Timber' is TEXTURED "
                  "(keep its material); other slots are flat colours the game may repaint. AO baked in COLOR_0. "
                  "Variants are child nodes: show one. piles: points (x, y, z) where the modelled pile stops "
                  "(y = -2.0); hang dock_pile_shaft there, scaled down to the sea bed. Costs: timber_m3, stone_m3, "
                  "iron_pieces for the piece itself, plus dock_pile_shaft.timber_m3 per metre of extra depth per pile."),
        "waterline_y": WATER, "pile_cut_y": PILE_CUT, "deck_width_m": W,
        "textured_slots": ["Timber", "QuayStone", "Rock", "Setts", "Shingle"],
        "slots": {k: SLOT_NOTES.get(k, "") for k in ("Timber", "TimberWet", "Weed", "Shell", "QuayStone",
                                                     "Iron", "Rope", "Plant", "Bloom", "Terracotta", "LampGlow")},
        "groups": {GROUP: entries},
    }
    old = {}
    if os.path.exists(MANIFEST):
        old = json.load(open(MANIFEST))
    for g, v in old.get("groups", {}).items():
        if g != GROUP:
            data["groups"][g] = v
    for k in ("slots",):
        data[k].update({kk: vv for kk, vv in old.get(k, {}).items() if kk not in data[k]})
    with open(MANIFEST, "w") as f:
        json.dump(data, f, indent=1)
        f.write("\n")


if __name__ == "__main__":
    only = None
    if "--only" in sys.argv:
        only = sys.argv[sys.argv.index("--only") + 1].split(",")
    build_all(only)
