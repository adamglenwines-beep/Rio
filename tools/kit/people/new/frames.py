import sys,pickle;from xp import *;from scene import bump1
import mats
from scipy.ndimage import gaussian_filter1d as g1
kind=sys.argv[1];NF=16;D=pickle.load(open(kind+'_low.pkl','rb'));L,I=D['L'],D['I'];reset()
import body as bd;B=getattr(bd,kind)()
off=np.cumsum([0]+[len(g['V']) for g in L]);V=np.concatenate([g['V'] for g in L]);W=np.concatenate([g['W'] for g in L]);W/=W.sum(1,keepdims=True)
T=[];TU=[];TP=[];grp=np.concatenate([np.full(len(g['V']),i) for i,g in enumerate(L)])
for gi,(g,o) in enumerate(zip(L,off)):
    k=0
    for f in g['F']:
        # the same diagonal as the baker's: the shorter one
        n=len(f);ts=[(0,i,i+1) for i in range(1,n-1)]
        if n==4 and np.linalg.norm(g['V'][f[1]]-g['V'][f[3]])<np.linalg.norm(g['V'][f[0]]-g['V'][f[2]]): ts=[(0,1,3),(1,2,3)]
        for t in ts: T.append([f[i]+o for i in t]);TU.append([g['uv'][k+i] for i in t]);TP.append(g['part'])
        k+=n
T=np.array(T);TU=np.array(TU);TP=np.array(TP)
def anorm(V,T):
    N=np.zeros_like(V)
    for i in range(3):
        a,b,c=V[T[:,i]],V[T[:,(i+1)%3]],V[T[:,(i+2)%3]];u,v=b-a,c-a;n=np.cross(u,v);n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-12
        w=np.arccos(np.clip((u*v).sum(1)/(np.linalg.norm(u,axis=1)*np.linalg.norm(v,axis=1)+1e-12),-1,1));np.add.at(N,T[:,i],n*w[:,None])
    return N/(np.linalg.norm(N,axis=1,keepdims=True)+1e-12)
def fix(Q):
    """elbows in a little: the library's walk is a broad man's"""
    for s in 'lr':                            # hands easy, not fists
        for b in BN:
            if b.endswith('_'+s) and any(k in b for k in('index','middle','ring','pinky')): U,_,Vt=np.linalg.svd(Q[b]*.52+Q['hand_'+s]*.48);Q[b]=U@Vt
    for s,sg in(('l',1),('r',-1)):
        R=axr([0,1,0],sg*np.radians(7 if kind=='man' else 2))
        for b in BN:
            if b.endswith('_'+s) and any(k in b for k in('upperarm','lowerarm','hand','index','middle','ring','pinky','thumb')): Q[b]=R@Q[b]
def fixidle(Q):
    fix(Q)
    for s,sg in(('l',1),('r',-1)):            # stands with the feet nearer together
        R=axr([0,1,0],sg*np.radians(5))
        for k in('thigh','calf'): Q[f'{k}_{s}']=R@Q[f'{k}_{s}']
