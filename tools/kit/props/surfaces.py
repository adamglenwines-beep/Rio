"""AS1 (28 Dec 2026): better wood, wicker and iron for the props: lays the pictures of surfaces_tex.py on the plain models, plank by plank and rod by rod, each plank in a shade of its own, and makes
the bench, the table with chairs, and what lies in the vegetable crate and the grape basket anew. Same names, feet and sizes, never more triangles or draw calls. Needs numpy only, no Blender.

Run:  python3 tools/kit/props/surfaces.py [--only name,name] [--from COMMIT]
then  godot --headless --path godot --import
It starts from the models as they were before (COMMIT, in the history), so it can be run again. Which pieces: PIECES. Which picture, how bright: godot/data/prop_surfaces.json (read by scripts/prop_kit.gd)."""
import json
import math
import os
import random
import struct
import subprocess
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import plants as pl                                               # the leaves and fruit of the pot plants (one picture, one material)

ROOT = os.path.join(HERE, "../../..")
PROPS = "godot/kit/props/"
BEFORE = "9ecdd33b"                                               # the last commit with the plain models
PIECES = ["resources/" + n for n in "crate_stack barrel_group wine_cask olive_basket plank_stack stock_platform log_pile".split()] + ["harbour/" + n for n in "net_rack lobster_pot eel_trap grapnel mooring_post".split()] + \
    ["street/" + n for n in "handcart bench_wood cafe_set".split()] + ["goods/" + n for n in "clay_heap lime_bin salt_tub firewood_stack grape_basket chestnut_basket vegetable_crate wine_press olive_mill oil_jar roof_tile_stack linen_bolts bread_board".split()] + \
    ["market/" + n for n in "stall_canopy stall_table stall_fish display_vegetables display_fruit display_wine_oil basket_stack scales hawker_cart umbrella".split()]
KINDS = {"Wood": "wood", "WoodPaint": "wood", "Iron": "iron", "Wicker": "wicker"}
SIZE = {"wood": (1.0, 0.5), "iron": (0.35, 0.35)}                 # metres that one picture covers: along, across
WEAVE = (0.65, 0.29, 13 / 16.0)                                   # the weave: round, high, its share of the picture (the rest: a peeled cane)
TAU = 2 * math.pi


