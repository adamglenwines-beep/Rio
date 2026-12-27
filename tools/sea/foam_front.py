"""N2 (28 Dec 2026): the foam of the long fronts, godot/textures/foam_front.png, 1024 x 1024, tiles. The way the waves run lies along the picture's height.
    python3 tools/sea/foam_front.py [OUT.png LOOK.png]      (needs numpy, scipy, Pillow)"""
import os, sys, numpy as np
from PIL import Image
from scipy.spatial import cKDTree
from scipy import ndimage as nd
N=1024; yy,xx=np.mgrid[0:N,0:N].astype(float)
def smooth(sx,sy,seed):
    f=nd.gaussian_filter(np.random.default_rng(seed).standard_normal((N,N)),(sy,sx),mode='wrap'); return (f-f.mean())/f.std()
def cells(n,seed,long_=1.0,warp=6,ws=12,crowd=1.2):
    """d1, d2-d1 to the nearest points; long_: cells this many times longer along v"""
    r=np.random.default_rng(seed); p=r.random((n,2))*N
    dens=smooth(80,80,seed+50); p=p[r.random(n)<1/(1+np.exp(-crowd*dens[p[:,1].astype(int),p[:,0].astype(int)]))]
    q=np.stack([(xx+warp*smooth(ws,ws*long_,seed+1))%N,((yy+warp*long_*smooth(ws,ws*long_,seed+2))%N)/long_],-1).reshape(-1,2)
    p=p.copy(); p[:,1]/=long_
    t=cKDTree(p,boxsize=[N,N/long_]); d,_=t.query(q,k=2,workers=-1); return d[:,0].reshape(N,N),(d[:,1]-d[:,0]).reshape(N,N)
def even(f,lo=0.0):
    o=np.empty(N*N); o[np.argsort(f,axis=None)]=np.linspace(0,1,N*N); return o.reshape(N,N)
def net(n,seed,long_,**k):
    d,e=cells(n,seed,long_,**k); return np.clip(e/(nd.gaussian_filter(e,40,mode='wrap')*2.2),0,1.6)
def make():
    # RED: how long each dot lasts: threads between holes that are longer the way the wave runs
    big=net(700,1,2.6,warp=8); small=net(3600,2,2.2,warp=5); wee=net(12000,3,1.6,warp=2.5,ws=5)
    f=(1-np.minimum(big,1)**.6)*1.0+(1-np.minimum(small,1)**.75)*.50+(1-np.minimum(wee,1))*.20+.10*smooth(40,70,7)+.08*smooth(6,14,8)
    red=even(nd.gaussian_filter(f,.8,mode='wrap'))
    # GREEN: lumps, round on top and pinched between: the front's edge and its light and shade
    h=np.zeros((N,N))
    for n,s,w in ((700,11,1.0),(2600,12,.45),(9000,13,.10)):
        d,_=cells(n,s,1.0,warp=3,crowd=0); m=np.sqrt(N*N/(n*.5)); h+=w*np.clip(1-(d/(m*.75))**2,0,1)
    h-=.6*(nd.gaussian_filter(h,60,mode='wrap')-h.mean()); green=np.clip((h-np.percentile(h,2))/(np.percentile(h,99)-np.percentile(h,2)),0,1)
    # BLUE: a web of thin threads with wide round holes
    a=net(260,21,1.0,warp=14,ws=16); b=net(1100,22,1.0,warp=8)
    w=np.maximum(np.exp(-(a/.16)**1.0),.75*np.exp(-(b/.13)))+.10*smooth(50,50,23)+.03*smooth(5,5,24)
    blue=even(nd.gaussian_filter(w,.7,mode='wrap'))
    return np.dstack([red,green,blue])
if __name__ == '__main__':
    im = make(); here = os.path.dirname(os.path.abspath(__file__))
    Image.fromarray((im * 255).round().astype(np.uint8)).save(sys.argv[1] if len(sys.argv) > 1 else here + '/../../godot/textures/foam_front.png')
    if len(sys.argv) > 2:      # a small look: red worn away in four steps, the lumps, the web in three steps
        z = im[:512, :512]; row = [(z[..., 0] > 1 - t) * 1.0 for t in (.85, .65, .45, .25)]; row2 = [z[..., 1]] + [(z[..., 2] > 1 - t) * 1.0 for t in (.4, .25, .12)]
        Image.fromarray((np.vstack([np.hstack(row), np.hstack(row2)]) * 255).astype(np.uint8)).save(sys.argv[2])
