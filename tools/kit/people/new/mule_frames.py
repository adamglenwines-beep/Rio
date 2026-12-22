"""The mule's bones, his four-beat walk, and the moments the game draws."""
import pickle;from gar import *;from scipy.optimize import least_squares
NF=16;D=pickle.load(open('mule_low.pkl','rb'));L=D['L'];reset();rad=np.radians
off=np.cumsum([0]+[len(g['V']) for g in L]);V=np.concatenate([g['V'] for g in L])
T=[];TU=[];TP=[];grp=np.concatenate([np.full(len(g['V']),i) for i,g in enumerate(L)]);nm=np.array([L[i]['name'] for i in grp])
for g,o in zip(L,off):
    k=0
    for f in g['F']:
        n=len(f);ts=[(0,i,i+1) for i in range(1,n-1)]
        if n==4 and np.linalg.norm(g['V'][f[1]]-g['V'][f[3]])<np.linalg.norm(g['V'][f[0]]-g['V'][f[2]]): ts=[(0,1,3),(1,2,3)]
        for t in ts:
            if len({f[i] for i in t})==3: T.append([f[i]+o for i in t]);TU.append([g['uv'][k+i] for i in t]);TP.append(g['part'])
        k+=n
T=np.array(T);TU=np.array(TU);TP=np.array(TP)
src=open('frames.py').read();a=src.index('def anorm');exec(src[a:src.index('def fix(Q)')])
# --- bones: name -> (parent, joint, end, thickness)
B={'body':(None,(0,.10,1.0),None,0)}
B.update(neck1=('body',(0,-.43,1.05),(0,-.64,1.20),.12),neck2=('neck1',(0,-.64,1.20),(0,-.86,1.32),.09),head=('neck2',(0,-.865,1.34),(0,-1.13,.95),.08))
tl=np.load('mule_tail.npz')['c'];
for i,(p,q) in enumerate(((0,10),(10,22),(22,36),(36,59))): B['tail%d'%i]=('body' if i==0 else 'tail%d'%(i-1),tuple(tl[p]),tuple(tl[q]),.03)
FR=[(.13,-.36,1.19),(.12,-.50,.93),(.127,-.378,.775),(.122,-.420,.392),(.122,-.412,.135),(.122,-.450,.045)];HI=[(.11,.44,1.06),(.14,.285,.745),(.126,.588,.50),(.126,.553,.14),(.126,.512,.045)]
FN=['scap','hum','rad','can','pas','hoof'];HN=['fem','tib','met','hpas','hhoof'];FT_=[.07,.075,.06,.03,.028,.03];HT=[.12,.07,.032,.028,.03]
for s,k in((1,'l'),(-1,'r')):
    for N_,J,th in((FN,FR,FT_),(HN,HI,HT)):
        for i,n in enumerate(N_):
            e=J[i+1] if i+1<len(J) else (J[i][0],J[i][1]-.03,.01);m=lambda q:(q[0]*s,q[1],q[2]);B[n+k]=('body' if i==0 else N_[i-1]+k,m(J[i]),m(e),th[i])
BN=list(B);BI={b:i for i,b in enumerate(BN)};J={b:np.array(B[b][1],float) for b in BN}
# --- how much each bone moves each place
def segd(P,a,b): a,b=np.array(a),np.array(b);d=b-a;t=np.clip((P-a)@d/(d@d),0,1);return np.linalg.norm(P-a-t[:,None]*d,axis=1)
def weigh(P):
    W=np.zeros((len(P),len(BN)));W[:,0]=1/(np.maximum(np.minimum(segd(P,(0,-.40,.98),(0,.50,1.0))-.20,.5),0)+.022)**3
    for b in BN[1:]:
        if b.startswith('tail'): continue
        p,a,e,r=B[b];d=np.maximum(segd(P,a,e)-r,0)+.022
        if b[-1] in 'lr' and b not in('neck1',): 
            sg=1 if b[-1]=='l' else -1;d=np.where(P[:,0]*sg<.0,d+.5*np.minimum(np.abs(P[:,0])+.02,.3)+.05,d)
        W[:,BI[b]]=1/d**3
    # down the leg the joints share by height
    for k,sg in(('l',1),('r',-1)):
        for N_,J_,zt,yk in((FN,FR,.70,P[:,1]<0),(HN,HI,.62,P[:,1]>0)):
            m=(P[:,2]<zt+.06)&yk&(P[:,0]*sg>0)&(segd(P,J_[-4],J_[-1])*0+np.min([segd(P,np.array(J_[i])*[sg,1,1],np.array(J_[i+1])*[sg,1,1]) for i in range(len(J_)-1)],axis=0)<.13)
            w=np.zeros((len(P),len(BN)));z=P[:,2];js=[q[2] for q in J_];n=len(N_);acc=np.ones(len(P));bw={2:.055,3:.034,4:.024,5:.014} if N_ is FN else {1:.07,2:.045,3:.026,4:.014}
            for i in range(n-1,-1,-1):
                if i in bw: u=np.clip((js[i]+bw[i]-z)/(2*bw[i]),0,1);u=u*u*(3-2*u);w[:,BI[N_[i]+k]]+=acc*u;acc=acc*(1-u)
                else: w[:,BI[N_[i]+k]]+=acc;break
            b_=np.clip((zt+.06-z)/.12,0,1)*m;W/=W.sum(1,keepdims=True);W=W*(1-b_)[:,None]+w*b_[:,None]
    return W/W.sum(1,keepdims=True)
