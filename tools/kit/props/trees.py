"""Five Mediterranean trees for Borgo. From the repo root: python3 tools/kit/props/trees.py godot/kit/props/trees [--only a,b]
(textures: trees_tex.py, already in that folder). Notes: TREES.md.
Pivot: bottom centre on the ground, metres, +Z up in Blender. Nodes: Trunk, Leaves, LeavesFar (a third of the cards, bigger: see TREES.md for why this one is made by hand). Shading is baked in vertex colour."""
import sys, math, os, json, numpy as np, bpy
HERE=os.path.dirname(os.path.abspath(__file__)); V=lambda *a:np.array(a,float)
def unit(v): return v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-9)
def smooth(P,n):
    """Catmull-Rom through points (x,y,z,r)"""
    P=np.array(P,float); Q=np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]]); o=[]
    for i in range(1,len(Q)-2):
        for t in np.linspace(0,1,n,endpoint=False):
            a,b,c,d=Q[i-1:i+3]; o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    o=np.array(o+[P[-1]]); o[:,3]=np.maximum(o[:,3],.006); return o
class Tree:
    def __init__(s,name,seed,bark_m): s.name=name; s.r=np.random.RandomState(seed); s.bm=bark_m; s.W=[[],[],[],0]; s.L=[[],[],[],[],0]; s.nodes=[]; s.puffs=[]; s.cards=[]
    def tube(s,path,segs,mod=None,join=True,cap=True):
        P=path[:,:3]; R=path[:,3]; T=unit(np.gradient(P,axis=0)); n=np.cross(T[0],V(0,1,.01)); n=unit(n); vs=[];uv=[];ln=0; reps=max(1,round(2*math.pi*R.max()/s.bm))
        for i in range(len(P)):
            n=unit(n-T[i]*n.dot(T[i])); b=np.cross(T[i],n)
            if i: ln+=np.linalg.norm(P[i]-P[i-1])
            for k in range(segs+1):
                a=2*math.pi*(k%segs)/segs; rr=R[i]*(mod(a,i/(len(P)-1),P[i]) if mod else 1); vs.append(P[i]+rr*(math.cos(a)*n+math.sin(a)*b)); uv.append((k/segs*reps,ln/s.bm))
        f=[]; b0=s.W[3]; m=segs+1
        for i in range(len(P)-1):
            for k in range(segs): f.append([b0+i*m+k,b0+i*m+k+1,b0+(i+1)*m+k+1,b0+(i+1)*m+k])
        if cap:
            vs.append(P[-1]+T[-1]*R[-1]*.6); uv.append((.5,ln/s.bm)); c=b0+len(vs)-1; e=b0+(len(P)-1)*m
            for k in range(segs): f.append([e+k,e+k+1,c])
        s.W[0]+=vs; s.W[1]+=uv; s.W[2]+=f; s.W[3]+=len(vs)
        if join: s.nodes+=[(*p,r) for p,r in zip(P,R)]
    def branch_to(s,q,r0=.6,sag=.0,segs=5,up=.25,rmin=.018,wig=.06,n=3):
        """a limb from the nearest sensible point of the wood so far to q"""
        N=np.array(s.nodes); d=np.linalg.norm(N[:,:3]-q,axis=1); cost=d+1.6*np.maximum(0,N[:,2]-q[2]+.1)+.9*np.maximum(0,s.zfork-N[:,2])*3-.7*np.linalg.norm(N[:,:2],axis=1)*.4
        i=int(np.argmin(cost)); a=N[i]; D=q-a[:3]; L=np.linalg.norm(D)
        if L<.15: return
        ra=min(a[3]*r0,.035+.028*L); pts=[[*a[:3],ra]]
        for t in np.linspace(0,1,n+1)[1:]:
            p=a[:3]+D*t+V(0,0,1)*L*up*math.sin(math.pi*t)*(.5)+s.r.normal(0,wig,3)*L*(t<1)*.5; pts.append([*p,max(rmin,ra*(1-.75*t))])
        s.tube(smooth(pts,2),segs)
    def card(s,base,d,size,cell,w=1.,nrm=None,bend=0.,roll=None,tint=(1,1,1),seg=1):
        d=unit(d); x=s.r.normal(size=3) if roll is None else roll; x=unit(np.cross(d,x)); nn=np.cross(x,d); u0,v0=(cell%2)*.5,(cell//2)*.5; e=.004; b=s.L[4]
        for j in range(seg+1):
            t=j/seg; p=base+d*size*t+nn*bend*size*t*t
            for k in(-1,1):
                q=p+x*k*size*.5*w; s.L[0].append(q); s.L[1].append((u0+(.5-e if k>0 else e),1-(v0+(.5-e)*(1-t)+e*t))); s.L[3].append((nrm if nrm is not None else nn,tint))
        m=2*(seg+1); s.cards.append((b,2*m,len(s.L[2]),2*seg))
        for A in (s.L[0],s.L[1],s.L[3]): A+=A[-m:]
        for j in range(seg): s.L[2]+=[[b+2*j,b+2*j+1,b+2*j+3,b+2*j+2],[b+m+2*j,b+m+2*j+2,b+m+2*j+3,b+m+2*j+1]]
        s.L[4]+=2*m
    def puff(s,c,rad,n,size,up=.35,w=1.,flat=1.,bend=.1,seg=1,inner=.15,nup=.35,var=.1,warm=.05):
        """a clump of cards fanning out from c"""
        s.puffs.append((*c,rad)); i0=len(s.L[0]); g=s.r.uniform(1-var,1+var); wm=s.r.uniform(-warm,warm)
        ga=math.pi*(3-5**.5); o=s.r.uniform(0,6)
        for i in range(n):
            z=1-2*(i+.5)/n; a=o+ga*i; q=math.sqrt(1-z*z); d=V(q*math.cos(a),q*math.sin(a),z*flat)+s.r.normal(0,.16,3)+V(0,0,up); d=unit(d)
            nr=unit(unit(d)*.75+unit(c-s.centre)*.6+V(0,0,nup)); k=s.r.uniform(.92,1.08)*g
            s.card(c+d*rad*inner,d,size*s.r.uniform(.85,1.15),s.r.randint(4),w,nr,bend*s.r.uniform(-1,1),None,(k*(1+wm),k,k*(1-wm)),seg)
        for q in range(i0,len(s.L[0])):
            h=(s.L[0][q]-c)/(size+rad*inner); e=.80+.34*max(-1,min(1,h[2]+.25*h.dot(unit(c-s.centre)))); nn,tt=s.L[3][q]; s.L[3][q]=(nn,tuple(v*e for v in tt))
    def occ(s,X,k=.55,n=26):
        """how much sky each point sees through the clumps"""
        S=np.array(s.puffs); ga=math.pi*(3-5**.5); i=np.arange(n); z=1-1.35*(i+.5)/n; q=np.sqrt(1-z*z); D=np.c_[q*np.cos(ga*i),q*np.sin(ga*i),z]; wt=.35+np.maximum(0,z); o=np.zeros(len(X))
        for d,w in zip(D,wt):
            m=S[None,:,:3]-X[:,None]; t=m@d; h2=(m**2).sum(2)-t*t; r2=(S[:,3]*.85)**2; h=np.sqrt(np.maximum(0,r2-h2)); ch=np.maximum(0,t+h)-np.maximum(0,t-h); o+=w*np.exp(-k*ch.sum(1))
        return o/wt.sum()
    def build(s,out,leaf_lo=.42,k=.55):
        bpy.ops.wm.read_factory_settings(use_empty=True); root=bpy.data.objects.new(s.name,None); bpy.context.collection.objects.link(root); tris={}
        def mat(nm,col,nrm=None,alpha=False):
            m=bpy.data.materials.new(nm); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=.62 if alpha else .92
            if alpha: b.inputs['Specular IOR Level'].default_value=.3
            i=t.nodes.new('ShaderNodeTexImage'); i.image=bpy.data.images.load(f'{out}/{col}'); 
            mx=t.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; vc=t.nodes.new('ShaderNodeVertexColor'); vc.layer_name='AO'
            t.links.new(i.outputs[0],mx.inputs[6]); t.links.new(vc.outputs[0],mx.inputs[7]); t.links.new(mx.outputs[2],b.inputs['Base Color'])
            if alpha:
                g=t.nodes.new('ShaderNodeMath'); g.operation='GREATER_THAN'; g.inputs[1].default_value=.5; t.links.new(i.outputs[1],g.inputs[0]); t.links.new(g.outputs[0],b.inputs['Alpha'])
            if nrm:
                j=t.nodes.new('ShaderNodeTexImage'); j.image=bpy.data.images.load(f'{out}/{nrm}'); j.image.colorspace_settings.name='Non-Color'; nm_=t.nodes.new('ShaderNodeNormalMap'); t.links.new(j.outputs[0],nm_.inputs[1]); t.links.new(nm_.outputs[0],b.inputs['Normal'])
            m.use_backface_culling=True; return m
        def mesh(nm,vs,uv,f,col,m,nr=None):
            me=bpy.data.meshes.new(nm); me.from_pydata([tuple(v) for v in vs],[],f); ul=me.uv_layers.new(name='UVMap'); li=np.array([l.vertex_index for l in me.loops]); ul.data.foreach_set('uv',np.array(uv,np.float32)[li].ravel())
            a=me.color_attributes.new('AO','FLOAT_COLOR','POINT'); a.data.foreach_set('color',np.c_[col,np.ones(len(col))].astype(np.float32).ravel())
            me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.materials.append(m)
            if nr is None:
                # shared normals across the bark's texture seam
                N=np.zeros((len(vs),3)); X=np.array(vs); me.update()
                for p in me.polygons: N[list(p.vertices)]+=np.array(p.normal)*p.area
                key=np.round(X,5); _,inv=np.unique(key,axis=0,return_inverse=True); inv=inv.ravel(); Z=np.zeros((inv.max()+1,3)); np.add.at(Z,inv,N); nr=unit(Z[inv])
            me.normals_split_custom_set_from_vertices([tuple(q) for q in nr]); o=bpy.data.objects.new(nm,me); o.parent=root; bpy.context.collection.objects.link(o); tris[nm]=sum(len(p.vertices)-2 for p in me.polygons)
            return o
        X=np.array(s.W[0]); oc=s.occ(X,k*.8); g=np.clip(X[:,2]/.5,0,1); cv=s.crev(X) if hasattr(s,'crev') else 1
        c=(.36+.64*oc)*(.72+.28*g)*cv; c[getattr(s,'dark',[])]=.07; mesh('Trunk',X,s.W[1],s.W[2],np.c_[c,c,c],mat('TreeBark_'+s.name,s.name+'_bark.jpg',s.name+'_bark_n.jpg'))
        X=np.array(s.L[0]); o=s.occ(X,k); lo,hi=np.percentile(o,3),np.percentile(o,96); o=np.clip((o-lo)/(hi-lo),0,1); tint=np.array([q[1] for q in s.L[3]]); c=(leaf_lo+(1.06-leaf_lo)*o)[:,None]*tint
        mesh('Leaves',X,s.L[1],s.L[2],np.clip(c,0,1.25),mat('TreeLeaf_'+s.name,s.name+'_leaf.png',alpha=True),[q[0] for q in s.L[3]])
        # far leaves: one card in three, each 1.65 times as big about its own middle
        lv=bpy.data.objects['Leaves']; FX,FU,FF,FC,FN=[],[],[],[],[]; col=np.clip(c,0,1.25)
        for q,(v0,nv,f0,nf) in enumerate(s.cards):
            if q%3!=1: continue
            mid=X[v0:v0+nv].mean(0); d=len(FX)-v0; FX+=list(mid+(X[v0:v0+nv]-mid)*1.65); FU+=s.L[1][v0:v0+nv]; FC+=list(col[v0:v0+nv]); FN+=[w[0] for w in s.L[3][v0:v0+nv]]; FF+=[[i+d for i in f] for f in s.L[2][f0:f0+nf]]
        mesh('LeavesFar',FX,FU,FF,np.array(FC),lv.data.materials[0],FN)
        bpy.ops.export_scene.gltf(filepath=f'{out}/{s.name}.gltf',export_format='GLTF_SEPARATE',export_vertex_color='ACTIVE',export_yup=True,export_image_format='AUTO')
        A=np.vstack([s.W[0],s.L[0]]); d=dict(name=s.name,file=f'kit/props/trees/{s.name}.gltf',size_m=[round(float(v),1) for v in (A.max(0)-A.min(0))],triangles=tris,bin_kb=os.path.getsize(f'{out}/{s.name}.bin')//1024); print(d,flush=True); return d

def flare(amt,h,lobes,ph=0,rough=.05,r=None):
    q=r.uniform(0,6,8)
    def f(a,t,p):
        e=math.exp(-max(0,p[2])/h); return 1+amt*e*(.55+.75*max(0,math.cos(lobes*a/1+ph))**1.5)+rough*(math.sin(3*a+q[0]+p[2]*2.1)+.7*math.sin(5*a+q[1]-p[2]*3.3)+.6*math.sin(2*a+q[2]+p[2]*5))
    return f

def stone_pine():
    s=Tree('stone_pine',3,.85); r=s.r; s.zfork=5.2; s.centre=V(0,0,7.6)
    knob=flare(.28,.3,5,0,.075,r)
    s.tube(smooth([(0,0,-.3,.40),(0,0,.5,.375),(-.07,.02,1.8,.35),(-.12,0,3.2,.33),(-.02,0,4.3,.33),(.08,0,5.0,.30)],4),12,knob,cap=False)
    m=flare(0,1,1,0,.05,r)
    s.tube(smooth([(0,0,4.5,.30),(-.25,.05,5.4,.24),(-.55,.1,6.7,.20),(-.75,.15,8.0,.16),(-1.0,.2,9.4,.09)],4),8,m)
    s.tube(smooth([(.05,0,4.5,.31),(.42,-.05,5.5,.26),(.62,-.1,6.8,.22),(.8,-.2,8.2,.17),(1.1,-.2,9.6,.09)],4),8,m)
    for p in([(.6,-.1,6.9,.12),(1.5,.02,7.35,.095),(2.8,.3,8.3,.09),(4.0,.4,8.8,.05)],[(-.55,.1,7.0,.12),(-1.4,-.1,7.5,.09),(-2.7,-.3,8.4,.08),(-3.9,-.3,8.8,.05)],
             [(.65,-.1,7.2,.14),(.9,-1.1,7.9,.11),(1.2,-2.4,8.5,.08),(1.3,-3.6,8.9,.05)],[(-.6,.1,7.3,.14),(-.6,1.2,7.9,.11),(-.9,2.4,8.5,.08),(-1,3.5,8.9,.05)],
             [(-.7,.1,7.7,.12),(-1.3,-.9,8.2,.1),(-1.8,-2.2,8.7,.07),(-2.2,-3.0,8.9,.04)],[(.75,-.2,7.8,.12),(1.2,.9,8.3,.1),(1.9,2.1,8.7,.07),(2.2,2.9,8.9,.04)]): s.tube(smooth(p,3),6,m)
    for a,z in((2.9,5.75),(.2,6.15)): s.tube(smooth([(-.4+.0*a,.05,z,.07),(-.4+math.cos(a)*.35,.05+math.sin(a)*.2,z+.12,.05)],2),5,join=False)
    C=[]; ga=math.pi*(3-5**.5)
    for i in range(52):
        q=math.sqrt((i+.4)/52); a=ga*i; R=4.45*q*r.uniform(.95,1.06); C.append(V(R*math.cos(a),R*math.sin(a)*.96,8.45+2.7*math.sqrt(max(0,1-(q*.97)**2))+r.uniform(-.22,.16)))
    for i in range(15): a=i*2.4; q=r.uniform(1.6,3.9); C.append(V(q*math.cos(a),q*math.sin(a),8.7+r.uniform(-.1,.7)))
    for c in C: s.branch_to(c-V(0,0,.35),up=-.12,segs=3)
    for i,c in enumerate(C): s.puff(c-V(0,0,.22),.7,24 if i<52 else 13,.98,up=.7,w=1.0,flat=.8,bend=.12,nup=.6,var=.09)
    return s,dict(k=.5,leaf_lo=.34)
def olive():
    s=Tree('olive',5,.55); r=s.r; s.zfork=2.2; s.centre=V(0,0,3.0); cen=[]
    # trunk: ropes of wood twisting round a hollow, spreading into roots, then gathering into two limbs
    n=11
    for i in range(n):
        a0=2*math.pi*i/n+r.uniform(-.15,.15); tw=2.5; pts=[]; big=r.uniform(.85,1.2); left=math.cos(a0+tw)<0
        rt=r.uniform(.95,1.75); wob=r.uniform(-.25,.25)
        pts.append((math.cos(a0-.25+wob)*rt,math.sin(a0-.25+wob)*rt*.85,-.10,.07)); pts.append((math.cos(a0-.1)*rt*.66,math.sin(a0-.1)*rt*.6,.10,.14*big))
        for z,R in((.45,.46),(.95,.35),(1.5,.32),(1.95,.35)): a=a0+tw*z/2; pts.append((math.cos(a)*R*(1+r.uniform(-.1,.1)),math.sin(a)*R*.85,z,(.165-.012*z)*big*r.uniform(.75,1.25)))
        c=V(-.55,.02,2.45) if left else V(.5,-.02,2.45); c2=V(-.95,.06,2.95) if left else V(.98,-.04,3.0); a=a0+tw*1.25
        for q,w,R in((c,.17,.17),(c2,.12,.10)): pts.append((q[0]+math.cos(a)*R,q[1]+math.sin(a)*R,q[2],w*big))
        ph=r.uniform(0,6); s.tube(smooth(pts,3),7,lambda a,t,p,ph=ph:1+.13*math.sin(2*a+9*t+ph)+.1*math.sin(23*t+ph),join=False)
    s.tube(smooth([(0,0,-.1,.42),(0,0,.6,.27),(0,0,1.4,.19),(0,0,2.2,.2)],2),8,join=False)
    s.dark=[]
    for a,z,R,w in((-1.75,.62,.44,.10),(-1.35,1.2,.40,.085),(-2.0,1.72,.40,.075),(-.5,.95,.41,.08),(.9,.8,.43,.10),(1.8,1.45,.39,.085),(2.8,1.0,.40,.085)):
        o=V(math.cos(a),math.sin(a)*.9,.08); x=V(-math.sin(a),math.cos(a),0); ax=unit(V(0,0,1)+.35*x); bx=unit(np.cross(o,ax)); c=o*R+V(0,0,z)
        ring=[tuple(c+o*.075+ax*math.cos(t)*w*1.75+bx*math.sin(t)*w)+(.052,) for t in np.linspace(0,2*math.pi,11)]; s.tube(np.array(ring),5,join=False,cap=False)
        b=s.W[3]; pts=[c+o*.085]+[c+o*.085+ax*math.cos(t)*w*1.75+bx*math.sin(t)*w for t in np.linspace(0,2*math.pi,10,endpoint=False)]
        s.W[0]+=pts; s.W[1]+=[(.5,.5)]*11; f=[[b,b+1+i,b+1+(i+1)%10] for i in range(10)]
        nn=np.cross(pts[1]-pts[0],pts[2]-pts[0]); s.W[2]+=f if nn.dot(o)>0 else [q[::-1] for q in f]; s.W[3]+=11; s.dark+=list(range(b,b+11))
    m=flare(0,1,1,0,.08,r)
    for p in([(-.85,.05,2.8,.20),(-1.25,.1,3.2,.17),(-1.4,.1,3.8,.13),(-1.5,.2,4.6,.08),(-1.5,.1,5.4,.04)],[(-.95,.05,2.9,.16),(-1.6,-.05,3.15,.13),(-2.2,-.2,3.6,.09),(-2.8,-.2,4.0,.05)],[(-.9,.05,2.85,.14),(-1.1,-.6,3.3,.11),(-1.2,-1.3,3.9,.07),(-1.2,-1.9,4.3,.04)],[(-.95,.05,3.0,.13),(-1.0,.8,3.4,.1),(-1.1,1.4,4.0,.07),(-1.1,1.9,4.4,.04)],
             [(.85,-.03,2.8,.20),(1.2,-.1,3.3,.17),(1.25,0,3.9,.13),(1.3,.1,4.8,.08),(1.3,.1,5.6,.04)],[(1.0,-.04,2.95,.15),(1.7,.1,3.25,.12),(2.3,.2,3.6,.09),(2.9,.2,3.9,.05)],[(.95,-.04,2.95,.13),(1.1,.7,3.4,.1),(1.2,1.4,4.0,.07),(1.2,1.9,4.4,.04)],[(.95,-.04,2.9,.13),(1.1,-.7,3.4,.1),(1.2,-1.4,3.9,.07),(1.2,-1.9,4.3,.04)]): s.tube(smooth(p,3),6,m)
    C=[]
    for sx,cx,top in((-1,-1.35,5.0),(1,1.3,5.15)):
        for i in range(34):
            z=1-1.65*(i+.5)/34; a=i*2.4+sx; q=math.sqrt(1-z*z); p=V(cx+q*math.cos(a)*1.55*(1.25 if math.cos(a)*sx>0 else .8),q*math.sin(a)*1.75,4.25+z*(2.1 if z>0 else 1.6))
            C.append(p+r.normal(0,.12,3))
    for c in C: s.branch_to(c,segs=3,up=.1)
    for c in C:
        low=max(0,(4.0-c[2])/1.5); s.puff(c,.42,15,.80,up=.95-1.2*low,w=.9,bend=.2,nup=.35,var=.09,warm=.03,inner=.0)
    for sx,cx in((-1,-1.4),(1,1.35)):
        for i in range(34):
            a=i*2.4; q=1.5*math.sqrt((i+.5)/34); o=V(math.cos(a),math.sin(a),0); p=V(cx,0,0)+o*q+V(0,0,4.35+1.75*math.sqrt(max(0,1-(q/1.75)**2))); s.card(p,o*.28*q+V(0,0,1)+r.normal(0,.12,3),r.uniform(1.0,1.45),i%4,.72,unit(o*.5+V(0,0,.9)+r.normal(0,.2,3)),.15,None,(1.06,1.06,1.04),2)
    s.crev=lambda X:np.where(X[:,2]<2.9,np.clip(.42+.75*(np.hypot(X[:,0]-np.sign(X[:,0])*np.clip(X[:,2]-1.9,0,1)*.9,X[:,1])-.12)/(.40+.8*np.exp(-np.maximum(X[:,2],0)/.25)),.3,1),1)
    return s,dict(k=.36,leaf_lo=.62)
def cypress():
    s=Tree('cypress',7,.6); r=s.r; s.zfork=1; s.centre=V(0,0,5); H=12.0
    s.tube(smooth([(0,0,-.3,.27),(0,0,.4,.25),(.02,0,1.2,.22),(0,0,3,.18),(0,0,7,.1),(0,0,11,.03)],3),9,flare(.35,.25,5,0,.05,r))
    prof=lambda z:1.16*np.interp((z-1.0)/(H-1),[0,.04,.12,.25,.4,.6,.8,.93,1],[.42,.74,.95,1.02,1.0,.84,.52,.2,.03])
    for i in range(9): a=i*2.4; s.tube(smooth([(0,0,.95+.03*i,.07),(math.cos(a)*.35,math.sin(a)*.35,1.3+.03*i,.05),(math.cos(a)*.7,math.sin(a)*.7,1.9,.03)],2),4,join=False)
    for z in np.arange(1.3,11.6,.42): s.puffs.append((0,0,z,prof(z)*.9+.05))
    zs=np.linspace(0,1,860)
    for i,t in enumerate(zs):
        z=1.0+(H-1.55)*(t**1.22); a=i*2.39996; R=prof(z+.35)*(1+.13*math.sin(3*a+z*1.3)+.08*math.sin(5*a-z*2.1))*r.uniform(.80,1.0); o=V(math.cos(a),math.sin(a),0); L=r.uniform(.8,1.2)*(1-.45*t)
        d=o*r.uniform(.12,.42)*(1-.4*t)+V(0,0,1)+r.normal(0,.06,3)
        k=r.uniform(.82,1.1); i0=len(s.L[0]); s.card(o*max(0,R-.28)+V(0,0,z-.1),d,L,r.randint(4),.95,unit(o*1+V(0,0,.35)+r.normal(0,.12,3)),.12,o+r.normal(0,.45,3),(k,k,k*.97))
        for q in range(i0,len(s.L[0])): n_,t_=s.L[3][q]; e=.5+.62*np.clip((s.L[0][q][2]-z+.1)/L,0,1); s.L[3][q]=(n_,tuple(v*e for v in t_))
    for i in range(7): a=i*2.4; s.card(V(math.cos(a)*.05,math.sin(a)*.05,H-1.25+.05*i),V(math.cos(a)*.08,math.sin(a)*.08,1),1.15,i%4,.36,unit(V(math.cos(a),math.sin(a),.4)))
    # dark inside, so no light shows through
    for i in range(70):
        z=1.35+9.2*(i/70); a=i*2.4; o=V(math.cos(a),math.sin(a),0); s.card(o*prof(z)*.35+V(0,0,z-.2),o*.1+V(0,0,1),1.6*(1-.4*i/70),i%4,1.1,o,0,o,(.35,.38,.35))
    return s,dict(k=.95,leaf_lo=.40)
def fig():
    s=Tree('fig',11,.7); r=s.r; s.zfork=1.3; s.centre=V(0,0,2.4)
    s.tube(smooth([(0,0,-.2,.25),(0,0,.3,.235),(.02,0,.8,.225),(.02,0,1.25,.25)],4),11,flare(.95,.2,5,.6,.045,r),cap=False)
    m=flare(0,1,1,0,.045,r)
    for p in([(0,0,1.0,.19),(-.28,.03,1.55,.17),(-.5,.06,2.1,.14),(-.6,.1,2.8,.10),(-.7,.1,3.7,.06)],[(.04,0,1.0,.19),(.35,-.03,1.6,.17),(.5,-.05,2.2,.14),(.6,-.1,2.9,.10),(.8,0,3.9,.06)],
             [(-.35,.03,1.7,.13),(-.9,-.05,2.0,.11),(-1.5,-.1,2.25,.08),(-2.2,-.1,2.6,.045)],[(.42,-.03,1.8,.13),(.95,.05,2.0,.11),(1.6,.1,2.3,.08),(2.3,.1,2.6,.045)],
             [(-.3,.03,1.6,.13),(-.35,-.6,2.0,.11),(-.5,-1.2,2.5,.08),(-.6,-1.8,2.9,.045)],[(.35,-.03,1.6,.13),(.4,.6,2.0,.11),(.5,1.2,2.5,.08),(.6,1.8,2.9,.045)],
             [(-.5,.06,2.1,.11),(-.8,.7,2.5,.09),(-1.2,1.3,2.9,.06),(-1.4,1.7,3.2,.04)],[(.5,-.05,2.2,.11),(.9,-.7,2.6,.09),(1.2,-1.3,2.9,.06),(1.5,-1.7,3.2,.04)]): s.tube(smooth(p,3),7,m)
    C=[]
    for i in range(40):
        z=1-1.22*(i+.5)/40; a=i*2.4; q=math.sqrt(max(0,1-z*z)); f=r.uniform(.80,1.0); C.append(V(q*math.cos(a)*2.75*f,q*math.sin(a)*2.55*f,2.75+z*(2.5 if z>0 else 2.2)*f))
    for c in C: s.branch_to(c,segs=4,up=.12,rmin=.02)
    for c in C: s.puff(c,.42,6,1.42,up=.35,w=1.08,bend=.28,seg=2,nup=.5,var=.1,warm=.04,inner=-.2)
    return s,dict(k=.45,leaf_lo=.52)
def carob():
    s=Tree('carob',13,.8); r=s.r; s.zfork=1.8; s.centre=V(0,0,3.0)
    s.tube(smooth([(0,0,-.2,.40),(0,0,.3,.36),(-.05,0,.8,.33),(.03,0,1.3,.33),(0,0,1.75,.36)],4),12,flare(1.05,.24,6,.4,.11,r),cap=False)
    m=flare(0,1,1,0,.08,r)
    for p in([(-.05,0,1.4,.27),(-.4,.05,2.1,.22),(-.6,.1,2.8,.17),(-.8,.1,3.7,.12),(-.9,.1,4.8,.06)],[(.05,0,1.4,.28),(.42,-.05,2.1,.22),(.65,-.1,2.8,.17),(.9,0,3.8,.12),(1.0,.1,4.9,.06)],
             [(-.45,.05,2.2,.17),(-1.1,0,2.55,.13),(-1.9,-.1,2.9,.09),(-2.7,-.1,3.3,.05)],[(.5,-.05,2.25,.17),(1.1,0,2.55,.13),(1.9,.1,2.95,.09),(2.7,.1,3.3,.05)],
             [(-.4,.05,2.1,.16),(-.5,-.8,2.6,.12),(-.7,-1.7,3.1,.08),(-.8,-2.4,3.5,.05)],[(.45,-.05,2.1,.16),(.5,.8,2.6,.12),(.7,1.7,3.1,.08),(.8,2.4,3.5,.05)],
             [(-.6,.1,2.8,.14),(-1.1,.9,3.3,.1),(-1.6,1.7,3.7,.06)],[(.65,-.1,2.8,.14),(1.1,-.9,3.3,.1),(1.6,-1.7,3.7,.06)]): s.tube(smooth(p,3),7,m)
    C=[]
    for i in range(78):
        z=1-1.42*(i+.5)/78; a=i*2.4; q=math.sqrt(max(0,1-z*z)); f=r.uniform(.86,1.02); C.append(V(q*math.cos(a)*3.15*f,q*math.sin(a)*2.95*f,3.55+z*(2.75 if z>0 else 2.6)*f))
    for i in range(12): a=i*2.4; C.append(V(1.6*math.cos(a),1.5*math.sin(a),3.9+r.uniform(-.4,.8)))
    for c in C: s.branch_to(c,segs=3,up=.12)
    for i,c in enumerate(C): s.puff(c,.6,19 if i<78 else 9,.78,up=.28,w=1.0,bend=.15,nup=.4,var=.12,warm=.04,inner=.0)
    return s,dict(k=.6,leaf_lo=.40)
ALL=dict(stone_pine=stone_pine,olive=olive,cypress=cypress,fig=fig,carob=carob)
if __name__=='__main__':
    only=sys.argv[sys.argv.index('--only')+1].split(',') if '--only' in sys.argv else list(ALL); L=[]
    for n in only: t,kw=ALL[n](); L.append(t.build(sys.argv[1],**kw))
    if len(only)==5: json.dump(L,open(HERE+'/../../../godot/data/kit_trees.json','w'),indent=1)
