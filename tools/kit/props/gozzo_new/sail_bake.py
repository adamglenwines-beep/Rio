"""T4: the painted sheet of the sailing gozzo's mast, rudder, tiller and oars:  python sail_bake.py [size] [channels]     (Blender as a Python module, OpenCV)
SG_WORK = where the pictures go (else /tmp/sail_gozzo). Works as ../big_boats/bake.py does; the gozzo's hull stands there too, so that its shade falls on what is baked.
sail_pack.py makes the game's files of them."""
import os
import pickle
import sys
import time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import cv2
import numpy as np
import sail
import sail_mats
HERE = sail.HERE; WORK = os.environ.get('SG_WORK', '/tmp/sail_gozzo')+'/'; os.makedirs(WORK, exist_ok=True); F = WORK+'sail_'
RES = int(sys.argv[1]) if len(sys.argv) > 1 else 1024; chans = sys.argv[2].split(',') if len(sys.argv) > 2 else ['cover', 'albedo', 'rough', 'mask', 'ao', 'normal']
bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; S.render.threads_mode = 'FIXED'; S.render.threads = int(os.environ.get('THREADS', os.cpu_count())); MS = sail_mats.all(); P = sail.build(); obs = []; x0 = 0; t00 = time.time()
from sail_view import mesh_of
seen = {}
for p in P:
    o = bpy.data.objects.new(p.name, mesh_of(p, MS)); S.collection.objects.link(o); o['trim'] = p.trim; o['move'] = p.move; obs.append(o); l = o.data.uv_layers['UV']; u = np.empty(len(o.data.loops)*2, np.float32); l.data.foreach_get('uv', u); u = u.reshape(-1, 2)*p.dens
    if p.name == 'oar_s': l.data.foreach_set('uv', seen['oar_p'].ravel()); continue                  # both oars on one piece of the sheet
    ext = np.ptp(u[:, 0]); lim = 1.35                         # long strips are cut in lengths, so that they fill the sheet
    if ext > lim*1.4:
        k = int(np.ceil(ext/lim)); lo = u[:, 0].min(); st = np.array([q.loop_start for q in o.data.polygons]); ct = np.array([q.loop_total for q in o.data.polygons]); w = np.ptp(u[:, 1])+.2
        for s_, c_ in zip(st, ct): b_ = min(k-1, int((u[s_:s_+c_, 0].mean()-lo)/ext*k)); u[s_:s_+c_, 1] += b_*w; u[s_:s_+c_, 0] -= b_*ext/k
    u -= u.min(0); u[:, 0] += x0; x0 = u[:, 0].max()+1; seen[p.name] = u.astype(np.float32); l.data.foreach_set('uv', seen[p.name].ravel()); o.data.uv_layers.active = l
twin = [o for o in obs if o.name == 'oar_s'][0]; first = [o for o in obs if o.name == 'oar_p'][0]
bpy.ops.object.select_all(action='DESELECT'); [o.select_set(o != twin) for o in obs]; bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
bpy.ops.uv.pack_islands(rotate=True, rotate_method='CARDINAL', scale=True, margin_method='FRACTION', margin=.0035, shape_method='CONCAVE', merge_overlap=True); bpy.ops.object.mode_set(mode='OBJECT')
u = np.empty(len(first.data.loops)*2, np.float32); first.data.uv_layers['UV'].data.foreach_get('uv', u); twin.data.uv_layers['UV'].data.foreach_set('uv', u)
out = {}
for o in obs:
    m = o.data; m.calc_loop_triangles(); V = np.empty(len(m.vertices)*3, np.float32); m.vertices.foreach_get('co', V); u = np.empty(len(m.loops)*2, np.float32); m.uv_layers['UV'].data.foreach_get('uv', u); T = np.empty(len(m.loop_triangles)*3, np.int32); m.loop_triangles.foreach_get('loops', T); vi = np.empty(len(m.loops), np.int32); m.loops.foreach_get('vertex_index', vi)
    out[o.name] = dict(V=V.reshape(-1, 3), T=vi[T].reshape(-1, 3), uv=u.reshape(-1, 2)[T].reshape(-1, 3, 2), trim=o['trim'], move=o['move'])
