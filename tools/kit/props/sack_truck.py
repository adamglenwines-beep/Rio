"""HC2 (28 Dec 2026): the sack truck of the dockhouse's workers, about 1860: two small iron-rimmed wheels, a tall back of two ash rails that bow a little, slats across, an iron nose plate, two handles.
Its wood and iron are the pictures of the other props (surfaces.py). Needs numpy only, no Blender.

Run:  python3 tools/kit/props/sack_truck.py       then  godot --headless --path godot --import
Writes godot/kit/props/street/sack_truck.glb and its entry in godot/data/kit_props.json.
It stands upright on its plate and its wheels, y up, the side of the load to +z. Variants: Empty (Empty_frame, Empty_wheels: the wheels apart, so that they can turn), RopeBox and RopeRound (the rope round a stack of
crates or round a barrel, its height at 0). Where the handles and the axle are is also in godot/data/cart_loads.json "truck": change both together."""
import json
import math
import os
import random

import numpy as np

import surfaces as sf

TAU = 2 * math.pi
R, AXLE = 0.14, np.array((0.0, 0.14, -0.085))                      # a wheel's size; the axle
SIDE = [(0.015, 0.0), (0.30, -0.028), (0.62, -0.042), (0.93, -0.026), (1.05, -0.050), (1.12, -0.082)]      # the rails from the side: height, z
GRIP = [(1.10, -0.072), (1.215, -0.142)]                            # the handles
X = (1.0, 0, 0)
WORN = (0.60, 0.565, 0.53)                                         # how much darker than the new wood of the other props


def back(y):
    return float(np.interp(y, [p[0] for p in SIDE], [p[1] for p in SIDE]))


def rod(m, slot, pts, r, n, side):
    """A round rod with n sides, closed at both ends."""
    pts = [np.array(p, float) for p in pts]; side = np.array(side, float); rows = []
    for j, p in enumerate(pts):
        t = pts[min(j + 1, len(pts) - 1)] - pts[max(j - 1, 0)]; t /= np.linalg.norm(t); a = side - t * (side @ t); a /= np.linalg.norm(a); rows.append((p, a, np.cross(t, a), r[j] if isinstance(r, list) else r, t))
    vs, ns, fs = [], [], []
    for p, a, b, q, _ in rows:
        for i in range(n):
            d = a * math.cos(TAU * i / n) + b * math.sin(TAU * i / n); vs.append(p + d * q); ns.append(d)
    for j in range(len(rows) - 1):
        for i in range(n):
            k = (i + 1) % n; o = j * n; fs += [(o + i, o + k, o + n + k), (o + i, o + n + k, o + n + i)]
    m.add(slot, vs, ns, fs)
    for (p, a, b, q, t), s in ((rows[0], -1), (rows[-1], 1)):
        c = [p + (a * math.cos(TAU * i / n) + b * math.sin(TAU * i / n)) * q for i in range(n)]; m.add(slot, c, [t * s] * n, [(0, i, i + 1) if s > 0 else (0, i + 1, i) for i in range(1, n - 1)])


