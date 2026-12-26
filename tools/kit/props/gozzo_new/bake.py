import sys; sys.path.insert(0,'/home/claude/g')
from gozzo import *; import gmats, time
from pygltflib import GLTF2
RES=int(sys.argv[1]) if len(sys.argv)>1 else 1024; K='/home/claude/rio-peek/godot/kit/props/harbour/'
bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene
build(); oar(); MS=gmats.all()
def mk(p):
    m=bpy.data.meshes.new(p.name); m.from_pydata([tuple(v) for v in p.V],[],p.F); m.update(); l=m.uv_layers.new(name='UV'); l.data.foreach_set('uv',np.asarray(p.uv,np.float32).ravel())
    a=m.attributes.new('at','FLOAT_VECTOR','CORNER'); a.data.foreach_set('vector',np.asarray(p.at,np.float32).ravel()); a=m.attributes.new('rp','FLOAT_VECTOR','POINT'); a.data.foreach_set('vector',np.asarray(p.V,np.float32).ravel())
    m.polygons.foreach_set('use_smooth',[True]*len(m.polygons)); o=bpy.data.objects.new(p.name,m); S.collection.objects.link(o); m.materials.append(MS[p.mat].m); return o
def ntri(o): return sum(len(f.vertices)-2 for f in o.data.polygons)
obs=[]
for p in parts:
    o=mk(p); o['trim']=p.trim; o['dens']=p.dens; obs.append(o)
# props already approved: the net heap (thinned) and the fish crate, on their own pictures
def prop(f,node,mesh,imgs,n,at,rot,sc,dens,nm):
    before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=K+f+'.glb'); new=[o for o in bpy.data.objects if o not in before]; src=[o for o in new if o.type=='MESH' and o.name.split('.')[0]==node][0]
    me=src.data.copy(); me.transform(src.matrix_world); o=bpy.data.objects.new(nm,me); S.collection.objects.link(o); [bpy.data.objects.remove(q) for q in new]
    if n: 
        d=o.modifiers.new('d','DECIMATE'); d.ratio=n/ntri(o); m2=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); o.data=m2
    from mathutils import Matrix, Euler
    o.data.transform(Matrix.Translation(at)@Euler(rot).to_matrix().to_4x4()@Matrix.Diagonal((*sc,1.)) if np.ndim(sc) else Matrix.Translation(at)@Euler(rot).to_matrix().to_4x4()@Matrix.Scale(sc,4)); m=o.data
    while len(m.uv_layers)>1: m.uv_layers.remove(m.uv_layers[-1])
    m.uv_layers[0].name='src'; l=m.uv_layers.new(name='UV'); u=np.empty(len(m.loops)*2,np.float32); m.uv_layers['src'].data.foreach_get('uv',u); l.data.foreach_set('uv',u)
    for c in list(m.color_attributes): m.color_attributes.remove(c)
    m.materials.clear(); g=gmats.image(nm,[K+x for x in imgs]); MS['img_'+nm]=g; m.materials.append(g.m); m.polygons.foreach_set('use_smooth',[True]*len(m.polygons)); a=m.attributes.new('rp','FLOAT_VECTOR','POINT'); v=np.empty(len(m.vertices)*3,np.float32); m.vertices.foreach_get('co',v); a.data.foreach_set('vector',v)
    # keep the picture's own layout, at its true size
    v=v.reshape(-1,3); u=u.reshape(-1,2); a3=a2=0
    for p in m.polygons:
        q=list(p.vertices); lo=list(p.loop_indices)
        for i in range(1,len(q)-1): a3+=np.linalg.norm(np.cross(v[q[i]]-v[q[0]],v[q[i+1]]-v[q[0]])); e,f_=u[lo[i]]-u[lo[0]],u[lo[i+1]]-u[lo[0]]; a2+=abs(e[0]*f_[1]-e[1]*f_[0])
    k=math.sqrt(a3/a2); l=m.uv_layers['UV']; l.data.foreach_set('uv',(u*k).astype(np.float32).ravel()); m.uv_layers.active=l; o['trim']=0; o['dens']=dens; obs.append(o); print(nm,ntri(o),'tris, size',np.ptp(v,axis=0)); return o
prop('net_heap','NetHeap',1,['net_heap_NetHeap_c.jpg','net_heap_NetHeap_n.jpg'],620,(.02,-1.92+.10,FLOOR-.015),(0,0,1.4),(.62,.62,.72),.55,'net')
cz=FLOOR+.004; prop('fish_crate','Full_crate',0,['fish_crate_Crate_c.jpg','fish_crate_Crate_n.jpg'],0,(-.27,1.25,cz),(0,0,math.pi/2+.07),1.,.6,'crate'); prop('fish_crate','Full_fish',1,['fish_crate_Fish_c.jpg','fish_crate_Fish_n.jpg'],620,(-.27,1.25,cz),(0,0,math.pi/2+.07),1.,.7,'fish')
tot=0
for o in obs: tot+=ntri(o)
print('TRIANGLES',tot,{o.name:ntri(o) for o in obs})
# one sheet
x0=0
for o in obs:
    l=o.data.uv_layers['UV']; u=np.empty(len(o.data.loops)*2,np.float32); l.data.foreach_get('uv',u); u=u.reshape(-1,2)*o['dens']; u-=u.min(0); u[:,0]+=x0; x0=u[:,0].max()+1; l.data.foreach_set('uv',u.astype(np.float32).ravel()); o.data.uv_layers.active=l