pickle.dump(out, open(F+'low.pkl', 'wb'))
D = out['rudder']; a = D['V'][D['T']]; b = D['uv']; e = lambda q: np.linalg.norm(q[:, 1]-q[:, 0], axis=-1).sum(); print('rudder %.0f px a metre at %d' % (e(b)/e(a)*RES, RES), flush=True)
# the hull, for its shade only
gz = pickle.load(open(HERE+'data/gozzo_low.pkl', 'rb')); dull = bpy.data.materials.new('dull')
for k, d in gz.items():
    if k in ('oar', 'net', 'crate', 'fish'): continue
    m = bpy.data.meshes.new('h_'+k); m.from_pydata([tuple(v) for v in np.asarray(d['V'], float)], [], [tuple(int(i) for i in t) for t in d['T']]); m.materials.append(dull); S.collection.objects.link(bpy.data.objects.new('h_'+k, m))
S.render.engine = 'CYCLES'; S.cycles.use_denoising = False; S.world = bpy.data.worlds.new('w'); S.world.light_settings.distance = .45
B = S.render.bake; B.use_clear = False; B.margin = 0; B.margin_type = 'EXTEND'; B.normal_space = 'TANGENT'
for M in MS.values(): M.ti = M.n('ShaderNodeTexImage'); M.em = M.n('ShaderNodeEmission')
def spread(a, m, n):
    k = np.ones((3, 3), np.float32); m = m.copy()
    for _ in range(n): s_ = cv2.filter2D(a*m[..., None], -1, k, borderType=cv2.BORDER_CONSTANT); w = cv2.filter2D(m.astype(np.float32), -1, k, borderType=cv2.BORDER_CONSTANT); q = (w > 0) & ~m; a[q] = s_[q]/w[q][:, None]; m |= q
    return a, m
todo = [o for o in obs if o != twin]
for ch in chans:
    im = bpy.data.images.new(ch, RES, RES, float_buffer=False)
    if ch != 'albedo': im.colorspace_settings.name = 'Non-Color'
    if ch == 'normal': im.generated_color = (.5, .5, 1, 1)
    for M in MS.values():
        M.ti.image = im; M.t.nodes.active = M.ti
        if ch in ('normal', 'ao'): M.t.links.new(M.bs.outputs[0], M.out.inputs[0])
        else: [M.t.links.remove(k) for k in list(M.em.inputs[0].links)]; v = {'albedo': M.col, 'rough': M.rough, 'mask': M.mask, 'cover': 1.}[ch]; M.link(v if not isinstance(v, (int, float)) else (v,)*3, M.em.inputs[0]); M.t.links.new(M.em.outputs[0], M.out.inputs[0])
    S.cycles.samples = {'ao': 32, 'albedo': 8, 'mask': 8}.get(ch, 2); t = time.time()
    for o in todo: bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.bake(type={'normal': 'NORMAL', 'ao': 'AO'}.get(ch, 'EMIT'))
    im.filepath_raw = F+ch+'.png'; im.file_format = 'PNG'; im.save(); print(ch, '%.0fs' % (time.time()-t), flush=True)
if 'mask' in chans: a = (cv2.imread(F+'albedo.png').astype(np.float32)/255)**2.2; m = cv2.imread(F+'mask.png').astype(np.float32)/255; cv2.imwrite(F+'mask.png', (255*np.clip(m*np.maximum(1., .80/(a.max(2, keepdims=True)+1e-3)), 0, 1)).astype(np.uint8))
cov = cv2.imread(F+'cover.png', 0) > 200; print('sheet used %.2f; whole time %.0f s' % (cov.mean(), time.time()-t00))
for c in [c for c in chans if c != 'cover']:
    a, m = spread(cv2.imread(F+c+'.png')[:, :, :3].astype(np.float32), cov.copy(), 10); a[~m] = a[cov].mean(0) if c != 'normal' else (255, 128, 128); cv2.imwrite(F+c+'.png', a.clip(0, 255).astype(np.uint8))
