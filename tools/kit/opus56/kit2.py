import sys,random;sys.path.insert(0,'.')
from lib import *
import lib
def coll():return bpy.context.scene.collection.objects
class Mt:
    """small helper for writing procedural materials as code"""
    def __init__(s,name,attr=None):
        s.m=bpy.data.materials.new(name);s.m.use_nodes=True;s.N=s.m.node_tree.nodes;s.lk=s.m.node_tree.links;s.P=s.N['Principled BSDF']
        s.geo=s.nd('ShaderNodeNewGeometry');s.pos=s.geo.outputs['Position'];s.nor=s.geo.outputs['Normal']
        s.co=s.nd('ShaderNodeAttribute',attribute_name=attr).outputs['Vector'] if attr else s.pos
        s.x,s.y,s.z=s.sep(s.pos);s.nx,s.ny,s.nz=s.sep(s.nor)
    def nd(s,ty,**k):
        x=s.N.new(ty)
        for a,b in k.items():
            if a[0]=='_':x.inputs[a[1:].replace('_',' ')].default_value=b
            else:setattr(x,a,b)
        return x
    def sep(s,v):
        x=s.nd('ShaderNodeSeparateXYZ');s.lk.new(v,x.inputs[0]);return x.outputs
    def f(s,op,a,b=None):
        x=s.nd('ShaderNodeMath',operation=op)
        for i,v in enumerate((a,b)):
            if v is None:continue
            if hasattr(v,'is_output'):s.lk.new(v,x.inputs[i])
            else:x.inputs[i].default_value=v
        return x.outputs[0]
    def mul(s,*a):
        r=a[0]
        for b in a[1:]:r=s.f('MULTIPLY',r,b)
        return r
    def add(s,*a):
        r=a[0]
        for b in a[1:]:r=s.f('ADD',r,b)
        return r
    def sub(s,a,b):return s.f('SUBTRACT',a,b)
    def mp(s,v,a,b,c=0,d=1):
        x=s.nd('ShaderNodeMapRange',interpolation_type='SMOOTHSTEP',_From_Min=a,_From_Max=b,_To_Min=c,_To_Max=d);s.lk.new(v,x.inputs[0]);return x.outputs[0]
    def mix(s,t,a,b):
        x=s.nd('ShaderNodeMix',data_type='RGBA')
        for so,v in((x.inputs[0],t),(x.inputs[6],a),(x.inputs[7],b)):
            if hasattr(v,'is_output'):s.lk.new(v,so)
            elif isinstance(v,tuple):so.default_value=(*v,1)
            else:so.default_value=v
        return x.outputs[2]
    def n(s,scale,det=4,rough=.6,sc=(1,1,1),dist=0,co=None):
        v=s.nd('ShaderNodeVectorMath',operation='MULTIPLY');s.lk.new(co or s.co,v.inputs[0]);v.inputs[1].default_value=sc
        t=s.nd('ShaderNodeTexNoise',_Scale=scale,_Detail=det,_Roughness=rough,_Distortion=dist);s.lk.new(v.outputs[0],t.inputs['Vector']);return t.outputs[0]
    def ao(s,c,dist=.12,lo=.2,dark=(.022,.016,.011)):
        a=s.nd('ShaderNodeAmbientOcclusion',samples=12,_Distance=dist).outputs['AO'];return s.mix(s.add(s.mul(a,1-lo),lo),dark,c)
    def bevel(s,r=.0035):
        b=s.nd('ShaderNodeBevel',samples=6,_Radius=r).outputs[0]
        d=s.nd('ShaderNodeVectorMath',operation='DOT_PRODUCT');s.lk.new(b,d.inputs[0]);s.lk.new(s.nor,d.inputs[1]);return b,s.mp(d.outputs['Value'],.995,.90)
    def done(s,c,h=None,dist=.002,rough=.85,nrm=None):
        s.lk.new(c,s.P.inputs['Base Color'])
        if hasattr(rough,'is_output'):s.lk.new(rough,s.P.inputs['Roughness'])
        else:s.P.inputs['Roughness'].default_value=rough
        if h is not None:
            b=s.nd('ShaderNodeBump',_Distance=dist,_Strength=1.);s.lk.new(h,b.inputs['Height'])
            if nrm:s.lk.new(nrm,b.inputs['Normal'])
            s.lk.new(b.outputs[0],s.P.inputs['Normal'])
        elif nrm:s.lk.new(nrm,s.P.inputs['Normal'])
        return s.m