nw=len(AN['walk_R'])
walk=[B.pose('walk',f*nw/NF,fix) for f in range(NF)];idle=B.pose('idle',0,fixidle)
poses=walk+[idle]
def ground(P,X): return X[:,2].min()
X=[B.skin(P,V,W) for P in poses]
low=min(x[:,2].min() for x in X[:NF]);print('lowest over the walk',[round(x[:,2].min(),3) for x in X])
dz=[-low]*NF+[-X[NF][:,2].min()]
if kind=='woman':
    Pk=pickle.load(open('woman.pkl','rb'));sk=Pk['_skirt'];nu,nv=sk['nu'],sk['nv']
    Vb,Fb=compact(B.V,[F[i] for i in bodyfaces]);Vd,Fd=subdiv(Vb,Fb,2);Wd=weights(B,Vd)
    from parts import collider,normals as nrm
    Cd,_=collider(Vd,Fd,Wd);m=(Cd[:,2]<I['WAIST']+.06)&(Wd[:,[i for i,b in enumerate(BN) if any(k in b for k in('arm','hand','index','middle','ring','pinky','thumb'))]].sum(1)<.3)
    def col(P): C=B.skin(P,Cd,Wd);return C[m],normals(C,Fd)[m]
    wp=np.zeros((nu*nv,len(BN)));wp[:]=weights(B,sk['V'])
    def run(seq,n0,keep,X0):
        c=Cloth(X0,sk['F'],sk['R'],sk['pin'],bend=5e-7,selfd=.007,thick=.010,fric=.12,damp=2.2);out=[];Cp=None
        for i,P in enumerate(seq):
            C,N=col(P);T_=B.skin(P,sk['V'],wp)
            if Cp is None: Cp=C;c.T=f32(T_)
            c.step(Cp,C,N,T_,sub=40);Cp=C
            if i>=len(seq)-keep: out.append(c.X.astype(float).copy())
        return out
    rest=[np.eye(3)]
    def lerp(Pa,u,which,f):                     # from the standing bind pose into the movement
        def fx(Q):
            (fix if which=='walk' else fixidle)(Q)
            for b in Q: U,_,Vt=np.linalg.svd(Q[b]*u+np.eye(3)*(1-u));Q[b]=U@Vt
        return B.pose(which,f,fx)
    t=time.time()
    seq=[lerp(None,min(1,i/24),'walk',i) for i in range(24)]+[B.pose('walk',f,fix) for k in range(3) for f in range(24 if k==0 else 0,nw)]
    st=len(seq);out=run(seq,0,nw+6,Pk['skirt']['V'].copy());cyc=out[-nw:];pre=out[:-nw]
    # close the loop: fade the last moments into what came just before the first
    for i in range(6): u=bump1(i+1,0,7);cyc[nw-6+i]=cyc[nw-6+i]*(1-u)+pre[i]*u
    print('loop gap',np.abs(cyc[-1]-cyc[0]).max(),'sim %.0fs'%(time.time()-t))
    sf=[cyc[int(round(f*nw/NF))%nw] for f in range(NF)]
    so=run([lerp(None,min(1,i/24),'idle',0) for i in range(80)],0,1,Pk['skirt']['V'].copy())[0];sf.append(so)
    src=open('woman_build.py').read();a=src.index('def apron_from');b=src.index('va,fa,ata=');exec(src[a:b])
    for i,Y in enumerate(sf):
        for g,o in zip(L,off):
            if g['bind']:
                w,idx=g['bind']
                if w=='skirt': sl=Y[idx];X[i][o:o+len(sl)]=sl
                else:
                    v_=sl[idx];n_=normals(v_,g['F']);n_=n_ if n_[:,1].sum()<0 else -n_;X[i][o:o+len(v_)]=v_+n_*.010
    for i,Y in enumerate(sf): np.save(f'/tmp/sk{i}.npy',Y)
X=[x+[0,0,d] for x,d in zip(X,dz)]
Ns=[anorm(x,T) for x in X]
foot=np.array([P[2]['foot_l'][1] for P in walk]);stride=2*np.ptp(foot);print('stride',stride)
# --- the far version: fewer triangles on the same sheet
far=[]
def fardeci(n):
    o=mk('d',V,T);l=o.data.uv_layers.new(name='UV');l.data.foreach_set('uv',TU.astype(np.float32).ravel());o.data.polygons.foreach_set('material_index',TP);[o.data.materials.append(bpy.data.materials.new(str(i))) for i in range(6)];o.data.polygons.foreach_set('material_index',TP)
    g=o.vertex_groups.new(name='k');nm=np.array([L[i]['name'] for i in grp]);kw=np.where(np.isin(nm,['head','skirt','apron','cap','brim','scarf']),.55,np.where(np.char.startswith(nm,'eye')|(nm=='hands'),0.05,.25))
    [g.add([i],float(k),'REPLACE') for i,k in enumerate(kw)]
    m=o.modifiers.new('d','DECIMATE');m.ratio=n/len(T);m.use_collapse_triangulate=True;m.vertex_group='k';m.invert_vertex_group=True;m.vertex_group_factor=1
    me=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data;v,f=get(o,True);uv=np.empty(len(me.loops)*2,np.float32);me.uv_layers[0].data.foreach_get('uv',uv);uv=uv.reshape(-1,2);mi=np.empty(len(me.polygons),np.int32);me.polygons.foreach_get('material_index',mi)
    from scipy.spatial import cKDTree
    idx=cKDTree(V).query(v)[1];f=np.array(f);k=[len(set(idx[q]))==3 for q in f];return idx[f][k],uv.reshape(-1,3,2)[k],mi[k]
FT_,FU,FP=fardeci(1100);print('near',len(T),'far',len(FT_))
np.savez(kind+'_frames.npz',X=np.array(X),N=np.array(Ns),T=T,TU=TU,TP=TP,FT=FT_,FU=FU,FP=FP,FN=np.array([anorm(x,FT_) for x in X]),stride=stride)
