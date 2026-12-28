"""LEAF1 (28 Dec 2026): store the leaf cards of a tree once instead of twice.
trees.py and trees_new.py make every card with a front and a back that lie in the same place. The game draws a card from both sides by itself
(godot/kit/props/trees/leaf_cards.gdshader), so the backs are taken out: half the triangles, the same picture. Trunks are left as they are.
Run it after trees.py / trees_new.py, from the repo root; doing it twice does no harm:
  python3 tools/kit/props/leaf_once.py godot/kit/props/trees/carob.gltf ..."""
import json, sys
import numpy as np

TYPE = {5126: 'f4', 5123: 'u2', 5125: 'u4', 5121: 'u1'}
WIDE = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def once(path):
    g = json.load(open(path))
    file = path.rsplit('/', 1)[0] + '/' + g['buffers'][0]['uri']
    raw = open(file, 'rb').read()

    def read(i):
        a = g['accessors'][i]
        v = g['bufferViews'][a['bufferView']]
        assert 'byteStride' not in v or v['byteStride'] == np.dtype(TYPE[a['componentType']]).itemsize * WIDE[a['type']]
        return np.frombuffer(raw, TYPE[a['componentType']], a['count'] * WIDE[a['type']], v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, WIDE[a['type']])

    new = {}
    for m in g['meshes']:
        if not m['name'].split('_')[-1].startswith('Leaves') and not m['name'].startswith('Leaves'):
            continue
        for pr in m['primitives']:
            at = {k: read(i) for k, i in pr['attributes'].items()}
            tri = read(pr['indices']).reshape(-1, 3)
            P = np.round(at['POSITION'], 4)
            seen, keep = {}, []
            worst = 0.0
            for t in tri:
                k = tuple(sorted(tuple(P[i]) for i in t))
                if k in seen:                                   # the back of a card: it must say the same as its front
                    f = {tuple(P[i]): i for i in seen[k]}
                    for i in t:
                        for n in at:
                            worst = max(worst, float(np.abs(at[n][i].astype(float) - at[n][f[tuple(P[i])]].astype(float)).max() / (65535 if at[n].dtype.kind == 'u' else 1)))
                    continue
                seen[k] = t
                keep.append(t)
            keep = np.array(keep)
            used, back = np.unique(keep, return_inverse=True)
            print('%s %s: %d triangles -> %d, front and back differ by at most %.5f' % (path, m['name'], len(tri), len(keep), worst))
            for n, i in pr['attributes'].items():
                new[i] = at[n][used]
            new[pr['indices']] = back.reshape(-1, 1).astype(tri.dtype)
            for a in pr['attributes'].values():
                g['accessors'][a]['count'] = len(used)
            g['accessors'][pr['indices']]['count'] = len(keep) * 3
    out = b''
    views = []
    for i, a in enumerate(g['accessors']):                      # one view for each list, one after the other
        v = dict(g['bufferViews'][a['bufferView']])
        data = (new[i] if i in new else read(i)).tobytes()
        out += b'\0' * (-len(out) % 4)
        v.update(byteOffset=len(out), byteLength=len(data))
        a.pop('byteOffset', None)
        a['bufferView'] = len(views)
        views.append(v)
        out += data
    assert not any('bufferView' in im for im in g.get('images', []))
    out += b'\0' * (-len(out) % 4)
    g['bufferViews'] = views
    g['buffers'][0]['byteLength'] = len(out)
    for m in g['materials']:
        if m['name'].startswith('TreeLeaf'):
            m['doubleSided'] = True
    open(file, 'wb').write(out)
    json.dump(g, open(path, 'w'), indent='\t')


for p in sys.argv[1:]:
    once(p)
