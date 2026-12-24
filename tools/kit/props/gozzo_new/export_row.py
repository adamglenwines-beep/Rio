"""row.npz -> files for the test in the game: every moment of the rower, the oar and where it is"""
import numpy as np,pickle
OUT='/home/claude/gd/new/';D=np.load('/home/claude/g/row.npz');X,T,U,O=D['X'],D['T'],D['U'],D['oars'];NF=len(X)
G=np.array([[1,0,0],[0,0,1],[0,-1,0.]])
def anorm(V,T):
    N=np.zeros_like(V)
    for i in range(3):
        a,b,c=V[T[:,i]],V[T[:,(i+1)%3]],V[T[:,(i+2)%3]];u,v=b-a,c-a;n=np.cross(u,v);n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-12;w=np.arccos(np.clip((u*v).sum(1)/(np.linalg.norm(u,axis=1)*np.linalg.norm(v,axis=1)+1e-12),-1,1));np.add.at(N,T[:,i],n*w[:,None])
    return N/(np.linalg.norm(N,axis=1,keepdims=True)+1e-12)
Q=T[:,::-1].ravel();uv=U[:,::-1].reshape(-1,2).copy();uv[:,1]=1-uv[:,1]
with open(OUT+'row.bin','wb') as f:
    np.array([NF,len(Q)],np.int32).tofile(f);uv.astype(np.float32).tofile(f)
    for x in X: n=anorm(x.astype(float),T);(x@G.T)[Q].astype(np.float32).tofile(f);(n@G.T)[Q].astype(np.float32).tofile(f)
rows=[]
for fr in O:
    for o in fr:
        st,d=o[:3],o[3:6]/np.linalg.norm(o[3:6]);y=np.cross([0,0,1.],d);y/=np.linalg.norm(y);z=np.cross(d,y);R=np.stack([d,z,-y],1);M=G@R@G.T;rows.append(np.r_[M.T.ravel(),G@st])          # the three columns, then the place
np.array(rows,np.float32).tofile(OUT+'row_oars.bin');print(NF,'moments',len(Q)//3,'triangles')
