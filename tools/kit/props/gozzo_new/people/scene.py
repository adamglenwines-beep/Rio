import pickle;from gar import *;import mats
def setattr3(o,n,A):
    A=np.asarray(A,np.float32)
    if A.ndim==1: a=o.data.attributes.new(n,'FLOAT','POINT');a.data.foreach_set('value',A)
    else:
        if A.shape[1]==2:A=np.c_[A,np.zeros(len(A),np.float32)]
        a=o.data.attributes.new(n,'FLOAT_VECTOR','POINT');a.data.foreach_set('vector',A.astype(np.float32).ravel())
def bump1(x,a,b): t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def gauss(d,s): return np.exp(-(d/s)**2)
def facemasks(P,I):
    """stubble, redness, dark hollows; wrinkle lines"""
    V=P['skin']['rp'];N=normals(V,P['skin']['F']);e=np.array(I['e']);x,y,z=V.T;ax=np.abs(x);W=P['skin']['W'];hd=W[:,BI['head']];b=BI
    lip=P['skin']['m1'][:,0];mz=z[(lip>.6)].mean() if (lip>.6).any() else e[2]-.075
    st=bump1(z,e[2]-.030-.02*bump1(ax,.03,.07)*-1,e[2]-.052)*bump1(y,I['c'][1]+.012,I['c'][1]-.012)*bump1(z,mz-.095,mz-.06)*(hd+W[:,BI['neck_01']]>.6)
    st=st*(1-bump1(lip,.15,.5));st=st*(1-.6*gauss(np.hypot(ax-.045,(z-(e[2]-.05))),.016))
    fr=bump1(y,I['c'][1]-.02,I['c'][1]-.05)
    nose=gauss(np.hypot(ax,(z-(e[2]-.042))*.8),.020)*fr;ck=gauss(np.hypot((ax-.045),(z-(e[2]-.030))),.022)*fr;ear=(P['skin']['m2'][:,0]>.5)*.7
    kn=sum(gauss(np.linalg.norm(V*[1,1,1]-I['J'][f'{f}_0{k}_{s}'],axis=1),.012) for f in('index','middle','ring','pinky') for k in(1,2) for s in 'lr')
    red=np.clip(nose*.8+ck*.55+ear+kn*.5+.25*gauss(np.hypot(ax-0,z-(I['c'][2]+.02)),.03)*fr,0,1)
    sock=gauss(np.hypot((ax-e[0])*.8,(z-e[2]-.002)*1.5),.018)*fr;dk=np.clip(sock*.6+.35*P['skin']['m1'][:,1],0,1)
    wr=np.zeros(len(V))
    return st*(hd>.2),red,dk,wr,mz
def scene(fn):
    P=pickle.load(open(fn,'rb'));I=P.pop('_info');I['sk']=P.pop('_skirt',None);return P,I
MAT={}
def boymats(I):
    MAT.update(linen=mats.linen(I,base=(.60,.52,.40),band=False),linenc=mats.linen(I,True,base=(.60,.52,.40)),skin=mats.skin(I,base=(.52,.285,.175),stub=0),knit=mats.knit(I,base=(.20,.068,.045)))
def build(P,I,only=None):
    MAT.clear();k=I['kind']
    if k in('man','boy'):
        I.setdefault('band',(I['WAIST']+.135,I['WAIST']+.265))
        MAT.update(linen=mats.linen(I),linenc=mats.linen(I,True),denim=mats.denim(I),denimc=mats.denim(I,True),denimb=mats.denim(I,True,.08),skin=mats.skin(I),knit=mats.knit(I))
    MAT.update(leather=mats.leather(I),sole=mats.simple('sole',(.016,.012,.009),(.075,.05,.032),.8),lace=mats.simple('lace',(.035,.024,.016),(.075,.055,.04),.9),hair=mats.hair(I),eye=mats.eye(I))
    if k not in('man','boy'): import mats_w;mats_w.add(MAT,I)
    if k=='boy': boymats(I)
    obs={}
    for n,p in P.items():
        if only and n not in only: continue
        o=mk(n,p['V'],p['F']);o.data.materials.append(MAT[p['mat']].m);setattr3(o,'rp',p['rp'])
        if p.get('at') is not None:setattr3(o,'at',p['at'])
        if n=='skin':
            st,red,dk,wr,mz=facemasks(P,I);setattr3(o,'m1',p['m1']);setattr3(o,'fm',np.stack([st if k=='man' else st*0,red,dk],1));setattr3(o,'wr',wr)
        if n=='shirt' or n=='blouse':
            aw=p['W'][:,[i for i,b in enumerate(BN) if 'upperarm' in b or 'lowerarm' in b]].sum(1);setattr3(o,'tor',1-aw)
        if n=='trousers':
            V=p['rp'];s=np.where(V[:,0]>0,1,-1);J=I['J'];zz=[J['foot_l'][2],J['calf_l'][2],I['hip'],2];cx=np.interp(V[:,2],zz[:3],[J['foot_l'][0],J['calf_l'][0],J['thigh_l'][0]])*s;cy=np.interp(V[:,2],zz[:3],[J['foot_l'][1],J['calf_l'][1]+.005,J['thigh_l'][1]])
            setattr3(o,'seam',np.where((V[:,0]-cx)*s>0,V[:,1]-cy,.1))
        if n.startswith('eye'):
            c=p['V'].mean(0);d=p['V']-c;d/=np.linalg.norm(d,axis=1,keepdims=True);g_=np.array([0,-1,-.03]);g_/=np.linalg.norm(g_);setattr3(o,'ea',np.arccos(np.clip(d@g_,-1,1)))
        if n in('shirt','trousers','skin','blouse','bodice','skirt','apron','scarf','eye_l','eye_r'):
            md=o.modifiers.new('s','SUBSURF');md.levels=md.render_levels=1
        obs[n]=o
    return obs
def light():
    S=bpy.context.scene;w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.42,.48,.58,1);w.node_tree.nodes['Background'].inputs[1].default_value=.75
    l=bpy.data.lights.new('l','SUN');l.energy=4.2;l.angle=.03;l.color=(1,.90,.76);o=bpy.data.objects.new('l',l);o.rotation_euler=(.85,.1,.75);S.collection.objects.link(o)
    c=bpy.data.cameras.new('c');c.type='ORTHO';o=bpy.data.objects.new('cam',c);S.collection.objects.link(o);S.camera=o;S.view_settings.view_transform='AgX';S.view_settings.look='AgX - Medium High Contrast';S.render.film_transparent=False
