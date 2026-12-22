"""lay the made pieces into the game and bring the two lists up to date"""
import json,shutil,os,sys
R='/home/claude/rio/godot/';S=json.load(open('/home/claude/w/hk/stat.json'))
def save(p,d):
    raw=open(p).read();l=raw.split('\n');ind=len(l[1])-len(l[1].lstrip()) if len(l)>2 else None
    open(p,'w').write(json.dumps(d,indent=ind,ensure_ascii='\\u' in raw)+('\n' if raw.endswith('\n') else ''))
k=json.load(open(R+'data/kit.json'));o=n=0
for p in k['pieces']:
    q=S.get(p['id'])
    if not q:continue
    shutil.copy('/tmp/newkit/%s.glb'%p['id'],R+'kit/%s.glb'%p['id'])
    for a in q:
        if a not in p['nodes']:p['nodes'].append(a)
    p['slots']=sorted({m for v in q.values() for m in v[2]});o+=p['tris'];p['tris']=sum(v[0] for v in q.values());n+=p['tris'];p['made']='v1.311 (tools/kit/opus56/house)'
save(R+'data/kit.json',k)
d=json.load(open(R+'data/kit_plants.json'));d['textured_slots']=['HouseParts','HouseParts2','HouseStone','HouseStone2','HouseCards','HouseCards2']
for g in d['groups'].values():
    for i,p in g.items():
        q=S.get('props/plants/'+i)
        if not q:continue
        shutil.copy('/tmp/newkit/props/plants/%s.glb'%i,R+'kit/props/plants/%s.glb'%i);assert set(q)==set(p['variants'])
        o+=p['tris'];p['tris']=sum(v[0] for v in q.values());n+=p['tris'];p['materials']=sorted({m for v in q.values() for m in v[2]});p.pop('material_factors',None);p['made']='v1.311 (tools/kit/opus56/house)'
        for v,s in q.items():
            z=p['variants'][v];lo,hi=s[3]
            if 'size_m' in z:z['size_m'].update(w=round(hi[0]-lo[0],2),h=round(hi[1]-lo[1],2),d=round(hi[2]-lo[2],2))
            z['tris']=s[0]
            for x in('min_y','max_y'):
                if x in z.get('size_m',{}):z['size_m'][x]=round((lo if x=='min_y' else hi)[1],2)
save(R+'data/kit_plants.json',d);print(o,n)
