"""T4 (26 Dec 2026): what makes a sailing gozzo of the new gozzo: mast with its step, partner and clamp, the rudder on its pintles, the tiller,
the two oars laid out of the way, cleats for the ropes. The hull is the rowing gozzo's own (gozzo.py), not touched. Same frame: bow at -Y,
z = 0 the water, metres. The mast, the yard and the sail stand where the old sailing gozzo had them (../boats_sail.py gozzo_vela()).
  run.sh sail.py            counts the triangles and writes the block "rig" of godot/data/sail_gozzo.json (places in the game's frame)
sail_bake.py paints the sheet, sail_pack.py makes the game's files."""
import json
import math
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))+'/'
sys.path.insert(0, HERE+'../big_boats')
import numpy as np
import timber
from timber import Pt, tube, arc

L_, B_, FREE, DRAFT = 6.6, 2.12, .50, .36
def sheer(s): return FREE+.16*s*s+.30*s**6-.10*s**5
def half_beam(s): return B_/2*max(0., 1-abs(s)**(2. if s < 0 else 2.3))**.5
def keel_z(s): e = sheer(-1. if s < 0 else 1.); return e-(e+DRAFT)*max(0., 1-abs(s)**8)**.5
FLOOR = keel_z(0)+.19
X, Y, Z = np.eye(3); AX = (X, Y, Z); unit = lambda v: np.asarray(v, float)/np.linalg.norm(v)

# ---- the rig, as the old sailing gozzo had it (measured from its script)
MS = -.44                                                    # the forward seat
RAKE = math.radians(7); UP = np.array([0, -math.sin(RAKE), math.cos(RAKE)])
FOOT = np.array([0, MS*L_/2, keel_z(MS)+.2]); MAST = 3.6; TOP = FOOT+UP*MAST; MR = (.062, .040)
HANGS = TOP+np.array([0, -.104, -.35]); FORE = np.array([0, -L_/2-.15, sheer(-1.)+.45]); YARD = 7.0; ALONG = unit(HANGS-FORE); PEAK = FORE+ALONG*YARD
SEAT = sheer(MS)-.215                                        # the seat's upper side
on_mast = lambda z: FOOT+UP*((z-FOOT[2])/UP[2])
CLEAT = on_mast(1.02)+np.array([0, .078, 0])                 # the halyard is made fast here, on the after side
QUARTER = lambda s: np.array([half_beam(s)-.07, s*L_/2, sheer(s)+.034])
BRACE, SHEET = QUARTER(.80), QUARTER(.70)                    # cleats on the rail: the yard's braces, the sheet

# ---- the sternpost's after face (gozzo.py: the timber is .080 deep and .045 thick to each side), and the rudder's axis outside it
def post(n=400):
    s = np.linspace(.55, .9995, n); p = np.array([[q*L_/2, keel_z(q)] for q in s]); d = np.gradient(p, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); o = np.c_[d[:, 1], -d[:, 0]]
    q = p+o*.080; q = np.vstack([q, [[L_/2+.080, sheer(1.)], [L_/2+.10, sheer(1.)+.15]]]); return q[np.argsort(q[:, 1])]
POST = post(); back = lambda z: float(np.interp(z, POST[:, 1], POST[:, 0]))                    # how far aft the post reaches at height z
Z1, Z2 = .10, .70                                            # the two pintles: just over the water, and under the rail
TILT = (back(Z2)-back(Z1))/(Z2-Z1); GAP = .012
OUT = max(back(z)-(back(Z1)+TILT*(z-Z1)) for z in np.linspace(Z1, 1.0, 60))+GAP+.026           # the axis lies just clear of the bulge of the post
axis = lambda z: np.array([0, back(Z1)+TILT*(z-Z1)+OUT, z]); AD = unit(axis(1.)-axis(0.)); AFT = unit(np.cross(X, AD)); AFT = AFT if AFT[1] > 0 else -AFT
HEAD = 1.20; TILL = 1.115; LOW = keel_z(.8)+.02              # the rudder's top, the tiller's height at its head, and the rudder's foot: above the keel, so that it clears the beach
TIL = 1.18                                                   # the tiller's length


def cleat(q, c, way, up, k, key):
    way, up = unit(way), unit(up); side = np.cross(up, way); q.box(c+up*k*.28, (way, side, up), (k*.42, k*.20, k*.30), key, .9, ('d',)); q.box(c+up*k*.68, (way, side, up), (k*1.25, k*.17, k*.15), key+.4, .82)


