#!/usr/bin/env python3
"""NEIGH1: from the short plan in godot/data/neighbour.json to every outline the rock (rock.py) and the town (tests/qa/neighbour_make.gd) need:
godot/kit/neighbour/shapes.json.   python3 tools/neighbour/plan.py && python3 tools/neighbour/rock.py"""
import json, os
import numpy as np
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot")
P = json.load(open(os.path.join(ROOT, "data/neighbour.json")))["plan"]
L = P["levels"]
F = np.array(P["front"], float)


def out_n(a, b):
    d = (b - a) / np.linalg.norm(b - a)
    return np.array([d[1], -d[0]])


def offset(line, m):
    """the line moved away from the piazza by m metres, corners kept"""
    n = [out_n(line[i], line[i + 1]) for i in range(len(line) - 1)]
    res = [line[0] + n[0] * m]
    for i in range(1, len(line) - 1):
        b = (n[i - 1] + n[i]) / 2
        res.append(line[i] + b / (b @ b) * m)
    res.append(line[-1] + n[-1] * m)
    return np.array(res)


D, W, U = P["depth"], P["lane_w"], P["depth_up"]
B = offset(F, D)
L1 = offset(F, D + W)
L2 = offset(F, D + W + U)
g = P["gap"]
mid = (F[g] + F[g + 1]) / 2
nn = out_n(F[g], F[g + 1])                 # from the piazza up the stair
tt = (F[g + 1] - F[g]) / np.linalg.norm(F[g + 1] - F[g])     # across it, towards the east
at = lambda far, side: mid + nn * far + tt * side
houses = [{"foot": [F[i], F[i + 1], B[i + 1], B[i]], "y": L["quay"]} for i in range(len(F) - 1) if i != g]
upper = [{"foot": [L1[i], L1[i + 1], L2[i + 1], L2[i]], "y": L["lane"]} for i in range(g + 1, len(F) - 1)]


def cut(h, from_, to):                     # the row's two ends are shorter than the bend makes them
    a, b, c, d = h["foot"]
    way = (b - a) / np.linalg.norm(b - a)
    q = np.array([way[1], -way[0]]) * U
    if from_ > 0:
        a = b - way * from_
        d = a + q
    if to > 0:
        b = a + way * to
        c = b + q
    h["foot"] = [a, b, c, d]


cut(upper[0], 6.2, 0)
cut(upper[-1], 0, 6.6)
piazza = [*F[::-1], [-11.35, 10.0], B[0], [-19.0, 10.9], [-18.3, 14.4], [-12.9, 14.6], [-12.5, 21.4], [-10.0, 22.6], [-7.9, 21.0], [-7.3, 11.3], [9.4, 10.6], [12.4, 8.8], [13.8, 2.8], [12.9, -2.8]]
church = [at(10.4, -7.8), at(10.4, 4.7), at(21.8, 4.7), at(21.8, -7.8)]
# the lane goes from behind the first house to the end of the upper row; before the church it is a small open place
lane = [*B, B[-1] + (F[-1] - F[-2]) / np.linalg.norm(F[-1] - F[-2]) * 2.6, L1[-1] + (F[-1] - F[-2]) / np.linalg.norm(F[-1] - F[-2]) * 2.6,
        *L1[g + 1:][::-1], at(10.4, 4.7), at(10.4, -7.8), at(9.6, -10.5), L1[0] * 0.5 + L1[1] * 0.5, L1[0]]
e = (F[-1] - F[-2]) / np.linalg.norm(F[-1] - F[-2])
garden = [B[-1] + e * 3.0, L1[-1] + e * 3.2, L1[-1] + e * 9.0, B[-1] + e * 10.0 + np.array([0.6, 3.0]), F[-1] + e * 5.6 + np.array([0.2, -0.6]), F[-1] + e * 2.0 + np.array([0.4, -2.0])]
steps = {"from": at(-2.5, 0), "to": at(D + 0.6, 0), "w": float(np.linalg.norm(F[g + 1] - F[g])) - 0.24, "y0": L["quay"], "y1": L["lane"], "n": 32}
csteps = {"from": at(8.7, 0), "to": at(10.6, 0), "w": 3.4, "y0": L["lane"], "y1": L["church"], "n": 6}
S = {
    "houses": houses, "upper": upper, "piazza": piazza, "lane": lane, "church": church, "garden": garden, "steps": steps, "church_steps": csteps,
    "front": F, "back": B, "lane_out": L1, "back_up": L2, "gap": {"mid": mid, "out": nn, "along": tt},
    "flat": [
        {"poly": piazza, "y": L["quay"], "shoulder": 0.7, "drop": 0.45, "steep": 2.6},
        {"poly": [*F, *B[::-1]], "y": L["quay"], "shoulder": 0.8, "drop": 0.3, "steep": 2.6},
        {"poly": lane, "y": L["lane"], "shoulder": 0.5, "drop": 0.6, "steep": 3.0},
        {"poly": [*L1[g + 1:], *L2[g + 1:][::-1]], "y": L["lane"], "shoulder": 1.6, "drop": 0.35, "steep": 2.4},
        {"poly": church, "y": L["church"], "shoulder": 2.0, "drop": 0.3, "steep": 2.3},
        {"poly": garden, "y": 4.3, "shoulder": 1.3, "drop": 0.4, "steep": 1.7},
    ],
    "ridges": [
        {"line": [[15.0, 2.0], [18.0, 9.0], [17.4, 16.0], [13.8, 21.5]], "r": 3.0, "y": 2.3, "steep": 1.5},
        {"line": [[-21.0, 9.0], [-22.4, 14.0], [-20.0, 19.0]], "r": 2.2, "y": 1.2, "steep": 1.4},
        {"line": [[-29.0, -8.0], [-31.0, -4.0]], "r": 2.0, "y": 1.4, "steep": 1.4},
    ],
    "clear": [
        {"poly": [[-7.2, 11.25], [9.4, 10.55], [12.6, 11.6], [12.6, 19.0], [7.0, 26.0], [-7.8, 26.0]], "y": -4.0},
        {"poly": [at(-3.0, -1.6), at(-3.0, 1.6), at(D + 0.7, 1.6), at(D + 0.7, -1.6)], "y": 1.15},
    ],
}


def plain(o):
    if isinstance(o, dict):
        return {k: plain(v) for k, v in o.items()}
    if isinstance(o, (list, tuple, np.ndarray)):
        return [plain(v) for v in o]
    return round(float(o), 3) if isinstance(o, (float, np.floating)) else o


json.dump(plain(S), open(os.path.join(ROOT, "kit/neighbour/shapes.json"), "w"), indent=0)
print("houses:", [round(float(np.linalg.norm(np.subtract(h["foot"][1], h["foot"][0]))), 2) for h in houses + upper], "metres wide")
