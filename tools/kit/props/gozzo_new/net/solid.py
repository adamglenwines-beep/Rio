"""How far every place in and round the boat is from the nearest thing in it (boat, crate, child, oars laid in): solid.npz, a grid of 2 cm"""
import shop as S_;import shop,numpy as np,pickle,bpy
from mathutils.bvhtree import BVHTree as BT
from mathutils import Vector
S=shop.S;V=[];T=[];o=0
def add(v,t):
    global o
    v=np.asarray(v,float);t=np.asarray(t);V.append(v);T.append(t+o);o+=len(v)
g=pickle.load(open(S+'g/data/gozzo_low.pkl','rb'));oar=g.pop('oar')
for k,p in g.items():
    if k in('net','fish'): continue
    add(np.array(p['V'])*([-1,1,1] if k=='crate' else 1),p['T'])
unit=lambda v:v/np.linalg.norm(v)
import oars as OA
for s in(-1,1):                                      # as he lays them (oars.py)
    st,x,y=OA.LAID['H']*[s,1,1],unit(OA.LAID['d']*[s,1,1]),np.array([-s,0,0.]);y=unit(y-x*(y@x));add(np.asarray(oar['V'],float)@np.stack([x,y,np.cross(x,y)],1).T+st,oar['T'])
for b in pickle.load(open(S+'g/data/crew.pkl','rb'))['boy']: add(S_.boy(b['V']),b['T'])
V=np.concatenate(V);T=np.concatenate(T);bv=BT.FromPolygons([tuple(v) for v in V],T.tolist());c=.02;lo=np.array([-1.3,-1.9,-.42]);hi=np.array([1.3,2.3,1.16]);n=((hi-lo)/c).astype(int)+1;D=np.full(n,.2,np.float32)
for i in range(n[0]):
    for j in range(n[1]):
        for k in range(n[2]):
            h=bv.find_nearest(Vector(lo+c*np.array([i,j,k])),.12)
            if h[0] is not None: D[i,j,k]=h[3]
import gozzo as gz                                    # below the floor boards there is no room: the way out is up
for j in range(n[1]):
    y=lo[1]+c*j
    if abs(y)<2.25:
        w=max(0.,gz.inx(y/3.3,gz.FLOOR))+.02
        for k in range(n[2]):
            z=lo[2]+c*k
            if z<gz.FLOOR+.03: m=np.abs(lo[0]+c*np.arange(n[0]))<w;D[m,j,k]=np.minimum(D[m,j,k],z-gz.FLOOR) if z<gz.FLOOR else D[m,j,k]
np.savez(S+'solid.npz',D=D,lo=lo,c=c);print(D.shape,(D<.02).mean())
