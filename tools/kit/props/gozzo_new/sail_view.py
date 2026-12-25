"""T4, for judging only: the sailing gozzo's fittings on the gozzo's hull in Blender, straight from the materials:  python sail_view.py <view,view> [samples]"""
import math, os, pickle, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np


def mesh_of(p, M):
    m = bpy.data.meshes.new(p.name); m.from_pydata([tuple(v) for v in p.V], [], p.F); m.update(); l = m.uv_layers.new(name='UV'); l.data.foreach_set('uv', np.asarray(p.uv, np.float32).ravel())
    a = m.attributes.new('at', 'FLOAT_VECTOR', 'CORNER'); a.data.foreach_set('vector', np.asarray(p.at, np.float32).ravel()); a = m.attributes.new('rp', 'FLOAT_VECTOR', 'POINT'); a.data.foreach_set('vector', np.asarray(p.V, np.float32).ravel())
    m.polygons.foreach_set('use_smooth', [True]*len(m.polygons)); m.materials.append(M[p.mat].m); return m


VIEWS = {'stern': ((1.6, 5.6, 1.9), (0, 3.3, .55), 50), 'mast': ((1.5, .3, 1.7), (0, -1.5, .45), 40), 'whole': ((6.5, 6.5, 4.8), (0, .3, .6), 34), 'top': ((2.2, .5, 7.5), (0, 0, .3), 44), 'side': ((8, 3.4, .5), (0, 2.2, .5), 22)}
if __name__ == '__main__':
    from mathutils import Vector
    import sail, sail_mats
    sys.path.insert(0, sail.HERE+'../big_boats'); os.environ.setdefault('BB_WORK', '/tmp/sail_gozzo'); import view as V
    S = V.start(1000, 700, int(sys.argv[2]) if len(sys.argv) > 2 else 24); COL = ((.20, .42, .52), (.92, .88, .78)); sets = []
    P = sail.build()
    for t in (0, 1):
        M = sail_mats.all(); sets.append(M)
        for g in M.values():
            if not isinstance(g.mask, (int, float)): g.link(g.mix(g.mask, g.col, g.mix(1., g.col, tuple(v*1.22 for v in V.lin(COL[t])), 'MULTIPLY')), g.bs.inputs['Base Color'])
    for p in P: m = mesh_of(p, sets[p.trim]); m.set_sharp_from_angle(angle=.7); S.collection.objects.link(bpy.data.objects.new(p.name, m))
    f = '/tmp/sail_gozzo/gz_'; os.makedirs('/tmp/sail_gozzo', exist_ok=True)
    from PIL import Image
    d = sail.HERE+'data/boat_'; c = Image.open(d+'c.webp').convert('RGBA'); c.convert('RGB').save(f+'albedo.png'); c.getchannel('A').save(f+'rough.png'); k = Image.open(d+'m.webp').convert('RGB').split(); k[0].save(f+'mask.png'); k[1].save(f+'ao.png'); Image.open(d+'n.webp').convert('RGB').save(f+'normal.png')
    D = pickle.load(open(sail.HERE+'data/gozzo_low.pkl', 'rb')); [D.pop(n) for n in ('oar', 'net', 'crate', 'fish')]
    for n, d in D.items(): d.setdefault('move', 0)
    V.baked('gozzo', 0, D, f, COL)
    for v in sys.argv[1].split(','):
        a, b, l = VIEWS[v]; cam = S.camera; cam.location = a; cam.data.lens = l; cam.rotation_euler = (Vector(b)-Vector(a)).to_track_quat('-Z', 'Y').to_euler(); S.render.filepath = os.environ.get('OUT', '/tmp/sail_gozzo')+'/v_%s.png' % v; bpy.ops.render.render(write_still=True)
