"""look.py what boat from to cam,cam [fps] [name] [cols] [scale]: the same as quick.py with the clothes on (out/crew_<what>_<boat>.npz)"""
import sys;arg=sys.argv[1:];sys.argv=['x']
from moves import *
import film,boats,dress
what,boat=arg[0],arg[1];t0,t1=float(arg[2]),float(arg[3]);cams=arg[4].split(',');fps=float(arg[5]) if len(arg)>5 else 8;name=arg[6] if len(arg)>6 else 'q'
m=boats.mover(what,boat);b=Bare(m.f.B);d=np.load(shop.O+f'{what}_{boat}.npz');X=d['X'];vc=np.zeros((len(b.V),3))
for t,c in zip(b.T,b.C): vc[t]=c
T=d['T'];C=vc[T[:,0]];sc=[film.Scene(c) for c in cams];fr=[];tk=dress.tiller_take()
for t in np.arange(t0,t1+1e-6,1/fps):
    f=min(len(X)-1,int(round(t*FPS)));row=[]
    for s in sc: s.start();boats.scenery(s,what,m,t if what=='rope' else tk[f][0]);s.tris(X[f],T,C);s.text('%.2f'%t);row.append(s.I.copy())
    fr.append(np.hstack(row))
film.mp4(f'{shop.O}{name}.mp4',fr,fps);film.sheet(f'{shop.O}{name}.jpg',fr,int(arg[7]) if len(arg)>7 else max(1,int(10/len(cams))),float(arg[8]) if len(arg)>8 else .42)
