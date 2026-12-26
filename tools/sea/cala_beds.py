"""V12b (26 Dec 2026): the sea floor at Cala del Ceppo with dark beds of stone and a winding lane of pale sand (Adam's picture, docs/reference/cala-sea-target.jpg,
its letters A, B, D and E in cala-sea-floor-key.jpg). It takes the place of cala_floor.py's picture, which is still there for Test tools' "off".
    python3 tools/sea/cala_beds.py            reads godot/data/sea_beds.json -> cala; about 3 minutes; the same numbers give the same pictures
    python3 tools/sea/cala_beds.py --deep     Y4: the floor of now, its beds broken up (sea_beds.json -> cala, with cala_deep over it) -> cala_deep_c, _h, _s.png
Three pictures from straight above, all of the same square:
  godot/kit/sea/cala_beds_c.png   colour (RGB) and how much of it shows (A), 7.5 cm a dot. No sun in it, only the soft dark of gaps and stones' feet.
  godot/kit/sea/cala_beds_h.png   height over the plain sea floor, 0 to hmax metres, 16 bit.
  godot/kit/sea/cala_beds_s.png   15 cm a dot, for the light: R and G = the part of the day (-0.1 to 1.1; 0 = sunrise, 1 = sunset) from when and until when the sun
                                   reaches the spot past the stones round it; B and A = the slope to the east and to the south (0.5 = level).
                                   The sun always runs along the same arc (main.gd, _apply_time), so two hours say it all, in one lookup.
Order: where beds may lie (never in the lane, on the landing beach, in K1's open way), each bed one shape with ragged edges; then the stones, big ones
first, small ones in what is left; weed and near-black in the gaps; sand everywhere else, plain, and without a picture that repeats."""
import json, math, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
G = HERE + '/../../godot/'
C = json.load(open(G + 'data/sea_beds.json'))['cala']
NAME = 'cala_beds'
if '--deep' in sys.argv:                                      # Y4 (26 Dec 2026): the same floor with its beds broken up (cala_deep_*.png): Adam: "the two dark clumps less solid"
    C = {**C, **json.load(open(G + 'data/sea_beds.json'))['cala_deep']}
    NAME = 'cala_deep'
X0, Z0, SIZE = C['square']
PX, HMAX, KEEP = 2048, 4.0, C['keep']
CELL = SIZE / PX
rng = np.random.default_rng(C['seed'])
F = np.fromfile(G + 'data/islands/capraia_sea1_floor.bin', dtype=np.float16).astype(np.float32).reshape(448, 448)
xs = X0 + (np.arange(PX) + 0.5) * CELL
zs = Z0 + (np.arange(PX) + 0.5) * CELL
XX, ZZ = np.meshgrid(xs.astype(np.float32), zs.astype(np.float32))
depth = -ndimage.map_coordinates(F, [ZZ + 223.5, XX + 223.5], order=1)
wet = depth > 0.05


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def noise(scale_m, seed):
    """soft noise, about scale_m metres from a hill to a hollow, middle 0, spread 1"""
    k = max(1, int(scale_m / CELL / 6))                      # (coarse first, then enlarged: quick)
    n = PX // k + 8
    f = ndimage.gaussian_filter(np.random.default_rng(seed).standard_normal((n, n)).astype(np.float32), scale_m / CELL / k / 2.2, mode='wrap')
    if k > 1:
        f = ndimage.zoom(f, k, order=3)
    f = f[:PX, :PX]
    return f / (f.std() + 1e-9)


# ---- where nothing dark may lie
wob = noise(5.0, 11) * 0.65 + noise(1.6, 12) * 0.35
lane_d = np.full((PX, PX), 1e3, np.float32)                  # metres from the lane's edge, below 0 in it
mid_d = np.full((PX, PX), 1e3, np.float32)
for (ax, az, aw), (bx, bz, bw) in zip(C['lane'], C['lane'][1:]):
    ux, uz = bx - ax, bz - az
    t = np.clip(((XX - ax) * ux + (ZZ - az) * uz) / (ux * ux + uz * uz), 0, 1)
    d = np.hypot(XX - ax - ux * t, ZZ - az - uz * t)
    mid_d = np.minimum(mid_d, d)
    lane_d = np.minimum(lane_d, d - (aw + (bw - aw) * t))
