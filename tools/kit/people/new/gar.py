import sys;sys.path.insert(0,'/home/claude/w')
from body import *
import bpy,bmesh,math,time
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import scipy.sparse as sp
def reset(): 
    bpy.ops.wm.read_factory_settings(use_empty=True)
def mk(name,V,Fs,smooth=True):
    m=bpy.data.meshes.new(name);m.from_pydata([tuple(v) for v in V],[],[list(map(int,f)) for f in Fs]);m.update()
    if smooth:m.polygons.foreach_set('use_smooth',[True]*len(m.polygons))
    o=bpy.data.objects.new(name,m);bpy.context.scene.collection.objects.link(o);return o
def get(o,ev=False):
    if ev: o=o.evaluated_get(bpy.context.evaluated_depsgraph_get())
    m=o.data;V=np.empty(len(m.vertices)*3,np.float32);m.vertices.foreach_get('co',V);return V.reshape(-1,3).astype(float),[list(p.vertices) for p in m.polygons]
def compact(V,Fs,*att):
    u=np.unique(np.concatenate([np.array(f) for f in Fs]));mp=np.full(len(V),-1);mp[u]=np.arange(len(u))
    return (V[u],[[int(mp[i]) for i in f] for f in Fs])+tuple(a[u] for a in att)
def subdiv(V,Fs,n):
    o=mk('t',V,Fs);md=o.modifiers.new('s','SUBSURF');md.levels=n;md.boundary_smooth='PRESERVE_CORNERS' if 0 else 'ALL'
    r=get(o,True);bpy.data.objects.remove(o);return r
def cut(V,Fs,f):
    """keep where f>0, clean edge"""
    V=list(map(np.array,V));f=list(f);E={};out=[]
    def mid(a,b):
        k=(min(a,b),max(a,b))
        if k not in E:
            t=f[a]/(f[a]-f[b]);V.append(V[a]*(1-t)+V[b]*t);f.append(0);E[k]=len(V)-1
        return E[k]
    for p in Fs:
        s=[f[i]>0 for i in p]
        if all(s): out.append(p);continue
        if not any(s): continue
        q=[]
        for a,b in zip(p,p[1:]+p[:1]):
            if f[a]>0:q.append(a)
            if (f[a]>0)!=(f[b]>0):q.append(mid(a,b))
        if len(q)>=3:out.append(q)
    return compact(np.array(V),out)
def adj(n,Fs):
    I=[];J=[]
    for f in Fs:
        for a,b in zip(f,f[1:]+f[:1]): I+=[a,b];J+=[b,a]
    A=sp.csr_matrix((np.ones(len(I)),(I,J)),shape=(n,n));A.data[:]=1;return A
def smooth(V,Fs,it,lam=.5,mask=None,A=None):
    A=adj(len(V),Fs) if A is None else A;d=np.asarray(A.sum(1)).ravel();d[d==0]=1;D=sp.diags(1/d)@A;V=np.array(V,float)
    l=lam if mask is None else (lam*mask if V.ndim==1 else lam*mask[:,None])
    for _ in range(it): V+=l*(D@V-V)
    return V
def normals(V,Fs):
    N=np.zeros_like(V)
    for k in (3,4):
        P=np.array([f for f in Fs if len(f)==k])
        if len(P)==0: continue
        n=np.cross(V[P[:,2]]-V[P[:,0]],V[P[:,k-1]]-V[P[:,1]]) if k==4 else np.cross(V[P[:,1]]-V[P[:,0]],V[P[:,2]]-V[P[:,0]])
        for j in range(k): np.add.at(N,P[:,j],n)
    for f in Fs:
        if len(f)>4:
            n=np.cross(V[f[1]]-V[f[0]],V[f[2]]-V[f[0]])
            for i in f:N[i]+=n
    return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-12)
def tri(Fs): return [[f[0],f[i],f[i+1]] for f in Fs for i in range(1,len(f)-1)]
def loops(Fs):
    """ordered boundary loops"""
    c={}
    for f in Fs:
        for a,b in zip(f,f[1:]+f[:1]): c[(a,b)]=c.get((a,b),0)+1
    nx={b:a for (a,b) in c if (b,a) not in c};out=[]
    while nx:
        s=next(iter(nx));l=[];x=s
        while x in nx: y=nx.pop(x);l.append(x);x=y
        out.append(l)
    return out
def remesh(V,Fs,size):
    """even triangles by repeated split/collapse/flip/smooth, projected on the original; keeps edges"""
    o=mk('r',V,tri(Fs));bm=bmesh.new();bm.from_mesh(o.data);bpy.data.objects.remove(o)
    bv=BVHTree.FromBMesh(bm)
    for it in range(5):
        L=[e for e in bm.edges if e.calc_length()>size*1.35]
        bmesh.ops.subdivide_edges(bm,edges=L,cuts=1);bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>3])
        S=[e for e in bm.edges if e.calc_length()<size*.7 and not any(v.is_boundary for v in e.verts)]
        bmesh.ops.collapse(bm,edges=[e for i,e in enumerate(S) if i%3==it%3],uvs=False)
        bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>3])
        bmesh.ops.beautify_fill(bm,faces=bm.faces[:],edges=[e for e in bm.edges if not e.is_boundary])
        inn=[v for v in bm.verts if not v.is_boundary]
        for _ in range(3): bmesh.ops.smooth_vert(bm,verts=inn,factor=.5,use_axis_x=True,use_axis_y=True,use_axis_z=True)
        for v in inn:
            r=bv.find_nearest(v.co)
            if r[0]: v.co=r[0]
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
    m=bpy.data.meshes.new('q');bm.to_mesh(m);bm.free();o=bpy.data.objects.new('q',m);r=get(o);bpy.data.objects.remove(o);return r
