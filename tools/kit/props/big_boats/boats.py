"""The new tartana and the new leudo (T1): shape. Work frame: bow at -Y, z up, the water at z = 0. See hull.py for the numbers and timber.py for the tools.
Where a thing stands is given as in the game (x to port, zz towards the bow): at(x, zz, up) turns it into the work frame, `up` over the deck."""
import math
import numpy as np
import timber
from timber import Pt, mirror, arc, tube, parts
from hull import HULLS, LAY, rig

X, Y, Z = np.eye(3)
AX = ((1, 0, 0), (0, 1, 0), (0, 0, 1))


def bends(h, n, a, b, k=.9):
    q = np.linspace(a, b, 2500); p = np.array([[x*h.L/2, h.keel_z(x)] for x in q]); d = np.gradient(p, axis=0); an = np.unwrap(np.arctan2(d[:, 1], d[:, 0]))
    c = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1)+k*np.abs(np.diff(an)))]; return list(np.interp(np.linspace(0, c[-1], n+1), c, q))


def stations(n, a, b, k=.55):
    """evenly spaced amidships, closer together at the ends"""
    t = np.linspace(-1, 1, n+1); t = (1-k)*t+k*np.sin(t*np.pi/2); return [a+(v+1)/2*(b-a) for v in t]


HALF_UP = .40                                                # the half-built boat's keel over the ground, on its blocks


def build_half():
    """a tartana on the stocks, half built: keel, posts, bare ribs, the lowest planks and one ribband; z = 0 is the GROUND under it"""
    parts.clear(); h = HULLS['tartana']; L2 = h.L/2; up = Z*(h.DR+.11+HALF_UP); fresh = 'fresh'; out = lambda p: np.array([p[0], 0, 0])*3+h.N(np.clip(p[1]/L2, -.998, .998), .5)*.4
    ks = bends(h, 26, -.9998, .9998, 1.1); path = np.array([[0, -L2-.03, h.sheer(-1.)+.40]]+[[0, s*L2, h.keel_z(s)] for s in ks]+[[0, L2+.02, h.sheer(1.)+.12]]); T = np.gradient(path, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); O = np.stack([0*T[:, 0], T[:, 2], -T[:, 1]], 1)
    q = Pt('keel', fresh, .9); a, d = .055, .110; G = [[p-o*.03-X*a+up, p+o*d-X*a+up, p+o*d+X*a+up, p-o*.03+X*a+up] for p, o in zip(path, O)]; l = arc(path)
    for j, dr in ((0, -X), (1, None), (2, X), (3, None)):
        for i in range(len(G)-1): q.grid([[G[i][j], G[i][(j+1) % 4]], [G[i+1][j], G[i+1][(j+1) % 4]]], l[i:i+2], [j*.15, j*.15+.13], 80, lambda p, dr=dr, o=O[i]+O[i+1], j=j: dr if dr is not None else (o if j == 1 else -o))
    for i, s_ in ((0, -1), (-1, 1)): q.poly(G[i], [(c[0]+i*.3, c[1]) for c in np.array(G[i])], 81, T[i]*s_)
    ss = stations(20, -.985, .985); us = [0, .14, .28, .42]; ln = arc([h.P(s, .5) for s in ss]); g0 = arc([h.P(0, u) for u in us]); q = Pt('planks', 'freshplank', .9); q.grid([[h.P(s, u)+up for u in us] for s in ss], ln, g0, 0, out); q.grid([[h.P(s, u)-h.N(s, u)*.030+up for u in us] for s in ss], ln, g0+2., 1, lambda p: -np.asarray(out(p-up))); q.grid([[h.P(s, us[-1])+up, h.P(s, us[-1])-h.N(s, us[-1])*.030+up] for s in ss], ln, [4., 4.03], 2, lambda p: Z); mirror(q)
    q = Pt('ribs', fresh, .8)
    for i, s in enumerate(np.linspace(-.84, .84, 15)):
        pts = [h.P(s, u)-h.N(s, u)*.062+up for u in (.05, .3, .5, .68, .84, 1.)]; pts[-1] = pts[-1]+Z*(.04+.07*((i*7) % 5)/4); tube(q, pts, .042, 10+i, 4, (.0, 1, .001), (0, 1))
    mirror(q); q = Pt('ribband', fresh, .8); s5 = stations(16, -.985, .985)
    q.grid([[h.P(s, u)+h.N(s, u)*.004+up, h.P(s, u)+h.N(s, u)*.034+up, h.P(s, u+.05)+h.N(s, u+.05)*.034+up, h.P(s, u+.05)+h.N(s, u+.05)*.004+up] for s in s5 for u in (.86,)], arc([h.P(s, .86) for s in s5]), [0, .03, .12, .15], 30, out); mirror(q)
    q = Pt('beams', fresh, .8)
    for i, s in enumerate((-.62, -.2, .2, .58)): x = h.half_beam(s)-.09; q.box(np.array([0, s*L2, h.edge_z(s)+.02])+up, (X, Y, Z), (x, .045, .05), 31+i, 1.)
    q = Pt('stocks', 'spar', .7)
    for i, y in enumerate(np.linspace(-2.9, 4.2, 5)): q.box([0, y, HALF_UP/4], (X, Y, Z), (.42, .11, HALF_UP/4), 40+i, .97, ('d',)); q.box([0, y, HALF_UP*.75], (X, Y, Z), (.24, .095, HALF_UP/4), 41+i, .97, ('d',))
    o = Pt('shores', 'spar', .7)
    for i, s in enumerate((-.55, .0, .55)): p = h.P(s, .60)+up; tube(o, [[p[0]+.95, p[1]+.06, .0], p+[.03, 0, -.02]], [.055, .045], 50+i, 6, Y, (0, 1)); o.box([p[0]+.95, p[1]+.06, .03], AX, (.20, .10, .03), 52+i, 1., ('d',))
    mirror(o); return parts


