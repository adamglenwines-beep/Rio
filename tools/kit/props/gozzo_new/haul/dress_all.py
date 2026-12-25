"""dress_all.py man|boy: the four movements of one of them with his clothes on (net/dress.py's way) -> $OUT/<kind>_<home|morn><1|-1>.npz; about 10 minutes"""
from moves import *
import row,time,sleeves,sys,os
OUT=os.environ.get('OUT','/tmp/claude-0/s/327723596098/scratchpad/p2/bake/');os.makedirs(OUT,exist_ok=True)
kind=sys.argv[1];E=OVER+2*T1
ONLY=os.environ.get('ONLY','')
for name,f,side,a,b in(('home1',home,1,None,None),('home-1',home,-1,E-.8,None),('morn1',morn,1,None,None),('morn-1',morn,-1,None,HOLD+.75))+((('astern1',lambda k,s:astern(),1,None,None),('leaves1',leaves,1,None,None),('leaves-1',leaves,-1,None,None)) if kind=='boy' else ()):
    if ONLY and name not in ONLY.split(','): continue
    A=f(kind,side);a=A.t0 if a is None else a;b=A.t1 if b is None else b;i0,i1=int(np.ceil(a*FPS-1e-6)),int(b*FPS+1e-6);t0=time.time();Q=[];O=[];H=[]
    for i in range(i0,i1+1): (q,off),o=A.pose(i/FPS);Q.append([q[n] for n in BN]);O.append(off);H.append([o['hold'][h][0] for h in 'lr'])
    # worked out as if the way he faces at first were his own front
    q0=Q[0][0];G=rz(np.degrees(np.arctan2(q0[1,0],q0[0,0])));reset();ps=Fig() if kind=='man' else Man('boy');Jp=ps.J['pelvis']
    P=[({n:G.T@Q[i][k_] for k_,n in enumerate(BN)},G.T@(Jp+O[i])-Jp) for i in range(len(Q))];X,T,U=row.dress_seq(ps,P,len(P),once=True);X=X@G.T
    try: X,far=sleeves.mend(X,sleeves.arms_of(dict(Q=np.array(Q),O=np.array(O))))
    except Exception as e: print('sleeves not mended',repr(e)[:200])
    b_=Bare(A.f.B) if kind=='man' else __import__('see').Boy(A.f.B);vc=np.zeros((len(b_.V),3))
    for t,c in zip(b_.T,b_.C): vc[t]=c
    np.savez(OUT+kind+'_'+name+'.npz',X=(X*A.k).astype(np.float32),T=T,U=U,C=vc[np.minimum(T[:,0],len(vc)-1)],i0=i0,H=np.array(H,np.float32));print(kind,name,X.shape,i0,round(time.time()-t0),'s',flush=True)