def sweep(P,N,U,prof,closed=True):
    """profile [(out,up)...] swept along the loop P with outward N, up U"""
    n=len(P);k=len(prof);V=np.concatenate([P+N*a+U*b for a,b in prof]);F_=[]
    for j in range(k-1):
        for i in range(n if closed else n-1):
            i2=(i+1)%n;F_.append([j*n+i,j*n+i2,(j+1)*n+i2,(j+1)*n+i])
    return V,F_
def resample(P,n,closed=True):
    Q=np.vstack([P,P[:1]]) if closed else P;d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(Q,axis=0),axis=1))];t=np.linspace(0,d[-1],n,endpoint=not closed)
    return np.stack([np.interp(t,d,Q[:,i]) for i in range(3)],1)
def weights(B,V,Fs=None,sm=6,Vb=None):
    fs=tri([F[i] for i in bodyfaces]);Vb=B.V if Vb is None else Vb;bv=BVHTree.FromPolygons([tuple(v) for v in Vb],fs)
    W_=np.zeros((len(V),len(BN)))
    from mathutils.geometry import barycentric_transform as bt
    for i,v in enumerate(V):
        p,n,k,d=bv.find_nearest(Vector(v));a,b,c=fs[k]
        w=bt(p,Vector(Vb[a]),Vector(Vb[b]),Vector(Vb[c]),Vector((1,0,0)),Vector((0,1,0)),Vector((0,0,1)))
        W_[i]=WM[a]*w[0]+WM[b]*w[1]+WM[c]*w[2]
    if Fs is not None and sm: W_=smooth(W_,Fs,sm)
    W_=np.clip(W_,0,None);return W_/W_.sum(1,keepdims=True)
def cloth(V0,Fs,rest,pin,colliders,frames=70,thick=.004,bend=.5,tens=15,selfc=True,quality=7,mass=.25,grav=1,shear=5,air=1,pinstiff=1.0,ofric=8):
    S=bpy.context.scene;S.frame_start=1;S.frame_end=frames;S.gravity=(0,0,-9.81*grav);obs=[]
    for Vc,Fc in colliders:
        c=mk('col',Vc,Fc);md=c.modifiers.new('c','COLLISION');c.collision.thickness_outer=thick;c.collision.cloth_friction=ofric;c.collision.damping=.8;c.collision.use_culling=False;obs.append(c)
    o=mk('cl',V0,Fs);o.shape_key_add(name='B');k=o.shape_key_add(name='R');k.data.foreach_set('co',np.asarray(rest,np.float32).ravel());k.value=0
    g=o.vertex_groups.new(name='pin')
    for i,w in enumerate(pin):
        if w>0:g.add([i],float(w),'REPLACE')
    md=o.modifiers.new('cloth','CLOTH');s=md.settings;s.quality=quality;s.mass=mass;s.tension_stiffness=s.compression_stiffness=tens;s.shear_stiffness=shear;s.bending_stiffness=bend;s.bending_model='ANGULAR'
    s.tension_damping=s.compression_damping=8;s.shear_damping=8;s.bending_damping=.5;s.air_damping=air
    s.rest_shape_key=k;s.vertex_group_mass='pin';s.pin_stiffness=pinstiff
    cs=md.collision_settings;cs.use_collision=True;cs.distance_min=thick;cs.collision_quality=3;cs.use_self_collision=selfc;cs.self_distance_min=thick*.6
    md.point_cache.frame_start=1;md.point_cache.frame_end=frames;t=time.time()
    for f in range(1,frames+1): S.frame_set(f)
    V,_=get(o,True);print('cloth %d verts %.0fs'%(len(V0),time.time()-t),'move',np.abs(V-V0).max())
    bpy.data.objects.remove(o);[bpy.data.objects.remove(c) for c in obs];return V
def clay(objs,path,cams,res=(600,900),samples=16):
    S=bpy.context.scene;S.render.engine='CYCLES';S.cycles.samples=samples;S.cycles.use_denoising=True
    if not S.world:
        w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.35,.38,.42,1)
        l=bpy.data.lights.new('l','SUN');l.energy=3.5;l.angle=.05;o=bpy.data.objects.new('l',l);o.rotation_euler=(.9,.1,.7);S.collection.objects.link(o)
        c=bpy.data.cameras.new('c');c.type='ORTHO';o=bpy.data.objects.new('cam',c);S.collection.objects.link(o);S.camera=o
        S.view_settings.view_transform='Standard'
    S.render.resolution_x,S.render.resolution_y=res;co=S.camera;fs=[]
    for i,(x,z,a,sc,*el) in enumerate(cams):
        e=el[0] if el else 0
        co.data.ortho_scale=sc;co.location=(x+math.sin(a)*4*math.cos(e),-math.cos(a)*4*math.cos(e),z+4*math.sin(e));co.rotation_euler=(math.pi/2-e,0,a);S.render.filepath=f'/tmp/_c{i}.png';bpy.ops.render.render(write_still=True);fs.append(S.render.filepath)
    import subprocess;subprocess.run(['convert',*fs,'+append',path])
