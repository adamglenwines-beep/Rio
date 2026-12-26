"""quick.py what boat from to cam,cam [fps] [name] [cols]: a quick film and rows of the bare figure (what: rope, tiller, hatch)"""
import sys;arg=sys.argv[1:];sys.argv=['x']
from moves import *
import film,boats
what,boat=arg[0],arg[1];t0,t1=float(arg[2]),float(arg[3]);cams=arg[4].split(',');fps=float(arg[5]) if len(arg)>5 else 8;name=arg[6] if len(arg)>6 else 'q'
m=boats.mover(what,boat);b=Bare(m.f.B);sc=[film.Scene(c) for c in cams];fr=[];mi={}
for t in np.arange(t0,t1+1e-6,1/fps):
    (q,off),o=m.pose(t);X=b(q,off);row=[]
    for k,v in o['miss'].items():
        if v>.003: mi.setdefault(k,[]).append((round(float(t),2),round(float(v),3)))
    for s in sc:
        s.start();boats.scenery(s,what,m,t);s.tris(X,b.T,b.C)
        s.text('%.2f'%t);row.append(s.I.copy())
    fr.append(np.hstack(row))
for k,v in mi.items(): print('out of reach',k,'most',max(x[1] for x in v),v[:14],len(v))
film.mp4(f'{shop.O}{name}.mp4',fr,fps);film.sheet(f'{shop.O}{name}.jpg',fr,int(arg[7]) if len(arg)>7 else max(1,int(10/len(cams))),.42)
