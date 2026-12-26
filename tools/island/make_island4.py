"""make_island4.py: the ground of Island 4 (Gorgona), from Adam's sketch (carrying-and-markets-plan.md, Part N).
Giannutri and Palmaria were made by make_island2.py from one ridge line with a cliff side and a gentle
side. This island is a different shape: a net of high mountain crests nobody can cross, with a plain on
each side, so it has its own small generator. It writes the same kind of file and uses the same sea floor
(tools/island/sea_floor.py), the same coast rounding and the same rock knolls.
    python3 tools/island/make_island4.py tools/island/gorgona_source.json
Writes godot/data/islands/<name>.bin (three float32 grids: height, how terraced 0..1 (none here), metres to
the coast, + on land), <name>_floor.bin (the depth map) and docs/progress/island-<name>-map.png.
What each number in the source file means is in its _about. The game's own numbers for the island are in
godot/data/islands/<name>.json, kept by hand. Check with tools/island/check_island.py and island_size.py."""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
import sea_floor

src = json.load(open(sys.argv[1]))
here = os.path.dirname(os.path.abspath(sys.argv[1]))
half = int(src["half"]); cell = float(src["cell"])
n = int(round(2 * half / cell)) + 1
xs = np.linspace(-half, half, n); X, Z = np.meshgrid(xs, xs)          # row = z, column = x
sm = lambda e0, e1, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - e0) / (e1 - e0), 0, 1))

def chaikin(pts, times=2):
    p = np.array(pts, float)
    for _ in range(times):
        q = np.roll(p, -1, axis=0)
        p = np.stack([0.75 * p + 0.25 * q, 0.25 * p + 0.75 * q], 1).reshape(-1, 2)
    return p

