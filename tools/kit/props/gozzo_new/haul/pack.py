"""pack.py: the dressed movements ($OUT/<kind>_<home|morn><1|-1>.npz) -> $OUT/haul_man.bin, haul_boy.bin for godot/tools/bake_haul.gd.
Every clip is cut to its own place: its origin is the boat's middle on the ground at the moment the clip begins (the boat's space of the game: bow at +Z, y up,
0 high = the sloping ground under the boat's middle in the workshop). Clips: in (climb out, take hold; ends in the loop's first moment), loop (one heave), endR / endL (the fish, on the +x / -x side),
dawnR / dawnL (to the bow quarter, take hold), push (one heave to the sea), out (turn, climb in, sit)."""
from moves import *
import pickle,shop,sys
from scipy.interpolate import CubicSpline
from scipy.ndimage import gaussian_filter1d as g1
OUT=os.environ.get('OUT','/tmp/claude-0/s/327723596098/scratchpad/p2/bake/');PER=float(os.environ.get('PER','12'))          # moments kept a second
G=np.array([[1,0,0],[0,0,1],[0,-1,0.]]);sm=lambda u:np.clip(u,0,1)**2*(3-2*np.clip(u,0,1));E=OVER+2*T1;M=HOLD+2*T1
def snorm(V,T):
    n=np.zeros_like(V);a,b,c=V[T[:,0]],V[T[:,1]],V[T[:,2]];q=np.cross(b-a,c-a)
    for i in range(3): np.add.at(n,T[:,i],q)
    return n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-12)
