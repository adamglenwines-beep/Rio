"""try_pose.py what boat from to: the bare figure 12 times a second: arms in the body, the rope in him, reach. Quick, before the clothes are worked out."""
import sys;arg=sys.argv[1:];sys.argv=['x']
from moves import *
import boats
from scipy.spatial import cKDTree as KD
what,boat,a,b=arg[0],arg[1],float(arg[2]),float(arg[3]);m=boats.mover(what,boat);B=Bare(m.f.B);T=B.T;W=B.W
bone=lambda *k:W[:,[i for i,n in enumerate(BN) if any(n.startswith(q) for q in k)]].sum(1)
armp={q:(W[:,[i for i,n in enumerate(BN) if n.endswith('_'+q) and any(z in n for z in('hand','lowerarm','index','middle','ring','pinky','thumb'))]].sum(1)>.9) for q in 'lr'};torso=np.where(bone('spine','pelvis')>.7)[0];leg=np.where(bone('thigh','calf')>.7)[0]
def deep(X,P,ix):
    f=np.cross(X[T[:,1]]-X[T[:,0]],X[T[:,2]]-X[T[:,0]]);n=np.stack([np.bincount(T.ravel(),np.repeat(f[:,j],3),len(X)) for j in range(3)],1);n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-12
    d,i=KD(X[ix]).query(P,distance_upper_bound=.08);ok=np.isfinite(d);e=np.zeros(len(P));j=ix[i[ok]];e[ok]=-((P[ok]-X[j])*n[j]).sum(1);return int((e>.012).sum()),round(float(e.max())*100,1)
for t in np.arange(a,b,1/12):
    (q,o),i=m.pose(t);X=B(q,o);s='%.2f'%t;bad=False
    for sd in 'lr':
        for nm,ix in(('body',torso),('leg',leg)):
            k,d=deep(X,X[armp[sd]],ix)
            if k: s+=' %s arm in %s %d pts %.1f cm;'%(sd,nm,k,d);bad=True
    L=np.array([m.at(l) for l in np.linspace(0,.5,40)]) if what=='net' else np.array([m.L.at(h) for h in np.linspace(m.L.pin,2.3,50)]);k,d=deep(X,L,np.r_[torso,leg])
    if k: s+=' rope in him %d %.1f;'%(k,d);bad=True
    for k,v in i['miss'].items():
        if v>.004: s+=' reach %s %.1f cm;'%(k,v*100);bad=True
    if bad: print(s)
print('done')