def build(name, far=False):
    if name == 'tartana_half': return build_half()
    parts.clear(); h, lay, R = HULLS[name], LAY[name], rig(name); big = name == 'leudo'; L2 = h.L/2; T = h.TH
    at = lambda x, zz, up=0.: np.array([x, -zz, h.deck(x, -zz)+up])
    # ---- outside planking, one side, the other mirrored on to the same paint
    ss = bends(h, 30 if big else 28, -.9985, .9985, 1.1); us = [0, .13, .27, .41, .54, .66, .77, .87, .935 if big else .95]; top = us[-1]; mid = arc([h.P(s, .7) for s in ss])
    gir = lambda s, uu: np.array([arc([h.P(s, v) for v in np.linspace(0, u, 9)])[-1] if u > 0 else 0. for u in uu])
    g0 = gir(0, us+[1.]); out = lambda p: np.array([p[0], 0, 0])*3+h.N(np.clip(p[1]/L2, -.998, .998), .6)*.2
    q = Pt('hull', 'hull', 1.); q.grid([[h.P(s, u) for u in us] for s in ss], mid, g0[:-1], 0, out); mirror(q)
    q = Pt('strake', 'strake', 1., 1); q.grid([[h.P(s, u) for u in (top, 1.)] for s in ss], mid, g0[-2:], 0, out); mirror(q)
    # ---- wales: heavy strakes that stand proud of the planking
    w = 1.5 if big else 1.; prof = [(.0, -.050*w), (.034*w, -.036*w), (.038*w, .018*w), (.004, .034*w)]
    for i, u in enumerate((.938, .872) if big else (.953,)):
        pf, af = (prof, [0, .04, .098, .14]) if i == 0 else ([(0., -.075), (.052, .0), (.004, .055)], [0, .06, .12])
        q = Pt('wale%d' % i, 'strake', .9, 1); q.grid([[h.P(s, u)+h.N(s, u)*a+[0, 0, b] for a, b in pf] for s in ss], mid, np.array(af)*w, 3+i*4, out); mirror(q)
    # ---- inside of the bulwark, its stanchions, the waterway along the deck's edge
    se = .985; si = stations(24, -se, se); inn = lambda p: np.array([-p[0], 0, .25]); li = arc([h.Pin(s, .95) for s in si])
    q = Pt('bulwark', 'bulwark', .8, 1); q.grid([[h.Pin(s, h.u_at(s, h.edge_z(s)-.02)), h.Pin(s, 1.)] for s in si], li, [0, h.BW+.02], 0, inn); mirror(q)
    q = Pt('stanchions', 'post', .7, 1); wd, dp = (.050, .055) if big else (.034, .040)
    n = 15 if big else 12
    for i, s in enumerate(np.linspace(-.90, .90, n)):
        u0 = h.u_at(s, h.edge_z(s)-.01); a, b = h.Pin(s, u0), h.Pin(s, 1.); nn = -h.N(s, .95)*[1, 1, 0]; nn /= np.linalg.norm(nn); t = np.cross(Z, nn); G = [[p+t*wd, p+nn*dp+t*wd*.8, p+nn*dp-t*wd*.8, p-t*wd] for p in (a, b)]; l = [0, float(np.linalg.norm(b-a))]
        for j, d in enumerate((t, nn, -t)): q.grid([[g[j], g[j+1]] for g in G], l, [j*.12, j*.12+(.06 if j != 1 else .1)], 7+i, lambda p, d=d: d)
    mirror(q)
    sd = stations(24, -.986, .986); xe = [h.x_at(s, h.edge_z(s)) for s in sd]; ww = .17 if big else .11
    q = Pt('waterway', 'waterway', .8, 1); G = [[np.array([max(0., x-ww), s*L2, h.deck_z(s, max(0., x-ww))+.004]), np.array([x+.01, s*L2, h.deck_z(s, x)+.036])] for s, x in zip(sd, xe)]
    q.grid(G, arc([g[1] for g in G]), [0, ww], 5, lambda p: Z); mirror(q)
    # ---- the deck, arched; planks run fore and aft; one half's paint serves both
    q = Pt('deck', 'deck', 1.); fr = [0, .25, .5, .75, 1.] if big else [0, .34, .67, 1.]
    q.grid([[(max(.004, x-ww*.9)*f, s*L2, h.deck_z(s, max(.004, x-ww*.9)*f)) for f in fr] for s, x in zip(sd, xe)], np.array(sd)*L2, [[max(.004, x-ww*.9)*f for f in fr] for x in xe], 60, lambda p: Z); mirror(q)
    # ---- cap rail
    sg = stations(28, -.9975, .9975, .75); q = Pt('rail', 'rail', 1., 1); G = []; ro_, ri, th = (.075, .165, .055) if big else (.045, .115, .040)
    for s in sg:
        p = h.P(s, 1.); nn = h.N(s, 1.)*[1, 1, 0]; nn /= np.linalg.norm(nn)+1e-9; v = min(ri, max(.02, p[0]-.004)); G.append([p+nn*(ro_-.01)+[0, 0, -.012], p+nn*ro_+[0, 0, th*.7], p+nn*(ro_-.016)+[0, 0, th], p-nn*(v-.012)+[0, 0, th+.004], p-nn*v+[0, 0, -.012]])
    lg = arc([h.P(s, 1.) for s in sg]); W = ro_+ri
    for j, d, a in ((0, 'o', (0, th)), (1, 'u', (th, th+.02)), (2, 'u', (th+.02, th+W)), (3, 'i', (th+W+.002, 2*th+W))): q.grid([[g[j], g[j+1]] for g in G], lg, a, 20, {'o': out, 'u': lambda p: np.array([p[0]*.3, 0, 1]), 'i': lambda p: (-p[0], 0, 0)}[d])
    mirror(q)
    # breasthooks: the knees that close the two ends under the rail
    q = Pt('hooks', 'spar', .8)
    for a, e in ((-.997, -.93 if big else -.915), (.997, .95 if big else .94)):
        S_ = np.linspace(a, e, 4); r = [[(h.half_beam(s)-.02)*f for f in (-1, 0, 1)] for s in S_]; r = [[x if abs(s) < .99 else x*.6 for x in v] for v, s in zip(r, S_)]; top_ = [[(x, s*L2-(.05*np.sign(s)*(1-abs(k-1)) if i == 3 else 0), h.sheer(s)+.004+(.012 if k == 1 else 0)) for k, x in enumerate(v)] for i, (v, s) in enumerate(zip(r, S_))]
        q.grid(top_, S_*L2, r, 58+a, lambda p: Z); p = np.array(top_[-1]); q.grid([p, p-[0, 0, .07]], [0, .07], r[-1], 59+a, lambda p, a=a: -Y*np.sign(a))
    # ---- keel, stem and sternpost: one timber
    ks = bends(h, 34, -.9998, .9998, 1.1); path = [np.array([0, s*L2, h.keel_z(s)]) for s in ks]; bt = np.array([0, -L2, h.sheer(-1.)]); st = np.array([0, L2, h.sheer(1.)]); H = lay['stem_head']; sl = h.post_r/(h.sheer(1.)+h.DR)
    if big: hd = [(.0, .24), (-.035, .50), (-.12, .74), (-.20, .90), (-.245, 1.)]                       # a tall stem that bends forward at its head
    else: hd = [(.0, .30), (-.015, .60), (-.03, .84), (-.03, 1.)]
    head = [bt+[0, a*(1. if big else 1.), b*H] for a, b in hd[::-1]]; tail = [st+[0, sl*lay['post_head'], lay['post_head']]]; path = np.array(head+path+tail); nh = len(head)
    TT = np.gradient(path, axis=0); TT /= np.linalg.norm(TT, axis=1, keepdims=True); O = np.stack([0*TT[:, 0], TT[:, 2], -TT[:, 1]], 1); wid, dep = (.088, .150) if big else (.055, .110)
    w_ = np.full(len(path), wid); d_ = np.full(len(path), dep); back = np.full(len(path), .02)
    if big: w_[:nh] = [.070, .098, .104, .098, .090]; d_[:nh] = [.06, .13, .165, .165, .155]; back[:nh] = [.10, .13, .12, .09, .05]
    else: w_[:nh] = [.050, .062, .060, .056]; d_[:nh] = [.07, .105, .11, .11]; back[:nh] = [.05, .06, .05, .035]
    G = [[p-o*b-X*a, p+o*d*.72-X*a, p+o*d-X*a*.55, p+o*d+X*a*.55, p+o*d*.72+X*a, p-o*b+X*a] for p, o, a, d, b in zip(path, O, w_, d_, back)]; l = arc(path); q = Pt('stem', 'stem', .85, 1)
    e = np.cumsum([0, dep*.72+.02, dep*.3, wid*1.1, dep*.3, dep*.72+.02]); cen = path+O*.03
    for j in range(5):
        d = [-X, -X*.6, None, X*.6, X][j]; o0 = len(q.F)
        for i in range(len(G)-1): q.grid([[G[i][j], G[i][j+1]], [G[i+1][j], G[i+1][j+1]]], l[i:i+2], [e[j], e[j+1]], 80, (lambda p, d=d, o=O[i]+O[i+1]: o if d is None else d+o*(.3 if j in (1, 3) else 0)))
    for i, s_ in ((0, 1), (len(G)-1, 1)): q.poly(G[i], [(-.3-i*.01+c[0], (c-path[i])@O[i]) for c in G[i]], 81, TT[i]*(-1 if i == 0 else 1))
    q.grid([[g[0], g[5]] for g in G[:nh+3]], l[:nh+3], [e[5]+.03, e[5]+.03+2*wid], 82, lambda p: (0, 1, .1)); q.grid([[g[0], g[5]] for g in G[-4:]], l[-4:], [e[5]+.03, e[5]+.03+2*wid], 82, lambda p: (0, -1, .1))
    # ---- rudder and tiller: they turn about the rudder's axis
    A0, A1 = (np.array([p[0], -p[2], p[1]]) for p in R['rudder_axis']); ad = (A1-A0)/np.linalg.norm(A1-A0); ax = lambda z: A0+ad*((z-A0[2])/ad[2]); hand = R['tiller']['hand'][1]; ch = lay['rudder']['chord']; tk = .060 if big else .042; aft = np.cross(X, ad); aft = aft if aft[1] > 0 else -aft
    zz = [-h.DR-.03, -h.DR*.75, -h.DR*.35, .10, .45*h.sheer(1.), h.sheer(1.)-.02, hand-.10, hand+.10]; cw = [ch*.86, ch, ch*.98, ch*.80, ch*.56, ch*.42, ch*.36, ch*.34]
    q = Pt('rudder', 'rudder', .85, 1, 1); fo = -.035 if big else -.03; G = [[ax(z)+aft*fo-X*tk, ax(z)+aft*c-X*tk*.55, ax(z)+aft*c+X*tk*.55, ax(z)+aft*fo+X*tk] for z, c in zip(zz, cw)]; lz = arc([ax(z) for z in zz])
    q.grid([[g[0], g[1]] for g in G], lz, [[0, c] for c in cw], 83, lambda p: -X); q.grid([[g[3], g[2]] for g in G], lz, [[0, c] for c in cw], 83, lambda p: X)
    q.grid([[g[1], g[2]] for g in G], lz, [ch+.02, ch+.02+tk*1.2], 84, lambda p: aft); q.grid([[g[0], g[3]] for g in G], lz, [ch+.12+tk, ch+.12+tk*3], 84, lambda p: -aft)
    for i, d in ((0, -Z), (-1, Z)): q.poly(G[i], [(-.4+(c-ax(zz[i]))@aft, c[0]+i*.3) for c in G[i]], 85, d)
    pv = ax(hand); tl = R['tiller']['length']; r0, r1 = (.048, .023) if big else (.036, .021); q = Pt('tiller', 'spar', .8, 0, 1)
    tube(q, [pv+[0, ch*.36, -.01], pv+[0, -.20, .0], pv+[0, -.62, .012], pv+[0, -.95, 0.], pv+[0, -tl+.05, -.008], pv+[0, -tl, -.01]], [r0, r0, (r0+r1)*.52, r1+.001, r1, r1*.8], 86, 7, Z, (1, 1))
    q = Pt('straps', 'iron', .7, 0, 1); q2 = Pt('gudgeons', 'iron', .7, 0, 0)
    for z in (-h.DR*.45, h.sheer(1.)*.40): c = ax(z); M = (aft, X, ad); q.box(c+aft*ch*.30, M, (ch*.32, tk+.008, .030), 87+z, 1., ('u', 'd')); q2.box(c-aft*(.13 if big else .11), M, (.11, wid+.010, .030), 87.5+z, 1.)
    q.box(pv+aft*ch*.10-[0, 0, .055], (aft, X, ad), (ch*.27, tk+.007, .018), 88.3, 1., ('u', 'd'))
    # ---- mast, fixed to the hull; the yard, the sails and every rope are the rigger's
    mf = np.array([0, -lay['mast']['z'], R['mast_foot'][1]]); mh = np.array([0, -R['mast_head'][2], R['mast_head'][1]]); md = mh-mf; ml = np.linalg.norm(md); md /= ml; ra, rb = lay['mast']['r']; fw = np.cross(md, X); fw = fw if fw[1] < 0 else -fw; q = Pt('mast', 'mast', .75)
    tube(q, [mf+md*ml*t for t in (-.02, .2, .45, .7, .90, 1.)], [ra, ra*.99, ra*.93, ra*.80, rb*1.05, rb*.9], 90, 9 if big else 8, fw, (0, 1))
    q = Pt('calcet', 'spar', .8); c = mh-md*lay['hang']; q.box(c+fw*rb*.35, (md, X, fw), (.27 if big else .19, rb*1.12, rb*1.35), 91, .93); tube(q, [mh-md*.03, mh+md*.05], [rb*1.25, rb*.8], 92, 7, fw, (1, 1))
    q = Pt('partner', 'coat', .8); tube(q, [mf-md*.03+[0, 0, 0], mf+md*.05, mf+md*.17, mf+md*.24], [ra*2.0, ra*1.85, ra*1.22, ra*1.05], 93, 9, fw, (0, 0))
    # belaying post where the rope man stands, the pump on the other side
    rt = R['rope_man']['rope_to']; pb = np.array([rt[0], -rt[2]+.075, h.deck(rt[0], -rt[2]+.075)]); pw = .062 if big else .050
    q = Pt('posts', 'spar', .8); post(q, pb-[0, 0, .03], .97, pw, 94); q.box(pb+[0, -.02, .84], AX, (.19, .020, .020), 95, .9)
    pp = at(-.50 if big else -.42, lay['mast']['z']-.42); pr = .075 if big else .058
    tube(q, [pp-[0, 0, .02], pp+[0, 0, .60], pp+[0, 0, .66]], [pr, pr, pr*1.18], 96, 7, Y, (0, 1)); q2.box(pp+[0, .02, .80], AX, (.012, .012, .17), 97.1, 1.); q2.box(pp+[0, .20, .93], ((0, 1, -.35), X, (0, .35, 1)), (.30, .012, .014), 97.4, 1.); q2.box(pp+[0, .075, .64], AX, (.016, .05, .10), 97.8, 1.)
    # ---- bowsprit on its heel post, held to the stem by an iron band
    b0, b1 = (np.array([p[0], -p[2], p[1]]) for p in R['bowsprit']); bd = (b1-b0)/np.linalg.norm(b1-b0); br = lay['bowsprit']['r']; q3 = Pt('bowsprit', 'spar', .75); tube(q3, [b0-bd*.12, b0+(b1-b0)*.30, b0+(b1-b0)*.7, b1], [br[0]*.9, br[0], br[0]*.80, br[1]], 98, 7, Z, (1, 1))
    k = (b0[1]+L2+.03)/-bd[1]*-1; bg = b0+bd*abs((-L2-.03-b0[1])/bd[1]); q2.box(bg+[abs(bg[0])/2, 0, 0], AX, (abs(bg[0])/2+br[0]*1.15, .030, br[0]*1.12), 98.5, 1.); q2.box(b1-bd*.10, (bd, X, np.cross(bd, X)), (.03, br[1]*1.15, br[1]*1.15), 98.9, 1.)
    hp = np.array([b0[0], b0[1], h.deck(b0[0], b0[1])]); hh = b0[2]-hp[2]; [post(q, hp+[v*(br[0]+.058), 0, -.03], hh*1.18, .058, 99+v) for v in (1, -1)]; q.box(hp+[0, 0, hh-br[0]-.035], AX, (br[0]+.02, .05, .04), 99.6, 1.)
    gear(name, h, lay, R, at, q, q2, big, far)
    return parts


