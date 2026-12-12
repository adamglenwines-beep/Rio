"""Adds farm terraces to a circle of an island's fixed ground WITHOUT rebuilding the whole file
(depth run K6: the second lemon area of Capraia lay on a bare slope). Only the "how terraced"
grid changes, and only inside the circle; heights before terracing and the coast stay as they are.
    python3 tools/island/add_terraces.py tools/island/capraia_source.json
Reads the circles from the source file's terraces.add = [[x, z, radius], ...] (make_island.py applies
the same list, so a full rebuild gives the same result). Safe to run twice."""
import json, os, sys
import numpy as np

src = json.load(open(sys.argv[1]))
S = float(src["scale"]); half = int(round(src["half"] * S)); cell = float(src["cell"])
n = int(round(2 * half / cell)) + 1
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
path = os.path.join(root, "godot", "data", "islands", src["name"] + ".bin")
g = np.fromfile(path, "<f4").reshape(3, n, n).copy()
h, tw, sd = g
xs = np.linspace(-half, half, n); X, Z = np.meshgrid(xs, xs)


def sm(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


before = float(tw.sum())
for cx, cz, cr in src["terraces"].get("add", []):
    d = np.hypot(X - cx * S, Z - cz * S)
    add = (1 - sm(cr * S, cr * S + 6, d)) * sm(5, 9, sd) * sm(1.5, 3.0, h)
    add = np.where(add > 0.03, add, 0.0)
    tw[:] = np.maximum(tw, add)
g.astype("<f4").tofile(path)
print("terraces added:", round((float(tw.sum()) - before) * cell * cell), "m2 more terraced ground in", path)
