import sys,os,json,glob,hashlib,re
sys.path.insert(0,'/home/claude/w');os.chdir('/home/claude/rio')
import slim,struct
from slim import rd
B='godot/kit/props/buildings/';T=B+'tex/'
idx={}
for f in glob.glob('godot/kit/props/**/*.[jp][pn]g',recursive=True)+glob.glob('godot/textures/**/*.jpg',recursive=True):idx.setdefault(hashlib.md5(open(f,'rb').read()).hexdigest(),f)
res='godot/kit/props/resources/barrel_Barrel_'
FIX={'Barrel_c':res+'c.jpg','Barrel_n':res+'n.jpg','Barrel_r':res+'r.png'}
newtex=set()
def inst(src,dst):
    j,b=rd(src);bv=j['bufferViews'];drop=set();log=[]
    for i in j.get('images',[]):
        v=bv[i['bufferView']];o=v.get('byteOffset',0);x=b[o:o+v['byteLength']];drop.add(i.pop('bufferView'));e='.png' if 'png' in i.pop('mimeType') else '.jpg';nm=i['name'].split('.')[0]
        f=FIX.get(nm) or idx.get(hashlib.md5(x).hexdigest())
        if not f:f=T+nm+e;open(f,'wb').write(x);idx[hashlib.md5(x).hexdigest()]=f;newtex.add(f)
        i['uri']=os.path.relpath(f,B);log.append(i['uri'])
    out=b'';mp={};nb=[]
    for k,v in enumerate(bv):
        if k in drop:continue
        while len(out)%4:out+=b'\0'
        o=v.get('byteOffset',0);w=dict(v,byteOffset=len(out));out+=b[o:o+v['byteLength']];mp[k]=len(nb);nb.append(w)
    for a in j['accessors']:
        if 'bufferView' in a:a['bufferView']=mp[a['bufferView']]
    j['bufferViews']=nb
    while len(out)%4:out+=b'\0'
    j['buffers']=[{'byteLength':len(out)}];s=json.dumps(j,separators=(',',':')).encode();s+=b' '*(-len(s)%4)
    open(dst,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(s)+len(out))+struct.pack('<I4s',len(s),b'JSON')+s+struct.pack('<I4s',len(out),b'BIN\0')+out)
    return log
import bpy
def info(p):
    bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=p);bpy.context.view_layer.update();out={}
    tree=lambda o:[o]+[x for c in o.children for x in tree(c)]
    for t in [o for o in bpy.data.objects if o.parent is None]:
        ms=[o for o in tree(t) if o.type=='MESH'];P=[o.matrix_world@v.co for o in ms for v in o.data.vertices];n=0
        for o in ms:o.data.calc_loop_triangles();n+=len(o.data.loop_triangles)
        lo=[min(q[k] for q in P) for k in range(3)];hi=[max(q[k] for q in P) for k in range(3)];r=lambda x:round(x,2)+0.0
        out[t.name]=dict(size_m=dict(w=r(hi[0]-lo[0]),d=r(hi[1]-lo[1]),h=r(hi[2]-lo[2]),min_y=r(lo[2]),max_y=r(hi[2]),aabb_godot=dict(min=[r(lo[0]),r(lo[2]),r(-hi[1])],max=[r(hi[0]),r(hi[2]),r(-lo[1])])),tris=n,materials=sorted({m.name.split('.')[0] for o in ms for m in o.data.materials}))
    return out
def union(o):
    A=[q['size_m']['aabb_godot'] for q in o.values()];lo=[min(a['min'][k] for a in A) for k in range(3)];hi=[max(a['max'][k] for a in A) for k in range(3)]
    return dict(w=round(hi[0]-lo[0],2),d=round(hi[2]-lo[2],2),h=round(hi[1]-lo[1],2),min_y=lo[1],max_y=hi[1],aabb_godot=dict(min=lo,max=hi))
NEWP={'osteria_pergola':('A vine pergola on posts that stands over the door; vine leaves and grapes on cards',"the wall's foot, in the middle; it runs out along +Z"),
'osteria_woodshed':('A lean-to stacked with firewood, against the wall','the middle of the shed at ground level; its back is 0.62 m behind'),
'osteria_strings':('Strings of chilli, garlic and onion on a wall rail','on the wall (y = 0) at ground level; the rail is 2.24 m up'),
'osteria_lemon':('A small lemon tree in a terracotta pot','the foot of the pot'),
'osteria_bougainvillea':('A pink climbing bougainvillea on the wall','the foot of the stem, on the wall'),
'osteria_cart':('A hand cart with a cask and jugs, handles along +X','the middle of the cart bed at ground level'),
'osteria_dresser':('A painted dresser with plates, jugs, bottles and a bowl of lemons',"the middle of its back, on the wall, at ground level"),
'osteria_bench':('A wooden bench with striped cushions',"the middle of its back, on the wall, at ground level")}
for f in ['kit_buildings','kit_buildings2','kit_buildings3','kit_buildings9']:
    fn='godot/data/'+f+'.json';raw=open(fn).read();d=json.loads(raw);ind=len(raw.split('\n')[1])-len(raw.split('\n')[1].lstrip());sl=d['textured_slots']
    if f=='kit_buildings9':
        g=next(v for v in d['groups'].values() if 'osteria_table' in v)
        for k,(a,b) in NEWP.items():g[k]={'file':'kit/props/buildings/%s.glb'%k,'pivot':b,'front':'+Z in Godot','description':a}
    for g,ps in d['groups'].items():
        for k,p in ps.items():
            src=next((q for q in('/home/claude/w/out3/%s.glb'%k,'/home/claude/w/out4/%s.glb'%k) if os.path.exists(q)),None)
            if not src:continue
            o0=p.get('tris');log=inst(src,'godot/'+p['file']);o=info('godot/'+p['file']);mats=sorted({m for q in o.values() for m in q['materials']})
            if 'variants' in p:
                assert set(p['variants'])==set(o),(k,list(o))
                for v,q in p['variants'].items():q.update(o[v])
                p['size_m']=union(o)
            else:p['size_m']=next(iter(o.values()))['size_m'];p['node']=next(iter(o))
            p['tris']=sum(q['tris'] for q in o.values());p['materials']=mats;p['file_kb']=os.path.getsize('godot/'+p['file'])//1024;p.pop('material_factors',None);p['made']='v1.308 (tools/kit/opus56)'
            for m in mats:
                if m not in sl:sl.append(m)
            print(k,o0,'->',p['tris'],p['file_kb'],'KB',p['size_m']['aabb_godot'])
    sl.sort();open(fn,'w').write(json.dumps(d,indent=ind,ensure_ascii='\\u' in raw)+('\n' if raw.endswith('\n') else ''))
print('new pictures',sorted(newtex),sum(os.path.getsize(f) for f in newtex)//1024,'KB')
