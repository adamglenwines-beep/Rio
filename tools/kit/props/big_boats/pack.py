"""The game's files of the two boats, after bake.py:  python3 pack.py [tartana leudo] [--mesh]     (numpy and Pillow only)
Writes the three pictures of each boat in godot/kit/props/bigboats (--mesh: leaves them), keeps the mesh in data/<boat>.npz, and writes <work>/<boat>.bin for
  godot --headless --path godot -s res://tools/bake_big_boats.gd -- --from=<work>      which makes kit/props/bigboats/<boat>.res"""
import json
import os
import pickle
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))+'/'; OUT = HERE+'../../../../godot/kit/props/bigboats/'; WORK = os.environ.get('BB_WORK', '/tmp/big_boats')+'/'; os.makedirs(WORK, exist_ok=True)
G = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0.]]); unit = lambda v: v/(np.linalg.norm(v, axis=-1, keepdims=True)+1e-12)


def fnormals(V, T): a, b, c = V[T[:, 0]], V[T[:, 1]], V[T[:, 2]]; return unit(np.cross(b-a, c-a))
def angles(V, T): return np.stack([np.arccos(np.clip((unit(V[T[:, (i+1) % 3]]-V[T[:, i]])*unit(V[T[:, (i+2) % 3]]-V[T[:, i]])).sum(1), -1, 1)) for i in range(3)], 1)


def corner_normals(V, T, sharp):
    """smooth over every edge that bends less than `sharp` (as ../gozzo_new/pack.py)"""
    n = fnormals(V, T); w = angles(V, T); par = np.arange(len(T)*3)
    def find(i):
        while par[i] != i: par[i] = par[par[i]]; i = par[i]
        return i
    E = {}
    for f, t in enumerate(T):
        for i in range(3): a, b = int(t[i]), int(t[(i+1) % 3]); E.setdefault((min(a, b), max(a, b)), []).append((f, i, (i+1) % 3))
    for fs in E.values():
        for x in range(len(fs)):
            for y in range(x+1, len(fs)):
                f, g = fs[x], fs[y]
                if n[f[0]]@n[g[0]] > np.cos(sharp):
                    for ca in f[1:]:
                        for cb in g[1:]:
                            if T[f[0]][ca] == T[g[0]][cb]: par[find(f[0]*3+ca)] = find(g[0]*3+cb)
    r = np.array([find(i) for i in range(len(par))]); S = np.zeros((len(par), 3)); np.add.at(S, r, np.repeat(n, 3, 0)*w.reshape(-1, 1)); return unit(S[r])


def weld(V, T): u, inv = np.unique(np.round(V*1e5).astype(np.int64), axis=0, return_inverse=True); return u/1e5, inv.reshape(-1)[T]


SMALL = ('ropes', 'corks', 'floatline', 'sheet', 'scuppers', 'gudgeons', 'straps', 'lashings', 'coverrope0', 'coverrope1', 'fenders', 'cleats', 'plates', 'deadeyes', 'anchor', 'battens', 'crutches')       # left out of the versions for far off

FINE = ('corks', 'floatline', 'lashings', 'coverrope0', 'coverrope1', 'gudgeons')       # and of these already the ones for the middle distance: thinner than a dot there, they break up into dots

# seen close by the two poles, from BAR_GONE (bake_big_boats.gd) on the one flat bar instead
CLASS = lambda k: 3 if k == 'poles' else 4 if k == 'polebar' else 2 if k in FINE else int(k in SMALL)


