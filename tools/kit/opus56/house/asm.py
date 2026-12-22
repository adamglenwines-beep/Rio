import sys,os,json,random;sys.path.insert(0,'/home/claude/w');os.chdir('/home/claude/w')
from hk.base import *
import hk.base as HB
from o3 import Kit
import o3
from kit2 import vao,split,dup,setm
o3.CARD.update({'gerA':(0,.5,.5,1),'gerB':(.5,.5,1,1)})
HUES={'green':(.030,.165,.080),'blue':(.055,.17,.30),'grey':(.27,.33,.31),'red':(.22,.035,.025),'brown':(.13,.060,.025)}
def tex():
    c=cv2.imread('tex/HouseParts_c.jpg').astype(np.float32)/255;lin=c**2.2;mx=c.max(-1);sat=(mx-c.min(-1))/np.maximum(mx,.02);sat=cv2.GaussianBlur(sat,(0,0),.8);m=1-ss(.10,.26,sat);cv2.imwrite('tex/HousePaint_mask.png',(m*255).astype(np.uint8))
    g=lin.mean(-1,keepdims=True)/.62
    for n,h in HUES.items():
        o=lin*(1-m[...,None])+np.array(h[::-1],np.float32)*g*m[...,None];cv2.imwrite('tex/HousePaint_%s.jpg'%n,(np.clip(o,0,1)**(1/2.2)*255).astype(np.uint8),[1,91])
_P={}
def lib():
    with bpy.data.libraries.load(os.path.abspath('hk/house.blend')) as (a,b):b.objects=['Leaf','LeafTall','Win','WinTall','WinStone','Door','DoorStone','Slab','Corbel','Bar','Rail','Box']
    P={o.name.split('.')[0]:o for o in b.objects}
    m0=imat('HouseParts','tex/HouseParts_c.jpg',rough='tex/HouseParts_r.jpg',normal='tex/HouseParts_n.jpg')
    for o in P.values():setm(o,m0);o.data.uv_layers[0].name='UVMap'
    return P,m0
def cardm():
    m=bpy.data.materials.new('HouseCards');m.use_nodes=True;t=m.node_tree;x=t.nodes.new('ShaderNodeTexImage');x.image=img('tex/HouseCards.png');q=t.nodes.new('ShaderNodeMath');q.operation='GREATER_THAN';q.inputs[1].default_value=.5;p=t.nodes['Principled BSDF'];p.inputs['Roughness'].default_value=.7;t.links.new(x.outputs[0],p.inputs['Base Color']);t.links.new(x.outputs[1],q.inputs[0]);t.links.new(q.outputs[0],p.inputs['Alpha']);m.use_backface_culling=False;return m