lane_d = np.minimum(lane_d, np.hypot(XX - C['lane'][0][0], ZZ - C['lane'][0][1]) - C['landing'])
SR = json.load(open(G + 'data/sea_rocks.json'))['spots'][0]
way_d = np.full((PX, PX), 1e3, np.float32)
for ang, half in SR['open']:
    a = math.radians(ang)
    along = (XX - SR['at'][0]) * math.cos(a) + (ZZ - SR['at'][1]) * math.sin(a)
    across = np.abs(-(XX - SR['at'][0]) * math.sin(a) + (ZZ - SR['at'][1]) * math.cos(a))
    strip = way_d = np.where(along > 0, across - max(half, C['clear_way']), np.hypot(along, across) - C['clear_way'])
way_d -= np.clip(1.5 + 1.7 * noise(3.2, 13), 0.25, 5) * C['wander'] * 0.8         # (its edge goes in and out too, but only away from the way)
free = np.minimum(lane_d + np.maximum(wob, -0.6) * C['wander'], way_d)       # the lane's edge wanders, K1's way is kept whole

# ---- the beds: how far inside one (metres, over 0 = in it)
bed = np.full((PX, PX), -1e3, np.float32)
for x, z, a, b, turn in C['beds']:
    t = math.radians(turn)
    u = ((XX - x) * math.cos(t) + (ZZ - z) * math.sin(t)) / a
    v = (-(XX - x) * math.sin(t) + (ZZ - z) * math.cos(t)) / b
    q = np.sqrt(u * u + v * v)
    e = (1 - q) * min(a, b)
    m = np.maximum(bed, e)                                   # neighbours flow together
    bed = m + np.clip(1 - np.abs(bed - e) / 2.5, 0, 1) ** 2 * 0.6
R = C['rest']
rest = noise(R['size'] * 2.2, 21) * 0.75 + noise(R['size'] * 0.8, 22) * 0.35
rest = (rest - np.quantile(rest, 1 - R['share'])) * R['size'] * 0.55
rest -= np.clip((R['from'] + 6 - mid_d) / 6, 0, 1) * 1e3
bed = np.maximum(bed, rest)
bed += (noise(3.4, 31) * 0.55 + noise(1.3, 32) * 0.35 + noise(0.5, 33) * 0.15) * C['ragged']
D = C['depth']
bed -= (1 - step(D[0] - 0.4, D[1], depth)) * 7 + step(D[2], D[3], depth) * 4
bed = np.minimum(bed, free)
bed[~wet] = -1e3
ROCKS = json.load(open(G + 'kit/sea/cala_rocks.json'))['rocks']        # K1's rocks: no dark ring round them (22 Dec, on purpose)
near_rock = np.full((PX, PX), 1e3, np.float32)
for r in ROCKS:
    near_rock = np.minimum(near_rock, np.hypot(XX - r['x'], ZZ - r['z']) - r['s'] * 0.42)
near_rock = np.maximum(near_rock, 0)
bed = np.minimum(bed, near_rock - 1.0 + 0.5 * wob)
bed -= step(1.2, 1.9, noise(C['pockets'][0], 36)) * C['pockets'][1]        # small pockets of sand in the beds, so that none is one even carpet
whole = bed.copy()
for size, lo, hi, takes in C.get('open', []):                 # Y4: and pockets of several sizes, that open the bed right down to the sand and bite into its edge
    bed -= step(lo, hi, noise(size, 200 + int(size * 10))) * takes
full = np.ones((PX, PX), np.float32)                          # Y4: how closely the ground of a bed is grown and strewn: 1 = all over, 0 = hardly
if 'thin' in C:
    q = noise(C['thin'][0], 71) * 0.6 + noise(C['thin'][0] * 0.33, 72) * 0.4
    full = C['thin'][1] + (1 - C['thin'][1]) * step(-0.9, 0.7, q)
big_d = np.full((PX, PX), 1e3, np.float32)                    # sand round most of each single boulder, more to the north, where its shadow falls: so it is seen by itself
for x, z, d, h in C['boulders']:
    big_d = np.minimum(big_d, np.hypot(XX - x, ZZ - z + C['apart']) - d * 0.5 - C['apart'] * 0.6)
