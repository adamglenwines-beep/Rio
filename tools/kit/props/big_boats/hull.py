"""The two big boats' hulls as numbers (T1, 24 Dec 2026): planking, keel, sheer, deck, and where everything stands. No Blender in here.
Work frame as the gozzo's: metres, bow at -Y, z up;  game(): (x, y, z) -> (x, z, -y), so that in the game y is up, the bow at +Z and
port at +X. z = 0 is the water. s runs from -1 (bow) to 1 (stern) along the hull, u from 0 (keel) to 1 (rail)."""
import math
import numpy as np


class Hull:
    def __init__(h, name, L, B, FB, DR, k2, kb, ks, bow, stern, BW, camber, stem_r, post_r, m=(1.35, 1.25), dead=.30, th=.045):
        h.name, h.L, h.B, h.FB, h.DR, h.k2, h.kb, h.ks, h.bow, h.stern, h.BW, h.camber, h.stem_r, h.post_r, h.m, h.dead, h.TH = name, L, B, FB, DR, k2, kb, ks, bow, stern, BW, camber, stem_r, post_r, m, dead, th

    def sheer(h, s): return h.FB+h.k2*s*s+(h.kb if s < 0 else h.ks)*abs(s)**5

    def half_beam(h, s):
        p, e = h.bow if s < 0 else h.stern
        return h.B/2*max(0., 1-abs(s)**p)**e

    def keel_z(h, s):
        """the keel's own line: a round forefoot, a flat run, a straight sternpost that leans aft (the rudder hangs on it)"""
        y = s*h.L/2; base = -h.DR+.16*h.DR*max(0., -s)**2
        if s < 0:
            t = max(0., 1-(y+h.L/2)/h.stem_r); return base+(h.sheer(-1.)-base)*(1-max(0., 1-t**2.3)**(1/1.75))
        t = max(0., 1-(h.L/2-y)/h.post_r); return base+(h.sheer(1.)-base)*t

    def P(h, s, u):
        b = h.half_beam(s); zk = h.keel_z(s); H = h.sheer(s)-zk; m = h.m[0]+h.m[1]*max(0., 1-s*s)**1.5; ph = u*math.pi/2
        x = b*math.sin(ph)**(2/m); z = zk+H*(1-max(0., math.cos(ph))**(2/m)); z += h.dead*(x/(h.B/2))*(1-u)**2*max(0., 1-s*s)
        return np.array([x, s*h.L/2, z])

    def N(h, s, u):
        e = 1e-4; n = np.cross(h.P(min(s+e, 1), u)-h.P(max(s-e, -1), u), h.P(s, min(u+e, 1))-h.P(s, max(u-e, 0))); l = np.linalg.norm(n)
        return np.array([0, 0, -1.]) if l < 1e-12 else n/l

    def Pin(h, s, u, o=0.): return h.P(s, u)-h.N(s, u)*(h.TH+o)

    def u_at(h, s, z, inner=True):
        f = h.Pin if inner else h.P
        if f(s, 0)[2] >= z: return 0.
        lo, hi = 0., 1.
        for _ in range(30):
            m = (lo+hi)/2
            if f(s, m)[2] < z: lo = m
            else: hi = m
        return lo

    def x_at(h, s, z, inner=True): return max(0., (h.Pin if inner else h.P)(s, h.u_at(s, z, inner))[0])
    def edge_z(h, s): return h.sheer(s)-h.BW

    def deck_z(h, s, x=0.):
        """the deck's height: arched, highest on the middle line"""
        k = round(s, 5)
        if not hasattr(h, '_xe'): h._xe = {}
        if k not in h._xe: h._xe[k] = h.x_at(s, h.edge_z(s))
        xe = h._xe[k]; return h.edge_z(s)+h.camber*max(0., xe*xe-x*x)/(h.B/2)**2

    def s(h, y): return y/(h.L/2)
    def deck(h, x, y): return h.deck_z(h.s(y), x)


def game(p): return np.array([p[0], p[2], -p[1]])


# Tartana: 13.1 m over all with the bowsprit, a slim bow, low rail, flat deck. Leudo: 19.2 m, broad and full, an arched deck (0.73 m on the boat of 1924), high ends.
TARTANA = Hull('tartana', L=9.72, B=3.10, FB=.74, DR=.94, k2=.20, kb=.46, ks=.22, bow=(1.75, .68), stern=(2.5, .55), BW=.42, camber=.14, stem_r=1.7, post_r=.30, m=(1.35, 1.15), dead=.30, th=.035)
LEUDO = Hull('leudo', L=15.10, B=5.30, FB=1.05, DR=1.45, k2=.30, kb=.72, ks=.42, bow=(2.3, .52), stern=(2.5, .50), BW=.50, camber=.70, stem_r=2.3, post_r=.42, m=(1.35, 1.35), dead=.30, th=.05)
HULLS = {'tartana': TARTANA, 'leudo': LEUDO}