# ---------------------------------------------------------------- reading and writing
def read(name, commit):
    b = subprocess.run(["git", "-C", ROOT, "show", "%s:%s%s.glb" % (commit, PROPS, name)], capture_output=True, check=True).stdout
    l = struct.unpack("<I", b[12:16])[0]; J = json.loads(b[20:20 + l]); B = b[28 + l:]

    def acc(i):
        a = J["accessors"][i]; v = J["bufferViews"][a["bufferView"]]; n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]; t = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}[a["componentType"]]
        q = np.frombuffer(B, t, a["count"] * n, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, n); return q / {"<u2": 65535.0, "u1": 255.0}[t] if a.get("normalized") else q
    for m in J.get("images", []):                                  # (its own pictures, as the net's: kept as they are)
        v = J["bufferViews"][m["bufferView"]]; m["bytes"] = B[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
    parts = []
    for M in J["meshes"]:
        for p in M["primitives"]:
            A = p["attributes"]; P = acc(A["POSITION"]).astype(float); C = acc(A["COLOR_0"]).astype(float) if "COLOR_0" in A else np.ones((len(P), 4))
            parts.append((M, p, {"P": P, "N": acc(A["NORMAL"]).astype(float), "T": acc(A["TEXCOORD_0"]).astype(float), "C": C if C.shape[1] == 4 else np.c_[C, np.ones(len(C))], "F": acc(p["indices"]).reshape(-1, 3).astype(int)}))
    return J, parts


def write(name, J, parts):
    blob = bytearray(); J["accessors"] = []; J["bufferViews"] = []

    def put(a, comp, typ, target, norm=False, box=False):
        while len(blob) % 4:
            blob.append(0)
        J["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, "target": target}); blob.extend(a.tobytes()); d = {"bufferView": len(J["bufferViews"]) - 1, "componentType": comp, "count": len(a), "type": typ}
        if norm:
            d["normalized"] = True
        if box:
            d["min"] = [float(x) for x in a.min(0)]; d["max"] = [float(x) for x in a.max(0)]
        J["accessors"].append(d); return len(J["accessors"]) - 1
    for m in J.get("images", []):
        while len(blob) % 4:
            blob.append(0)
        q = m.pop("bytes"); J["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(q)}); blob.extend(q); m["bufferView"] = len(J["bufferViews"]) - 1
    for M in J["meshes"]:
        M["primitives"] = []
    for M, p, G in parts:
        assert all(np.isfinite(G[k]).all() for k in "PNTC"), name
        M["primitives"].append({"attributes": {"POSITION": put(G["P"].astype("<f4"), 5126, "VEC3", 34962, box=True), "NORMAL": put(G["N"].astype("<f4"), 5126, "VEC3", 34962), "TEXCOORD_0": put(G["T"].astype("<f4"), 5126, "VEC2", 34962),
                                               "COLOR_0": put(np.clip(np.round(G["C"] * 255), 0, 255).astype("u1"), 5121, "VEC4", 34962, norm=True)}, "indices": put(G["F"].ravel().astype("<u4"), 5125, "SCALAR", 34963), "material": p["material"]})
    while len(blob) % 4:
        blob.append(0)
    J["buffers"] = [{"byteLength": len(blob)}]; j = json.dumps(J, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4)
    with open(os.path.join(ROOT, PROPS + name + ".glb"), "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(j) + 8 + len(blob)) + struct.pack("<I4s", len(j), b"JSON") + j + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))


# ---------------------------------------------------------------- laying the pictures on
def pieces_of(P, F):
    """Which plank or rod each corner belongs to: what hangs together is one."""
    w = np.unique(np.round(P * 20000).astype(int), axis=0, return_inverse=True)[1].ravel(); up = list(range(w.max() + 1))

    def top(x):
        while up[x] != x:
            up[x] = up[up[x]]; x = up[x]
        return x
    for a, b, c in w[F]:
        a, b = top(a), top(b); up[b] = a; c = top(c); up[c] = a
    return np.array([top(x) for x in w])


def lay(G, kind, r):
    """New places on the picture for one part. A corner that needs two of them is doubled."""
    P, N, C, F = G["P"], G["N"], G["C"], G["F"]; own = pieces_of(P, F); T = {}; out = {"P": [], "N": [], "T": [], "C": [], "F": []}; seen = {}

    def corner(i, key, uv, shade):
        k = (i, key)
        if k not in seen:
            seen[k] = len(out["P"]); out["P"].append(P[i]); out["N"].append(N[i]); out["T"].append(uv); out["C"].append((*np.clip(C[i][:3] * shade, 0, 1), C[i][3]))
        return seen[k]
    for u in np.unique(own):
        at = own == u; Q = P[at]; mid = (Q.min(0) + Q.max(0)) / 2; s = np.linalg.svd(Q - Q.mean(0), full_matrices=False)[2]; e = np.ptp((Q - mid) @ s.T, axis=0); o = np.argsort(-e); s, e = s[o], e[o]
        for k in range(3):                                          # (the same way round for planks that lie alike)
            if s[k][np.argmax(abs(s[k]))] < 0:
                s[k] = -s[k]
        fs = F[own[F[:, 0]] == u]; many = len(np.unique(np.round(N[at] @ s[1:].T, 1), axis=0)); ring = e[1] > 0.8 * e[0] and e[2] < 0.35 * e[0] and e[0] > 0.1 and len(fs) > 90
        shade = r.uniform(0.80, 1.0); warm = r.uniform(-0.035, 0.035); shade = np.array((shade * (1 + warm), shade, shade * (1 - warm))); go = (r.random(), r.random()); y = np.array((0.0, 1.0, 0.0)); w = np.ptp(Q, axis=0)
        tub = kind == "wood" and many > 8 and len(fs) > 60 and w[0] > 0.2 and abs(w[0] - w[2]) < 0.1 * w[0] and w[1] > 0.12          # a round tub in one piece: its staves stand up
        basket = kind == "wicker" and len(fs) > 200 and e[1] > 0.8 * e[0] and np.ptp(Q[:, 1]) > 0.08; ring = ring and not tub; ax = y if basket or tub else s[2]; a1 = np.array((1.0, 0, 0)) if basket or tub else s[0]; a2 = np.cross(ax, a1)
        bent = np.mean([min(N[f[0]] @ N[f[1]], N[f[1]] @ N[f[2]], N[f[2]] @ N[f[0]]) < 0.995 for f in fs]) > 0.4       # (round, not a square post with worn edges)
        rod = bent and not ring and not basket and not tub and many > 6 and e[0] > 1.5 * e[1] and e[1] < 0.2 and e[1] < 1.35 * e[2]
        if basket or ring or tub:
            D = P - mid; ang = np.arctan2(D @ a2, D @ a1) / TAU; far = np.hypot(D @ a1, D @ a2); wide = far[at].max()
            cr = np.cross(P[fs[:, 1]] - P[fs[:, 0]], P[fs[:, 2]] - P[fs[:, 0]]); solid = np.linalg.norm(cr[abs(cr @ ax) > 0.9 * np.linalg.norm(cr, axis=1)], axis=1).sum() / 4 > 0.5 * math.pi * wide ** 2       # a disc, not a hoop
        for f in fs:
            n = np.cross(P[f[1]] - P[f[0]], P[f[2]] - P[f[0]]); n = n / np.linalg.norm(n) if np.linalg.norm(n) > 1e-10 else N[f[0]]; uv = []        # (a triangle without any size: as its corner looks)
            if basket or ring or tub:
                g = [ang[i] for i in f]; g = [q + 1 if max(g) - q > 0.5 else q for q in g]
            if basket:
                if abs(n[1]) > 0.88:                                 # its bottom: laid flat
                    uv = [((P[i] - mid)[0] / WEAVE[0], 1 - WEAVE[2] * (0.5 + (P[i] - mid)[2] / 2 / max(0.3, wide))) for i in f]; key = "b"
                else:
                    k = max(1, round(TAU * wide * 0.9 / WEAVE[0])); high = max(WEAVE[1], np.ptp(Q[:, 1])); uv = [(q * k, 1 - WEAVE[2] * (0.02 + 0.96 * (P[i][1] - Q[:, 1].min()) / high)) for q, i in zip(g, f)]; key = "s"
            elif tub and abs(n[1]) < 0.8:
                k = max(1, round(TAU * wide / SIZE[kind][1])); uv = [(go[0] + P[i][1] / SIZE[kind][0], q * k) for q, i in zip(g, f)]; key = "v"
            elif ring:
                k = max(1, round(TAU * wide / (WEAVE[0] if kind == "wicker" else SIZE[kind][0]))); width = SIZE[kind][1] if kind != "wicker" else 1
                if kind == "wicker" and abs(n @ ax) > 0.9 and solid:      # a woven floor
                    uv = [((P[i] - mid) @ a1 / WEAVE[0], 1 - WEAVE[2] * (0.5 + (P[i] - mid) @ a2 / max(WEAVE[1], e[1]) * 0.96)) for i in f]; key = "f"
                elif kind == "wicker":
                    uv = [(q * k + go[0], 0.095 + 0.07 * float(N[i] @ ax)) for q, i in zip(g, f)]; key = "r"
                elif abs(n @ ax) > 0.7 and solid:
                    uv = [(go[0] + float((P[i] - mid) @ a1) / SIZE[kind][0], go[1] + float((P[i] - mid) @ a2) / width) for i in f]; key = "d"
                elif abs(n @ ax) > 0.7:
                    uv = [(q * k + go[0], go[1] + far[i] / width) for q, i in zip(g, f)]; key = "t"
                else:
                    uv = [(q * k + go[0], go[1] + float((P[i] - mid) @ ax) / width) for q, i in zip(g, f)]; key = "r"
            elif kind == "wicker" and e[1] > 0.2 and abs(n @ s[2]) > 0.9:      # a woven floor
                uv = [((P[i] - mid) @ s[0] / WEAVE[0], 1 - WEAVE[2] * (0.5 + (P[i] - mid) @ s[1] / max(WEAVE[1], e[1]) * 0.96)) for i in f]; key = "f"
            elif kind == "wicker":
                uv = [(go[0] + float((P[i] - mid) @ s[0]) / 0.65, 0.095 + 0.07 * float(N[i] @ s[1])) for i in f]; key = "c"
            elif rod and abs(n @ s[0]) < 0.75:                                                # a pole: the picture lies on it from two sides
                uv = [(go[0] + float((P[i] - mid) @ s[0]) / SIZE[kind][0], go[1] + abs(math.atan2(N[i] @ s[2], N[i] @ s[1])) * e[1] / 2 / SIZE[kind][1]) for i in f]; key = "p"
            else:
                end = abs(n @ s[0]) > 0.75; sx, sy = SIZE[kind]; k = 0 if end else 1 + int(abs(n @ s[2]) > abs(n @ s[1])); a = s[1] if end else s[0]; b = np.cross(n, a); b = b / np.linalg.norm(b) if np.linalg.norm(b) > 1e-6 else s[2]
                if b[np.argmax(abs(b))] < 0:
                    b = -b
                if end:
                    sx = sx * 0.35                                   # the sawn end: short grain, darker
                uv = [(go[0] + 0.37 * k + float((P[i] - mid) @ a) / sx, go[1] + 0.29 * k + float((P[i] - mid) @ b) / sy) for i in f]; key = 0 if end else tuple(np.round(n, 1))
            dark = shade * (0.78 if key == 0 and kind == "wood" else 1.0)
            out["F"].append([corner(i, (key, int(q[0] - ang[i] > 0.5) if basket or ring or tub else 0) if key != 0 else 0, t, dark) for i, q, t in zip(f, [(v,) for v in g] if basket or ring or tub else [(0,)] * 3, uv)])
    return {k: np.array(v, int if k == "F" else float) for k, v in out.items()}


# ---------------------------------------------------------------- made anew (here y is up, the front is +z)
class Make:
    def __init__(s):
        s.G = {}

    def add(s, slot, vs, ns, fs, shade=None):
        g = s.G.setdefault(slot, {"P": [], "N": [], "C": [], "F": []}); b = len(g["P"]); g["P"] += list(vs); g["N"] += [q / max(1e-9, np.linalg.norm(q)) for q in ns]; g["C"] += [(q, q, q, 1.0) for q in (shade if shade is not None else [1.0] * len(vs))]; g["F"] += [[b + i for i in f] for f in fs]

    def box(s, slot, mid, half, turn=None, skip=()):
        """turn: its three directions"""
        X = np.eye(3) if turn is None else np.array(turn, float); mid = np.array(mid, float)
        for k in range(3):
            for q in (-1, 1):
                if (k, q) in skip:
                    continue
                a, b = X[(k + 1) % 3] * half[(k + 1) % 3], X[(k + 2) % 3] * half[(k + 2) % 3]; c = mid + X[k] * half[k] * q
                s.add(slot, [c - a - b, c + a - b, c + a + b, c - a + b], [X[k] * q] * 4, [(0, 1, 2), (0, 2, 3)] if q > 0 else [(0, 2, 1), (0, 3, 2)])

    def bar(s, slot, pts, wide, deep, side):
        """A bent bar with four edges. side: the direction its width lies in."""
        pts = [np.array(p, float) for p in pts]; side = np.array(side, float); rows = []
        for j, p in enumerate(pts):
            t = pts[min(j + 1, len(pts) - 1)] - pts[max(j - 1, 0)]; t /= np.linalg.norm(t); up = np.cross(t, side); rows.append((p, up / np.linalg.norm(up)))
        for a, b, o in ((1, 0, 1), (-1, 0, 1), (0, 1, 0), (0, -1, 0)):
            vs, ns, fs = [], [], []
            for p, up in rows:
                n = side * a + up * b; x = up if a else side; h = (wide if a else deep) / 2; w = (deep if a else wide) / 2; vs += [p + n * h - x * w, p + n * h + x * w]; ns += [n, n]
            for j in range(len(rows) - 1):
                q = 2 * j; fs += [(q, q + 1, q + 3), (q, q + 3, q + 2)]
            f = fs[0]; vv = np.array(vs)
            if np.cross(vv[f[1]] - vv[f[0]], vv[f[2]] - vv[f[0]]) @ ns[0] < 0:
                fs = [(x, z, y) for x, y, z in fs]
            s.add(slot, vs, ns, fs)

    def turned(s, slot, mid, prof, segs):
        """prof: [(radius, height)], from the foot up."""
        mid = np.array(mid, float)
        for (r0, y0), (r1, y1) in zip(prof, prof[1:]):
            vs, ns, fs = [], [], []; dn = np.array((y1 - y0, r0 - r1)); dn = dn / np.linalg.norm(dn)
            for i in range(segs + 1):
                a = TAU * i / segs; d = np.array((math.cos(a), 0, math.sin(a))); n = d * dn[0] + np.array((0, dn[1], 0)); vs += [mid + d * r0 + (0, y0, 0), mid + d * r1 + (0, y1, 0)]; ns += [n, n]
            for i in range(segs):
                q = 2 * i; f = [(q, q + 1, q + 3), (q, q + 3, q + 2)]; fs += [f[0]] * (r1 > 1e-6) + [f[1]] * (r0 > 1e-6)
            s.add(slot, vs, ns, fs)

    def parts(s, J, mesh, r):
        """In the order of the model's materials."""
        out = []; names = [m["name"] for m in J["materials"]]
        for slot, g in s.G.items():
            G = {k: np.array(v, int if k == "F" else float) for k, v in g.items()}; y = G["P"][:, 1]; G["C"][:, :3] *= (0.66 + 0.34 * np.clip(y / 0.16, 0, 1))[:, None]         # darker at the ground
            G["T"] = np.zeros((len(G["P"]), 2)); out.append((mesh, {"material": names.index(slot)}, lay(G, KINDS[slot], r)))
        return out


def curve(P, n):
    """A smooth line through the points P, n pieces to each stretch."""
    P = [np.array(p, float) for p in P]; Q = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; out = []
    for i in range(1, len(Q) - 2):
        a, b, c, d = Q[i - 1:i + 3]
        for k in range(n):
            t = k / n; out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - 3 * c + d - a) * t ** 3))
    return out + [P[-1]]


def bench(J, mesh, r):
    """Cast iron ends with rolled arms, eight painted slats: 1.6 m wide, seat at 0.46."""
    m = Make(); X = (1, 0, 0); at = lambda x, L: [(x, y, z) for y, z in L]
    for x in (-0.70, 0.70):
        m.bar("Iron", curve(at(x, [(0.02, -0.33), (0.20, -0.235), (0.42, -0.215), (0.62, -0.262), (0.86, -0.335)]), 2), 0.036, 0.034, X)           # the back leg goes up into the back
        m.bar("Iron", curve(at(x, [(0.02, 0.25), (0.13, 0.215), (0.28, 0.255), (0.43, 0.215)]), 2), 0.036, 0.032, X)
        m.bar("Iron", at(x, [(0.435, -0.22), (0.425, 0.0), (0.435, 0.235)]), 0.034, 0.026, X)
        m.bar("Iron", curve(at(x, [(0.17, -0.235), (0.27, -0.10), (0.27, 0.10), (0.17, 0.22)]), 2), 0.026, 0.020, X)                                    # the arch below the seat
        m.bar("Iron", curve(at(x, [(0.665, -0.27), (0.70, -0.10), (0.675, 0.09), (0.665, 0.20), (0.60, 0.262), (0.52, 0.225), (0.535, 0.155), (0.59, 0.165)]), 2), 0.040, 0.024, X)      # the arm, rolled in at its end
        m.bar("Iron", at(x, [(0.44, 0.215), (0.53, 0.222)]), 0.03, 0.026, X)
        for z in (-0.33, 0.25):
            m.box("Iron", (x, 0.010, z), (0.032, 0.010, 0.040), skip=((1, -1),))
    for i, z in enumerate((-0.16, -0.075, 0.01, 0.095, 0.18)):
        a = 0.05 * (i - 2); m.box("WoodPaint", (0, 0.462 + 0.004 * abs(i - 2) ** 1.5, z), (0.80, 0.013, 0.036), turn=[(1, 0, 0), (0, math.cos(a), -math.sin(a)), (0, math.sin(a), math.cos(a))])
    for y, z in ((0.585, -0.222), (0.695, -0.253), (0.805, -0.288)):
        a = -0.30; m.box("WoodPaint", (0, y, z), (0.80, 0.042, 0.012), turn=[(1, 0, 0), (0, math.cos(a), math.sin(a)), (0, -math.sin(a), math.cos(a))])
    return m.parts(J, mesh, r)


def cafe(J, mesh, r):
    """A round iron table on one foot, two folding chairs with painted slats."""
    m = Make(); m.turned("Iron", (0, 0, 0), [(0, 0.725), (0.335, 0.725), (0.35, 0.732), (0.35, 0.752), (0.342, 0.757), (0, 0.757)], 24)
    m.turned("Iron", (0, 0, 0), [(0.045, 0.06), (0.030, 0.17), (0.026, 0.44), (0.034, 0.46), (0.024, 0.49), (0.026, 0.68), (0.07, 0.725)], 9)
    for k in range(3):
        a = TAU * k / 3 + 0.5; d = np.array((math.cos(a), 0, math.sin(a))); m.bar("Iron", [d * q + (0, y, 0) for q, y in ((0.02, 0.14), (0.10, 0.085), (0.19, 0.045), (0.27, 0.012))], 0.042, 0.026, (-d[2], 0, d[0])); m.box("Iron", d * 0.275 + (0, 0.009, 0), (0.028, 0.009, 0.024), turn=[d, (0, 1, 0), np.cross(d, (0, 1, 0))])
    for x, z, turn in ((-0.62, -0.05, 90 + 6), (0.62, 0.05, -90 + 6)):
        a = math.radians(turn); f = np.array((math.sin(a), 0, math.cos(a))); s = np.array((f[2], 0, -f[0])); o = np.array((x, 0, z)); U = np.array((0, 1.0, 0))         # f: the way one looks on it, s: its left
        q = lambda u, y, w: o + s * u + U * y + f * w
        for u in (-0.185, 0.185):
            m.bar("Iron", curve([q(u, 0.0, 0.20), q(u, 0.22, 0.06), q(u, 0.45, -0.145), q(u, 0.66, -0.185), q(u, 0.88, -0.225)], 2), 0.014, 0.024, s)                     # from the front foot up into the back
            m.bar("Iron", curve([q(u * 0.9, 0.0, -0.215), q(u * 0.9, 0.22, -0.02), q(u * 0.9, 0.445, 0.16)], 3), 0.014, 0.024, s)
        for y, w, k in ((0.10, 0.145, 1), (0.10, -0.135, 0.9)):
            m.bar("Iron", [q(-0.185 * k, y, w), q(0.185 * k, y, w)], 0.012, 0.012, f)
        for i, w in enumerate((-0.135, -0.066, 0.003, 0.072, 0.141)):
            m.box("WoodPaint", q(0, 0.462 + (0.006 if i in (0, 4) else 0.0), w), (0.20, 0.010, 0.029), turn=[s, U, -f if np.linalg.det([s, U, f]) < 0 else f])
        for y, w in ((0.69, -0.178), (0.80, -0.199)):
            t = np.array((-0.19)); up = U * math.cos(0.19) - f * math.sin(0.19); out = f * math.cos(0.19) + U * math.sin(0.19); m.box("WoodPaint", q(0, y, w), (0.20, 0.040, 0.010), turn=[s, up, out if np.linalg.det([s, up, out]) > 0 else -out])
    return m.parts(J, mesh, r)


def greens(J, mesh, build, name="Plants"):
    """Fruit and leaves out of the plants' picture, as a part of a prop (scripts/prop_kit.gd gives it the plants' material). build works with z up and the front at -y, as plants.py does."""
    b = pl.Build(0); build(b); turn = lambda a: np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1)
    if name not in [m["name"] for m in J["materials"]]:
        J["materials"].append({"name": name, "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.9}})
    return (mesh, {"material": [m["name"] for m in J["materials"]].index(name)}, {"P": turn(np.array(b.v)), "N": turn(np.array(b.n)), "T": np.array(b.t), "C": np.array(b.c), "F": np.array(b.f)})


def crate_greens(old, r):
    """What lies in the vegetable crate: two cabbages, tomatoes, on a bed of leaves; where the plain ones lay (old: their corners)."""
    lo, hi = old.min(0), old.max(0); hi[1] = 0.33; w, d, h = hi[0] - lo[0], hi[2] - lo[2], hi[1]; x0, z0 = (lo[0] + hi[0]) / 2, (lo[2] + hi[2]) / 2

    def build(b):
        V = pl.V; m = lambda x, y, z: V(x0 + x * w / 2, -z0 + y * d / 2, z)
        for i in range(26):
            b.card(r.choice(["cabbage", "lettuce", "romaine"]), m(r.uniform(-0.80, 0.80), r.uniform(-0.75, 0.75), h - 0.095 + 0.01 * (i % 4)), V(r.uniform(-1, 1), r.uniform(-1, 1), 0.1), V(r.uniform(-0.3, 0.3), r.uniform(-0.3, 0.3), 1), 0.17, tint=r.uniform(0.40, 0.6), bend=0.3, middle=True)
        for x, y, k in ((-0.60, -0.30, 1.0), (-0.42, 0.42, 0.93)):
            c = m(x, y, h - 0.035 * k); b.fruit("cabbage_heart", c, 0.082 * k, 8, 5, tint=0.95, above=True, turn=r.uniform(0, 6))
            for i in range(5):
                a = TAU * i / 5 + r.uniform(-0.2, 0.2); b.leaf("cabbage", c + V(math.cos(a) * 0.03, math.sin(a) * 0.03, -0.075 * k), a, 0.95, 0.165 * k, -0.95, 0.45, tint=0.92, dark=0.7, round_=c, soft=0.8)
        for i in range(15):
            x, y = 0.02 + 0.80 * ((i % 5) / 4.0) + r.uniform(-0.04, 0.04), -0.62 + 0.62 * (i // 5) + r.uniform(-0.08, 0.08); b.fruit("tomato" if r.random() < 0.85 else "tomato_orange", m(x, y, h - 0.042 - 0.010 * ((i * 7) % 4)), 0.034 * r.uniform(0.92, 1.12), 7, 4, flat=0.88, turn=r.uniform(0, 6), above=False)
    return build


def grapes(J, mesh, old, slot_mat, r):
    """A heap of grapes in bunches, and three vine leaves."""
    top = old[:, 1].max(); wide = 0.225; P, N, C, F = [], [], [], []

    def ball(c, q, shade):
        b = len(P); segs, rings = 6, 4; up = np.array((r.uniform(-0.5, 0.5), 1, r.uniform(-0.5, 0.5))); up /= np.linalg.norm(up); a = np.cross(up, (1, 0, 0.3)); a /= np.linalg.norm(a); e = np.cross(up, a)
        for j in range(rings + 1):
            t = math.pi * j / rings
            for i in range(segs if 0 < j < rings else 1):
                p = TAU * i / segs; d = up * math.cos(t) + (a * math.cos(p) + e * math.sin(p)) * math.sin(t); P.append(c + d * q); N.append(d); k = shade * (0.72 + 0.28 * (d[1] * 0.5 + 0.5)); C.append((k * tone[0], k * tone[1], k * tone[2], 1))
        row = lambda j: b if j == 0 else b + 1 + (j - 1) * segs
        for i in range(segs):
            n = (i + 1) % segs; F.append((row(0), row(1) + n, row(1) + i)); z = row(rings); F.append((z, row(rings - 1) + i, row(rings - 1) + n))
            for j in range(1, rings - 1):
                F.extend([(row(j) + i, row(j) + n, row(j + 1) + n), (row(j) + i, row(j + 1) + n, row(j + 1) + i)])
    n = 122
    for i in range(n):
        q = math.sqrt((i + 0.4) / n); a = i * 2.39996 + r.uniform(-0.2, 0.2); rad = wide * q; lump = 0.5 + 0.5 * math.sin(rad * 40 + math.sin(a * 3) * 1.4); y = top - 0.028 - 0.055 * q * q - 0.020 * lump + r.uniform(-0.006, 0.006)
        t = r.uniform(0.85, 1.0); tone = (t * r.uniform(0.9, 1.15), t, t * r.uniform(0.95, 1.25)); ball(np.array((math.cos(a) * rad, y, math.sin(a) * rad)), 0.0185 * r.uniform(0.92, 1.12), 1.15 - 0.40 * lump)
    b = len(P); P.append(np.array((0, top - 0.055, 0))); N.append(np.array((0, 1.0, 0))); C.append((0.30,) * 3 + (1,))                  # the dark between them
    for i in range(16):
        P.append(np.array((math.cos(TAU * i / 16) * 0.245, top - 0.105, math.sin(TAU * i / 16) * 0.245))); N.append(np.array((0, 1.0, 0))); C.append((0.30,) * 3 + (1,)); F.append((b, b + 1 + (i + 1) % 16, b + 1 + i))
    F = [(a, c, b) if np.cross(P[b] - P[a], P[c] - P[a]) @ (N[a] + N[b] + N[c]) < 0 else (a, b, c) for a, b, c in F]
    G = {"P": np.array(P), "N": np.array(N), "C": np.clip(np.array(C), 0, 1), "F": np.array(F), "T": np.zeros((len(P), 2))}

    def leaves(b_):
        for x, y, a in ((0.06, 0.02, 0.6), (0.08, -0.03, 5.2), (-0.10, 0.06, 3.9)):
            b_.leaf("ivy", pl.V(x, y, top - 0.012), a, 0.15, 0.115, 0.7, 0.25, tint=(1.0, 1.0, 0.8), dark=0.9, wide=1.15)
    return [(mesh, {"material": slot_mat}, G), greens(J, mesh, leaves)]


# ---------------------------------------------------------------- main
def main():
    arg = lambda k: sys.argv[sys.argv.index(k) + 1] if k in sys.argv else None
    only = arg("--only").split(",") if arg("--only") else None; before = arg("--from") or BEFORE; tris = {}
    for name in PIECES:
        me = name.split("/")[1]
        if only and me not in only:
            continue
        J, parts = read(name, before); r = random.Random(me); slot = lambda p: J["materials"][p["material"]]["name"]; old = sum(len(G["F"]) for _, _, G in parts); draws = len(parts); mesh = parts[0][0]
        if me == "bench_wood":
            new = bench(J, mesh, r)
        elif me == "cafe_set":
            new = cafe(J, mesh, r)
        else:
            new = []; both = np.concatenate([G["P"] for _, p, G in parts if slot(p) in ("Plant", "Veg")] + [np.zeros((0, 3))])
            for M, p, G in parts:
                k = slot(p)
                if me == "vegetable_crate" and k in ("Plant", "Veg"):
                    if k == "Veg":
                        new.append(greens(J, M, crate_greens(both, r)))
                elif me == "grape_basket" and k in ("Fruit", "Plant"):
                    new += grapes(J, M, G["P"], p["material"], r) if k == "Fruit" else []
                else:
                    new.append((M, p, lay(G, KINDS[k], r) if k in KINDS else G))
        used = sorted({p["material"] for _, p, _ in new}); J["materials"] = [J["materials"][i] for i in used]; new = [(M, {"material": used.index(p["material"])}, G) for M, p, G in new]
        write(name, J, new); n = sum(len(G["F"]) for _, _, G in new); tris[me] = (n, [m["name"] for m in J["materials"]])
        print("%-20s triangles %6d -> %6d   parts %d -> %d   %s%s" % (me, old, n, draws, len(new), tris[me][1], "   MORE THAN BEFORE" if n > old or len(new) > draws else ""))
        P = np.concatenate([G["P"] for _, _, G in new]); Q = np.concatenate([G["P"] for _, _, G in parts])
        if me in ("bench_wood", "cafe_set", "vegetable_crate", "grape_basket"):
            print("      size", np.round(Q.min(0), 2), np.round(Q.max(0), 2), "->", np.round(P.min(0), 2), np.round(P.max(0), 2))
            for f in ("kit_props", "kit_goods"):
                path = os.path.join(ROOT, "godot/data/%s.json" % f); t = open(path).read(); D = json.loads(t); hit = False
                for g in D["groups"].values():
                    if me in g:
                        g[me]["tris"] = g[me]["tris_unique"] = n; g[me]["slots"] = [s for s in tris[me][1] if s != "Plants"]; hit = True
                if hit:
                    open(path, "w").write(json.dumps(D, indent=1) + ("\n" if t.endswith("\n") else ""))


if __name__ == "__main__":
    main()
