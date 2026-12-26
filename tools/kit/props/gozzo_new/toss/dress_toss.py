"""dress_toss.py: the toss with his clothes on (the way of haul/dress_all.py) -> $OUT/toss.npz; some minutes"""
from throw import *
import row,time,sleeves
OUT=os.environ.get('OUT','/tmp/claude-0/s/327723596098/scratchpad/t5/bake/');A=throw();n=int(M['end']*FPS+1e-6)+1;Q=[];O=[];H=[];AX=[];OP=[]
for i in range(n):
    (q,off),o=A.pose(i/FPS);Q.append([q[b] for b in BN]);O.append(off);H.append([o['hold'][h][0] for h in 'lr']);AX.append([o['hold'][h][1] for h in 'lr']);OP.append([o['hold'][h][2] for h in 'lr'])
q0=Q[0][0];G=rz(np.degrees(np.arctan2(q0[1,0],q0[0,0])));reset();ps=Fig();Jp=ps.J['pelvis'];t0=time.time()
P=[({b:G.T@Q[i][k] for k,b in enumerate(BN)},G.T@(Jp+O[i])-Jp) for i in range(n)];X,T,U=row.dress_seq(ps,P,n,once=True);X=X@G.T
try: X,far=sleeves.mend(X,sleeves.arms_of(dict(Q=np.array(Q),O=np.array(O))))
except Exception as e: print('sleeves not mended',repr(e)[:200])
np.savez(OUT+'toss.npz',X=X.astype(np.float32),T=T,U=U,H=np.array(H,np.float32),AX=np.array(AX,np.float32),OP=np.array(OP,np.float32));print(X.shape,round(time.time()-t0),'s; swiftest',np.linalg.norm(np.diff(X,axis=0),axis=2).max(1).round(2).max())