bed = np.minimum(bed, big_d + 0.7 + 1.1 * noise(1.9, 37) + 0.3 * noise(0.6, 38))
blocky = step(-0.5, 0.7, noise(6.0, 35))                      # here mostly blocks, there mostly weed with small stones in it
inbed = bed > 0

# ---- the stones
H = np.zeros((PX, PX), np.float32)
flare = np.clip(1.0 - near_rock / 2.6, 0, 1) ** 1.6           # K1's rocks carry on below the water, up to it, as in cala_floor.py
H = np.where(wet, np.maximum(depth - 0.05, 0) * flare, 0).astype(np.float32)
which = np.zeros((PX, PX), np.int32)                          # the number of the stone lying on top, 0 = none
tint = [1.0]; filmy = [0.0]; warm = [0.0]
used = np.zeros((PX, PX), bool)                               # the ground a stone stands on


def stone(cx, cz, dia, high, spare=0.35, pale=1.0, crisp=11.0):
    """one boulder: a block cut by a few slanting faces, its corners rounded; it stands only if its foot does not cover too much of others"""
    r = dia * 0.5
    i, j = int((cz - Z0) / CELL), int((cx - X0) / CELL)
    if not (0 <= i < PX and 0 <= j < PX):
        return False
    room = float(depth[i, j]) - KEEP
    k = int(math.ceil(r * 1.25 / CELL)) + 2
    a0, a1, b0, b1 = max(i - k, 0), min(i + k, PX), max(j - k, 0), min(j + k, PX)
    foot = depth[a0:a1, b0:b1]
    xx, zz = XX[a0:a1, b0:b1] - cx, ZZ[a0:a1, b0:b1] - cz
    turn, squash = rng.uniform(0, math.pi), rng.uniform(0.66, 0.95)
    u = (xx * math.cos(turn) + zz * math.sin(turn)) / r
    v = (-xx * math.sin(turn) + zz * math.cos(turn)) / (r * squash)
    n = int(rng.integers(6, 10)) if pale == 1.0 else int(rng.integers(5, 8))
    faces = []
    base = rng.uniform(0, 6.28)
    for m in range(n):                                        # the sides: each a slanting plane, some steep, some lying
        t = base + 6.2832 * (m + rng.uniform(-0.3, 0.3)) / n
        lean = 0.9 + 2.6 * rng.random() ** 1.4
        faces.append((rng.uniform(0.86, 1.05) - (u * math.cos(t) + v * math.sin(t))) * lean)
    t = rng.uniform(0, 6.28)
    faces.append(rng.uniform(0.82, 1.0) + (u * math.cos(t) + v * math.sin(t)) * rng.uniform(0.15, 0.6))      # the top, tilted: a sunlit side and a dark one
    t = rng.uniform(0, 6.28)
    faces.append(rng.uniform(0.9, 1.1) + (u * math.cos(t) + v * math.sin(t)) * rng.uniform(0.4, 0.8))        # and a slanting cut across it
    s = crisp
    f = -np.log(sum(np.exp(-s * np.clip(q, -1.5, 3)) for q in faces)) / s          # the lowest of them all, rounded
    f = np.clip(f, 0, 1.2)
    on = f > 0.02
    if not on.any():
        return False
    if strip[a0:a1, b0:b1][on].min() < 0.3:                   # never a corner of one in K1's open way
        return False
    if (used[a0:a1, b0:b1] & on).sum() > spare * on.sum():
        return False
    h = min(dia * high, (float((foot[on]).min()) - KEEP) * 0.92, HMAX - 0.05)      # (0.92: the grain on it goes a little higher)
    if h < 0.05 or (dia > 1.0 and h < dia * 0.12) or room <= 0:
        return False
    f = f * h
    f = f * (1 + 0.05 * grain[a0:a1, b0:b1] / max(dia, 1.0))
    top = on & (f > H[a0:a1, b0:b1])
    H[a0:a1, b0:b1] = np.where(top, f, H[a0:a1, b0:b1])
    tint.append((rng.uniform(0.72, 1.28) if pale == 1.0 else pale * rng.uniform(0.92, 1.08)) * (0.72 if dia < 0.9 else 1.0)); filmy.append(rng.uniform(0.15, 1.0) if pale == 1.0 else 1.0); warm.append(rng.uniform(-1, 1))
    which[a0:a1, b0:b1][top] = len(tint) - 1
    used[a0:a1, b0:b1] |= on & (f > 0.35 * h)
    return True


