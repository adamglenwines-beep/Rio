import sys;from scene import *;from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter1d as g1
from parts import rngs,join
import pickle
kind=sys.argv[1];RES=int(sys.argv[2]) if len(sys.argv)>2 else 2048
reset();P,I=scene(kind+'.pkl');S=bpy.context.scene
U0=UV
L=[]            # low groups: name,V,F,luv(per loop uv in metres*density),W,hi list,bind info,part
def deci(V,Fs,n,uvl=None,keep=None):
    """decimate to n triangles; uv kept if given"""
    o=mk('d',V,Fs)
    if uvl is not None:
        l=o.data.uv_layers.new(name='UV');l.data.foreach_set('uv',np.asarray(uvl,np.float32).ravel())
    nt=len(tri(Fs));m=o.modifiers.new('d','DECIMATE');m.ratio=min(1,n/nt);m.use_collapse_triangulate=True
    if keep is not None:
        g=o.vertex_groups.new(name='k');
        for i,w in enumerate(keep): g.add([i],float(w),'REPLACE')
        m.vertex_group='k';m.invert_vertex_group=True;m.vertex_group_factor=1.
    ev=o.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.data;v,f=get(o,True);uv=None
    if uvl is not None: uv=np.empty(len(me.loops)*2,np.float32);me.uv_layers[0].data.foreach_get('uv',uv);uv=uv.reshape(-1,2)
    f=[f_ for f_ in f];bpy.data.objects.remove(o);return v,f,uv
def smart(V,Fs,ang=62):
    o=mk('u',V,Fs);bpy.context.view_layer.objects.active=o;o.select_set(True);o.data.uv_layers.new(name='UV');bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(ang),island_margin=.0,area_weight=0.6);bpy.ops.uv.average_islands_scale();bpy.ops.object.mode_set(mode='OBJECT')
    uv=np.empty(len(o.data.loops)*2,np.float32);o.data.uv_layers[0].data.foreach_get('uv',uv);uv=uv.reshape(-1,2).astype(float);bpy.data.objects.remove(o);return norm(V,Fs,uv)
def norm(V,Fs,uv,dens=1.):
    """scale so that 1 uv = 1 metre"""
    a3=a2=0;k=0
    for f in Fs:
        for i in range(1,len(f)-1):
            a3+=np.linalg.norm(np.cross(V[f[i]]-V[f[0]],V[f[i+1]]-V[f[0]]));p=uv[k+i]-uv[k];q=uv[k+i+1]-uv[k];a2+=abs(p[0]*q[1]-p[1]*q[0])
        k+=len(f)
    return uv*np.sqrt(a3/max(a2,1e-12))*dens
def grid(p,nu,ju,rows,wrap=True):
    """take every ju-th column and the listed rows from a swept grid; uv straight from the grid"""
    V=p['V'];cols=list(range(0,nu,ju));k=len(cols);G=np.concatenate([V[r*nu:(r+1)*nu][cols] for r in rows]);Fs=[];uv=[]
    for a in range(len(rows)-1):
        for i in range(k if wrap else k-1):
            Fs.append([a*k+i,a*k+(i+1)%k,(a+1)*k+(i+1)%k,(a+1)*k+i]);uv+=[(i/k,-a/len(rows)),((i+1)/k,-a/len(rows)),((i+1)/k,-(a+1)/len(rows)),(i/k,-(a+1)/len(rows))]
    # match the outward side of the high mesh
    n=normals(G,Fs);nh=normals(V,p['F']);nh=np.concatenate([nh[r*nu:(r+1)*nu][cols] for r in rows])
    if (n*nh).sum()<0:
        Fs=[f[::-1] for f in Fs];u=np.array(uv).reshape(-1,4,2)[:,::-1];uv=u.reshape(-1,2)
    # real proportions: average girth and height
    g3=G.reshape(len(rows),k,3);girth=np.linalg.norm(np.diff(np.concatenate([g3,g3[:,:1]],1),axis=1),axis=2).sum(1).max();hs=np.r_[0,np.cumsum(np.linalg.norm(np.diff(g3,axis=0),axis=2).mean(1))]
    uv=np.array(uv,float);uv[:,1]=-np.interp(np.round(-uv[:,1]*len(rows)),np.arange(len(rows)),hs);uv[:,0]*=girth
    return G,Fs,uv
