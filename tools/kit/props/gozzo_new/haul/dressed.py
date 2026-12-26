"""dressed.py kind_name t0 t1 n cam [name]: pictures of one of them with his clothes on (bake/*.npz), and the swiftest points"""
import sys
from see import *
z=np.load('/tmp/claude-0/s/327723596098/scratchpad/p2/bake/'+sys.argv[1]+'.npz');X,T,C,i0=z['X'].astype(float),z['T'],z['C'],int(z['i0']);d=np.linalg.norm(np.diff(X,axis=0),axis=2);m=d.max(1);o=np.argsort(-m)[:12];print('swiftest point, m a frame:',[(round(float(m[i]),2),round((i0+i)/FPS,2)) for i in sorted(o)])
a,b,n=float(sys.argv[2]),float(sys.argv[3]),int(sys.argv[4]);S=film.Scene(sys.argv[5],(215,205,190));V0,bT,bC=film.boat();fr=[]
for t in np.linspace(a,b,n):
    i=int(np.clip(round(t*FPS)-i0,0,len(X)-1));s=boat_at(sys.argv[1].split('_')[1][:4],t);S.start()
    if 'boat' in sys.argv: S.tris(V0 if s is None else np.stack([V0[:,0],CA*V0[:,1]+SA*(V0[:,2]+KEEL)-s*CA,-SA*V0[:,1]+CA*(V0[:,2]+KEEL)+ground(0)+s*SA],1),bT,bC)
    S.tris(X[i],T,C);S.text('%.2f'%t);fr.append(S.I.copy())
film.sheet('/tmp/claude-0/s/327723596098/scratchpad/p2/out/dressed.jpg',fr,8,.5)
