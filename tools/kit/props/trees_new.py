"""Three more Mediterranean trees: lemon, Riviera date palm (Phoenix canariensis), oleander. Kept out of the game for now.
From the repo root:
  python3 tools/kit/props/trees_new_tex.py assets/textures godot/kit/props/trees_new
  python3 tools/kit/props/trees_new.py godot/kit/props/trees_new [--only lemon,palm]
Same method as trees.py, which this file imports and does not change (the five older trees come out the same).
Pivot: bottom centre on the ground, metres, +Z up in Blender. Nodes: Trunk, Leaves, LeavesFar. Shading baked in vertex colour.
The palm's fronds are bent strips with a V across (the leaflets rise from the midrib); its far copy is every frond again,
flat and in fewer pieces, instead of one card in three made bigger (bigger fronds would stick out). Notes: TREES.md."""
import sys, math, os, json, numpy as np, bpy
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import trees as T                                                     # the Tree class of the five; only read
V=T.V; unit=T.unit; smooth=T.smooth

class NewTree(T.Tree):
    def __init__(s,*a): super().__init__(*a); s.FL=None
    def puff2(s,c,rad,n,size,cells,up=.35,w=1.,flat=1.,bend=.1,seg=1,inner=.15,nup=.35,var=.1,warm=.05):
        """trees.py's puff, but the sheet's cell is drawn with the weights in cells (fruit or flowers in some cells only)"""
        s.puffs.append((*c,rad)); i0=len(s.L[0]); g=s.r.uniform(1-var,1+var); wm=s.r.uniform(-warm,warm)
        ga=math.pi*(3-5**.5); o=s.r.uniform(0,6); cw=np.array(cells,float); cw/=cw.sum()
        for i in range(n):
            z=1-2*(i+.5)/n; a=o+ga*i; q=math.sqrt(1-z*z); d=unit(V(q*math.cos(a),q*math.sin(a),z*flat)+s.r.normal(0,.16,3)+V(0,0,up))
            nr=unit(unit(d)*.75+unit(c-s.centre)*.6+V(0,0,nup)); k=s.r.uniform(.92,1.08)*g
            s.card(c+d*rad*inner,d,size*s.r.uniform(.85,1.15),int(s.r.choice(4,p=cw)),w,nr,bend*s.r.uniform(-1,1),None,(k*(1+wm),k,k*(1-wm)),seg)
        for q in range(i0,len(s.L[0])):
            h=(s.L[0][q]-c)/(size+rad*inner); e=.80+.34*max(-1,min(1,h[2]+.25*h.dot(unit(c-s.centre)))); nn,tt=s.L[3][q]; s.L[3][q]=(nn,tuple(v*e for v in tt))
    def strip(s,A,rows,cell,nrm,tint,card=True):
        """a bent strip of quads (rows of points across, base first) mapped onto one cell, both faces, same normals"""
        u0,v0=(cell%2)*.5,(cell//2)*.5; e=.004; m=len(rows[0]); nr=len(rows); b=A[4]; ns=[]
        for j,row in enumerate(rows):
            t=j/(nr-1)
            for k,p in enumerate(row):
                A[0].append(p); A[1].append((u0+e+(.5-2*e)*k/(m-1),1-(v0+(.5-e)*(1-t)+e*t))); A[3].append((nrm[j],tint[j]))
        cnt=nr*m
        for Q in (A[0],A[1],A[3]): Q+=Q[-cnt:]
        f0=len(A[2])
        for j in range(nr-1):
            for k in range(m-1):
                i=b+j*m+k; A[2].append([i,i+1,i+m+1,i+m]); i+=cnt; A[2].append([i,i+m,i+m+1,i+1])
        if card: s.cards.append((b,2*cnt,f0,len(A[2])-f0))
        A[4]+=2*cnt
    def build(s,out,leaf_lo=.42,k=.55):
        """trees.py's build, writing to kit/props/trees_new, and taking a hand-made far copy (s.FL) when there is one"""
        bpy.ops.wm.read_factory_settings(use_empty=True); root=bpy.data.objects.new(s.name,None); bpy.context.collection.objects.link(root); tris={}
        def mat(nm,col,nrm=None,alpha=False):
            m=bpy.data.materials.new(nm); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=.62 if alpha else .92
            if alpha: b.inputs['Specular IOR Level'].default_value=.3
            i=t.nodes.new('ShaderNodeTexImage'); i.image=bpy.data.images.load(f'{out}/{col}')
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
                N=np.zeros((len(vs),3)); X=np.array(vs); me.update()
                for p in me.polygons: N[list(p.vertices)]+=np.array(p.normal)*p.area
                key=np.round(X,5); _,inv=np.unique(key,axis=0,return_inverse=True); inv=inv.ravel(); Z=np.zeros((inv.max()+1,3)); np.add.at(Z,inv,N); nr=unit(Z[inv])
            me.normals_split_custom_set_from_vertices([tuple(q) for q in nr]); o=bpy.data.objects.new(nm,me); o.parent=root; bpy.context.collection.objects.link(o); tris[nm]=sum(len(p.vertices)-2 for p in me.polygons)
            return o
        X=np.array(s.W[0]); oc=s.occ(X,k*.8); g=np.clip(X[:,2]/.5,0,1); cv=s.crev(X) if hasattr(s,'crev') else 1
        c=(.36+.64*oc)*(.72+.28*g)*cv; mesh('Trunk',X,s.W[1],s.W[2],np.c_[c,c,c],mat('TreeBark_'+s.name,s.name+'_bark.jpg',s.name+'_bark_n.jpg'))
        def shade(X,L3,lohi=None):
            o=s.occ(X,k); lo,hi=lohi or (np.percentile(o,3),np.percentile(o,96)); o=np.clip((o-lo)/(hi-lo),0,1); tint=np.array([q[1] for q in L3])
            return np.clip((leaf_lo+(1.06-leaf_lo)*o)[:,None]*tint,0,1.25),(lo,hi)
        X=np.array(s.L[0]); col,lohi=shade(X,s.L[3])
        lv=mesh('Leaves',X,s.L[1],s.L[2],col,mat('TreeLeaf_'+s.name,s.name+'_leaf.png',alpha=True),[q[0] for q in s.L[3]])
        if s.FL is not None:
            FX=np.array(s.FL[0]); FC,_=shade(FX,s.FL[3],lohi); mesh('LeavesFar',FX,s.FL[1],s.FL[2],FC,lv.data.materials[0],[q[0] for q in s.FL[3]])
        else:   # as trees.py: one card in three, each 1.65 times as big about its own middle
            FX,FU,FF,FC,FN=[],[],[],[],[]
            for q,(v0,nv,f0,nf) in enumerate(s.cards):
                if q%3!=1: continue
                mid=X[v0:v0+nv].mean(0); d=len(FX)-v0; FX+=list(mid+(X[v0:v0+nv]-mid)*1.65); FU+=s.L[1][v0:v0+nv]; FC+=list(col[v0:v0+nv]); FN+=[w[0] for w in s.L[3][v0:v0+nv]]; FF+=[[i+d for i in f] for f in s.L[2][f0:f0+nf]]
            mesh('LeavesFar',FX,FU,FF,np.array(FC),lv.data.materials[0],FN)
        bpy.ops.export_scene.gltf(filepath=f'{out}/{s.name}.gltf',export_format='GLTF_SEPARATE',export_vertex_color='ACTIVE',export_yup=True,export_image_format='AUTO')
        A=np.vstack([s.W[0],s.L[0]]); d=dict(name=s.name,file=f'kit/props/trees_new/{s.name}.gltf',size_m=[round(float(v),1) for v in (A.max(0)-A.min(0))],triangles=tris,bin_kb=os.path.getsize(f'{out}/{s.name}.bin')//1024); print(d,flush=True); return d

def lemon():
    """Citrus limon in a garden: a short grey trunk, three or four limbs, a dense round crown about 4.8 m across, fruit among the leaves"""
    s=NewTree('lemon',21,.5); r=s.r; s.zfork=1.0; s.centre=V(0,0,3.0)
    s.tube(smooth([(0,0,-.15,.15),(0,0,.3,.12),(.03,0,.7,.115),(.02,0,1.0,.13)],3),8,T.flare(.5,.18,4,.3,.05,r),cap=False)
    m=T.flare(0,1,1,0,.06,r)
    for a,R,z in((.3,1.25,2.7),(2.4,1.3,2.6),(4.3,1.2,2.8),(1.4,.4,3.6)):
        o=V(math.cos(a),math.sin(a),0); s.tube(smooth([(0,0,.85,.1),tuple(o*R*.45+V(0,0,1.6))+(.075,),tuple(o*R+V(0,0,z))+(.045,)],3),6,m)
    C=[]
    for i in range(50):
        z=1-1.75*(i+.5)/50; a=i*2.4; q=math.sqrt(max(0,1-z*z)); f=r.uniform(.88,1.02); C.append(V(q*math.cos(a)*1.95*f,q*math.sin(a)*1.85*f,3.05+z*(1.75 if z>0 else 1.55)*f))
    for i in range(6): a=i*2.4; C.append(V(.8*math.cos(a),.8*math.sin(a),3.1+r.uniform(-.3,.6)))
    for i,c in enumerate(C):
        if c[2]<3.1 and i<50: s.branch_to(c-V(0,0,.1),segs=3,up=.1,n=2)
    for i,c in enumerate(C):
        low=np.clip((3.6-c[2])/2,0,1)                                    # more fruit low and outside, as in the picture
        s.puff2(c,.45,10 if i<50 else 6,.78,[.22+.12*low,.2+.1*low,.3,.28],up=.3,w=1.0,bend=.15,nup=.45,var=.10,warm=.03,inner=.0)
    return s,dict(k=.6,leaf_lo=.38)

def palm():
    """Phoenix canariensis: a thick trunk about 1 m across, covered in old leaf bases, under a crown of about 56 fronds 3-5 m long"""
    s=NewTree('palm',31,1.0); r=s.r; s.zfork=5.0; top=5.7; s.centre=V(0,0,top+.6)
    s.tube(smooth([(0,0,-.2,.66),(0,0,.4,.56),(.04,0,1.6,.5),(.06,.02,3.0,.48),(.03,.03,4.4,.5),(0,0,5.2,.56),(0,0,top-.3,.54),(0,0,top+.15,.42)],3),14,T.flare(.18,.35,7,0,.025,r))
    s.crev=lambda X:np.clip(.7+.3*(X[:,2]<top-.6)+.0,0,1)*(1-.25*np.clip((X[:,2]-(top-1.2))/1.2,0,1))
    n=62; ga=math.pi*(3-5**.5); FL=[[],[],[],[],0]; s.FL=FL; fr=[]
    for i in range(n):
        t=i/(n-1); a=ga*i*1.0+r.uniform(-.08,.08); o=V(math.cos(a),math.sin(a),0); x=V(-math.sin(a),math.cos(a),0)
        el=math.radians(74-100*t**.85+r.uniform(-6,6)); L=(2.9+2.2*math.sin(math.pi*min(1,.25+t*.9)))*r.uniform(.92,1.06)
        b=V(0,0,top+.15-.7*t)+o*(.18+.22*t); hmax=.6*L/4.5; old=t>.86
        fr.append((b,o,x,el,L,hmax,old,a)); s.puffs.append((*(b+(math.cos(el)*o+math.sin(el)*V(0,0,1))*L*.35),.55))
    s.puffs.append((0,0,top+.4,.9))
    for b,o,x,el,L,hmax,old,a in fr:
        for far,segs in((False,8),(True,4)):
            d=math.cos(el)*o+math.sin(el)*V(0,0,1); p=b.copy(); P=[p.copy()]; D=[d]; ds=L/segs; ang=el
            for j in range(segs):
                ang-=(.06+.16*math.cos(ang)*(.4+j/segs))*ds*(1.2 if el<0 else 1); d=math.cos(ang)*o+math.sin(ang)*V(0,0,1); p=p+d*ds; P.append(p.copy()); D.append(d)
            rows=[]; nrm=[]; tint=[]
            for j,(p,d) in enumerate(zip(P,D)):
                t=j/segs; hw=hmax*max(.1,math.sin(math.pi*(.06+.9*t))**.6)*(1-.3*t)*(1.12 if far else 1); mm=unit(np.cross(d,x))
                rows.append([p-x*hw+mm*hw*.6,p,p+x*hw+mm*hw*.6] if not far else [p-x*hw+mm*hw*.2,p+x*hw+mm*hw*.2])
                nrm.append(unit(mm*.8+o*.45+V(0,0,.3))); k=r.uniform(.95,1.05)*(.78+.3*t); tint.append((k*1.02,k,k*.97))
            s.strip(FL if far else s.L,rows,3 if old else int(r.randint(3)),nrm,tint,card=not far)
    return s,dict(k=.45,leaf_lo=.40)

def oleander():
    """Nerium oleander: a bush of a dozen stems from one root, opening like a vase into a rounded crown about 4 m high, pink flowers on top"""
    s=NewTree('oleander',41,.35); r=s.r; s.zfork=.4; s.centre=V(0,0,2.55)
    m=T.flare(0,1,1,0,.06,r)
    for i in range(12):
        a=i*2.4+r.uniform(-.2,.2); o=V(math.cos(a),math.sin(a),0); R1=r.uniform(.25,.55); R2=r.uniform(.7,1.3); h=r.uniform(.85,1.1)
        s.tube(smooth([tuple(o*.06+V(0,0,-.1))+(.045,),tuple(o*R1+V(0,0,.9*h))+(.038,),tuple(o*R2+V(0,0,1.9*h))+(.028,),tuple(o*R2*1.15+V(0,0,2.5*h))+(.018,)],2),5,m)
    C=[]
    for i in range(46):
        z=1-1.7*(i+.5)/46; a=i*2.4; q=math.sqrt(max(0,1-z*z)); f=r.uniform(.88,1.02); C.append(V(q*math.cos(a)*1.85*f,q*math.sin(a)*1.75*f,2.6+z*(1.35 if z>0 else 1.0)*f))
    for c in C:
        if c[2]<2.9: s.branch_to(c-V(0,0,.1),segs=3,up=.15,n=2)
    for c in C:
        hi=np.clip((c[2]-1.8)/1.8,0,1)                                   # flowers mostly on the upper half
        s.puff2(c,.45,12,.86,[.04+.34*hi,.04+.34*hi,.06+.18*hi,.86-.66*hi],up=.55,w=1.0,bend=.2,nup=.5,var=.10,warm=.03,inner=.0)
    return s,dict(k=.6,leaf_lo=.40)

ALL=dict(lemon=lemon,palm=palm,oleander=oleander)
if __name__=='__main__':
    only=sys.argv[sys.argv.index('--only')+1].split(',') if '--only' in sys.argv else list(ALL); L=[]
    for nm in only: t,kw=ALL[nm](); L.append(t.build(sys.argv[1],**kw))
    if len(only)==len(ALL): json.dump(L,open(os.path.join(sys.argv[1],'..','..','..','data','kit_trees_new.json'),'w'),indent=1)