def put(name,V,Fs,uv,dens,hi,W=None,part=0,ext=.012,ray=.03,bind=None):
    if W is None:                               # weights from the nearest place of its first high piece
        h=P[hi[0]];W=h['W'][cKDTree(h['V']).query(V)[1]]
    L.append(dict(name=name,V=np.asarray(V,float),F=Fs,uv=np.asarray(uv,float)*dens,W=W,hi=hi,part=part,ext=ext,ray=ray,bind=bind))
man=kind in('man','boy')
# --- skin, with the body's own unwrap (the face in one piece)
B=man_=globals()['man_body'] if 0 else __import__('body').__dict__[kind]()
sk=P['skin'];gone=np.ones(len(sk['V']),bool)
for f in sk['F']: gone[f]=False
Vb=B.V;tk=cKDTree(sk['V'][~gone]);bf=[i for i in bodyfaces if sum(tk.query(Vb[F[i]])[0]<.0045)>=max(1,len(F[i])-1)]
# leave out the inside of the mouth: seen from in front, whatever lies more than 9 mm behind the lips
mz=sk['V'][(sk['m1'][:,0]>.6)&~gone];lipc=mz.mean(0);bf=[i for i in bf if not((lambda c:abs(c[0])<.020 and abs(c[2]-lipc[2])<.018 and c[1]>lipc[1]+.014 and c[1]<I['c'][1]+.03)(Vb[F[i]].mean(0)))]
u=np.unique(np.concatenate([F[i] for i in bf]));mp={a:i for i,a in enumerate(u)};V=Vb[u];Fs=[[mp[j] for j in F[i]] for i in bf];uv=np.concatenate([U0[FT[i]] for i in bf]);W=WM[u]
fl=smooth(V,Fs,1,.5)  # (kept as it is: only used to see what matters)
e=I['e'];face=np.exp(-((np.hypot(V[:,0]/.055,(V[:,2]-e[2]+.035)/.075)))**4)*(V[:,1]<I['c'][1]-.02)
hand=W[:,[i for i,b in enumerate(BN) if any(k in b for k in('hand','index','middle','ring','pinky','thumb'))]].sum(1);hdw=W[:,BI['head']]
def comp(sel):
    fi=[i for i,f in enumerate(Fs) if np.mean(sel[f])>.5];off=np.r_[0,np.cumsum([len(f) for f in Fs])];uu=np.concatenate([uv[off[i]:off[i+1]] for i in fi]);a=np.unique(np.concatenate([Fs[i] for i in fi]));m={x:j for j,x in enumerate(a)};return V[a],[[m[x] for x in Fs[i]] for i in fi],uu,a
seen=np.ones(len(V))
for nm,sel,n,dens,kp in(('head',(V[:,2]>B.J['neck_01'][2]-.13)&(np.abs(V[:,0])<.17),1500,1.9,face),('hands',None,1750,1.12,None)):
    if sel is None: sel=~done
    if not sel.any(): continue
    done=sel if nm=='head' else (done|sel)
    v,f,uu,a=comp(sel.astype(float));dup=None
    v2,f2,uv2=deci(v,f,n,uu,None if kp is None else .25+.75*kp[a]);uv2=norm(v2,f2,uv2);w2=W[a][cKDTree(v).query(v2)[1]]
    his=['skin']+(['eye_l','eye_r','brows','hair']+([] if man else ['hairshell','lashes']) if nm=='head' else [])
    put(nm,v2,f2,uv2,dens,his,w2,4,ext=.0045,ray=.012);print(nm,len(tri(f2)))
for sd in 'lr':
    p=P['eye_'+sd];v=p['V'];c=v.mean(0);f=[q for q in p['F'] if (v[q].mean(0)-c)[1]<-.35*np.linalg.norm(v[q].mean(0)-c)];v,f,w=compact(v,f,p['W']);uvv=np.concatenate([v[q][:,[0,2]] for q in f]);v2,f2,u2=deci(v,f,40,uvv);put('eye'+sd,v2,f2,u2,2.2,['eye_'+sd],np.eye(len(BN))[[BI['head']]*len(v2)],4,.003,.006)