def frame():
    m = sf.Make(); rng = random.Random(5)
    for s in (-1, 1):
        x = lambda y: s * (0.185 + 0.004 * max(0.0, y - 0.9) / 0.3)
        m.bar("Wood", sf.curve([(x(y), y, z) for y, z in SIDE], 2), 0.036, 0.044, X)
        rod(m, "Wood", [(x(y), y, z) for y, z in (GRIP[0], ((GRIP[0][0] + GRIP[1][0]) / 2, (GRIP[0][1] + GRIP[1][1]) / 2), GRIP[1])], [0.0165, 0.0195, 0.0170], 7, X)
        m.box("Wood", (x(0.0), SIDE[0][0] - 0.003, 0.0), (0.018, 0.002, 0.022))                                          # its foot
        m.box("Iron", (x(0.15), 0.115, back(0.115) + 0.0245), (0.0155, 0.105, 0.0035))                                      # the strap that holds the plate
        m.bar("Iron", [(s * 0.180, 0.31, back(0.31) - 0.020), (s * 0.180, 0.17, -0.075), AXLE + (s * 0.180, 0.0, 0)], 0.026, 0.010, X)      # the stays of the axle
        m.bar("Iron", [AXLE + (s * 0.180, 0.0, 0), (s * 0.180, 0.075, -0.020)], 0.026, 0.010, X)
        m.box("Iron", (x(1.08), 1.083, -0.066), (0.0215, 0.012, 0.0265), turn=[X, (0, 0.91, -0.41), (0, 0.41, 0.91)])            # a ring where the handle begins
    for i, y in enumerate((0.205, 0.385, 0.565, 0.745, 0.925)):
        z = back(y) + 0.012; q = rng.uniform(-0.006, 0.006)
        m.bar("Wood", [(-0.200, y + q, z), (0.0, y, z - 0.014), (0.200, y - q, z)], 0.052 if i % 2 == 0 else 0.040, 0.016, (0, 1.0, 0))
    m.box("Iron", (0, 0.0065, 0.108), (0.195, 0.0055, 0.112))                                                             # the plate, its front edge bent up a little
    m.box("Iron", (0, 0.0105, 0.226), (0.195, 0.0045, 0.012), turn=[X, (0, 0.94, -0.34), (0, 0.34, 0.94)])
    rod(m, "Iron", [AXLE - (0.262, 0, 0), AXLE + (0.262, 0, 0)], 0.0115, 6, (0, 1.0, 0))
    return m


def wheels():
    out = sf.Make(); w = sf.Make(); h, r1, r2 = 0.017, R - 0.050, R - 0.014
    w.turned("Iron", (0, 0, 0), [(r2, -0.020), (R, -0.020), (R, 0.020), (r2, 0.020)], 20)
    w.turned("Wood", (0, 0, 0), [(r1, -h), (r2, -h)], 20); w.turned("Wood", (0, 0, 0), [(r2, h), (r1, h), (r1, -h)], 20)
    for k in range(6):
        a = TAU * k / 6; d = np.array((math.cos(a), 0, math.sin(a))); w.box("Wood", d * 0.062, (0.036, 0.011, 0.0135), turn=[d, (0, 1.0, 0), np.cross(d, (0, 1.0, 0))], skip=((0, 1), (0, -1)))
    w.turned("Wood", (0, 0, 0), [(0.030, -0.026), (0.034, 0.0), (0.028, 0.028)], 10); w.turned("Wood", (0, 0, 0), [(0.0, -0.026), (0.030, -0.026)], 10); w.turned("Iron", (0, 0, 0), [(0.028, 0.028), (0.018, 0.033), (0.0, 0.034)], 10)
    for s in (-1, 1):
        T = np.array(((0, s, 0), (-s, 0, 0), (0, 0, 1.0)))              # its axis from up to the side, the iron cap outwards
        for slot, g in w.G.items():
            out.add(slot, [T @ p + AXLE + (s * 0.232, 0, 0) for p in g["P"]], [T @ n for n in g["N"]], g["F"])
    return out


