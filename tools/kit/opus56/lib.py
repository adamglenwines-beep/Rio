import bpy,bmesh,numpy as np,math,os
from mathutils import Vector,Matrix,noise
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.device='CPU'
    w=bpy.data.worlds.new('w');s.world=w;w.use_nodes=True
def gridmesh(name,P,uvv=(0,1),ucols=None,vrows=None):
    R,N=P.shape[:2]
    vs=P.reshape(-1,3).tolist();fs=[];uv=[]
    U=(np.arange(N+1)/N) if ucols is None else ucols
    Vv=(np.arange(R)/(R-1)) if vrows is None else vrows
    Vv=uvv[0]+(uvv[1]-uvv[0])*np.asarray(Vv)
    for i in range(R-1):
        for j in range(N):
            k=(j+1)%N;fs.append((i*N+j,i*N+k,(i+1)*N+k,(i+1)*N+j)[::-1])
            uv+=[(U[j],Vv[i]),(U[j+1],Vv[i]),(U[j+1],Vv[i+1]),(U[j],Vv[i+1])][::-1]
    return mk(name,vs,fs,uv)
def mk(name,vs,fs,uv=None,smooth=True):
    me=bpy.data.meshes.new(name);me.from_pydata(vs,[],fs);me.update()
    if uv is not None:
        l=me.uv_layers.new(name='UVMap');l.data.foreach_set('uv',np.array(uv,np.float32).ravel())
    me.polygons.foreach_set('use_smooth',[smooth]*len(me.polygons))
    o=bpy.data.objects.new(name,me);bpy.context.scene.collection.objects.link(o);return o
def stage(sun=3.6,ground=(.33,.30,.26),sky=(.55,.68,.9),st=.75):
    s=bpy.context.scene
    b=s.world.node_tree.nodes.get('Background') or s.world.node_tree.nodes.new('ShaderNodeBackground')
    b.inputs[0].default_value=(*sky,1);b.inputs[1].default_value=st
    if not b.outputs[0].links:
        ou=s.world.node_tree.nodes.new('ShaderNodeOutputWorld');s.world.node_tree.links.new(b.outputs[0],ou.inputs[0])
    l=bpy.data.lights.new('sun','SUN');l.energy=sun;l.angle=.03;l.color=(1,.93,.82);lo=bpy.data.objects.new('sun',l);lo.rotation_euler=(math.radians(48),0,math.radians(-52)+math.pi*0+.0);s.collection.objects.link(lo)
    g=mk('ground',[(-30,-30,0),(30,-30,0),(30,30,0),(-30,30,0)],[(0,1,2,3)])
    m=bpy.data.materials.new('g');m.use_nodes=True;p=m.node_tree.nodes['Principled BSDF'];p.inputs['Base Color'].default_value=(*ground,1);p.inputs['Roughness'].default_value=.95;g.data.materials.append(m)
    s.view_settings.view_transform='AgX';s.view_settings.look='AgX - Medium High Contrast'
def cam(loc,at,lens=50):
    s=bpy.context.scene;c=bpy.data.cameras.new('c');c.lens=lens;o=bpy.data.objects.new('c',c);s.collection.objects.link(o)
    o.location=loc;o.rotation_euler=(Vector(at)-Vector(loc)).to_track_quat('-Z','Y').to_euler();s.camera=o
def render(path,w,h,n=32):
    s=bpy.context.scene;s.render.resolution_x=w;s.render.resolution_y=h;s.cycles.samples=n;s.cycles.use_denoising=True
    s.render.filepath=os.path.abspath(path);bpy.ops.render.render(write_still=True)
import cv2
def fbm(n,sx,sy,seed,oct=5,gain=.5):
    """tileable-ish smooth noise 0..1, base cells sx (x) by sy (y)"""
    r=np.random.default_rng(seed);a=np.zeros((n,n),np.float32);g=1;t=0
    for k in range(oct):
        cx,cy=int(sx*2**k),int(sy*2**k)
        if cx>n or cy>n:break
        q=r.random((cy,cx),np.float32);q=np.pad(q,((2,2),(2,2)),'wrap')
        M_=np.float32([[n/cx,0,(-2+.5)*n/cx],[0,n/cy,(-2+.5)*n/cy]])
        a+=g*cv2.warpAffine(q,M_,(n,n),flags=cv2.INTER_CUBIC);t+=g;g*=gain
    a/=t;return np.clip((a-a.mean())/(a.std()*5)+.5,0,1)
def ss(a,b,x):
    t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def mix(a,b,t):
    t=t[...,None] if np.ndim(t)==2 else t
    return a*(1-t)+np.asarray(b,np.float32)*t
def save(path,a,q=92):
    a=np.clip(a*255+.5,0,255).astype(np.uint8)
    if a.ndim==3:a=a[...,::-1]
    cv2.imwrite(path,a[::-1],[cv2.IMWRITE_JPEG_QUALITY,q])  # row 0 of our arrays = v 0
def load(path):
    a=cv2.imread(path)[::-1,:,::-1].astype(np.float32)/255;return a
