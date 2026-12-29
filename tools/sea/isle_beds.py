"""V13 (26 Dec 2026): dark beds of stone and weed with lanes of pale sand on the sea floor of every shore but Cala's own square (that one: cala_beds.py).
    python3 tools/sea/isle_beds.py            reads godot/data/sea_beds.json -> isles; about 1 minute; the same numbers give the same pictures
    python3 tools/sea/isle_beds.py --look DIR also small pictures to look at, without water
An island is far too large for a picture like Cala's (7.5 cm a dot). So there are two things in its place, and the sea's shader puts them together:
  godot/kit/sea/isle_stones_c.png / _s.png   ONE piece of stony floor that repeats without a seam: colour and, in the fourth channel, height (0 to hmax metres);
                                   and its light, laid out like cala_beds_s.png (from when and until when the sun reaches a spot; the slope east and south)
  godot/data/islands/<name>_beds.bin   a coarse plan of each island, a square a metre, laid out exactly like <name>_floor.bin; two bytes a square:
                                   how high the sand lies over the stony floor (0 = all stones bare, up to `buried` = only sand, 255 = a lane or a landing beach:
                                   sand and no weed), and how much weed stands between the stones (0 to 255).
So big stones at a bed's edge stick out of the sand half buried, and the edge is never a cut line.
Where the lanes lie: at every beach where the game would draw a gozzo up (the rule of data/mooring.json -> beach), straight out to deep water, and wider at a
town's own cove."""
import json, math, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
G = HERE + '/../../godot/'
ALL = json.load(open(G + 'data/sea_beds.json'))
C, I = ALL['cala'], ALL['isles']
BEACH = json.load(open(G + 'data/mooring.json'))['beach']
SEA = json.load(open(G + 'data/sea.json'))
LOOK = sys.argv[sys.argv.index('--look') + 1] if '--look' in sys.argv else ''


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def noise(n, cell, scale_m, seed, wrap=False):
    """soft noise, about scale_m metres from a hill to a hollow, middle 0, spread 1"""
    f = ndimage.gaussian_filter(np.random.default_rng(seed).standard_normal((n, n)), scale_m / cell / 2.2, mode='wrap' if wrap else 'reflect')
    return ((f - f.mean()) / (f.std() + 1e-9)).astype(np.float32)


