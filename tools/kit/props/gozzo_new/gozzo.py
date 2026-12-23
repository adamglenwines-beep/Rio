# The new gozzo: light mesh, painted sheet. Same hull (P, sheer, keel_z) as tools/kit/props/boat_gozzo.py, bow at -Y, z=0 the water.
import sys, os, math, pickle, random
sys.path.insert(0, '/home/claude/w')
sys.path.insert(0, '/home/claude/rio-peek/tools/kit/props')
import numpy as np, bpy
import mats
L_, B_ = 6.6, 2.12; FREE, DRAFT, TH = .50, .36, .03
def sheer(s): return FREE + .16*s*s + .30*s**6 - .10*s**5
def half_beam(s): return B_/2*max(0., 1-abs(s)**(2. if s < 0 else 2.3))**.5
def keel_z(s):
    e = sheer(-1. if s < 0 else 1.); return e-(e+DRAFT)*max(0., 1-abs(s)**8)**.5
def P(s, u):
    b = half_beam(s); zk = keel_z(s); H = sheer(s)-zk; m = 1.35+1.25*max(0., 1-s*s)**1.5; ph = u*math.pi/2
    x = b*math.sin(ph)**(2/m); z = zk+H*(1-max(0., math.cos(ph))**(2/m)); z += .17*(x/(B_/2))*(1-u)**2*max(0., 1-s*s)
    return np.array([x, s*L_/2, z])
def N(s, u):
    e = 1e-4; n = np.cross(P(min(s+e, 1), u)-P(max(s-e, -1), u), P(s, min(u+e, 1))-P(s, max(u-e, 0))); l = np.linalg.norm(n)
    return np.array([0, 0, -1.]) if l < 1e-12 else n/l
def Pin(s, u, o=0.): return P(s, u)-N(s, u)*(TH+o)
def inx(s, z, o=0.):
    if Pin(s, 0).item(2) >= z: return 0.
    lo, hi = 0., 1.
    for _ in range(30):
        m = (lo+hi)/2
        if Pin(s, m)[2] < z: lo = m
        else: hi = m
    return Pin(s, lo, o)[0]
def bends(n, a, b, k=.9):
    q = np.linspace(a, b, 1500); p = np.array([[x*L_/2, keel_z(x)] for x in q]); d = np.gradient(p, axis=0); an = np.unwrap(np.arctan2(d[:, 1], d[:, 0])); c = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1)+k*np.abs(np.diff(an)))]
    return list(np.interp(np.linspace(0, c[-1], n+1), c, q))
def stations(n, a, b): return [a+(math.sin((-1+2*i/n)*math.pi/2)+1)/2*(b-a) for i in range(n+1)]

parts = []           # name, V, F, per corner: uv (metres), at (along, across, piece), mat, trim flag, density, smooth
class Pt:
    def __init__(s, name, mat, dens=1., trim=0, smooth=True, src=None):
        s.name, s.mat, s.dens, s.trim, s.smooth, s.src = name, mat, dens, trim, smooth, src; s.V = []; s.F = []; s.uv = []; s.at = []; s.sh = []; parts.append(s)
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
rd = random.Random(4)

