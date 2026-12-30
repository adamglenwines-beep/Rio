"""FEAST2 (30 Dec 2026): how the people stand, turn, bend down and sit on the evening of lights on the water (claude/the-feast.md), worked out from the game's own standing figures.

holds.py takes the walk apart and finds the arms; here the legs, the belly, the chest and the head are added as stiff pieces with soft shares, and the figure is put into each posture: the feet and the hands
are told where to be, the knees and elbows follow. A posture is one "key": where every corner of the figure is. The game goes softly from one key to another (shaders/evening_people.gdshader).

Run (numpy, scipy; half a minute):
  godot --headless --path godot -s res://tools/bake_holds.gd -- dump <folder>
  python3 tools/kit/people/new/evening.py <folder> [picture.png]        (the picture: every key of both, to look at)
  godot --headless --path godot -s res://tools/bake_evening.gd -- <folder>      (writes godot/kit/people/evening.res)

Coordinates as in holds.py: a figure looks along +z, y is up, +x is its LEFT. Lengths below are for the man (1.72 m); the woman's are less by her height."""
import json, sys
import numpy as np
from scipy.spatial import cKDTree
import holds as H

STAND = {"pelvis": (0, 0, 0), "tip": 0, "pitch": 0, "yaw": 0, "roll": 0, "nod": 0, "turn": 0, "right": None, "left": None, "feet": None, "toes": (0, 0), "knees": (0, 0), "edge": None, "gather": 0}


def P(**k):
    return {**STAND, **k}


