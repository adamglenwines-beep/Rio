"""How the versions for far off look: bake_big_boats.gd with `-- --from=<work> --dump` first, then  run.sh lighter.py  (Blender). Left to right: all of it, then lighter and lighter."""
import json
import os
import cv2
import numpy as np
import bpy
import view
from view import WORK, start, sheetmat, sea, shot, COL
out = []
for n in ('tartana', 'leudo'):
    start(1500, 520, 8); raw = open(WORK+n+'.bin', 'rb').read(); k = int.from_bytes(raw[:4], 'little'); H = json.loads(raw[4:4+k]); get = lambda a, t: np.frombuffer(raw, t, a[1]//4, 4+k+a[0])
    V = get(H['place'], '<f4').reshape(-1, 3); N = get(H['normal'], '<f4').reshape(-1, 3); U = get(H['uv'], '<f4').reshape(-1, 2); tag = get(H['tag'], '<f4').reshape(-1, 2); I = [get(H['index'], '<i4')]
    for j in (1, 2, 3, 4):
        f = WORK+'%s_lighter%d.idx' % (n, j)
        if os.path.exists(f): I.append(np.fromfile(f, '<i4'))
    M = [sheetmat(WORK+n+'_', c, n+str(i)) for i, c in enumerate(COL[n])]; step = 6. if n == 'tartana' else 9.5
    for j, i in enumerate(I):
        T = i.reshape(-1, 3)[:, ::-1]; m = bpy.data.meshes.new('l'); m.from_pydata(np.c_[V[:, 0], -V[:, 2], V[:, 1]].tolist(), [], T.tolist()); m.update(); l = m.uv_layers.new(name='UV'); u = U[T.ravel()].copy(); u[:, 1] = 1-u[:, 1]; l.data.foreach_set('uv', u.astype(np.float32).ravel()); m.materials.append(M[0]); m.materials.append(M[1])
        m.polygons.foreach_set('material_index', tag[T[:, 0], 0].astype(np.int32)); m.polygons.foreach_set('use_smooth', [True]*len(T)); m.normals_split_custom_set(np.c_[N[:, 0], -N[:, 2], N[:, 1]][T.ravel()].tolist()); o = bpy.data.objects.new('l', m); bpy.context.scene.collection.objects.link(o); o.location = ((j-(len(I)-1)/2)*step, 0, 0); o.rotation_euler = (0, 0, .5); print(n, j, len(T))
    sea([]); d = 1.9*step*len(I)/2; p = WORK+'v/lighter_%s.png' % n; shot(p, (0, -d*1.1, d*.62), (0, 0, 1.5 if n == 'tartana' else 2.5), 45); out.append(cv2.imread(p))
cv2.imwrite(WORK+'lighter.jpg', np.vstack(out), [1, 90])
