"""E2: the arms of the man and the woman while they carry something, worked out from the game's own figures.

The walk is baked (one mesh for each moment, kit/people/people.res), and in it the hands swing 40 cm: nothing could be held
in them. So the arms are bent once more here, for each way of holding, and only somebody who carries is drawn with them; the
people themselves, their clothes and their walk stay as they are.

How: the walk is taken apart again. From the way the corners move, the chest, upper arm, forearm and hand are found as
stiff pieces, and the elbow and wrist as the points where two of them stay together. Each corner of the arms, sleeves and
shoulders gets its share of each piece. Then the arms are placed so that the hands are where the load is, in the frame of
the chest: the chest's own movement in each moment carries the arms and the load together.

Run (numpy, scipy):
  godot --headless --path godot -s res://tools/bake_holds.gd -- dump <folder>
  python3 tools/kit/people/new/holds.py <folder>
  godot --headless --path godot -s res://tools/bake_holds.gd -- pack <folder>      (writes godot/kit/people/holds.res)

Coordinates: a figure looks along +z, y is up, +x is its LEFT. "The average body" is the standing figure turned and moved
as the chest is on the average of the walk."""
import json, os, sys
import numpy as np
from scipy.optimize import nnls
from scipy.spatial import cKDTree

ARMS = {"man": (2, 23), "woman": (3, 31)}            # the arms' own pieces of the mesh (right, left)
WALK = 16                                             # moments of the walk; the 17th mesh is standing

# Where the hand goes, from the shoulder, as shares of the arm's length (out to the side, up, ahead), and which way the elbow
# points. One for the man, one for the woman where hers differs.
HOLDS = {
    "front": {"sides": ("right", "left"), "hand": {"man": (.065, -.565, .62), "woman": (.09, -.565, .62)}, "elbow": (.35, -1, -.55)},
    "shoulder": {"sides": ("right",), "hand": {"man": (.10, .20, .40), "woman": (.12, .20, .40)}, "elbow": (.55, -.8, .45)},
    "hang": {"sides": ("right",), "hand": {"man": (.33, -.935, .02), "woman": (.37, -.92, .02)}, "elbow": (.3, 0, -1)},
    "push": {"sides": ("right", "left"), "hand": {"man": (.055, -.66, .50), "woman": (.085, -.64, .50)}, "elbow": (.55, -.45, -1)},   # HC2: both hands on the handles of a sack truck (HC1: a hand cart)
}


def unit(v):
    return v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-12)


def stiff(a, b):
    """The turn and move that takes the points a nearest to b."""
    ca, cb = a.mean(0), b.mean(0)
    u, _, vt = np.linalg.svd((a - ca).T @ (b - cb))
    r = vt.T @ np.diag([1, 1, np.sign(np.linalg.det(vt.T @ u.T))]) @ u.T
    return r, cb - r @ ca


def motion(v, mask):
    """From standing to each moment, of the corners in mask."""
    return [stiff(v[WALK][mask], v[f][mask]) for f in range(WALK + 1)]


def grow(v, mask, ids, tol, rounds=6):
    """The corners of ids that move with mask as one stiff piece, and how it moves."""
    for _ in range(rounds):
        m = motion(v, mask)
        miss = np.zeros(len(ids))
        for f in range(WALK + 1):
            miss = np.maximum(miss, np.linalg.norm(v[WALK][ids] @ m[f][0].T + m[f][1] - v[f][ids], axis=1))
        new = np.zeros_like(mask)
        new[ids[miss < tol]] = True
        if new.sum() < 12 or (new == mask).all():
            break
        mask = new
    return mask, m


def joint(m1, m2):
    """The point that two pieces keep in common."""
    a = np.concatenate([p[0] - q[0] for p, q in zip(m1, m2)])
    b = np.concatenate([q[1] - p[1] for p, q in zip(m1, m2)])
    return np.linalg.lstsq(a, b, rcond=None)[0]


def pieces(idx, stand):
    """The mesh's separate pieces (corners at one place belong together)."""
    _, weld = np.unique(np.round(stand * 1e4).astype(np.int64), axis=0, return_inverse=True)
    weld = weld.ravel()
    p = np.arange(weld.max() + 1)

    def top(a):
        while p[a] != a:
            p[a] = p[p[a]]
            a = p[a]
        return a
    for t in idx:
        a, b, c = (top(weld[i]) for i in t)
        p[b] = a
        p[top(c)] = a
    return np.unique(np.array([top(i) for i in range(len(p))])[weld], return_inverse=True)[1]


