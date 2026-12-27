"""Eases the slope of a spot of an island's fixed ground, so that houses can stand there (N10, 27 Dec 2026: the outcrop behind the houses
at Porto Vecchio went, and the ground under it was too steep to build on). Only the heights inside the circle change; how terraced it
is, and the coast, stay as they are. WITHOUT rebuilding the whole file, as add_terraces.py:
    python3 tools/island/ease_ground.py tools/island/capraia_source.json
Reads the source file's "ease" = [{"at": [x, z], "r": metres, "fades": metres more, "most": the steepest it may be there (metres up per
metre), "from_x": [none of it west of this, all of it east of this]}, ...]; "from_x" may be left out. make_island.py eases the same spots,
so a full rebuild gives the same. Safe to run twice: ground that is gentle enough is left alone. The cliffs know the ground: afterwards
run tools/cliffs/bake.sh for that island (cliff_look.json, solid.cover.none = where rock is not wanted)."""
import json, os, sys
import numpy as np
from scipy import ndimage


def sm(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def eased(h, X, Z, cell, spots, steps=6000):
    """The ground slides down from where it is too steep to where it is not, as loose earth would, until nothing there is steeper."""
    out = h.copy()
    for s in spots:
        w = sm(s["r"] + s["fades"], s["r"], np.hypot(X - s["at"][0], Z - s["at"][1]))
        if "from_x" in s:
            w = w * sm(s["from_x"][0], s["from_x"][1], X)
        i, j = np.nonzero(w > 0)
        box = np.s_[max(i.min() - 12, 0):i.max() + 13, max(j.min() - 12, 0):j.max() + 13]
        was, w = out[box].astype(float), w[box]
        g = was.copy()
        gz, gx = np.gradient(g, cell)
        if (np.hypot(gx, gz)[w > 0.99] <= s["most"] * 1.05).all():
            continue                                                   # done already
        for _ in range(steps):
            gz, gx = np.gradient(g, cell)
            k = ndimage.gaussian_filter(np.maximum(0.0, 1 - s["most"] / np.maximum(np.hypot(gx, gz), 1e-6)) * w, 0.7)
            g += 0.2 * cell * (np.gradient(k * gz, axis=0) + np.gradient(k * gx, axis=1))
        out[box] = was + ndimage.gaussian_filter(g - was, 1.2)
    return out


def main():
    src = json.load(open(sys.argv[1]))
    S = float(src["scale"]); half = int(round(src["half"] * S)); cell = float(src["cell"])
    n = int(round(2 * half / cell)) + 1
    xs = np.linspace(-half, half, n)
    X, Z = np.meshgrid(xs, xs)
    folder = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot", "data", "islands")
    for name in [src["name"] + ".bin", src["name"] + "_sea1.bin"]:      # (_sea1: the same land with gentler shallows, the one the game reads)
        path = os.path.join(folder, name)
        if not os.path.exists(path):
            continue
        g = np.fromfile(path, "<f4").reshape(3, n, n).copy()
        h = eased(g[0], X, Z, cell, src.get("ease", []))
        d = h - g[0]
        print("%s: %d points moved, %.1f m down to %.1f m up" % (name, (np.abs(d) > 0.01).sum(), d.min(), d.max()))
        g[0] = h
        g.astype("<f4").tofile(path)


if __name__ == "__main__":
    main()