def cloth_low(nm,hi,n,dens,part,ext=.012,ray=.03,keep=None,smooth_=1):
    p=P[hi[0]];v=smooth(p['V'],p['F'],smooth_,.5);v2,f2,_=deci(v,p['F'],n,None,keep);uu=smart(v2,f2);w=p['W'][cKDTree(p['V']).query(v2)[1]];put(nm,v2,f2,uu,dens,hi,w,part,ext,ray);print(nm,len(tri(f2)))
def cufflow(nm,p,part,dens=1.):
    G_,f,uu=grid(P[p],96,6,[1,3,4,7,9,11]);put(nm,G_,f,uu,dens,[p],None,part,.006,.014)
def shoelow(sd):
    G_,f,uu=grid(P['upper_'+sd],72,4,[0,3,6,9,13,18,25,27]);put('upper'+sd,G_,f,uu,1.05,['upper_'+sd]+(['laces_'+sd] if 'laces_'+sd in P else []),None,0,.009,.02)
    G_,f,uu=grid(P['sole_'+sd],72,4,[0,2,6,7]);put('sole'+sd,G_,f,uu,.8,['sole_'+sd],None,0,.006,.015)
shoelow('l');shoelow('r')
if man:
    b=[len(q)>0 for q in P['shirt']['F']];cloth_low('shirt',['shirt'],1000,1.,1);cloth_low('trousers',['trousers','loops'],950,.95,2)
    for i in(0,1): cufflow('scuff%d'%i,'shirtcuff%d'%i,1);cufflow('tcuff%d'%i,'trcuff%d'%i,2)
    G_,f,uu=grid(P['neckband'],140,7,[0,2,4,5,7]);put('neck',G_,f,uu,1.,['neckband'],None,1,.004,.01)
    G_,f,uu=grid(P['waistband'],160,8,[0,2,4,6]);put('waist',G_,f,uu,.9,['waistband','loops'],None,2,.008,.016)
    p=dict(P['cap']);nu=448;v=p['V'].reshape(-1,nu,3).copy();v=g1(v,6,axis=1,mode='wrap');p['V']=v.reshape(-1,3);G_,f,uu=grid(p,nu,14,[2,10,20,30,40,50,58,62]);tip=P['cap']['V'][-448:].mean(0);G_=np.vstack([G_,tip]);k=32;n0=len(G_)-1;up=f[0];
    last=(8-1)*k;add_=[[last+i,last+(i+1)%k,n0] for i in range(k)];N_=np.cross(G_[add_[0][1]]-G_[add_[0][0]],G_[n0]-G_[add_[0][0]]);add_=add_ if N_[2]>0 else [q[::-1] for q in add_]
    m_=uu[:,1].min();gi=uu[:,0].max();cu=[]
    for i in range(k): t3=[(i/k*gi,m_),((i+1)/k*gi,m_),((i+.5)/k*gi,m_-.02)];cu+=t3 if N_[2]>0 else t3[::-1]
    put('cap',G_,f+add_,np.vstack([uu,cu]),1.25,['cap'],np.eye(len(BN))[[BI['head']]*len(G_)],3,.006,.014)
    p=dict(P['brim']);v=p['V'].reshape(-1,nu,3).copy();v=g1(v,6,axis=1,mode='wrap');p['V']=v.reshape(-1,3);nr=len(v);G_,f,uu=grid(p,nu,14,[1,3,6,10,14,nr-3,nr-1]);put('brim',G_,f,uu,1.25,['brim'],np.eye(len(BN))[[BI['head']]*len(G_)],3,.005,.012)
    # hair at the back and sides: a shell a few mm off the skin
    hp=cKDTree(P['hair']['V']);sf=[f for f in P['skin']['F'] if hp.query(P['skin']['V'][f].mean(0))[0]<.0035];
    v,f=compact(P['skin']['V'],sf);v,f=largest(v,f) if 0 else (v,f);v=v+normals(v,f)*.0032;v2,f2,_=deci(v,f,190);put('hair',v2,f2,smart(v2,f2,75),1.3,['hair','skin'],np.eye(len(BN))[[BI['head']]*len(v2)],0,.006,.012)
