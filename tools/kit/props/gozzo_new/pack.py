"""The game files of the new gozzo, from data/ (needs numpy, scipy and Pillow only; no Blender):
  python3 pack.py          writes /tmp/gozzo_new/gozzo.bin and the pictures in godot/kit/props/gozzo/
then  godot --headless --path godot --import   and   godot --headless --path godot -s res://tools/bake_gozzo.gd
What it does: the hull and the laid-in oars; the 56 moments of the stroke cut down to 16, the 16 that keep hands and blades nearest to
where they were when the game runs in a straight line from each to the next (the two oars are part of the same mesh, so hand and handle go
together); one more moment, sitting with his fists on his thighs and the oars laid in, that leads to the moment he rests at; the child."""
import numpy as np,pickle,json,os,sys
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__))+'/';D_=HERE+'data/';OUT=HERE+'../../../../godot/kit/props/gozzo/';TMP='/tmp/gozzo_new/'
os.makedirs(OUT,exist_ok=True);os.makedirs(TMP,exist_ok=True)
KEEP=16;REST=39                                          # moments kept; the one of the 56 he rests at (upright, oars level and clear of the water)
G=np.array([[1,0,0],[0,0,1],[0,-1,0.]])                  # Blender's axes to Godot's
L_=lambda n:pickle.load(open(D_+n,'rb'))
unit=lambda v:v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12)

# ---- normals
def fnormals(V,T): a,b,c=V[T[:,0]],V[T[:,1]],V[T[:,2]];return unit(np.cross(b-a,c-a))
def angles(V,T): return np.stack([np.arccos(np.clip((unit(V[T[:,(i+1)%3]]-V[T[:,i]])*unit(V[T[:,(i+2)%3]]-V[T[:,i]])).sum(1),-1,1)) for i in range(3)],1)
def smooth_normals(V,T):
    N=np.zeros_like(V);n=fnormals(V,T);w=angles(V,T)
    for i in range(3): np.add.at(N,T[:,i],n*w[:,i,None])
    return unit(N)
def corner_normals(V,T,sharp):
    """as Blender does: smooth over every edge that bends less than `sharp`"""
    n=fnormals(V,T);w=angles(V,T);par=np.arange(len(T)*3)
    def find(i):
        while par[i]!=i: par[i]=par[par[i]];i=par[i]
        return i
    E={}
    for f,t in enumerate(T):
        for i in range(3): a,b=int(t[i]),int(t[(i+1)%3]);E.setdefault((min(a,b),max(a,b)),[]).append((f,i,(i+1)%3))
    for (a,b),fs in E.items():
        for x in range(len(fs)):
            for y in range(x+1,len(fs)):
                f,g=fs[x],fs[y]
                if n[f[0]]@n[g[0]]>np.cos(sharp):
                    for ca in f[1:]:
                        for cb in g[1:]:
                            if T[f[0]][ca]==T[g[0]][cb]: par[find(f[0]*3+ca)]=find(g[0]*3+cb)
    r=np.array([find(i) for i in range(len(par))]);S=np.zeros((len(par),3));np.add.at(S,r,np.repeat(n,3,0)*w.reshape(-1,1));return unit(S[r])

# ---- the file: one list of meshes, each with its surfaces: corners shared where place, normal and picture agree
blob=[];head={};size=0
def add(a,t):
    global size
    b=np.ascontiguousarray(a,t).tobytes();blob.append(b);size+=len(b);return [size-len(b),len(b)]
def godot_uv(U): U=U.copy();U[:,1]=1-U[:,1];return U
def split(keys):
    """corner table -> (first corner of each vertex, index list turned the way Godot wants)"""
    u,first,inv=np.unique(keys,axis=0,return_index=True,return_inverse=True);return first,inv.reshape(-1,3)[:,::-1].ravel()
