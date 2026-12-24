import numpy as np,gzip,json,os
D='/home/claude/anny_pkg/anny/data/mpfb2/'
def load_obj():
    V=[];UV=[];F=[];FT=[];G=[];g=None;gid={}
    for l in open(D+'3dobjs/base.obj'):
        if l.startswith('v '): V.append([float(x) for x in l.split()[1:4]])
        elif l.startswith('vt '): UV.append([float(x) for x in l.split()[1:3]])
        elif l.startswith('g '): g=l.split()[1]; gid.setdefault(g,len(gid))
        elif l.startswith('f '):
            p=[q.split('/') for q in l.split()[1:]]
            F.append([int(q[0])-1 for q in p]); FT.append([int(q[1])-1 for q in p]); G.append(gid[g])
    return np.array(V),np.array(UV),F,FT,np.array(G),gid
def target(V,p,w):
    fn=D+'targets/'+p+'.target.gz'
    a=np.array([[float(x) for x in l.split()] for l in gzip.open(fn,'rt') if l.strip() and l[0]!='#'])
    if len(a)==0: return
    V[a[:,0].astype(int)]+=a[:,1:]*w
V0,UV,F,FT,FG,GID=load_obj()
W=json.load(open(D+'rigs/standard/weights.game_engine.json'))['weights']
RIG=json.load(open(D+'rigs/standard/rig.game_engine.json')); RIG=RIG.get('bones',RIG)
VG=json.load(open(D+'mesh_metadata/basemesh_vertex_groups.json'))
AN=np.load('/home/claude/w/anim.npz'); SN=[str(x) for x in AN['names']]
BN=[b for b in RIG if b!='Root']
par={b:(RIG[b]['parent'] if RIG[b]['parent']!='Root' else None) for b in BN}
order=[]
while len(order)<len(BN):
    for b in BN:
        if b not in order and(par[b] is None or par[b] in order): order.append(b)
BN=order; BI={b:i for i,b in enumerate(BN)}
def rng(g):
    r=[];
    for a,b in VG[g]: r+=range(a,b+1)
    return np.array(r)
CUBE={g:rng(g) for g in VG if g.startswith('joint-')}
def jp(V,s):
    if s['strategy']=='CUBE': return V[CUBE[s['cube_name']]].mean(0)
    if s['strategy']=='MEAN': return V[s['vertex_indices']].mean(0)
    if s['strategy']=='VERTEX': return V[s['vertex_index']]
    raise Exception(s)
WM=np.zeros((len(V0),len(BN)))
for b in BN:
    for i,w in W[b]: WM[i,BI[b]]=w
WM/=np.maximum(WM.sum(1,keepdims=True),1e-9)
def rotab(a,b):
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);v=np.cross(a,b);c=a@b
    K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]);return np.eye(3)+K+K@K/(1+c)
def axr(ax,ang):
    ax=np.array(ax,float);ax/=np.linalg.norm(ax);K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]])
    return np.eye(3)+np.sin(ang)*K+(1-np.cos(ang))*K@K
SRC={b:('Head' if b=='head' else b) for b in BN}
SI={b:SN.index(SRC[b]) for b in BN}
CH={'pelvis':'spine_01','spine_01':'spine_02','spine_02':'spine_03','spine_03':'neck_01','neck_01':'head'}
for s in 'lr':
    CH.update({f'clavicle_{s}':f'upperarm_{s}',f'upperarm_{s}':f'lowerarm_{s}',f'lowerarm_{s}':f'hand_{s}',f'thigh_{s}':f'calf_{s}',f'calf_{s}':f'foot_{s}'})
    for f in('index','middle','ring','pinky','thumb'):
        for k in(1,2): CH[f'{f}_0{k}_{s}']=f'{f}_0{k+1}_{s}'
def frame(d,u):
    d=d/np.linalg.norm(d);u=u-d*(u@d);u/=np.linalg.norm(u);return np.stack([d,u,np.cross(d,u)],1)