def build():
    timber.parts.clear()
    # ---- mast: foot on the raised floor board, through the forward seat; worn round spar, a little thicker where it passes the seat
    q = Pt('mast', 'mast', .95); a = np.linspace(0, 1, 7); hd = 1-.35/MAST; fw = np.cross(UP, X); fw = fw if fw[1] < 0 else -fw
    tube(q, [FOOT+UP*MAST*t for t in (0., .10, .14, .30, .52, .74, hd-.03, hd+.02, .985, 1.0)], [MR[0]*.93, MR[0]*1.02, MR[0], MR[0]*.985, MR[0]*.92, MR[0]*.80, MR[1]*1.08, MR[1]*1.02, MR[1]*.92, MR[1]*.62], 101, 9, fw, (0, 1))
    # the masthead: cheeks for the sheave the halyard runs over, between two iron bands
    q = Pt('cheeks', 'fitting', 1.); c = FOOT+UP*MAST*hd; q.box(c+UP*.02, (UP, X, fw), (.135, .058, .050), 102, .9)
    ir = Pt('bands', 'iron', .8); [tube(ir, [FOOT+UP*(MAST*t-.014), FOOT+UP*(MAST*t+.014)], [r, r], 103+t, 9, fw, (1, 1)) for t, r in ((hd-.050, MR[1]*1.22), (.968, MR[1]*1.10))]
    # step on the floor: a block with the mast's foot let into it
    q = Pt('step', 'fitting', 1.); f = on_mast(FLOOR+.05); q.box((0, f[1]+.01, FLOOR+.055), (Y, X, Z), (.165, .105, .040), 105, .93, ('d',))
    for d in (1, -1): q.box((0, f[1]+d*.105, FLOOR+.108), (X, Y, Z), (.075, .028, .022), 106+d*.3, .9, ('d',))
    # partner: a thick board across the seat, the mast through it, and wedges
    p = on_mast(SEAT+.02); q.box((0, p[1], SEAT+.018), (X, Y, Z), (.25, .135, .018), 107.4, .985, ('d',))
    w = on_mast(SEAT+.036); tube(q, [w, w+UP*.030], [.100, .078], 108, 8, fw, (0, 1))
    # the clamp: an iron collar round the mast with a leg to each side, bolted through board and seat
    c = on_mast(SEAT+.098); ir = Pt('clamp', 'iron', .9); tube(ir, [c-UP*.022, c+UP*.022], [MR[0]*1.13, MR[0]*1.13], 109, 10, fw, (1, 1))
    for d in (1, -1):
        a0 = np.array([d*.072, p[1], SEAT+.098]); a1 = np.array([d*.125, p[1], SEAT+.044]); m = (a0+a1)/2; v = unit(a1-a0); ir.box(m, (v, Y, np.cross(v, Y)), (.043, .017, .005), 110+d, 1.)
        ir.box((d*.165, p[1], SEAT+.041), (X, Y, Z), (.045, .017, .005), 111+d, 1., ('d',)); tube(ir, [(d*.180, p[1], SEAT+.044), (d*.180, p[1], SEAT+.058)], [.013, .011], 112+d, 6, Y, (0, 1))
    # cleats: the halyard's on the mast, for braces and sheet on the rail
    q = Pt('cleats', 'fitting', 1.); cleat(q, CLEAT-np.array([0, .020, 0]), UP, Y, .062, 113)
    for i, (c, s) in enumerate(((BRACE, .80), (SHEET, .70))):
        way = np.array([half_beam(s+.01)-half_beam(s-.01), .02*L_/2, sheer(s+.01)-sheer(s-.01)])
        for d in (1, -1): cleat(q, c*[d, 1, 1], way*[d, 1, 1], Z, .055, 114+i+d*.2)
    # ---- the rudder: three planks, its fore edge along the post, wider below; it turns about the axis
    zz = [LOW, LOW+.05, -.05, .12, .34, .56, .78, .97, 1.08, HEAD]; cw = [.262, .315, .318, .276, .220, .176, .146, .128, .120, .112]; tk = .021
    fo = [min(max(back(z)+GAP-axis(z)[1], -.21), -.016) if z < 1.05 else -.040 for z in zz]
    q = Pt('rudder', 'rudder', 1., 1, 1); G = [[axis(z)+AFT*a-X*tk*.72, axis(z)+AFT*(a+.012)-X*tk, axis(z)+AFT*(c-.05)-X*tk*.9, axis(z)+AFT*c-X*tk*.35, axis(z)+AFT*c+X*tk*.35, axis(z)+AFT*(c-.05)+X*tk*.9, axis(z)+AFT*(a+.012)+X*tk, axis(z)+AFT*a+X*tk*.72] for z, a, c in zip(zz, fo, cw)]
    lz = arc([axis(z) for z in zz]); ac = [[a, a+.012, c-.05, c] for a, c in zip(fo, cw)]
    q.grid([g[:4] for g in G], lz, ac, 121, lambda p: -X); q.grid([g[4:][::-1] for g in G], lz, ac, 121, lambda p: X)
    q.grid([[g[3], g[4]] for g in G], lz, [.42, .435], 122, lambda p: AFT); q.grid([[g[0], g[7]] for g in G], lz, [.46, .49], 122, lambda p: -AFT)
    for i, d in ((0, -Z), (-1, Z)): q.poly(G[i], [(-.4+(c-axis(zz[i]))@AFT, c[0]+i*.3) for c in G[i]], 123, d)
    # its head: a cheek of hard wood on each side, that the tiller goes through
    q = Pt('head', 'fitting', 1., 0, 1); hc = axis(TILL)+AFT*.045; [q.box(hc+X*d*(tk+.011), (AD, AFT, X*d), (.105, .072, .012), 124+d, .93, ('d',)) for d in (1, -1)]
    # tiller: through the head, forward over the after deck, thinner and smooth where the hand holds it
    q = Pt('tiller', 'tiller', 1., 0, 1); pv = axis(TILL); rise = .10
    tube(q, [pv+AFT*.170, pv+AFT*.05, pv+[0, -.10, .012], pv+[0, -.45, .055], pv+[0, -.80, .070], pv+[0, -TIL+.14, .062], pv+[0, -TIL+.03, .056], pv+[0, -TIL, .055]], [.022, .026, .027, .024, .020, .019, .021, .014], 126, 7, Z, (1, 1))
    ir = Pt('pin', 'iron', .8, 0, 1); k = pv-[0, .055, -.008]; tube(ir, [k-Z*.050, k+Z*.050], [.009, .009], 127, 5, Y, (0, 1)); ir.box(k+Z*.052, AX, (.016, .016, .006), 127.5, 1.)
    # pintles: a strap round the rudder with a pin, in an eye on the post; both of iron
    st = Pt('straps', 'iron', .8, 0, 1); ey = Pt('gudgeons', 'iron', .8, 0, 0)
    for i, z in enumerate((Z1, Z2)):
        c = axis(z); w = float(np.interp(z, zz, cw)); a = float(np.interp(z, zz, fo))+.004; b_ = w*.86; [st.box(c-AD*.020+AFT*(a+b_)/2+X*d*(tk+.003), (AFT, AD, X*d), ((b_-a)/2, .017, .004), 128+i+d*.2, 1., ('d',)) for d in (1, -1)]
        tube(st, [c-AD*.062, c+AD*.030], [.0125, .0125], 130+i, 6, Y, (1, 1)); st.box(c-AD*.020+AFT*.014, (AFT, X, AD), (.022, tk+.006, .017), 131+i, 1.)
        e = c-AD*.030; tube(ey, [e-AD*.014, e+AD*.014], [.024, .024], 132+i, 8, Y, (1, 1)); b = back(e[2]); g_ = e[1]-b
        ey.box(np.array([0, (b-.075+e[1]-.012)/2, e[2]]), (Y, X, Z), ((g_+.063)/2, .012, .013), 133+i, 1.)
        for d in (1, -1): ey.box((d*.049, b-.085, e[2]+.004), (Y, Z, X*d), (.075, .015, .004), 134+i+d*.2, 1., ('d',))
    # ---- the two oars, laid along the sides on the forward and the middle seat, blades to the bow, clear of mast, load and tiller
    import gozzo_oar as O
    for d in (1, -1): O.laid('oar_%s' % 'ps'[d < 0], np.array([d*OAR[0][0], OAR[0][1], OAR[0][2]]), np.array([d*OAR[1][0], OAR[1][1], OAR[1][2]]), 140)
    return timber.parts