class Figure:
    def __init__(self, folder, kind):
        self.kind, self.folder = kind, folder
        rd = lambda n, t, w: np.fromfile(f"{folder}/{kind}_{n}.bin", t).reshape(-1, w)
        self.idx = rd("frames_idx", np.int32, 3)
        self.part = rd("frames_part", np.float32, 1)[:, 0].astype(int)     # 0 its own colour, 1 shirt, 2 trousers, 3 cap, 4 skin
        self.v = np.array([rd(f"frames_v{i:02d}", np.float32, 3) for i in range(WALK + 1)])
        self.s = s = self.v[WALK]
        self.n = n = len(s)
        self.lab = pieces(self.idx, s)
        every, y = np.arange(n), s[:, 1]
        self.top = top = y.max()
        chest = (self.part == 1) & (np.abs(s[:, 0]) < .09) & (y > .66 * top) & (y < .80 * top)
        _, self.mc = grow(self.v, chest, every[(y > .60 * top) & (y < .82 * top) & (np.abs(s[:, 0]) < .16)], .006)
        r = sum(m[0] for m in self.mc[:WALK]) / WALK
        u, _, vt = np.linalg.svd(r)
        r = u @ vt
        c = s[chest].mean(0)
        t = np.mean([m[0] @ c + m[1] for m in self.mc[:WALK]], 0) - r @ c
        self.r, self.t = r, t
        self.x = s @ r.T + t                                               # the average body
        self.nor = rd(f"frames_n{WALK:02d}", np.float32, 3) @ r.T
        self.tan = rd(f"frames_t{WALK:02d}", np.float32, 4)[:, :3] @ r.T
        self.chest = [(m[0] @ r.T, m[1] - m[0] @ r.T @ t) for m in self.mc]   # from the average body to each moment
        self.arm = {side: self._arm(side, lab) for side, lab in zip(("right", "left"), ARMS[kind])}
        self.shoulder = self.arm["right"]["joints"][0]                     # (the left one is badly fixed by its small swing: the right one, mirrored)

    def _arm(self, side, lab):
        s, v, every, part = self.s, self.v, np.arange(self.n), self.part
        ids = every[self.lab == lab]
        y0 = s[ids][:, 1].min()

        def band(a, b, of):
            m = np.zeros(self.n, bool)
            m[of[(s[of][:, 1] > y0 + a) & (s[of][:, 1] < y0 + b)]] = True
            return m
        _, hand = grow(v, band(-1, .12, ids), ids, .005)
        _, fore = grow(v, band(.19, .27, ids), ids, .004)
        far = s[:, 0] < -.10 if side == "right" else s[:, 0] > .10
        with_sleeve = np.unique(np.concatenate([ids, every[(part == 1) & far]]))
        _, upper = grow(v, band(.40, .50, with_sleeve), with_sleeve, .006)
        j = [self.r @ p + self.t for p in (joint(self.mc, upper), joint(upper, fore), joint(fore, hand))]
        out = {"joints": j, "hand": self.x[ids[s[ids][:, 1] < y0 + .17]].mean(0), "ids": ids}
        # each corner's shares: what mix of the four pieces' movements gives its own
        cand = np.unique(np.concatenate([ids, every[far & np.isin(part, (0, 1, 4)) & (s[:, 1] > .56 * self.top) & (s[:, 1] < .845 * self.top)]]))
        p = [np.array([s[cand] @ m[0].T + m[1] for m in q[:WALK]]) for q in (self.mc, upper, fore, hand)]
        w = np.zeros((self.n, 4))
        w[:, 0] = 1
        worst = 0
        for k, i in enumerate(cand):
            b = np.stack([q[:, k].ravel() for q in p], 1)
            y = v[:WALK, i].ravel()
            g, _ = nnls(np.vstack([b, 3 * np.ones(4)]), np.r_[y, 3.])
            w[i] = g / g.sum()
            worst = max(worst, np.abs(b @ w[i] - y).max())
        bodice = (part == 0)                                              # (stiff cloth over the blouse: it goes only a little with the arm)
        w[bodice, 1:] *= .4
        w[bodice, 0] = 1 - w[bodice, 1:].sum(1)
        print(f"  {side}: shoulder {np.round(j[0], 3)} elbow {np.round(j[1], 3)} wrist {np.round(j[2], 3)} hand {np.round(out['hand'], 3)}, "
              f"{int((w[:, 0] < .98).sum())} corners go with the arm, worst miss {worst * 1000:.0f} mm")
        out["w"] = w
        return out

    def covered(self):
        """Skin with cloth over it (within 4 cm, standing): it must not show through when the cloth is bent."""
        skin = np.flatnonzero((self.part == 4) & (self.s[:, 1] > .56 * self.top) & (self.s[:, 1] < .86 * self.top))
        cloth = self.idx[(self.part[self.idx] != 4).all(1)]
        n = self.nor @ self.r                                              # normals of the standing body
        hit = through(self.s[skin], n[skin], self.s[cloth], 0.0, .04)
        out = np.zeros(self.n, bool)
        out[skin[np.isfinite(hit)]] = True
        for side in ("right", "left"):                                     # the bare arm below the sleeve is not covered
            ids = self.arm[side]["ids"]
            cuff = self.s[(self.part == 1) & (self.arm[side]["w"][:, 0] < .5)][:, 1].min()
            out[ids] = self.s[ids][:, 1] > cuff + .012
        return out


