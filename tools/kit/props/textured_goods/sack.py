import sys;sys.path.insert(0,'.')
from lib import *
reset()
P=np.fromfile('a.bin',np.float32).reshape(105,128,3)
P-=np.array([(P[...,0].min()+P[...,0].max())/2,0,0],np.float32)
P*=np.array([.905,.79,1.26],np.float32)
K=88;V1=.90
n=2048
# ---- maps laid out on the sack's own grid
g=np.concatenate([P,P[:,:1]],1)
def up(a):
    b=cv2.resize(a.astype(np.float32),(n,int(n*V1)),interpolation=cv2.INTER_LINEAR);o=np.zeros((n,n),np.float32);o[:b.shape[0]]=b;return o
Z=up(g[...,2])
v,u=np.mgrid[0:n,0:n].astype(np.float32)/n;v/=V1
f1=fbm(n,5,5,1);f2=fbm(n,24,24,2);f3=fbm(n,3,60,3,4);f4=fbm(n,60,3,4,4);fl=fbm(n,90,90,5,3)
nt=190
wx=np.sin(u*nt*math.pi)*1.;wy=np.sin(v*nt*.86*math.pi)
over=(np.sign(wx*wy)+1)/2
tx=np.abs(np.sin(u*nt*math.pi+ (f2-.5)));ty=np.abs(np.sin(v*nt*.86*math.pi+(f2-.5)))
weave=np.where(over>0,tx**.6,ty**.6)
rowr=np.random.default_rng(3)
thx=rowr.random(nt+1)[(u*nt).astype(int)];thy=rowr.random(nt+1)[np.clip((v*nt*.86).astype(int),0,nt)]
thr=np.where(over>0,thx,thy).astype(np.float32)
base=np.ones((n,n,3),np.float32)*np.array([.70,.585,.415],np.float32)
base=mix(base,[.80,.70,.53],ss(.45,.75,f1)*.7);base=mix(base,[.55,.43,.28],ss(.5,.8,f2)*.45)
base*=(.80+.20*weave+.16*(thr-.5)+.10*(f3-.5)+.10*(f4-.5))[...,None]
# woven blue stripes, both panels
def band(c,w):return ss(w+.0015,w-.0015,np.abs(u-c))
st=np.zeros((n,n),np.float32)
for c in(.25,.75):
    st=np.maximum.reduce([st,band(c,.017),band(c-.036,.005),band(c+.036,.005)])
fade=.62+.3*ss(.35,.7,f1)-.35*ss(.55,.8,f2)
base=mix(base,np.array([.17,.27,.40],np.float32)*(.72+.4*weave[...,None]),st*np.clip(fade,0,1)*.92)
H=.35*weave+.25*(f2-.5)+.12*fl
# patch
ca,sa=math.cos(.12),math.sin(.12);X=(u-.375)*1.22;Y=(v-.36)*1.05
px=X*ca+Y*sa;py=-X*sa+Y*ca;wob=(f2-.5)*.012
d=np.maximum(np.abs(px)-.062,np.abs(py)-.075)+wob
pt=ss(.0015,-.0015,d)
pc=np.array([.60,.44,.30],np.float32)*(.78+.24*weave+.2*(thr-.5)+.2*(f1-.5))[...,None]
base=mix(base,pc,pt);H=H+pt*.9
base*=(1-.35*np.exp(-((d-.002)/.004)**2)*(1-pt))[...,None]
par=np.where(np.abs(px)-.062>np.abs(py)-.075,py,px)
sti=ss(.0035,.0015,np.abs(d+.009))*ss(-.1,.25,np.sin(par*2*math.pi/.021))
base=mix(base,[.24,.17,.12],sti*.95);H+=sti*.8
# sewn end: hem + overcast stitches
hem=ss(.034,.028,v)
H+=hem*.8;base*=(1-.12*hem)[...,None]
base*=(1-.4*np.exp(-((v-.034)/.003)**2))[...,None]
s2=ss(.0032,.0014,np.abs(((u*46+v*14)%1)-.5)/46)*ss(.05,.044,v)
base=mix(base,[.27,.19,.13],s2*.95);H+=s2*1.1
# frayed mouth, dirt low down
base=mix(base,[.78,.68,.50],ss(.975,.995,v)*.6)
di=ss(.075,.0,Z+(f2-.5)*.06)*(v<=1);base=mix(base,np.array([.33,.25,.17],np.float32),di*.55)
sm=ss(.62,.8,fbm(n,9,9,8))*.28;base=mix(base,[.42,.32,.21],sm)
rgh=np.full((n,n),.93,np.float32)
# twine strip
tw=(np.arange(n)/n);T=v*V1>.92
tv=(v*V1-.92)/.08
lay=np.abs(np.sin((u*170+tv*3)*math.pi))
tc=np.array([.50,.36,.20],np.float32)*(.5+.6*lay+.25*(fl-.5))[...,None]
base[T]=tc[T];H[T]=(lay*1.6)[T]
save('tex/s_c.png',base);save('tex/s_h.png',np.clip(H/3+.15,0,1))
# ---- high model
hi=gridmesh('hi',P,(0,V1));hi.data.materials.append(imat('hi','tex/s_c.png','tex/s_h.png',bump=.0042,dbl=True))
m=hi.modifiers.new('s','SUBSURF');m.levels=m.render_levels=2
# ---- low model
lo=gridmesh('Sack',P,(0,V1));bpy.context.view_layer.objects.active=lo
d_=lo.modifiers.new('d','DECIMATE');d_.ratio=.074;d_.use_collapse_triangulate=True;bpy.ops.object.modifier_apply(modifier='d')
# twine round the neck
ring=P[K];c=ring.mean(0);ax=Vector(P[K+3].mean(0)-P[K-3].mean(0)).normalized()
b1=ax.cross(Vector((0,0,1))).normalized();b2=b1.cross(ax)
rad=[];
for q in np.linspace(0,2*math.pi,16,endpoint=False):
    dr=np.array(b1*math.cos(q)+b2*math.sin(q));w=(P[K-1:K+2].reshape(-1,3)-c)@dr;rad.append(np.percentile(w,99))