class New:
    def __init__(s):s.P,s.m=lib();s.cm=cardm();s.pm={}
    def paint(s,h):
        if h not in s.pm:s.pm[h]=imat('HousePaint','tex/HousePaint_%s.jpg'%h,rough='tex/HouseParts_r.jpg',normal='tex/HouseParts_n.jpg')
        return s.pm[h]
    def kit(s,sd):K=Kit.__new__(Kit);K.r=random.Random(sd);K.cm=s.cm;K.wm=None;K.out=[];return K
    def put(s,n,mt=None,mat=None,t=1.):
        o=s.P[n].copy();o.data=o.data.copy();bpy.context.scene.collection.objects.link(o)
        if mat:setm(o,mat)
        if mt is not None:
            o.data.transform(mt)
            if mt.determinant()<0:o.data.flip_normals()
        ca=o.data.color_attributes.new('Col','FLOAT_COLOR','CORNER');ca.data.foreach_set('color',np.tile([t,t,t,1],len(ca.data)).astype(np.float32));return o
    def joinn(s,L,name):
        o=join(L,name) if len(L)>1 else L[0];o.name=name;o.data.name=name;return o
    def shutters(s,h='green',tall=False,name='house_shutters'):
        n='LeafTall' if tall else 'Leaf';x=.545 if tall else .52;L=[]
        for sg,a in((1,3.),(-1,4.5)):L.append(s.put(n,Matrix.Diagonal((sg,1,1,1))@Matrix.Translation((x,-.045,0))@Matrix.Rotation(-math.radians(a),4,'Z'),s.paint(h)))
        return s.joinn(L,name)
    def window(s):return s.joinn([s.put('Win'),s.put('WinStone')],'house_window')
    def door(s,h='brown'):return s.joinn([s.put('Door',None,s.paint(h)),s.put('DoorStone')],'house_door')
    def strut(s,p,q,k=1.):
        p,q=Vector(p),Vector(q);d=q-p;return s.put('Bar',Matrix.Translation(p)@d.to_track_quat('Z','Y').to_matrix().to_4x4()@Matrix.Diagonal((k,k,d.length,1)))
    def rail(s,p,q,k=1.):
        p,q=Vector(p),Vector(q);d=q-p;R=Matrix((d.normalized().cross(Vector((0,0,1))),Vector((0,0,1)),d.normalized())).transposed();
        if R.determinant()<0:R=Matrix((-d.normalized().cross(Vector((0,0,1))),Vector((0,0,1)),d.normalized())).transposed()
        # the rail's flat 42 mm side lies level
        F=Matrix(((0,1,0),(1,0,0),(0,0,1)));M=R@F
        o=s.put('Rail',Matrix.Translation(p)@M.to_4x4()@Matrix.Diagonal((k,k,d.length,1)));return o
    def balcony(s):
        L=[s.put('Slab',Matrix.Translation((0,0,.05)))]+[s.put('Corbel',Matrix.Translation((x,0,-.075))) for x in(-.74,.74)];X,Y0,z0,z1,z2=1.06,-.775,.05,.80,1.02
        run=[((-X,0),(-X,Y0)),((-X,Y0),(X,Y0)),((X,Y0),(X,0))]
        for (a,b),n in zip(run,(6,18,6)):
            for z,k in((.135,.8),(z1,.8),(z2+.012,1.)):L.append(s.rail((*a,z),(*b,z),k))
            for i in range(1,n):x=a[0]+(b[0]-a[0])*i/n;y=a[1]+(b[1]-a[1])*i/n;L.append(s.strut((x,y,.135),(x,y,z1),.85))
        for x in(-X,X):
            for y in(Y0,-.012):L.append(s.strut((x,y,z0),(x,y,z2),1.25))
        K=s.kit(1);vs=[];fs=[];uv=[]
        for a,b in run:
            l=math.dist(a,b);n=round(l/.2356)/2;k=len(vs);vs+=[(*a,z1),(*b,z1),(*b,z2),(*a,z2)];fs.append((k,k+1,k+2,k+3));
            # the picture holds two scrolls; one card per two scrolls keeps inside it
        vs=[];fs=[];uv=[]
        for a,b in run:
            l=math.dist(a,b);n=max(1,round(l/.44))
            for i in range(n):
                p=[a[q]+(b[q]-a[q])*i/n for q in(0,1)];r=[a[q]+(b[q]-a[q])*(i+1)/n for q in(0,1)];k=len(vs);vs+=[(*p,z1),(*r,z1),(*r,z2),(*p,z2)];fs.append((k,k+1,k+2,k+3));uv+=[(0.001,.2505),(.499,.2505),(.499,.4995),(.001,.4995)]
        o=mk('scroll',vs,fs,uv,smooth=False);setm(o,s.cm);ca=o.data.color_attributes.new('Col','FLOAT_COLOR','CORNER');ca.data.foreach_set('color',np.ones(len(ca.data)*4,np.float32));o.data.uv_layers[0].name='UVMap';L.append(o)
        return s.joinn(L,'house_balcony')
    def balcdoor(s):
        T=Matrix.Translation((0,0,.05));o=s.put('WinStone')
        for v in o.data.vertices:
            z=v.co.z;v.co.z=z*2.3/1.6 if 0<z<=1.602 else(z+.7 if z>1.6 else z)
            v.co.x*=1.055
        o.data.transform(T);return s.joinn([s.put('WinTall',T),o],'house_balcony_door')
    def box(s,sd=2):
        L=[s.put('Box',Matrix.Translation((0,-.205,-.012)))]
        for x in(-.32,.32):L+=[s.strut((x,-.02,-.018),(x,-.315,-.018)),s.strut((x,-.02,-.19),(x,-.27,-.022))]
        K=s.kit(sd);r=K.r;zt=.175
        for i,x in enumerate((-.29,0.,.29)):h=r.uniform(.40,.47);K.card('gerA',(x+r.uniform(-.02,.02),-.17,zt+h-.03),(1,r.uniform(-.25,.25),0),(0,-.10,-1),.44,h,.05,2,.85)
        for i,x in enumerate((-.32,-.03,.27)):h=r.uniform(.30,.36);K.card('gerA',(x+r.uniform(-.03,.03),-.37,zt+h-.05),(1 if i%2 else -1,r.uniform(-.3,.3),0),(0,.33,-1),.40,h,.05,2,1.)
        for x,sg,w_,h_ in((-.35,1,.30,.36),(.37,-1,.24,.27)):K.card('gerB',(x,-.305,zt+.035),(sg,0,0),(0,-.09,-1),w_,h_,-.05*sg,2,1.)
        for x in(-.36,.36):K.card('gerA',(x,-.22,zt+.33),(.25,1,0),(0,0,-1),.32,.34,.03,1,.9)
        for o in K.out:o.data.uv_layers[0].name='UVMap'
        return s.joinn(L+K.out,'house_window_box')
def plaster(f,loc):
    for o in get(f,['Wall'],loc):
        ks={p.index for p in o.data.polygons if o.data.materials[p.material_index].name.split('.')[0] in('Plaster','Interior')};split(o,'wall',ks).matrix_world=o.matrix_world;bpy.data.objects.remove(o)
def at(o,x,z):o.data.transform(Matrix.Translation((x,0,z)));return o
def nbay(N,kind,x,z,h='green',dh='brown',sd=2):
    if kind=='win_up':plaster('window_2400_upper',(x,0,z));zz=z+.85
    if kind=='win_gr':plaster('window_2400_ground',(x,0,z));zz=z+1.0
    if kind[:3]=='win':at(N.window(),x,zz);at(N.shutters(h),x,zz);at(N.box(sd),x,zz)
    if kind=='door':plaster('door_2400_ground',(x,0,z));at(N.door(dh),x,z)
    if kind=='balc':plaster('balcony_2400_upper',(x,0,z));at(N.balcdoor(),x,z);at(N.balcony(),x,z);at(N.shutters(h,True),x,z+.05)
def nfac(h='green',dh='brown'):
    N=New();nbay(N,'win_gr',-1.2,0,h,dh,5);nbay(N,'door',1.2,0,h,dh);nbay(N,'balc',-1.2,3.3,h,dh);nbay(N,'win_up',1.2,3.3,h,dh,2)
def shot(fn,cams,n=24):
    reset();fn();ao();stage()
    for nm,l,a,z,w,h in cams:cam(l,a,z);render(nm,w,h,n)