# ------------------------------------------------------------------ the piece of stony floor
def stones():
    T = I['tile']
    N, SIZE, HMAX = int(T['dots']), float(T['metres']), float(T['hmax'])
    CELL = SIZE / N
    rng = np.random.default_rng(T['seed'])
    ns = lambda s, k: noise(N, CELL, s, k, True)
    grain = ns(0.35, 41) * 0.7 + ns(0.16, 42) * 0.5
    H = np.zeros((N, N), np.float32)
    which = np.zeros((N, N), np.int32)
    used = np.zeros((N, N), bool)
    tint, filmy, warm, big = [1.0], [0.0], [0.0], [0.0]

    def stone(cx, cz, dia, high, spare, pale, crisp):
        """cala_beds.py's boulder (a block cut by slanting faces, its corners rounded), going on at the other side where it leaves the piece"""
        r = dia * 0.5
        k = int(math.ceil(r * 1.25 / CELL)) + 2
        i, j = int(cz / CELL), int(cx / CELL)
        a = np.arange(i - k, i + k); b = np.arange(j - k, j + k)
        at = np.ix_(a % N, b % N)
        xx, zz = np.meshgrid((b + 0.5) * CELL - cx, (a + 0.5) * CELL - cz)
        turn, squash = rng.uniform(0, math.pi), rng.uniform(0.66, 0.95)
        u = (xx * math.cos(turn) + zz * math.sin(turn)) / r
        v = (-xx * math.sin(turn) + zz * math.cos(turn)) / (r * squash)
        n = int(rng.integers(5, 9))
        faces, base = [], rng.uniform(0, 6.28)
        for m in range(n):
            t = base + 6.2832 * (m + rng.uniform(-0.3, 0.3)) / n
            faces.append((rng.uniform(0.86, 1.05) - (u * math.cos(t) + v * math.sin(t))) * (0.9 + 2.6 * rng.random() ** 1.4))
        t = rng.uniform(0, 6.28)
        faces.append(rng.uniform(0.82, 1.0) + (u * math.cos(t) + v * math.sin(t)) * rng.uniform(0.15, 0.6))
        t = rng.uniform(0, 6.28)
        faces.append(rng.uniform(0.9, 1.1) + (u * math.cos(t) + v * math.sin(t)) * rng.uniform(0.4, 0.8))
        f = np.clip(-np.log(sum(np.exp(-crisp * np.clip(q, -1.5, 3)) for q in faces)) / crisp, 0, 1.2)
        on = f > 0.02
        if (used[at] & on).sum() > spare * on.sum():
            return False
        h = min(dia * high, HMAX - 0.1)
        f = f * h * (1 + 0.05 * grain[at] / max(dia, 1.0))
        old = H[at]
        top = on & (f > old)
        H[at] = np.where(top, f, old)
        tint.append((rng.uniform(0.72, 1.28) if pale == 1.0 else pale * rng.uniform(0.85, 1.1)) * (0.72 if dia < 0.9 else 1.0))
        filmy.append(rng.uniform(0.15, 1.0) if pale == 1.0 else 1.0); warm.append(rng.uniform(-1, 1)); big.append(1.0 if dia >= 2.2 else 0.0)
        w = which[at]; w[top] = len(tint) - 1; which[at] = w
        used[at] |= on & (f > 0.35 * h)
        return True

    blocky = step(-0.6, 0.6, ns(7.0, 35))                     # here mostly blocks, there mostly weed with small stones in it
    count = []
    for small, large, many in T['stones']:
        want, got = int(SIZE * SIZE / 100 * many), 0
        for t in range(want * 5):
            if got >= want:
                break
            x, z = rng.random(2) * SIZE
            here = blocky[int(z / CELL) % N, int(x / CELL) % N]
            if rng.random() > (0.25 + 0.75 * here if large > 1.3 else 1.0 - 0.4 * here):
                continue
            lit_one = small >= 2.0
            got += stone(x, z, small + (large - small) * rng.random() ** 1.5, rng.uniform(0.38, 0.6), 0.3, C['pale'] if lit_one and rng.random() < T['pale_share'] else 1.0, 20.0 if lit_one else 11.0)
        count.append('%.1f to %.1f m: %d' % (small, large, got))
    H = ndimage.gaussian_filter(H, 0.05 / CELL, mode='wrap')
    tuft = ns(0.9, 63) * 0.55 + ns(0.3, 64) * 0.45            # the weedy ground between them goes up and down a little too, so that sand buries it raggedly
    H = np.maximum(H, np.clip(0.10 + 0.07 * tuft, 0.01, 0.35)).astype(np.float32)
    # colour: as in cala_beds.py
    col = np.array(C['weed'], np.float32) * (1 + 0.55 * ns(0.2, 61) + 0.45 * ns(0.6, 62))[..., None].clip(0.25, 2.6)
    picture = np.asarray(Image.open(G + 'textures/rock_pebble.png').convert('L')).astype(np.float32) / 255
    n = picture.shape[0]
    q = (np.arange(N) + 0.5) / N * round(SIZE / 3.3)          # (a whole number of times across the piece, or it would show a seam)
    gr = picture[(q * n).astype(int) % n][:, (q * n).astype(int) % n]
    gr = (gr - gr.mean()) * 1.7 + 0.16 * ns(0.22, 67) + 0.12 * ns(0.45, 68)
    Ti, Fi, W, B = (np.array(a, np.float32)[which] for a in (tint, filmy, warm, big))
    pad = lambda f: np.pad(f, 4, mode='wrap')
    gz, gx = np.gradient(pad(ndimage.gaussian_filter(H, 0.06 / CELL, mode='wrap')), CELL)
    gz, gx = gz[4:-4, 4:-4], gx[4:-4, 4:-4]
    up = 1 / np.sqrt(1 + gx * gx + gz * gz)
    st = np.array(C['stone'], np.float32) * (np.stack([1 + 0.07 * W, 1 + 0 * W, 1 - 0.07 * W], -1)) * (Ti * (1 + gr + 0.10 * ns(0.5, 65)))[..., None]
    fi = np.clip(Fi * step(0.45, 0.95, up) * step(-0.6, 1.4, ns(0.5, 66) * 0.7 + ns(0.2, 69) * 0.6), 0, 1) * 0.8
    film = np.where((B > 0.5)[..., None], np.array(C['top'], np.float32), np.array(C['film'], np.float32))
    st = st * (1 - fi[..., None]) + film * (Ti * (1 + 0.8 * gr))[..., None] * fi[..., None]
    tilt = math.radians(float(C['sun_tilt']))
    lean = up * (math.cos(tilt) - gz * math.sin(tilt))
    st *= ((0.62 + 0.38 * step(0.2, 0.9, up)) * (C['north'] + (1 - C['north']) * step(0.45, 0.95, lean)))[..., None]
    cover = ndimage.gaussian_filter((which > 0).astype(np.float32), 0.035 / CELL, mode='wrap')
    col = col * (1 - cover[..., None]) + st * cover[..., None]
    blur = lambda m: ndimage.gaussian_filter(H, m / CELL, mode='wrap')
    shut = np.clip(blur(0.16) - H, 0, None) * 3.2 + np.clip(blur(0.45) - H, 0, None) * 1.5 + np.clip(blur(1.1) - H, 0, None) * 0.5
    col *= (1 - (1 - C['gap']) * (1 - np.exp(-1.9 * shut)))[..., None]
    # light: from when until when the sun reaches each spot (half as fine), as in cala_beds.py
    half = N // 2
    h2 = H.reshape(half, 2, half, 2).max(axis=(1, 3)); c2 = CELL * 2
    STEPS = 25
    lit = np.ones((STEPS, half, half), bool)
    for s in range(STEPS):
        a = math.pi * (s + 0.5) / STEPS
        d = (math.cos(a), math.sin(a) * math.cos(tilt), math.sin(a) * math.sin(tilt))
        flat = math.hypot(d[0], d[2]); s_ = flat * C['shadow_long']
        tan = max(math.sqrt(max(1 - s_ * s_, 0.05)) / s_, 0.25)
        m = 1.2
        while m * c2 < HMAX / tan:
            oth = ndimage.shift(h2, (-d[2] / flat * m, -d[0] / flat * m), order=1, mode='grid-wrap')
            lit[s] &= oth < h2 + m * c2 * tan + 0.03
            m += max(1.0, m * 0.12)
    best = np.argmax(np.where(lit, 1.0, 0.0) * (1.0 - np.abs((np.arange(STEPS) + 0.5) / STEPS - 0.5))[:, None, None], axis=0)
    first = np.full((half, half), -0.1, np.float32); last = np.full((half, half), 1.1, np.float32)
    for s in range(STEPS):
        first = np.where(~lit[s] & (s < best), (s + 1.0) / STEPS, first)
    for s in range(STEPS - 1, -1, -1):
        last = np.where(~lit[s] & (s > best), s / STEPS, last)
    none = ~lit.any(axis=0); first[none] = 0.5; last[none] = 0.5
    first = ndimage.gaussian_filter(first, 0.6, mode='wrap'); last = ndimage.gaussian_filter(last, 0.6, mode='wrap')
    s2 = lambda g: np.clip(0.5 + g.reshape(half, 2, half, 2).mean(axis=(1, 3)) / 5.0, 0, 1)
    Image.fromarray((np.dstack([np.clip(col, 0, 1), np.clip(H / HMAX, 0, 1)]) * 255 + 0.5).astype(np.uint8), 'RGBA').save(G + 'kit/sea/isle_stones_c.png')
    Image.fromarray((np.dstack([(first + 0.1) / 1.2, (last + 0.1) / 1.2, s2(gx), s2(gz)]) * 255 + 0.5).astype(np.uint8), 'RGBA').save(G + 'kit/sea/isle_stones_s.png')
    print('the piece of floor:', '; '.join(count), '| mean height %.2f m, highest %.2f' % (H.mean(), H.max()), '| lit at noon %.0f%%' % (100 * lit[STEPS // 2].mean()))
    return col, H


# ------------------------------------------------------------------ the plan of each island
def plan(name, number):
    P = I['plan']
    rules = json.load(open(G + 'data/islands/%s.json' % name))
    path = G + 'data/islands/%s%s_floor.bin' % (name, '_sea1' if os.path.exists(G + 'data/islands/%s_sea1_floor.bin' % name) else '')
    F = np.fromfile(path, dtype='<f2').astype(np.float32)
    n = int(round(math.sqrt(F.size))); F = F.reshape(n, n)
    depth = -F
    xs = np.arange(n) + 0.5 - n / 2                           # metres from the island's own middle
    XX, ZZ = np.meshgrid(xs, xs)
    ns = lambda s, k: noise(n, 1.0, s, 1000 * (number + 1) + k + int(P['seed']))
    wet = depth > 0.05
    out_d, (ni, nj) = ndimage.distance_transform_edt(wet, return_indices=True)       # metres from the land, and which land
    # beaches a gozzo can be drawn up on: the game's own rule (scripts/mooring.gd, _find_beach)
    gx = (np.roll(F, -3, 1) - np.roll(F, 3, 1)) / 6.0; gz = (np.roll(F, -3, 0) - np.roll(F, 3, 0)) / 6.0
    sl = np.hypot(gx, gz)
    ok = (np.abs(F - BEACH['height']) < 0.5) & (sl > BEACH['slope'][0]) & (sl < BEACH['slope'][1])
    bi, bj = np.nonzero(ok)
    dx, dz = -gx[bi, bj] / sl[bi, bj], -gz[bi, bj] / sl[bi, bj]
    launch = np.zeros(len(bi), bool)
    for m in range(2, int(BEACH['front']) + 1):
        launch |= ndimage.map_coordinates(F, [bi + dz * m, bj + dx * m], order=1, mode='nearest') < -0.45
    land = np.zeros((n, n), bool); land[bi[launch], bj[launch]] = True
    dirs = {(i, j): (x, z) for i, j, x, z in zip(bi[launch], bj[launch], dx[launch], dz[launch])}
    lab, many = ndimage.label(ndimage.binary_dilation(land, iterations=2))
    sites = [s['at'] for s in rules.get('sites', {}).values()]
    lane_d = np.full((n, n), 1e3, np.float32)                 # metres from the edge of a lane, under 0 in it
    beachy = np.zeros((n, n), bool)
    lanes = []
    for b in range(1, many + 1):
        pts = np.argwhere(land & (lab == b))
        if len(pts) < 6:
            continue
        run = np.hypot(*(pts.max(0) - pts.min(0)))
        if run < P['beach_least']:
            continue
        beachy |= land & (lab == b)
        # its lanes: the first at its middle (or before a town's own cove), the others `every` metres on
        spots = []
        order = sorted(pts.tolist(), key=lambda p: min([1e3] + [math.hypot(xs[p[1]] - s[0], xs[p[0]] - s[1]) for s in sites if math.hypot(xs[p[1]] - s[0], xs[p[0]] - s[1]) < 45])
                       + 0.01 * math.hypot(p[0] - pts[:, 0].mean(), p[1] - pts[:, 1].mean()))
        for p in order:
            if all(math.hypot(p[0] - q[0], p[1] - q[1]) >= P['every'] for q in spots):
                spots.append(p)
        for p in spots:
            near = [dirs[tuple(q)] for q in pts.tolist() if math.hypot(q[0] - p[0], q[1] - p[1]) < 9 and tuple(q) in dirs]
            vx, vz = np.mean(near, axis=0); k = math.hypot(vx, vz)
            if k < 0.2:
                continue
            vx, vz = vx / k, vz / k
            town = any(math.hypot(xs[p[1]] - s[0], xs[p[0]] - s[1]) < 45 for s in sites) and not any(l[4] and math.hypot(l[0] - xs[p[1]], l[1] - xs[p[0]]) < 45 for l in lanes)
            hw = P['lane'][1] if town else P['lane'][0]
            x, z = xs[p[1]], xs[p[0]]
            lanes.append((x, z, vx, vz, town))
            along = (XX - x) * vx + (ZZ - z) * vz
            wind = P['wind'] * np.sin(along / 9.0 + 2.1 * len(lanes)) * step(4, 14, along)       # it winds a little on its way out
            across = np.abs(-(XX - x) * vz + (ZZ - z) * vx + wind)
            lane_d = np.minimum(lane_d, np.where((along > -4) & (along < 60), across - hw * (1 + 0.12 * np.clip(along, 0, 30) / 10), 1e3))
    front = ndimage.distance_transform_edt(~beachy) if beachy.any() else np.full((n, n), 1e3)
    free = np.minimum(lane_d, front - P['front']) + 0.9 * ns(3.0, 11) + 0.5 * ns(1.4, 12) - 0.3
    # the beds
    steep = np.clip(ndimage.gaussian_filter(np.where(wet, 0, np.clip(sl, 0, 1.5)), 2.5) / np.maximum(ndimage.gaussian_filter((~wet).astype(np.float32), 2.5), 0.05), 0, 1.5)
    steep = ndimage.gaussian_filter(steep[ni, nj], 3)         # how steep the shore nearest to this spot is: rock goes on under the water
    b = ns(P['size'] * 2.0, 21) * 0.75 + ns(P['size'] * 0.75, 22) * 0.4
    share = P['share'][0] + (P['share'][1] - P['share'][0]) * step(0.25, 0.7, steep)
    levels = np.quantile(b[wet], np.linspace(0, 1, 101))
    bed = (b - np.interp(1 - share, np.linspace(0, 1, 101), levels)) * P['size'] * 0.5       # about metres inside a bed's edge
    D = P['depth']
    bed = np.minimum(bed, free)
    bed -= (1 - step(D[0], D[1], depth)) * 40 + step(D[2], D[3], depth) * 40
    level = P['buried'] * step(-P['edge'] * 0.6, P['edge'] * 0.4, -bed)                      # 0 = all bare, buried = all sand
    x0, z0, size = C['square']
    if number == 0:                                           # Cala's own square has its own picture: none of these in it, and none that is cut off at its edge
        inside = np.minimum.reduce([XX - x0, x0 + size - XX, ZZ - z0, z0 + size - ZZ])
        level = np.maximum(level, P['buried'] * step(-5.0, -1.0, inside))
    level[~wet] = P['buried']
    weed = 0.5 + 0.38 * ns(11.0, 31) + 0.22 * ns(4.0, 32) - 0.35 * step(0.35, 0.9, steep)
    weed = np.clip(weed, 0, 1) * step(1.8, 3.0, depth)
    r = np.clip(level / P['buried'], 0, 1) * 200
    r = np.where((free < 0) & wet, np.maximum(r, 200 + 55 * step(0.0, 1.5, -free)), r)
    np.dstack([r + 0.5, weed * 255 + 0.5]).astype(np.uint8).tofile(G + 'data/islands/%s_beds.bin' % name)
    seen = (depth > D[1]) & (depth < 8) & ((np.abs(XX) < 1e9) if number else ~((XX > x0) & (XX < x0 + size) & (ZZ > z0) & (ZZ < z0 + size)))
    print('%s: %d lanes (%d at a town\'s cove), %d landing squares; stones are %.0f%% of the floor between %.1f and 8 m, %.0f%% off steep shores; in a lane %.0f%%'
          % (name, len(lanes), sum(l[4] for l in lanes), beachy.sum(), 100 * (r[seen] < 100).mean(), D[1], 100 * (r[seen & (steep > 0.6)] < 100).mean(), 100 * (free[seen] < 0).mean()))
    if LOOK:
        c = np.zeros((n, n, 3), np.float32)
        c[:] = np.where(wet[..., None], np.stack([0.75 - depth / 30, 0.8 - depth / 40, 0.8 - depth / 60], -1), np.array([0.5, 0.42, 0.25]))
        k = np.where(wet, 1 - np.clip(r / 200, 0, 1), 0)[..., None]
        c = c * (1 - k) + k * np.stack([0.15 + 0 * weed, 0.12 + 0.25 * weed, 0.1 + 0 * weed], -1)
        c[beachy] = (1, 0.2, 0.1)
        c = np.where(((free < 0) & wet & (depth < 14))[..., None], c * 0.6 + np.array([0.4, 0.4, 0.1]), c)
        Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).resize((n * 2, n * 2), 0).save(LOOK + '/%s_beds.png' % name)


if __name__ == '__main__':
    if '--plan' not in sys.argv:
        col, H = stones()
        if LOOK:
            two = np.tile(np.clip(col, 0, 1) ** (1 / 1.8), (2, 2, 1))       # (four side by side: is there a seam?)
            Image.fromarray((two * 255).astype(np.uint8)).resize((1024, 1024), Image.LANCZOS).save(LOOK + '/stones.png')
    only = [a[7:] for a in sys.argv if a.startswith('--only=')]                       # CT1: the other lands (data/lands.json) come after the four; --only=<name>: that one alone
    names = [one['name'] for one in SEA['islands']] + list(json.load(open(G + 'data/lands.json'))['other'])
    for number, name in enumerate(names):
        if not only or name in only:
            plan(name, number)
