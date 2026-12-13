"""make_island2.py: a copy of make_island.py for Islands 2 and 3 (weekend-run-plan.md, J2). capraia.bin is
still made by make_island.py; this copy makes the same kind of file and adds only what the new islands need.
What is different from make_island.py (each is off unless the source file asks for it, so the ground
recipe is otherwise the same):
  1. No cove has to be called "ceppo": terraces keep clear of every cove that has "site": true.
  2. A cove may have "both_sides": true, so its valley is also cut on the cliff side of the ridge
     (Cala Maestra is on Giannutri's outer side).
  3. "flats": gently sloping building ground. Each is {at, radius, base, grade, from}: within radius of
     `at` the ground is lowered to at most base + grade x (metres from the point `from`), fading out at
     the edge. Never raises the ground.
  4. "contour": metres between the dark height lines in the preview (10 as before if not given).
  5. The height grid for checking is no longer saved to /tmp (tools/island/check_island.py reads the .bin).
  6. "coast_smooth": how many times the outline's corners are rounded (2 as before if not given).
("spurs" was already optional; Giannutri leaves it out because its ribs assume a ridge running north
to south.)
    python3 tools/island/make_island2.py tools/island/giannutri_source.json
Original description follows.
Builds an island's fixed ground from an outline and a description (island-run-plan.md, chunk I1).
The standard way: height from distance to the coast, plus a ridge line, plus noise. Run once; the
result is saved and the game only reads it (islands are pre-made, as in Anno).
    python3 tools/island/make_island.py tools/island/capraia_source.json
Writes godot/data/islands/<name>.bin (three float32 grids: height before terraces, how terraced 0..1,
metres to the coast, + on land) and a preview picture docs/progress/island-<name>-map.png.
The numbers the game needs (size, springs, resources) are in godot/data/islands/<name>.json, kept by hand."""
import json, sys, os
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

src = json.load(open(sys.argv[1]))
S = float(src["scale"]); half = int(round(src["half"] * S)); cell = float(src["cell"])
n = int(round(2 * half / cell)) + 1
xs = np.linspace(-half, half, n); X, Z = np.meshgrid(xs, xs)          # row = z, column = x

def chaikin(pts, times=2):
    p = np.array(pts, float)
    for _ in range(times):
        q = np.roll(p, -1, axis=0)
        p = np.stack([0.75 * p + 0.25 * q, 0.25 * p + 0.75 * q], 1).reshape(-1, 2)
    return p

outline = chaikin(np.array(src["outline"], float) * S, int(src.get("coast_smooth", 2)))
ss = 4                                                                   # supersample the coast
img = Image.new("L", (n * ss, n * ss), 0)
ImageDraw.Draw(img).polygon([((x + half) / cell * ss + ss / 2, (z + half) / cell * ss + ss / 2) for x, z in outline], fill=255)
land_hi = np.asarray(img) > 127
sd_hi = ndimage.distance_transform_edt(land_hi) - ndimage.distance_transform_edt(~land_hi)
sd = sd_hi[ss // 2::ss, ss // 2::ss][:n, :n] * cell / ss                 # metres to the coast, + on land

def seg_dist(ax, az, bx, bz):
    dx, dz = bx - ax, bz - az
    t = np.clip(((X - ax) * dx + (Z - az) * dz) / (dx * dx + dz * dz), 0, 1)
    return np.hypot(X - ax - t * dx, Z - az - t * dz), t

ridge = np.array(src["ridge"], float); ridge[:, :2] *= S
dr = np.full(X.shape, 1e9); Hr = np.zeros(X.shape); west = np.zeros(X.shape, bool)
for a, b in zip(ridge[:-1], ridge[1:]):
    d, t = seg_dist(a[0], a[1], b[0], b[1])
    m = d < dr
    dr[m] = d[m]; Hr[m] = (a[2] + (b[2] - a[2]) * t)[m]
    cross = (b[0] - a[0]) * (Z - a[1]) - (b[1] - a[1]) * (X - a[0])     # which side of the ridge (it runs north to south)
    west[m] = (cross > 0)[m]
Hr = ndimage.gaussian_filter(Hr, 6)
sm = lambda e0, e1, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - e0) / (e1 - e0), 0, 1))
W, E_ = src["west"], src["east"]; E0 = E_
dc = np.maximum(sd, 0); t = dc / (dc + dr + 1e-6)
t = 1 - (1 - t) ** E0["crest_round"]                                # a rounded crest, not a knife edge
hw = Hr * (W["cliff"] * sm(0, W["cliff_width"], dc) + (1 - W["cliff"]) * t ** W["power"])
he = Hr * t ** E_["power"] + E_["shore_step"] * sm(0, E_["shore_step_width"], dc)
side = ndimage.gaussian_filter(west.astype(float), E_.get("crest_blend", 5))                    # blend the two sides over the crest
h = hw * side + he * (1 - side)