def img(path,nc=False):
    i=bpy.data.images.load(os.path.abspath(path),check_existing=False)
    if nc:i.colorspace_settings.name='Non-Color'
    return i
def imat(name,col=None,height=None,rough=None,normal=None,bump=.002,rv=.9,dbl=False):
    m=bpy.data.materials.new(name);m.use_nodes=True;t=m.node_tree;n=t.nodes;p=n['Principled BSDF']
    p.inputs['Roughness'].default_value=rv
    def I(pa,nc):
        x=n.new('ShaderNodeTexImage');x.image=img(pa,nc);return x
    if col:t.links.new(I(col,False).outputs[0],p.inputs['Base Color'])
    if rough:
        s=n.new('ShaderNodeSeparateColor');t.links.new(I(rough,True).outputs[0],s.inputs[0]);t.links.new(s.outputs[1],p.inputs['Roughness'])
    if height:
        b=n.new('ShaderNodeBump');b.inputs['Distance'].default_value=bump;b.inputs['Strength'].default_value=1
        t.links.new(I(height,True).outputs[0],b.inputs['Height']);t.links.new(b.outputs[0],p.inputs['Normal'])
    if normal:
        b=n.new('ShaderNodeNormalMap');t.links.new(I(normal,True).outputs[0],b.inputs['Color']);t.links.new(b.outputs[0],p.inputs['Normal'])
    m.use_backface_culling=not dbl
    return m
def bake(kind,hi,lo,size,path,extr=.02,samples=1,margin=8):
    s=bpy.context.scene;s.cycles.samples=samples;s.cycles.use_denoising=False
    im=bpy.data.images.new('b_'+kind,size,size,float_buffer=(kind!='DIFFUSE'))
    if kind!='DIFFUSE':im.colorspace_settings.name='Non-Color'
    ms=[]
    if not lo.data.materials:
        m=bpy.data.materials.new('tmp');m.use_nodes=True;lo.data.materials.append(m)
    for m in lo.data.materials:
        x=m.node_tree.nodes.new('ShaderNodeTexImage');x.image=im;m.node_tree.nodes.active=x;ms.append((m,x))
    bpy.ops.object.select_all(action='DESELECT')
    for h in hi:h.select_set(True)
    lo.select_set(True);bpy.context.view_layer.objects.active=lo
    kw=dict(type=kind,margin=margin,use_clear=True)
    if hi:kw.update(use_selected_to_active=True,cage_extrusion=extr,max_ray_distance=extr*2)
    if kind=='DIFFUSE':kw['pass_filter']={'COLOR'}
    bpy.ops.object.bake(**kw)
    a=np.empty(size*size*4,np.float32);im.pixels.foreach_get(a);a=a.reshape(size,size,4)[...,:3].copy()
    if kind=='DIFFUSE' : pass
    for m,x in ms:m.node_tree.nodes.remove(x)
    bpy.data.images.remove(im)
    if path:save(path,a)
    return a
def export(roots,path):
    bpy.ops.object.select_all(action='DESELECT')
    def r(o):
        o.select_set(True)
        for c in o.children:r(c)
    for o in roots:r(o)
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(path),use_selection=True,export_format='GLB',export_yup=True,export_image_format='AUTO',export_vertex_color='ACTIVE' ,export_tangents=False,export_animations=False)
def tris(o):
    o.data.calc_loop_triangles();return len(o.data.loop_triangles)
def sweep(pts,r,seg=6,closed=False,uv0=(0,0),uvs=(1,1)):
    pts=[Vector(p) for p in pts];n=len(pts);vs=[];up=Vector((0,0,1));pn=None
    for i,p in enumerate(pts):
        t=((pts[(i+1)%n]-pts[i-1]) if closed else (pts[min(i+1,n-1)]-pts[max(i-1,0)])).normalized()
        a=(pn-t*pn.dot(t)) if pn is not None else (up-t*up.dot(t) if abs(t.z)<.95 else Vector((1,0,0))-t*t.x)
        a.normalize();pn=a;b=t.cross(a);rr=r(i/(n-1)) if callable(r) else r
        for k in range(seg):
            q=2*math.pi*k/seg;vs.append(p+(a*math.cos(q)+b*math.sin(q))*rr)
    fs=[];uv=[];m=n if closed else n-1
    for i in range(m):
        for k in range(seg):
            l=(k+1)%seg;j=(i+1)%n;fs.append((i*seg+k,i*seg+l,j*seg+l,j*seg+k))
            for (x,y) in((i,k),(i,k+1),(i+1,k+1),(i+1,k)):uv.append((uv0[0]+uvs[0]*x/m,uv0[1]+uvs[1]*y/seg))
    if not closed:
        fs.append(tuple(range(seg))[::-1]);uv+=[uv0]*seg
        fs.append(tuple((n-1)*seg+k for k in range(seg)));uv+=[uv0]*seg
    return vs,fs,uv
def join(objs,name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0];bpy.ops.object.join();objs[0].name=name;objs[0].data.name=name;return objs[0]