def coil(ro, c, r, turns, th, key, n=9, squash=1., tail=None):
    pts = []                                              # laid flat, each turn inside the last one, the upper turns a little askew
    for i in range(turns*n+1): t = i/n*2*np.pi; rr = r*(1+.04*math.sin(i*1.7))-i/n*2.05*th; pts.append(c+np.array([math.cos(t)*rr*1.12, math.sin(t)*rr*squash, th*(.95+.5*(i/n > 1)*(1 if i % 5 else 1.5))]))
    if tail is not None: pts += tail
    tube(ro, pts, th, key, 4, (0, .05, 1.))


def post(q, foot, up, half, key, lean=None):
    """a square post, its head cut to a low pyramid; the grain runs up it"""
    d = Z if lean is None else lean; r = half*2**.5; tube(q, [foot, foot+d*(up-half*.7), foot+d*up], [r, r, r*.62], key, 4, (1, 1, 0), (0, 1))


def cask(q, iron, c, hgt, rb, key, lie=None):
    """a small water cask"""
    n = 9; e = .80; zz = [0, .20, .5, .80, 1.]; rr = [e, .95, 1., .95, e]
    tube(q, [c+Z*hgt*z for z in zz], [rb*r for r in rr], key, n, Y, (0, 0)); q.poly([c+[math.cos(t)*rb*e*.98, math.sin(t)*rb*e*.98, hgt-.02] for t in np.arange(n)/n*2*np.pi], [(math.cos(t)*rb*e, math.sin(t)*rb*e+2.) for t in np.arange(n)/n*2*np.pi], key+1, Z)
    for z in (.10, .32, .68, .90): r = np.interp(z, zz, rr)*rb*1.02; tube(iron, [c+Z*(hgt*z-.018), c+Z*(hgt*z+.018)], [r, r], key+2, n, Y, (0, 0))