def static(name,parts):
    """parts: [V,T,uv,tag,sharp] -> one surface"""
    P=[];N=[];U=[];F=[]
    for V,T,uv,tag,sharp in parts:
        V=np.asarray(V,float);T=np.asarray(T);P.append(V[T].reshape(-1,3));N.append(smooth_normals(V,T)[T].reshape(-1,3) if sharp is None else corner_normals(V,T,sharp));U.append(np.asarray(uv,float).reshape(-1,2));F.append(np.full(len(T)*3,tag,float))
    P,N,U,F=map(np.concatenate,(P,N,U,F));first,idx=split(np.c_[np.round(P*1e5),np.round(N*200),np.round(U*16384),F].astype(np.int64))
    head[name]=dict(surfaces=[dict(nv=len(first),index=add(idx,'<i4'),uv=add(godot_uv(U[first]),'<f4'),tag=add(F[first],'<f4'),frames=[[add(P[first]@G.T,'<f4'),add(N[first]@G.T,'<f4')]])])
    print('%-8s %5d triangles %5d corners'%(name,len(idx)//3,len(first)))

gz=L_('gozzo_low.pkl');oar=gz.pop('oar');OV=np.asarray(oar['V'],float);OT=np.asarray(oar['T']);OU=np.asarray(oar['uv'],float)
def oar_at(st,x,y): x,y=unit(np.asarray(x,float)),np.asarray(y,float);y=unit(y-x*(y@x));return OV@np.stack([x,y,np.cross(x,y)],1).T+st
def oar_row(o): st,d=o[:3],unit(o[3:6]);s=unit(np.cross([0,0,1.],d));return OV@np.stack([d,np.cross(d,s),-s],1).T+st       # as he holds it: the blade upright
LAID=[(np.array([.52*s,1.28,.508]),np.array([-.020*s,-1,-.056]),np.array([-s,0,0.])) for s in(-1,1)]                           # on the two forward seats, blades to the bow, clear of the child's seat
laid=[oar_at(*l) for l in LAID]
static('boat',[(p['V'],p['T'],p['uv'],p['trim'],.7) for p in gz.values()])
static('oars_in',[(v,OT,OU,0,.7) for v in laid])
b=gz['hull'];head['skin']=add((np.asarray(b['V'],float)@G.T)[np.asarray(b['T'])].reshape(-1,3),'<f4')                       # the planking alone: what keeps the sea out (Sea.hull_shape)

# ---- the child
bp={g['name']:g['part'] for g in L_('boy_low.pkl')['L']}
static('child',[(g['V'],g['T'],g['uv'],bp[g['name']],None) for g in L_('crew.pkl')['boy']])

# ---- the rower
R=np.load(D_+'row.npz');X=R['X'].astype(float);T=R['T'];U=R['U'].astype(float).reshape(-1,2);NF=len(X);ML=L_('man_low.pkl');BN=list(ML['I']['J']);BI={n:i for i,n in enumerate(BN)};J=ML['I']['J']
order=sorted(ML['L'],key=lambda g:g['name'] in('shirt','neck'));V0=np.concatenate([g['V'] for g in order]).astype(float);W=[]
for g in order:
    w=g['W']/g['W'].sum(1,keepdims=True)
    if 'cuff' in g['name']: w=np.eye(len(BN))[[BI[('upperarm_' if g['name'][0]=='s' else 'calf_')+('l' if g['V'][:,0].mean()>0 else 'r')]]*len(g['V'])]
    W.append(w)
W=np.concatenate(W);TAG=np.concatenate([np.full(len(g['V']),g['part']) for g in order]);NM=np.concatenate([np.full(len(g['V']),g['name']) for g in order]);assert len(V0)==X.shape[1]
O=np.array([np.concatenate([oar_row(o) for o in fr]) for fr in R['oars']])                                                     # both oars, every moment
ARM={s:{'u':[BI['upperarm_'+s]],'l':[BI['lowerarm_'+s]],'h':[i for i,n in enumerate(BN) if n.endswith('_'+s) and any(k in n for k in('hand','index','middle','ring','pinky','thumb'))]} for s in 'lr'}
hand={s:W[:,ARM[s]['h']].sum(1)>.9 for s in 'lr'}

# which 16: the least greatest distance of anything from where it should be, hands and oars counting most
KV=np.concatenate([X[:,hand['l']],X[:,hand['r']],O],1);QV=X[:,::7]
def cost(i,j):
    n=j-i
    if n<2: return 0.
    A,B_=KV[i%NF],KV[j%NF];a,b_=QV[i%NF],QV[j%NF];m=0.
    for k in range(1,n): u=k/n;m=max(m,np.linalg.norm(A+(B_-A)*u-KV[(i+k)%NF],axis=1).max(),.7*np.linalg.norm(a+(b_-a)*u-QV[(i+k)%NF],axis=1).max())
    return m
MX=9;C=np.array([[cost(i,i+n) for n in range(MX+1)] for i in range(NF)]);best=None
s0=REST                                                                                                                         # the moment he rests at is one of them
F_=np.full((KEEP+1,NF+1),np.inf);B_k=np.zeros((KEEP+1,NF+1),int);F_[0,0]=0
for k in range(1,KEEP+1):
    for e in range(1,NF+1):
        for n in range(1,min(MX,e)+1):
            v=max(F_[k-1,e-n],C[(s0+e-n)%NF,n])
            if v<F_[k,e]: F_[k,e]=v;B_k[k,e]=n
e=NF;pick=[]
for k in range(KEEP,0,-1): e-=B_k[k,e];pick.append((s0+e)%NF)
pick=sorted(pick)
def blended(ph,Y):
    for i,a in enumerate(pick):
        b_=pick[(i+1)%KEEP]+(NF if i==KEEP-1 else 0)
        for q in(ph,ph+NF):
            if a<=q<=b_: u=(q-a)/(b_-a);return Y[a]*(1-u)+Y[b_%NF]*u
def worst(sel,Y): return max((np.linalg.norm((blended(f,Y)-Y[f])[sel],axis=1).max(),f) for f in range(NF))
tip=np.where(np.tile(OV[:,0]>3.7,2))[0];grip=np.where(np.tile(OV[:,0]<.17,2))[0];hs=hand['l']|hand['r'];pr=lambda n,v:print('  %-34s %.2f cm at moment %d'%(n,v[0]*100,v[1]))
print('moments kept',pick);rep={}
for n,sel,Y in(('hands',hs,X),('the rest of him',~hs,X),('oar blades',tip,O),('oar handles',grip,O)): v=worst(sel,Y);pr(n,v);rep[n]=round(v[0]*100,2)
def hold(f,B=True):
    m=[]
    for i,s in enumerate('lr'): h=(blended(f,X) if B else X[f])[hand[s]].mean(0);g=(blended(f,O) if B else O[f])[len(OV)*i:len(OV)*(i+1)][OV[:,0]<.17].mean(0);m.append(np.linalg.norm(h-g))
    return m
hh=np.array([hold(f) for f in range(NF)]);h0=np.array([hold(f,False) for f in range(NF)]);print('  hand to handle, blended: changes by at most %.2f cm; in the full stroke %.2f cm'%(np.ptp(hh,0).max()*100,np.ptp(h0,0).max()*100))

# sitting with the oars laid in: the rest moment, with each arm brought down (shoulder and elbow turned) until the fist lies on the thigh
def rigid(A,B): ca,cb=A.mean(0),B.mean(0);u,_,vt=np.linalg.svd((A-ca).T@(B-cb));d=np.sign(np.linalg.det(vt.T@u.T));Q=vt.T@np.diag([1,1,d])@u.T;return Q,cb-Q@ca
def turn(a,b): a,b=unit(a),unit(b);v=np.cross(a,b);c=a@b;K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]);return np.eye(3)+K+K@K/(1+c)
Y=X[REST].copy();S=Y.copy();thigh=np.isin(NM,['trousers'])
for s in 'lr':
    pose=lambda ix,th=.85:rigid(V0[W[:,ix].sum(1)>th],Y[W[:,ix].sum(1)>th])
    PL=pose(ARM[s]['l']);sh,el,wr=None,PL[0]@J['lowerarm_'+s]+PL[1],PL[0]@J['hand_'+s]+PL[1]
    m=(W[:,ARM[s]['u'][0]]>.3)&(NM!='shirt');PU=rigid(V0[(W[:,ARM[s]['u'][0]]>.85)],Y[(W[:,ARM[s]['u'][0]]>.85)]);sh=PU[0]@J['upperarm_'+s]+PU[1]
    lu,ll=np.linalg.norm(el-sh),np.linalg.norm(wr-el);fist=Y[hand[s]];c=fist.mean(0);low=fist[:,2].min()
    sg=1 if c[0]>0 else -1;tx=sg*.135;ty=.36                                                                                    # where on the thigh
    near=thigh&(np.abs(Y[:,0]-tx)<.05)&(np.abs(Y[:,1]-ty)<.06);tz=Y[near][:,2].max();new=np.array([tx,ty,c[2]-low+tz-.006])
    w2=wr+(new-c);d=w2-sh;L=np.linalg.norm(d);assert L<lu+ll;a=(lu*lu-ll*ll+L*L)/(2*L);h=np.sqrt(max(lu*lu-a*a,0));ax=d/L
    pole=np.array([sg*.8,-.45,-.35]);pole=unit(pole-ax*(pole@ax));e2=sh+ax*a+pole*h
    RU=turn(el-sh,e2-sh);RL=turn(wr-el,w2-e2)
    wu,wl,wh=W[:,ARM[s]['u']].sum(1),W[:,ARM[s]['l']].sum(1),W[:,ARM[s]['h']].sum(1);RH=np.eye(3)
    S+=wu[:,None]*((Y-sh)@RU.T+sh-Y)+wl[:,None]*((Y-el)@RL.T+e2-Y)+wh[:,None]*((Y-c)@RH.T+new-Y)
    print('  sitting: %s fist from'%s,c.round(3),'to',new.round(3),'forearm turned %.0f'%np.degrees(np.arccos((np.trace(RL)-1)/2)))