outline = chaikin(src["outline"], int(src.get("coast_smooth", 2)))
ss = 4
img = Image.new("L", (n * ss, n * ss), 0)
ImageDraw.Draw(img).polygon([((x + half) / cell * ss + ss / 2, (z + half) / cell * ss + ss / 2) for x, z in outline], fill=255)
land_hi = np.asarray(img) > 127
sd_hi = ndimage.distance_transform_edt(land_hi) - ndimage.distance_transform_edt(~land_hi)
sd = sd_hi[ss // 2::ss, ss // 2::ss][:n, :n] * cell / ss                 # metres to the coast, + on land
dc = np.maximum(sd, 0)

rng = np.random.default_rng(src["noise"]["seed"])
def fbm(scales):
    out = np.zeros(X.shape)
    for s, a in scales:
        f = ndimage.gaussian_filter(rng.standard_normal(X.shape), s); out += a * f / f.std()
    return out

def mask(key):
    m = np.asarray(Image.open(os.path.join(here, src["masks"][key])).convert("L")) > 127
    assert m.shape == X.shape, "the mask must be the grid's size"
    return m

# ---- the plains: a gentle fall to the sea, easing off far inland, a little uneven
P = src["plains"]
h = P["shore"] + P["grade"] * P["ease"] * np.log1p(dc / P["ease"]) * 1.4427     # rises by `grade` a metre at the shore, half that `ease` metres in
h += P["roll"] * fbm([(9, 1.0), (4, 0.4)]) * sm(4, 14, dc)
# ---- Adam's blue lines: low banks along them
Bk = src["banks"]
db = ndimage.distance_transform_edt(~mask("banks")) * cell
h += Bk["height"] * np.exp(-(db / Bk["width"]) ** 2) * sm(3, 12, dc)
# ---- the springs: a little levelling, so a well and its piazza fit
for x, z in src["springs"]:
    d = np.hypot(X - x, Z - z)
    w = np.exp(-(d / src["spring_pad"]) ** 4)
    at = float(ndimage.map_coordinates(h, [[z + half], [x + half]], order=1)[0])
    h = h * (1 - w) + (at + (h - at) * 0.3) * w
h = ndimage.gaussian_filter(h, 1.2)
# ---- the mountains (Y10, 26 Dec 2026: half as high as before, a broad uneven back with several tops, and a wall of rock all along both feet)
import mountains as mountain_shapes
M = src["mountains"]
dm = ndimage.distance_transform_edt(~mask("mountains")) * cell
crest_noise = fbm([(22, 1.0), (9, 0.45)])                                         # (drawn in the old order, so that the foot, the plains and the knolls stay where they were)
foot = M["foot"] + M["foot_wander"] * fbm([(8, 1.0)])
fbm([(5, 1.0), (2.2, 0.5)]); fbm([(2.5, 1.0)])
t = np.clip(1 - dm / foot, 0, 1)                                                  # over 0 = mountain; the sea floor below its cliffs goes by this too
clear = np.min([np.hypot(X - x, Z - z) for x, z in src["springs"]], axis=0)        # a spring comes out at the mountain's foot: the foot stands back from it
mt = mountain_shapes.build(M, X, Z, cell, h, sd, foot - dm, clear, crest_noise)
h = h + mt
for k in src.get("knolls", []):                                                   # rock knolls at the quarry spots
    d = np.hypot(X - k[0], Z - k[1]) / k[2]
    h += (k[3] * np.exp(-d ** 4) + 0.5 * fbm([(1.2, 1.0)]) * np.exp(-(d / 1.2) ** 4)) * (sd > 0)
side = ndimage.gaussian_filter((t > 0.3).astype(float), 4)                      # 1 under the mountains: the sea shelf is narrow below cliffs
beach_w = (1 - sm(0.0, 0.25, side)) * 0.6
_near = ndimage.distance_transform_edt(sd <= 0, return_distances=False, return_indices=True)   # N2: the sea takes its shore's kind from the nearest land,
side = ndimage.gaussian_filter(side[_near[0], _near[1]], 1.5)                                    # so the water is deep under the mountain coast (it was shallow all round)
beach_w = np.where(sd > 0, beach_w, ndimage.gaussian_filter(beach_w[_near[0], _near[1]], 1.5))
def beach_at(XX, ZZ):                                                             # the plains' shores shelve gently; worked out on any grid
    fx = np.clip((XX + half) / cell, 0, n - 1); fz = np.clip((ZZ + half) / cell, 0, n - 1)
    inside = (np.abs(XX) <= half) & (np.abs(ZZ) <= half)
    return ndimage.map_coordinates(beach_w, [fz, fx], order=1, mode="nearest") * inside
soft_shore = beach_w * (1 - sm(0.3, 2.0, mt))                                     # Y10: the plains' beaches, not the mountain's ends (a lane could have crept up there)
h = np.where(soft_shore > 0.02, h * (1 - soft_shore * sm(8, 0, dc)) + np.minimum(h, 0.35 + 0.085 * dc) * soft_shore * sm(8, 0, dc), h)
h, floor_map, floor_n = sea_floor.apply(src, np.maximum(h, 0.05), sd, beach_at, side, half, cell, outline, ss)
tw = np.zeros(X.shape)                                                            # no farm terraces on this island

root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
out = os.path.join(root, "godot", "data", "islands", src["name"] + ".bin")
with open(out, "wb") as f:
    for g in (h, tw, sd):
        f.write(g.astype("<f4").tobytes())
fo = os.path.join(root, "godot", "data", "islands", src["name"] + "_floor.bin")
with open(fo, "wb") as f:
    f.write(floor_map.tobytes())
print("wrote", fo, os.path.getsize(fo), "bytes;", floor_n, "x", floor_n, "half floats; deepest", round(float(-floor_map.min()), 1), "m")
print("wrote", out, os.path.getsize(out), "bytes; grid", n, "x", n, "; highest", round(float(h.max()), 1), "m; land", int((sd > 0).sum() * cell * cell), "m2")

# preview: shaded relief, north up (as make_island2.py draws it)
gz, gx = np.gradient(h, cell)
lx = np.clip(0.62 + 0.55 * (-gx * 0.6 - gz * 0.6) / np.sqrt(1.0 + gx * gx + gz * gz), 0.25, 1.25)        # light from the north-west
rgb = np.zeros(X.shape + (3,))
rgb[...] = np.array([0.62, 0.56, 0.42]) * lx[..., None]
rock = sm(0.6, 1.2, np.hypot(gx, gz))[..., None]
rgb = rgb * (1 - rock) + np.array([0.5, 0.47, 0.44]) * lx[..., None] * rock
dd = np.clip(-h[sd <= 0], 0, 40)
k = sm(0, 1, dd / 3.0)[:, None]; k2 = sm(3, 16, dd)[:, None]
rgb[sd <= 0] = (np.array([0.45, 0.85, 0.80]) * (1 - k) + np.array([0.12, 0.45, 0.68]) * k) * (1 - k2) + np.array([0.04, 0.14, 0.40]) * k2
cstep = int(src.get("contour", 10))
for lev in range(cstep, 120, cstep):
    edge = (h >= lev) ^ ndimage.binary_erosion(h >= lev); rgb[edge & (sd > 0)] *= 0.72
pv = Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).resize((n * 2, n * 2), Image.LANCZOS)
pv.save(os.path.join(root, "docs", "progress", "island-" + src["name"] + "-map.png"))
