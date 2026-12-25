"""quick.py from to cam,cam [fps] [name]: a quick film and rows of the bare figure"""
import sys;arg=sys.argv[1:]
from cast import *
import film,time
t0,t1=float(arg[0]),float(arg[1]);cams=arg[2].split(',');fps=float(arg[3]) if len(arg)>3 else 8;name=arg[4] if len(arg)>4 else 'q'
m=Mover();b=Bare(m.f.B);bV,bT,bC=film.boat();boy=pickle.load(open(shop.S+'g/data/crew.pkl','rb'))['boy'];sc=[film.Scene(c) for c in cams];fr=[];mi={}
for t in np.arange(t0,t1+1e-6,1/fps):
    (q,off),o=m.pose(t);X=b(q,off);row=[]
    for k,v in o['miss'].items():
        if v>.004: mi.setdefault(k,[]).append((round(t,2),round(v,3)))
    for s in sc:
        s.start();s.tris(bV,bT,bC)
        for g in boy: s.tris(np.array(g['V'])*[-1,1,1],np.array(g['T'])[:,::-1],(150,170,190))
        s.tris(X,b.T,b.C)
        for h,c in(('l',(60,220,60)),('r',(60,60,240))): p,ax,op=o[h];s.lines(np.array([p-ax*.09,p+ax*.09]),[[0,1]],c,2 if op<.3 else 1)
        s.text('%.2f'%t);row.append(s.I.copy())
    fr.append(np.hstack(row))
for k,v in mi.items(): print('out of reach',k,v[:14],len(v))
film.mp4(f'{shop.S}{name}.mp4',fr,fps);film.sheet(f'{shop.S}{name}.jpg',fr,max(1,int(10/len(cams))),.42)