SO=np.concatenate(laid)

def rower(name,frames,ways):
    """frames, ways: lists of (body, oars). two surfaces: him, and the oars"""
    sf=[]
    for part,(tri,uv,tg) in enumerate(((T,U,TAG),(np.concatenate([OT,OT+len(OV)]),np.concatenate([OU,OU]).reshape(-1,2),np.zeros(2*len(OV))))):
        c=tri.reshape(-1)
        if part==0: N=[(smooth_normals(a[0],tri)[c],smooth_normals(b_[0],tri)[c]) for a,b_ in zip(frames,ways)]
        else: N=[(corner_normals(a[1],tri,.7),corner_normals(b_[1],tri,.7)) for a,b_ in zip(frames,ways)]
        key=np.c_[c,np.round(uv*16384),np.zeros(len(c)) if part==0 else np.unique(np.round(N[0][0]*50),axis=0,return_inverse=True)[1].ravel()].astype(np.int64);first,idx=split(key)
        sf.append(dict(nv=len(first),index=add(idx,'<i4'),uv=add(godot_uv(uv[first]),'<f4'),tag=add(tg[c][first],'<f4'),frames=[[add(a[part][c][first]@G.T,'<f4'),add(n0[first]@G.T,'<f4'),add(b_[part][c][first]@G.T,'<f4'),add(n1[first]@G.T,'<f4')] for a,b_,(n0,n1) in zip(frames,ways,N)]))
        print('%-8s %5d triangles %5d corners, %d moments'%(name+str(part),len(idx)//3,len(first),len(frames)))
    head[name]=dict(surfaces=sf)
fr=[(X[p],O[p]) for p in pick];rower('rower',fr+[(S,SO)],fr[1:]+fr[:1]+[(X[REST],O[REST])])
head['at']=[p/NF for p in pick];head['rest']=REST/NF;head['error_cm']=rep
# for the rule test: where each hand and each handle is, at every moment
hc=lambda B,Q:[[(B[hand[s]].mean(0)@G.T).round(4).tolist(),(Q[len(OV)*i:len(OV)*(i+1)][OV[:,0]<.17].mean(0)@G.T).round(4).tolist(),(Q[len(OV)*i:len(OV)*(i+1)][OV[:,0]>3.7].mean(0)@G.T).round(4).tolist()] for i,s in enumerate('lr')]
head['hands']=[hc(X[p],O[p]) for p in pick];head['full']=[hc(X[f],O[f]) for f in range(NF)]
h=json.dumps(head).encode();open(TMP+'gozzo.bin','wb').write(np.array([len(h)],'<i4').tobytes()+h+b''.join(blob));print('gozzo.bin %.1f MB'%(size/1e6))

# ---- the pictures: colour with the roughness in alpha, normals, and where there is paint (r) and shade (b)
if '--nopictures' not in sys.argv:
    im=lambda n,s:Image.open(D_+n).convert('RGB').resize((s,s),Image.LANCZOS)
    def save(n,a): Image.fromarray(a).save(OUT+n,quality=95,method=6);print(n,a.shape,os.path.getsize(OUT+n)//1024,'KB')
    m=np.asarray(im('boat_m.webp',2048));c=np.asarray(im('boat_c.webp',2048));save('gozzo_c.webp',np.dstack([c,m[:,:,1]]))
    save('gozzo_n.webp',np.asarray(im('boat_n.webp',2048)));k=np.asarray(im('boat_m.webp',1024));save('gozzo_m.webp',np.dstack([k[:,:,0],k[:,:,2],np.zeros_like(k[:,:,0])]))
    m=np.asarray(im('boy_m.webp',1024));save('child_c.webp',np.dstack([np.asarray(im('boy_c.webp',1024)),m[:,:,1]]));save('child_n.webp',np.asarray(im('boy_n.webp',1024)))
