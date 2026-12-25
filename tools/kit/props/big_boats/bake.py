"""One painted sheet for each boat:  run.sh bake.py tartana|leudo [size] [channels]   (Blender as a Python module; BB_WORK = where the pictures go)
Writes <boat>_{albedo,rough,mask,ao,normal,cover}.png and <boat>_low.pkl there; pack.py makes the game's files of them. As ../gozzo_new/bake.py does."""
import math
import os
import pickle
import sys
import time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import cv2
import numpy as np
import bmats
import boats
from view import WORK, mesh_of

name = sys.argv[1]; RES = int(sys.argv[2]) if len(sys.argv) > 2 else 2048; chans = sys.argv[3].split(',') if len(sys.argv) > 3 else ['cover', 'albedo', 'rough', 'mask', 'ao', 'normal']; F = WORK+name+'_'
bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; S.render.threads_mode = 'FIXED'; S.render.threads = 3; MS = bmats.all(name); obs = []; x0 = 0; H = boats.HULLS[name[:7] if name.startswith('tartana') else name]
P = boats.build(name)
for p in P:                                                 # planking under the water is seldom seen: it gets a third of the room, by squeezing it across
    o = bpy.data.objects.new(p.name, mesh_of(p, MS)); S.collection.objects.link(o); o['trim'] = p.trim; o['move'] = p.move; obs.append(o); l = o.data.uv_layers['UV']; u = np.empty(len(o.data.loops)*2, np.float32); l.data.foreach_get('uv', u); u = u.reshape(-1, 2)*p.dens
    if p.name == 'hull': g0 = np.interp(0, [H.P(0, v)[2] for v in np.linspace(0, 1, 200)], np.r_[0, np.cumsum([np.linalg.norm(H.P(0, a)-H.P(0, a+1/199.)) for a in np.linspace(0, 1-1/199., 199)])])-.25; u[:, 1] = np.where(u[:, 1] < g0, g0-(g0-u[:, 1])*.38, u[:, 1])
    ext = np.ptp(u[:, 0]); lim = H.L*.38                    # long strips are cut in two or three lengths, so that they fill the sheet (the wood runs on: it is painted from `at`)
    if ext > lim*1.4:
        k = 3 if ext > H.L*.85 and p.name not in ('hull', 'deck') else 2; lo = u[:, 0].min(); st = np.array([q.loop_start for q in o.data.polygons]); ct = np.array([q.loop_total for q in o.data.polygons]); w = np.ptp(u[:, 1])+.5
        for s_, c_ in zip(st, ct): b_ = min(k-1, int((u[s_:s_+c_, 0].mean()-lo)/ext*k)); u[s_:s_+c_, 1] += b_*w; u[s_:s_+c_, 0] -= b_*ext/k
    u -= u.min(0); u[:, 0] += x0; x0 = u[:, 0].max()+1; l.data.foreach_set('uv', u.astype(np.float32).ravel()); o.data.uv_layers.active = l
print(name, 'TRIANGLES', sum(len(f)-2 for p in P for f in p.F))
bpy.ops.object.select_all(action='SELECT'); bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
bpy.ops.uv.pack_islands(rotate=True, rotate_method='CARDINAL', scale=True, margin_method='FRACTION', margin=.0018, shape_method='CONCAVE', merge_overlap=True); bpy.ops.object.mode_set(mode='OBJECT')
KEEP = 'cover' not in chans                                 # only some of the pictures again: every piece keeps its place on the sheet
old = pickle.load(open(F+'low.pkl', 'rb')) if KEEP else {}
for o in obs if KEEP else []:
    m = o.data; m.calc_loop_triangles(); T = np.empty(len(m.loop_triangles)*3, np.int32); m.loop_triangles.foreach_get('loops', T); u = np.zeros((len(m.loops), 2), np.float32); assert old[o.name]['uv'].reshape(-1, 2).shape[0] == len(T), o.name+' has other corners now: bake everything'; u[T] = old[o.name]['uv'].reshape(-1, 2); m.uv_layers['UV'].data.foreach_set('uv', u.ravel())
out = {}
for o in obs:
    m = o.data; m.calc_loop_triangles(); V = np.empty(len(m.vertices)*3, np.float32); m.vertices.foreach_get('co', V); u = np.empty(len(m.loops)*2, np.float32); m.uv_layers['UV'].data.foreach_get('uv', u); T = np.empty(len(m.loop_triangles)*3, np.int32); m.loop_triangles.foreach_get('loops', T); vi = np.empty(len(m.loops), np.int32); m.loops.foreach_get('vertex_index', vi)
    out[o.name] = dict(V=V.reshape(-1, 3), T=vi[T].reshape(-1, 3), uv=u.reshape(-1, 2)[T].reshape(-1, 3, 2), trim=o['trim'], move=o['move'])