H=np.load('mule_body.npz');hv,hf=H['V'],H['F'].tolist();Wh=weigh(hv);A=adj(len(hv),hf);Wh=smooth(Wh,hf,45,.5,A=A);Wh=np.clip(Wh,0,None);Wh/=Wh.sum(1,keepdims=True)
from scipy.spatial import cKDTree
near=cKDTree(hv).query(V)[1];W=Wh[near].copy();one=lambda b:np.eye(len(BN))[BI[b]]
for i in range(4): W[nm=='hoof%d'%i]=one(['hoofl','hoofr','hhoofl','hhoofr'][i])
for q in('eyel','eyer','earl','earr'): W[nm==q]=one('head')
for q in('cloth','bagl','bagr','roll','over0','over1'): W[nm==q]=one('body')
m=nm=='rope';u=np.clip((V[m][:,1]+1.05)/.62,0,1);u=u*u*(3-2*u);W[m]=(1-u)[:,None]*one('head')+u[:,None]*one('body')
m=nm=='tail';l=cKDTree(tl).query(V[m])[1]/59.;w=np.zeros((m.sum(),len(BN)));c=np.array([5,16,29,48])/59.
for i in range(4): w[:,BI['tail%d'%i]]=np.interp(l,c,np.eye(4)[i])
W[m]=w
# --- posing
Rx=lambda a:np.array([[1,0,0],[0,np.cos(a),-np.sin(a)],[0,np.sin(a),np.cos(a)]])
def pose(rot,bpos):
    """rot: bone -> world rotation matrix; bpos: body offset"""
    R=np.zeros((len(BN),3,3));t=np.zeros((len(BN),3));P={}
    for b in BN:
        p=B[b][0];r=rot.get(b);r=rot[p] if r is None else r;rot[b]=r
        P[b]=J[b]+bpos if p is None else P[p]+rot[p]@(J[b]-J[p]);R[BI[b]]=r;t[BI[b]]=P[b]-r@J[b]
    return R,t,P
def skin(R,t,V,W): return np.einsum('vb,vbi->vi',W,np.einsum('bij,vj->vbi',R,V)+t)
ST=.62;STRIDE=1.22;A_=STRIDE*ST/2
def bump(s,c,w): return np.exp(-((s-c)/w)**2)
def leg(chain,p,front,top,bodyR,still=False,x0=None):
    """chain: joints in rest (y,z) ; returns world pitch of each bone"""
    J2=np.array([q[1:] for q in chain]);yc=(-.462 if front else .480);n=len(chain)
    if still: return np.zeros(n)
    if p<ST: u=p/ST;y=yc-A_+2*A_*u;lift=0;s=None;hp=rad(np.interp(u,[0,.80,.9,1],[-0,0,10,36]));hp-=rad(4)*bump(u,0,.05)
    else:
        s=(p-ST)/(1-ST);v=2*A_/ST*(1-ST);h0=2*s**3-3*s**2+1;h1=s**3-2*s**2+s;h2=-2*s**3+3*s**2;h3=s**3-s**2;y=h0*(yc+A_)+h1*v*.6+h2*(yc-A_)+h3*v*.9
        lift=(.085 if front else .070)*np.sin(np.pi*np.clip(s,0,1)**.80)**1.3;hp=rad(PC_([0,.22,.55,.82,1],[36,78 if front else 66,42,4,-4])(s))
    q=(y-yc)/A_;f=0 if s is None else np.sin(np.pi*s**.85)**1.4
    ch,sh=np.cos(hp),np.sin(max(hp,0));tz=.045*ch+.058*sh+lift;ty=y-.058*(1-ch)*1.0+(.045*sh)*0
    if front: tgt=np.array([rad(9)*q-rad(5)*f,rad(3)*q+rad(12)*f*0-rad(2)*f,rad(17)*q-rad(20)*f,rad(19)*q+rad(38)*f,rad(19)*q-rad(8)*(s is None)*np.sin(np.pi*min(p/ST,1))+rad(60)*f,hp]);wt=[1.2,1.,.5,.5,.35,3]
    else: tgt=np.array([rad(17)*q-rad(16)*f,rad(18)*q+rad(16)*f,rad(20)*q-rad(14)*f,rad(20)*q-rad(8)*(s is None)*np.sin(np.pi*min(p/ST,1))+rad(38)*f,hp]);wt=[.8,.7,.6,.35,3]
    d=J2[1:]-J2[:-1]
    def end(a):
        P=np.array(top,float)
        for i in range(n-1): c,s_=np.cos(a[i]),np.sin(a[i]);P=P+[c*d[i][0]-s_*d[i][1],s_*d[i][0]+c*d[i][1]]
        return P
    def res(a):
        r=list((end(a)-[ty,tz])*60)+[w*(x-t) for w,x,t in zip(wt,a,tgt)]
        if front: r.append(8*max(0,-(a[3]-a[2])-rad(3)))           # a knee does not bend backwards
        else: r.append(5*max(0,(a[2]-a[1])-rad(12)))
        return r
    o=least_squares(res,tgt,method='trf');return o.x