OAR = ((.735, 1.38, .535), (.515, -2.36, .312))              # where an oar's handle end and its blade's tip lie (port side)


def game(p): return [round(float(p[0]), 3), round(float(p[2]), 3), round(float(-p[1]), 3)]


def places():
    stem = (sheer(-1.)+.20, L_/2+.05)
    return dict(length=7.06, hull_length=L_, beam=2.18, draught=.44, mast_foot=game(FOOT), mast_head=game(TOP), mast_thick=[MR[0], MR[1]], yard_hangs=game(HANGS), yard_length=YARD, yard_thick=.050, yard_fore_end=game(FORE), yard_peak=game(PEAK),
                sheet=dict(port=game(SHEET+[0, 0, .03]), starboard=game((SHEET+[0, 0, .03])*[-1, 1, 1])), rudder_axis=[game(axis(LOW)), game(axis(HEAD))],
                tiller=dict(pivot=game(axis(TILL)), length=TIL, hand=game(axis(TILL)+[0, -TIL+.14, .062])), rope_man=dict(rope_from=game(FOOT+UP*(MAST-.31)+[.052, 0, 0]), rope_to=game(CLEAT+[0, .015, .03])), cleat=game(CLEAT), bitts=dict(stern=game(BRACE+[0, 0, .015])), stem=[round(v, 3) for v in stem])


if __name__ == '__main__':
    P = build(); n = {p.name: sum(len(f)-2 for f in p.F) for p in P}; print(sum(n.values()), n)
    print('axis out of the post %.3f m; blade ahead of the axis at the foot %.3f' % (OUT, back(LOW)-axis(LOW)[1]))
    f = HERE+'../../../../godot/data/sail_gozzo.json'
    if os.path.exists(f):
        d = json.load(open(f)); d['rig'].update(places()); t = json.dumps(d, indent=1, ensure_ascii=False)
        import re
        t = re.sub(r'\[\s+([-0-9.,\s]+?)\s+\]', lambda m: '['+re.sub(r'\s+', ' ', m[1])+']', t); open(f, 'w').write(t+'\n'); print('wrote', f)
    else: print(json.dumps(places()))