def rope(round_):
    """Two turns of rope from one rail round the load to the other, and the knot."""
    m = sf.Make(); w, d = (0.262, 0.262) if round_ else (0.277, 0.369)
    for k, (up, lean) in enumerate(((0.0, 0.022), (0.030, -0.016))):
        o = 0.004 * k
        if round_:
            p = [(-0.19, 0, -0.03)] + [(-math.cos(a) * (w + o), 0, d - math.sin(a) * -(w + o)) for a in np.linspace(-0.55, math.pi + 0.55, 13)] + [(0.19, 0, -0.03)]
        else:
            c = 0.018; w1, d1 = w + o, d + o
            p = [(-0.19, 0, -0.02), (-w1, 0, 0.02), (-w1, 0, d1 - c), (-w1 + c * 0.3, 0, d1 - c * 0.3), (-w1 + c, 0, d1), (w1 - c, 0, d1), (w1 - c * 0.3, 0, d1 - c * 0.3), (w1, 0, d1 - c), (w1, 0, 0.02), (0.19, 0, -0.02)]
        rod(m, "Rope", [(x, up + lean * x / w, z) for x, y, z in p], 0.0085, 5, (0, 1.0, 0))
    q = np.array((0.11, 0.018, d + (w * 0.92 if round_ else 0.006)))
    for a, b in (((-0.022, -0.014, 0.004), (0.022, 0.016, 0.010)), ((-0.018, 0.018, 0.010), (0.020, -0.018, 0.004)), ((0.006, 0.0, 0.006), (0.020, -0.075, 0.002)), ((-0.004, 0.0, 0.006), (-0.014, -0.060, 0.002))):
        rod(m, "Rope", [q + a, q + b], 0.0085, 5, (0.2, 0, 1.0))
    return m


def main():
    J, _ = sf.read("street/handcart", "HEAD"); J = {"asset": J["asset"], "materials": [m for m in J["materials"] if m["name"] in ("Wood", "Iron")]}; r = random.Random("sack_truck")
    J["materials"].append({"name": "Rope", "pbrMetallicRoughness": {"baseColorFactor": [0.34, 0.24, 0.11, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.9}})
    J["meshes"], J["nodes"], tops, parts, says = [], [], [], [], {}
    for name, kids in (("Empty", (("Empty_frame", frame()), ("Empty_wheels", wheels()))), ("RopeBox", (("RopeBox_mesh", rope(False)),)), ("RopeRound", (("RopeRound_mesh", rope(True)),))):
        top = len(J["nodes"]); J["nodes"].append({"name": name, "children": []}); tops.append(top); P, n = [], 0
        for kid, m in kids:
            mesh = {"name": kid}; J["meshes"].append(mesh); J["nodes"][top]["children"].append(len(J["nodes"])); J["nodes"].append({"name": kid, "mesh": len(J["meshes"]) - 1})
            if "Rope" in m.G:
                G = {k: np.array(v, int if k == "F" else float) for k, v in m.G["Rope"].items()}; G["T"] = np.zeros((len(G["P"]), 2)); new = [(mesh, {"material": 2}, G)]
            else:
                new = m.parts(J, mesh, r)
                for _, p, G in new:                                     # old wood, darkened by weather and hands, greyer near the ground
                    if p["material"] == [q["name"] for q in J["materials"]].index("Wood"):
                        G["C"][:, :3] *= np.array(WORN)
            parts += new; P += [G["P"] for _, _, G in new]; n += sum(len(G["F"]) for _, _, G in new)
        P = np.concatenate(P); e = np.ptp(P, axis=0); says[name] = {"size_m": {"w": round(float(e[0]), 2), "d": round(float(e[2]), 2), "h": round(float(e[1]), 2), "min_z": round(float(P[:, 1].min()), 2)}, "tris": n, "children": [k for k, _ in kids]}
    J["scenes"] = [{"nodes": tops}]; J["scene"] = 0; sf.write("street/sack_truck", J, parts)
    path = os.path.join(sf.ROOT, "godot/data/kit_props.json"); t = open(path).read(); D = json.loads(t); all_ = sum(v["tris"] for v in says.values())
    D["groups"]["street"]["sack_truck"] = {"file": "kit/props/street/sack_truck.glb", "description": "Sack truck of wood with two small iron-rimmed wheels and an iron plate, standing upright (HC2). Empty; RopeBox / RopeRound: the rope round its load.",
                                         "slots": ["Iron", "Wood", "Rope"], "size_m": says["Empty"]["size_m"], "tris": all_, "tris_unique": all_, "ao_baked": True, "variants": says}
    open(path, "w").write(json.dumps(D, indent=1) + ("\n" if t.endswith("\n") else "")); print(says)


if __name__ == "__main__":
    main()
