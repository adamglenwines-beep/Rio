"""Pictures of the boats in Blender, for judging only:  run.sh view.py raw|baked <boat,boat> <view,view> [samples] ; raw = straight from the materials."""
import math
import os
import pickle
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
import boats
import bmats
from hull import HULLS
from mathutils import Vector

WORK = os.environ.get('BB_WORK', '/tmp/big_boats')+'/'; os.makedirs(WORK, exist_ok=True)
lin = lambda c: tuple((x/12.92 if x <= .04045 else ((x+.055)/1.055)**2.4) for x in c)
COL = {'tartana_half': ((.8, .8, .8), (.8, .8, .8)), 'tartana': ((.20, .42, .52), (.92, .88, .78)), 'leudo': ((.86, .84, .78), (.16, .36, .30))}


def start(w, h, sm):
    bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; S.render.engine = 'CYCLES'; S.cycles.samples = sm; S.cycles.use_denoising = True; S.render.resolution_x = w; S.render.resolution_y = h; S.render.threads_mode = 'FIXED'; S.render.threads = 3
    S.view_settings.view_transform = 'AgX'; S.view_settings.look = 'AgX - Medium High Contrast'; W = bpy.data.worlds.new('w'); S.world = W; W.use_nodes = True; b = W.node_tree.nodes['Background']; b.inputs[0].default_value = (.50, .62, .80, 1); b.inputs[1].default_value = .75
    l = bpy.data.lights.new('l', 'SUN'); l.energy = 4.4; l.angle = .02; l.color = (1, .92, .80); o = bpy.data.objects.new('l', l); o.rotation_euler = (math.radians(48), 0, math.radians(50)); S.collection.objects.link(o)
    o = bpy.data.objects.new('cam', bpy.data.cameras.new('c')); S.collection.objects.link(o); S.camera = o; return S


def mesh_of(p, M):
    m = bpy.data.meshes.new(p.name); m.from_pydata([tuple(v) for v in p.V], [], p.F); m.update(); l = m.uv_layers.new(name='UV'); l.data.foreach_set('uv', np.asarray(p.uv, np.float32).ravel())
    a = m.attributes.new('at', 'FLOAT_VECTOR', 'CORNER'); a.data.foreach_set('vector', np.asarray(p.at, np.float32).ravel()); a = m.attributes.new('rp', 'FLOAT_VECTOR', 'POINT'); a.data.foreach_set('vector', np.asarray(p.V, np.float32).ravel())
    m.polygons.foreach_set('use_smooth', [True]*len(m.polygons)); m.materials.append(M[p.mat].m); return m


def raw(name, x):
    """the boat straight from its materials, the paint in the boat's two colours"""
    P = boats.build(name); e = bpy.data.objects.new(name, None); bpy.context.scene.collection.objects.link(e); sets = []
    for t in (0, 1):
        M = bmats.all(name); sets.append(M)
        for g in M.values():
            if isinstance(g.mask, (int, float)): continue
            c = tuple(v*1.22 for v in lin(COL[name][t])); g.link(g.mix(g.mask, g.col, g.mix(1., g.col, c, 'MULTIPLY')), g.bs.inputs['Base Color'])
    for p in P: m = mesh_of(p, sets[p.trim]); m.set_sharp_from_angle(angle=.7); o = bpy.data.objects.new(p.name, m); bpy.context.scene.collection.objects.link(o); o.parent = e
    e.location = (x, 0, 0); return e


def img(p, nc=True): i = bpy.data.images.load(p, check_existing=True); i.colorspace_settings.name = 'Non-Color' if nc else 'sRGB'; return i


def sheetmat(f, tint, name):
    m = bpy.data.materials.new(name); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; b.inputs['Specular IOR Level'].default_value = .3
    def tx(p, nc): n = t.nodes.new('ShaderNodeTexImage'); n.image = img(p, nc); return n.outputs[0]
    def mul(fac, a, c):
        x = t.nodes.new('ShaderNodeMix'); x.data_type = 'RGBA'; x.blend_type = 'MULTIPLY'; [t.links.new(v, x.inputs[i]) if hasattr(v, 'is_output') else setattr(x.inputs[i], 'default_value', v) for i, v in ((0, fac), (6, a), (7, c))]; return x.outputs[2]
    c = mul(.75, mul(tx(f+'mask.png', True), tx(f+'albedo.png', False), (*[v*1.22 for v in lin(tint)], 1)), tx(f+'ao.png', True)); t.links.new(c, b.inputs['Base Color']); t.links.new(tx(f+'rough.png', True), b.inputs['Roughness']); n = t.nodes.new('ShaderNodeNormalMap'); t.links.new(tx(f+'normal.png', True), n.inputs['Color']); t.links.new(n.outputs[0], b.inputs['Normal']); return m


