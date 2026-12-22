import sys;from mscene import *;from parts import *;from scipy.ndimage import gaussian_filter1d as g1
from scipy.spatial import cKDTree
kind='mule';RES=2048;HAIR=('mane','tail','earhair_l','earhair_r');I={}
reset();P=pickle.load(open('mule.pkl','rb'));S=bpy.context.scene;L=[];BN=['x']
for n_,k_ in [('rope',7),('tailcore',14),('ring',6)]+[('buckle%d%d'%(a,b),6) for a in(0,1) for b in(0,1)]:
    p=P[n_];v=p['V'];m=(len(v)//k_)*k_;c=np.repeat(v[:m].reshape(-1,k_,3).mean(1),k_,0);p['F']=flipto(v,p['F'],v-c)
for p in P.values(): p['W']=np.ones((len(p['V']),1))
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

hvs=['girth1','girth2','breast','neckstrap0','neckstrap1','noseband','crown','cheek0','cheek1']
v0,f0=P['body']['V'],P['body']['F'];D=np.load('mule_body.npz');t=(v0-D['po'])@D['hd'];z=v0[:,2]
v,f,_=deci(v0,f0,16000);t=(v-D['po'])@D['hd'];kp=np.where((v[:,1]<-.84)&(t>-.02),1.,np.where(v[:,2]<.62,.65,.30));v2,f2,_=deci(v,f,4300,None,kp);v2=smooth(v2,f2,0);put('body',v2,f2,smart(v2,f2,66),1.,['body']+hvs,None,5,.0095,.022);print('body',len(f2))
for i in range(4):
    nn=40;G_,f,uu=grid(P['hoof%d'%i],nn,4,[0,1,3,5,8]);put('hoof%d'%i,G_,f,uu,1.1,['hoof%d'%i],None,0,.005,.012)
for s in 'lr':
    p=P['eye_'+s];sg=1 if s=='l' else -1;c=p['V'].mean(0);f=[q for q in p['F'] if ((p['V'][q].mean(0)-c)[0]*sg)>.006];v,f=compact(p['V'],f);v2,f2,_=deci(v,f,30);put('eye'+s,v2,f2,smart(v2,f2,89),1.6,['eye_'+s],None,0,.003,.006)
    p=P['ear_'+s];nu,nv=25,40;v=p['V'];rows=[0,5,11,18,26,33,39];cols=[0,4,8,12,16,20,24];k=len(cols);F3=[];uv=[];VV=np.concatenate([v[[r*nu+c for r in rows for c in cols]],v[[nu*nv+r*nu+c for r in rows for c in cols]]]);n_=normals(v,p['F'])
    for layer in(0,1):
        o=layer*k*len(rows)
        for a in range(len(rows)-1):
            for i in range(k-1):
                q=[o+a*k+i,o+a*k+i+1,o+(a+1)*k+i+1,o+(a+1)*k+i];u=[(layer*.16+cols[w]*.0055,rows[r]*.007) for w,r in((i,a),(i+1,a),(i+1,a+1),(i,a+1))];nq=np.cross(VV[q[1]]-VV[q[0]],VV[q[3]]-VV[q[0]]);vi=(layer*nu*nv)+rows[a]*nu+cols[i]+1
                if nq@n_[vi]<0:q=q[::-1];u=u[::-1]
                F3.append(q);uv+=u
    put('ear'+s,VV,F3,uv,1.15,['ear_'+s,'earhair_'+s],None,5,.0035,.007)
p=P['mane'];y0=P['fin'] if 'fin' in P else None
fin=np.load('mule_fin.npy');nf=fin.shape[1];ii=np.linspace(0,nf-1,24).astype(int);r_=rngs(2);lv=[0,2,4,6];VV=[];F3=[];uv=[]
for sg in(0,1):
    for a in range(4):
        q=fin[lv[a]+sg][ii].copy()
        if a==3: q=fin[4+sg][ii]+(fin[6][ii]-fin[4][ii])*r_.uniform(.2,1.6,len(ii))[:,None]
        VV.append(q)
VV=np.concatenate(VV);k=len(ii);LL=np.r_[0,np.cumsum(np.linalg.norm(np.diff(fin[2][ii],axis=0),axis=1))]
hts=[0,.03,.07,.09]
for sg in(0,1):
    for a in range(3):
        for i in range(k-1):
            o=sg*4*k;q=[o+a*k+i,o+a*k+i+1,o+(a+1)*k+i+1,o+(a+1)*k+i];u=[(LL[i],sg*.12+hts[a]),(LL[i+1],sg*.12+hts[a]),(LL[i+1],sg*.12+hts[a+1]),(LL[i],sg*.12+hts[a+1])]
            n=np.cross(VV[q[1]]-VV[q[0]],VV[q[3]]-VV[q[0]])
            if n[0]*(1 if sg==0 else -1)<0:q=q[::-1];u=u[::-1]
            F3.append(q);uv+=u
put('mane',VV,F3,uv,.95,['mane','manecore'],None,0,.012,.034)
T=np.load('mule_tail.npz');tc,tr=T['c'],T['r'];ii=np.array([0,5,10,17,25,33,41,49,55,59]);rr_=np.maximum(tr[ii]*.92,.003);TT=np.gradient(tc[ii],axis=0);TT/=np.linalg.norm(TT,axis=1,keepdims=True);e2=np.cross(TT,[1.,0,0]);e2/=np.linalg.norm(e2,axis=1,keepdims=True);v=np.concatenate([tc[ii[q]]+rr_[q]*(np.cos(np.arange(10)*.6283)[:,None]*np.array([1.,0,0])+np.sin(np.arange(10)*.6283)[:,None]*e2[q]) for q in range(len(ii))]);f=[[a*10+j,a*10+(j+1)%10,(a+1)*10+(j+1)%10,(a+1)*10+j] for a in range(len(ii)-1) for j in range(10)];uv=[];LL=np.r_[0,np.cumsum(np.linalg.norm(np.diff(tc[ii],axis=0),axis=1))]
for a in range(len(ii)-1):
    for j in range(10): uv+=[(j*.018,LL[a]),((j+1)*.018,LL[a]),((j+1)*.018,LL[a+1]),(j*.018,LL[a+1])]
f0_=f;f=flipto(v,f,v-np.repeat(tc[ii],10,0));uv=uv if f is f0_ else np.array(uv).reshape(-1,4,2)[:,::-1].reshape(-1,2);put('tail',v,f,uv,.9,['tail','tailcore'],None,0,.016,.040)
p=P['cloth'];nu,nv=61,44;cl=np.linspace(0,60,13).astype(int);rw=[0,4,14,30,39,43];v=p['V'][[r*nu+c for r in rw for c in cl]];v3=p['V'][[nu*nv+r*nu+c for r in rw for c in cl]];F3=[];uv=[];k=len(cl);n_=normals(p['V'],p['F'])
for a in range(len(rw)-1):
    for i in range(k-1):
        q=[a*k+i,a*k+i+1,(a+1)*k+i+1,(a+1)*k+i];u=[(cl[w]*.0185,rw[r]*.0147) for w,r in((i,a),(i+1,a),(i+1,a+1),(i,a+1))]
        if np.cross(v[q[1]]-v[q[0]],v[q[3]]-v[q[0]])@n_[rw[a]*nu+cl[i]]<0:q=q[::-1];u=u[::-1]
        F3.append(q);uv+=u
put('cloth',v,F3,uv,.8,['cloth'],None,2,.006,.014)
def cl_(nm,hi,n,dens,part,ext,ray):
    p=P[hi[0]];v2,f2,_=deci(p['V'],p['F'],n);put(nm,v2,f2,smart(v2,f2,66),dens,hi,None,part,ext,ray);print(nm,len(f2))
for s in 'lr': cl_('bag'+s,['bag_'+s],420,.9,1,.016,.036)
cl_('roll',['roll'],380,.8,1,.016,.036)
for i in(0,1):
    p=P['over%d'%i];n=170;cc=np.arange(0,170,5);k=len(cc);rr=[0,2,3,5];v=np.concatenate([p['V'][r*n:(r+1)*n][cc] for r in rr]);F3=[];uv=[];n_=normals(p['V'],p['F']);LL=np.r_[p['at'][:n,0][cc],p['at'][n-1,0]+.01];hh=[0,.006,.044,.050]
    for a in range(3):
        for j in range(k):
            q=[a*k+j,a*k+(j+1)%k,(a+1)*k+(j+1)%k,(a+1)*k+j];u=[(LL[j],hh[a]),(LL[j+1],hh[a]),(LL[j+1],hh[a+1]),(LL[j],hh[a+1])]
            if np.cross(v[q[1]]-v[q[0]],v[q[3]]-v[q[0]])@n_[rr[a]*n+cc[j]]<0:q=q[::-1];u=u[::-1]
            F3.append(q);uv+=u
    put('over%d'%i,v,F3,uv,.75,['over%d'%i,'buckle%d0'%i,'buckle%d1'%i],None,0,.009,.016)
p=P['rope'];ii=np.linspace(0,59,15).astype(int);cc=p['V'].reshape(60,7,3).mean(1)[ii];v,f=tube(cc,.0062,4,False);uv=[];f=flipto(v,f,v-np.repeat(cc,4,0));q3=np.array(f)
for q in f: uv+=[((w%4)*.007 if not(w%4==0 and 3 in [e%4 for e in q]) else 4*.007,(w//4)*.075) for w in q]
put('rope',v,f,uv,.6,['rope'],None,0,.004,.008)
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
    hv,hf=join([(p['V'],p['F']) for n,p in P.items() if n not in HAIR]);bv=BVHTree.FromPolygons([tuple(v) for v in hv],hf);r=rngs(1);D=r.normal(size=(40,3));D/=np.linalg.norm(D,axis=1,keepdims=True)
    from parts import rngs as _
    for n,p in P.items():
        if n in HAIR: p['ao']=np.full(len(p['V']),.85);continue
        N=normals(p['V'],p['F']);V=p['V'];st=8 if len(V)>25000 else 1;a=np.ones(len(V))
        for i in range(0,len(V),st):
            nn=N[i];c=0;o=Vector(V[i]+nn*.0025)
            for d in D[(i//st)%4::2][:18]:
                d=d if d@nn>0 else -d
                h=bv.ray_cast(o,Vector(d*.6+nn*.4).normalized(),.13)
                if h[0] is not None: c+=(1-h[3]/.13)*1.
            a[i:i+st]=1-c/18
        p['ao']=smooth(a[:,None],p['F'],60 if len(V)>25000 else 3)[:,0]
from parts import rngs,join
ao(P)
obs=mbuild(P)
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
        hi=[n for n in g['hi'] if not(ch=='normal' and n in HAIR)]
        for n,q in obs.items(): q.hide_render=n not in hi;q.select_set(n in hi)
        for n,q in lows.items(): q.hide_render=n!=g['name']
        lo=lows[g['name']];lo.select_set(True);bpy.context.view_layer.objects.active=lo;B_.cage_extrusion=g['ext'];B_.max_ray_distance=g['ray'];S.cycles.samples=4 if ch!='rough' else 1
        bpy.ops.object.bake(type='NORMAL' if ch=='normal' else 'EMIT')
    im=imgs[ch];im.filepath_raw=f'/home/claude/w/{kind}_{ch}.png';im.file_format='PNG';im.save();print(ch,'%.0fs'%(time.time()-t0))
for ch in('albedo','normal','rough'): run(ch)
