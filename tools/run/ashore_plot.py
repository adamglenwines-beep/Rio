#!/usr/bin/env python3
"""N35: how boats come in to their places, from what tests/qa/ashore.gd wrote down.
   python3 tools/run/ashore_plot.py RUN.json [OTHER.json] [--plot=OUT.png] [--only=key,key] [--leaving]
One line for each arrival: speed at 12, 6, 3 and 1 m from its place, the last speed, the fastest turn, how long its last quarter turn took,
and how deep its hull went into a deck or another boat (metres, 0 = clear). With --plot: place, speed and heading of each (a second file: old beside new)."""
import json, math, sys
import numpy as np
SIZE = {'gozzo': (5.6, 1.9), 'tartana': (11.0, 3.6), 'leudo': (14.0, 4.2)}


def hull(x, y, yaw, L, B):
    d = np.array([math.sin(yaw), math.cos(yaw)]); s = np.array([-d[1], d[0]]); c = np.array([x, y])
    return np.array([c + d*L/2, c + d*L*.22 + s*B/2, c - d*L*.36 + s*B/2, c - d*L/2 + s*B*.2, c - d*L/2 - s*B*.2, c - d*L*.36 - s*B/2, c + d*L*.22 - s*B/2])


def deep(a, b):
    """How far two convex outlines go into each other (separating axes)."""
    least = 1e9
    for P in (a, b):
        for i in range(len(P)):
            e = P[(i+1) % len(P)] - P[i]; l = np.hypot(*e)
            if l < 1e-6: continue
            n = np.array([-e[1], e[0]])/l
            pa, pb = a@n, b@n
            o = min(pa.max(), pb.max()) - max(pa.min(), pb.min())
            if o <= 0: return 0.0
            least = min(least, o)
    return least


def kind(D, k):
    s = D['spots'].get(k) or D['spots'].get(k.replace('route:', 'visit:'))
    return (s or {}).get('kind') or ('leudo' if k.startswith('ship') else 'gozzo')


def arrivals(D, leaving=False):
    out = []
    for k, T in D['tracks'].items():
        A = np.array(T, float)
        if leaving: A = A[::-1]
        if len(A) < 100: continue
        dt = abs(A[1, 4]-A[0, 4])
        v = np.hypot(*np.diff(A[:, :2], axis=0).T)/dt
        still = v < 0.02
        i = 0
        while i < len(v):
            if still[i] and i > 100 and v[i-60:i].max() > 0.3:
                j = i
                while j < len(v) and still[j]: j += 1
                if (j-i)*dt > 8 or j == len(v):
                    out.append((k, i, A[max(0, i-int(70/dt)):i+int(4/dt)]))
                i = j
            i += 1
    return out


def facts(D, k, A):
    dt = abs(A[1, 4]-A[0, 4])
    away = np.where(np.hypot(A[:, 0]-A[-1, 0], A[:, 1]-A[-1, 1]) > 0.02)[0]
    end = away[-1]+1 if len(away) else 5
    P = A[:max(end, 5)+1]
    step = np.hypot(*np.diff(P[:, :2], axis=0).T)
    v = np.convolve(step/dt, np.ones(3)/3, 'same')
    go = np.concatenate([np.cumsum(step[::-1])[::-1], [0]])
    yaw = np.unwrap(A[:, 2]); w = np.degrees(np.abs(np.diff(yaw)))/dt
    at = lambda m: v[min(len(v)-1, np.argmax(go < m))] if len(v) else 0
    near = [i for i in range(len(P)) if go[i] < 25]
    turned = np.degrees(np.abs(yaw-yaw[-1]))
    quarter = (len(yaw)-1-np.max(np.where(turned > 80)[0]))*dt if (turned > 80).any() else 0
    done = (len(yaw)-1-np.max(np.where(turned > 5)[0]))*dt if (turned > 5).any() else 0
    L, B = SIZE[kind(D, k)]
    worst, whom = 0.0, ''
    for i in near:
        H = hull(P[i, 0], P[i, 1], P[i, 2], L, B)
        for q in D['solids']:
            q = np.array(q)
            if np.hypot(*(q.mean(0)-P[i, :2])) < 60:
                d = deep(H, q)
                if d > worst: worst, whom = d, 'deck'
        t = int(round((P[i, 4]-D['from'])/0.2))
        for o, T in D['tracks'].items():
            if o != k and t < len(T) and math.hypot(T[t][0]-P[i, 0], T[t][1]-P[i, 1]) < 14:
                d = deep(H, hull(T[t][0], T[t][1], T[t][2], *SIZE[kind(D, o)]))
                if d > worst: worst, whom = d, o
    jump = step.max() if len(step) else 0
    return dict(v12=at(12), v6=at(6), v3=at(3), v1=at(1), last=v[-3:].mean() if len(v) > 3 else 0, turn=w[near[0]:].max() if len(w) else 0, quarter=max(0, quarter-done), deep=worst, whom=whom, jump=jump)