HANG = (-.355, .70, .03)                                   # the hand with the lantern: a little away from the body
CLASP = ((-.025, .945, .27), (.045, .925, .285))
SIT = dict(pelvis=(0, -.775, .24), tip=-6, feet=((-.13, -.36, .70), (.13, -.40, .66)), toes=(12, 18), knees=(.1, .1), edge=.44, gather=1)
REST = dict(pelvis=(0, -.835, -.02), tip=-14, feet=((-.12, .075, .50), (.10, .075, .58)), toes=(0, 0), knees=(.12, .12), gather=1)
# the keys, in the shader's order. (`_2`, `_3`: on the way there)
KEYS = {
    "stand": P(),
    "left": P(yaw=13, turn=36, nod=3, pelvis=(.012, 0, 0)),
    "right": P(yaw=-13, turn=-36, nod=3, pelvis=(-.012, 0, 0)),
    "down": P(pitch=6, nod=24),                             # (a grown-up looks down to a child)
    "point": P(yaw=8, turn=6, right=(-.12, 1.40, .62), roll=-2),
    "stoop": P(pelvis=(0, -.47, -.12), tip=20, pitch=66, nod=-30, right=(-.08, .05, .60), left=(.21, .42, .36), feet=((-.12, .155, -.22), (.13, .085, .13)), toes=(38, 0), knees=(.12, .16), gather=.5),
    "sit": P(pitch=14, nod=6, right=(-.19, .16, .43), left=(.20, .165, .42), **SIT),
    "sit_left": P(pitch=10, yaw=12, turn=36, nod=2, right=(-.19, .16, .43), left=(.20, .165, .42), **{**SIT, "feet": ((-.13, -.385, .60), (.13, -.355, .75)), "toes": (6, 24)}),
    "sit_right": P(pitch=16, yaw=-12, turn=-36, nod=4, right=(-.19, .16, .43), left=(.20, .165, .42), **{**SIT, "feet": ((-.13, -.335, .77), (.13, -.40, .59)), "toes": (24, 6)}),
    "rest": P(pitch=34, nod=-12, right=(.02, .40, .45), left=(-.02, .37, .47), **REST),
    "rest_left": P(pitch=30, yaw=10, turn=34, nod=-10, right=(.02, .40, .45), left=(-.02, .37, .47), **REST),
    "rest_right": P(pitch=34, yaw=-10, turn=-34, nod=-8, right=(.02, .40, .45), left=(-.02, .37, .47), **REST),
    "sit_low": P(pitch=44, nod=-16, right=(-.05, .13, .62), left=(.07, .12, .63), **SIT),                      # (forearms on the knees, the back round)
    "clasp": P(pitch=3, nod=9, right=CLASP[0], left=CLASP[1]),     # (the hands together before the body)
    "clasp_left": P(yaw=13, turn=36, nod=4, right=CLASP[0], left=CLASP[1]),
    "clasp_right": P(yaw=-13, turn=-36, nod=4, right=CLASP[0], left=CLASP[1]),
    "lamp": P(right=HANG),
    "lamp_left": P(yaw=13, turn=36, nod=3, right=HANG),
    "lamp_right": P(yaw=-13, turn=-36, nod=3, right=HANG),
}
HERS = {                                                   # (a long skirt: she keeps her feet together, and on the beach her knees low)
    "sit_left": {"feet": SIT["feet"], "toes": SIT["toes"]}, "sit_right": {"feet": SIT["feet"], "toes": SIT["toes"]},
    **{n: {"feet": ((-.10, .075, .74), (.10, .075, .78)), "right": (-.10, .30, .42), "left": (.06, .30, .44), "knees": (.05, .05), "toes": (-10, -10)} for n in ("rest", "rest_left", "rest_right")},
    "sit_3": {"feet": ((-.10, -.09, .56), (.10, -.12, .60)), "toes": (6, 8), "knees": (.05, .05)}, "rest_3": {"feet": ((-.10, .078, .46), (.10, .078, .50)), "knees": (.05, .05)},
}
WAYS = {"stoop": 2, "sit": 3, "rest": 3}                   # so many keys on the way from standing to there
# Sitting down, softly: the back stays up, one hand goes back to the ground and takes the weight, then he is down; on a quay one leg goes over the edge before the other.
LOW = dict(right=(-.30, .56, .02), left=(.24, .56, .20), knees=(.10, .10))
DOWN = {
    "sit": [P(pelvis=(0, -.21, -.11), tip=9, pitch=15, nod=-4, gather=.35, **LOW),
            P(pelvis=(0, -.50, -.10), tip=2, pitch=22, nod=-6, right=(-.34, .24, -.10), left=(.21, .47, .32), knees=(.13, .13), gather=.7),
            P(pelvis=(0, -.765, .10), tip=-10, pitch=20, nod=-4, right=(-.34, .04, -.04), left=(.21, .30, .40), feet=((-.13, .078, .47), (.13, -.13, .62)), toes=(0, 8), knees=(.12, .1), edge=.44, gather=1)],
    "rest": [P(pelvis=(0, -.21, -.11), tip=9, pitch=15, nod=-4, gather=.35, **LOW),
             P(pelvis=(0, -.52, -.13), tip=2, pitch=24, nod=-6, right=(-.34, .22, -.14), left=(.21, .44, .30), knees=(.13, .13), gather=.7),
             P(pelvis=(0, -.80, -.09), tip=-14, pitch=26, nod=-6, right=(-.34, .04, -.20), left=(.12, .42, .36), feet=((-.12, .078, .34), (.11, .078, .42)), knees=(.12, .12), gather=1)],
}


def turn(x=0., y=0., z=0.):
    x, y, z = np.radians([x, y, z])
    rx = np.array([[1, 0, 0], [0, np.cos(x), -np.sin(x)], [0, np.sin(x), np.cos(x)]])
    ry = np.array([[np.cos(y), 0, np.sin(y)], [0, 1, 0], [-np.sin(y), 0, np.cos(y)]])
    rz = np.array([[np.cos(z), -np.sin(z), 0], [np.sin(z), np.cos(z), 0], [0, 0, 1]])
    return ry @ rx @ rz


def smooth(a, b, x):
    k = np.clip((x - a) / (b - a), 0, 1)
    return k * k * (3 - 2 * k)


def about(r, p, to=None):
    """Turned by r about p, and p moved to `to`."""
    p = np.asarray(p, float)
    return r, (p if to is None else np.asarray(to, float)) - r @ p


def after(a, b):
    """First b, then a."""
    return a[0] @ b[0], a[0] @ b[1] + a[1]


def put(m, p):
    return m[0] @ np.asarray(p, float) + m[1]