class Body:
    def __init__(s,targets,height,headk=1.0,handk=1.0):
        V=V0.copy()
        for p,w in targets: target(V,p,w)
        V=np.stack([V[:,0],-V[:,2],V[:,1]],1)*0.1
        body=rng('body'); V[:,2]-=V[body,2].min(); k=height/V[body,2].max(); V*=k
        s.V=V; s.J={b:jp(V,RIG[b]['head']) for b in BN}
        s.T={b:jp(V,RIG[b]['tail']) for b in BN}
        # bigger head/hands if wanted
        for b0,kk in(('head',headk),('hand_l',handk),('hand_r',handk)):
            if kk==1: continue
            sub=[b for b in BN if b==b0 or s._under(b,b0)]
            w=WM[:,[BI[b] for b in sub]].sum(1)[:,None]; o=s.J[b0]
            s.V=s.V+(s.V-o)*(kk-1)*w
            for b in sub: s.J[b]=o+(s.J[b]-o)*kk; s.T[b]=o+(s.T[b]-o)*kk
        # relaxed rest: arms brought down
        Q={b:np.eye(3) for b in BN}
        for sd,sg in(('l',1),('r',-1)):
            d=s.J[f'lowerarm_{sd}']-s.J[f'upperarm_{sd}']; want=np.array([sg*np.sin(np.radians(24)),0.02,-np.cos(np.radians(24))])
            R=rotab(d,want)
            for b in BN:
                if b.endswith('_'+sd) and any(x in b for x in('upperarm','lowerarm','hand','index','middle','ring','pinky','thumb')): Q[b]=R
        s.V,s.J,s.T=s._apply(Q,s.V,s.J,s.T)
        s.align()
    def _under(s,b,a):
        while par[b]:
            b=par[b]
            if b==a: return True
        return False
    def mats(s,Q,J,off=np.zeros(3)):
        P={}
        for b in BN: P[b]=J[b]+off if par[b] is None else P[par[b]]+Q[par[b]]@(J[b]-J[par[b]])
        R=np.array([Q[b] for b in BN]); t=np.array([P[b]-Q[b]@J[b] for b in BN]); return R,t,P
    def _apply(s,Q,V,J,T):
        R,t,P=s.mats(Q,J); X=np.einsum('vb,vbi->vi',WM,np.einsum('bij,vj->vbi',R,V)+t)
        return X,P,{b:Q[b]@T[b]+t[BI[b]] for b in BN}
    def align(s):
        rh=AN['rest_h']; s.A={}
        for b in BN:
            A=np.eye(3)
            if b in CH and not b.startswith(('pelvis','spine','neck')):
                A=rotab(rh[SI[CH[b]]]-rh[SI[b]],s.J[CH[b]]-s.J[b])
            s.A[b]=A
        for sd in 'lr':
            f=lambda P: frame(P(f'middle_01_{sd}')-P(f'hand_{sd}'),P(f'index_01_{sd}')-P(f'pinky_01_{sd}'))
            s.A[f'hand_{sd}']=f(lambda b:s.J[b])@f(lambda b:rh[SI[b]]).T
            for x in('index','middle','ring','pinky'): 
                for k in(1,2,3):
                    b=f'{x}_0{k}_{sd}'; H=s.A[f'hand_{sd}']
                    if b in CH: s.A[b]=rotab(H@(rh[SI[CH[b]]]-rh[SI[b]]),s.J[CH[b]]-s.J[b])@H
                    else: s.A[b]=s.A[f'{x}_02_{sd}']
            for b in(f'foot_{sd}',f'ball_{sd}',): s.A[b]=np.eye(3)
            s.A[f'thumb_03_{sd}']=s.A[f'thumb_02_{sd}']
            s.A[f'clavicle_{sd}']=np.eye(3)
    def pose(s,anim,f,fix=None):
        """-> R,t per bone for frame f (may be fractional) of 'walk'/'idle'"""
        X=AN[anim+'_R'];n=len(X);i=int(np.floor(f))%n;j=(i+1)%n;u=f-np.floor(f)
        Q={}
        for b in BN:
            r=X[i][SI[b]]*(1-u)+X[j][SI[b]]*u
            U,_,Vt=np.linalg.svd(r);r=U@Vt
            Q[b]=r@AN['rest_R'][SI[b]].T@s.A[b].T
        if fix: fix(Q)
        h=AN[anim+'_h']; p=h[i][SI['pelvis']]*(1-u)+h[j][SI['pelvis']]*u-AN['rest_h'][SI['pelvis']]
        leg=s.J['thigh_l'][2]/AN['rest_h'][SI['thigh_l']][2]
        return s.mats(Q,s.J,p*leg)
    def skin(s,P,V,w): R,t=P[0],P[1]; return np.einsum('vb,vbi->vi',w,np.einsum('bij,vj->vbi',R,V)+t)
def sym(ts):
    o=[]
    for p,w in ts:
        if '/l-' in p: o+= [(p,w),(p.replace('/l-','/r-'),w)]
        else: o.append((p,w))
    return o
M='macrodetails/'
MAN=sym([(M+'caucasian-male-young',.45),(M+'caucasian-male-old',.55),(M+'universal-male-young-averagemuscle-averageweight',.25),(M+'universal-male-young-maxmuscle-averageweight',.4),(M+'universal-male-old-averagemuscle-averageweight',.35),
 ('nose/nose-hump-incr',.5),('nose/nose-scale-depth-incr',.25),('nose/nose-width2-incr',.3),('nose/nose-point-down',.2),('cheek/l-cheek-bones-incr',.5),('cheek/l-cheek-volume-decr',.35),('chin/chin-width-incr',.35),('chin/chin-prominent-incr',.25),('chin/chin-bones-incr',.4),
 ('eyebrows/eyebrows-trans-forward',.5),('eyebrows/eyebrows-trans-down',.5),('eyebrows/eyebrows-angle-down',.75),('mouth/mouth-laugh-lines-in',.45),('mouth/mouth-angles-up',.55),('mouth/mouth-lowerlip-volume-decr',.15),('mouth/mouth-upperlip-volume-decr',.3),('eyes/l-eye-bag-incr',.5),('eyes/l-eye-height2-decr',.35),('head/head-rectangular',.35),('neck/neck-scale-horiz-incr',.25)])
WOMAN=sym([('mouth/mouth-angles-up',.25),(M+'caucasian-female-young',.75),(M+'caucasian-female-old',.25),(M+'universal-female-young-averagemuscle-averageweight',.85),(M+'universal-female-old-averagemuscle-averageweight',.15),
 ('nose/nose-hump-incr',.25),('cheek/l-cheek-bones-incr',.35),('mouth/mouth-lowerlip-volume-incr',.2),('mouth/mouth-upperlip-volume-incr',.2),('head/head-oval',.4),('chin/chin-width-decr',.2),('eyes/l-eye-scale-incr',.15),('eyebrows/eyebrows-trans-down',.15)])
BOY=sym([(M+'caucasian-male-child',1.),(M+'universal-male-child-averagemuscle-averageweight',.6),(M+'universal-male-child-averagemuscle-minweight',.4)])
def boy(): return Body(BOY,1.74,1.0,1.0)   # built at a man's size, shrunk at the end
def man(): return Body(MAN,1.74,1.03,1.06)
def woman(): return Body(WOMAN,1.62,1.04,1.04)
bodyfaces=[i for i in range(len(F)) if FG[i]==GID['body']]