def wood(name='w',dark=(.20,.115,.055),light=(.50,.335,.19),grey=.62,aod=.09,bev=True,extra=None,bump=.0022,rough=.82):
    s=Mt(name,'loc')
    gr=s.n(1,4,.6,(5,170,170),.6);fine=s.n(1,2,.6,(14,650,650));blot=s.n(1,4,.6,(9,18,18));worm=s.n(1,2,.6,(3.5,34,34),1.2)
    ring=s.mp(s.f('PINGPONG',s.mul(worm,9.),.5),0,.34)
    c=s.mix(s.mp(gr,.3,.7),dark,light);c=s.mix(s.mul(s.sub(1.,ring),.5),c,tuple(v*.8 for v in dark))
    ids=s.nd('ShaderNodeAttribute',attribute_name='pid').outputs['Fac']
    c=s.mix(s.mul(ids,.42),c,tuple(v*.75 for v in dark))
    c=s.mix(s.mp(blot,.42,.72,0,grey),c,(.40,.355,.29));c=s.mix(s.mp(fine,.62,.75,0,.55),c,(.10,.06,.035))
    nr=None;e=None
    if bev:
        nr,e=s.bevel();c=s.mix(s.mul(e,.42),c,(.58,.44,.28))
    h=s.add(s.mul(gr,.6),s.mul(fine,.35))
    if extra:c,h=extra(s,c,h,dict(gr=gr,blot=blot,e=e))
    return s.done(s.ao(c,aod),h,bump,rough,nr)
def nailmask(s,pts):
    k=None
    for q in pts:
        a=s.nd('ShaderNodeVectorMath',operation='SUBTRACT');s.lk.new(s.pos,a.inputs[0]);a.inputs[1].default_value=q
        l=s.nd('ShaderNodeVectorMath',operation='LENGTH');s.lk.new(a.outputs[0],l.inputs[0]);k=l.outputs['Value'] if k is None else s.f('MINIMUM',k,l.outputs['Value'])
    return k
def stone(name='st',moss=.12,lichen=.75,tool=.4,aod=.2,extra=None,bump=.0055):
    s=Mt(name)
    big=s.n(2.2,3);med=s.n(9,6,.65);fin=s.n(70,4,.7);spk=s.n(190,2);vein=s.n(3.2,4,.55,(1,1,2.5),1.4);li=s.n(17,5,.7)
    c=s.mix(s.mp(big,.35,.65),(.165,.145,.118),(.36,.315,.245));c=s.mix(s.mp(med,.38,.68,0,.6),c,(.45,.395,.305))
    c=s.mix(s.mp(fin,.55,.72,0,.45),c,(.13,.12,.105));c=s.mix(s.mp(spk,.62,.72,0,.35),c,(.60,.56,.48))
    c=s.mix(s.mp(s.f('ABSOLUTE',s.sub(vein,.5)),.007,0,0,.22),c,(.62,.57,.48))
    pt=s.geo.outputs['Pointiness'];c=s.mix(s.mp(pt,.515,.57,0,.6),c,(.62,.575,.49));c=s.mix(s.mp(pt,.488,.44,0,.75),c,(.075,.068,.055))
    up=s.mp(s.nz,.2,.8)
    c=s.mix(s.mul(s.mp(li,.585,.64),s.add(s.mul(up,.75),.12),s.mp(s.z,moss*1.2,moss*3),lichen),c,(.46,.33,.10))
    c=s.mix(s.mul(s.mp(s.n(13,5,.7,(1.3,1.1,1)),.60,.66),s.add(s.mul(up,.6),.3),lichen*.8),c,(.62,.62,.55))
    damp=s.mp(s.add(s.z,s.mul(s.sub(med,.5),.35)),moss*1.7,moss*.1);c=s.mix(s.mul(damp,.62),c,(.075,.078,.05))
    ms=s.mul(s.mp(s.add(s.z,s.mul(s.sub(li,.5),.55)),moss*1.2,moss*.35),s.mp(li,.40,.55));c=s.mix(s.mul(ms,.85),c,(.085,.125,.03))
    al=s.add(s.x,s.y,s.mul(s.z,.62));co=s.nd('ShaderNodeCombineXYZ');s.lk.new(al,co.inputs[0]);s.lk.new(s.mul(s.z,.18),co.inputs[1])
    w=s.nd('ShaderNodeTexWave',_Scale=17.,_Distortion=5.,_Detail=2.,_Detail_Scale=2.2);s.lk.new(co.outputs[0],w.inputs['Vector'])
    t=s.mul(s.f('POWER',w.outputs['Fac'],1.6),s.mp(s.nz,.6,.25),s.mp(med,.40,.62))
    h=s.add(s.mul(t,tool),s.mul(fin,.42),s.mul(med,.7));r=.88
    if extra:c,h,r=extra(s,c,h,dict(med=med,li=li))
    return s.done(s.ao(c,aod),h,bump,r)
