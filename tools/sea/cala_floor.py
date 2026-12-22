"""SEA2 (roofs and shadows run, 17 Dec 2026; first tried on test/cala-sea): a piece of sea floor for Cala del Ceppo, as two pictures seen from
straight above, which the water shader shows as its floor there (shaders/water.gdshader, sea2_*):
  godot/kit/sea/cala_floor_c.png  colour (RGB) and how much of it shows (A: 0 at the edges, on land and
                                   in deep water, so it fades into the ordinary painted floor);
  godot/kit/sea/cala_floor_h.png  height above the plain sea floor (0 to HMAX metres, 16 bit).
Made from: the island's depth map with the wider shallows (capraia_sea1_floor.bin), the rocks of the Cala
model where they meet the sea (rocks.json, from tools/look_test/rocks_at_sea.py), and the game's own
pictures (rock_pebble.png for rock, Ground081 for pale gravel and sand, Ground063 for weed).
    python3 tools/sea/cala_floor.py   (after the game has written godot/kit/sea/cala_rocks.json with --dumprocks)
What is in it (Claude's picks, numbers below): boulders of 1 to 4 m, denser near the rocks and the sea wall
with open pale patches between; smaller stones; pale gravel; dark weed patches. No sun shadows in the colour
picture (the sun moves): the shader shades from the height picture. Boulders in shallow water are kept low,
so their tops stay at least KEEP metres under the surface and no boat sails through one."""
import json, sys, math, numpy as np
from PIL import Image
from scipy import ndimage

import os
HERE = os.path.dirname(os.path.abspath(__file__))
G = HERE + '/../../godot/'
X0, Z0, SIZE, PX = -20.8, -9.8, 153.6, 2048          # metres: the corner, the side; dots along a side (7.5 cm a dot: crisper than the test's 10 cm)
CELL = SIZE / PX
HMAX = 4.0                                          # metres of height for the whole range of the height picture
KEEP = 0.8                                          # boulder tops at least this far under the surface
FADE = 14.0                                         # metres at the square's edge where it fades out
DEEP_GONE = (9.0, 14.0)                             # and it fades out between these depths
rng = np.random.default_rng(23)

# the floor's depth, metres of water (+), from the 1 m depth map
F = np.fromfile(G + 'data/islands/capraia_sea1_floor.bin', dtype=np.float16).astype(np.float32).reshape(448, 448)
He = 224.0
xs = X0 + (np.arange(PX) + 0.5) * CELL
zs = Z0 + (np.arange(PX) + 0.5) * CELL
XX, ZZ = np.meshgrid(xs, zs)                         # row = z
depth = -ndimage.map_coordinates(F, [ZZ + He - 0.5, XX + He - 0.5], order=1)
wet = depth > 0.05

def noise(scale_m, seed):
    r = np.random.default_rng(seed).standard_normal((PX, PX)).astype(np.float32)
    f = ndimage.gaussian_filter(r, scale_m / CELL, mode='wrap')
    return f / (f.std() + 1e-9)

# where the coast is: metres from the nearest dry dot
coast = ndimage.distance_transform_edt(wet) * CELL
# the rocks of the model where they meet the sea, as a mask of their footprint
ROCKS = json.load(open(G + 'kit/sea/cala_rocks.json'))['rocks']     # K1's rocks (scripts/sea_rocks.gd), every one, cleared or not
rock_mask = np.zeros((PX, PX), bool)
for r in ROCKS:
    rr = r['s'] * 0.42
    d2 = (XX - r['x']) ** 2 + (ZZ - r['z']) ** 2
    rock_mask |= d2 < rr * rr
near_rock = ndimage.distance_transform_edt(~rock_mask) * CELL

