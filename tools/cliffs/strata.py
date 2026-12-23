"""D1 (plots, checks and cliffs run): the pattern of the rock's slabs and cracks, one tile that repeats.

u runs across the beds, t along them (both metres). The rock is split the way rock splits: a few long cracks first, then each piece
again and again, mostly along the beds, sometimes across, and every new crack stops at the older ones. Each piece keeps a flat face
of its own, standing out or back a little and leaning a little. Some pieces are split thin, like slate.

The same tile is used twice, so that shape and picture always agree: make_cliffs.py pushes the rock out by its heights, and
shaders/cliff_solid.gdshader draws its fine edges, cracks and tones. Numbers: data/cliff_look.json solid.slabs.
"""
import numpy as np
from scipy.ndimage import gaussian_filter, gaussian_filter1d


def noise(rng, shape, sig):
    """Smooth noise that repeats at the edges, spread 1; sig = its size in points down and across."""
    n = gaussian_filter(rng.standard_normal(shape), sig, mode='wrap')
    n -= n.mean()
    return n / (n.std() + 1e-12)


def noise1(rng, n, sig):
    a = gaussian_filter1d(rng.standard_normal(n), sig, mode='wrap')
    a -= a.mean()
    return a / (a.std() + 1e-12)


class Tile:
    def __init__(s, B):
        s.B = B
        s.rng = np.random.default_rng(int(B['seed']))
        s.U, s.T = float(B['size'][0]), float(B['size'][1])
        s.nu, s.nt = int(B['points'][0]), int(B['points'][1])
        s.px = s.U / s.nu
        sh = (s.nt, s.nu)
        tt, uu = np.meshgrid((np.arange(s.nt) + 0.5) * s.T / s.nt, (np.arange(s.nu) + 0.5) * s.px, indexing='ij')
        s.uu, s.tt = uu.ravel(), tt.ravel()
        s.tu = s.tt.copy()                                          # t counted on past the tile's end, so that a long piece is one piece
        p = s.px
        r = s.rng
        W = float(B['wander'])
        s.wan = (0.20 * noise(r, sh, (4.0 / p, 1.6 / p)) + 0.075 * noise(r, sh, (1.0 / p, 0.6 / p)) + 0.012 * noise(r, sh, (0.3 / p, 0.25 / p))).ravel() * W
        s.op = noise(r, sh, (2.6 / p, 1.2 / p)).ravel()              # where cracks gape and where they close
        # a break across the beds does not run straight: it steps from one bed to the next
        k = noise(r, sh, (1.6 / p, 0.8 / p))
        s.steps = (gaussian_filter(np.round(k * 1.3) / 1.3, 0.06 / p, mode='wrap') * 0.42 + 0.05 * noise(r, sh, (0.5 / p, 0.3 / p)) + 0.02 * noise(r, sh, (0.15 / p, 0.12 / p))).ravel()
        s.H = np.zeros(s.nu * s.nt)
        s.crack = np.zeros(s.nu * s.nt)
        s.tone = np.zeros(s.nu * s.nt)
        s.rough = np.zeros(s.nu * s.nt)

    def local(s, idx, c):
        return s.uu[idx] - c[0], s.tu[idx] - c[1]

    def centre(s, idx, c):
        du, dt = s.local(idx, c)
        return (c[0] + 0.5 * (du.min() + du.max()), c[1] + 0.5 * (dt.min() + dt.max())), np.ptp(du), np.ptp(dt)

    def cut(s, idx, c, phi, at, gape, wide, much=1.0):
        """Split a piece along a line whose normal leans phi from u. Returns the two halves. much: 1 a great crack, 0 a hair."""
        B = s.B
        du, dt = s.local(idx, c)
        n = (np.cos(phi), np.sin(phi))
        d = du * n[0] + dt * n[1] - at + (s.wan[idx] if abs(phi) < 0.8 else s.steps[idx])
        o = np.clip(gape + 0.38 * s.op[idx], 0.0, 1.0) * much
        w = wide[0] + (wide[1] - wide[0]) * o
        s.crack[idx] = np.maximum(s.crack[idx], np.exp(-(d / w) ** 2) * (0.10 + 0.25 * much + 0.65 * o))
        return idx[d < 0], idx[d >= 0], d

    def face(s, idx, c, wide, much):
        """Give a new piece a face of its own: how far it stands out, and a lean across and along."""
        B = s.B
        r = s.rng
        du, dt = s.local(idx, c)
        k = min(1.0, wide / 2.5)
        a = r.normal(0, B['out']) * (0.35 + 0.65 * k) * much
        lu = r.normal(0, B['lean'][0]) * (1.6 - 0.6 * k) * much
        lt = r.normal(0, B['lean'][1]) * (1.6 - 0.6 * k) * much
        h = a + lu * du + lt * dt
        lim = 0.9 * max(0.25, k)
        s.H[idx] += lim * np.tanh(h / lim)
        s.tone[idx] = s.tone[idx] * (1 - 0.4 * much) + r.normal(0, 1.0) * 0.7 * much

    def split(s, idx, c, level, much=1.0):
        r = s.rng
        B = s.B
        if len(idx) < 60:
            return
        c, wu, wt = s.centre(idx, c)
        area = len(idx) * s.px * s.px
        wide = area / max(wt, 0.1)
        if level > 0:
            s.face(idx, c, wide, much)
        if r.random() < np.interp(wide, B['whole'][0], B['whole'][1]) and wt < B['longest'] * r.uniform(0.7, 1.3):
            if wide > 1.0 and r.random() < B['slate']:
                s.foliate(idx, c, wu)
            else:
                for _ in range(r.poisson(area / B['splinters'][0])):
                    s.splinter(idx, c, wu, wt)
            return
        across = wt > wide * r.uniform(*B['slim']) and (wide < B['broad'] or wt > B['longest'])   # only a long thin piece breaks across, all others along the beds
        if across:
            phi = np.pi / 2 - B['cross'] * r.uniform(0.3, 1.6) * (1 if r.random() < 0.75 else -1)
            at = r.uniform(-0.32, 0.32) * wt
            gape = r.uniform(-0.25, 0.25)
            wid = B['joint']
        else:
            phi = B['fan'] * float(np.clip(r.normal(0, 1.0), -1.8, 1.8))
            at = r.uniform(-B['uneven'], B['uneven']) * wu                                       # a sliver beside a broad slab
            gape = r.uniform(0.0, 0.75) * (1.0 if area > 60 else 0.6)
            wid = B['gap']
        a, b, _ = s.cut(idx, c, phi, at, gape, wid, float(np.clip((wide / B['great']) ** 1.2, 0.12, 1.0)))
        k = B['across'] if across else 1.0
        s.split(a, c, level + 1, k)
        s.split(b, c, level + 1, k)

    def splinter(s, idx, c, wu, wt):
        """A crack inside a slab that begins at a small break and dies out along the beds; on one side a splinter has come off, so
        there is a narrow wedge that lies deeper, on the other the lip stands up a little."""
        r = s.rng
        B = s.B
        du, dt = s.local(idx, c)
        ln = r.uniform(*B['splinters'][1])
        d = du - r.uniform(-0.42, 0.42) * wu + s.wan[idx] + dt * r.normal(0, 0.03)
        f = ((dt - r.uniform(-0.5, 0.5) * wt) * (1 if r.random() < 0.5 else -1) + s.steps[idx]) / ln      # 0 at its mouth, 1 where it ends
        f = np.clip(f, 0, 1)
        m = np.clip(f / r.uniform(0.15, 0.5), 0, 1)
        k = (1.0 - f) ** 0.8 * m * m * (3 - 2 * m)
        side = 1.0 if r.random() < 0.5 else -1.0
        d = d * side
        wedge = r.uniform(0.25, 1.1) * k + 1e-3
        deep = r.uniform(0.06, B['splinters'][2]) * k
        s.H[idx] += np.where(d >= 0, 0.35 * deep * np.exp(-np.maximum(d, 0) / 0.9), -deep * np.clip(1.0 + d / wedge, 0, 1) ** 0.6)
        w = B['gap'][0] + (B['gap'][1] - B['gap'][0]) * 0.5 * k
        s.crack[idx] = np.maximum(s.crack[idx], np.exp(-(d / w) ** 2) * k * (0.45 + 0.4 * np.clip(s.op[idx], -1, 1)))

    def foliate(s, idx, c, wu):
        """Thin beds, like slate, inside one piece."""
        r = s.rng
        du, _dt = s.local(idx, c)
        d = du + s.wan[idx] * 0.7 + _dt * r.normal(0, 0.04)
        e = [d.min()]
        while e[-1] < d.max():
            e.append(e[-1] + r.uniform(*s.B['thin']))
        e = np.array(e)
        k = np.clip(np.searchsorted(e, d, side='right') - 1, 0, len(e) - 2)
        near = np.minimum(d - e[k], e[k + 1] - d)
        s.H[idx] += r.normal(0, 0.10, len(e))[k] - 0.06 + (d - e[k]) * r.normal(0, 0.16, len(e))[k]
        o = np.clip(0.35 + 0.4 * s.op[idx], 0, 1)
        s.crack[idx] = np.maximum(s.crack[idx], np.exp(-(near / 0.05) ** 2) * o * s.B['slate_dark'])
        s.tone[idx] += r.normal(0, 0.5, len(e))[k] - 0.35
        s.rough[idx] = 1.0

    def hairs(s):
        """Fine cracks that end inside a face: most run with the beds, a few across."""
        r = s.rng
        px, nt, nu = s.px, s.nt, s.nu
        C = np.zeros((nt, nu))
        for q in range(int(s.B['hairs'][0]) + int(s.B['hairs'][1])):
            on = q < int(s.B['hairs'][0])
            t0, u0 = r.uniform(0, s.T), r.uniform(0, s.U)
            ln = r.uniform(2.0, 12.0) if on else r.uniform(0.8, 3.5)
            n = int(ln / px)
            f = np.linspace(0, 1, n)
            path = (u0 if on else t0) + (r.normal(0, 0.14) if on else -s.B['cross'] * r.uniform(-0.6, 1.8)) * (f - 0.5) * ln
            path = path + np.cumsum(r.normal(0, 1, n)) * 0.010 + np.interp(f, np.linspace(0, 1, 9), r.normal(0, 0.09, 9))
            w = r.uniform(0.03, 0.055)
            a = r.uniform(0.25, 0.8) * np.sin(np.pi * np.clip(f, 0.02, 0.98)) ** 0.6
            run = (int((t0 if on else u0) / px) + np.arange(n)) % (nt if on else nu)
            ci = np.floor(path / px).astype(int)
            k = int(np.ceil(3 * w / px))
            for o in range(-k, k + 1):
                g = a * np.exp(-(((ci + o + 0.5) * px - path) / w) ** 2)
                cc = (ci + o) % (nu if on else nt)
                if on:
                    C[run, cc] = np.maximum(C[run, cc], g)
                else:
                    C[cc, run] = np.maximum(C[cc, run], g)
        return C.ravel()

    def veins(s):
        """Pale veins: thin lines that cross the beds at a slant, whatever the cracks do."""
        r = s.rng
        px, nt, nu = s.px, s.nt, s.nu
        C = np.zeros((nt, nu))
        for _ in range(int(s.B['veins'])):
            n = int(r.uniform(9.0, 26.0) / px)
            f = np.linspace(0, 1, n)
            path = r.uniform(0, s.T) + r.uniform(0.25, 0.9) * (1 if r.random() < 0.6 else -1) * f * n * px + np.interp(f, np.linspace(0, 1, 14), r.normal(0, 0.10, 14))
            run = (int(r.uniform(0, nu)) + np.arange(n)) % nu
            w = r.uniform(0.035, 0.09) * (0.6 + 0.8 * np.interp(f, np.linspace(0, 1, 18), r.random(18)))
            a = np.interp(f, np.linspace(0, 1, 22), r.random(22)) ** 0.7 * np.sin(np.pi * np.clip(f, 0.01, 0.99)) ** 0.4
            ci = np.floor(path / px).astype(int)
            for o in range(-6, 7):
                cc = (ci + o) % nt
                C[cc, run] = np.maximum(C[cc, run], a * np.exp(-(((ci + o + 0.5) * px - path) / w) ** 2))
        return C

    def make(s):
        r = s.rng
        B = s.B
        px = s.px
        sh = (s.nt, s.nu)
        # the first cracks run the whole height of the tile; the one at u = 0 is where the next tile begins, moved along
        n = int(B['long'])
        at = np.sort((np.arange(1, n) + r.uniform(-B['uneven'], B['uneven'], n - 1)) * s.U / n)
        at = np.concatenate([[0.0], at, [s.U]])
        ease = np.minimum(np.minimum(s.uu, s.U - s.uu) / 1.5, 1.0)
        d = s.uu + s.wan * 1.6 * ease
        lab = np.searchsorted(at, d, side='right') - 1
        lab = np.clip(lab, 0, n - 1)
        for i in range(n + 1):
            o = np.clip(r.uniform(0.25, 0.8) + 0.4 * s.op, 0, 1)
            w = B['gap'][0] + (B['gap'][1] - B['gap'][0]) * 1.3 * o
            s.crack = np.maximum(s.crack, np.exp(-((d - at[i]) / w) ** 2) * (0.2 + 0.8 * o))
        pieces = []
        for i in range(n):
            idx = np.nonzero(lab == i)[0]
            m = int(B['breaks'][2])
            cuts = np.sort((np.arange(m) + r.uniform(-0.25, 0.25, m)) * s.T / m)
            sl = -B['cross'] * r.uniform(0.3, 1.2)
            line = cuts[0] - sl * (s.uu[idx] - at[i]) - s.steps[idx] * 0.9
            q = np.mod(s.tt[idx] - line, s.T)
            s.tu[idx] = q + line
            e = np.append(cuts - cuts[0], s.T)
            k = np.searchsorted(e, q, side='right') - 1
            near = np.minimum(q - e[k], e[k + 1] - q)
            o = np.clip(0.2 + 0.4 * s.op[idx], 0, 1)
            s.crack[idx] = np.maximum(s.crack[idx], np.exp(-(near / (B['joint'][0] + (B['joint'][1] - B['joint'][0]) * o)) ** 2) * (0.2 + 0.8 * o) * B['breaks'][0])
            # the whole long piece gets its face first, then its parts, which differ less
            du = s.uu[idx] - 0.5 * (at[i] + at[i + 1])
            s.H[idx] += 0.9 * np.tanh((r.normal(0, B['out']) + r.normal(0, B['lean'][0]) * du) / 0.9)
            s.tone[idx] += r.normal(0, 0.7)
            for j in range(m):
                sub = idx[k == j]
                if len(sub):
                    pieces.append((sub, (0.5 * (at[i] + at[i + 1]), cuts[0] + 0.5 * (e[j] + e[j + 1]))))
        for sub, c in pieces:
            s.split(sub, c, 1, B['breaks'][1])
        s.crack = np.maximum(s.crack, s.hairs() * 0.55)
        # the faces are not planed: slow swells, and a grain that runs with the beds
        H = s.H.reshape(sh)
        H += noise(r, sh, (2.2 / px, 1.1 / px)) * B['swell'] + noise(r, sh, (0.7 / px, 0.35 / px)) * B['swell'] * 0.35
        ro = s.rough.reshape(sh)
        ro = np.clip(gaussian_filter(ro, 0.3 / px, mode='wrap') + np.clip(noise(r, sh, (4.0 / px, 2.2 / px)) * 0.5, 0, 1), 0, 1)
        line = noise(r, sh, (1.5 / px, 0.11 / px)) * 0.6 + noise(r, sh, (0.55 / px, 0.05 / px)) * 0.4
        gr = line * 0.75 + noise(r, sh, (0.16 / px, 0.08 / px)) * 0.35
        H += gr * B['grain'] * (0.5 + 1.5 * ro)
        # the same lines in the stone's own grey, and a few pale veins straight through slabs and cracks
        fine = (line * 0.6 + noise(r, sh, (4.5 / px, 0.3 / px)) * 0.5 + noise(r, sh, (0.3 / px, 0.12 / px)) * 0.3) * B['fine'] * (0.7 + 0.6 * ro)
        fine += s.veins() * 0.35
        cr = s.crack.reshape(sh)
        # at the seam between two repeats (a crack) both sides stand level, because the next repeat is moved along
        k = np.clip(np.minimum(s.uu, s.U - s.uu) / 0.6, 0, 1).reshape(sh)
        H -= gaussian_filter(H, (1.0 / px, 0.25 / px), mode='nearest') * (1.0 - k * k * (3 - 2 * k))
        H = gaussian_filter(H, B['worn'] / px, mode='wrap') - cr * B['deep']
        return {'H': H, 'crack': cr, 'tone': s.tone.reshape(sh), 'fine': fine, 'rough': ro, 'px': px}