def limb(a, b, c, a1, c1, pole):
    """Upper and lower piece of a limb a-b-c with its ends at a1 and c1 (as far as it reaches): their moves, and where the middle and the end come to be."""
    l1, l2 = np.linalg.norm(b - a), np.linalg.norm(c - b)
    b1, c1 = H.bend(a1, c1, l1, l2, H.unit(pole))
    u0, f0, u1, f1 = H.unit(b - a), H.unit(c - b), H.unit(b1 - a1), H.unit(c1 - b1)

    def hinge(u, f, like):
        h = np.cross(u, f)
        h = H.unit(h) if np.linalg.norm(h) > .04 else H.unit(like - u * (u @ like))
        return h if h @ like > 0 else -h
    like = H.unit(np.cross(u1, H.unit(pole)))
    like0 = H.unit(np.cross(u0, H.unit(pole0(pole))))
    h1, h0 = hinge(u1, f1, -like), hinge(u0, f0, -like0)
    fr = lambda d, h: np.stack([d, h, np.cross(d, h)], 1)
    ru, rf = fr(u1, h1) @ fr(u0, h0).T, fr(f1, h1) @ fr(f0, h0).T
    return (ru, a1 - ru @ a), (rf, b1 - rf @ b), b1, c1


def pole0(pole):
    """Where the joint points while the figure stands: knees ahead, elbows back."""
    return np.array([0, 0, 1.]) if pole[2] > .5 else np.array([0, 0, -1.])