# how crowded the boulders are: near the rocks and the coast (sea wall), with open patches between
open_n = noise(9.0, 1)
crowd = np.clip(1.0 - coast / 22.0, 0, 1) * 0.6 + np.clip(1.0 - near_rock / 10.0, 0, 1) * 0.9 + np.clip(open_n * 0.35, -0.5, 0.5)
# 22 Dec 2026 (Adam: too many rocks, it looks as if no gozzo could land): fewer boulders all over, and an open pale floor in
# front of the beach (sea_rocks.json "clear": x, z, radius)
crowd = crowd * 0.7
beach = np.zeros((PX, PX), np.float32)
for sp in json.load(open(G + 'data/sea_rocks.json'))['spots']:
    for cx, cz, cr in sp.get('clear', []):
        beach = np.maximum(beach, np.clip((cr + 6.0 - np.hypot(XX - cx, ZZ - cz)) / 14.0, 0, 1))
crowd = np.clip(crowd * (1 - 0.92 * beach), 0, 1) * wet

# height: rocks of the model carried on down to the floor, then boulders, then small stones
H = np.zeros((PX, PX), np.float32)
# the model's rocks reach up to the surface, flaring out as they go down
flare = np.clip(1.0 - near_rock / 2.6, 0, 1) ** 1.6           # 22 Dec: gentler (was 1.6 m): no dark ring round each rock
H = np.maximum(H, np.where(wet, np.maximum(depth - 0.05, 0) * flare, 0))   # the rocks carry on below the water, up to it

def dome(cx, cz, r, h, squash, ang, rough_seed):
    """one boulder: a lumpy dome r metres across its long half, h high"""
    k = int(math.ceil(r * 1.3 / CELL)) + 2
    i0 = int((cz - Z0) / CELL); j0 = int((cx - X0) / CELL)
    a0, a1 = max(i0 - k, 0), min(i0 + k, PX); b0, b1 = max(j0 - k, 0), min(j0 + k, PX)
    if a0 >= a1 or b0 >= b1:
        return None
    zz = zs[a0:a1, None] - cz; xx = xs[None, b0:b1] - cx
    ca, sa = math.cos(ang), math.sin(ang)
    u = (xx * ca + zz * sa) / r; v = (-xx * sa + zz * ca) / (r * squash)
    th = np.arctan2(v, u)
    lump = 1.0 + 0.12 * np.sin(3 * th + rough_seed) + 0.07 * np.sin(5 * th + rough_seed * 1.7) + 0.05 * np.sin(8 * th + rough_seed * 2.3)
    q = np.sqrt(u * u + v * v) / lump
    d = np.clip(1.0 - q * q, 0, 1)
    return (slice(a0, a1), slice(b0, b1)), h * d ** 0.4      # steeper sides than the test's 0.55: crisper edges

tops = []                                            # per boulder: (slice, its height field, tint)
area = SIZE * SIZE
n_try = 15000
for t in range(n_try):
    cx = X0 + rng.uniform(0, SIZE); cz = Z0 + rng.uniform(0, SIZE)
    i = min(int((cz - Z0) / CELL), PX - 1); j = min(int((cx - X0) / CELL), PX - 1)
    if not wet[i, j] or rock_mask[i, j]:
        continue
    c = crowd[i, j]
    big = rng.random() < 0.5
    if rng.random() > c * (0.7 if big else 1.0):
        continue
    dia = rng.uniform(1.0, 4.0) if big else rng.uniform(0.25, 0.9)
    r = dia * 0.5
    h = r * rng.uniform(0.45, 0.8)
    h = min(h, max(depth[i, j] - KEEP, 0.05))        # never closer than KEEP to the surface
    if depth[i, j] > DEEP_GONE[1]:
        continue
    res = dome(cx, cz, r, h, rng.uniform(0.6, 0.95), rng.uniform(0, math.pi), rng.uniform(0, 6))
    if res is None:
        continue
    sl, f = res
    H[sl] = np.maximum(H[sl], f)
    tops.append((sl, f, rng.uniform(0.75, 1.15), rng.random() < 0.45))

# pale gravel and small stones in the open patches, weed patches elsewhere
grav = np.clip((open_n - 0.35) * 1.6, 0, 1) * wet
weed_n = noise(4.0, 3) * 0.7 + noise(1.2, 4) * 0.3
weed = np.clip((weed_n - 0.25) * 4.0, 0, 1) * np.clip((depth - 1.2) / 1.5, 0, 1) * (1 - grav) * (1 - 0.7 * beach) * wet
pebl = np.clip(noise(0.06, 5) * 0.5, -1, 1)
H += np.where(wet, grav * np.clip(pebl, 0, None) * 0.05, 0)