grain = noise(0.35, 41) * 0.7 + noise(0.16, 42) * 0.5
count = []
got = 0
for x, z, d, h in C['boulders']:
    ok = any(stone(x, z, d * k, h, 0.6, C['pale'], 20.0) for k in (1.0, 0.94, 0.88, 0.8))      # (a little smaller where it would touch the open way)
    got += ok
    if not ok:
        print('no room for the boulder at', x, z, ', %.1f m from the open way, %.1f m of water' % (strip[int((z - Z0) / CELL), int((x - X0) / CELL)], depth[int((z - Z0) / CELL), int((x - X0) / CELL)]))
count.append('boulders %d of %d' % (got, len(C['boulders'])))
area = float(inbed.sum()) * CELL * CELL
ii, jj = np.nonzero(bed > 0.2)
for small, large, many in C['stones']:
    want, got = int(area / 100 * many), 0
    for t in range(want * 4):
        if got >= want:
            break
        k = rng.integers(len(ii))
        i, j = ii[k], jj[k]
        dia = small + (large - small) * rng.random() ** 1.6
        if bed[i, j] < dia * 0.35 and rng.random() < 0.75:    # big ones well inside, small ones up to the edge
            continue
        if rng.random() > (0.3 + 0.7 * blocky[i, j] if large > 1.3 else 1.0 - 0.45 * blocky[i, j]):
            continue
        if dia < 2.0 and rng.random() > full[i, j]:           # Y4: (few of the small ones where the bed is thin)
            continue
        got += stone(xs[j], zs[i], dia, rng.uniform(0.32, 0.58), 0.30)
    count.append('%.1f to %.1f m: %d' % (small, large, got))
far, many, thins, most_ = C.get('loose', [3.0, 7, 1.1, 1.15])
loose = np.nonzero((bed < 0) & (bed > -far) & (free > 0.8) & wet & (depth > 1.45))      # single small stones on the sand beside a bed
for t in range(int(len(loose[0]) * CELL * CELL / 100 * many)):
    k = rng.integers(len(loose[0]))
    if rng.random() < math.exp(bed[loose[0][k], loose[1][k]] * thins):
        stone(xs[loose[1][k]], zs[loose[0][k]], 0.25 + (most_ - 0.25) * rng.random() ** 2.5, rng.uniform(0.3, 0.5), 0.1)
H = ndimage.gaussian_filter(H, 0.05 / CELL)

# ---- colour
sand_l = 1 + C['drift'] * (noise(9, 51) * 0.5 + noise(2.6, 52) * 0.35 + noise(0.7, 53) * 0.3) + 0.05 * noise(0.16, 54)
speck = noise(0.17, 55)                                       # shell grit and small pebbles, few, in drifts
sand_l -= 0.22 * step(2.1, 2.7, speck) * step(-0.2, 1.2, noise(4, 56))
col = np.array(C['sand'], np.float32) * sand_l[..., None]
weed_c = np.array(C['weed'], np.float32) * (1 + 0.55 * noise(0.2, 61) + 0.45 * noise(0.6, 62))[..., None].clip(0.25, 2.6)
# the ground of a bed: weed and small dark stones, thinning out raggedly at its edge
tuft = noise(0.9, 63) * 0.55 + noise(0.3, 64) * 0.45
under = step(-1.0, 0.7, bed + tuft * 1.0) * step(0.0, 1.0, free - 0.5 * np.abs(tuft)) * step(0.9, 1.5, depth)
if 'thin' in C:                                               # Y4: thin places show the sand between the tufts; and thin weed by itself on the sand beside a bed
    under *= np.clip(full + (1 - full) * step(-0.1, 0.9, tuft), 0, 1)
    out_, share = C['tufts']
    lone = step(-out_, -0.4, whole) * step(1.0 - share, 1.6 - share, noise(1.1, 73) * 0.6 + tuft * 0.7) * step(0.3, 1.4, free) * step(1.2, 1.9, depth)
    under = np.maximum(under, 0.8 * lone)