def iron(name='ir'):
    s=Mt(name);c=s.mix(s.mp(s.n(38,5,.7),.42,.68),(.040,.037,.035),(.15,.062,.028));return s.done(s.ao(c,.05,.3),s.n(90,3),.0018,.55)
# ------------------------------------------------------------------ meshes
def grid(name,P,closed=True,loc=None,pid=None,cap=False,flip=False):
    """rows of points; rows go up, columns go anticlockwise. loc(i,j,di,dj)-> wood coordinate"""
    P=np.asarray(P,np.float32);R,N=P.shape[:2];M_=N if closed else N-1
    i,j=np.mgrid[0:R-1,0:M_];i=i.ravel();j=j.ravel();k=(j+1)%N
    f=np.stack([i*N+j,i*N+k,(i+1)*N+k,(i+1)*N+j],1)
    fs=[tuple(x) for x in (f[:,::-1] if flip else f).tolist()]
    if cap:fs.append(tuple((R-1)*N+q for q in range(N)));fs.append(tuple(range(N))[::-1])
    o=mk(name,P.reshape(-1,3).tolist(),fs)
    if loc is not None:
        L=np.zeros((sum(len(q) for q in fs),3),np.float32);l=np.stack([loc(i,j,0,0),loc(i,j,0,1),loc(i,j,1,1),loc(i,j,1,0)],1)
        if flip:l=l[:,::-1]
        L[:len(i)*4]=l.reshape(-1,3);setattr_(o,'loc',L)
        q=np.zeros(len(L),np.float32);q[:len(i)*4]=np.repeat(pid(i,j),4);setattr_(o,'pid',q)
    return o
def setattr_(o,n,a):
    if a.ndim==2:x=o.data.attributes.new(n,'FLOAT_VECTOR','CORNER');x.data.foreach_set('vector',a.astype(np.float32).ravel())
    else:x=o.data.attributes.new(n,'FLOAT','CORNER');x.data.foreach_set('value',a.astype(np.float32).ravel())
def lathe(name,prof,seg,rf=None,closed_top=False,**k):
    pr=np.asarray(prof,np.float32);a=np.arange(seg)*2*np.pi/seg;r=np.repeat(pr[:,:1],seg,1);z=np.repeat(pr[:,1:],seg,1)
    if rf:r,z=rf(r,z,np.repeat(a[None],len(pr),0))
    return grid(name,np.dstack([r*np.cos(a),r*np.sin(a),z]),**k)
def dens(prof,n):
    """resample a profile smoothly to n points"""
    p=np.asarray(prof,float);d=np.r_[0,np.cumsum(np.hypot(*np.diff(p,axis=0).T))];t=np.linspace(0,d[-1],n)
    q=np.c_[np.interp(t,d,p[:,0]),np.interp(t,d,p[:,1])];return q
def smooth(q,k):
    for _ in range(k):q[1:-1]=(q[:-2]+2*q[1:-1]+q[2:])/4
    return q
def planks(name,boxes,rng,seg_len=.3,bev=0):
    vs=[];fs=[];loc=[];pid=[]
    for bi,(c,(l,w,h),(a,b,d),pa,jit,bow) in enumerate(boxes):
        a,b,d=Vector(a),Vector(b),Vector(d);c=Vector(c)
        if a.cross(b).dot(d)<0:d=-d
        seg=3 if l>seg_len else 1;base=len(vs);tw=rng.uniform(-1,1);bw=rng.uniform(-1,1)*bow;ident=rng.random()
        sec=[(-1,-1),(1,-1),(1,1),(-1,1)];jj=[(rng.uniform(-jit,jit),rng.uniform(-jit,jit)) for _ in sec]
        for i in range(seg+1):
            f=i/seg*2-1
            for k,(p,q) in enumerate(sec):
                vs.append(c+a*(f*l/2+jj[k][0]*.8*(i in(0,seg)))+b*(p*w/2+jj[k][0]+rng.uniform(-jit,jit)*.4)+d*(q*h/2+bw*(1-f*f)*(l>seg_len)+tw*p*f*.0012))
        off=(bi*3.7,bi*1.9,bi*5.3);L=lambda i,k:((i/seg-.5)*l+off[0],sec[k][0]*w/2+off[1],sec[k][1]*h/2+off[2])
        for k in range(4):
            m=(k+1)%4
            for i in range(seg):fs.append((base+i*4+k,base+i*4+m,base+(i+1)*4+m,base+(i+1)*4+k));loc+=[L(i,k),L(i,m),L(i+1,m),L(i+1,k)]
        fs.append(tuple(base+k for k in range(4))[::-1]);loc+=[L(0,k) for k in range(4)][::-1]
        fs.append(tuple(base+seg*4+k for k in range(4)));loc+=[L(seg,k) for k in range(4)]
        pid+=[ident]*(len(loc)-len(pid))
    o=mk(name,vs,fs,smooth=False);setattr_(o,'loc',np.array(loc,np.float32));setattr_(o,'pid',np.array(pid,np.float32));return o
