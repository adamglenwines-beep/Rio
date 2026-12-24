import bpy,numpy as np,pickle,math,sys,cv2
from mathutils import Vector
G='/home/claude/g/'; HULLS={'blue':(.2,.42,.52),'red':(.72,.26,.2),'cream':(.9,.86,.74),'green':(.24,.44,.3),'ochre':(.8,.62,.22)}; TRIM=(.92,.88,.78)
lin=lambda c:tuple((x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4) for x in c)
def start(w=1200,h=800,sm=40,water=True):
    bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; S.render.engine='CYCLES'; S.cycles.samples=sm; S.cycles.use_denoising=True; S.render.resolution_x=w; S.render.resolution_y=h; S.view_settings.view_transform='AgX'; S.view_settings.look='AgX - Medium High Contrast'
    W=bpy.data.worlds.new('w'); S.world=W; W.use_nodes=True; b=W.node_tree.nodes['Background']; b.inputs[0].default_value=(.50,.62,.80,1); b.inputs[1].default_value=.75
    l=bpy.data.lights.new('l','SUN'); l.energy=4.4; l.angle=.02; l.color=(1,.92,.80); o=bpy.data.objects.new('l',l); o.rotation_euler=(math.radians(48),0,math.radians(50)); S.collection.objects.link(o)
    c=bpy.data.cameras.new('c'); o=bpy.data.objects.new('cam',c); S.collection.objects.link(o); S.camera=o
    return S
def img(p,nc=True):
    i=bpy.data.images.load(p,check_existing=True); i.colorspace_settings.name='Non-Color' if nc else 'sRGB'; return i
def mat(name,al,ro,no,ao=None,mask=None,tint=None):
    m=bpy.data.materials.new(name); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; b.inputs['Specular IOR Level'].default_value=.3
    def tx(p,nc): n=t.nodes.new('ShaderNodeTexImage'); n.image=img(p,nc); return n.outputs[0]
    c=tx(al,False)
    if mask:
        mx=t.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; t.links.new(tx(mask,True),mx.inputs[0]); t.links.new(c,mx.inputs[6]); mx.inputs[7].default_value=(*[x/.80*.98 for x in lin(tint)],1); c=mx.outputs[2]
    if ao:
        mx=t.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=.75; t.links.new(c,mx.inputs[6]); t.links.new(tx(ao,True),mx.inputs[7]); c=mx.outputs[2]
    t.links.new(c,b.inputs['Base Color']); t.links.new(tx(ro,True),b.inputs['Roughness']); n=t.nodes.new('ShaderNodeNormalMap'); t.links.new(tx(no,True),n.inputs['Color']); t.links.new(n.outputs[0],b.inputs['Normal']); return m
def mesh(name,V,T,uv,ma,sharp=.7):
    m=bpy.data.meshes.new(name); m.from_pydata([tuple(map(float,v)) for v in V],[],np.asarray(T).tolist()); m.update(); l=m.uv_layers.new(name='UV'); l.data.foreach_set('uv',np.asarray(uv,np.float32).ravel()); m.polygons.foreach_set('use_smooth',[True]*len(m.polygons))
    if sharp: m.set_sharp_from_angle(angle=sharp)
    o=bpy.data.objects.new(name,m); bpy.context.scene.collection.objects.link(o); m.materials.append(ma); return o
def boat(hull='blue',skip=('oar',),at=(0,0,0),rz=0.,D=None):
    D=D or pickle.load(open(G+'gozzo_low.pkl','rb')); f=[G+x+'.png' for x in('albedo','rough','normal','ao','mask')]; M=[mat('h'+hull,*f,HULLS[hull]),mat('t'+hull,*f,TRIM)]; e=bpy.data.objects.new('boat',None); bpy.context.scene.collection.objects.link(e); O={}
    for n,p in D.items():
        if n in skip: continue
        o=mesh(n,p['V'],p['T'],p['uv'],M[p['trim']]); o.parent=e; O[n]=o
    e.location=at; e.rotation_euler=(0,0,rz); return e,O,M,D
def sea(hole=True,z=0.,col=(.010,.085,.105)):
    """flat water with the boat's own shape cut out"""
    sys.path.insert(0,G); m=bpy.data.materials.new('sea'); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*col,1); b.inputs['Roughness'].default_value=.10; n=t.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=1.6; n.inputs['Detail'].default_value=5; g=t.nodes.new('ShaderNodeTexCoord'); t.links.new(g.outputs['Object'],n.inputs[0]); u=t.nodes.new('ShaderNodeBump'); u.inputs['Strength'].default_value=.55; u.inputs['Distance'].default_value=.12; t.links.new(n.outputs[0],u.inputs['Height']); t.links.new(u.outputs[0],b.inputs['Normal'])
    from gozzo import P
    s=np.linspace(-.985,.985,41); e=[]
    for q in s:
        lo,hi=0.,1.
        for _ in range(24):
            k=(lo+hi)/2
            if P(q,k)[2]<0: lo=k
            else: hi=k
        x=P(q,lo)[0]*.985 if P(q,0)[2]<0 else 0.; e.append((x,q*3.3))
    ring=[(x,y) for x,y in e if x>0]; ring=ring+[(-x,y) for x,y in ring[::-1]]; import math as M_
    far=[]; 
    for x,y in ring: a=M_.atan2(x,y/3.); far.append((M_.sin(a)*160,M_.cos(a)*160))
    n_=len(ring); V=[(x,y,z) for x,y in ring]+[(x,y,z) for x,y in far]; F=[[i,(i+1)%n_,n_+(i+1)%n_,n_+i] for i in range(n_)]; me=bpy.data.meshes.new('sea'); me.from_pydata(V,[],F); me.update(); o=bpy.data.objects.new('sea',me); bpy.context.scene.collection.objects.link(o); me.materials.append(m); return o
def shot(path,loc,tgt,lens=45):
    o=bpy.context.scene.camera; o.location=loc; o.rotation_euler=(Vector(tgt)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); o.data.lens=lens; bpy.context.scene.render.filepath=path; bpy.ops.render.render(write_still=True); return path
def sheet(ps,out,cols=2):
    a=[cv2.imread(p) for p in ps]; cv2.imwrite(out,np.vstack([np.hstack(a[i:i+cols]) for i in range(0,len(a),cols)]),[1,90])
