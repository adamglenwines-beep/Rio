"""Cliff rock pieces (v1.50): crags set into the valley's cliffs to break their smooth shape.

- crag: LedgeA..C: a level shelf of rock 3 m long, 1 m deep and 0.6 m thick; RibA, RibB: an
  upright rib 1.5 m wide and 3 m tall. Both are built in level rings like the beds of the
  cliff. The game scales them, turns them to face out of the cliff, keeps them level and
  buries their backs (main.gd -> _valley_crags). Pivot: the middle of the mass. They face -Y
  in Blender (+Z in Godot); the back (+Y) is flat, because it is buried.
  (A first try, rounded lumps cut into beds, read as boulders stuck on the cliff and was dropped.)

One material slot, Rock; the game draws it with shaders/rock.gdshader, which paints the same
beds and rock texture as the ground's cliffs, laid in world space, so pieces and cliff match.
"""
import math
import random

from kit_common import *   # noqa: F401,F403  (bpy first)

def _stack(name, seed, length, depth, height, levels, points=10):
    """A rock mass built in level rings, like the beds of the cliff: each ring is an uneven
    half-oval (flat at the back, which is buried), and each bed stands in or out a little from
    the one below. Long and thin gives a ledge; tall and narrow gives a rib."""
    p = Part(name)
    rnd = random.Random(seed)
    base = []
    for i in range(points):
        a = math.pi * i / (points - 1)                      # round the front, from one end to the other
        r = rnd.uniform(0.82, 1.15)
        base.append((-math.cos(a) * length / 2 * r, -math.sin(a) * depth * r - 0.05))
    rings = []
    for k in range(levels + 1):
        z = -height / 2 + height * k / levels
        grow = rnd.uniform(0.8, 1.12) * (0.85 if k in (0, levels) else 1.0)
        shift = rnd.uniform(-0.06, 0.06) * length
        ring = [(x * grow + shift, y * grow * rnd.uniform(0.9, 1.1), z + rnd.uniform(-0.04, 0.04) * height / levels) for (x, y) in base]
        ring.append((length / 2 * grow + shift, depth * 0.45, z))      # the two back corners
        ring.append((-length / 2 * grow + shift, depth * 0.45, z))
        rings.append(ring)
    n = len(rings[0])
    mid = Vector((0.0, 0.0, 0.0))

    def face(pts, lift=0.0):
        m = sum((Vector(q) for q in pts), Vector()) / len(pts)
        nrm = (Vector(pts[1]) - Vector(pts[0])).cross(Vector(pts[2]) - Vector(pts[0]))
        out = m - mid
        out.z = out.z * 0.2 + lift
        if nrm.dot(out) < 0:
            nrm = -nrm
        nrm.normalize()
        tone = (0.9 + 0.12 * max(nrm.z, 0.0) - 0.2 * max(-nrm.z, 0.0)) * rnd.uniform(0.93, 1.07)
        p.poly("Rock", pts, facing=tuple(nrm), shade=tone)

    for k in range(levels):
        for i in range(n):
            j = (i + 1) % n
            face([rings[k][i], rings[k][j], rings[k + 1][i]])
            face([rings[k][j], rings[k + 1][j], rings[k + 1][i]])
    top = (0.0, -depth * 0.3, height / 2 + 0.02)
    bot = (0.0, -depth * 0.3, -height / 2 - 0.02)
    for i in range(n):
        j = (i + 1) % n
        face([rings[levels][i], rings[levels][j], top], lift=1.0)
        face([rings[0][i], rings[0][j], bot], lift=-1.0)
    return p.finish()


def build_crags():
    objs = [_stack("Ledge" + n, 31 + 3 * k, 3.0, 1.0, 0.6, 2) for k, n in enumerate("ABC")]
    objs += [_stack("Rib" + n, 51 + 3 * k, 1.5, 1.0, 3.0, 5, points=8) for k, n in enumerate("AB")]
    return objs, {"kind": "crag", "height": 3.0, "ao_wall": False, "ledges": ["LedgeA", "LedgeB", "LedgeC"], "ribs": ["RibA", "RibB"]}


def register(add):
    add("crag", build_crags, (), 3.0, "any")