def build():
    parts.clear()
    # ---- outside planking, one side, the other mirrored on to the same paint
    ss = bends(28, -.997, .997); us = [0, .14, .28, .42, .55, .67, .78, 8/9]; mid = arc([P(s, .7) for s in ss])
    gir = lambda s, uu: np.array([arc([P(s, v) for v in np.linspace(0, u, 9)])[-1] if u > 0 else 0. for u in uu])
    g0 = gir(0, us+[1.]); out = lambda p: np.array([p[0], 0, 0])*3+N(p[1]/(L_/2)*.999, .6)*.2
    # across is measured amidships, so that each plank keeps its own strip of the sheet
    h = Pt('hull', 'hull', 1.); h.grid([[P(s, u) for u in us] for s in ss], mid, g0[:-1], 0, out); mirror(h)
    t = Pt('strake', 'strake', 1., 1); t.grid([[P(s, u) for u in (8/9, 1.)] for s in ss], mid, g0[-2:], 0, out); mirror(t)
    r = Pt('rub', 'strake', 1., 1); prof = [(.002, -.034), (.026, -.022), (.030, .004), (.004, .016)]
    r.grid([[P(s, .975)+N(s, .975)*a+np.array([0, 0, b]) for a, b in prof] for s in ss], mid, [0, .03, .058, .085], 3, out); mirror(r)
    # ---- inside
    si = stations(18, -.80, .81); iu = [.05, .22, .38, .53, .66, .78, .89, .995]; li = arc([Pin(s, .7) for s in si]); gi = gir(0, iu)
    inn = lambda p: np.array([-p[0], 0, .25])
    q = Pt('inside', 'inside', .85, 1); q.grid([[Pin(s, u) for u in iu] for s in si], li, gi, 0, inn); mirror(q)
    # ribs
    q = Pt('ribs', 'ribs', .8, 1)
    for i, s in enumerate([-.72+.12*k for k in range(13)]):
        uu = np.linspace(.12, .985, 7); c = [Pin(s, u) for u in uu]; nn = [N(s, u) for u in uu]; y = np.array([0, 1., 0]); l = arc(c)
        a = [p-n*.030-y*.021 for p, n in zip(c, nn)]; b = [p-n*.030+y*.021 for p, n in zip(c, nn)]; a0 = [p+n*.004-y*.023 for p, n in zip(c, nn)]; b0 = [p+n*.004+y*.023 for p, n in zip(c, nn)]
        G = [[a0[j], a[j], b[j], b0[j]] for j in range(7)]; mid_ = sum(c)/7
        for e, (j0, j1, d) in enumerate(((0, 1, -y), (1, 2, None), (2, 3, y))):
            q.grid([[g[j0], g[j1]] for g in G], l, [e*.045, e*.045+.04], 7+i, (lambda p, d=d: d if d is not None else np.array([-1, 0, .4])))
    mirror(q)
    # cap rail
    sg = stations(28, -.994, .994); q = Pt('rail', 'rail', 1.05); lg = arc([P(s, 1.) for s in sg]); G = []
    for s in sg:
        p = P(s, 1.); n = N(s, 1.)*[1, 1, 0]; n /= np.linalg.norm(n)+1e-9; w = min(.085, max(.012, p[0]-.004)); G.append([p+n*.030+[0, 0, -.004], p+n*.027+[0, 0, .030], p-n*(w-.004)+[0, 0, .034], p-n*w+[0, 0, -.006]])
    for j, d in ((0, 'o'), (1, 'u'), (2, 'i')): q.grid([[g[j], g[j+1]] for g in G], lg, [[0, .034], [.036, .15], [.152, .19]][j], 20, {'o': out, 'u': lambda p: (0, 0, 1), 'i': lambda p: (-p[0], 0, 0)}[d])
    mirror(q)
    # stringer the seats rest on
    sr = np.linspace(-.74, .74, 15); q = Pt('riser', 'ribs', .7, 0); pr = [Pin(s, .5)*0+np.array([inx(s, sheer(s)-.258)-.028, s*L_/2, sheer(s)-.258]) for s in sr]
    q.grid([[p+[.04, 0, .03], p+[-.006, 0, .028], p+[0, 0, -.034]] for p in pr], arc(pr), [0, .045, .11], 31, lambda p: (-1, 0, .5)); mirror(q)
    # ---- seats, with a hanging knee at each end
    q = Pt('seats', 'seat', 1.15); kn = Pt('knees', 'ribs', .8, 0)
    for i, (s, w) in enumerate(SEATS):
        z = seat_z(i); x = inx(s, z)+.004; q.box((0, s*L_/2, z-.018), ((1, 0, 0), (0, 1, 0), (0, 0, 1)), (x, w/2, .018), 40+i*1.7, .985, ('f', 'b'))
        for yy in(s*L_/2,):
            top = sheer(s)-.02; xt = inx(s, top-.05)-.032; xb = inx(s, z)-.03; pp = [np.array([xb-.20, yy, z+.020]), np.array([xb-.085, yy, z+.020]), np.array([xb-.030, yy, z+.075]), np.array([xt-.012, yy, top])]; bk = [np.array([xb-.20, yy, z]), np.array([xb-.05, yy, z]), np.array([xb+.01, yy, z+.03]), np.array([xt+.03, yy, top])]
            Y = np.array([0, .019, 0]); G = [[b-Y, a-Y, a+Y, b+Y] for a, b in zip(pp, bk)]
            for j, d in ((0, (0, -1, 0)), (1, (-1, 0, .6)), (2, (0, 1, 0))): kn.grid([[g[j], g[j+1]] for g in G], arc(pp), [j*.05, j*.05+.045], 44+i, lambda p, d=d: d)
            kn.poly([G[0][1], G[0][2], G[0][3], G[0][0]], [(0, .3), (.04, .3), (.04, .32), (0, .32)], 44+i, (-1, 0, .3))
    mirror(kn)
    # ---- floor: boards, a raised one down the middle
    zf = FLOOR; ys = np.linspace(-.665, .69, 9); q = Pt('floor', 'floor', 1.05)
    for sd in(1, -1):
        for b in range(3):
            xa = .105+b*.130; G = []; A = []
            for s in ys:
                m = inx(s, zf)-.012; a_, b_ = min(xa, m), min(xa+.124, m); G.append([(sd*a_, s*L_/2, zf), (sd*b_, s*L_/2, zf)]); A.append([a_-xa, b_-xa])
            q.grid(G, ys*L_/2, [[x+b*.14+(0 if sd > 0 else .45) for x in r_] for r_ in A], 50+b+3*(sd < 0)+.37*b, lambda p: (0, 0, 1))
    q.box((0, .012*L_/2, zf+.008), ((0, 1, 0), (-1, 0, 0), (0, 0, 1)), (.665*L_/2, .098, .012), 58.3, .97, ('d',))
    # ---- end decks, their beams and bulkheads
    q = Pt('decks', 'deck', 1.05); bk = Pt('bulkheads', 'inside2', .8, 1)
    for sa, sb, n in((-.985, -.79, 6), (.985, .80, 6)):
        ss_ = np.linspace(sa, sb, n+1); G = []; A = []
        for s in ss_:
            x = max(0., P(s, 1.)[0]-.05); z = sheer(s)+.004; f = np.array([-1, -.5, 0, .5, 1.]); G.append([(x*k, s*L_/2, z+.020*(1-k*k)) for k in f]); A.append([x*k+(3 if sa > 0 else 0) for k in f])
        q.grid(G, ss_*L_/2, A, 60 if sa < 0 else 63, lambda p: (0, 0, 1)); y = sb*L_/2; x = inx(sb, sheer(sb)-.03); d = 1 if sa < 0 else -1
        q.box((0, y+d*.012, sheer(sb)-.004), ((1, 0, 0), (0, 1, 0), (0, 0, 1)), (x+.02, .024, .032), 66+sa, .98, ('f', 'b'))
        sec = [Pin(sb, u) for u in np.linspace(.02, .93, 10)]; ptsx = [np.array([p_[0], y, p_[2]]) for p_ in sec]; ptsx = [np.array([-p_[0], y, p_[2]]) for p_ in ptsx[::-1]]+ptsx
        bk.poly(ptsx, [(p_[0]+(0 if sa < 0 else 2.2), p_[2]) for p_ in ptsx], 70+sa, (0, d, 0))
    # ---- keel, stem and sternpost: one timber; the tall stem head is the gozzo's mark
    ks = bends(34, -.9995, .9995); path = [np.array([0, s*L_/2, keel_z(s)]) for s in ks]; bt = np.array([0, -L_/2, sheer(-1.)]); st = np.array([0, L_/2, sheer(1.)])
    head = [bt+[0, -.05*t*t, .34*t] for t in(1., .8, .55, .28)]; tail = [st+[0, .02*t, .15*t] for t in(.5, 1.)]; path = np.array(head+path+tail); T = np.gradient(path, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); O = np.stack([0*T[:, 0], T[:, 2], -T[:, 1]], 1)  # outward (down or away)
    w = np.full(len(path), .045); w[:4] = [.050, .056, .052, .047]; dep = np.full(len(path), .080); dep[:4] = [.060, .085, .080, .078]; X = np.array([1., 0, 0]); q = Pt('stem', 'stem', .9, 1); G = [[p-o*.016-X*a, p+o*d*.72-X*a, p+o*d-X*a*.55, p+o*d+X*a*.55, p+o*d*.72+X*a, p-o*.016+X*a] for p, o, a, d in zip(path, O, w, dep)]; l = arc(path)
    for j in range(5): q.grid([[g[j], g[j+1]] for g in G], l, [[0, .075], [.075, .11], [.112, .16], [.162, .197], [.197, .272]][j], 80, lambda p, j=j: (0, 0, 0))
    F2 = []; c = 0; uv2 = []; at2 = []
    for f in q.F:                                             # away from the timber's own middle
        n = len(f); p = np.array([q.V[i] for i in f]); m = p.mean(0); k = np.argmin(np.linalg.norm(path+O*.03-m, axis=1)); nn = np.cross(p[2]-p[0], p[-1]-p[1]); u, a = q.uv[c:c+n], q.at[c:c+n]; c += n; cc = path[k]+O[k]*.03
        dd = m-cc; dd -= T[k]*(dd@T[k])
        if nn@dd < 0: f = f[::-1]; u = u[::-1]; a = a[::-1]
        F2.append(f); uv2 += u; at2 += a
    q.F, q.uv, q.at = F2, uv2, at2
    q.poly([G[0][i] for i in range(6)], [(-.2+G[0][i][0], G[0][i][1]-path[0][1]) for i in range(6)], 81, (0, 0, 1)); q.poly([G[-1][i] for i in range(6)], [(-.4+G[-1][i][0], G[-1][i][1]-path[-1][1]) for i in range(6)], 81, (0, 0, 1))
    # back of the stem head, seen from inside the boat
    q.grid([[g[0], g[5]] for g in G[:5]], l[:5], [.28, .37], 82, lambda p: (0, 1, .1)); q.grid([[g[0], g[5]] for g in G[-4:]], l[-4:], [.28, .37], 82, lambda p: (0, -1, .1))
    # ---- thole pins on blocks, rope grommets
    q = Pt('tholes', 'rail', .8); ro = Pt('grommets', 'rope', .8)
    for y in THOLES:
        s = y/(L_/2); p = P(s, 1.); d = P(s+.01, 1.)-P(s-.01, 1.); d /= np.linalg.norm(d); a = np.cross([0, 0, 1.], d); a /= np.linalg.norm(a); up = np.cross(d, a)
        for sd in(1, -1):
            M = np.array([sd, 1, 1.]); c = (p-np.array([.030, 0, 0])+[0, 0, .046]); q.box(c*M, (d*M, a*M, up), (.15, .030, .016), 84+y, .92, ('d',)); tube(q, [(c+[0, 0, -.01])*M, (c+[0, 0, .10])*M, (c+[0, 0, .155])*M], [.019, .018, .013], 85+y, 6, (0, 1, 0), (0, 1))
            an = np.arange(8)*np.pi/4; tube(ro, [(c+[.034*math.cos(t)-.012, .044*math.sin(t), .052+.016*math.cos(t)])*M for t in an], .0085, 86, 4, (0, 0, 1), closed=True)
    # ---- the post on the foredeck, with the mooring line made up round it and coiled beside
    s = -.875; y = s*L_/2; z = sheer(s)+.02; q.box((0, y, z+.075), ((0, 1, 0), (1, 0, 0), (0, 0, 1)), (.036, .036, .095), 88.2, .9, ('d',)); q.box((0, y, z+.105), ((1, 0, 0), (0, 1, 0), (0, 0, 1)), (.105, .014, .014), 89.1, .9)
    pts = []; nt = 3; k = 13
    for i in range(nt*k+1): t = i/k*2*np.pi; r_ = .105+.010*math.sin(i*1.7)+.008*(i//k); pts.append((.02+math.cos(t)*r_*1.15, -2.42+math.sin(t)*r_, FLOOR+.018+.021*(i/k)+.004*math.sin(i*2.3)))
    pts += [(.10, -2.52, FLOOR+.10), (.05, -2.60, FLOOR+.30), (.03, -2.645, .52), (.03, -2.72, sheer(-.84)+.045), (.035, -2.84, z+.05), (-.035, -2.925, z+.058), (-.045, -2.85, z+.07), (.038, -2.85, z+.08)]
    tube(ro, pts, .0125, 87, 4, (0, 0.05, 1.))
    # ring in the stem for the painter, and one aft
    q = Pt('iron', 'iron', .8)
    rs = min(np.linspace(-.999, -.8, 400), key=lambda q_: abs(keel_z(q_)-.62))
    for y, z in((rs*L_/2-.098, .62),): tube(q, [(.0+.042*math.cos(t), y-.018, z-.03+.042*math.sin(t)) for t in np.arange(8)*np.pi/4], .008, 90, 4, (0, 1, 0), closed=True)
    # ---- a water jar, a bailer
    q = Pt('jar', 'clay', .8); c = np.array([-.47, -1.02, FLOOR]); pr = [(0, .062), (.03, .082), (.12, .108), (.20, .092), (.255, .042), (.285, .038), (.305, .050)]
    tube(q, [c+[0, 0, a] for a, _ in pr], [b for _, b in pr], 91, 9, (0, 1, 0), (0, 1)); tube(q, [c+[.09, 0, .17], c+[.135, 0, .22], c+[.105, 0, .27], c+[.045, 0, .275]], .010, 92, 4, (0, 1, 0))
    q = Pt('bailer', 'seat', .8); c = np.array([.44, -1.12, FLOOR]); tube(q, [c, c+[0, 0, .13]], [.075, .09], 93, 9, (0, 1, 0), (0, 0)); tube(q, [c+[0, 0, .131], c+[0, 0, .03]], [.080, .066], 94, 9, (0, 1, 0), (0, 0)); n0 = len(q.F)-9; q.F[n0:] = [f[::-1] for f in q.F[n0:]]; cc = sum(len(f) for f in q.F[:n0]); q.uv[cc:] = [x for i in range(9) for x in q.uv[cc+4*i:cc+4*i+4][::-1]]; q.poly([c+[.066*math.cos(t), .066*math.sin(t), .03] for t in np.arange(9)*2*np.pi/9], [(5+.066*math.cos(t), .066*math.sin(t)) for t in np.arange(9)*2*np.pi/9], 95, (0, 0, 1)); tube(q, [c+[.085, 0, .10], c+[.26, .02, .13]], [.012, .014], 96, 5, (0, 1, 0), (0, 1))
    return parts
SEATZ = [-.215, -.135, -.215]
def seat_z(i): return sheer(SEATS[i][0])+SEATZ[i]
SEATS = [(-.44, .23), (.02, .27), (.50, .24)]
THOLES = [-.98, .52]
FLOOR = keel_z(0)+.17+.02
def oar(length=3.60):
    """one oar along +X: handle end at x=0; an own small mesh, so that it can be moved"""
    bl = .74; x = [0, .11, .125, 1.0, length-bl-.22, length-bl, length-.42, length-.05, length]; w = [.017, .019, .030, .034, .030, .052, .074, .076, .062]; t = [.017, .019, .030, .034, .030, .018, .012, .010, .009]
    q = Pt('oar', 'oar', .75); tube(q, [(a, 0, 0) for a in x], np.c_[t, w], 100, 6, (0, 1., 0), (1, 1)); return q