pickle.dump(out, open(F+'low.pkl', 'wb'))
D = out.get('deck') or out['planks']; a = D['V'][D['T']]; b = D['uv']; e = lambda q: np.linalg.norm(q[:, 1]-q[:, 0], axis=-1).sum(); print('deck %.0f px a metre at %d' % (e(b)/e(a)*RES, RES), flush=True)
S.render.engine = 'CYCLES'; S.cycles.use_denoising = False; S.world = bpy.data.worlds.new('w'); S.world.light_settings.distance = .7
B = S.render.bake; B.use_clear = False; B.margin = 0; B.margin_type = 'EXTEND'; B.normal_space = 'TANGENT'
for M in MS.values(): M.ti = M.n('ShaderNodeTexImage'); M.em = M.n('ShaderNodeEmission')
def spread(a, m, n):
    """the edge colours into the empty ground, n points far"""
    k = np.ones((3, 3), np.float32); m = m.copy()
    for _ in range(n): s_ = cv2.filter2D(a*m[..., None], -1, k, borderType=cv2.BORDER_CONSTANT); w = cv2.filter2D(m.astype(np.float32), -1, k, borderType=cv2.BORDER_CONSTANT); q = (w > 0) & ~m; a[q] = s_[q]/w[q][:, None]; m |= q
    return a, m


# all pieces of one material as one object: far fewer bakes
by = {}
for o in obs: by.setdefault(o.data.materials[0].name, []).append(o)
grp = []
for k, os_ in by.items():
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in os_]; bpy.context.view_layer.objects.active = os_[0]
    if len(os_) > 1: bpy.ops.object.join()
    grp.append(os_[0])
for ch in chans:
    rs = RES//2 if ch == 'ao' else RES; im = bpy.data.images.new(ch, rs, rs, float_buffer=False)        # shade needs only half the size
    if ch != 'albedo': im.colorspace_settings.name = 'Non-Color'
    if ch == 'normal': im.generated_color = (.5, .5, 1, 1)
    for M in MS.values():
        M.ti.image = im; M.t.nodes.active = M.ti
        if ch in ('normal', 'ao'): M.t.links.new(M.bs.outputs[0], M.out.inputs[0])
        else: [M.t.links.remove(k) for k in list(M.em.inputs[0].links)]; v = {'albedo': M.col, 'rough': M.rough, 'mask': M.mask, 'cover': 1.}[ch]; M.link(v if not isinstance(v, (int, float)) else (v,)*3, M.em.inputs[0]); M.t.links.new(M.em.outputs[0], M.out.inputs[0])
    S.cycles.samples = {'ao': 24, 'albedo': 6, 'mask': 6}.get(ch, 2); t = time.time()
    for o in grp: bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.bake(type={'normal': 'NORMAL', 'ao': 'AO'}.get(ch, 'EMIT'))
    im.filepath_raw = F+ch+'.png'; im.file_format = 'PNG'; im.save()
    if ch == 'ao': cl = cv2.resize(cv2.imread(F+'cover.png', 0), (rs, rs), interpolation=cv2.INTER_AREA) > 250; cv2.imwrite(F+'ao.png', cv2.resize(spread(cv2.imread(F+'ao.png').astype(np.float32), cl, 6)[0], (RES, RES), interpolation=cv2.INTER_LINEAR).clip(0, 255).astype(np.uint8))
    print(ch, '%.0fs' % (time.time()-t), flush=True)
if 'mask' in chans:                                       # a point that is half paint, half bare wood must come out right for a dark colour too: paint's share of the LIGHT, not of the ground
    a = (cv2.imread(F+'albedo.png').astype(np.float32)/255)**2.2; m = cv2.imread(F+'mask.png').astype(np.float32)/255; cv2.imwrite(F+'mask.png', (255*np.clip(m*np.maximum(1., .80/(a.max(2, keepdims=True)+1e-3)), 0, 1)).astype(np.uint8))
cov = cv2.imread(F+'cover.png', 0) > 200; print('sheet used %.2f' % cov.mean())                 # spread the edge colours into the empty ground of the sheet
for c in [c for c in chans if c != 'cover']:
    a, m = spread(cv2.imread(F+c+'.png')[:, :, :3].astype(np.float32), cov.copy(), 10)
    a[~m] = a[cov].mean(0) if c != 'normal' else (255, 128, 128); cv2.imwrite(F+c+'.png', a.clip(0, 255).astype(np.uint8))
