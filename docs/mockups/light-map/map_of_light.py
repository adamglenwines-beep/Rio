import sys; sys.path.insert(0,'/home/claude/light')
from base import *
import numba as nb, time
t=L('t_dep'); HF=(200-(t[...,0]*256+t[...,1])).astype(np.float32); HF=np.where(HF<-3,-0.2,HF)
CX,CZ,HX,HZ=66.0,-66.0,160.0,90.0
tw=np.clip(L('t_white'),0,.8); tw=cv2.medianBlur((tw*255).astype(np.uint8),5).astype(np.float32)/255
sundir=-np.array([0.065403,-0.779222,-0.623326],np.float32)   # towards the sun
S=N['sun']*srgb2lin([1.0,0.9259,0.7872]); 
def campos(dep,O,X,Y,Z,fov=45.0):
    t=np.tan(np.radians(fov/2)); a=W/H
    j,i=np.meshgrid(np.arange(W),np.arange(H)); x=((j+.5)/W*2-1)*t*a; y=(1-(i+.5)/H*2)*t
    return (np.array(O)+x[...,None]*np.array(X)+y[...,None]*np.array(Y)-np.array(Z)) if dep is None else (np.array(O)+dep[...,None]*(x[...,None]*np.array(X)+y[...,None]*np.array(Y)-np.array(Z))).astype(np.float32)
@nb.njit(parallel=True,fastmath=True,cache=True)
def shadowheight(HF,sx,sy,sz,CX,CZ,HX,HZ):
    h,w=HF.shape; out=np.empty((h,w),np.float32); cell=2*HX/w; sh=np.sqrt(sx*sx+sz*sz); ux=sx/sh; uz=sz/sh; tn=sy/sh
    for i in nb.prange(h):
        for j in range(w):
            m=-1e9; d=0.0
            for k in range(1,360):
                d=k*cell; jj=int(j+ux*k); ii=int(i+uz*k)
                if ii<0 or jj<0 or ii>=h or jj>=w: break
                v=HF[ii,jj]-d*tn
                if v>m: m=v
            out[i,j]=m
    return out
@nb.njit(parallel=True,fastmath=True,cache=True)
def gather(P,Nn,ok,HF,SHD,ALB,wall,S,sun,sky,CX,CZ,HX,HZ,naz,reach):
    h,w=ok.shape; out=np.zeros((h,w,4),np.float32); hh,ww=HF.shape; cell=2*HX/ww
    for i in nb.prange(h):
        for j in range(w):
            if not ok[i,j]: continue
            nx,ny,nz=Nn[i,j]; x0=P[i,j,0]+nx*.45; y0=P[i,j,1]+ny*.15+0.05; z0=P[i,j,2]+nz*.45
            r=g=b=vis=0.0
            for a in range(naz):
                ph=2*np.pi*(a+.5)/naz; cx=np.cos(ph); cz=np.sin(ph); nhz=nx*cx+nz*cz
                e=-1.5607; 
                def_F=nhz*(e/2+np.sin(2*e)/4)+ny*np.sin(e)**2/2
                d=.35; prevH=y0-0.3; Fo=def_F
                i0=int((z0-CZ+HZ)/(2*HZ)*hh); j0=int((x0-CX+HX)/(2*HX)*ww); i0=min(max(i0,0),hh-1); j0=min(max(j0,0),ww-1)
                inside=HF[i0,j0]>y0+.5
                while d<reach:
                    fx=(x0+cx*d-CX+HX)/(2*HX)*ww; fz=(z0+cz*d-CZ+HZ)/(2*HZ)*hh
                    jj=int(fx); ii=int(fz)
                    if ii<0 or jj<0 or ii>=hh or jj>=ww: break
                    H_=HF[ii,jj]
                    if inside:
                        if H_<=y0+.5 or d>2.3: inside=False
                        else:
                            d+=.25; prevH=y0; continue
                    el=np.arctan((H_-y0)/d)
                    if el>e:
                        Fn=nhz*(el/2+np.sin(2*el)/4)+ny*np.sin(el)**2/2
                        # only the side the surface faces
                        w_=0.0
                        mid=.5*(el+e); nd=np.cos(mid)*nhz+np.sin(mid)*ny
                        if nd>0: w_=max(0.0,Fn-Fo)
                        if w_>0:
                            iswall=(H_-prevH)>max(.7,1.2*max(cell,d*.12))
                            yy=y0+d*np.tan(mid)
                            i2=int((z0+cz*(d-.5)-CZ+HZ)/(2*HZ)*hh) if iswall else ii
                            j2=int((x0+cx*(d-.5)-CX+HX)/(2*HX)*ww) if iswall else jj
                            i2=min(max(i2,0),hh-1); j2=min(max(j2,0),ww-1)
                            lit=1.0 if yy+.25>=SHD[i2,j2] else 0.0
                            if iswall:
                                c=max(0.0,-(cx*sun[0]+cz*sun[2])); k=.45
                                r+=w_*wall[0]*(S[0]*c*lit+sky[0]*k); g+=w_*wall[1]*(S[1]*c*lit+sky[1]*k); b+=w_*wall[2]*(S[2]*c*lit+sky[2]*k)
                            else:
                                c=sun[1]; k=.75
                                r+=w_*ALB[ii,jj,0]*(S[0]*c*lit+sky[0]*k); g+=w_*ALB[ii,jj,1]*(S[1]*c*lit+sky[1]*k); b+=w_*ALB[ii,jj,2]*(S[2]*c*lit+sky[2]*k)
                        e=el; Fo=Fn
                    prevH=H_; d*=1.09; d+=.05
                Fe=nhz*(np.pi/4)+ny*.5
                mid=.5*(np.pi/2+e)
                # sky from the horizon up, only what the surface faces
                e0=np.arctan2(-nhz,max(ny,1e-4)) if ny>1e-4 else (-1.6 if nhz>0 else np.pi/2)
                lo=max(e,e0)
                if lo<np.pi/2:
                    Fl=nhz*(lo/2+np.sin(2*lo)/4)+ny*np.sin(lo)**2/2
                    vis+=max(0.0,Fe-Fl)
            q=2*np.pi/naz/np.pi
            out[i,j,0]=r*q; out[i,j,1]=g*q; out[i,j,2]=b*q; out[i,j,3]=vis*q
    return out
def normals(P,z,O):
    def d(ax):
        f=np.roll(P,-1,ax)-P; b=P-np.roll(P,1,ax); df=np.abs(np.roll(z,-1,ax)-z); db=np.abs(z-np.roll(z,1,ax))
        return np.where((df<db)[...,None],f,b)
    n=np.cross(d(1),d(0)); n/=np.linalg.norm(n,axis=-1,keepdims=True)+1e-9
    v=np.array(O)-P; n*=np.sign((n*v).sum(-1,keepdims=True)); 
    return n.astype(np.float32)
def smooth(E,z,n,it=3):
    # joint smoothing: keeps to the same surface
    k=1
    for s in range(it):
        acc=np.zeros_like(E); ws=np.zeros(z.shape,np.float32)
        for dy in range(-2,3):
            for dx in range(-2,3):
                sh=(dy*k,dx*k); z2=np.roll(z,sh,(0,1)); n2=np.roll(n,sh,(0,1)); e2=np.roll(E,sh,(0,1))
                w=np.exp(-np.abs(z2-z)/(.02*z*k+.02))*np.clip((n2*n).sum(-1),0,1)**8*np.exp(-(dx*dx+dy*dy)/4)
                acc+=e2*w[...,None]; ws+=w
        E=acc/(ws[...,None]+1e-6); k*=2
    return E