class Evening(H.Figure):
    def __init__(self, folder, kind):
        super().__init__(folder, kind)
        rd = lambda n, w: np.fromfile(f"{folder}/{kind}_{n}.bin", np.float32).reshape(-1, w)
        self.n0, self.t0 = rd(f"frames_n{H.WALK:02d}", 3), rd(f"frames_t{H.WALK:02d}", 4)
        s, T = self.s, self.top
        self.k = k = T / 1.722
        self.waist, self.back, self.neck = np.array([0, .585 * T, -.01]), np.array([0, .70 * T, -.02]), np.array([-.02, .845 * T, .045])
        y = s[:, 1]
        self.w_belly, self.w_chest, self.w_head = smooth(.545 * T, .625 * T, y), smooth(.625 * T, .735 * T, y), smooth(.835 * T, .885 * T, y)
        # the arms, from the average body to the standing one
        c = self.chest[H.WALK]
        self.joints = {}
        for side in ("right", "left"):
            sh = self.shoulder * (np.array([1, 1, 1]) if side == "right" else np.array([-1, 1, 1]))
            self.joints[side] = [put(c, q) for q in (sh, self.arm[side]["joints"][1], self.arm[side]["hand"])]
        # the legs
        shoe = (self.part == 0) & (y < .11)
        self.legs = {}
        for side, sg in (("right", -1), ("left", 1)):
            f = s[shoe & (s[:, 0] * sg > 0)]
            ankle = np.array([f[:, 0].mean(), .085 * k, f[:, 2].min() + .075])
            hip = np.array([sg * .088 * k, .525 * T, 0])
            mid = (hip + ankle) / 2 + np.array([0, .02, 0])
            d = H.unit(ankle - hip)
            ahead = H.unit(np.array([0, 0, 1.]) - d * d[2])
            self.legs[side] = [hip, mid + ahead * .045, ankle]
        arms = (1 - self.arm["right"]["w"][:, 0]) + (1 - self.arm["left"]["w"][:, 0])
        wide = .10 if kind == "woman" else .022
        cloth = (self.part == 2) | (self.part == 0) & (y > .11)
        left = np.where(cloth | (y > .3 * T), smooth(-wide, wide, s[:, 0]), (s[:, 0] > 0) * 1.)
        low = (y < .60 * T) & (arms < .02)
        self.w_leg = {}
        for side, share in (("right", 1 - left), ("left", left)):
            hip, knee, ankle = self.legs[side]
            down = smooth(hip[1] + .07, hip[1] - .12, y) * low
            sh = smooth(knee[1] + .07, knee[1] - .07, y)
            ft = smooth(ankle[1] + .04, ankle[1] - .015, y) * (((self.part == 0) & (y < .11)) | (self.part == 4))
            self.w_leg[side] = share[:, None] * np.stack([down * (1 - sh), down * sh * (1 - ft), down * sh * ft], 1)
        self.cloth = cloth & low
        self.axis = np.zeros(self.n)                                      # how far ahead the leg is that a corner of her skirt goes with
        for side, share in (("right", 1 - left), ("left", left)):
            q = np.array(self.legs[side])[::-1]
            self.axis += share * np.interp(y, q[:, 1], q[:, 2])
        self.hang = smooth(.60 * T, .46 * T, y) * self.cloth * (.62 if kind == "woman" else 0)

    def posed(self, p, hands=None):
        k, s = self.k, self.s.copy()
        s[:, 2] += (self.axis - s[:, 2]) * self.hang * p["gather"]         # (a skirt falls on the legs when they bend)
        hips = np.array([0, .525 * self.top, 0])
        up = about(turn(p["tip"]), hips, hips + np.array(p["pelvis"]) * k)
        half = after(up, about(turn(p["pitch"] / 2, p["yaw"] / 2, p["roll"] / 2), self.waist))
        chest = after(half, about(turn(p["pitch"] / 2, p["yaw"] / 2, p["roll"] / 2), self.back))
        head = after(chest, about(turn(p["nod"], p["turn"]), self.neck))
        moves, much = [], []
        rest = np.ones(self.n)
        at = {}
        for i, side in enumerate(("right", "left")):
            sg = -1 if side == "right" else 1
            hip, knee, ankle = self.legs[side]
            to = ankle if p["feet"] is None else np.array(p["feet"][i]) * k
            a, b, _, end = limb(hip, knee, ankle, put(up, hip), to, np.array([sg * p["knees"][i], .25, 1.]))
            foot = about(turn(p["toes"][i]), ankle, end)
            w = self.w_leg[side]
            moves += [a, b, foot]
            much += [w[:, 0], w[:, 1], w[:, 2]]
            rest = rest - w.sum(1)
            j = self.joints[side]
            hand = put(chest, j[2])
            want = p[side]
            if isinstance(want, tuple) and len(want) == 2:         # (on the way: so much of the way from hanging)
                want = hand * (1 - want[1]) + np.array(want[0]) * k * want[1]
            elif want is not None:
                want = np.array(want) * k
            w = self.arm[side]["w"]
            if want is not None:
                pole = chest[0] @ np.array([sg * .55, -.5, -1.])
                a, b, _, end = limb(*j, put(chest, j[0]), want, pole)
                hand = end
            else:
                a = b = chest
            at[side] = hand
            moves += [a, b]
            much += [w[:, 1] * rest, (w[:, 2] + w[:, 3]) * rest]
            rest = rest * w[:, 0]
        for m, w in ((head, self.w_head), (chest, self.w_chest), (half, self.w_belly)):
            moves.append(m)
            much.append(rest * w)
            rest = rest * (1 - w)
        moves.append(up)
        much.append(rest)
        v = sum(w[:, None] * (s @ m[0].T + m[1]) for m, w in zip(moves, much))
        n = sum(w[:, None] * (self.n0 @ m[0].T) for m, w in zip(moves, much))
        t = sum(w[:, None] * (self.t0[:, :3] @ m[0].T) for m, w in zip(moves, much))
        # cloth lies on the ground, or on the edge he sits on, and does not go through it
        c, e = self.cloth, p["edge"]
        g = .006 + .012 * (np.sin(s[:, 0] * 31) + np.sin(s[:, 2] * 27) + 1) * .5
        if e is None:
            v[c, 1] = np.maximum(v[c, 1], np.minimum(g[c], np.maximum(s[c, 1], .004)))
        else:
            behind = c & (v[:, 2] < e * k)
            over = behind & (v[:, 1] < -.16)
            v[over, 2] = e * k + .012
            lies = behind & ~over & (v[:, 1] < g)
            v[lies, 1] = g[lies]
        return v, H.unit(n), H.unit(t), at


def mixed(a, b, u):
    """A posture between two."""
    out = {}
    for q in STAND:
        x, y = a[q], b[q]
        if q in ("right", "left"):
            if x is None and y is None:
                out[q] = None
            elif x is None:
                out[q] = (y, u)
            elif y is None:
                out[q] = (x, 1 - u)
            else:
                out[q] = tuple(np.array(x) * (1 - u) + np.array(y) * u)
        elif q == "edge":
            out[q] = y if u > .5 else x
        else:
            out[q] = tuple(np.array(x) * (1 - u) + np.array(y) * u) if isinstance(y, tuple) else x * (1 - u) + y * u
    return out


