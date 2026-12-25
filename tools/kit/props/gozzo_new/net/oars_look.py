"""oars_look.py [cams] [name]: him laying the oars in, bare, in rows and a film; and how near each oar comes to the boat, the child and himself"""
import sys;arg=sys.argv[1:]
from cast import *
import film,oars
from mathutils.bvhtree import BVHTree as BT
cams=(arg[0] if arg else 'back,side').split(',');name=arg[1] if len(arg)>1 else 'oa'
g=pickle.load(open(shop.S+'g/data/gozzo_low.pkl','rb'))['oar'];OV=np.asarray(g['V'],float);OT_=np.asarray(g['T'])
def place(H,d,W): return OV@np.stack([d,W,np.cross(d,W)],1).T+H
f=Fig();b=Bare(f.B);bV,bT,bC=film.boat();boy=pickle.load(open(shop.S+'g/data/crew.pkl','rb'))['boy'];sc=[film.Scene(c) for c in cams];fr=[]
tree=lambda V,T:BT.FromPolygons([tuple(v) for v in V],np.asarray(T).tolist())
tb=tree(bV,bT);yV=[];yT=[];o=0
for q in boy: yV.append(np.array(q['V'])*[-1,1,1]);yT.append(np.array(q['T'])[:,::-1]+o);o+=len(q['V'])
ty=tree(np.concatenate(yV),np.concatenate(yT));low={}
line=np.c_[np.linspace(0,3.8,120),np.zeros(120),np.zeros(120)]
for w in np.arange(0,OARS+1e-6,1/12):
    (q,off),o=oars.pose(f,w);X=b(q,off);row=[];O=[oars.oar(w,s) for s in(1,-1)];OO=[place(*k[:3]) for k in O];tm=tree(X[:],b.T)
    for s,k in zip((1,-1),O):
        L=k[0]+line[:,:1]*k[1];r=np.interp(line[:,0],[0,.16,.3,3,3.8],[.0185,.0185,.03,.03,.012])
        for nm,t in(('boat',tb),('child',ty),('him',tm)):
            m=min(((t.find_nearest(Vector(p),.4)[3] or .4)-r_,i) for i,(p,r_) in enumerate(zip(L,r)) if nm!='him' or abs(line[i,0]-k[4])>.16);
            low.setdefault((nm,s),[]).append((round(m[0]*100,1),round(w,2),round(line[m[1],0],1)))
    hands=[np.linalg.norm(o[q][0]-k[3]) for q,k in(('r',O[0]),('l',O[1]))]
    if w<2 and max(hands)>.01: print('%.2f hands off the oars by %.3f %.3f'%(w,*hands))
    for s in sc:
        s.start();s.tris(bV,bT,bC)
        for q in boy: s.tris(np.array(q['V'])*[-1,1,1],np.array(q['T'])[:,::-1],(150,170,190))
        s.tris(X,b.T,b.C)
        for V in OO: s.tris(V,OT_,(60,120,230))
        s.text('%.2f'%w);row.append(s.I.copy())
    fr.append(np.hstack(row))
for k,v in low.items(): print(k,'nearest cm (second, metres along):',sorted(v)[:4],'laid',v[-1])
film.mp4(f'{shop.S}{name}.mp4',fr,12);film.sheet(f'{shop.S}{name}.jpg',fr[::2],5,.55)
