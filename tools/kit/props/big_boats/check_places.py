"""Are the places in big_boats.json `rig` really free, and on the deck?  python3 check_places.py     (needs numpy and scipy; reads boats.py, no pictures)"""
import json
import os
import numpy as np
import boats
from hull import HULLS
HERE = os.path.dirname(os.path.abspath(__file__)); D = json.load(open(HERE+'/../../../../godot/data/big_boats.json')); FLOOR = ('deck', 'hull', 'strake', 'waterway', 'bulwark')
bad = 0
for n in HULLS:
    r = D[n]['rig']; P = [p for p in boats.build(n)]; tri = [(p.name, np.array([p.V[f[0]], p.V[f[i]], p.V[f[i+1]]])[:, [0, 2, 1]]*[1, 1, -1]) for p in P for f in p.F for i in range(1, len(f)-1)]
    def hits(x, z):
        """names and heights of everything over or under a point"""
        o = []
        for k, t in tri:
            (ax, _, az), (bx, _, bz), (cx, _, cz) = t; d = (bz-cz)*(ax-cx)+(cx-bx)*(az-cz)
            if abs(d) < 1e-9: continue
            u = ((bz-cz)*(x-cx)+(cx-bx)*(z-cz))/d; v = ((cz-az)*(x-cx)+(ax-cx)*(z-cz))/d
            if u >= -1e-6 and v >= -1e-6 and u+v <= 1+1e-6: o.append((k, float(u*t[0][1]+v*t[1][1]+(1-u-v)*t[2][1])))
        return o
    spots = [('load %d' % i, p[0], p[1], p[2], .23 if n == 'tartana' else .30, 1.0) for i, p in enumerate(r['load'])]+[('rope man', *r['rope_man']['stands'], .22, 1.8), ('helmsman\'s feet', -.35, r['helmsman']['deck'], r['helmsman']['seat'][2], .16, .6)]
    for name, x, y, z, half, tall in spots:
        dk = [h for k, h in hits(x, z) if k == 'deck']; off = abs(max(dk)-y) if dk else 9.; inn = set()
        for a in np.linspace(-half, half, 5):
            for b in np.linspace(-half, half, 5): inn |= {k for k, h in hits(x+a, z+b) if k not in FLOOR and y+.06 < h < y+tall and k not in ('tiller', 'rail')}
        if off > .03 or inn: bad += 1
        print('%-8s %-16s %5.2f %5.2f %5.2f  deck %.3f off%s' % (n, name, x, y, z, off, '  IN THE WAY: '+', '.join(sorted(inn)) if inn else ''))
print('places that are not right:', bad)