def nets(h, R):
    """the nets, heaped aft from rail to rail: one thick folded heap, its float line with corks laid over it in loops"""
    from scipy.ndimage import gaussian_filter
    rng = np.random.default_rng(5); c = R['nets']['centre']; a, b = R['nets']['half']; ny, nx = 14, 23; f = gaussian_filter(rng.normal(size=(ny, nx)), 1.0); f /= np.abs(f).max(); top = np.zeros((ny, nx)); G = []; q = Pt('nets', 'net', .9, 0, 3)
    for i, v in enumerate(np.linspace(-1, 1, ny)):
        r = []
        for j, u in enumerate(np.linspace(-1, 1, nx)):
            e = max(0., 1-abs(u)**3.2)**.5*max(0., 1-abs(v)**2.6)**.5; x = a*u*(.80+.20*(1-v*v)**.5)*(1+.03*f[i, j]); y = -c[2]+b*v*(1-.10*u*u)*(1+.10*f[i, (j+7) % nx]); hump = .29+.12*math.sin(u*4.2+.6)*math.cos(v*1.5)+.17*f[i, j]; top[i, j] = e*hump; r.append([x, y, h.deck(min(abs(x), 1.2), y)-.01+top[i, j]])
        G.append(r)
    P = np.array(G); q.grid(P, np.linspace(-b, b, ny)*1.15, np.linspace(-a, a, nx)*1.1, 185, lambda p: Z)
    from scipy.interpolate import RectBivariateSpline as S
    zf = S(np.linspace(-1, 1, ny), np.linspace(-1, 1, nx), P[:, :, 2]); xf = S(np.linspace(-1, 1, ny), np.linspace(-1, 1, nx), P[:, :, 0]); yf = S(np.linspace(-1, 1, ny), np.linspace(-1, 1, nx), P[:, :, 1]); at = lambda v, u, o: np.array([xf(v, u)[0, 0], yf(v, u)[0, 0], zf(v, u)[0, 0]+o])
    t = np.linspace(0, 1, 34); U = -.80+1.6*t+.10*np.sin(t*31); V = .62*np.sin(t*2*np.pi*3.2+.4); line = [at(v, u, .022) for u, v in zip(U, V)]; tube(Pt('floatline', 'rope', .55, 0, 3), line, .011, 186, 3, (0, .05, 1.), (0, 0)); ck = Pt('corks', 'cork', .6, 0, 3)
    for i in range(1, 33, 2):
        d = line[i+1]-line[i-1]; d /= np.linalg.norm(d); p = line[i]+Z*.018; tube(ck, [p-d*.055, p, p+d*.055], [.012, .046, .012], 187, 4, Z, (0, 0))