def block(name,sx,sy,z0,z1,seg,taper=0,rc=.028,e=.02,bottom=False):
    hx,hy=sx/2,sy/2;nx,ny=seg
    def ring(ix,iy,z,rc):
        r=[]
        for (ax,ay,bx,by,m) in((-1,-1,1,-1,nx),(1,-1,1,1,ny),(1,1,-1,1,nx),(-1,1,-1,-1,ny)):
            for k in range(m):f=k/m;r.append(Vector(((ax+(bx-ax)*f)*ix,(ay+(by-ay)*f)*iy,z)))
        out=[];n=len(r);cs={0,nx,nx+ny,2*nx+ny}
        for i,q in enumerate(r):
            if i in cs:a,b=r[i-1],r[(i+1)%n];out+=[q+(a-q).normalized()*rc,q+(b-q).normalized()*rc]
            else:out.append(q)
        return out
    H=z1-z0;lv=[0,.33,.66] if H>.2 else [0]
    R=[ring(hx-e*bottom,hy-e*bottom,z0,rc)]+([ring(hx,hy,z0+e,rc)] if bottom else [])
    for d in lv[1:]:R.append(ring(hx-taper*d,hy-taper*d,z0+H*d,rc))
    R+=[ring(hx-taper,hy-taper,z1-e,rc),ring(hx-taper-e,hy-taper-e,z1,rc*.8)]
    n=len(R[0]);vs=[tuple(p) for r in R for p in r];fs=[(i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k) for i in range(len(R)-1) for k in range(n)]
    fs.append(tuple((len(R)-1)*n+k for k in range(n)))
    if bottom:fs.append(tuple(range(n))[::-1])
    return mk(name,vs,fs)
def nzv(p,s,o=0):return noise.noise(Vector((p.x*s+o,p.y*s+o*1.7,p.z*s-o)))
def carve(lo,fn,lv=5,sm=14):
    """fine copy of a coarse block; fn(point,normal,fine) moves the stone"""
    hi=dup(lo);act(hi)
    m=hi.modifiers.new('a','SUBSURF');m.subdivision_type='SIMPLE';m.levels=lv;bpy.ops.object.modifier_apply(modifier='a')
    m=hi.modifiers.new('b','SMOOTH');m.iterations=sm;bpy.ops.object.modifier_apply(modifier='b')
    for ob,fi in((lo,False),(hi,True)):
        d=[(v.co.copy(),v.normal.copy()) for v in ob.data.vertices]
        for v,(a,b) in zip(ob.data.vertices,d):v.co=fn(a,b,fi)
        ob.data.update()
    return hi
def chips(p,n,k=1.):
    c=max(0,nzv(p,11,2)-.22)*.05*(1 if max(abs(n.x),abs(n.y),abs(n.z))<.96 else .12);return(-c+.0024*nzv(p,24,5)+.0012*nzv(p,60,9))*k
def act(o):
    bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
def dup(o,data=True):
    q=o.copy()
    if data:q.data=o.data.copy()
    coll().link(q);return q
def move(o,loc=(0,0,0),rot=(0,0,0),sc=(1,1,1)):
    from mathutils import Euler
    m=Matrix.Translation(loc)@Euler([math.radians(a) for a in rot]).to_matrix().to_4x4()@Matrix.Diagonal((*sc,1));o.data.transform(m);o.data.update();return o