else:
    cloth_low('blouse',['blouse','bodlace'],1050,1.,1);cloth_low('bodice',['bodice','bodlace']+[k for k in P if k.startswith('bodedge')]+['blouse'],640,1.1,0,.012,.03);g_=L[-1];g_['V']=g_['V']+normals(g_['V'],g_['F'])*.003
    for i in(0,1): cufflow('scuff%d'%i,'shirtcuff%d'%i,1)
    G_,f,uu=grid(P['neckband'],140,7,[0,2,4,5,7]);put('neck',G_,f,uu,1.,['neckband'],None,1,.004,.01)
    G_,f,uu=grid(P['strings'],224,8,[0,2,4,6]);put('strings',G_,f,uu,.9,['strings'],None,0,.006,.014)
    cloth_low('scarf',['scarf'],320,1.1,3,.006,.014);cloth_low('knot',['knot'],110,.9,3,.004,.01,smooth_=0);cloth_low('bow',['bow'],110,.8,0,.004,.01,smooth_=0)
    cloth_low('hair',['hairshell','hair'],420,1.3,0,.005,.014);sp=cKDTree(P['bun']['V']);p=P['bun'];v,f=compact(p['V'],p['F'][-24*14:]);v=v.mean(0)+(v-v.mean(0))*1.06;v2,f2,_=deci(v,f,90);put('bun',v2,f2,smart(v2,f2,75),1.2,['bun'],np.eye(len(BN))[[BI['head']]*len(v2)],0,.006,.014)
    nu,nv=I['sk']['nu'],I['sk']['nv'];ju=4;rows=[0,3,8,14,21,29,38,47,55,63];G_,f,uu=grid(P['skirt'],nu,ju,rows);cols=list(range(0,nu,ju));put('skirt',G_,f,uu,.62,['skirt'],None,2,.022,.05,bind=('skirt',np.array([r*nu+c for r in rows for c in cols])))
    sl=L[-1];nc=len(cols);cc=[(q)%nc for q in range(-6,7)];rw=range(0,8);sid=np.array([r*nc+c for r in rw for c in cc]);v=sl['V'][sid];q=len(cc);f=[];uu=[];vr=[rows[r]/51*.8 for r in rw]
    for a in range(len(rw)-1):
        for i in range(q-1): f.append([a*q+i,a*q+i+1,(a+1)*q+i+1,(a+1)*q+i]);uu+=[(i/12*.34,-vr[a]),((i+1)/12*.34,-vr[a]),((i+1)/12*.34,-vr[a+1]),(i/12*.34,-vr[a+1])]
    n_=normals(v,f)
    if n_[:,1].sum()>0: f=[z[::-1] for z in f];uu=np.array(uu).reshape(-1,4,2)[:,::-1].reshape(-1,2);n_=-n_
    v=v+n_*.010;idx=sid
    put('apron',v,f,uu,.72,['apron'],None,0,.018,.045,bind=('apron',idx))
print('triangles',sum(len(tri(g['F'])) for g in L))
# --- pack everything on one sheet
V=np.concatenate([g['V'] for g in L]);off=np.cumsum([0]+[len(g['V']) for g in L]);Fa=[[i+o for i in f] for g,o in zip(L,off) for f in g['F']]
o=mk('all',V,Fa);l=o.data.uv_layers.new(name='UV');
# keep each group's islands apart before packing
uvs=[];x0=0
for g in L: q=g['uv']-g['uv'].min(0);q[:,0]+=x0;x0=q[:,0].max()+1;uvs.append(q)
l.data.foreach_set('uv',np.concatenate(uvs).astype(np.float32).ravel());bpy.context.view_layer.objects.active=o;o.select_set(True)
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.select_all(action='SELECT');bpy.ops.uv.pack_islands(rotate=True,rotate_method='CARDINAL',scale=True,margin_method='FRACTION',margin=.0025,shape_method='CONCAVE');bpy.ops.object.mode_set(mode='OBJECT')
uv=np.empty(len(o.data.loops)*2,np.float32);o.data.uv_layers[0].data.foreach_get('uv',uv);uv=uv.reshape(-1,2);bpy.data.objects.remove(o)
print('uv range',uv.min(0),uv.max(0));k=0
for g in L: n=sum(len(f) for f in g['F']);g['uv']=uv[k:k+n];k+=n
a=0
for g in L:
    j=0
    for f in g['F']:
        for i in range(1,len(f)-1): p,q=g['uv'][j+i]-g['uv'][j],g['uv'][j+i+1]-g['uv'][j];a+=abs(p[0]*q[1]-p[1]*q[0])/2
        j+=len(f)