col = col * (1 - under[..., None]) + weed_c * under[..., None]
picture = np.asarray(Image.open(G + 'textures/rock_pebble.png').convert('L')).astype(np.float32) / 255
n = picture.shape[0]
a = 0.61                                                      # the stone's grain, turned, so that it lies along no line of the picture
u, v = XX * math.cos(a) - ZZ * math.sin(a), XX * math.sin(a) + ZZ * math.cos(a)
gr = picture[((v / 3.3) * n).astype(int) % n, ((u / 3.3) * n).astype(int) % n]
gr = (gr - gr.mean()) * 1.7 + 0.16 * noise(0.22, 67) + 0.12 * noise(0.45, 68)
T, Fi, W = np.array(tint, np.float32)[which], np.array(filmy, np.float32)[which], np.array(warm, np.float32)[which]
gz, gx = np.gradient(ndimage.gaussian_filter(H, 0.06 / CELL), CELL)
up = 1 / np.sqrt(1 + gx * gx + gz * gz)                       # 1 = lies level, 0 = stands upright
st = np.array(C['stone'], np.float32) * (np.stack([1 + 0.07 * W, 1 + 0 * W, 1 - 0.07 * W], -1)) * (T * (1 + gr + 0.10 * noise(0.5, 65)))[..., None]
fi = np.clip(Fi * step(0.45, 0.95, up) * step(-0.6, 1.4, noise(0.5, 66) * 0.7 + noise(0.2, 69) * 0.6), 0, 1) * 0.8
single = (which > 0) & (which <= got)                         # the big boulders: their tops are more ochre than green
film = np.where(single[..., None], np.array(C['top'], np.float32), np.array(C['film'], np.float32))
st = st * (1 - fi[..., None]) + film * (T * (1 + 0.8 * gr))[..., None] * fi[..., None]
foot = np.clip(flare * 12, 0, 1) * (which == 0)                 # K1's rocks below the water: pale, no dark ring round them
st = st * (1 - 0.93 * foot[..., None]) + col * (0.93 * foot)[..., None]
st *= np.where(which > 0, 0.62 + 0.38 * step(0.2, 0.9, up), 1.0)[..., None]          # sides see less of the sky
lean = up * (math.cos(math.radians(float(C['sun_tilt']))) - gz * math.sin(math.radians(float(C['sun_tilt']))))      # the sun stands in the south all day: the sides to the north are always darker
st *= np.where(which > 0, C['north'] + (1 - C['north']) * step(0.45, 0.95, lean), 1.0)[..., None]
cover = np.clip(np.maximum((which > 0) * 1.0, np.clip(flare * 12, 0, 1)), 0, 1)
cover = ndimage.gaussian_filter(cover.astype(np.float32), 0.035 / CELL)
col = col * (1 - cover[..., None]) + st * cover[..., None]
# the soft dark of gaps and stones' feet: how far the floor lies below what is round it, near and a little further
shut = np.clip(ndimage.gaussian_filter(H, 0.16 / CELL) - H, 0, None) * 3.2 + np.clip(ndimage.gaussian_filter(H, 0.45 / CELL) - H, 0, None) * 1.5 + np.clip(ndimage.gaussian_filter(H, 1.1 / CELL) - H, 0, None) * 0.5
dark = 1 - (1 - C['gap']) * (1 - np.exp(-1.9 * shut))
dark = np.where(flare > 0.02, np.maximum(dark, 0.93), dark)    # (not at the feet of the rocks that stand out)
col *= dark[..., None]

edge = np.minimum.reduce([XX - X0, X0 + SIZE - XX, ZZ - Z0, Z0 + SIZE - ZZ])
alpha = np.clip(edge / C['fade'], 0, 1) * (1 - step(C['deep_gone'][0], C['deep_gone'][1], depth + 0.8 * wob)) * wet
alpha = ndimage.gaussian_filter(alpha.astype(np.float32), 0.3 / CELL)
H = np.where(wet, H, 0)