def bar(D, q):
    """the bar that stands for the two poles from afar (boats.py), side for side in the paint of the first pole"""
    p = D['poles']; at = {(f//2, int(v)): p['uv'][f, i] for f in range(12) for i, v in enumerate(p['T'][f])}; end = {v: u for (_, v), u in at.items()}
    T = [(k, (f[0], f[i], f[i+1])) for k, f in enumerate(q.F) for i in range(1, len(f)-1)]
    return dict(V=np.asarray(q.V, np.float32), T=np.array([t for _, t in T]), uv=np.array([[at[k, v] if k < 6 else end[v % 12] for v in t] for k, t in T], np.float32), trim=0, move=4)



# whose colour a face wears (UV2.x): 0 the hull's, 1 the trim's; the leudo's thin green wale and the white plank above it stand a little inside
# those (2 = .25 and 3 = .75): seen from so far off that they are thinner than a dot or two, big_hull.gdshader lets the two run into one colour
TAG = np.array([0., 1., .25, .75])


def paint(name, k, d):
    n = np.full(len(d['T']), int(d['trim']))
    if name == 'leudo' and k == 'wale1': n[:] = 3
    if name == 'leudo' and k == 'hull': n[np.arange(len(n))//2 % 8 == 7] = 2        # (the topmost of the hull's eight rows of planking: boats.py `us`)
    return n


def mesh(name):
    f = HERE+'data/'+name+'.npz'; low = WORK+name+'_low.pkl'
    if os.path.exists(low):
        D = pickle.load(open(low, 'rb')); import boats
        for q in boats.build(name, True):                          # a corner moved a little since the sheet was painted: the same picture still fits
            if q.name in D and D[q.name]['V'].shape == (len(q.V), 3): D[q.name]['V'] = np.asarray(q.V, np.float32)
            if q.name == 'polebar': D['polebar'] = bar(D, q)
        os.makedirs(HERE+'data', exist_ok=True); skins = ['hull', 'strake'] if 'hull' in D else ['planks']; groups = [skins]+[[k] for k in D if k not in skins]; P, N, U, F = [], [], [], []
        for g in groups:
            o = 0; Vs, Ts = [], []
            for k in g: Vs.append(D[k]['V'].astype(float)); Ts.append(D[k]['T']+o); o += len(D[k]['V'])
            V, T = weld(np.vstack(Vs), np.vstack(Ts)); P.append(V[T].reshape(-1, 3)); N.append(corner_normals(V, T, {'nets': 1., 'corks': 2.5, 'fenders': 1.3}.get(g[0], .75))); U += [D[k]['uv'].reshape(-1, 2) for k in g]; F += [np.c_[np.repeat(paint(name, k, D[k]), 3), np.tile([D[k]['move'], CLASS(k)], (len(D[k]['T'])*3, 1))] for k in g]
        nskin = sum(len(D[k]['T'])*3 for k in skins); P, N, U, F = map(np.concatenate, (P, N, U, F))
        np.savez_compressed(f, P=P.astype(np.float32), N=N.astype(np.float32), U=U.astype(np.float32), F=F.astype(np.uint8), skin=nskin)
    d = np.load(f); P, N, U, F = (d[k].astype(float) for k in 'PNUF'); sk = int(d['skin'])
    u, first, inv = np.unique(np.c_[np.round(P*1e5), np.round(N*200), np.round(U*16384), F].astype(np.int64), axis=0, return_index=True, return_inverse=True)
    blob, head, size = [], {}, 0
    def add(a, t):
        nonlocal size
        b = np.ascontiguousarray(a, t).tobytes(); blob.append(b); size += len(b); return [size-len(b), len(b)]
    uv = U[first].copy(); uv[:, 1] = 1-uv[:, 1]
    c = F[::3, 2]; pick = lambda ok: add(inv.reshape(-1, 3)[ok][:, ::-1].ravel(), '<i4')
    head = dict(index=pick(c != 4), near=pick(c != 3), uv=add(uv, '<f4'), tag=add(np.c_[TAG[F[first][:, 0].astype(int)], F[first][:, 1]], '<f4'), mid=pick((c < 2) | (c == 4)), big=pick((c == 0) | (c == 4)), place=add(P[first]@G.T, '<f4'), normal=add(N[first]@G.T, '<f4'), skin=add(P[:sk].reshape(-1, 3, 3)[:, ::-1].reshape(-1, 3)@G.T, '<f4'))
    j = json.dumps(head).encode(); open(WORK+name+'.bin', 'wb').write(len(j).to_bytes(4, 'little')+j+b''.join(blob)); print('%s: %d triangles, %d corners, box %s to %s' % (name, int((c != 4).sum()), len(first), (P@G.T).min(0).round(2), (P@G.T).max(0).round(2)))


def lifted(name, a):
    """the shade of thin things that touch each other (the hatch boards' hidden sides, the groove between the poles) is not let go black: from afar it bled into rows of dark dots"""
    from PIL import Image, ImageDraw
    D = pickle.load(open(WORK+name+'_low.pkl', 'rb')); n = a.shape[0]; a = a.copy()
    for k, least in (('cover', 185), ('poles', 150)) if name == 'tartana' else ():
        i = Image.new('L', (n, n)); d = ImageDraw.Draw(i)
        for t in D[k]['uv']: q = [(float(u*n), float((1-v)*n)) for u, v in t]; d.polygon(q, fill=255); d.line(q+q[:1], fill=255, width=6)
        on = np.asarray(i) > 0; a[on] = np.maximum(a[on], least)
    return a


def filled(a, ok):
    """the empty ground takes the colours round about: smaller and smaller copies of the picture must not mix strange ones into the edges"""
    a = a.astype(np.float32).reshape(*a.shape[:2], -1); S = [(a*ok[..., None], ok.astype(np.float32))]
    while S[-1][1].shape[0] > 1: c, w = S[-1]; q = lambda v: v[::2, ::2]+v[1::2, ::2]+v[::2, 1::2]+v[1::2, 1::2]; c, w = q(c), q(w); k = np.maximum(w, 1); S.append((c/k[..., None], np.minimum(w, 1)))
    o = S[-1][0]
    for c, w in S[-2::-1]: o = np.where(w[..., None] > 0, c, o.repeat(2, 0).repeat(2, 1))
    return o


def pictures(name):
    from PIL import Image, ImageFilter
    im = lambda c, n=None: (lambda i: i if n is None else i.resize((n, n), Image.LANCZOS))(Image.open(WORK+name+'_'+c+'.png')); os.makedirs(OUT, exist_ok=True); g = lambda c, n=None: np.asarray(im(c, n).convert('L')); tot = 0
    R = im('albedo').size[0]; ok = np.asarray(im('cover').convert('L').point(lambda v: 255*(v > 200)).filter(ImageFilter.MaxFilter(21))) > 0; F = lambda x: filled(x, ok).clip(0, 255).round().astype(np.uint8)      # (bake.py has spread the edges 10 points)
    # where there is paint is kept as sharp as the colours and without loss: at half the size a pale ring stood round every bare spot. The shade is soft anyway: few steps
    m = F(np.dstack([g('mask'), lifted(name, np.asarray(im('ao').convert('L').resize((R//2, R//2), Image.LANCZOS).resize((R, R), Image.BILINEAR)))])).astype(int); m = np.dstack([m[..., 0]//32*255//7, (m[..., 1]+4)//8*8, m[..., 0]*0]).clip(0, 255).astype(np.uint8)
    # written beside it and swapped in: an import under way must never read half a picture
    for f, a, q in (('_c', F(np.dstack([np.asarray(im('albedo').convert('RGB')), g('rough')])), dict(quality=88)), ('_n', F(np.asarray(im('normal').convert('RGB'))), dict(quality=86)), ('_m', m, dict(lossless=True, quality=80))): p = OUT+name+f+'.webp'; Image.fromarray(a).save(p+'~', 'WEBP', method=6, exact=True, **q); os.replace(p+'~', p); tot += os.path.getsize(p)
    print(name, 'pictures %.2f MB' % (tot/1e6))


if __name__ == '__main__':
    for n in [a for a in sys.argv[1:] if not a.startswith('-')] or ['tartana', 'leudo']:
        mesh(n)
        if '--mesh' not in sys.argv: pictures(n)