def setm(o,m):o.data.materials.clear();o.data.materials.append(m);return o
def smartuv(lo,margin=.005,ang=58,weight=.2):
    while lo.data.uv_layers:lo.data.uv_layers.remove(lo.data.uv_layers[0])
    lo.data.uv_layers.new(name='UVMap');act(lo);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(ang),island_margin=margin,area_weight=weight,scale_to_bounds=False)
    bpy.ops.uv.select_all(action='SELECT');bpy.ops.uv.pack_islands(rotate=True,margin=margin);bpy.ops.object.mode_set(mode='OBJECT')
def bakeout(lo,his,name,slot,S=1024,extr=.02,ground=True,uv=True,rough=True,rv=.85,margin=.005,spp=4,q=90,dbl=False,ang=58):
    if uv:smartuv(lo,margin,ang)
    gr=mk('gr',[(-4,-4,0),(4,-4,0),(4,4,0),(-4,4,0)],[(0,1,2,3)]) if ground else None
    if his:setm(lo,Mt('x').m)
    a=(his or [],lo,S,None,extr)
    nn=bake('NORMAL',*a,spp);cc=bake('DIFFUSE',*a,spp);rr=bake('ROUGHNESS',*a,1) if rough else None
    if gr:bpy.data.objects.remove(gr)
    miss=nn.sum(-1)<.25;bad=cv2.dilate((miss|((nn[...,2]<.60)&~miss)).astype(np.uint8),np.ones((3,3),np.uint8))
    nn[miss]=(.5,.5,1);inp=lambda a,b,r:cv2.inpaint((np.clip(a,0,1)*255).astype(np.uint8),b,r,cv2.INPAINT_TELEA).astype(np.float32)/255
    if his:
        nn=inp(nn,bad,4);cb=cv2.dilate((cc.max(-1)<.05).astype(np.uint8),np.ones((3,3),np.uint8));cc=inp(cc,cb,3)
    save(f'tex/{name}_c.jpg',cc,q);save(f'tex/{name}_n.jpg',nn,88)
    rp=None
    if rough:rr[miss]=rv;rp=f'tex/{name}_r.jpg';save(rp,cv2.resize(rr,(S//2,S//2),interpolation=cv2.INTER_AREA),85)
    m=imat(slot,f'tex/{name}_c.jpg',rough=rp,normal=f'tex/{name}_n.jpg',rv=rv,dbl=dbl);setm(lo,m)
    for a in('loc','pid'):
        if a in lo.data.attributes:lo.data.attributes.remove(lo.data.attributes[a])
    return m
def split(lo,name,keep):
    """copy of lo with only the faces whose index is in keep"""
    q=dup(lo);q.name=name;bm=bmesh.new();bm.from_mesh(q.data);bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.index not in keep],context='FACES');bm.to_mesh(q.data);bm.free();return q
def empty(n,ch=()):
    e=bpy.data.objects.new(n,None);coll().link(e)
    for c in ch:c.parent=e
    return e
def link(o,name,par=None,mat=None):
    q=bpy.data.objects.new(name,o.data);coll().link(q);q.parent=par
    if mat is not None:q.matrix_local=mat
    return q
def vao(objs,dist=.12,lo=.25,samples=48,ground=True):
    """contact shading into vertex colours, for pieces that share a repeating texture"""
    gr=mk('gr',[(-4,-4,0),(4,-4,0),(4,4,0),(-4,4,0)],[(0,1,2,3)]) if ground else None
    sc=bpy.context.scene;sc.world.light_settings.distance=dist;sc.cycles.samples=samples
    for o in objs:
        ca=o.data.color_attributes.get('Col') or o.data.color_attributes.new('Col','FLOAT_COLOR','CORNER');o.data.color_attributes.active_color=ca;act(o)
        tint=np.empty(len(ca.data)*4,np.float32);ca.data.foreach_get('color',tint)
        had=o.get('tinted',False)
        bpy.ops.object.bake(type='AO',target='VERTEX_COLORS')
        a=np.empty(len(ca.data)*4,np.float32);ca.data.foreach_get('color',a);a=a.reshape(-1,4)
        # smooth over the corners that share a vertex
        vi=np.empty(len(o.data.loops),np.int32);o.data.loops.foreach_get('vertex_index',vi);s=np.bincount(vi,a[:,0],len(o.data.vertices))/np.maximum(1,np.bincount(vi,minlength=len(o.data.vertices)))
        a[:,:3]=np.clip(lo+(1.05-lo)*s[vi]**.9,0,1)[:,None]
        if had:a[:,:3]*=tint.reshape(-1,4)[:,:3]
        a[:,3]=1;ca.data.foreach_set('color',a.ravel())
        for m in o.data.materials:
            t=m.node_tree
            if any(n.type=='VERTEX_COLOR' for n in t.nodes):continue
            p=t.nodes['Principled BSDF'];so=p.inputs['Base Color'];v=t.nodes.new('ShaderNodeVertexColor');v.layer_name='Col';x=t.nodes.new('ShaderNodeMix');x.data_type='RGBA';x.blend_type='MULTIPLY';x.inputs[0].default_value=1
            (t.links.new(so.links[0].from_socket,x.inputs[6]) if so.links else setattr(x.inputs[6],'default_value',so.default_value));t.links.new(v.outputs[0],x.inputs[7]);t.links.new(x.outputs[2],so)
    if gr:bpy.data.objects.remove(gr)
def rb(o,ty,sh,mass=.15,fr=.5):
    act(o);bpy.ops.rigidbody.object_add(type=ty);r=o.rigid_body;r.collision_shape=sh;r.friction=fr;r.use_margin=True;r.collision_margin=.0008;r.restitution=0
    if ty=='ACTIVE':r.mass=mass;r.linear_damping=.3;r.angular_damping=.5
def simulate(F,passive,frames=180):
    s=bpy.context.scene;w=s.rigidbody_world;w.substeps_per_frame=12;w.solver_iterations=30;s.frame_end=frames;w.point_cache.frame_end=frames
    for f in range(1,frames+1):s.frame_set(f)
    dg=bpy.context.evaluated_depsgraph_get();ms=[o.evaluated_get(dg).matrix_world.copy() for o in F]
    for o,m in zip(F,ms):
        act(o);bpy.ops.rigidbody.object_remove();o.matrix_world=Matrix();o.data.transform(m);o.data.update()
    for o in passive:bpy.data.objects.remove(o)
    s.frame_set(1);return ms
def rope_tex():
    """repeating three-strand rope: u along (one third of a twist), v around"""
    n=512;v,u=np.mgrid[0:n,0:n].astype(np.float32)/n
    ph=(3*v+u)%1;x=ph-.5;h=np.sqrt(np.clip(1-(x*2)**2,0,1));yarn=.5+.5*np.sin(2*np.pi*(9*x*1.0-u*6+v*0));fib=fbm(n,40,40,1,3)
    c=mix(np.broadcast_to(np.array([.36,.26,.155],np.float32),(n,n,3)),[.74,.61,.42],np.clip(h*.85+(yarn-.5)*.30+(fib-.5)*.5,0,1));c*=(.45+.55*ss(.0,.55,h))[...,None]
    H=h+.10*yarn+.10*fib;hs=np.pad(H,8,mode='wrap');gx=cv2.Sobel(hs,cv2.CV_32F,1,0)[8:-8,8:-8]*3.2;gy=cv2.Sobel(hs,cv2.CV_32F,0,1)[8:-8,8:-8]*3.2
    nr=np.dstack([-gx,-gy,np.ones_like(H)]);nr/=np.linalg.norm(nr,axis=2,keepdims=True)
    r=lambda a:cv2.resize(a.astype(np.float32),(256,256),interpolation=cv2.INTER_AREA)
    save('tex/Rope_c.jpg',r(c),90);save('tex/Rope_n.jpg',r(nr*.5+.5),90);return imat('RopeTwist','tex/Rope_c.jpg',normal='tex/Rope_n.jpg',rv=.92)
def rope(name,pts,rad,seg=6,mat=None):
    pts=[Vector(p) for p in pts];d=[0]
    for a,b in zip(pts,pts[1:]):d.append(d[-1]+(b-a).length)
    L=d[-1];rep=max(1,round(L/(rad*2.5)))
    vs,fs,uv=sweep(pts,rad,seg);n=len(pts);k=0
    for i in range(n-1):                      # true length along the rope
        for j in range(seg):
            for q,(x,y) in enumerate(((i,j),(i,j+1),(i+1,j+1),(i+1,j))):uv[k]=(d[x]/L*rep,y/seg);k+=1
    o=mk(name,vs,fs,uv);setm(o,mat);return o
def lift(P,seed,amp):
    r=np.random.default_rng(seed);return P
def finish(roots,path):
    bpy.context.view_layer.update();export(roots,path)
    ms={o.data.name:o.data for o in bpy.data.objects if o.type=='MESH'}
    for r in roots:
        t=0;st=[r]
        while st:
            o=st.pop();st+=list(o.children)
            if o.type=='MESH':t+=tris(o)
        print('OUT',os.path.basename(path),r.name,t,'tris',round(os.path.getsize(path)/1e6,2),'MB')