bpy.ops.object.select_all(action='SELECT'); bpy.context.view_layer.objects.active=obs[0]; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
bpy.ops.uv.pack_islands(rotate=True,rotate_method='CARDINAL',scale=True,margin_method='FRACTION',margin=.0022,shape_method='CONCAVE',merge_overlap=True); bpy.ops.object.mode_set(mode='OBJECT')
used=0;hu=0
for o in obs:
    l=o.data.uv_layers['UV']; u=np.empty(len(o.data.loops)*2,np.float32); l.data.foreach_get('uv',u); u=u.reshape(-1,2)
    for p in o.data.polygons:
        lo=list(p.loop_indices); 
        for i in range(1,len(lo)-1): e,f_=u[lo[i]]-u[lo[0]],u[lo[i+1]]-u[lo[0]]; used+=abs(e[0]*f_[1]-e[1]*f_[0])/2
    if o.name=='hull': w=np.array([v.co for v in o.data.vertices]); p=o.data.polygons[60]; lo=list(p.loop_indices); vs=list(p.vertices); hu=np.linalg.norm(u[lo[1]]-u[lo[0]])/np.linalg.norm(w[vs[1]]-w[vs[0]])
print('sheet used (mirrored counted twice) %.2f, hull %.0f px a metre at %d'%(used,hu*RES,RES))
# bake: each piece from its own material
S.render.engine='CYCLES'; S.cycles.use_denoising=False; S.world=bpy.data.worlds.new('w'); S.world.light_settings.distance=.55
ims={c:bpy.data.images.new(c,RES,RES,float_buffer=False) for c in('albedo','rough','mask','ao','normal','cover')}
for c in('rough','mask','ao','normal','cover'): ims[c].colorspace_settings.name='Non-Color'
ims['normal'].generated_color=(.5,.5,1,1); B=S.render.bake; B.use_clear=False; B.margin=0; B.margin_type='EXTEND'; B.normal_space='TANGENT'
for M in MS.values(): M.ti=M.n('ShaderNodeTexImage'); M.em=M.n('ShaderNodeEmission')
def go(ch):
    for M in MS.values():
        M.ti.image=ims[ch]; M.t.nodes.active=M.ti
        if ch in('normal','ao'): M.t.links.new(M.bs.outputs[0],M.out.inputs[0])
        else:
            [M.t.links.remove(k) for k in list(M.em.inputs[0].links)]; v={'albedo':M.col,'rough':M.rough,'mask':M.mask,'cover':1.}[ch]; M.link(v if not isinstance(v,(int,float)) else (v,)*3,M.em.inputs[0]); M.t.links.new(M.em.outputs[0],M.out.inputs[0])
    S.cycles.samples={'ao':20,'albedo':6}.get(ch,2); t=time.time()
    for o in obs:
        if ch=='ao': o.hide_render=False
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; bpy.ops.object.bake(type={'normal':'NORMAL','ao':'AO'}.get(ch,'EMIT'))
    im=ims[ch]; im.filepath_raw=f'/home/claude/g/{ch}.png'; im.file_format='PNG'; im.save(); print(ch,'%.0fs'%(time.time()-t),flush=True)
OA=[o for o in obs if o.name=='oar'][0]; OA.location=(9,0,0)
for c in((sys.argv[2].split(',')) if len(sys.argv)>2 else('albedo','rough','mask','ao','normal','cover')): go(c)
OA.location=(0,0,0); bpy.context.view_layer.update()
out={}
for o in obs:
    m=o.data; m.calc_loop_triangles(); V=np.empty(len(m.vertices)*3,np.float32); m.vertices.foreach_get('co',V); u=np.empty(len(m.loops)*2,np.float32); m.uv_layers['UV'].data.foreach_get('uv',u); T=np.empty(len(m.loop_triangles)*3,np.int32); m.loop_triangles.foreach_get('loops',T); vi=np.empty(len(m.loops),np.int32); m.loops.foreach_get('vertex_index',vi)
    out[o.name]=dict(V=V.reshape(-1,3),T=vi[T].reshape(-1,3),uv=u.reshape(-1,2)[T].reshape(-1,3,2),trim=o['trim'])
pickle.dump(out,open('/home/claude/g/gozzo_low.pkl','wb')); bpy.ops.wm.save_as_mainfile(filepath='/home/claude/g/gozzo.blend')

import cv2                                                   # spread the edge colours into the empty ground of the sheet
cov=cv2.imread('/home/claude/g/cover.png',0)>200
for c in('albedo','rough','mask','ao','normal'):
    a=cv2.imread(f'/home/claude/g/{c}.png')[:,:,:3].astype(np.float32); m=cov.copy()
    for _ in range(10):
        k=np.ones((3,3),np.float32); s_=cv2.filter2D(a*m[...,None],-1,k,borderType=cv2.BORDER_CONSTANT); w=cv2.filter2D(m.astype(np.float32),-1,k,borderType=cv2.BORDER_CONSTANT); q=(w>0)&~m; a[q]=s_[q]/w[q][:,None]; m|=q
    a[~m]=a[cov].mean(0) if c!='normal' else (255,128,128); cv2.imwrite(f'/home/claude/g/{c}.png',a.clip(0,255).astype(np.uint8))
