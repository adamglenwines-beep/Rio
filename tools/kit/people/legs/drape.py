"""drape.py: the trousers of garment.py through a whole movement. Bones first (Move), then each moment settles from the one before (drape.c), so that folds come and go with the bend of the knee and
the hip and never jump. The legs are the figure's real ones, so the cloth cannot fall flat."""
import numpy as np,ctypes,os
from scipy.spatial import cKDTree
from scipy.spatial.transform import Rotation as Ro
from scipy.ndimage import gaussian_filter1d as g1
import garment as G
f4=lambda a:np.ascontiguousarray(a,np.float32)
class Move:
    """R, t: how his own bones lie at every moment (point = R @ rest + t); gives the thirteen bones of the trousers, half-way ones between"""
    def __init__(s,R,t,BN,J):
        i={b:k for k,b in enumerate(BN)};r=[];p=[]
        def own(b): r.append(R[:,i[b]]);p.append(t[:,i[b]])
        def half(a,b,at,out=0.):
            A=Ro.from_matrix(R[:,i[a]]);d=(Ro.from_matrix(R[:,i[b]])*A.inv()).as_rotvec();h=(Ro.from_rotvec(d*.5)*A).as_matrix();c=R[:,i[b]]@at+t[:,i[b]];bend=np.linalg.norm(d,axis=1)
            r.append(h);p.append(c-h@at+np.einsum('tab,b->ta',h,np.array([0,-1.,0]))*(out*(1-np.cos(bend/2)))[:,None]);return bend
        own('pelvis');s.bend={}
        for q in 'lr':
            s.bend['hip_'+q]=half('pelvis','thigh_'+q,J['thigh_'+q]);own('thigh_'+q);s.bend['knee_'+q]=half('thigh_'+q,'calf_'+q,J['calf_'+q],.03);own('calf_'+q);own('foot_'+q)
        own('spine_01');own('spine_02')
        s.R=np.stack(r,1);s.t=np.stack(p,1)
def lay(V,W,R,t): return np.einsum('ij,tjab,ib->tia',W,R,V,optimize=True)+np.einsum('ij,tja->tia',W,t)
def mats(W,R): return np.einsum('ij,tjab->tiab',W,R)
def between(u,a,b): u=np.clip((u-a)/(b-a),0,1);return u*u*(3-2*u)
def trouser_threads(g,slack=1.032):
    """lengths of the cloth: along the threads (they hold), across them (gives way), over two squares (its stiffness): [(a, b, kind, length)]; a little too long, as trousers are"""
    e=[];kind=[];H,N,PP,U=G.H,G.N,G.P,G.U
    for s in(0,1):
        L=g['leg'][s];K=g['hip'][s]
        for j in range(H):
            for i in range(N):
                e+=[(L[j,i],L[j,(i+1)%N]),(L[j,i],L[j,(i+2)%N])];kind+=[0,3]
                if j<H-1: e+=[(L[j,i],L[j+1,i]),(L[j,i],L[j+1,(i+1)%N]),(L[j,(i+1)%N],L[j+1,i])];kind+=[1,2,2]
                if j<H-2: e.append((L[j,i],L[j+2,i]));kind.append(3)
        for j in range(PP):
            for i in range(U):
                if i<U-1: e.append((K[j,i],K[j,i+1]));kind.append(0)
                if j<PP-1: e.append((K[j,i],K[j+1,i]));kind.append(1)
                if j<PP-1 and i<U-1: e+=[(K[j,i],K[j+1,i+1]),(K[j,i+1],K[j+1,i])];kind+=[2,2]
                if i<U-2: e.append((K[j,i],K[j,i+2]));kind.append(3)
                if j<PP-2: e.append((K[j,i],K[j+2,i]));kind.append(3)
    e=np.array(e,np.int32);kind=np.array(kind);X0=g['X'];leg=np.clip((G.CROTCH-X0[:,2])/.05,0,1);long=1+(slack-1)*leg;L=np.linalg.norm(X0[e[:,0]]-X0[e[:,1]],axis=1);m=(long[e[:,0]]+long[e[:,1]])/2
    return e,kind,L*np.where(kind==1,m,np.where(kind==2,(m+1)/2,np.where(kind==3,m,1.004)))
def trouser_room(g):
    z=g['X'][:,2];far=.034*between(z,G.HEM+.004,G.HEM+.09)*(1-between(z,.90,1.02))+.0015;far[g['mid']]=np.minimum(far[g['mid']],.018);return far,np.interp(z,[.1,.3,.62,.85,1.0,1.1],[.006,.006,.007,.006,.004,.003])
def posed(V,Nn,W,R,t):
    B=lay(V,W,R,t);n=np.einsum('tiab,ib->tia',mats(W,R),Nn);return B,n/(np.linalg.norm(n,axis=2,keepdims=True)+1e-9)
def run(X0,W,R,t,threads,far,off,body,so,times,down=.00001,even=.045,name=''):
    """X0, W: the cloth at rest and its shares in the bones R, t. far: how far each point may go from where the bones have it; off: how far it keeps from what is under it, body(f) = (points, normals) of that at
    moment f -> places (moments, points, 3), and what the settling adds, seen from the rest"""
    lib=ctypes.CDLL(so);P=lambda a:a.ctypes.data_as(ctypes.c_void_p);n=len(X0);e,kind,L=threads;o=np.random.default_rng(4).permutation(len(e));e=np.ascontiguousarray(e[o],np.int32);kind=kind[o];L=f4(L[o]);pull=f4(np.choose(kind,[1.,1.,.35,.0]));push=f4(np.choose(kind,[.9,.9,.08,.075]))
    A=mats(W,R);Y=lay(X0,W,R,t);d0=np.zeros((n,3));out=[];fa=f4(far);of=f4(off);dn=f4([0,0,-down])
    for f in range(-1,len(Y)):
        f0=max(f,0);x=f4(Y[f0]+np.einsum('iab,ib->ia',A[f0],d0*.97));V,Nn=body(f0);tr=cKDTree(V);goal=f4(Y[f0])
        for k in range(24 if f<0 else 5):
            d,i=tr.query(x,k=4,workers=2);w=1/(d*d+1e-6);w/=w.sum(1,keepdims=True);nn=(Nn[i]*w[...,None]).sum(1);nn/=np.linalg.norm(nn,axis=1,keepdims=True)+1e-9;p=(V[i]*w[...,None]).sum(1)
            lib.settle(n,P(x),len(e),P(e),P(L),P(pull),P(push),P(f4(p)),P(f4(nn)),P(of),P(goal),P(fa),P(dn),20)
        d0=np.einsum('iab,ib->ia',np.linalg.pinv(A[f0],rcond=.2),x-Y[f0])
        if f>=0: out.append(d0.copy())
    # smoothed over a tenth of a second (the moments do not lie evenly)
    D=np.array(out);tt=np.asarray(times);S=np.zeros_like(D)
    for f in range(len(D)): w=np.exp(-((tt-tt[f])/even)**2/2);w/=w.sum();S[f]=np.tensordot(w,D,1)
    a=np.linalg.norm(D,axis=2);print('%s: folds mean %.1f mm, 95%% %.1f, largest %.1f; from moment to moment %.1f mm at most'%(name,a.mean()*1e3,np.percentile(a,95)*1e3,a.max()*1e3,np.linalg.norm(np.diff(S,axis=0),axis=2).max()*1e3))
    return Y+np.einsum('tiab,tib->tia',A,S),S