from scipy.interpolate import PchipInterpolator as PC_
FALL={'hl':0.,'fl':.25,'hr':.5,'fr':.75}
def moment(t,still=False):
    w=2*np.pi*t;bob=0 if still else -.012+.007*np.cos(2*w+.6);roll=0 if still else rad(1.3)*np.sin(w+.4);pit=0 if still else rad(.7)*np.sin(2*w)
    Ry=axr([0,1,0],roll);Rb=Rx(pit)@Ry;rot={'body':Rb};nod=0 if still else np.cos(2*w-1.2)
    rot['neck1']=Rx(rad(7 if not still else 5)+rad(2.3)*nod+pit)@axr([0,1,0],roll*.5);rot['neck2']=Rx(rad(9 if not still else 4)+rad(3.0)*nod);rot['head']=Rx(rad(2)+rad(1.2)*nod)@axr([0,0,1],0 if still else rad(1.5)*np.sin(w))
    for i in range(4): rot['tail%d'%i]=axr([0,1,0],0 if still else rad(3+3.5*i)*np.sin(w-.5*i))@Rx(0 if still else rad(2+1.5*i)*np.sin(2*w-.6*i))
    bp=np.array([0,0,bob]);
    for k in 'lr':
        for N_,ch,fr in((FN,FR,True),(HN,HI,False)):
            sg=1 if k=='l' else -1;top=(bp+J['body']+Rb@(np.array(ch[0])*[sg,1,1]-J['body']))[1:]
            a=leg(ch,(t-FALL[('f' if fr else 'h')+k])%1,fr,top,Rb,still)
            for i,n in enumerate(N_): rot[n+k]=Rx(a[i])@axr([0,1,0],roll*max(0,1-i*.5))
    return pose(rot,bp)
if __name__=='__main__':
    X=[skin(*moment(f/NF)[:2],V,W) for f in range(NF)]+[skin(*moment(0,True)[:2],V,W)]
    print('lowest',[round(float(x[:,2].min()),3) for x in X])
    for i,x in enumerate(X): 
        if i<NF: x[:,2]-=min(0,x[:,2].min())*.7
        else: x[:,2]-=x[:,2].min()
    Ns=[anorm(x,T) for x in X]
    def fardeci(n):
        o=mk('d',V,T);l=o.data.uv_layers.new(name='UV');l.data.foreach_set('uv',TU.astype(np.float32).ravel());[o.data.materials.append(bpy.data.materials.new(str(i))) for i in range(6)];o.data.polygons.foreach_set('material_index',TP)
        g=o.vertex_groups.new(name='k');kw=np.where(np.isin(nm,['earl','earr']),.85,np.where(np.isin(nm,['mane','over0','over1']),.6,np.where(np.char.startswith(nm,'hoof')|(nm=='rope')|np.char.startswith(nm,'eye'),.12,.3)));kw=np.where((nm=='body')&(V[:,2]<.62),.5,kw)
        [g.add([i],float(k),'REPLACE') for i,k in enumerate(kw)];m=o.modifiers.new('d','DECIMATE');m.ratio=n/len(T);m.use_collapse_triangulate=True;m.vertex_group='k';m.invert_vertex_group=True;m.vertex_group_factor=1
        me=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data;v,f=get(o,True);uv=np.empty(len(me.loops)*2,np.float32);me.uv_layers[0].data.foreach_get('uv',uv);uv=uv.reshape(-1,2);mi=np.empty(len(me.polygons),np.int32);me.polygons.foreach_get('material_index',mi)
        idx=cKDTree(V).query(v)[1];f=np.array(f);k=[len(set(idx[q]))==3 for q in f];return idx[f][k],uv.reshape(-1,3,2)[k],mi[k]
    FF,FU,FP=fardeci(1600);print('near',len(T),'far',len(FF))
    np.savez('mule_frames.npz',X=np.array(X),N=np.array(Ns),T=T,TU=TU,TP=TP,FT=FF,FU=FU,FP=FP,FN=np.array([anorm(x,FF) for x in X]),stride=STRIDE)
    cl=[(0,5),(4,5),(8,5)]
    for i,f in enumerate((0,2,4,6,8,10,12,14,16)):
        o=mk('f',X[f]+[2.0*(i//3)*0,(i%3)*2.4,-(i//3)*2.0],T.tolist());
    clay(None,'/tmp/o1.png',[(2.6*0,-1.2,math.pi/2,7.6)],(1800,1500),8)
