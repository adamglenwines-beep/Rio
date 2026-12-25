"""As check.py, on the full movement before moments are chosen: how far each closed hand is from the line or net; where the net is inside him."""
from cast import *
from scipy.spatial import cKDTree as KD
S=shop.S;NX=np.load(S+'net.npz')['X'].astype(float);D=np.load(S+'dressed.npz');X=D['X'].astype(float);T=D['T'];H=pickle.load(open(S+'poses.pkl','rb'))['H'];N=2240
g=pickle.load(open(S+'w/man_low.pkl','rb'));order=sorted(g['L'],key=lambda q:q['name'] in('shirt','neck'));NM=np.concatenate([np.full(len(q['V']),q['name']) for q in order])
bad={'l':[],'r':[]};ins=[]
for f in range(int(4.2*24),int(31.9*24)):
    L=NX[f][N:];ln=np.concatenate([L[:-1]*(1-k)+L[1:]*k for k in(0,.25,.5,.75)]);kd=KD(np.concatenate([NX[f][:N],ln]))
    for q in 'lr':
        if H[f][q][2]<.05:
            d=kd.query(H[f][q][0])[0]
            if d>.02: bad[q].append((round(f/24,2),round(d*100,1)))
    if f%4==0:
        x=X[f];n=np.zeros_like(x);fn=np.cross(x[T[:,1]]-x[T[:,0]],x[T[:,2]]-x[T[:,0]]);[np.add.at(n,T[:,k],fn) for k in range(3)];n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-12
        d,i=KD(x).query(NX[f][:N],distance_upper_bound=.05);ok=np.isfinite(d);dep=np.zeros(N);dep[ok]=-((NX[f][:N][ok]-x[i[ok]])*n[i[ok]]).sum(1);h=np.stack([H[f]['l'][0],H[f]['r'][0]]);far=np.linalg.norm(NX[f][:N,None]-h,axis=2).min(1)>.13;m=(dep>.006)&far
        if m.sum()>4: u,c=np.unique(NM[i[m]],return_counts=True);ins.append((round(f/24,2),int(m.sum()),round(dep[m].max()*100,1),dict(zip(u.tolist(),c.tolist()))))
print('hands',bad);print(*ins,sep='\n')