for kind in(sys.argv[1:] or ['man','boy']):
    D={}
    for n in('home1','home-1','morn1','morn-1')+(('astern1','leaves1','leaves-1') if kind=='boy' else ()):
        z=np.load(f'{OUT}{kind}_{n}.npz');X=g1(z['X'].astype(float),.7,axis=0,mode='nearest');t=(z['i0']+np.arange(len(X)))/FPS;D[n]=(CubicSpline(t,X,axis=0),CubicSpline(t,z['H'].astype(float),axis=0),t[0],t[-1])
    T=z['T'];U=z['U'].astype(float);C={};HANDS={};step=np.array([0,-L*CA,L*SA])
    def cut(name,src,a,b,n0):
        """n0: how many heaves inland (minus: to the sea) the boat had gone at a"""
        S=D[src];a,b=max(a,S[2]),min(b,S[3]);n=max(2,int(round((b-a)*PER))+1);t=np.linspace(a,b,n);o=step*n0+np.array([0,0,ground(0)]);C[name]=dict(t=t-a,X=S[0](t)-o,from_=a);HANDS[name]=S[1](t)-o
    cut('in','home1',-9,OVER,0);cut('loop','home1',OVER+T1,E,1);cut('endR','home1',E,99,2);cut('endL','home-1',E,99,2)
    cut('dawnR','morn1',0,HOLD,0);cut('dawnL','morn-1',0,HOLD,0);cut('push','morn1',HOLD+T1,M,-1);cut('out','morn1',M,99,-2)
    if kind=='boy': cut('astern','astern1',T1,3*T1,1);cut('leavesR','leaves1',T1,99,1);cut('leavesL','leaves-1',T1,99,1)                # from the bow quarter to the stern quarter; pushing there is 'loop' again, 2 x QY further back along the slope
    w_=np.load(f'{OUT}{kind}_walk.npz')                                                                # how they walk off with the fish (stroll.py): one second = one round of the walk
    for n in [q for q in w_.files if q+'_h' in w_.files]: C[n]=dict(t=np.linspace(0,1,len(w_[n])),X=w_[n].astype(float),from_=0.);HANDS[n]=w_[n+'_h'].astype(float)
    def to(A,t,goal,back,w=.35):
        d=goal-(A[-1] if back else A[0]);k=sm(1-(t[-1]-t if back else t)/w);A+=k[:,None,None]*d;return np.linalg.norm(d,axis=1).max()
    rep={}
    for lp,ins,outs,way in(('loop',('in',),('endR','endL'),1),('push',('dawnR','dawnL'),('out',),-1)):
        c=C[lp];first=c['X'][0].copy();rep[lp]=to(c['X'],c['t'],first+step*way,True)
        for n in ins: rep[n]=to(C[n]['X'],C[n]['t'],first,True)
        for n in outs: rep[n]=to(C[n]['X'],C[n]['t'],first,False)
    if kind=='boy': a=C['astern'];first=C['loop']['X'][0]-0.;rep['astern a']=to(a['X'],a['t'],first,False);rep['astern b']=to(a['X'],a['t'],first+step*2+(v:=np.array([0,-2*QY*CA,2*QY*SA])),True);rep['leavesR'],rep['leavesL']=(to(C[n]['X'],C[n]['t'],first+v,False) for n in('leavesR','leavesL'))
    print(kind,'joins, metres before they were closed',{k:round(float(v),3) for k,v in rep.items()})
    blob=[];head={};size=0
    def add(a,t):
        global size
        b=np.ascontiguousarray(a,t).tobytes();blob.append(b);size+=len(b);return [size-len(b),len(b)]
    names=pickle.load(open(shop.S+f'w/{kind}_low.pkl','rb'));order=sorted(names['L'],key=lambda g:g['name'] in('shirt','neck'));TAG=np.concatenate([np.full(len(g['V']),g['part']) for g in order]);XM=np.concatenate([C[n]['X'] for n in C]);assert len(TAG)==XM.shape[1],(len(TAG),XM.shape)
    m,n,_=XM.shape;W=2048;h=-(-m*n//W);B=np.zeros((h*W,4),np.float32);B[:m*n,:3]=(XM@G.T).reshape(-1,3);head['man']=dict(w=W,h=h,n=n,data=add(B.astype(np.float16),'<f2'))
    nn=np.array([snorm(x,T) for x in XM])@G.T;B=np.zeros((h*W,4),np.uint8);B[:m*n,:3]=np.round(nn.reshape(-1,3)*127+128).clip(0,255);head['man_n']=dict(w=W,h=h,n=n,data=add(B,'u1'))
    key_=np.c_[T.reshape(-1),np.round(U.reshape(-1,2)*16384)].astype(np.int64);_,first,inv=np.unique(key_,axis=0,return_index=True,return_inverse=True);c=T.reshape(-1)[first];uv=U.reshape(-1,2)[first].copy();uv[:,1]=1-uv[:,1];ref=len(C['in']['t'])//2
    head['man_mesh']=dict(index=add(inv.reshape(-1,3)[:,::-1].ravel(),'<i4'),uv=add(uv,'<f4'),pt=add(np.c_[TAG[c],c],'<f4'),v=add((XM[ref]@G.T)[c],'<f4'),n=add((nn[ref])[c],'<f4'))
    r=0;head['clips']={}
    for n_ in C:                                                # where = the middle of him over the clip, for the ground under him; hands = both fists at every moment
        x=C[n_]['X'];k=len(x);head['clips'][n_]=dict(row=r,count=k,seconds=float(C[n_]['t'][-1]),starts=float(C[n_]['from_']),where=np.round(np.c_[x[:,:,0].mean(1),-x[:,:,1].mean(1)],3).ravel().tolist(),low=np.round(x[:,:,2].min(1),3).tolist(),hands=np.round(HANDS[n_]@G.T,3).ravel().tolist());r+=k
    head.update(stride=float(w_['stride']),slope=float(TA),over=OVER,hold=HOLD,heave=T1,ring=np.round(G@np.array(RING),3).tolist());j=json.dumps(head).encode();open(f'{OUT}haul_{kind}.bin','wb').write(np.array([len(j)],'<i4').tobytes()+j+b''.join(blob));print(kind,m,'moments',n,'points, %.1f MB'%(size/1e6))