def through(p, d, tri, lo, hi):
    """How far along d from each p the first triangle is (between lo and hi), else inf."""
    a, e1, e2 = tri[:, 0], tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]
    mid, far = tri.mean(1), np.linalg.norm(tri - tri.mean(1)[:, None], axis=2).max(1)
    out = np.full(len(p), np.inf)
    for i in range(len(p)):
        near = np.flatnonzero(np.linalg.norm(mid - p[i], axis=1) < far + max(abs(lo), abs(hi)))
        if not len(near):
            continue
        q = np.cross(d[i], e2[near])
        det = (e1[near] * q).sum(1)
        ok = np.abs(det) > 1e-12
        inv = np.where(ok, 1 / np.where(ok, det, 1), 0)
        s = p[i] - a[near]
        u = (s * q).sum(1) * inv
        r = np.cross(s, e1[near])
        w = (r * d[i]).sum(1) * inv
        t = (e2[near] * r).sum(1) * inv
        ok &= (u >= -1e-4) & (w >= -1e-4) & (u + w <= 1.0002) & (t >= lo) & (t <= hi)
        if ok.any():
            out[i] = np.abs(t[ok]).min()
    return out


def bend(p, h, l1, l2, pole):
    """Shoulder at p, hand wanted at h: where the elbow and the hand come to be."""
    d = h - p
    far = min(np.linalg.norm(d), (l1 + l2) * .9995)
    d = unit(d)
    a = (l1 * l1 - l2 * l2 + far * far) / (2 * far)
    return p + d * a + unit(pole - d * (pole @ d)) * np.sqrt(max(0, l1 * l1 - a * a)), p + d * far


