"""Takes single outcrops out of the baked rock of an island, and leaves every other stone of it as it was (N10, Adam, 27 Dec 2026: the outcrop
behind the houses at Porto Vecchio went, "too restrictive for town planning"; the big quarry cliff beside it stays). Where: data/cliff_look.json,
solid.cover.none = {island: [[x, z, metres], ...]}. bake.sh runs it after make_cliffs.py, before the rock is packed:
    python3 tools/cliffs/take_out.py <the folder make_cliffs.py wrote to> capraia
An outcrop can be cut off cleanly where the rock between it and its neighbour lies under the ground. The ground itself: tools/island/ease_ground.py.
Capraia's rock in the repository is the bake of v1.366 (24 Dec 2026, on the ground of that day) with this done to it. A whole new bake would cut the
beds of all its cliffs afresh, so they would stand in the same places but look different."""
import json, os, sys
import numpy as np

GODOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'godot')


def gone(spots, x, z):
    return np.min([np.hypot(x - a, z - b) - r for a, b, r in spots], 0) < 0.0


def main():
    none = json.load(open(os.path.join(GODOT, 'data', 'cliff_look.json')))['solid']['cover'].get('none', {})
    folder = sys.argv[1]
    for name in sys.argv[2:] or list(none):
        spots = none.get(name, [])
        path = os.path.join(folder, name)
        if not spots or not os.path.exists(path + '.clf'):
            continue
        head = np.fromfile(path + '.ground', '<f4', 5)
        ax, az = float(head[3]), float(head[4])                        # (the spots are in the island's own metres)
        raw = open(path + '.clf', 'rb').read()
        at = 0

        def read(t, k):
            nonlocal at
            a = np.frombuffer(raw, t, int(k), at)
            at += a.nbytes
            return a
        out = [read('<u4', 1).tobytes()]
        cut = 0
        for _ in range(int(np.frombuffer(out[0], '<u4')[0])):
            nv, many = read('<u4', 2)
            p = read('<f4', nv * 3).reshape(-1, 3)
            rest = read('<f4', nv * 11)
            lists = [read('<i4', read('<u4', 1)[0]).reshape(-1, 3) for _ in range(many)]
            new = []
            for k, t in enumerate(lists):                              # the whole piece, then its reduced copies
                c = p[t].mean(1) if len(t) else np.zeros((0, 3))
                g = gone(spots, c[:, 0] - ax, c[:, 2] - az)
                cut += int(g.sum()) if k == 0 else 0
                new.append(t[~g])
            used = np.unique(np.concatenate([t.ravel() for t in new])) if len(new[0]) else np.zeros(0, int)
            if len(used) < nv:                                         # points that nothing hangs on any more go too
                to = np.full(nv, -1, '<i4')
                to[used] = np.arange(len(used))
                k = 0
                parts = []
                for w in (3, 4, 2, 2):                                    # normal, colour, the two places in the pictures
                    parts.append(rest[k:k + nv * w].reshape(-1, w)[used])
                    k += nv * w
                p, rest, new = p[used], np.concatenate([q.ravel() for q in parts]), [to[t] for t in new]
            out.append(np.array([len(p), many], '<u4').tobytes() + p.astype('<f4').tobytes() + rest.astype('<f4').tobytes())
            for t in new:
                out.append(np.uint32(t.size).tobytes() + t.astype('<i4').tobytes())
        open(path + '.clf', 'wb').write(b''.join(out))
        s = np.fromfile(path + '.spots', '<f4').reshape(-1, 7)            # its bushes and loose stones
        keep = ~gone(spots, s[:, 0] - ax, s[:, 2] - az)
        s[keep].tofile(path + '.spots')
        c = np.fromfile(path + '.cover', np.uint8).copy()                 # how much of the ground is rock, and how far it gives way
        n = int(round((c.size / 2) ** 0.5))
        half, cell = float(head[1]), float(head[2])
        z, x = np.meshgrid(np.arange(n) * cell - half, np.arange(n) * cell - half, indexing='ij')
        g = gone(spots, x, z).ravel()
        c[np.concatenate([g, g])] = 0
        c.tofile(path + '.cover')
        print('%s: %d triangles, %d bushes and stones taken out' % (name, cut, (~keep).sum()))


if __name__ == '__main__':
    main()
