"""SEA2 test: where the Cala model's rocks meet the sea. Reads godot/kit/test/piazza_ceppo.glb (made by
tools/look_test/asset3.py), takes the mesh Rocks, and gives, in game metres, every rock vertex between
2.5 m under and 0.4 m over the sea, so the floor picture can carry each rock on below the water."""
import json, struct, sys, numpy as np
path = sys.argv[1]; out = sys.argv[2]
b = open(path, 'rb').read()
n = struct.unpack('<I', b[12:16])[0]
js = json.loads(b[20:20 + n]); off = 20 + n
bl = struct.unpack('<I', b[off:off + 4])[0]; binc = b[off + 8: off + 8 + bl]
pts = []
for ni, node in enumerate(js['nodes']):
    if 'mesh' not in node or not js['meshes'][node['mesh']]['name'].startswith('Rocks'):
        continue
    t = node.get('translation', [0, 0, 0])
    for prim in js['meshes'][node['mesh']]['primitives']:
        acc = js['accessors'][prim['attributes']['POSITION']]
        bv = js['bufferViews'][acc['bufferView']]
        a = np.frombuffer(binc, dtype=np.float32, count=acc['count'] * 3, offset=bv.get('byteOffset', 0) + acc.get('byteOffset', 0)).reshape(-1, 3) + np.array(t)
        pts.append(a)
P = np.concatenate(pts)
PAD = 2.3
gx = P[:, 0] + 57.0; gy = P[:, 1] + PAD - PAD; gz = P[:, 2] + 60.0          # sea level: gltf y = -PAD
gy = P[:, 1] + PAD                                                           # game y with the model raised by pad_y = PAD
sel = (gy > -2.5) & (gy < 0.4)
print('rock vertices', len(P), 'near the waterline', int(sel.sum()), 'x', gx[sel].min(), gx[sel].max(), 'z', gz[sel].min(), gz[sel].max())
json.dump({"pts": np.stack([gx[sel], gy[sel], gz[sel]], 1).round(3).tolist()}, open(out, 'w'))
