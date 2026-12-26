"""pack_toss.py: $OUT/toss.npz -> $OUT/toss.bin for godot/tools/bake_toss.gd (as haul/pack.py, one clip). The game's space: bow at +Z, y up."""
from throw import *
import pickle,shop,json
from scipy.interpolate import CubicSpline
from scipy.ndimage import gaussian_filter1d as g1
OUT=os.environ.get('OUT','/tmp/claude-0/s/327723596098/scratchpad/t5/bake/');PER=float(os.environ.get('PER','12'));G=np.array([[1,0,0],[0,0,1],[0,-1,0.]])
def snorm(V,T):
    n=np.zeros_like(V);a,b,c=V[T[:,0]],V[T[:,1]],V[T[:,2]];q=np.cross(b-a,c-a)
    for i in range(3): np.add.at(n,T[:,i],q)
    return n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-12)
z=np.load(OUT+'toss.npz');T=z['T'];U=z['U'].astype(float);t=np.arange(len(z['X']))/FPS;k=int(round(M['end']*PER))+1;tt=np.linspace(0,t[-1],k);X=CubicSpline(t,g1(z['X'].astype(float),.7,axis=0,mode='nearest'),axis=0)(tt)@G.T
hands,axes,opens=(CubicSpline(t,z[n].astype(float),axis=0)(tt) for n in('H','AX','OP'));blob=[];size=0;head={}
def add(a,ty):
    global size
    b=np.ascontiguousarray(a,ty).tobytes();blob.append(b);size+=len(b);return [size-len(b),len(b)]
L=pickle.load(open(shop.S+'w/man_low.pkl','rb'))['L'];order=sorted(L,key=lambda g:g['name'] in('shirt','neck'));TAG=np.concatenate([np.full(len(g['V']),g['part']) for g in order]);assert len(TAG)==X.shape[1]
m,n,_=X.shape;W=2048;h=-(-m*n//W);B=np.zeros((h*W,4),np.float32);B[:m*n,:3]=X.reshape(-1,3);head['man']=dict(w=W,h=h,n=n,data=add(B.astype(np.float16),'<f2'))
Tm=T;nn=np.array([snorm(x@G,Tm) for x in X])@G.T;B=np.zeros((h*W,4),np.uint8);B[:m*n,:3]=np.round(nn.reshape(-1,3)*127+128).clip(0,255);head['man_n']=dict(w=W,h=h,n=n,data=add(B,'u1'))
key=np.c_[T.reshape(-1),np.round(U.reshape(-1,2)*16384)].astype(np.int64);_,first,inv=np.unique(key,axis=0,return_index=True,return_inverse=True);c=T.reshape(-1)[first];uv=U.reshape(-1,2)[first].copy();uv[:,1]=1-uv[:,1];r=m//2
head['man_mesh']=dict(index=add(inv.reshape(-1,3)[:,::-1].ravel(),'<i4'),uv=add(uv,'<f4'),pt=add(np.c_[TAG[c],c],'<f4'),v=add(X[r][c],'<f4'),n=add(nn[r][c],'<f4'))
g=lambda a:np.round(np.asarray(a,float)@G.T,4).ravel().tolist()
head.update(count=k,seconds=float(tt[-1]),hands=g(hands),axes=g(axes),opens=np.round(opens,3).ravel().tolist(),middle=np.round(X[:,:,[0,2]].mean(1),3).ravel().tolist(),marks=M,coil=g(COIL),post=g(POST),lead=g(LEAD),floor=FL)
j=json.dumps(head).encode();open(OUT+'toss.bin','wb').write(np.array([len(j)],'<i4').tobytes()+j+b''.join(blob));print(m,'moments',n,'points %.1f MB'%(size/1e6))