rad=np.array(rad);rad=np.minimum(np.maximum(rad,(np.roll(rad,1)+np.roll(rad,-1))/2),.05)*.9+.003
parts=[]
def add(pts,r,seg,closed,k,span):
    a=sweep(pts,r,seg-1,closed,(k,.925),(span,.07));parts.append(mk('t',*a))
for t in range(3):
    pts=[]
    for i,q in enumerate(np.linspace(0,2*math.pi,16,endpoint=False)):
        r_=rad[i]+(.004 if t==1 else 0);pts.append(Vector(c)+ax*((t-1)*.0105)+ (b1*math.cos(q)+b2*math.sin(q))*r_)
    add(pts[::1 if t==1 else 1],.0068,5,True,.02+.0*t,.3)
top=Vector(c)+b2*(rad[4]+.008)
add([top+b1*x*.016+b2*z for x,z in((-1,-.004),(-.5,.004),(0,.007),(.5,.004),(1,-.004))],lambda t:.011*(1-.5*abs(2*t-1)),6,False,.4,.05)
from mathutils.bvhtree import BVHTree
bv=BVHTree.FromPolygons([tuple(x) for x in P.reshape(-1,3).tolist()],[tuple(p.vertices) for p in gridmesh('tmp',P).data.polygons])
bpy.data.objects.remove(bpy.data.objects['tmp'])
for s in(-1,1):   # loose ends lie over the cloth
    pts=[]
    for k in range(9):
        t=k/8;q=top+ax*(.105*t*(1 if s>0 else .8))+b1*s*(.012+.05*t+.012*math.sin(t*6))
        h=bv.ray_cast(q+Vector((0,0,.2)),Vector((0,0,-1)));z=h[0].z if h[0] else 0
        pts.append(Vector((q.x,q.y,max(z,.0)+.007)))
    for _ in range(3):
        for k in range(1,8):pts[k].z=max(pts[k].z,(pts[k-1].z+pts[k+1].z)/2)
    add(pts,lambda t:.0055*(1+.5*(t>.95)),5,False,.55 if s<0 else .75,.15)
tw_hi=[]
for p in parts:
    q=p.copy();q.data=p.data.copy();bpy.context.scene.collection.objects.link(q);q.data.materials.append(hi.data.materials[0]);tw_hi.append(q)
print('cloth',tris(lo))
lo=join([lo]+parts,'Sack');print('total',tris(lo))
S=1024
nn=bake('NORMAL',[hi]+tw_hi,lo,S,None,.012)
bad=nn.sum(-1)<.25;nn[bad]=(.5,.5,1);print('miss',bad.mean());save('tex/Sack_n.jpg',nn,88)
gr=mk('gr',[(-3,-3,0),(3,-3,0),(3,3,0),(-3,3,0)],[(0,1,2,3)])
bpy.context.scene.world.light_settings.distance=.25
lo.hide_render=True
bpy.context.view_layer.objects.active=hi;bpy.ops.object.modifier_apply(modifier='s')
for q in tw_hi:q.data.materials.clear();q.data.materials.append(hi.data.materials[0])
hh=join([hi]+tw_hi,'hh')
ao=bake('AO',[],hh,S,None,0,40,16)[...,0]
ao=cv2.GaussianBlur(ao,(0,0),1.2);print('ao',ao.mean())
k=np.clip(.2+.95*cv2.resize(ao,(n,n),interpolation=cv2.INTER_LINEAR)**.8,0,1)[...,None]
save('tex/s_ck.png',load('tex/s_c.png')*k**(1/2.2))
lo.hide_render=False;hh.data.materials.clear();hh.data.materials.append(imat('hk','tex/s_ck.png'))
cc=bake('DIFFUSE',[hh],lo,S,None,.012)
bad=(cc.sum(-1)<.12).astype(np.uint8);print('cmiss',bad.mean())
c8=(np.clip(cc,0,1)*255).astype(np.uint8);cc=cv2.inpaint(c8,cv2.dilate(bad,np.ones((3,3),np.uint8)),4,cv2.INPAINT_TELEA).astype(np.float32)/255
save('tex/Sack_c.jpg',cc,90)
bpy.data.objects.remove(gr);lo.hide_render=False
lo.data.materials.clear();lo.data.materials.append(imat('SackCloth','tex/Sack_c.jpg',normal='tex/Sack_n.jpg',rv=.92,dbl=True))
export([lo],'out/sack.glb')
for o in list(bpy.data.objects):
    if o!=lo:bpy.data.objects.remove(o)
stage();cam((.95,-1.2,.85),(0,0,.08),62);render('s1.png',1000,700,24)
bpy.context.scene.camera.location=(1.05,.35,.5);bpy.context.scene.camera.rotation_euler=(Vector((.15,0,.1))-Vector((1.05,.35,.5))).to_track_quat('-Z','Y').to_euler();render('s2.png',1000,700,24)
