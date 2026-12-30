"""The three shrines a player can place (SHR1, 30 Dec 2026): each is one mesh with ONE material.

  ShrineStone  the roadside shrine there was (stone, red brick arch), lighter
  ShrineTiles  lime plaster under a low round stone roof, a picture in blue and white tiles
  ShrineGate   ochre plaster with curved shoulders, an arched iron gate, a slate roof and a cross

How: each is modelled twice. The detailed one (every stone, folds, worn plaster) is photographed on to the simple one
(Cycles bake: colour with its contact shading, and a normal map), so the game draws few triangles in one go.
Looked at for ideas, nothing copied: see SHRINES.md.

Run:  python3 tools/kit/props/shrines_placed.py [--size=1024] [--only=ShrineTiles]
Writes godot/kit/props/shrines/<name>.glb (pictures inside) and godot/data/kit_shrines_placed.json.
Front faces -Y here (= +Z in Godot); pivot in the middle of the foot.
"""
import json
import math
import os
import random
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import shrines as S  # noqa: E402
from shrines import B, C, BPart, M, PI, arc, prism, rod  # noqa: E402
import bpy, bmesh  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
import numpy as np  # noqa: E402
from PIL import Image, ImageDraw, ImageFilter  # noqa: E402

OUT = os.path.join(C.GODOT, "kit", "props", "shrines")
TMP = "/tmp/shrines_bake"
SIZE = next((int(a[7:]) for a in sys.argv if a.startswith("--size=")), 1024)
FLAT = dict(factor=(0.8, 0.8, 0.8), rough=0.9, tile=1.0, src="baked")
for k in ("ShrLow", "PxPlasterLime", "PxPlasterOchre", "PxTiles", "PxPetal", "PxPetal2", "PxLeaf", "PxWeed", "PxRoofStone", "PxSaint", "PxBlue", "PxIron", "PxInside"):
    B.MATS[k] = dict(FLAT)


# ---------------------------------------------------------------- pictures painted here (own work)
def madonna_2d(d, cx, top, s, robe, mantle, skin, halo, line):
    """A standing Madonna, s high, hands open and low."""
    def P(pts): return [(cx + x * s, top + y * s) for x, y in pts]
    d.ellipse((cx - .15 * s, top - .02 * s, cx + .15 * s, top + .28 * s), fill=halo, outline=line, width=max(1, int(s * .008)))
    d.polygon(P([(-.10, .22), (-.24, .5), (-.25, .98), (.25, .98), (.24, .5), (.10, .22)]), fill=mantle)
    d.polygon(P([(-.07, .27), (-.10, .98), (.12, .98), (.07, .27)]), fill=robe)
    d.polygon(P([(-.10, .12), (0, .03), (.10, .12), (.11, .29), (-.11, .29)]), fill=mantle)
    d.ellipse((cx - .058 * s, top + .07 * s, cx + .058 * s, top + .225 * s), fill=skin)
    for sx in (-1, 1):
        d.line(P([(sx * .10, .33), (sx * .22, .5)]), fill=mantle, width=int(s * .07))
        d.ellipse((cx + sx * .23 * s - .025 * s, top + .49 * s, cx + sx * .23 * s + .025 * s, top + .56 * s), fill=skin)
    for k in range(7):
        x = -.21 + .07 * k
        d.line(P([(x * .55, .36), (x, .97)]), fill=line, width=max(1, int(s * .006)))
    d.line(P([(-.022, .135), (-.008, .135)]), fill=line, width=2)
    d.line(P([(.008, .135), (.022, .135)]), fill=line, width=2)


def paint():
    os.makedirs(TMP, exist_ok=True)
    w, h = 512, 768
    rng = np.random.default_rng(4)
    im = Image.new("RGB", (w, h), (232, 236, 238)); d = ImageDraw.Draw(im, "RGBA")
    ink, mid, pale = (28, 52, 122), (74, 104, 170), (170, 190, 222)
    for y in range(0, 430, 9):                                    # washes of sky
        d.line([(0, y), (w, y + rng.integers(-6, 6))], fill=(110, 140, 196, int(90 * (1 - y / 430))), width=8)
    for cx, cy, r in ((110, 120, 46), (165, 105, 34), (400, 170, 50), (450, 150, 36)):
        d.ellipse((cx - r, cy - r * .55, cx + r, cy + r * .55), fill=(238, 242, 246, 230))
    d.polygon([(0, 430), (90, 360), (170, 420), (300, 370), (420, 400), (512, 340), (512, 520), (0, 520)], fill=pale)
    d.rectangle((0, 480, w, 600), fill=(140, 166, 212))             # the sea and a small boat
    for y in range(490, 600, 11):
        for x in range(0, w, 46):
            d.arc((x + y % 23, y, x + 34 + y % 23, y + 9), 190, 350, fill=mid, width=2)
    d.polygon([(385, 540), (470, 540), (452, 562), (402, 562)], fill=ink); d.polygon([(428, 460), (428, 534), (476, 528)], fill=(240, 243, 246), outline=ink)
    d.polygon([(0, 610), (150, 585), (330, 600), (512, 575), (512, 768), (0, 768)], fill=mid)
    for _ in range(170):
        x, y = rng.integers(0, w), rng.integers(612, 760); L = rng.integers(8, 22)
        d.line([(x, y), (x + rng.integers(-6, 6), y - L)], fill=ink if rng.random() < .6 else pale, width=2)
    madonna_2d(d, 225, 130, 540, (240, 243, 246), mid, (226, 230, 236), (246, 247, 248), ink)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(1.2))).astype(float)
    for i in range(3):                                              # six tiles, each fired a little differently
        for j in range(2):
            a[i * 256:(i + 1) * 256, j * 256:(j + 1) * 256] *= rng.uniform(.93, 1.03)
    for c in (0, 1, 2): a[:, w // 2 - 2:w // 2 + 2, c] = 120
    for y in (256, 512): a[y - 2:y + 2] = 120
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(TMP + "/tiles.png")
    # the old wall painting: Madonna on blue, warm border, faded and flaking
    im = Image.new("RGB", (512, 512), (150, 108, 62)); d = ImageDraw.Draw(im, "RGBA")
    d.rectangle((22, 22, 490, 490), fill=(196, 160, 92)); d.rectangle((34, 34, 478, 478), fill=(66, 92, 128))
    for k in range(16):
        t = 2 * PI * k / 16; d.line([(256, 150), (256 + 230 * math.cos(t), 150 + 230 * math.sin(t))], fill=(206, 176, 104, 120), width=5)
    madonna_2d(d, 256, 62, 620, (150, 52, 42), (38, 58, 112), (212, 170, 132), (214, 178, 92), (58, 36, 30))
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(2))).astype(float) * .8 + 34
    n = np.asarray(Image.fromarray((rng.random((40, 40)) * 255).astype(np.uint8)).resize((512, 512), Image.BICUBIC)).astype(float) / 255
    n2 = np.asarray(Image.fromarray((rng.random((9, 9)) * 255).astype(np.uint8)).resize((512, 512), Image.BICUBIC)).astype(float) / 255
    f = np.clip((n * .5 + n2 * .5 - .62) * 14, 0, 1)[..., None]
    a = a * (1 - f) + np.array([198, 180, 148]) * f + rng.normal(0, 5, (512, 512, 1))
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(TMP + "/fresco.png")