rng = np.random.default_rng(src["noise"]["seed"])
def fbm(scales):
    out = np.zeros(X.shape)
    for s, a in scales:
        f = ndimage.gaussian_filter(rng.standard_normal(X.shape), s); out += a * f / f.std()
    return out
valley = np.ones(X.shape); beach = np.zeros(X.shape)
for c in src["coves"]:
    ax, az = np.array(c["at"]) * S; bx, bz = np.array(c["valley_to"]) * S
    d, _ = seg_dist(ax, az, bx, bz)
    on_side = 1.0 if c.get("both_sides") else (1 - side)
    valley *= 1 - c["depth"] * np.exp(-(d / (c["width"] * S)) ** 2) * on_side * (1 - 0.7 * t)
    if c["radius"] > 0:
        beach = np.maximum(beach, np.exp(-(np.hypot(X - ax, Z - az) / (c["radius"] * S)) ** 2))
h *= valley
if "spurs" in src:                                                       # ribs between the valleys, fading out at the shore
    sp = src["spurs"]
    h *= 1 + sp["amount"] * np.sin(Z / (sp["spacing"] * S) * 2 * np.pi + 0.6 * np.sin(X / 40.0)) * (1 - side) * sm(6, 40, dc) * (1 - t * t)
h *= 1 + src["noise"]["amount"] * fbm([(18, 1.0), (7, 0.5)])
h += src["noise"]["rock"] * fbm([(2.5, 1.0)]) * side * sm(2, 10, h)     # the west is broken rock
h = np.where(side < 0.5, ndimage.gaussian_filter(h, 2.0), ndimage.gaussian_filter(h, 0.8))     # round the east off; keep the west craggy
for fl in src.get("flats", []):                                          # gently sloping building ground (never raises)
    fx, fz = np.array(fl["at"]) * S; ox, oz = np.array(fl["from"]) * S
    w = np.exp(-(np.hypot(X - fx, Z - fz) / (fl["radius"] * S)) ** 4)
    target = fl["base"] + fl["grade"] * np.hypot(X - ox, Z - oz)
    h = h * (1 - w) + np.minimum(h, target) * w
if src.get("flats"):
    h = ndimage.gaussian_filter(h, 1.0)
for k in src.get("knolls", []):                                          # rock knolls: steep-sided outcrops (the quarry stone)
    d = np.hypot(X - k[0] * S, Z - k[1] * S) / (k[2] * S)
    h += (k[3] * np.exp(-d ** 4) + 0.5 * fbm([(1.2, 1.0)]) * np.exp(-(d / 1.2) ** 4)) * (sd > 0)
h = np.where(beach > 0.02, h * (1 - beach) + np.minimum(h, 0.35 + 0.085 * dc) * beach, h)   # coves shelve gently
depth = float(src["sea_depth"])
shelf = 7.0 + 16.0 * ndimage.gaussian_filter(beach, 3)
floor_map = None
if "sea_floor" in src:                                                   # ocean run W1: a steep, varied sea floor (tools/island/sea_floor.py)
    import sea_floor
    def beach_at(XX, ZZ):
        b = np.zeros(XX.shape)
        for c in src["coves"]:
            if c["radius"] > 0:
                ax, az = np.array(c["at"]) * S
                b = np.maximum(b, np.exp(-(np.hypot(XX - ax, ZZ - az) / (c["radius"] * S)) ** 2))
        return b
    h, floor_map, floor_n = sea_floor.apply(src, np.maximum(h, 0.05), sd, beach_at, side, half, cell, outline, ss)
