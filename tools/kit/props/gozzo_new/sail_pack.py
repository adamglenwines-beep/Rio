"""T4: the game's files of the sailing gozzo's fittings, after sail_bake.py:  python3 sail_pack.py [--mesh]      (numpy and Pillow only)
Writes the three pictures in godot/kit/props/gozzo (sail_c, sail_n, sail_m; --mesh: leaves them), keeps the mesh in data/sail.npz, and writes <SG_WORK>/sail_gozzo.bin for
  godot --headless --path godot -s res://tools/bake_sail_gozzo.gd -- --from=<SG_WORK>      which makes kit/props/gozzo/sail_gozzo.res
A corner moved a little since the sheet was painted: --mesh takes the new places and keeps the picture, as long as no corner is added or taken away."""
import importlib.util
import json
import os
import pickle
import sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))+'/'; OUT = HERE+'../../../../godot/kit/props/gozzo/'; WORK = os.environ.get('SG_WORK', '/tmp/sail_gozzo')+'/'; os.makedirs(WORK, exist_ok=True)
sp = importlib.util.spec_from_file_location('big_pack', HERE+'../big_boats/pack.py'); B = importlib.util.module_from_spec(sp); sp.loader.exec_module(B); G = B.G

SMALL = ('pin', 'gudgeons', 'straps', 'clamp', 'cleats', 'bands')                       # left out of the versions for far off (bake_sail_gozzo.gd SMALL_GONE)
HULL_OUT = ('net', 'crate', 'fish')                                                    # a boat that carries goods has no nets and no catch aboard: the room is for the load
HULL_SMALL = ('grommets', 'iron', 'jar', 'bailer', 'knees', 'tholes')


def mesh():
    f = HERE+'data/sail.npz'; low = WORK+'sail_low.pkl'
    if os.path.exists(low):
        import sail
        D = pickle.load(open(low, 'rb'))
        for q in sail.build():
            if q.name in D and D[q.name]['V'].shape == (len(q.V), 3): D[q.name]['V'] = np.asarray(q.V, np.float32)
            else: print('other corners now, paint it again:', q.name)
        P, N, U, F = [], [], [], []
        for k, d in D.items(): V, T = B.weld(d['V'].astype(float), d['T']); P.append(V[T].reshape(-1, 3)); N.append(B.corner_normals(V, T, .75)); U.append(d['uv'].reshape(-1, 2)); F.append(np.tile([d['trim'], d['move'], int(k in SMALL)], (len(T)*3, 1)))
        P, N, U, F = map(np.concatenate, (P, N, U, F)); np.savez_compressed(f, P=P.astype(np.float32), N=N.astype(np.float32), U=U.astype(np.float32), F=F.astype(np.uint8))
    d = np.load(f); P, N, U, F = (d[k].astype(float) for k in 'PNUF')
    _, first, inv = np.unique(np.c_[np.round(P*1e5), np.round(N*200), np.round(U*16384), F].astype(np.int64), axis=0, return_index=True, return_inverse=True); blob, size = [], 0
    def add(a, t):
        nonlocal size
        b = np.ascontiguousarray(a, t).tobytes(); blob.append(b); size += len(b); return [size-len(b), len(b)]
    uv = U[first].copy(); uv[:, 1] = 1-uv[:, 1]; T = inv.reshape(-1, 3)[:, ::-1]
    gz = pickle.load(open(HERE+'data/gozzo_low.pkl', 'rb')); hull = [[k, len(v['T']), 2 if k in HULL_OUT else int(k in HULL_SMALL), (np.asarray(v['V'], float)@G.T).min(0).tolist(), (np.asarray(v['V'], float)@G.T).max(0).tolist()] for k, v in gz.items() if k != 'oar']
    head = dict(index=add(T.ravel(), '<i4'), big=add(T[F[::3, 2] == 0].ravel(), '<i4'), uv=add(uv, '<f4'), tag=add(F[first][:, :2], '<f4'), place=add(P[first]@G.T, '<f4'), normal=add(N[first]@G.T, '<f4'), hull=hull)
    j = json.dumps(head).encode(); open(WORK+'sail_gozzo.bin', 'wb').write(len(j).to_bytes(4, 'little')+j+b''.join(blob)); print('fittings: %d triangles, %d corners, box %s to %s' % (len(T), len(first), (P@G.T).min(0).round(2), (P@G.T).max(0).round(2)))


def pictures():
    from PIL import Image, ImageFilter
    im = lambda c: Image.open(WORK+'sail_'+c+'.png'); g = lambda c: np.asarray(im(c).convert('L')); ok = np.asarray(im('cover').convert('L').point(lambda v: 255*(v > 200)).filter(ImageFilter.MaxFilter(21))) > 0; F = lambda x: B.filled(x, ok).clip(0, 255).round().astype(np.uint8); tot = 0
    m = F(np.dstack([g('mask'), g('ao')])).astype(int); m = np.dstack([m[..., 0]//32*255//7, (m[..., 1]+4)//8*8, m[..., 0]*0]).clip(0, 255).astype(np.uint8)
    for f, a, q in (('c', F(np.dstack([np.asarray(im('albedo').convert('RGB')), g('rough')])), dict(quality=90)), ('n', F(np.asarray(im('normal').convert('RGB'))), dict(quality=88)), ('m', m, dict(lossless=True, quality=80))): p = OUT+'sail_'+f+'.webp'; Image.fromarray(a).save(p+'~', 'WEBP', method=6, exact=True, **q); os.replace(p+'~', p); tot += os.path.getsize(p)
    print('pictures %.2f MB' % (tot/1e6))


if __name__ == '__main__':
    mesh()
    if '--mesh' not in sys.argv: pictures()