# colour: the game's own pictures, laid at their in-game sizes
def tex(name, tile_m):
    im = np.asarray(Image.open(G + 'textures/' + name).convert('RGB')).astype(np.float32) / 255.0
    n = im.shape[0]
    ii = ((ZZ / tile_m) * n).astype(int) % n; jj = ((XX / tile_m) * n).astype(int) % n
    return im[ii, jj]
sand = tex('Ground081_c.jpg', 4.0)
rockt = tex('rock_pebble.png', 3.0)
weedt = tex('Ground063_c.jpg', 3.0)
pale = sand * np.array([1.18, 1.14, 1.04]) + 0.06
base = sand * np.array([0.92, 0.90, 0.82])
col = base * (1 - grav[..., None]) + pale * grav[..., None]
wcol = weedt * np.array([0.42, 0.55, 0.30])
col = col * (1 - weed[..., None] * 0.85) + wcol * (weed[..., None] * 0.85)
# boulders: rock picture, a tint each, some with weed on their tops
bmask = np.zeros((PX, PX), np.float32); btint = np.ones((PX, PX), np.float32); bweed = np.zeros((PX, PX), np.float32)
for sl, f, tint, wtop in tops:
    m = (f > 0.02).astype(np.float32)
    newer = m > bmask[sl]
    bmask[sl] = np.maximum(bmask[sl], m)
    btint[sl] = np.where(newer, tint, btint[sl])
    if True:
        bweed[sl] = np.maximum(bweed[sl], np.clip((f / (f.max() + 1e-6) - 0.35) * 2.0, 0, 1) * m * (1.0 if wtop else 0.6))
rmask = np.clip(np.maximum(bmask, (flare > 0.05) * 1.0), 0, 1)
lum = (rockt.mean(axis=2) - rockt.mean()) * 1.4 + 0.5 + noise(0.5, 6) * 0.06
rcol = np.clip(lum, 0.15, 1.0)[..., None] * np.array([0.86, 0.83, 0.70]) * btint[..., None]    # pale grey-brown stone, the picture's grain only
film = np.array([0.62, 0.66, 0.36])                                        # a yellow-green film of algae on the tops, as in the target
rcol = rcol * (1 - bweed[..., None] * 0.55) + (rcol * film * 1.25) * (bweed[..., None] * 0.55)
col = col * (1 - rmask[..., None]) + rcol * rmask[..., None]
# soft dark where a boulder meets the floor (ambient, not the sun's shadow)
ao = ndimage.gaussian_filter(H, 0.22 / CELL) - H
col *= np.clip(1.0 - np.clip(ao, 0, None) * np.where(flare > 0.05, 0.5, 1.6), 0.7, 1)[..., None]   # less dark at the rocks' feet

# how much shows: none on land, at the square's edge or in deep water
edge = np.minimum.reduce([XX - X0, X0 + SIZE - XX, ZZ - Z0, Z0 + SIZE - ZZ])
alpha = np.clip(edge / FADE, 0, 1) * (1 - np.clip((depth - DEEP_GONE[0]) / (DEEP_GONE[1] - DEEP_GONE[0]), 0, 1)) * wet
alpha = ndimage.gaussian_filter(alpha, 0.3 / CELL)
H = np.where(wet, H, 0)

rgba = np.dstack([np.clip(col, 0, 1), alpha]) * 255
Image.fromarray(rgba.astype(np.uint8), 'RGBA').save(G + 'kit/sea/cala_floor_c.png')
Image.fromarray((np.clip(H / HMAX, 0, 1) * 65535).astype(np.uint16)).save(G + 'kit/sea/cala_floor_h.png')
json.dump({"rect": [X0, Z0, SIZE, SIZE], "hmax": HMAX, "boulders": len(tops)}, open(G + 'kit/sea/cala_floor.json', 'w'))
print('boulders', len(tops), 'rock footprint dots', int(rock_mask.sum()), 'wet share %.2f' % wet.mean(), 'highest %.2f m' % H.max())