def keys(f):
    """Every key by name, with those on the way."""
    feet = tuple(tuple(f.legs[s][2] / f.k) for s in ("right", "left"))
    full = lambda p: {**p, "feet": p["feet"] or feet}
    st = full(KEYS["stand"])
    out = {}
    for name, p in KEYS.items():
        p = full({**p, **(HERS.get(name, {}) if f.kind == "woman" else {})})
        n = WAYS.get(name, 0)
        for i in range(n):
            u = (i + 1) / (n + 1)
            if n == 2:
                out[f"{name}_{i + 1}"] = mixed(st, p, u)
            else:
                out[f"{name}_{i + 1}"] = full({**DOWN[name][i], **(HERS.get(f"{name}_{i + 1}", {}) if f.kind == "woman" else {})})
        out[name] = p
    return out


def picture(figs, path):
    """All keys of both, seen from ahead and aside: flat, in five plain colours."""
    from PIL import Image, ImageDraw
    tone = {0: (90, 70, 55), 1: (190, 180, 160), 2: (80, 95, 130), 3: (150, 70, 60), 4: (205, 160, 125)}
    names = list(figs[0][1])
    W, Hh, S = 230, 330, 150
    img = Image.new("RGB", (W * len(names), Hh * 2 * len(figs)), (40, 44, 52))
    dr = ImageDraw.Draw(img)
    for r, (f, got) in enumerate(figs):
        for q, view in enumerate((-60, 35)):
            R = turn(0, view)
            for c, n in enumerate(names):
                v = got[n][0] @ R.T
                x, y = W * (c + .5) + v[:, 0] * S - 20 * np.sign(view) * 0, Hh * (2 * r + q + .80) - v[:, 1] * S
                t = f.idx
                nn = H.unit(np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]))
                z = v[t][:, :, 2].mean(1)
                gy = Hh * (2 * r + q + .80)
                dr.line([(W * c, gy), (W * c + W, gy)], fill=(80, 86, 96))
                for i in np.argsort(z):
                    l = .45 + .55 * abs(nn[i] @ np.array([.4, .6, .7]))
                    k = tone[int(f.part[t[i, 0]])]
                    dr.polygon([(x[j], y[j]) for j in t[i]], fill=tuple(int(a * min(1, l)) for a in k))
                dr.text((W * c + 6, Hh * (2 * r + q) + 6), n, fill=(230, 230, 230))
    img.save(path)


def main(folder, look=None):
    told, figs = {}, []
    for kind in H.ARMS:
        f = Evening(folder, kind)
        got = {n: f.posed(p) for n, p in keys(f).items()}
        assert np.abs(got["stand"][0] - f.s).max() < .03, np.abs(got["stand"][0] - f.s).max()
        got["stand"] = (f.s, H.unit(f.n0), H.unit(f.t0[:, :3]), got["stand"][3])
        figs.append((f, got))
        rd = lambda n, w: np.fromfile(f"{folder}/{kind}_{n}.bin", np.float32).reshape(-1, w)
        far = cKDTree(f.s).query(rd(f"far_v{H.WALK:02d}", 3))
        assert far[0].max() < 1e-4
        for level, ids in (("frames", np.arange(f.n)), ("far", far[1])):
            with open(f"{folder}/evening_{kind}_{level}.bin", "wb") as o:
                for n in got:
                    v, nn, t, _ = got[n]
                    np.c_[v[ids], np.ones(len(ids))].astype(np.float32).tofile(o)
                for n in got:
                    for what in (got[n][1], got[n][2]):
                        np.c_[np.round((what[ids] * .5 + .5) * 255), np.zeros(len(ids))].astype(np.uint8).tofile(o)
        told[kind] = {"hand": [got[n][3]["right"].tolist() for n in got], "counts": {"frames": int(f.n), "far": int(len(far[1]))}, "tall": float(f.top)}
    told["keys"] = list(figs[0][1])
    json.dump(told, open(f"{folder}/evening.json", "w"))
    print(told["keys"])
    if look:
        picture(figs, look)


if __name__ == "__main__":
    main(*sys.argv[1:])
