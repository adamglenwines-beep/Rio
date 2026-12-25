#!/usr/bin/env python3
"""V1 (24 Dec 2026): what tests/qa/pictures.gd wrote, in numbers.

    python3 tools/textures/compare_sets.py DIR old now [mips ...]

For each place: how far each set lies from the first one (levels of 255: the average dot, the picture's own average colour, the worst
hundredth of the dots), and where a second picture was taken with the camera 5 cm aside: how much a dot changes by that (flicker)."""
import glob
import os
import sys

import numpy as np
from PIL import Image


def read(p):
    return np.asarray(Image.open(p).convert("RGB")).astype(np.float32)


def flicker(a, b):
    d = np.abs(a - b).mean(2)
    return "%5.2f (worst hundredth %5.1f, dots that jump by more than 24: %4.1f%%)" % (d.mean(), np.percentile(d, 99), (d > 24).mean() * 100)


def main():
    d, sets = sys.argv[1], sys.argv[2:]
    first = sets[0]
    for p in sorted(glob.glob("%s/*-%s.png" % (d, first))):
        name = os.path.basename(p)[: -len("-%s.png" % first)]
        a = read(p)
        print(name)
        for s in sets:
            q = "%s/%s-%s.png" % (d, name, s)
            if not os.path.exists(q):
                continue
            b = read(q)
            t = "  %-7s" % s
            if s != first:
                e = np.abs(a - b).mean(2)
                m = (b - a).mean((0, 1))
                t += "from %s: %5.2f, worst hundredth %5.1f, average colour %+.2f %+.2f %+.2f" % (first, e.mean(), np.percentile(e, 99), *m)
            step = q[:-4] + "-step.png"
            if os.path.exists(step):
                t += "  | flicker " + flicker(b, read(step))
            print(t)


if __name__ == "__main__":
    main()