def gear(name, h, lay, R, at, q, iron, big, far=False):
    L2 = h.L/2; ro = Pt('ropes', 'rope', .7)
    # ---- the hatch: coaming, a dark hold under it, its cover (which can be taken away), battens and wedges
    H = lay['hatch']; c = at(0, H['z']); w, l, hi = H['w']/2, H['l']/2, H['high']; t = .055 if big else .040; dz = h.camber*w*w/(h.B/2)**2+.04
    k = Pt('coaming', 'coaming' if big else 'spar', .8, 1)
    for sg in (1, -1):
        k.box(c+[0, sg*(l-t), hi/2-dz/2-.03], ((sg, 0, 0), (0, sg, 0), Z), (w, t, hi/2+dz/2), 101+(sg > 0), .97, ('d',)); k.box(c+[sg*(w-t), 0, hi/2-dz/2-.03], ((0, sg, 0), (-sg, 0, 0), Z), (l-2*t, t, hi/2+dz/2), 103+(sg > 0), .97, ('d', 'f', 'b'))
    ho = Pt('hold', 'hold', .3); ho.poly([c+[a*(w-2*t), b*(l-2*t), .02] for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], [(a*w, b*l) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], 105, Z)
    cv = Pt('cover', 'tarp' if big else 'lid', 1. if big else .9, 0 if big else 1, 2); tp = hi+.005
    if big:                                                   # tarred canvas drawn over the boards, falling over the coaming, held by battens and wedges
        a, b, dr = w+.022, l+.022, .15; n = 6; xs = np.linspace(-a, a, 5); ys = np.linspace(-b, b, n+1); sag = lambda i, j: 0. if i in (0, n) or j in (0, 4) else (.040 if j == 2 else .026)-(.022 if i % 2 else 0.)
        cv.grid([[c+[x, y, tp+sag(i, j)] for j, x in enumerate(xs)] for i, y in enumerate(ys)], ys, xs, 106, lambda p: Z)
        ring = [(-a, y) for y in ys]+[(x, b) for x in xs[1:]]+[(a, y) for y in ys[::-1][1:]]+[(x, -b) for x in xs[::-1][1:]]; lr = arc([(x, y, 0) for x, y in ring]); s0 = 0
        for x0, y0, x1, y1, u0, d in [(p[0], p[1], r[0], r[1], lr[i], None) for i, (p, r) in enumerate(zip(ring[:-1], ring[1:]))]:
            nn = np.array([(x0+x1)/2 if abs(x0-x1) < 1e-6 else 0, (y0+y1)/2 if abs(y0-y1) < 1e-6 else 0, 0]); nn /= np.linalg.norm(nn); g = lambda x, y, u: [c+[x, y, tp], c+[x, y, tp-dr]+nn*(.012+.012*math.sin(u*9.))]
            cv.grid([g(x0, y0, u0), g(x1, y1, u0+math.hypot(x1-x0, y1-y0))], [u0, u0+math.hypot(x1-x0, y1-y0)], [a+.02, a+.02+dr], 107, lambda p, nn=nn: nn)
        bt = Pt('battens', 'spar', .7, 0, 2)
        for sg in (1, -1):
            bt.box(c+[sg*(w+.045), 0, tp-.085], (Y, X*sg, Z), (l-.05, .016, .030), 108, 1., ('d',)); bt.box(c+[0, sg*(l+.045), tp-.085], (X, Y*sg, Z), (w-.05, .016, .030), 109, 1., ('d',))
            for y in (-.6, 0, .6): bt.box(c+[sg*(w+.075), y*l*1.2, tp-.085], (Y, X*sg, Z), (.09, .022, .045), 110+y, .7, ('d',))
        for y in (-.36, .36): tube(ro_ := Pt('coverrope%d' % (y > 0), 'rope', .6, 0, 2), [c+[x, y*2*l*.72, tp+z] for x, z in ((-w-.05, -.16), (-w-.03, .01), (-w*.5, .040), (0, .062), (w*.5, .040), (w+.03, .01), (w+.05, -.16))], .016, 111, 4, Y, (0, 0))
    else:
        n = 4; bw = (2*w-.02)/n
        # (board against board and flush: a slit or a groove thinner than a dot shows as rows of dots from 30 m on; the seams are on the picture)
        for i in range(n): cv.box(c+[-w+.01+bw*(i+.5), 0, tp+.012], (Y, -X, Z), (l+.015, bw/2, .018), 106+i*1.3, 1., ('d',))
        for y in (-.62, .62): cv.box(c+[0, y*l, tp+.029], (X, Y, Z), (w-.02, .052, .012), 112+y, .45, ('d',))        # low, with sloping sides that take the sun: upright ones were rows of blue dots at 25 m
    # ---- windlass between two cheeks, with some turns of the anchor's rope
    W = lay['windlass']; wz = W['z']; ww = W['w']/2; rw = .125 if big else .085; hz = .46 if big else .36; m = at(0, wz); wl = Pt('windlass', 'spar', .85)
    for sg in (1, -1): b = at(sg*ww, wz); wl.box(b+[0, 0, hz*.62], (Z, Y, X), (hz*.68, .13 if big else .10, .055 if big else .04), 120+sg, .97, ('b',))
    tube(wl, [m+[x, 0, hz] for x in (-ww, -ww*.35, ww*.35, ww)], [rw, rw*1.12, rw*1.12, rw], 122, 8, Z, (0, 0))
    for sg in (1, -1):
        tube(iron, [m+[sg*ww*.52, 0, hz], m+[sg*ww*.60, 0, hz]], [rw*1.3, rw*1.3], 123, 8, Z, (1, 1)); tube(wl, [m+[sg*ww*.76, -.02, hz], m+[sg*ww*.76, -.05, hz+rw+.46]], [.026, .018], 124+sg, 4, (1, 1, 0), (0, 1))
    n = 7; tr = 3; tube(ro, [m+[-.14+.050*i/n*1.0, math.cos(-i/n*2*np.pi)*(rw*1.12+.02), hz+math.sin(-i/n*2*np.pi)*(rw*1.12+.02)] for i in range(n*tr+1)]+[m+[.06, -.35, hz-.05], at(.10, wz+.75, .06), at(.05, wz+1.05, .03)], .022 if big else .016, 125, 4, X, (0, 0))
    # ---- bitts forward for mooring, cleats aft
    bz = lay['bitts'][0]; bx = .24 if big else .17; hb = .52 if big else .40; sx = .26 if big else .10
    for x in (-bx+sx, bx+sx): post(q, at(x, bz)-[0, 0, .03], hb+.03, .060 if big else .045, 130+x)
    q.box(at(sx, bz)+[0, -.0, hb*.62], (X, Y, Z), (bx+.14, .035, .035), 132, .92)
    n = 6; tube(ro, [at(sx+bx, bz)+[math.cos(i/n*2*np.pi)*.085*(1.2 if big else .95), math.sin(i/n*2*np.pi)*.085*(1.2 if big else .95), hb*.24+.030*i/n] for i in range(n*2+1)], .018 if big else .014, 133, 4, Z, (1, 1))
    for z in lay['quarter']:
        s = h.s(-z); p = h.P(s, 1.); d = h.P(s+.01, 1.)-h.P(s-.01, 1.); d /= np.linalg.norm(d); a = np.cross(Z, d); a /= np.linalg.norm(a); up = np.cross(d, a); up = up if up[2] > 0 else -up; o = Pt('cleats', 'spar', .7)
        k_ = 1.35 if big else 1.; c1 = p-[.035, 0, 0]+[0, 0, .075*k_]; o.box(c1, (d, a, up), (.06*k_, .025*k_, .045*k_), 135, .9, ('d', 'u')); o.box(c1+up*.055*k_, (d, a, up), (.19*k_, .024*k_, .020*k_), 136, .8); mirror(o)
    # where the sheet comes down: a cleat with an iron ring, on each side
    c1 = np.array([R['sheet']['port'][0], -R['sheet']['port'][2], R['sheet']['port'][1]]); o = Pt('sheet', 'iron', .7); o.box(c1+[0, 0, .012], AX, (.05, .06, .012), 137, 1., ('d',)); tube(o, [c1+[0, math.cos(t)*.045, .05+math.sin(t)*.045] for t in np.arange(6)/6*2*np.pi], .010, 138, 3, X, closed=True); mirror(o)
    # chain plates and dead-eyes for the shrouds
    o = Pt('plates', 'iron', .7); o2 = Pt('deadeyes', 'spar', .7)
    for p in R['shrouds']['port']:
        s = h.s(-p[2]); a, b = h.P(s, .80), h.P(s, 1.); nn = h.N(s, .95); top_ = np.array([p[0], -p[2], p[1]]); q_ = [a+nn*.010, h.P(s, .938)+nn*(.066 if big else .046), b+nn*(.088 if big else .055), top_+[.0, 0, .02]]; e = Y*(.030 if big else .022)
        o.grid([[v-e, v+e] for v in q_], arc(q_), [0, .06], 139, lambda p: X); f = 1.3 if big else 1.; tube(o2, [top_+[-.03*f, 0, .05*f], top_+[.03*f, 0, .05*f]], [.060*f, .060*f], 140, 6, Z, (0, 1))
    mirror(o); mirror(o2)
    # scuppers: dark slots at the foot of the bulwark, outside and in, with a rusty streak below
    o = Pt('scuppers', 'hole', .5)
    for zz in ((3.6, 1.9, 0.6, -1.9, -3.4, -4.9) if big else (2.3, .95, -.95, -2.4)):
        s = h.s(-zz); d = (.11 if big else .08)/L2; z0 = h.edge_z(s)+.045; z1 = z0+(.075 if big else .055)
        for inner, lift in ((True, -.006), (False, .006)):
            f = h.Pin if inner else h.P; v = [f(s_, h.u_at(s_, z_, inner))+h.N(s_, .9)*lift for s_, z_ in ((s-d, z0), (s+d, z0), (s+d, z1), (s-d, z1))]; o.poly(v, [(s*L2, 0), (s*L2+.2, 0), (s*L2+.2, .08), (s*L2, .08)], 141, h.N(s, .9)*(-1 if inner else 1))
    mirror(o)
    # rope fenders over the side
    fe = Pt('fenders', 'rope', .7)
    for zz in ((2.6, -2.7) if big else (1.75, -1.9)):
        s = h.s(-zz); k_ = 1.35 if big else 1.; p = h.P(s, .90)+h.N(s, .90)*(.045+.075*k_); tube(fe, [p+[0, 0, .20*k_], p+[0, 0, .13*k_], p+[0, 0, -.10*k_], p+[0, 0, -.24*k_], p+[0, 0, -.29*k_]], [.022, .072*k_, .085*k_, .066*k_, .02], 142+zz, 5, Y, (0, 1))
        r = h.P(s, 1.); tube(fe, [p+[0, 0, .19*k_], r+h.N(s, 1.)*[1, 1, 0]*(.085 if big else .055)+[0, 0, .02], r+[-.02, 0, .062 if big else .046], r+[-(.17 if big else .12), 0, .04], r+[-(.17 if big else .12), 0, -.12]], .015 if big else .012, 144+zz, 3, Y, (0, 0))
    mirror(fe)
    # ---- helmsman's bench, on the starboard side
    S = R['helmsman']['seat']; c = np.array([S[0], -S[2], S[1]]); be = Pt('bench', 'spar', .85); dk = h.deck(S[0], -S[2]); wd = .215; c = c+[-.115, -.025, 0]
    if big:
        be.box(c+[0, 0, -.018], (Y, -X, Z), (.42, wd, .020), 150, .985, ('d',)); lk = Pt('locker', 'coaming', .8, 1); hh = (c[2]-.036-dk+.06)/2; lk.box([c[0], c[1], dk-.06+hh], (Y, -X, Z), (.39, wd-.025, hh), 151, 1., ('d', 'u'))
        iron.box(c+[wd-.012, 0, -.13], AX, (.012, .05, .035), 152, 1.)
    else:
        be.box(c+[0, 0, -.018], (Y, -X, Z), (.375, wd, .020), 150, .985, ('d',))
        for y in (-.27, .02): be.box([c[0]+.175, c[1]+y, (c[2]-.036+dk)/2], AX, (.022, .035, (c[2]-.036-dk)/2+.02), 151+y, 1., ('d', 'u'))
    # its outer edge follows the planking, its after end stops where that comes too near
    yb = c[1]+(.31 if big else .23)
    for p_ in [be]+([lk] if big else []):
        for v in p_.V:
            leg = not big and v[2] < c[2]-.05
            if v[1] > yb and not leg: v[1] = yb-(.03 if p_ is not be else 0.)
            if big and v[0] < c[0]-.05: v[0] = -min(-v[0], h.x_at(h.s(v[1]), dk+.05)-(.0 if p_ is be else .02))
            if not big and v[0] < c[0]-.05 and not leg: v[0] = -min(-v[0], h.half_beam(h.s(v[1]))-.085)
    # ---- anchor on the foredeck
    if big:
        a0 = at(-.78, 6.55, .05); a1 = at(-1.05, 5.15, .05); d = (a1-a0)/np.linalg.norm(a1-a0); sd = np.cross(Z, d); an = Pt('anchor', 'iron', .8); tube(an, [a0, a1], [.040, .032], 160, 6, Z, (1, 1)); arm = [a0+sd*x-d*y for x, y in ((-.46, -.34), (-.26, -.08), (0, .02), (.26, -.08), (.46, -.34))]; tube(an, arm, [.022, .038, .046, .038, .022], 161, 6, Z, (1, 1))
        for sg in (1, -1): f = a0+sd*sg*.40+d*.25; an.poly([f+sd*sg*.02+d*.16+[0, 0, .04], f+sd*sg*-.12+d*.02+[0, 0, .05], f+sd*sg*.02-d*.10+[0, 0, .05], f+sd*sg*.12+d*.02+[0, 0, .05]], [(0, 0), (.1, 0), (.1, .1), (0, .1)], 162, Z)
        tube(an, [a1-d*.14+[0, 0, -.02], a1-d*.14+[0, 0, .85]], [.022, .022], 163, 5, X, (1, 1)) if False else tube(q, [a1-d*.12-sd*.55+[0, 0, .04], a1-d*.12+[0, 0, .04], a1-d*.12+sd*.55+[0, 0, .05]], [.030, .055, .030], 163, 6, Z, (1, 1))
        tube(an, [a1+d*.06+d*math.cos(t)*.065+sd*math.sin(t)*.065 for t in np.arange(7)/7*2*np.pi], .012, 164, 4, Z, closed=True)
        coil(ro, at(.72, 6.05), .27, 3, .024, 165); coil(ro, at(-1.15, -4.55), .23, 3, .020, 166, 9, .85); coil(ro, at(1.18, -5.75), .20, 3, .018, 167, 9)
    else:                                                     # a four-armed grapnel, as fishermen used
        a0 = at(-.36, 3.72, .10); a1 = at(-.62, 2.72, .05); d = (a1-a0)/np.linalg.norm(a1-a0); sd = np.cross(Z, d); an = Pt('anchor', 'iron', .8); tube(an, [a0, a1], [.026, .020], 160, 5, Z, (1, 1))
        for v in (sd, -sd, Z): tube(an, [a0, a0+v*.12-d*.03, a0+v*.22+d*.10], [.020, .020, .008], 161, 4, d, (0, 1))
        coil(ro, at(.42, 3.62), .17, 3, .017, 165); coil(ro, at(.62, -3.25), .16, 3, .015, 166)
    # ---- water cask, lashed down; the leudo's companionway; the tartana's fore scuttle
    ck = Pt('cask', 'cask', .8)
    if big:
        c = at(.95, -4.30); cask(ck, iron, c, .80, .29, 170); tube(ro, [c+[.0+math.cos(t)*.33, math.sin(t)*.33, .42+.02*math.sin(3*t)] for t in np.linspace(.6, 5.7, 9)]+[at(.55, -4.75, .05)], .013, 171, 4, Z, (0, 0))
        C = lay['cabin']; c = at(0, C['z']); w, l, hi = C['w']/2, C['l']/2, C['high']; k = Pt('cabin', 'coaming', .85, 1); k.box(c+[0, 0, hi/2-.06], (Y, -X, Z), (l, w, hi/2+.06), 172, .97, ('d', 'u', 'f'))
        dr = Pt('doors', 'lid', .9, 1); y0 = l*1.0; dr.poly([c+[-w, y0, -.02], c+[w, y0, -.02], c+[w*.97, y0, hi], c+[-w*.97, y0, hi]], [(-.1, -w), (-.1, w), (hi, w), (hi, -w)], 174, Y)
        sl = Pt('slide', 'lid', 1., 1); a = w+.05; prf = [(-a, -.035), (-a, .0), (-a*.5, .055), (0, .072), (a*.5, .055), (a, .0), (a, -.035)]; ys = [-l-.05, l+.06]; sl.grid([[c+[x, y, hi+z+.01] for x, z in prf] for y in ys], ys, arc([(x, z, 0) for x, z in prf]), 175, lambda p: np.array([np.sign(p[0])*(abs(p[0]) > w), 0, 1]))
        for i, y in enumerate(ys): sl.poly([c+[x, y, hi+z+.01] for x, z in prf], [(4+z, x) for x, z in prf], 176+i, Y*(1 if i else -1))
        iron.box(c+[0, l+.075, hi+.025], AX, (.06, .02, .015), 177, 1.); sl.box(c+[0, -l*.35, hi+.085], (Y, -X, Z), (l*.5, w*.62, .022), 178, .96, ('d',))
    else:
        c = at(.20, -3.42); cask(ck, iron, c, .46, .17, 170)
        F = lay['fore_hatch']; c = at(0, F['z']); k = Pt('scuttle', 'spar', .8, 1); k.box(c+[0, 0, F['high']/2-.02], (Y, -X, Z), (F['l']/2, F['w']/2, F['high']/2), 172, .98, ('d', 'u')); k = Pt('scuttlelid', 'lid', .9, 1); k.box(c+[0, 0, F['high']-.005], (Y, -X, Z), (F['l']/2+.025, F['w']/2+.025, .020), 173, .97, ('d',))
        # the two long poles for the net: straight spars, thick end against thin end and touching all along. Their ends are lashed to the rail (places: R['poles']); amidships, where
        # the rail bulges out from under them, they lie on two crutches
        pf, pa = (np.array([p[0], -p[2], p[1]]) for p in (R['poles']['fore'], R['poles']['aft'])); po = Pt('poles', 'spar', .6, 0, 4); r = R['poles']['thick']
        rr = r*np.array([1., .62]); gap = rr.sum()*.79; ends = []
        for i in range(2):                                   # forward the inner one lies on its place, aft the outer one
            a, b = pf+[gap*(1-i), -.06-.10*i, r], pa+[-gap*i, .06-.12*i, r]; ra, rb = rr[::1 if i == 0 else -1]; tube(po, [a, b], [ra, rb], 180+i, 6, Z, (1, 1)); ends.append((a, b, ra, rb))
        mid = lambda zz: (lambda t: (pf*(1-t)+pa*t)+[gap*(.5-t), 0, 0])((pf[1]+zz)/(pf[1]-pa[1]))
        la = Pt('lashings', 'rope', .7, 0, 4)
        for zz in (1.44, -3.14): p = mid(zz); tube(la, [p+[math.cos(a)*(gap/2+r*.98), 0, r+math.sin(a)*r*1.22] for a in np.arange(7)/7*2*np.pi], .012, 183, 3, Y, closed=True)
        cr = Pt('crutches', 'spar', .8)                      # a crutch: a short arm over the rail, with a peg at each side of the poles
        for zz in (.62, -1.33):         # (between the load places)
            p = mid(zz); s = h.s(-zz); xo = h.P(s, 1.)[0]+.015; xi = p[0]-gap/2-.115; z0 = h.sheer(s)+.030; z1 = p[2]+.006; cr.box([(xo+xi)/2, p[1], (z0+z1)/2], (X, Y, Z), ((xo-xi)/2, .034, (z1-z0)/2), 184+zz, .97)
            for sd in (-1, 1): cr.box([p[0]+sd*(gap/2+.075), p[1], z1+.045], (Y, -X, Z), (.030, .021, .05), 186+zz+sd*.3, .85, ('d',))
        if far:                                              # from afar the two are drawn as one flat bar: the groove between them broke up into a row of dark beads. It takes its paint from the first pole (pack.py)
            fb = Pt('polebar', 'spar', .6, 0, 4); (a, b, ra, rb), (c, d, rc, rd) = ends; k = .866
            sec = lambda o, ro, i_, ri: [o+[ro, 0, 0], o+[ro/2, 0, ro*k], i_+[-ri/2, 0, ri*k], i_+[-ri, 0, 0], i_+[-ri/2, 0, -ri*k], o+[ro/2, 0, -ro*k]]
            A, B = sec(a, ra, c+[0, a[1]-c[1], 0], rc), sec(b, rb, d+[0, b[1]-d[1], 0], rd); c0 = (sum(A)+sum(B))/12; fb.grid([A, B], [0, 1.], range(7), 0, lambda p: (p-c0)*[1, 0, 1], closed=True)
            for G_, sg_ in ((A, -Y), (B, Y)): fb.poly(G_, [(0, 0)]*6, 0, sg_)
        nets(h, R)
    # sweeps, buckets and the like are left out: the deck must stay clear for the load


if __name__ == '__main__':
    for n in list(HULLS)+['tartana_half']:
        P = build(n); T = {p.name: sum(len(f)-2 for f in p.F) for p in P}; print(n, sum(T.values()), T)
