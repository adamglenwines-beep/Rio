"""T1: the new tartana or leudo in Blender, as it stands in the game, for the little pictures (icons.py calls build()). Needs the files of
preview/dump.gd first (no graphics card, no renderer):
   for b in tartana leudo; do godot --headless --path godot -s $PWD/tools/kit/props/big_boats/rig/preview/dump.gd -- --boat=$b --out=/tmp/bigrig; done
   python3 tools/kit/props/icons.py --only tartana,leudo          (DUMP=/tmp/bigrig)"""
import json, math, os, subprocess, sys
import bpy
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); GAME = os.path.join(HERE, '../../../../../godot'); BIG = os.path.join(GAME, 'kit/props/bigboats')
DUMP = os.environ.get('DUMP', '/tmp/bigrig')


def _lin(c): c = np.asarray(c, float); return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def _srgb(c): c = np.clip(c, 0, 1); return np.where(c <= .0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - .055)


def _mat(name, rgb, rough=.8):
    """a material from a finished picture (linear, h x w x 3), or one colour"""
    m = bpy.data.materials.new(name); m.use_nodes = True; m['icon_own'] = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = rough
    if rgb.ndim == 1: b.inputs['Base Color'].default_value = (*rgb, 1); return m
    p = os.path.join(DUMP, name + '.png'); Image.fromarray((_srgb(rgb) * 255).round().astype(np.uint8)).save(p)
    t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(p); m.node_tree.links.new(t.outputs['Color'], b.inputs['Base Color']); return m


def _mesh(name, P, UV, mat, mats=None, smooth=True, normals=None):
    P = np.stack([P[:, 0], -P[:, 2], P[:, 1]], 1); me = bpy.data.meshes.new(name); n = len(P); me.from_pydata(P.tolist(), [], np.arange(n).reshape(-1, 3).tolist())
    uv = me.uv_layers.new(name='uv'); uv.data.foreach_set('uv', np.stack([UV[:, 0], 1 - UV[:, 1]], 1).astype(np.float32).ravel()); me.materials.append(mat)
    o = bpy.data.objects.new(name, me); o['icon_own'] = True; bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active = o
    import bmesh; bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0005); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = smooth
    return o


def _pic(f): return np.asarray(Image.open(os.path.join(BIG, f)).convert('RGBA')).astype(float) / 255


def build(boat, state, beached=False, az=70, el=16, shift=(0, 0, 0)):
    D = json.load(open(os.path.join(GAME, 'data/big_boats.json'))); B = D[boat]; L = D['look']; w = D['states'][state]; exp = os.path.join(DUMP, boat + '.exp')
    # the game's own shader puts every corner in its place; seen from where the picture is taken, so that the ropes face it (yaw: from the bow round to port)
    yaw = 180 - az; env = dict(os.environ, EXPORT=exp, DUMP=DUMP, SIZE='256x256')
    q = [w[k] for k in ('open', 'side', 'full', 'flutter', 'yard', 'sheet', 'jib')]
    subprocess.run([sys.executable, os.path.join(HERE, 'preview/preview.py'), os.path.join(DUMP, 'icon.jpg'), f"{boat}:{','.join(map(str, q))},0,{yaw},{el},34,5"], env=env, check=True)
    R = np.fromfile(exp, np.float32).reshape(-1, 12); S = B['sail']; t = _pic('sail_c.webp'); c = _lin(t[..., :3]); a = t[..., 3:]
    cloth = c * (_lin(S['dye']) * (1 - a) + _lin(S['faded']) * a); rope = c * _lin(L['rope']) * 1.5; wood = c * _lin(L['yard']) * 1.6
    k = R[:, 5].reshape(-1, 3)[:, 0]; pick = lambda m: R.reshape(-1, 3, 12)[m].reshape(-1, 12); objs = []
    sail = pick((k == 2) | (k == 3)); uv = sail[:, 3:5].copy()
    if state == 'berth': uv = np.stack([sail[:, 10] * .25, .804 + .092 * sail[:, 8]], 1)
    objs.append(_mesh('sail', sail[:, :3], uv, _mat('i_cloth_' + boat, cloth, .9)))
    for n, m, mm in [('yard', (k == 4) & (R[:, 6].reshape(-1, 3)[:, 0] < .5) | (k == 0), wood), ('lash', (k == 4) & (R[:, 6].reshape(-1, 3)[:, 0] > .5), rope)]:
        q = pick(m); objs.append(_mesh(n, q[:, :3], q[:, 3:5], _mat(f'i_{n}_{boat}', mm)))
    q = pick((k == 1) & (R[:, 11].reshape(-1, 3).min(1) > .02)); objs.append(_mesh('ropes', q[:, :3], q[:, 3:5] * 0 + .5, _mat('i_rope_' + boat, _lin(L['rope']) * .8), smooth=False))
    H = np.fromfile(os.path.join(DUMP, boat + '.hull'), np.float32).reshape(-1, 10); t, m = _pic(boat + '_c.webp'), _pic(boat + '_m.webp')
    if m.shape != t.shape: m = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).resize(t.shape[1::-1])).astype(float) / 255
    trim = H.reshape(-1, 3, 10)[:, 0, 8] > .5
    for n, on, col in [('hull', ~trim, B['colours']['hull']), ('trim', trim, B['colours']['trim'])]:
        q = H.reshape(-1, 3, 10)[on].reshape(-1, 10); r = m[..., :1]
        pic = _lin(t[..., :3]) * (L['wood'] * (1 - r) + _lin(col) * L['paint'] * r) * (1 - .75 + .75 * m[..., 1:2])
        o = _mesh(n, q[:, :3], q[:, 6:8], _mat(f'i_{n}_{boat}', pic, .6)); objs.append(o)
        for p in o.data.polygons: p.use_smooth = False
    if beached:
        b = B['beached']; M = __import__('mathutils').Matrix; T = M.Translation((0, 0, b['lift'])) @ M.Rotation(-math.radians(b['tip']), 4, 'Y')
        for o in objs: o.data.transform(T)
        for i, z in enumerate((-.29, -.095, .1, .295)):
            bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=b['roller'], depth=B['rig']['beam'] * .95, location=(0.05 * i, -z * B['rig']['hull_length'], b['roller']), rotation=(0, math.pi / 2, .04 * (i % 2)))
            o = bpy.context.object; o['icon_own'] = True; o.data.materials.append(_mat('i_log', _lin(np.array(L['yard']) * .75)))
    return objs