def main():
    files = [a for a in sys.argv[1:] if not a.startswith('--')]
    opt = {a[2:].split('=')[0]: a.split('=')[-1] for a in sys.argv[1:] if a.startswith('--')}
    Ds = [json.load(open(f)) for f in files]
    All = []
    for D in Ds:
        rows = {}
        for k, i, A in arrivals(D, 'leaving' in opt):
            if 'only' in opt and k not in opt['only'].split(','): continue
            end = A[-1, :2]
            sp = min(((math.hypot(s['at'][0]-end[0], s['at'][1]-end[1]), n) for n, s in D['spots'].items()), default=(99, ''))
            if k.startswith('fish') and sp[0] > 12 : continue                       # (its fishing ground)
            rows[(k, round(end[0]/6), round(end[1]/6))] = (A, facts(D, k, A), D['spots'].get(sp[1], {}).get('sort', '?') if sp[0] < 12 else 'open', D)
        All.append(rows)
        print('%-34s %-6s %5s %5s %5s %5s %5s %6s %7s %5s' % ('', 'place', 'v12', 'v6', 'v3', 'v1', 'last', '°/s', 'quarter', 'deep'))
        for (k, *_), (A, F, s, _) in rows.items():
            print('%-34s %-6s %5.2f %5.2f %5.2f %5.2f %5.2f %6.1f %7.1f %5.2f %s%s' % (k[-34:], s, F['v12'], F['v6'], F['v3'], F['v1'], F['last'], F['turn'], F['quarter'], F['deep'], F['whom'][-20:], '  JUMPS %.1f m' % F['jump'] if F['jump'] > 1.5 else ''))
    if 'plot' not in opt: return
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    keys = [k for k in All[0] if all(k in R for R in All)]
    n = len(All)
    fig, ax = plt.subplots(len(keys), n+2, figsize=(4.2*(n+2), 3.6*len(keys)), squeeze=False)
    for r, key in enumerate(keys):
        for c, R in enumerate(All):
            A, F, s, D = R[key]; a = ax[r][c]; L, B = SIZE[kind(D, key[0])]
            e = A[-1, :2]
            for q in D['solids']:
                a.fill(*np.array(q).T, color='#b59b73')
            t = int(round((A[-1, 4]-D['from'])/0.2))
            for o, T in D['tracks'].items():
                if o != key[0] and 0 <= t < len(T): a.fill(*hull(*T[t][:3], *SIZE[kind(D, o)]).T, color='#999')
            P = A[-int(54/0.2):]
            a.plot(P[:, 0], P[:, 1], lw=1, color='#2a6f97')
            for i in range(len(P)-1, -1, -15):
                a.fill(*hull(*P[i, :3], L, B).T, fill=False, ec='#c0392b' if i == len(P)-1 else '#2a6f97', lw=.8)
            w = 13 if L < 8 else 22
            a.set_xlim(e[0]-w, e[0]+w); a.set_ylim(e[1]+w, e[1]-w); a.set_aspect('equal'); a.set_title(('old ' if n > 1 and c == 0 else 'new ' if n > 1 else '')+key[0][-22:]+' '+s, fontsize=8)
            tt = -np.arange(len(P))[::-1]*0.2
            v = np.concatenate([[0], np.hypot(*np.diff(P[:, :2], axis=0).T)/0.2])
            col = '#999' if n > 1 and c == 0 else '#c0392b'
            ax[r][n].plot(tt, v, color=col); ax[r][n].set_title('speed, m/s', fontsize=8)
            ax[r][n+1].plot(tt, np.degrees(np.unwrap(P[:, 2])-np.unwrap(P[:, 2])[-1]), color=col); ax[r][n+1].set_title('heading, degrees to go', fontsize=8)
    fig.tight_layout(); fig.savefig(opt['plot'], dpi=70)


main()
