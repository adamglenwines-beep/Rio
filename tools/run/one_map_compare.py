#!/usr/bin/env python3
"""one_map_compare.py OLD.json NEW.json : two lists written by tests/qa/one_map.gd --facts=<file>, laid beside each other: which houses gained or
lost a need that is measured on foot, which changed towns, how far the walks moved. More than 1 house in 50 gaining or losing something is a fault."""
import json, sys
a, b = [json.load(open(p)) for p in sys.argv[1:3]]
B = {h["id"]: h for h in b["houses"]}
needs = [k[6:] for k in a["houses"][0] if k.startswith("reach_")]
n = 0; changed = set()
for h in a["houses"]:
    g = B.get(h["id"])
    if g is None:
        print("only in the first list:", h["id"]); continue
    n += 1
    if g["nearest"] != h["nearest"]:
        print("house %s at %s: nearest town %d -> %d" % (h["id"], h["at"], h["nearest"], g["nearest"])); changed.add(h["id"])
    for k in needs:
        r = h["reach_" + k]
        if (h[k] <= r) != (g[k] <= r):
            print("house %s at %s: %s %s (%.2f -> %.2f of %g)" % (h["id"], h["at"], "loses" if h[k] <= r else "gains", k, h[k], g[k], r)); changed.add(h["id"])
for k in needs:
    d = [abs(B[h["id"]][k] - h[k]) for h in a["houses"] if h["id"] in B and h[k] < 99999 and B[h["id"]][k] < 99999]
    if d: print("%-10s walks measured %d, moved by more than 0.5: %d, most %.2f" % (k, len(d), sum(x > 0.5 for x in d), max(d)))
w = [(x, y) for x, y in zip(a["ways"], b["ways"]) if x[:4] == y[:4]]
print("ways: %d the same pairs, %d differ by more than 0.5" % (len(w), sum(abs(x[4] - y[4]) > 0.5 for x, y in w)))
print("houses: %d, gained or lost something: %d (1 in 50 would be %.1f)" % (n, len(changed), n / 50))
sys.exit(1 if len(changed) > n / 50 else 0)
