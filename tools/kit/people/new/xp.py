import ctypes,numpy as np,time
from gar import *
_l=ctypes.CDLL('/home/claude/w/xpbd.so');fp=np.ctypeslib.ndpointer(np.float32,flags='C');ip=np.ctypeslib.ndpointer(np.int32,flags='C');cf=ctypes.c_float;ci=ctypes.c_int
_l.sim.argtypes=[ci,fp,fp,fp,fp,fp,ci,ip,fp,fp,ci,fp,fp,fp,ci,cf,cf,cf,cf,cf,cf,ci,ip,ip,cf]
f32=lambda a:np.ascontiguousarray(a,np.float32)
class Cloth:
    def __init__(s,V,Fs,rest,pin,bend=2e-6,stretch=1e-9,selfd=.006,thick=.004,fric=.4,damp=1.5):
        s.X=f32(V).copy();s.Vel=np.zeros_like(s.X);s.ps=f32(pin);s.F=tri(Fs);s.T=s.X.copy()
        E={};
        for f in s.F:
            for i in range(3):
                a,b,c=f[i],f[(i+1)%3],f[(i+2)%3];E.setdefault((min(a,b),max(a,b)),[]).append(c)
        e=[k for k in E];b=[(o[0],o[1]) for o in E.values() if len(o)==2]
        r=np.random.default_rng(0);e=np.array(e);e=e[r.permutation(len(e))];b=np.array(b).reshape(-1,2)
        s.E=np.ascontiguousarray(np.vstack([b,e]),np.int32);s.C=f32(np.r_[np.full(len(b),bend),np.full(len(e),stretch)])
        s.setrest(rest);A=adj(len(V),s.F);A=((A@A+A)>0).tocsr();s.aS=A.indptr.astype(np.int32);s.aL=A.indices.astype(np.int32)
        s.k=dict(selfd=selfd,thick=thick,fric=fric,damp=damp)
    def setrest(s,rest): s.L=f32(np.linalg.norm(rest[s.E[:,0]]-rest[s.E[:,1]],axis=1))
    def step(s,B0,B1,N1,T=None,dt=1/24,sub=40,grav=9.8):
        T1=s.T if T is None else f32(T)
        _l.sim(len(s.X),s.X,s.Vel,s.T,T1,s.ps,len(s.E),s.E,s.L,s.C,len(B0),f32(B0),f32(B1),f32(N1),sub,dt,grav,s.k['thick'],s.k['fric'],s.k['damp'],s.k['selfd'],0,s.aS,s.aL,0);s.T=T1
def largest(V,Fs):
    from scipy.sparse.csgraph import connected_components as cc
    n,l=cc(adj(len(V),Fs));b=np.bincount(l).argmax();return compact(V,[f for f in Fs if l[f[0]]==b])