else:
    h = np.where(sd > 0, np.maximum(h, 0.05), -depth * sm(0, 1, -sd / shelf))

# farm terraces on the east slopes
T = src["terraces"]
gz, gx = np.gradient(h, cell); slope = np.hypot(gx, gz)
tw = sm(T["from_height"], T["from_height"] + 3, h) * (1 - sm(T["to_height"], T["to_height"] + 4, h)) * (1 - sm(0.3, 0.6, side)) * sm(T["coast_clear"], T["coast_clear"] + 6, sd) * (1 - sm(0.75, 1.0, slope))
dt = np.full(X.shape, 1e9); line = np.array(T["town_line"], float) * S
for a, b in zip(line[:-1], line[1:]):
    dt = np.minimum(dt, seg_dist(a[0], a[1], b[0], b[1])[0])
tw *= sm(T["town_clear"], T["town_clear"] + 10, dt)
for c in src["coves"]:
    if c.get("site"):
        tw *= sm(T["site_clear"], T["site_clear"] + 10, np.hypot(X - c["at"][0] * S, Z - c["at"][1] * S))
for cx, cz, cr in T.get("clear", []):
    tw *= sm(cr * S, cr * S + 8, np.hypot(X - cx * S, Z - cz * S))
tw = np.where(tw > 0.03, tw, 0.0)

root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
out = os.path.join(root, "godot", "data", "islands", src["name"] + ".bin")
with open(out, "wb") as f:
    for g in (h, tw, sd):
        f.write(g.astype("<f4").tobytes())
if floor_map is not None:                                                # the depth map the game's water reads (W1)
    fo = os.path.join(root, "godot", "data", "islands", src["name"] + "_floor.bin")
    with open(fo, "wb") as f:
        f.write(floor_map.tobytes())
    print("wrote", fo, os.path.getsize(fo), "bytes;", floor_n, "x", floor_n, "half floats; deepest", round(float(-floor_map.min()), 1), "m")
print("wrote", out, os.path.getsize(out), "bytes; grid", n, "x", n, "; highest", round(float(h.max()), 1), "m; land", int((sd > 0).sum() * cell * cell), "m2")

# preview: shaded relief, terraces green, north up
lx = np.clip(0.5 + 0.9 * (-gx * 0.6 - gz * 0.6), 0.15, 1.3)
rgb = np.zeros(X.shape + (3,))
rgb[...] = np.array([0.62, 0.56, 0.42]) * lx[..., None]
rgb[tw > 0.5] = np.array([0.45, 0.6, 0.3]) * lx[tw > 0.5][:, None]
rgb[sd <= 0] = np.array([0.2, 0.55, 0.7]) * (0.6 + 0.4 * sm(-12, 0, sd[sd <= 0]))[:, None]
if floor_map is not None:                                                # W1: the sea by depth (turquoise shelf, deep blue)
    dd = np.clip(-h[sd <= 0], 0, 40)
    k = sm(0, 1, dd / 3.0)[:, None]; k2 = sm(3, 16, dd)[:, None]
    rgb[sd <= 0] = (np.array([0.45, 0.85, 0.80]) * (1 - k) + np.array([0.12, 0.45, 0.68]) * k) * (1 - k2) + np.array([0.04, 0.14, 0.40]) * k2
cstep = int(src.get("contour", 10))
for lev in range(cstep, 100, cstep):
    edge = (h >= lev) ^ ndimage.binary_erosion(h >= lev); rgb[edge & (sd > 0)] *= 0.72
pv = Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).resize((n * 2, n * 2), Image.LANCZOS)
pv.save(os.path.join(root, "docs", "progress", "island-" + src["name"] + "-map.png"))
