"""under.py: what lies under the shirt keeps under it"""
import numpy as np
from scipy.spatial import cKDTree
def near(t,V,N,x,k=4):
    d,i=t.query(x,k=k);w=1/(d*d+1e-6);w/=w.sum(1,keepdims=True);n=(N[i]*w[...,None]).sum(1);n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9;return ((x-(V[i]*w[...,None]).sum(1))*n).sum(1),n,i[:,0],d[:,0]
def norm(X,T):
    c=np.cross(X[T[:,1]]-X[T[:,0]],X[T[:,2]]-X[T[:,0]]);n=np.zeros_like(X)
    for k in range(3): np.add.at(n,T[:,k],c)
    return n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-12)
def tuck(S,T,up,X,cover,deep=.010,name='trousers'):
    """what lies under the shirt is drawn in a little: it is never seen (his bare hips are not drawn at all), and nothing pokes through. S: the shirt at every moment, T its triangles, up = how far each of its
    points is from its lower end, X: the trousers, cover = those of their points that may lie under it"""
    X=X.copy();B=np.array([(a/3,b/3,(3-a-b)/3) for a in range(4) for b in range(4-a)]);upT=(up[T]@B.T).ravel();worst=0;c=np.nonzero(cover)[0]
    for f in range(len(S)):
        P=np.einsum('tkc,bk->tbc',S[f][T],B).reshape(-1,3);sn=norm(S[f],T);Q=np.einsum('tkc,bk->tbc',sn[T],B).reshape(-1,3);Q/=np.linalg.norm(Q,axis=1,keepdims=True)+1e-9
        d,nn,i,far=near(cKDTree(P),P,Q,X[f,c]);u=np.clip((upT[i]+.004)/.018,0,1);m=np.clip(d+deep,0,.05)*(far<.06)*u;X[f,c]-=nn*m[:,None];worst=max(worst,m.max())
    print('%s under the shirt: drawn in by %.0f mm at most'%(name,worst*1e3));return X