print('sheet used %.0f%%'%(a*100))
pickle.dump(dict(L=L,I=I),open(kind+'_low.pkl','wb'))
# --- shade in the creases, worked out once per corner of the detailed pieces
def ao(P):
    hv,hf=join([(p['V'],p['F']) for n,p in P.items() if n not in('hair','brows','lashes')]);bv=BVHTree.FromPolygons([tuple(v) for v in hv],hf);r=rngs(1);D=r.normal(size=(40,3));D/=np.linalg.norm(D,axis=1,keepdims=True)
    from parts import rngs as _
    for n,p in P.items():
        if n in('hair','brows','lashes','bodlace','loops'): p['ao']=np.full(len(p['V']),.85);continue
        N=normals(p['V'],p['F']);V=p['V'];st=8 if len(V)>25000 else 1;a=np.ones(len(V))
        for i in range(0,len(V),st):
            nn=N[i];c=0;o=Vector(V[i]+nn*.0025)
            for d in D[(i//st)%4::2][:18]:
                d=d if d@nn>0 else -d
                h=bv.ray_cast(o,Vector(d*.6+nn*.4).normalized(),.13)
                if h[0] is not None: c+=(1-h[3]/.13)*1.
            a[i:i+st]=1-c/18
        p['ao']=smooth(a[:,None],p['F'],3)[:,0]
from parts import rngs,join
ao(P)
obs=build(P,I)
for n,o in obs.items(): setattr3(o,'ao',P[n]['ao'])
S.render.engine='CYCLES';S.cycles.samples=1;S.cycles.use_denoising=False
lows={}
imgs={c:bpy.data.images.new(c,RES,RES,float_buffer=False) for c in('albedo','normal','rough')};imgs['normal'].colorspace_settings.name='Non-Color';imgs['rough'].colorspace_settings.name='Non-Color'
imgs['normal'].generated_color=(.5,.5,1,1)
lm=bpy.data.materials.new('low');lm.use_nodes=True;tn=lm.node_tree.nodes.new('ShaderNodeTexImage');lm.node_tree.nodes.active=tn
for g in L:
    o=mk('low_'+g['name'],g['V'],g['F']);l=o.data.uv_layers.new(name='UV');l.data.foreach_set('uv',g['uv'].astype(np.float32).ravel());o.data.materials.append(lm);lows[g['name']]=o
B_=S.render.bake;B_.use_selected_to_active=True;B_.margin=10;B_.use_clear=False;B_.margin_type='EXTEND';B_.normal_space='TANGENT'
t0=time.time()
def run(ch):
    tn.image=imgs[ch]
    for M in MAT.values():
        t=M.t
        if ch=='normal': t.links.new(M.bs.outputs[0],M.out.inputs[0]);continue
        em=t.nodes.get('EM') or t.nodes.new('ShaderNodeEmission');em.name='EM';[t.links.remove(l_) for l_ in list(em.inputs[0].links)]
        if ch=='albedo':
            f=M.ss(M.attr('ao','Fac'),.15,.95,.42,1.0);mx=M.mix(1.,M.col,(1,1,1),'MULTIPLY');n=mx.node;t.links.new(f,n.inputs[7]);t.links.new(mx,em.inputs[0])
        else: M.link(M.rough if not isinstance(M.rough,float) else (M.rough,)*3,em.inputs[0])
        t.links.new(em.outputs[0],M.out.inputs[0])
    for g in L:
        bpy.ops.object.select_all(action='DESELECT')
        hi=[n for n in g['hi'] if not(ch=='normal' and n in('hair','brows','lashes'))]
        for n,q in obs.items(): q.hide_render=n not in hi;q.select_set(n in hi)
        for n,q in lows.items(): q.hide_render=n!=g['name']
        lo=lows[g['name']];lo.select_set(True);bpy.context.view_layer.objects.active=lo;B_.cage_extrusion=g['ext'];B_.max_ray_distance=g['ray'];S.cycles.samples=4 if ch!='rough' else 1
        bpy.ops.object.bake(type='NORMAL' if ch=='normal' else 'EMIT')
    im=imgs[ch];im.filepath_raw=f'/home/claude/w/{kind}_{ch}.png';im.file_format='PNG';im.save();print(ch,'%.0fs'%(time.time()-t0))
for ch in('albedo','normal','rough'): run(ch)
