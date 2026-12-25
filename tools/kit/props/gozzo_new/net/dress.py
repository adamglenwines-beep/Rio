"""His clothes through the whole movement: poses.pkl -> dressed.npz (the points of the light model, as row.npz has them)"""
from cast import *
import row,time
P=pickle.load(open(shop.S+'poses.pkl','rb'));a=[int(x) for x in sys.argv[1:3]] if len(sys.argv)>2 else (0,len(P['Q']))
if __name__=='__main__':
    reset();ps=Fig();G=rz(180);Jp=ps.J['pelvis']                      # he starts sitting with his face to the stern: worked out as if that were his own front
    poses=[({b:G.T@P['Q'][i][k] for k,b in enumerate(BN)},G.T@(Jp+P['O'][i])-Jp) for i in range(*a)];X,T,U=row.dress_seq(ps,poses,len(poses),once=True);X=X@G.T
    import sleeves;np.savez(shop.S+'undressed.npz',X=X.astype(np.float32));X,far=sleeves.mend(X,sleeves.arms_of(dict(Q=P['Q'][a[0]:a[1]],O=P['O'][a[0]:a[1]])));print('sleeve ends drawn in by',far)
    b=Bare(ps.B);col={tuple(sorted(t)):c for t,c in zip(b.T.tolist(),b.C)};C=np.array([col.get(tuple(sorted(t)),(190,200,205)) for t in T.tolist()]);
    vc=np.zeros((len(b.V),3));
    for t,c in zip(b.T,b.C): vc[t]=c
    np.savez(shop.S+'dressed.npz',X=X.astype(np.float32),T=T,U=U,C=vc[T[:,0]]);print(X.shape,len(T))
