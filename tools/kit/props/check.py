"""Look for flipped faces in a group's pieces (see common.check_normals).

Run:  python3 tools/kit/props/check.py resources|boat_gozzo|harbour|street [piece,piece]
Prints pieces with suspicious faces. Parts that touch or overlap other parts are reported
too, harmlessly; real flips show up as a whole surface or many faces in one place.
"""
import collections
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C
mod = __import__(sys.argv[1])
only = sys.argv[2].split(',') if len(sys.argv) > 2 else None
for pc in mod.PIECES:
    if only and pc.name not in only: continue
    C.clear_scene()
    roots = pc.build()
    seen = set()
    for r in roots:
        for o in C._descendants(r):
            if o.type != 'MESH' or o.data.name in seen: continue
            seen.add(o.data.name)
            bad = [b for b in C.check_normals(o) if b[0] not in ('Net','Plant','Fruit','LampGlow','Water','Flower','WaterMask')]
            if bad:
                cnt = collections.Counter(b[0] for b in bad)
                print(pc.name, o.name, len(bad), '/', len(o.data.polygons), dict(cnt), bad[:4])