def make(B):
    return Tile(B).make()


def maps(P, B):
    """What the shader reads: the slopes left over once the big shape is taken out, how open a spot is, its tone."""
    px = P['px']
    H = P['H']
    low = gaussian_filter(H, float(B['smooth']) / px, mode='wrap')
    hi = H - low
    du = (np.roll(hi, -1, 1) - np.roll(hi, 1, 1)) / (2 * px)
    dt = (np.roll(hi, -1, 0) - np.roll(hi, 1, 0)) / (2 * px)
    ao = np.ones_like(H)
    for s, k in ((0.07, 0.9), (0.26, 0.7), (0.9, 0.2)):
        d = gaussian_filter(H, s / px, mode='wrap') - H
        ao *= 1.0 - np.clip(d / s * k * 1.2, 0, 0.75)
    ao *= 1.0 - 0.5 * np.clip(P['crack'], 0, 1)
    tone = gaussian_filter(P['tone'], 0.05 / px, mode='wrap')
    tone = np.clip(0.5 + float(B['tones']) * tone + P['fine'], 0, 1)
    # where one repeat ends and the next, moved along, begins, a graphics card mixes the two: the last few points are the same all the way
    e = (np.arange(H.shape[1]) + 0.5) * px
    k = np.clip(1.6 - np.minimum(e, e[-1] + 0.5 * px - e) / 0.12, 0, 1)[None, :]
    return low, du * (1 - k), dt * (1 - k), np.clip(ao, 0, 1) * (1 - k) + 0.42 * k, tone * (1 - k) + 0.42 * k