# Where things stand, in the GAME's frame (z towards the bow, x to port). Heights over the deck where they are; rig() turns them into places.
LAY = {
    'tartana': dict(
        mast=dict(z=.75, lean=1.0, high=7.30, r=(.115, .075)), hang=.32, fore_end=(0., 2.05, 5.35), yard=(12.6, .085),
        bowsprit=dict(side=-.17, z0=3.55, over0=.70, end=(-.17, 1.85, 7.88), r=(.075, .045)), stem_head=.42, post_head=.10,
        tiller=(1.20, .80), rudder=dict(chord=.50, gap=.055), seat=(-.62, .43, .85), rope_man=(.46, -.30, .85),
        hatch=dict(z=-1.05, w=1.10, l=1.20, high=.36), fore_hatch=dict(z=2.02, w=.56, l=.56, high=.20), windlass=dict(z=3.12, w=1.10), nets=(-2.55, 1.15),
        shrouds=(-.45, -1.05), sheet=(-3.10,), bitts=(4.02,), quarter=(-3.35,), crates=[(-.72, 1.35), (.72, 1.35), (-.74, 2.05), (.74, 2.05), (-.98, -.30), (-.98, -.95), (.86, -1.0), (-.98, -1.6), (.83, -1.66), (0., 1.36)]),
    'leudo': dict(
        mast=dict(z=.70, lean=13.0, high=8.60, r=(.17, .11)), hang=.35, fore_end=(0., 3.35, 7.85), yard=(16.9, .115),
        bowsprit=dict(side=-.22, z0=6.10, over0=.85, end=(-.22, 2.72, 11.16), r=(.105, .06)), stem_head=1.05, post_head=.06,
        tiller=(1.25, .80), rudder=dict(chord=.76, gap=.065), seat=(-.62, .43, .85), rope_man=(.52, -.30, .85),
        hatch=dict(z=2.95, w=2.20, l=2.90, high=.40), cabin=dict(z=-4.35, w=1.05, l=1.15, high=.62), windlass=dict(z=5.45, w=1.55),
        shrouds=(-.55, -1.25, -1.95), sheet=(-5.20,), bitts=(6.35,), quarter=(-5.75,), crates=[(-.80, -1.0), (.80, -1.55), (-.80, -2.05), (.80, -2.60), (-.80, -3.10), (1.62, -.95), (-1.62, -1.55), (1.62, -2.1), (-1.62, -2.65), (1.55, -3.2), (-1.60, 2.2), (1.60, 2.2), (-1.55, 3.4), (1.55, 3.4)]),
}