# ---- light: from when until when the sun reaches each spot (half as fine), bent down at the water's surface
half = PX // 2
h2 = np.where((flare > 0.02) & (which == 0), 0, H).reshape(half, 2, half, 2).max(axis=(1, 3))
c2 = CELL * 2
TILT = math.radians(float(C['sun_tilt']))
STEPS = 25
lit = np.ones((STEPS, half, half), bool)
gi, gj = np.mgrid[0:half, 0:half].astype(np.float32)
for s in range(STEPS):
    a = math.pi * (s + 0.5) / STEPS
    d = np.array([math.cos(a), math.sin(a) * math.cos(TILT), math.sin(a) * math.sin(TILT)])
    flat = math.hypot(d[0], d[2])
    st_ = flat * C['shadow_long']
    tan = max(math.sqrt(max(1 - st_ * st_, 0.05)) / st_, 0.25)         # rise for each metre along, in the water
    dx, dz = d[0] / flat, d[2] / flat
    reach = HMAX / tan
    m = 1.2
    while m * c2 < reach:
        oth = ndimage.shift(h2, (-dz * m, -dx * m), order=1, mode='nearest')
        lit[s] &= oth < h2 + m * c2 * tan + 0.03
        m += max(1.0, m * 0.12)
best = np.argmax(np.where(lit, 1.0, 0.0) * (1.0 - np.abs((np.arange(STEPS) + 0.5) / STEPS - 0.5))[:, None, None], axis=0)      # the lit hour nearest to noon
none = ~lit.any(axis=0)
first = np.full((half, half), -0.1, np.float32); last = np.full((half, half), 1.1, np.float32)     # (never shut out: beyond both ends of the day)
before = np.zeros((half, half), bool)
for s in range(STEPS):
    shut_ = ~lit[s]
    first = np.where(shut_ & (s < best), (s + 1.0) / STEPS, first)
for s in range(STEPS - 1, -1, -1):
    last = np.where(~lit[s] & (s > best), s / STEPS, last)
first[none] = 0.5; last[none] = 0.5
first = ndimage.gaussian_filter(first, 0.6); last = ndimage.gaussian_filter(last, 0.6)
hz2, hx2 = np.gradient(ndimage.gaussian_filter(H, 0.07 / CELL).reshape(half, 2, half, 2).mean(axis=(1, 3)), c2)
calm = 1 - 0.9 * ((flare > 0.02) & (which == 0)).reshape(half, 2, half, 2).mean(axis=(1, 3))     # (nor a shaded side)
hx2 *= calm; hz2 *= calm
sl = lambda g: np.clip(0.5 + g / 5.0, 0, 1)                   # slopes up to 2.5 up for 1 along

Image.fromarray((np.dstack([np.clip(col, 0, 1), alpha]) * 255 + 0.5).astype(np.uint8), 'RGBA').save(G + 'kit/sea/%s_c.png' % NAME)
Image.fromarray((np.clip(H / HMAX, 0, 1) * 65535).astype(np.uint16)).save(G + 'kit/sea/%s_h.png' % NAME)
Image.fromarray((np.dstack([(first + 0.1) / 1.2, (last + 0.1) / 1.2, sl(hx2), sl(hz2)]) * 255 + 0.5).astype(np.uint8), 'RGBA').save(G + 'kit/sea/%s_s.png' % NAME)
json.dump({"rect": [X0, Z0, SIZE, SIZE], "hmax": HMAX, "stones": len(tint) - 1}, open(G + 'kit/sea/%s.json' % NAME, 'w'))
sh = (depth > 1.3) & (depth < 9)
print('; '.join(count), '| stones', len(tint) - 1, '| beds are %.0f%% of the floor between 1.3 and 9 m' % (100 * inbed[sh].mean()),
      '| nearest top to the surface %.2f m' % (depth - H)[(which > 0) & (H > 0.03)].min(), '| lit at noon %.0f%%' % (100 * lit[STEPS // 2].mean()))
if '--look' in sys.argv:                                      # a small picture to look at: the floor lit from noon, without water
    p = sys.argv[sys.argv.index('--look') + 1]
    n0 = np.dstack([-hx2, np.ones_like(hx2), -hz2]); n0 /= np.linalg.norm(n0, axis=2)[..., None]
    a = math.pi * 0.5
    sd = np.array([0, math.cos(TILT), math.sin(TILT)])
    l = np.clip((n0 * sd).sum(2), 0, 1) * ((first < 0.5) & (last > 0.5)) + 0.25
    cc = col.reshape(half, 2, half, 2, 3).mean(axis=(1, 3)) * l[..., None] / 1.1
    Image.fromarray((np.clip(cc, 0, 1) ** (1 / 1.6) * 255).astype(np.uint8)).save(p)