def baked(name, x, D=None, f=None, col=None):
    D = D or pickle.load(open(WORK+name+'_low.pkl', 'rb')); f = f or WORK+name+'_'; M = [sheetmat(f, c, name+str(i)) for i, c in enumerate(col or COL[name])]; e = bpy.data.objects.new(name, None); bpy.context.scene.collection.objects.link(e)
    if name != 'gozzo':
        for q in boats.build(name):                          # the corners as they are now (see pack.py)
            if q.name in D and len(q.V) == len(D[q.name]['V']): D[q.name]['V'] = np.asarray(q.V)
    for n, p in D.items():
        if n == 'oar': continue
        m = bpy.data.meshes.new(n); m.from_pydata([tuple(map(float, v)) for v in p['V']], [], np.asarray(p['T']).tolist()); m.update(); l = m.uv_layers.new(name='UV'); l.data.foreach_set('uv', np.asarray(p['uv'], np.float32).ravel()); m.polygons.foreach_set('use_smooth', [True]*len(m.polygons)); m.set_sharp_from_angle(angle=.7)
        o = bpy.data.objects.new(n, m); bpy.context.scene.collection.objects.link(o); o.parent = e; m.materials.append(M[p['trim']])
    e.location = (x, 0, 0); return e


def gozzo(x):
    """the approved gozzo beside them, for the scale and the look"""
    import cv2
    d = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../gozzo_new/data/'); f = WORK+'gozzo_'
    if not os.path.exists(f+'albedo.png'):
        cv2.imwrite(f+'albedo.png', cv2.imread(d+'boat_c.webp')); cv2.imwrite(f+'normal.png', cv2.imread(d+'boat_n.webp')); k = cv2.imread(d+'boat_m.webp')
        for i, n in ((2, 'mask'), (1, 'rough'), (0, 'ao')): cv2.imwrite(f+n+'.png', k[:, :, i])
    return baked('gozzo', x, pickle.load(open(d+'gozzo_low.pkl', 'rb')), f, ((.8, .62, .22), (.92, .88, .78)))


def man(x, y, z, h=1.7):
    """a grey figure of 1.7 m, for the sizes"""
    m = bpy.data.materials.new('man'); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs[0].default_value = (.35, .30, .28, 1)
    for a, b, r in ((0, h*.48, .11), (h*.48, h*.85, .17), (h*.87, h, .10)): bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=b-a, location=(x, y, z+(a+b)/2), vertices=12); bpy.context.object.data.materials.append(m)


def sea(xs):
    m = bpy.data.materials.new('sea'); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (.010, .085, .125, 1); b.inputs['Roughness'].default_value = .12; n = t.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = .5; n.inputs['Detail'].default_value = 5; bu = t.nodes.new('ShaderNodeBump'); bu.inputs['Distance'].default_value = .12; t.links.new(n.outputs[0], bu.inputs['Height']); t.links.new(bu.outputs[0], b.inputs['Normal'])
    bpy.ops.mesh.primitive_plane_add(size=800); bpy.context.object.data.materials.append(m)


def shot(path, loc, tgt, lens):
    o = bpy.context.scene.camera; o.location = loc; o.rotation_euler = (Vector(tgt)-Vector(loc)).to_track_quat('-Z', 'Y').to_euler(); o.data.lens = lens; o.data.clip_end = 2000; bpy.context.scene.render.filepath = path; bpy.ops.render.render(write_still=True)


# view: (from, at, lens) as parts of the boat's length
VIEWS = {'poles': ((.05, .62, .42), (.10, .05, .08), 40), 'poles2': ((.42, .10, .26), (.10, .07, .08), 32), 'poles3': ((-.12, -.10, .24), (.13, -.02, .08), 32), 'helm': ((-.22, .72, .30), (0, .40, .08), 45), 'half': ((.75, -.62, .42), (0, -.02, .10), 45), 'nets': ((.02, .52, .22), (0, .28, .05), 45), 'side': ((1.30, -.45, .36), (0, -.09, .07), 40), 'above': ((.0, -.08, 1.9), (0, -.08, 0), 45), 'aloft': ((.9, -.9, 1.2), (0, -.08, .12), 40), 'bow': ((.55, -.95, .36), (0, -.25, .07), 40), 'aft': ((-.38, .74, .34), (0, .12, .06), 40), 'deck': ((.30, .42, .42), (0, -.05, .05), 35), 'foredeck': ((.20, -.52, .28), (0, -.27, .06), 40), 'aftdeck': ((.22, .52, .28), (0, .26, .06), 40), 'under': ((.8, .75, -.10), (0, 0, 0), 40)}
if __name__ == '__main__':
    how, names, views = sys.argv[1], sys.argv[2].split(','), sys.argv[3].split(','); sm = int(sys.argv[4]) if len(sys.argv) > 4 else 16; w, h = (int(v) for v in (sys.argv[5] if len(sys.argv) > 5 else '900x600').split('x')); os.makedirs(WORK+'v', exist_ok=True)
    import cv2
    out = []
    for n in names:
        start(w, h, sm); L = HULLS[n[:7] if n[0] == 't' else n].L; (raw if how == 'raw' else baked)(n, 0)
        if 'under' not in views and 'half' not in n: sea([0])
        if len(sys.argv) > 6: gozzo(HULLS[n].B/2+3.2) if sys.argv[6] == 'gozzo' else man(.8 if n == 'tartana' else 1.5, -.9*(1 if n == 'tartana' else -1), HULLS[n].deck(.8, 0))
        for v in views: a, b, l = VIEWS[v]; p = WORK+'v/%s_%s_%s.png' % (how, n, v); shot(p, [x*L for x in a], [x*L for x in b], l); out.append(p)
    a = [cv2.imread(p) for p in out]; c = 2 if len(a) > 1 else 1; a += [a[-1]*0]*(-len(a) % c); cv2.imwrite(WORK+'sheet.jpg', np.vstack([np.hstack(a[i:i+c]) for i in range(0, len(a), c)]), [1, 88])
