"""Light meshes written by hand: grids, boxes, tubes, each corner with its place on the painted sheet in metres. Taken from
tools/kit/props/gozzo_new/gozzo.py (the approved gozzo), so that both families of boats are built the same way. A piece's `trim`: 0 the hull's
colour, 1 the trim's; `move`: 0 fixed, 1 turns with the rudder, 2 the hatch's cover, 3 the nets, 4 the two poles."""
import math
import numpy as np

parts = []           # name, V, F, per corner: uv (metres), at (along, across, piece), mat, trim flag, density, smooth
class Pt:
    def __init__(s, name, mat, dens=1., trim=0, move=0, smooth=True, src=None):
        s.name, s.mat, s.dens, s.trim, s.move, s.smooth, s.src = name, mat, dens, trim, move, smooth, src; s.V = []; s.F = []; s.uv = []; s.at = []; s.sh = []; parts.append(s)
    def grid(s, G, l, a, k=0., ref=None, closed=False, share=None, uo=(0, 0)):
        """rows G[i][j]; l[i] metres along, a[j] metres across; faces turned to look along ref(p) (a point->direction)"""
        o = len(s.V); n = len(G[0]); s.V += [np.asarray(p, float) for r in G for p in r]
        for i in range(len(G)-1):
            for j in range(n if closed else n-1):
                q = [(i, j), (i+1, j), (i+1, j+1), (i, j+1)]; idx = [o+x*n+(y % n) for x, y in q]; c = [(l[x] if np.ndim(l) == 1 else l[x][y], a[y] if np.ndim(a) == 1 else a[x][y]) for x, y in q]
                p = [s.V[t] for t in idx]; nn = np.cross(p[2]-p[0], p[3]-p[1])
                if np.linalg.norm(nn) < 1e-10: continue
                if ref is not None and nn@np.asarray(ref(sum(p)/4), float) < 0: idx = idx[::-1]; c = c[::-1]
                keep = []; seen = set()
                for t, cc in zip(idx, c):
                    ky = tuple(np.round(s.V[t], 6))
                    if ky not in seen: seen.add(ky); keep.append((t, cc))
                if len(keep) < 3: continue
                s.F.append([t for t, _ in keep]); s.uv += [(cc[0]+uo[0], cc[1]+uo[1]) for _, cc in keep]; s.at += [(cc[0], cc[1], k) for _, cc in keep]
    def poly(s, pts, uv, k=0., ref=None):
        o = len(s.V); s.V += [np.asarray(p, float) for p in pts]; f = list(range(o, o+len(pts))); nn = sum(np.cross(np.asarray(pts[i])-pts[0], np.asarray(pts[i+1])-pts[0]) for i in range(1, len(pts)-1))
        uv = list(uv)
        if ref is not None and nn@np.asarray(ref, float) < 0: f = f[::-1]; uv = uv[::-1]
        s.F.append(f); s.uv += uv; s.at += [(u, v, k) for u, v in uv]
    def box(s, c, ax, half, k=0., top=1., skip=()):
        """a timber: centre c, axes ax (3 rows: along, across, up), half sizes; top<1 narrows the upper face (worn edges)"""
        ax = np.asarray(ax, float); c = np.asarray(c, float); h = half; e = {}
        def v(i, j, t): q = (top if t > 0 else 1.); return c+ax[0]*h[0]*i*(1 if q == 1 else 1-(1-q)*h[1]/h[0])+ax[1]*h[1]*j*q+ax[2]*h[2]*t
        A = 0.
        for nm, qs, d, (w, z) in (('u', [(-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)], ax[2], (0, 1)), ('d', [(-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1)], -ax[2], (0, 1)),
              ('r', [(-1, 1, -1), (1, 1, -1), (1, 1, 1), (-1, 1, 1)], ax[1], (0, 2)), ('l', [(-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)], -ax[1], (0, 2)),
              ('f', [(1, -1, -1), (1, 1, -1), (1, 1, 1), (1, -1, 1)], ax[0], (1, 2)), ('b', [(-1, -1, -1), (-1, 1, -1), (-1, 1, 1), (-1, -1, 1)], -ax[0], (1, 2))):
            if nm in skip: continue
            s.poly([v(*q) for q in qs], [(q[w]*h[w]+(0 if w == 0 else 9.), q[z]*h[z]+A) for q in qs], k, d); A += 2*h[z]+.02
def mirror(pt):
    """the other side, on the same piece of the sheet"""
    o = len(pt.V); nf = len(pt.F); pt.V += [v*np.array([-1, 1, 1.]) for v in pt.V[:o]]; c = 0; uv = list(pt.uv); at = list(pt.at)
    for f in pt.F[:nf]:
        n = len(f); pt.F.append([i+o for i in f[::-1]]); pt.uv += uv[c:c+n][::-1]; pt.at += at[c:c+n][::-1]; c += n
    return pt
def arc(pts): return np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.asarray(pts), axis=0), axis=1))]
def tube(pt, path, r, k=0., n=6, up=(0, 0, 1.), cap=(1, 1), closed=False, sq=None, uo=0.):
    path = np.asarray(path, float); m = len(path); r = np.broadcast_to(r, (m,)) if np.ndim(r) < 2 else np.asarray(r)
    T = np.roll(path, -1, 0)-np.roll(path, 1, 0) if closed else np.gradient(path, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); U = np.cross(T, np.asarray(up)); U /= np.linalg.norm(U, axis=1, keepdims=True)+1e-9; W = np.cross(U, T)
    a = np.arange(n+1)/n*2*np.pi; R1 = r if r.ndim == 1 else r[:, 0]; R2 = r if r.ndim == 1 else r[:, 1]
    G = [[path[i]+U[i]*np.cos(t)*R1[i]+W[i]*np.sin(t)*R2[i] for t in a[:-1]] for i in range(m)]; l = arc(path)
    if closed: G.append(G[0]); l = np.r_[l, l[-1]+np.linalg.norm(path[0]-path[-1])]
    rm = float(np.mean(R1)); c0 = {tuple(np.round(p, 5)): i for i, p in enumerate(path)}
    o = len(pt.V); cen = path if not closed else np.vstack([path, path[:1]])
    # faces look away from the middle line
    nn = n; base = o; pt.V += [p for g in G for p in g]
    for i in range(len(G)-1):
        for j in range(nn):
            q = [(i, j), (i+1, j), (i+1, j+1), (i, j+1)]; idx = [base+x*nn+(y % nn) for x, y in q]; c = [(l[x]+uo, y*2*np.pi*rm/nn) for x, y in q]; p = [pt.V[t] for t in idx]; v = np.cross(p[2]-p[0], p[3]-p[1])
            if np.linalg.norm(v) < 1e-11: continue
            if v@(sum(p)/4-(cen[i]+cen[i+1])/2) < 0: idx = idx[::-1]; c = c[::-1]
            pt.F.append(idx); pt.uv += c; pt.at += [(x, y, k) for x, y in c]
    if not closed:
        for e, on, d in ((0, cap[0], -1), (m-1, cap[1], 1)):
            if on: pt.poly([G[e][j] for j in range(n)], [(-1.+R1[e]*np.cos(t)*1., R2[e]*np.sin(t)-e*.1) for t in a[:-1]], k, T[e]*d)