def pose(f, hold):
    """The average body with its arms in this hold: places, normals, tangents, how much each corner goes with them, hands."""
    H = HOLDS[hold]
    x, nor, tan = f.x.copy(), f.nor.copy(), f.tan.copy()
    much, hands = np.zeros(f.n), {}
    for side in H["sides"]:
        out = np.array([-1, 1, 1]) if side == "right" else np.array([1, 1, 1])     # towards that side
        ps = f.shoulder * (np.array([1, 1, 1]) if side == "right" else np.array([-1, 1, 1]))
        e0, h0 = f.arm[side]["joints"][1], f.arm[side]["hand"]
        l1, l2 = np.linalg.norm(e0 - ps), np.linalg.norm(h0 - e0)
        e1, h1 = bend(ps, ps + np.array(H["hand"][f.kind]) * out * (l1 + l2), l1, l2, np.array(H["elbow"], float) * out)
        u0, f0, u1, f1 = unit(e0 - ps), unit(h0 - e0), unit(e1 - ps), unit(h1 - e1)
        hinge0 = unit(np.cross(u0, f0)) if np.linalg.norm(np.cross(u0, f0)) > .05 else np.array([-1., 0, 0])
        c1 = np.cross(u1, f1)
        hinge1 = unit(c1) if np.linalg.norm(c1) > .03 else unit(hinge0 - u1 * (hinge0 @ u1))   # (the elbow bends one way only)
        frame = lambda a, h: np.stack([a, h, np.cross(a, h)], 1)
        ru, rf = frame(u1, hinge1) @ frame(u0, hinge0).T, frame(f1, hinge1) @ frame(f0, hinge0).T
        moves = [(np.eye(3), np.zeros(3)), (ru, ps - ru @ ps), (rf, e1 - rf @ e0), (rf, e1 - rf @ e0)]
        w = f.arm[side]["w"]
        g = 1 - w[:, 0] > .004
        mix = lambda what, place: sum(w[g, k:k + 1] * (what[g] @ r.T + (t if place else 0)) for k, (r, t) in enumerate(moves))
        x[g], nor[g], tan[g] = mix(f.x, True), unit(mix(f.nor, False)), unit(mix(f.tan, False))
        a = np.clip((1 - w[:, 0] - .004) / .10, 0, 1)
        much = np.maximum(much, np.where(g, a * a * (3 - 2 * a), 0))
        hands[side] = h1
        print(f"  {hold} {side}: elbow {np.round(e1, 3)} hand {np.round(h1, 3)}")
    # skin under cloth is drawn in a little, more where the bent cloth would let it through
    cov = np.flatnonzero(f.cov & (sum(1 - f.arm[s]["w"][:, 0] for s in H["sides"]) > .004))
    cloth = f.idx[(f.part[f.idx] != 4).all(1)]
    ease = np.ones(f.n)
    for side in H["sides"]:
        ids = f.arm[side]["ids"]
        cuff = f.s[ids][f.cov[ids]][:, 1].min()
        ease[ids] = np.clip((f.s[ids][:, 1] - cuff) / .05, 0, 1)
    before = np.isfinite(through(x[cov], -nor[cov], x[cloth], 0, .03)).sum()
    x[cov] -= nor[cov] * (.010 * ease[cov])[:, None]
    for _ in range(3):
        deep = through(x[cov], -nor[cov], x[cloth], 0, .035)
        m = np.isfinite(deep)
        x[cov[m]] -= nor[cov[m]] * ((deep[m] + .004) * ease[cov[m]])[:, None]
    much[cov] = 1
    print(f"     skin through the cloth at {before} corners before, {np.isfinite(through(x[cov], -nor[cov], x[cloth], 0, .03)).sum()} after")
    return x, nor, tan, much, hands


def main(folder):
    told = {"holds": list(HOLDS)}
    for kind in ARMS:
        print(kind)
        f = Figure(folder, kind)
        f.cov = f.covered()
        got = {h: pose(f, h) for h in HOLDS}
        rd = lambda n, t, w: np.fromfile(f"{folder}/{kind}_{n}.bin", t).reshape(-1, w)
        far = cKDTree(f.s).query(rd(f"far_v{WALK:02d}", np.float32, 3))       # the light figure's corners are some of the full one's
        assert far[0].max() < 1e-4
        for level, ids in (("frames", np.arange(f.n)), ("far", far[1])):
            with open(f"{folder}/holds_{kind}_{level}.bin", "wb") as o:
                for h in HOLDS:
                    x, nor, tan, much, _ = got[h]
                    np.c_[x[ids], much[ids]].astype(np.float32).tofile(o)
                    np.c_[nor[ids], np.zeros(len(ids))].astype(np.float32).tofile(o)
                    np.c_[tan[ids], np.zeros(len(ids))].astype(np.float32).tofile(o)
        point = {}
        for h in HOLDS:
            hands = got[h][4]
            point[h] = (sum(hands.values()) / len(hands)).tolist()
        s = f.shoulder                                                      # on the shoulder: its top, not the hand
        near = f.x[(f.part == 1) & (np.abs(f.x[:, 0] - s[0] + .02) < .035) & (np.abs(f.x[:, 2] - s[2]) < .10)]
        point["shoulder"] = [float(s[0] - .02), float(near[:, 1].max()), float(s[2])]
        told[kind] = {"chest": [np.c_[r, t].tolist() for r, t in f.chest], "points": point, "tall": float(f.top),
                      "counts": {"frames": int(f.n), "far": int(len(far[1]))}}
        print("  points", {k: np.round(v, 3).tolist() for k, v in point.items()}, "tall %.3f" % f.top)
    json.dump(told, open(f"{folder}/holds.json", "w"))


if __name__ == "__main__":
    main(sys.argv[1])