def rig(name):
    """the agreement (godot/data/big_boats.json `rig`): every place another maker needs, game frame"""
    h, L = HULLS[name], LAY[name]; r3 = lambda p: [round(float(v), 3) for v in p]; at = lambda x, z, up=0.: r3((x, h.deck(x, -z)+up, z))
    m = L['mast']; a = math.radians(m['lean']); foot = np.array([0, h.deck(0, -m['z']), m['z']]); d = np.array([0, math.cos(a), math.sin(a)]); head = foot+d*m['high']
    hang = head-d*L['hang']+np.array([0, 0, 1.])*(m['r'][1]+L['yard'][1]+.02)
    f = np.array(L['fore_end']); yd = (hang-f)/np.linalg.norm(hang-f); rail = lambda z, o=0.: r3((h.half_beam(h.s(-z))+o, h.sheer(h.s(-z))+.05, z)); both = lambda p: {'port': p, 'starboard': [-p[0], p[1], p[2]]}
    ax_t = np.array([0, h.sheer(1.)+.35, -h.L/2-L['rudder']['gap']-.05]); sl = h.post_r/(h.sheer(1.)+h.DR)       # the axis lies along the sternpost
    axis = lambda y: r3((0, y, -(h.L/2+L['rudder']['gap']+.05+(y-h.sheer(1.))*sl)))
    zs = -h.L/2+.85-.05; feet = h.deck(0, -zs); ty = feet+L['tiller'][1]; piv = axis(ty)
    ht = L['hatch']; hy = h.deck(0, -ht['z'])
    rm = L['rope_man']; rz = m['z']+rm[1]; ry = h.deck(rm[0], -rz)
    bs = L['bowsprit']; b0 = (bs['side'], h.deck(0, -bs['z0'])+bs['over0'], bs['z0'])
    out = dict(
        length=round(bs['end'][2]-axis(-h.DR+.05)[2]+L['rudder']['chord'], 3), hull_length=h.L, beam=h.B, draught=round(h.DR+(.11 if name == 'tartana' else .15), 3),
        mast_foot=r3(foot), mast_head=r3(head), mast_thick=list(m['r']), yard_hangs=r3(hang), yard_length=L['yard'][0], yard_thick=L['yard'][1], yard_fore_end=r3(f), yard_peak=r3(f+yd*L['yard'][0]),
        sheet=both(rail(L['sheet'][0], -.06)), shrouds=dict(head=r3(head-d*(L['hang']+.18)), port=[rail(m['z']+z, .05) for z in L['shrouds']], starboard=[[-q[0], q[1], q[2]] for q in (rail(m['z']+z, .05) for z in L['shrouds'])]),
        bowsprit=[r3(b0), r3(bs['end'])], bowsprit_thick=list(bs['r']), stem_head=r3((0, h.sheer(-1.)+L['stem_head'], h.L/2+.05)),
        rudder_axis=[axis(-h.DR+.05), axis(ty+.10)], tiller=dict(pivot=piv, length=L['tiller'][0], hand=r3((0, ty, piv[2]+.85)), deck=round(feet, 3), hard_over=25.),
        helmsman=dict(seat=r3((L['seat'][0], feet+L['seat'][1], piv[2]+L['seat'][2])), deck=round(feet, 3), side='starboard', looks=[1, 0, .35]),
        rope_man=dict(stands=r3((rm[0], h.deck(rm[0], -(rz-.45)), rz-.45)), looks=[0, 0, 1], rope_from=r3(head-d*(L['hang']+.10)+np.array([.10, 0, 0])), rope_to=r3((rm[0], ry+rm[2], rz)), deck=round(ry, 3)),
        hatch=dict(centre=r3((0, hy+ht['high'], ht['z'])), width=ht['w'], length=ht['l'], height=ht['high'], deck=round(hy, 3)),
        load=[at(x, z)+[90. if i % 5 == 4 else 0.] for i, (x, z) in enumerate(L['crates'])],
        rail=dict(over_deck=h.BW+.04, bow=round(h.sheer(-1.)+.04, 3), middle=round(h.sheer(0.)+.04, 3), stern=round(h.sheer(1.)+.04, 3)))
    big = name == 'leudo'; bz = L['bitts'][0]; bx = .50 if big else .27; qz = L['quarter'][0]; k = 1.35 if big else 1.
    out['bitts'] = dict(bow=at(bx, bz, .17 if big else .12), stern=r3((h.half_beam(h.s(-qz))-.035, h.sheer(h.s(-qz))+.05+.03*k, qz)), about='bow: one post, on the port side (not mirrored); stern: a cleat on the rail, one on each side')
    if name == 'tartana':
        z, x = L['nets']; out['nets'] = dict(centre=at(0, z), half=[x, .62]); out['poles'] = dict(side='port', length=5.2, thick=.045, fore=rail(1.75, -.06), aft=rail(-3.45, -.06))
    return out


if __name__ == '__main__':
    import json, sys
    f = sys.argv[1]
    try: D = json.load(open(f))
    except FileNotFoundError: D = {}
    for n in HULLS:
        D.setdefault(n, {})['rig'] = rig(n); print(n, json.dumps(D[n]['rig']))
        h = HULLS[n]; print([(s, round(h.half_beam(s), 2), round(h.sheer(s), 2), round(h.deck_z(s), 2)) for s in (-.95, -.8, -.6, -.3, 0, .3, .6, .8, .95)])
    D['about_rig'] = "T1: the new tartana and leudo. `rig` = the places the hull, the rig, the sail and the crew share: metres in the boat's own frame, [x, y, z] with y up, the water at y = 0, the bow at +z, port at +x. Made by tools/kit/props/big_boats/hull.py from the same numbers as the hull: change them there, not here. mast_foot, mast_head = the middle line of the mast from the deck to its top; yard_hangs = the middle of the yard where the halyard holds it when the sail is up; yard_fore_end, yard_peak = its two ends then; sheet = where the sail's sheet comes down to the rail; shrouds = from `head` to the points on the rail; tiller: `hand` = where the helmsman holds it, `deck` = the deck under his feet; rope_man: he stands at `stands` and the halyard runs straight from `rope_from` to the pin at `rope_to`; hatch: `centre` = the middle of its cover's top; load = free places on the deck [x, y, z, yaw]."
    if D.get('about') == D['about_rig']: del D['about']
    json.dump(D, open(f, 'w'), indent='\t')