# ---------------------------------------------------------------- materials of the detailed models
TEX = os.path.join(C.GODOT, "kit", "props", "buildings")
def img(path): return bpy.data.images.load(path if os.path.isabs(path) else os.path.normpath(os.path.join(TEX, path)), check_existing=True)


def surface(name, tex=None, tint=(1, 1, 1), scale=1.0, var=.12, bump=.4, damp=0.0, stain=0.0, under=None, wear=0.0, wear_h=.6, uv=False, grain=1.0):
    """tex laid from three sides, each stone its own shade; damp darkens the foot; under/wear: plaster fallen off
    in patches, most below wear_h metres, with rubble showing."""
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    N = nt.nodes.new; L = nt.links.new
    def math_(op, a, b=None, clamp=False):
        n = N("ShaderNodeMath"); n.operation = op; n.use_clamp = clamp
        for i, v in enumerate((a, b)):
            if v is None: continue
            if isinstance(v, (int, float)): n.inputs[i].default_value = v
            else: L(v, n.inputs[i])
        return n.outputs[0]
    def mix(f, a, b, mode="MIX"):
        n = N("ShaderNodeMix"); n.data_type = "RGBA"; n.blend_type = mode
        for i, v in ((0, f), (6, a), (7, b)):
            if isinstance(v, (int, float)): n.inputs[i].default_value = v
            elif isinstance(v, tuple): n.inputs[i].default_value = (*v[:3], 1)
            else: L(v, n.inputs[i])
        return n.outputs[2]
    out = N("ShaderNodeOutputMaterial"); bs = N("ShaderNodeBsdfPrincipled"); L(bs.outputs[0], out.inputs[0])
    bs.inputs["Roughness"].default_value = .95; bs.inputs["Specular IOR Level"].default_value = .1
    tc = N("ShaderNodeTexCoord"); geo = N("ShaderNodeNewGeometry"); isl = geo.outputs["Random Per Island"]
    sep = N("ShaderNodeSeparateXYZ"); L(tc.outputs["Object"], sep.inputs[0]); z = sep.outputs[2]
    def tri(path, sc, shift=True):
        mp = N("ShaderNodeMapping"); L(tc.outputs["Object"], mp.inputs[0]); mp.inputs["Scale"].default_value = (sc,) * 3
        if shift:
            cb = N("ShaderNodeCombineXYZ"); L(math_("MULTIPLY", isl, 7.0), cb.inputs[0]); L(math_("MULTIPLY", isl, 13.0), cb.inputs[2]); L(cb.outputs[0], mp.inputs[1])
        t = N("ShaderNodeTexImage"); t.image = img(path); t.projection = "BOX"; t.projection_blend = .2; L(mp.outputs[0], t.inputs[0]); return t.outputs[0]
    def noise(sc, det=6, rough=.6):
        n = N("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = sc; n.inputs["Detail"].default_value = det; n.inputs["Roughness"].default_value = rough
        L(tc.outputs["Object"], n.inputs["Vector"]); return n.outputs[0]
    if uv:
        t = N("ShaderNodeTexImage"); t.image = img(uv); u = N("ShaderNodeUVMap"); u.uv_map = "Pic"; L(u.outputs[0], t.inputs[0]); col = t.outputs[0]; h = noise(60)
    elif tex:
        base = tri(tex, scale, under is None); col = mix(1.0, base, tint, "MULTIPLY"); bw = N("ShaderNodeRGBToBW"); L(base, bw.inputs[0]); h = bw.outputs[0]
    else:
        col = mix(noise(14), tuple(c * .82 for c in tint), tuple(min(1, c * 1.1) for c in tint)); h = noise(40)
    if var: # shade of each stone, then soft large blotches
        col = mix(1.0, col, mix(isl, (1 - var, 1 - var, 1 - var * 1.2), (1 + var, 1 + var * .9, 1 + var * .7)), "MULTIPLY")
    if grain and not uv: col = mix(.5, col, mix(noise(3.2), (.72, .72, .74), (1.2, 1.17, 1.1)), "MULTIPLY")
    height = math_("MULTIPLY", h, .006)
    if stain: # rain streaks: noise pulled long downwards
        mp = N("ShaderNodeMapping"); L(tc.outputs["Object"], mp.inputs[0]); mp.inputs["Scale"].default_value = (9, 9, .9)
        n = N("ShaderNodeTexNoise"); n.inputs["Detail"].default_value = 5; n.inputs["Scale"].default_value = 1; L(mp.outputs[0], n.inputs["Vector"])
        s = math_("MULTIPLY", math_("MULTIPLY", math_("SUBTRACT", n.outputs[0], .52), 7.0, True), stain, True)
        col = mix(s, col, mix(1.0, col, (.52, .50, .45), "MULTIPLY"))
        v = N("ShaderNodeTexVoronoi"); v.feature = "DISTANCE_TO_EDGE"; v.inputs["Scale"].default_value = 1.7 # a few hair cracks
        wv = N("ShaderNodeVectorMath"); wv.operation = "ADD"; nn = N("ShaderNodeTexNoise"); nn.inputs["Scale"].default_value = 3; L(tc.outputs["Object"], nn.inputs["Vector"])
        sc = N("ShaderNodeVectorMath"); sc.operation = "SCALE"; sc.inputs[3].default_value = .5; L(nn.outputs[1], sc.inputs[0]); L(tc.outputs["Object"], wv.inputs[0]); L(sc.outputs[0], wv.inputs[1]); L(wv.outputs[0], v.inputs["Vector"])
        crack = math_("MULTIPLY", math_("LESS_THAN", v.outputs[0], .006), math_("GREATER_THAN", noise(1.3, 2), .52)); col = mix(math_("MULTIPLY", crack, .75), col, (.17, .15, .12))
    if under:
        ub = tri(under[0], under[1], False); uc = mix(1.0, ub, under[2], "MULTIPLY"); uw = N("ShaderNodeRGBToBW"); L(ub, uw.inputs[0])
        lo = math_("SUBTRACT", 1.0, math_("DIVIDE", z, wear_h), True)
        k = math_("ADD", noise(3.4, 8, .62), math_("MULTIPLY", lo, .34))
        f = math_("MULTIPLY", math_("SUBTRACT", k, 1 - wear), 30.0, True)
        edge = math_("MULTIPLY", math_("SUBTRACT", k, 1 - wear - .03), 30.0, True)
        col = mix(edge, col, (.50, .42, .31)); col = mix(f, col, uc)
        height = math_("ADD", math_("MULTIPLY", math_("SUBTRACT", 1.0, f), .012), math_("ADD", height, math_("MULTIPLY", math_("MULTIPLY", uw.outputs[0], f), .02)))
    if damp:
        k = math_("SUBTRACT", math_("ADD", .34, math_("MULTIPLY", math_("SUBTRACT", noise(5), .5), .5)), z)
        k = math_("MULTIPLY", math_("MULTIPLY", k, 4.0, True), damp); col = mix(k, col, mix(1.0, col, (.42, .43, .30), "MULTIPLY"))
    b = N("ShaderNodeBump"); b.inputs["Strength"].default_value = bump; b.inputs["Distance"].default_value = 1.0; L(height, b.inputs["Height"]); L(b.outputs[0], bs.inputs["Normal"])
    L(col, bs.inputs["Base Color"])


def materials():
    P = "../wells/tex/"; M_ = B.MATS
    rock, plast, brk, slate = M_["BldStone"]["c"], M_["BldPlasterWhite"]["c"], M_["ShrBrick"]["c"], M_["BldSlate"]["c"]
    rub = M_["BldRubble"]["c"]
    honey = (1.0, .80, .54)
    for n, t in (("ShrSand", honey), ("ShrSandPale", (1.0, .88, .66)), ("ShrFieldOchre", (.94, .70, .42)), ("ShrFieldTan", (.90, .72, .50)), ("BldFieldstone", (.70, .66, .58)), ("BldStone", (.80, .74, .62)), ("ShrLimestone", (.95, .88, .72))):
        surface(n, rock, t, .9, .16, .5, damp=.7)
    surface("PxRoofStone", slate, (.86, .84, .78), .9, .16, .6)
    surface("ShrBrickRed", rock, (.78, .36, .22), 1.6, .2, .4, damp=.5)
    surface("ShrMortar", plast, (.72, .62, .46), 1.0, 0, .5, damp=.7)
    surface("ShrPlasterCream", plast, (.93, .82, .62), .8, 0, .4, stain=.7, damp=.6)
    surface("ShrNicheBlue", plast, (.42, .60, .80), .8, 0, .4, under=(plast, .9, (.80, .72, .58)), wear=.38, wear_h=1.2)
    surface("ShrPlasterBare", plast, (.76, .70, .58), .9, 0, .4)
    surface("PxPlasterLime", plast, (.93, .89, .79), .6, 0, .5, stain=.85, damp=.8, under=(rock, .9, (.82, .70, .50)), wear=.30, wear_h=.9)
    surface("PxPlasterOchre", plast, (.96, .74, .44), .6, 0, .5, stain=.8, damp=.8, under=(rub, .75, (1.0, .84, .62)), wear=.42, wear_h=1.0)
    surface("PxInside", plast, (.95, .88, .74), .8, 0, .4, stain=.4)
    surface("PxBlue", plast, (.40, .58, .78), .8, 0, .4, stain=.3)
    surface("PxTiles", uv=TMP + "/tiles.png", var=0, bump=.02)
    surface("ShrFresco", uv=TMP + "/fresco.png", var=0, bump=.1)
    surface("PxSaint", rock, (1.0, .95, .84), 2.0, 0, .12, grain=.5)
    surface("ShrStatue", rock, (1.0, .95, .84), 2.0, 0, .12)
    surface("ShrRobe", None, (.16, .27, .50), var=0, bump=.1)
    surface("BldCoppo", rock, (.70, .38, .24), 1.6, .18, .4)
    for n, c in (("PxPetal", (.72, .10, .22)), ("PxPetal2", (.90, .52, .56)), ("PxLeaf", (.15, .24, .08)), ("PxWeed", (.44, .44, .17)), ("PxIron", (.085, .06, .048)), ("BldIron", (.085, .06, .048)), ("BldDark", (.05, .04, .035)), ("ShrPotWhite", (.80, .76, .68)), ):
        surface(n, None, c, var=.25 if n[:3] == "Px" and n != "PxIron" else .1, bump=.1)


# ---------------------------------------------------------------- parts, made fine or simple
class Sh(BPart):
    """hi: the detailed model with its slots; else everything goes to the one simple slot."""
    def __init__(self, name, hi): super().__init__(name); self.hi = hi
    def _mi(self, mat): return super()._mi(mat if self.hi else "ShrLow")
    def box(self, mat, lo, hi, bevel=0.0, m=None, segments=1): super().box(mat, lo, hi, bevel, m, 2 if self.hi and bevel else 1)


def shell(p, slot, inside, xs, top, y0, y1, nx, sill, spring, back_y, n=10):
    """A block whose outline from the front is top(x), with an arched niche cut in its front."""
    def q(sl, a, b, c, d): p.add(sl, [a, b, c, d], [(0, 1, 2, 3)])
    A = [(nx * math.cos(PI - PI * i / n), spring + nx * math.sin(PI * i / n)) for i in range(n + 1)]
    X = sorted(set([x for x in xs if abs(x) > nx + 1e-6] + [a[0] for a in A]))
    for a, b in zip(X, X[1:]):
        ta, tb = top(a), top(b)
        if b <= -nx + 1e-6 or a >= nx - 1e-6: q(slot, (a, y0, 0), (b, y0, 0), (b, y0, tb), (a, y0, ta))
        else:
            za = next(z for x, z in A if abs(x - a) < 1e-6); zb = next(z for x, z in A if abs(x - b) < 1e-6)
            q(slot, (a, y0, za), (b, y0, zb), (b, y0, tb), (a, y0, ta))
            q(inside, (b, y0, zb), (a, y0, za), (a, back_y, za), (b, back_y, zb))                      # vault
            q(inside, (a, back_y, sill), (b, back_y, sill), (b, back_y, zb), (a, back_y, za))           # back
        q(slot, (b, y1, 0), (a, y1, 0), (a, y1, ta), (b, y1, tb)); q(slot, (a, y0, ta), (b, y0, tb), (b, y1, tb), (a, y1, ta))
    if sill > 0: q(slot, (-nx, y0, 0), (nx, y0, 0), (nx, y0, sill), (-nx, y0, sill))
    q(inside, (-nx, y0, sill), (-nx, back_y, sill), (-nx, back_y, spring), (-nx, y0, spring)); q(inside, (nx, back_y, sill), (nx, y0, sill), (nx, y0, spring), (nx, back_y, spring))
    q(inside, (-nx, y0, sill), (nx, y0, sill), (nx, back_y, sill), (-nx, back_y, sill))
    q(slot, (X[0], y1, 0), (X[0], y0, 0), (X[0], y0, top(X[0])), (X[0], y1, top(X[0]))); q(slot, (X[-1], y0, 0), (X[-1], y1, 0), (X[-1], y1, top(X[-1])), (X[-1], y0, top(X[-1])))


def statue(p, x, y, z, s, robe="PxSaint", mantle="PxSaint", pray=True):
    """A small carved Madonna: robe in folds, a mantle from the head to the hem, face and hands."""
    hi = p.hi; seg = 72 if hi else 12; m0 = M((x, y, z), scale=s)
    def body(i, j, a, r):
        f = 1 - .26 * abs(math.sin(a))
        if hi: f *= 1 + .05 * math.sin(11 * a + 1.3 * math.sin(3 * a + j)) * max(0, 1 - j / 9)
        return r * f
    prof = [(.17, 0), (.175, .03), (.158, .12), (.142, .28), (.135, .42), (.145, .55), (.15, .66), (.12, .735), (.06, .775)]
    if not hi: prof = [prof[i] for i in (0, 2, 4, 6, 7, 8)]
    p.lathe(robe, prof, segs=seg, m=m0, rfn=body)
    def cloak(rows, n, sl):
        g = []
        for k in range(n + 1):
            t = k / n; a = math.radians(-52 + 284 * t) # open at the front
            col = []
            for j, (r, zz) in enumerate(rows):
                w = 1 + (.045 * math.sin(16 * a + j * .5) * (1 - zz) if hi else 0)
                col.append((x + s * r * w * math.cos(a), y + s * r * w * (.80 if zz < .75 else .92) * math.sin(a) + (.012 * s if zz > .75 else 0), z + s * zz))
            g.append(col)
        p.grid(sl, g, flip=False)
    rows = [(.195, .03), (.178, .2), (.165, .42), (.172, .6), (.16, .69), (.105, .765), (.093, .84), (.092, .90), (.07, .955), (.0, .985)]
    cloak(rows if hi else [rows[i] for i in (0, 2, 4, 5, 7, 8, 9)], 60 if hi else 9, mantle)
    p.sphere(robe, (.056 * s, .062 * s, .078 * s), segs=20 if hi else 7, rings=14 if hi else 5, m=M((x, y - .05 * s, z + .862 * s)))
    if hi:
        p.sphere(robe, (.011 * s, .016 * s, .02 * s), segs=8, rings=6, m=M((x, y - .111 * s, z + .855 * s)))
    for sx in (-1, 1):
        a, b = ((sx * .125, -.05, .62), (sx * .012, -.158, .60)) if pray else ((sx * .13, -.05, .62), (sx * .19, -.15, .44))
        P = lambda v: (x + v[0] * s, y + v[1] * s, z + v[2] * s)
        rod(p, mantle, P(a), P(b), .042 * s, segs=12 if hi else 5, r2=.03 * s)
        e = (b[0], b[1] - .005, b[2] + .085) if pray else (b[0] + sx * .02, b[1] - .03, b[2] - .07)
        rod(p, robe, P(b), P(e), .018 * s, segs=8 if hi else 4, r2=.01 * s)
    p.box(robe, (x - .19 * s, y - .16 * s, z - .05 * s), (x + .19 * s, y + .16 * s, z), bevel=.012 * s)


def bunch(p, x, y, z, r, rng, petal="PxPetal", n=11, pot=True):
    """Flowers in a small pot. The same mesh in both models, so it has dice of its own."""
    rng = random.Random(int((x * 7 + y * 13 + z * 29) * 1000))
    if pot:
        p.lathe("ShrPotWhite", [(r * .5, 0), (r * .72, r * .9), (r * .8, r * 1.0)], segs=8, m=M((x, y, z))); z += r * .95
    for i in range(n):
        a = i * 2.4; q = r * 1.15 * math.sqrt((i + .5) / n); c = Vector((x + q * math.cos(a), y + q * math.sin(a), z + r * (1.25 - .75 * (q / r) ** 2) + rng.uniform(-.1, .2) * r))
        nrm = Vector((math.cos(a) * q / r, math.sin(a) * q / r - .35, .8)).normalized(); t = nrm.orthogonal().normalized(); b = nrm.cross(t); R = r * rng.uniform(.34, .46)
        ring = [c + (t * math.cos(k * PI / 3) + b * math.sin(k * PI / 3)) * R for k in range(6)]
        p.add(petal if rng.random() < .7 else "PxPetal2", [c + nrm * R * .55] + ring, [(0, k + 1, (k + 1) % 6 + 1) for k in range(6)])
    for i in range(n):
        a = i * 2.4 + 1; o = Vector((x, y, z)); d = Vector((math.cos(a), math.sin(a), .55)).normalized(); s_ = d.cross(Vector((0, 0, 1))).normalized() * r * .24
        e = o + d * r * 1.45; mid = o + d * r * .9 + Vector((0, 0, r * .12)); p.add("PxLeaf", [o, mid - s_, e, mid + s_], [(0, 1, 2, 3)])


def weeds(p, w, d, rng, n=13, front=None):
    """Tufts at the foot, so that it grows out of the ground. The same in both models."""
    rng = random.Random(int(w * 1000 + d * 77))
    for _ in range(n):
        side = rng.randrange(4); u = rng.uniform(-.5, .5)
        x, y = [(u * (front or w), -d / 2 - .02), (u * w, d / 2 + .02), (w / 2 + .02, u * d), (-w / 2 - .02, u * d)][side]
        for k in range(6):
            a = rng.uniform(0, 2 * PI); h = rng.uniform(.05, .15); l = rng.uniform(.02, .07); s_ = Vector((-math.sin(a), math.cos(a), 0)) * .009; o = Vector((x, y, -.01)); e = o + Vector((math.cos(a) * l, math.sin(a) * l, h))
            p.add("PxWeed", [o - s_, o + s_, e], [(0, 1, 2)])


def iron_cross(p, x, y, z, h):
    s = 8 if p.hi else 4; r = .011
    rod(p, "PxIron", (x, y, z), (x, y, z + h), r, segs=s); rod(p, "PxIron", (x - h * .33, y, z + h * .66), (x + h * .33, y, z + h * .66), r, segs=s)
    for a, b, c in ((0, h, 1), (-h * .33, h * .66, 0), (h * .33, h * .66, 0)):
        p.sphere("PxIron", (.02, .014, .02), segs=10 if p.hi else 4, rings=6 if p.hi else 2, m=M((x + a, y, z + b)))


def stones_round(p, w, d, z0, z1, rng, slots, hmin=.1, hmax=.17):
    """hi: laid stones round a foot; else a plain box."""
    if not p.hi:
        p.box("x", (-w / 2, -d / 2, z0 - .02), (w / 2, d / 2, z1)); return
    p.box("ShrMortar", (-w / 2 + .02, -d / 2 + .02, z0 - .02), (w / 2 - .02, d / 2 - .02, z1 - .006))
    F = [(Matrix.Translation((0, -d / 2, 0)), w), (Matrix.Translation((0, d / 2, 0)) @ Matrix.Rotation(PI, 4, "Z"), w), (Matrix.Translation((w / 2, 0, 0)) @ Matrix.Rotation(PI / 2, 4, "Z"), d), (Matrix.Translation((-w / 2, 0, 0)) @ Matrix.Rotation(-PI / 2, 4, "Z"), d)]
    z = z0; k = 0
    while z < z1 - .02:
        h = rng.uniform(hmin, hmax); h = z1 - z if z1 - z - h < .06 else h
        for i, (mt, ln) in enumerate(F): S.course_range(p, rng, -ln / 2, ln / 2, z, z + h, mt, (i < 2) == (k % 2 == 0), (i < 2) == (k % 2 == 0), .14, slots=slots)
        z += h; k += 1


def picture(p, slot, x0, x1, y, z0, z1): p.add(slot, [(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], [(0, 1, 2, 3)])


def roof_slabs(p, e, r, y0, y1, th, rng, slot="PxRoofStone", rows=3):
    """One gable slope from eave e to ridge r (x, z), of overlapping stone slabs; simple: stepped plates."""
    ex, ez = e; rx, rz = r; dx, dz = rx - ex, rz - ez; ln = math.hypot(dx, dz); ux, uz = dx / ln, dz / ln; nx, nz = (-uz, ux) if ux > 0 else (uz, -ux)
    for i in range(rows):
        t0, t1 = ln * i / rows - (.04 if i else 0), ln * (i + 1) / rows + (.03 if i < rows - 1 else 0); lift = .012
        cuts = [y0, y1]
        if p.hi:
            n = 3 + i % 2; cuts = [y0] + [y0 + (y1 - y0) * (k + rng.uniform(-.12, .12)) / n for k in range(1, n)] + [y1]
        for a, b in zip(cuts, cuts[1:]):
            j = rng.uniform(-.016, .012) if p.hi else 0; g = .004 if p.hi else 0
            P = lambda t, o: (ex + ux * t + nx * o, ez + uz * t + nz * o)
            q = [P(t0 + j, lift * 1.6), P(t1, 0), P(t1, th), P(t0 + j, th + lift * 1.6)]
            prism(p, slot, q, a + g + (.007 * i if a == y0 else 0), b - g - (.007 * i if b == y1 else 0))   # each row a little back: no faces in one plane


# ---------------------------------------------------------------- the three shrines
def stone(p, rng):
    W, D, H, NX, Z0, SP, ND = 1.16, .78, 2.02, .31, .92, 1.52, .42; G, R = H + .12, .46; back = -D / 2 + ND
    if p.hi: # the stones, bricks and niche of the old model, laid again
        keep = S.madonna, S.pot_flowers, S.slab; S.madonna = lambda *a, **k: None; S.pot_flowers = lambda *a, **k: None
        class R_(Sh):
            def __init__(s, name): Sh.__init__(s, name, True)
            def box(s, mat, lo, hi, **k):
                if mat == "BldDark" or (mat == "ShrSandPale" and lo[2] >= Z0 - 1e-6 and hi[2] < 1.0): return  # the lamp box and loose stone
                Sh.box(s, mat, lo, hi, **k)
            def sphere(s, mat, *a, **k):
                if mat != "BldDark": Sh.sphere(s, mat, *a, **k)
            def cyl(s, mat, *a, **k):
                if mat != "BldIron": Sh.cyl(s, mat, *a, **k)
        old, S.BPart = S.BPart, R_; q, rect = S.roadside(rng); S.BPart = old; S.madonna, S.pot_flowers, S.slab = keep
        p.bm.free(); p.__dict__.update(q.__dict__)
        g = [[(NX * .985 * math.cos(PI * i / 24), y, SP + NX * .985 * math.sin(PI * i / 24)) for y in (-D / 2, back - .012)] for i in range(25)]
        p.grid("ShrPlasterCream", g, flip=False)                         # the old vault faces outwards and bakes black
    else:
        shell(p, "x", "x", [-W / 2, W / 2], lambda x: H, -D / 2 - .004, D / 2 + .004, NX, Z0, SP, back - .012, 12)
        p.box("x", (-.46, -D / 2 - .06, Z0 - .07), (.46, -D / 2 + .01, Z0), bevel=0)
        p.box("x", (-W / 2 - .07, -D / 2 - .07, H + .02), (W / 2 + .07, D / 2 + .07, G), bevel=0)
        hw = W / 2 + .03; prism(p, "x", [(-hw, G), (hw, G), (0, G + R)], -D / 2 + .03, D / 2 - .03)
    hw = W / 2 + .08
    for sx in (-1, 1):
        roof_slabs(p, (sx * hw, G - .02 + .052), (0, G + R + .052), -D / 2 - .05, D / 2 + .05, .035, rng)
        if not p.hi: # stone rake under it with its bricks
            ln = math.hypot(hw, R + .02); ox, oz = sx * (R + .02) / ln, hw / ln
            for y in (-D / 2 - .06, D / 2 - .06):
                a, b = (sx * hw, G - .02), (0, G + R); prism(p, "x", [a, b, (b[0], b[1] + .11), (a[0] + ox * .105, a[1] + oz * .105)], y, y + .12)
    rod(p, "ShrBrickRed", (0, -D / 2 - .07, G + R + .085), (0, D / 2 + .07, G + R + .085), .05, segs=12 if p.hi else 6)
    iron_cross(p, 0, -D / 2 + .03, G + R + .12, .36)
    statue(p, 0, back - .13, Z0 + .03, .44, mantle="ShrRobe")
    bunch(p, -.2, back - .2, Z0, .05, rng); bunch(p, .2, back - .2, Z0, .05, rng)
    weeds(p, W, D, rng)


def tiles(p, rng):
    W, D, SPR, RISE, NX, Z0, SP, ND = 1.0, .58, 1.98, .2, .27, .98, 1.55, .2; y0, y1 = -D / 2, D / 2
    R = (W * W / 4 + RISE * RISE) / (2 * RISE); top = lambda x: SPR + math.sqrt(R * R - x * x) - (R - RISE)
    shell(p, "PxPlasterLime", "PxBlue", [W * (i / 12 - .5) for i in range(13)], top, y0, y1, NX, Z0, SP, y0 + ND, 12)
    stones_round(p, W + .12, D + .12, 0, .44, rng, ["BldFieldstone", "ShrFieldTan", "ShrSand", "BldFieldstone"])
    p.box("ShrLimestone", (-.36, y0 - .08, Z0 - .05), (.36, y0 + .02, Z0), bevel=.008 if p.hi else 0)
    # the round roof: stone slabs laid along the curve
    n = 7; hw = W / 2 + .09; a0 = math.asin(hw / (R + .02)); cz = SPR - (R - RISE)
    for i in range(n):
        a, b = -a0 + 2 * a0 * i / n, -a0 + 2 * a0 * (i + 1) / n; g = .003 if p.hi else 0; ri, ro = R + .004, R + .078 + (rng.uniform(-.008, .008) if p.hi else 0)
        o = rng.uniform(-.012, .012) if p.hi else 0
        prism(p, "PxRoofStone", [(ri * math.sin(a + g), cz + ri * math.cos(a + g)), (ri * math.sin(b - g), cz + ri * math.cos(b - g)), (ro * math.sin(b - g), cz + ro * math.cos(b - g)), (ro * math.sin(a + g), cz + ro * math.cos(a + g))], y0 - .09 + o, y1 + .07 + o)
    # the picture in its pale frame
    yb = y0 + ND; pw, z0, z1 = .185, Z0 + .13, Z0 + .13 + .555
    p.box("PxSaint", (-pw - .025, yb - .03, z0 - .025), (pw + .025, yb + .01, z1 + .025), bevel=.005 if p.hi else 0); picture(p, "PxTiles", -pw, pw, yb - .0315, z0, z1)
    bunch(p, -.21, y0 + .02, Z0, .055, rng, n=12); bunch(p, .22, y0 + .03, Z0, .045, rng, "PxPetal2", n=10)
    for x, h in ((.10, .085), (.135, .06), (.07, .05)): p.cyl("PxSaint", .014, h, segs=10 if p.hi else 5, m=M((x, y0 + .0, Z0)))
    iron_cross(p, 0, 0, SPR + RISE + .06, .34)
    weeds(p, W + .12, D + .12, rng)


def gate(p, rng):
    BW, FW, D, EAVE, RIDGE, NX, Z0, SP, ND = 1.04, 1.92, .72, 1.92, 2.2, .29, .34, 1.36, .5; y0, y1 = -D / 2, D / 2; h, f = BW / 2, FW / 2
    def top(x):
        x = abs(x)
        if x <= h: return RIDGE - (RIDGE - EAVE) * x / h
        t = (x - h) / (f - h); return .48 + 1.2 * max(0.0, 1 - max(0.0, t) ** .6) ** 1.35 # the sweep of the shoulders
    n = 10; sh = [h + .0005 + (f - h) * (i / n) ** 1.7 for i in range(n + 1)]
    xs = [-x for x in sh] + [-h, 0, h] + sh
    # the body goes back full depth; the shoulders are thinner walls at the front
    body = [-h, 0, h]
    shell(p, "PxPlasterOchre", "PxInside", body, top, y0, y1, NX, Z0, SP, y0 + ND, 12)
    for sx in (-1, 1):
        pts = [(sx * x, top(x)) for x in sh]; q = [(sx * (h - .02), 0), (sx * f, 0)] + pts[::-1] + [(sx * (h - .02), pts[0][1])]
        prism(p, "PxPlasterOchre", q, y0 + .004, y0 + .27)
    p.box("ShrLimestone", (-NX - .06, y0 - .10, 0), (NX + .06, y0 + .05, .17), bevel=.012 if p.hi else 0)                        # a step to kneel on
    p.box("ShrLimestone", (-NX - .03, y0 - .02, Z0 - .05), (NX + .03, y0 + .03, Z0), bevel=.006 if p.hi else 0)
    if p.hi: # the ring of the arch, just raised
        o, i_ = arc(0, SP, NX + .075, 0, PI, 24), arc(0, SP, NX, PI, 0, 24)
        for k in range(24): prism(p, "PxInside", [o[k], o[k + 1], i_[23 - k], i_[24 - k]], y0 - .012, y0 + .02)
        for sx in (-1, 1): a, b = sorted((sx * NX, sx * (NX + .075))); p.box("PxInside", (a, y0 - .012, Z0), (b, y0 + .02, SP))
    for sx in (-1, 1): roof_slabs(p, (sx * (h + .12), EAVE - .055), (0, RIDGE + .012), y0 - .11, y1 + .09, .045, rng)
    seg = 5
    for k in range(seg): # clay ridge tiles
        a, b = y0 - .12 + (D + .22) * k / seg, y0 - .12 + (D + .22) * (k + 1.12) / seg; rod(p, "BldCoppo", (0, a, RIDGE + .05), (0, min(b, y1 + .10), RIDGE + .05), .062, segs=14 if p.hi else 6, r2=.054)
    # inside: a small altar, the statue, flowers
    yb = y0 + ND; p.box("ShrLimestone", (-NX + .01, yb - .22, Z0), (NX - .01, yb, Z0 + .36), bevel=.008 if p.hi else 0)
    statue(p, 0, yb - .12, Z0 + .39, .56, pray=False, mantle="ShrRobe"); bunch(p, -.19, yb - .15, Z0 + .36, .052, rng, "PxPetal2"); bunch(p, .19, yb - .15, Z0 + .36, .052, rng)
    # the iron gate, a hand back from the front, one leaf ajar
    s = 8 if p.hi else 4; yg = y0 + .07
    for k in range(-3, 4):
        x = k * .085; zt = SP + math.sqrt(max(0, NX * NX - x * x)) if False else SP
        rod(p, "PxIron", (x, yg, Z0 + .02), (x, yg, SP), .0075, segs=s, cap=(False, False))
    for z in (Z0 + .07, Z0 + .52, SP): rod(p, "PxIron", (-NX, yg, z), (NX, yg, z), .009, segs=s, cap=(False, False))
    for k in range(1, 6): # rays in the arch
        a = PI * k / 6; rod(p, "PxIron", (.06 * math.cos(a), yg, SP + .06 * math.sin(a)), (NX * math.cos(a), yg, SP + NX * math.sin(a)), .0065, segs=s, cap=(False, False))
    ar = arc(0, SP, .065, 0, PI, 5)
    for a, b in zip(ar, ar[1:]): rod(p, "PxIron", (a[0], yg, a[1]), (b[0], yg, b[1]), .0065, segs=s, cap=(False, False))
    iron_cross(p, 0, y0 + .05, RIDGE + .1, .40)
    weeds(p, BW, D, rng, 12, front=FW)


# ---------------------------------------------------------------- bake and write
def pic_uv(ob):
    me = ob.data; uv = me.uv_layers.new(name="Pic")
    for name in ("PxTiles", "ShrFresco"):
        fs = [f for f in me.polygons if me.materials[f.material_index].name == name]
        if not fs: continue
        P = [me.vertices[v].co for f in fs for v in f.vertices]; x0, x1, z0, z1 = min(q.x for q in P), max(q.x for q in P), min(q.z for q in P), max(q.z for q in P)
        for f in fs:
            for li in f.loop_indices: c = me.vertices[me.loops[li].vertex_index].co; uv.data[li].uv = ((c.x - x0) / (x1 - x0), (c.z - z0) / (z1 - z0))


def make(name, fn):
    seed = sum(map(ord, name)); C.clear_scene(); B.register_slots()
    hi = Sh(name + "_hi", True); fn(hi, random.Random(seed)); H = hi.finish(None, name + "_hi")
    # both models must put flowers and weeds in the same places: they draw from their own dice
    lo = Sh(name, False); fn(lo, random.Random(seed)); L = lo.finish(None, name)
    materials(); pic_uv(H)
    me = L.data; bm = bmesh.new(); bm.from_mesh(me)
    dead = [f for f in bm.faces if max(v.co.z for v in f.verts) < .001]; bmesh.ops.delete(bm, geom=dead, context="FACES")
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); bm.to_mesh(me); bm.free()
    m = bpy.data.materials.new(name); m.use_nodes = True; m.use_backface_culling = False; me.materials.clear(); me.materials.append(m)
    for f in me.polygons: f.material_index = 0
    while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
    me.uv_layers.new(name="UVMap"); bpy.ops.object.select_all(action="DESELECT"); L.select_set(True); bpy.context.view_layer.objects.active = L
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=.003, area_weight=0.2)
    bpy.ops.uv.pack_islands(margin=.003, rotate=True); bpy.ops.object.mode_set(mode="OBJECT")
    sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 24; sc.cycles.use_denoising = False
    w = sc.world or bpy.data.worlds.new("w"); sc.world = w; w.light_settings.distance = .35
    nt = m.node_tree; bs = nt.nodes["Principled BSDF"]; T = nt.nodes.new("ShaderNodeTexImage"); nt.nodes.active = T
    g = bpy.data.meshes.new("g"); g.from_pydata([(-3, -3, 0), (3, -3, 0), (3, 3, 0), (-3, 3, 0)], [], [(0, 1, 2, 3)]); go = bpy.data.objects.new("g", g); sc.collection.objects.link(go)
    H.select_set(True); L.select_set(True); bpy.context.view_layer.objects.active = L; res = {}
    bk = sc.render.bake; bk.use_selected_to_active = True; bk.cage_extrusion = .035; bk.max_ray_distance = .09; bk.margin = 6; bk.use_pass_direct = False; bk.use_pass_indirect = False; bk.use_pass_color = True
    for kind, cs in (("DIFFUSE", "sRGB"), ("NORMAL", "Non-Color"), ("AO", "Non-Color")):
        im = bpy.data.images.new(name + kind, SIZE, SIZE, alpha=False, float_buffer=True); im.colorspace_settings.name = "Linear Rec.709" if kind != "NORMAL" else "Non-Color"; T.image = im
        sc.cycles.samples = 64 if kind == "AO" else 12
        L.hide_render = kind == "AO" and False
        bpy.ops.object.bake(type=kind); a = np.empty(SIZE * SIZE * 4, np.float32); im.pixels.foreach_get(a); res[kind] = a.reshape(SIZE, SIZE, 4)[::-1, :, :3]
    from scipy.ndimage import distance_transform_edt
    miss = res["DIFFUSE"].max(-1) < 1e-4                      # dots the detailed model did not cover: take the nearest that it did
    near = distance_transform_edt(miss, return_distances=False, return_indices=True)
    for k_ in res: res[k_] = res[k_][near[0], near[1]] if k_ != "NORMAL" else np.where(miss[..., None], np.array([.5, .5, 1.0]), res[k_])
    ao = .30 + .70 * np.clip(res["AO"], 0, 1) ** 1.1; col = np.clip(res["DIFFUSE"] * ao, 0, 1); s = np.where(col <= .0031308, col * 12.92, 1.055 * col ** (1 / 2.4) - .055)
    os.makedirs(OUT, exist_ok=True); fc, fn_ = f"{TMP}/{name}_c.jpg", f"{TMP}/{name}_n.jpg"
    Image.fromarray((s * 255 + .5).astype(np.uint8)).save(fc, quality=90, subsampling=0); Image.fromarray((np.clip(res["NORMAL"], 0, 1) * 255 + .5).astype(np.uint8)).save(fn_, quality=90, subsampling=0)
    T.image = bpy.data.images.load(fc); nt.links.new(T.outputs[0], bs.inputs["Base Color"]); bs.inputs["Roughness"].default_value = .9
    t2 = nt.nodes.new("ShaderNodeTexImage"); t2.image = bpy.data.images.load(fn_); t2.image.colorspace_settings.name = "Non-Color"; nm = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(t2.outputs[0], nm.inputs[1]); nt.links.new(nm.outputs[0], bs.inputs["Normal"])
    for ob in (H, go): bpy.data.objects.remove(ob)
    path = os.path.join(OUT, name + ".glb"); bpy.ops.object.select_all(action="DESELECT"); L.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True, export_image_format="JPEG", export_jpeg_quality=90, export_tangents=False)
    n = C.tri_count([L]); d = L.dimensions; print(name, n, "triangles", [round(v, 2) for v in d], os.path.getsize(path) // 1024, "KB", flush=True)
    return {"file": "kit/props/shrines/%s.glb" % name, "tris": n, "draw_pieces": 1, "size_m": {"w": round(d.x, 2), "d": round(d.y, 2), "h": round(d.z, 2)}, "texture": SIZE}


ALL = {"ShrineStone": stone, "ShrineTiles": tiles, "ShrineGate": gate}
if __name__ == "__main__":
    paint(); only = next((a[7:] for a in sys.argv if a.startswith("--only=")), None); mf = os.path.join(C.GODOT, "data", "kit_shrines_placed.json")
    data = json.load(open(mf)) if os.path.exists(mf) else {"about": "SHR1: the shrines a player can place, one material each (tools/kit/props/shrines_placed.py). Which one: place_help.json, looks.", "pieces": {}}
    for k, f in ALL.items():
        if only in (None, k): data["pieces"][k] = make(k, f)
    json.dump(data, open(mf, "w"), indent=1)
