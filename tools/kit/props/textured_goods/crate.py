import sys,random;sys.path.insert(0,'.')
from lib import *
reset();rng=random.Random(4)
S=1024
# ================= crate
W,D,Hh,t=.6,.4,.15,.014
boxes=[]  # (centre,size(long,wide,thick), axes(3 vectors), paint)
X,Y,Zz=Vector((1,0,0)),Vector((0,1,0)),Vector((0,0,1))
def B(c,sz,ax,paint=0,jit=.0016,bow=.0025):boxes.append((Vector(c),sz,ax,paint,jit,bow))
for k in range(4):B((0,-D/2+.05+k*.1,.007),(W-.004,.094,.013),(X,Y,Zz))
for s in(-1,1):
    y=s*(D/2-t/2)
    B((0,y,.014+.031),(W,.062,t),(X,Zz,-Y if s>0 else Y),0);B((0,y,.081+.0345),(W,.069,t),(X,Zz,Y),1)
    x=s*(W/2-t/2)
    B((x,0,.014+.043),(D-2*t-.002,.086,t),(Y,Zz,X),0)
    B((x,0,Hh-.013),(D-2*t-.002,.024,t),(Y,Zz,X),1)
    for q in(-1,1):
        B((x-s*.0165,q*(D/2-t-.0195),.0865),(.146,.038,.019),(Zz,Y,X),0)
        B((x,q*(D/2-t-.032),Hh-.0375),(.062,.027,t),(Y,Zz,X),0)
fs=[];vs=[];rects=[];loc=[];pnt=[]
T=880. # texels per metre
for bi,(c,(l,w,h),(a,b,d),pa,jit,bow) in enumerate(boxes):
    if a.cross(b).dot(d)<0:d=-d
    seg=3 if l>.3 else 1
    base=len(vs);tw=rng.uniform(-1,1);bw=rng.uniform(-1,1)*bow
    sec=[(-1,-1),(1,-1),(1,1),(-1,1)];jj=[(rng.uniform(-jit,jit),rng.uniform(-jit,jit)) for _ in sec]
    for i in range(seg+1):
        f=i/seg*2-1
        for k,(p,q) in enumerate(sec):
            o=c+a*(f*l/2+jj[k][0]*.8*(1 if i in(0,seg) else 0))+b*(p*w/2+jj[k][0]+rng.uniform(-jit,jit)*.4)+d*(q*h/2+bw*(1-f*f)*(1 if l>.3 else 0)+tw*p*f*.0012)
            vs.append(o)
    off=(bi*3.7,bi*1.9,bi*5.3)
    def L(i,k):p,q=sec[k];return((i/seg-.5)*l+off[0],p*w/2+off[1],q*h/2+off[2])
    wid=[w,h,w,h]
    for k in range(4):
        m=(k+1)%4
        for i in range(seg):
            fs.append((base+i*4+k,base+(i+1)*4+k,base+(i+1)*4+m,base+i*4+m)[::-1])
            loc+=[L(i,k),L(i+1,k),L(i+1,m),L(i,m)][::-1]
        rects.append((len(fs)-seg,seg,l*T,wid[k]*T,'s'))
        pnt+=[pa]*seg*4
    for i,rv in((0,0),(seg,1)):
        f=(base+i*4+0,base+i*4+1,base+i*4+2,base+i*4+3);lo_=[L(i,0),L(i,1),L(i,2),L(i,3)]
        if not rv:f=f[::-1];lo_=lo_[::-1]
        fs.append(f);loc+=lo_;rects.append((len(fs)-1,1,w*T,h*T,'e%d'%rv));pnt+=[pa]*4
# shelf pack
order=sorted(range(len(rects)),key=lambda i:(-rects[i][3],-rects[i][2]));pos={}
def pack(sc):
    x=y=3.;sh=0;pos.clear()
    for i in order:
        w,h=rects[i][2]*sc,rects[i][3]*sc
        if x+w+3>S:x=3.;y+=sh+5;sh=0
        pos[i]=(x,y,w,h);x+=w+5;sh=max(sh,h)
    return y+sh+3<S
sc=1.3
while not pack(sc):sc*=.99
print('pack',sc,T*sc,'px/m')
uv=[None]*len(fs)
for i,(f0,sg,l,w,ty) in enumerate(rects):
    x,y,w_,h_=pos[i]
    if ty=='s':
        for j in range(sg):
            a,b=x+w_*j/sg,x+w_*(j+1)/sg;uv[f0+j]=[(a,y),(b,y),(b,y+h_),(a,y+h_)][::-1]
    else:
        q=[(x,y),(x+w_,y),(x+w_,y+h_),(x,y+h_)];uv[f0]=q if ty=='e1' else q[::-1]
U=[(a/S,b/S) for f in uv for(a,b) in f]
cr=mk('Empty_crate',vs,fs,U,smooth=False)
at=cr.data.attributes.new('loc','FLOAT_VECTOR','CORNER');at.data.foreach_set('vector',np.array(loc,np.float32).ravel())
at=cr.data.attributes.new('pnt','FLOAT','CORNER');at.data.foreach_set('value',np.array(pnt,np.float32))
bm=bmesh.new();bm.from_mesh(cr.data);print('crate vol',bm.calc_volume());bm.free()
# nails
nails=[]
for s in(-1,1):
    for q in(-1,1):
        for z in(.03,.06,.098,.132):nails.append(Vector((s*(W/2-.032+rng.uniform(-.003,.003)),q*D/2,z)))
        for z in(.035,.078):nails.append(Vector((s*W/2,q*(D/2-t-.02),z)))
m=bpy.data.materials.new('CrateWood');m.use_nodes=True;nt=m.node_tree;N=nt.nodes;lk=nt.links;P=N['Principled BSDF'];P.inputs['Roughness'].default_value=.82
def nd(ty,**k):
    x=N.new(ty)
    for a,b in k.items():
        if a[0]=='_':x.inputs[a[1:].replace('_',' ')].default_value=b
        else:setattr(x,a,b)
    return x
def mth(op,a,b=None,c=None,cl=False):
    x=nd('ShaderNodeMath',operation=op,use_clamp=cl)
    for i,v in enumerate((a,b,c)):
        if v is None:continue
        if hasattr(v,'links') or hasattr(v,'is_output'):lk.new(v,x.inputs[i])
        else:x.inputs[i].default_value=v
    return x.outputs[0]
def mp(v,a,b,c=0,d=1):
    x=nd('ShaderNodeMapRange',interpolation_type='SMOOTHSTEP',_From_Min=a,_From_Max=b,_To_Min=c,_To_Max=d);lk.new(v,x.inputs[0]);return x.outputs[0]
def mixc(f,a,b):
    x=nd('ShaderNodeMix',data_type='RGBA')
    for so,v in((x.inputs[0],f),(x.inputs[6],a),(x.inputs[7],b)):
        if hasattr(v,'is_output'):lk.new(v,so)
        elif isinstance(v,tuple):so.default_value=(*v,1)
        else:so.default_value=v
    return x.outputs[2]
A=nd('ShaderNodeAttribute',attribute_name='loc').outputs['Vector']
def nz(scale,s=1,det=4,dist=0):
    v=nd('ShaderNodeVectorMath',operation='MULTIPLY');lk.new(A,v.inputs[0]);v.inputs[1].default_value=scale
    x=nd('ShaderNodeTexNoise',_Scale=s,_Detail=det,_Distortion=dist);lk.new(v.outputs[0],x.inputs['Vector']);return x.outputs[0]
gr=nz((5,170,170),1,4,.6);fine=nz((14,650,650),1,2);blot=nz((9,18,18),1,4);wormy=nz((3.5,34,34),1,2,1.2);big=nz((.8,.8,.8),1,0)
ring=mth('PINGPONG',mth('MULTIPLY',wormy,9.),.5);ring=mp(ring,0,.34)
c=mixc(mp(gr,.3,.7),(.20,.115,.055),(.50,.335,.19));c=mixc(mth('MULTIPLY',mth('SUBTRACT',1.,ring),.5),c,(.17,.09,.04))
c=mixc(mp(blot,.42,.72,0,.62),c,(.40,.355,.29))      # silvered by salt and sun
c=mixc(mp(fine,.62,.75,0,.55),c,(.10,.06,.035))
bev=nd('ShaderNodeBevel',samples=6,_Radius=.0035);geo=nd('ShaderNodeNewGeometry')
dt=nd('ShaderNodeVectorMath',operation='DOT_PRODUCT');lk.new(bev.outputs[0],dt.inputs[0]);lk.new(geo.outputs['Normal'],dt.inputs[1])
edge=mp(dt.outputs['Value'],.995,.90)
pa=nd('ShaderNodeAttribute',attribute_name='pnt').outputs['Fac']
wear=mth('ADD',mth('ADD',mp(blot,.35,.7,0,.5),mp(gr,.35,.75,0,.6)),mth('MULTIPLY',edge,.7))
pm=mth('MULTIPLY',pa,mp(wear,.45,.74,1,0))
pc=mixc(mp(blot,.3,.7),(.035,.135,.23),(.085,.235,.33))
c=mixc(mth('MULTIPLY',pm,.93),c,pc)
c=mixc(mth('MULTIPLY',edge,.42),c,(.58,.44,.28))
# nails: rusty heads with a streak below
if 1:
    pos_=geo.outputs['Position'];nmask=None
    for q in nails:
        s=nd('ShaderNodeVectorMath',operation='SUBTRACT');lk.new(pos_,s.inputs[0]);s.inputs[1].default_value=q
        l=nd('ShaderNodeVectorMath',operation='LENGTH');lk.new(s.outputs[0],l.inputs[0]);nmask=l.outputs['Value'] if nmask is None else mth('MINIMUM',nmask,l.outputs['Value'])
    c=mixc(mp(nmask,.016,.004,0,.55),c,(.13,.055,.025));c=mixc(mp(nmask,.0052,.0042),c,(.055,.035,.028))
aon=nd('ShaderNodeAmbientOcclusion',samples=16,_Distance=.09)
k=mp(aon.outputs['AO'],0,1,.0,1.);k=mth('ADD',mth('MULTIPLY',aon.outputs['AO'],.80),.20)
c=mixc(k,(.028,.018,.012),c)
lk.new(c,P.inputs['Base Color'])
hgt=mth('ADD',mth('ADD',mth('MULTIPLY',gr,.6),mth('MULTIPLY',fine,.35)),mth('MULTIPLY',mp(nmask,.0062,.0048),.55))
hgt=mth('ADD',hgt,mth('MULTIPLY',pm,.12))
bp=nd('ShaderNodeBump',_Distance=.0022,_Strength=1.);lk.new(hgt,bp.inputs['Height']);lk.new(bev.outputs[0],bp.inputs['Normal']);lk.new(bp.outputs[0],P.inputs['Normal'])
cr.data.materials.append(m)
ground=mk('gr',[(-3,-3,0),(3,-3,0),(3,3,0),(-3,3,0)],[(0,1,2,3)])
cc=bake('DIFFUSE',[],cr,S,'tex/Crate_c.jpg',samples=4);nn=bake('NORMAL',[],cr,S,'tex/Crate_n.jpg',samples=6)
cr.data.materials.clear();cr.data.materials.append(imat('CrateWood','tex/Crate_c.jpg',normal='tex/Crate_n.jpg',rv=.8))
for a in('loc','pnt'):cr.data.attributes.remove(cr.data.attributes[a])
print('crate tris',tris(cr))
# ================= fish paint: atlas rows  sardine | mullet | weed
n=2048
def prof(t,sp):
    "top, bottom of the body at t (0 nose .. 1 tail root), in fish lengths"
    q=np.clip(t,0,1)
    if sp==0:
        up=.082*np.sin(np.pi*np.clip(q*.93+.035,0,1)**.62)**.8;dn=-.092*np.sin(np.pi*np.clip(q*.93+.035,0,1)**.66)**.85
    else:
        up=.115*np.sin(np.pi*np.clip(q*.92+.05,0,1)**.52)**.85;dn=-.085*np.sin(np.pi*np.clip(q*.92+.04,0,1)**.60)**.7
    return np.maximum(up,.012),np.minimum(dn,-.012)
BL=.84 # body share of the length
fish_c=np.zeros((n,n,3),np.float32);fish_h=np.zeros((n,n),np.float32)
hn=int(n*.4)
vv,uu=np.mgrid[0:hn,0:n].astype(np.float32);uu/=n;yy=(vv/hn-.5)*.4   # y in fish lengths
nA=fbm(n,40,40,1)[:hn];nB=fbm(n,8,8,2)[:hn];nC=fbm(n,12,120,3)[:hn];nD=fbm(n,120,10,7)[:hn]
for sp in(0,1):
    t=uu/BL;up,dn=prof(t,sp);h=np.where(yy>0,yy/up,yy/-dn) # -1..1
    row=np.floor((yy+.2)/.0085);sx=(uu/.0105+.5*(row%2))%1;sy=((yy+.2)/.0085)%1
    sc_=np.sqrt((sx-.15)**2*.8+(sy-.5)**2);scale=ss(.35,.62,sc_)
    if sp==0:
        back=np.array([.050,.125,.165],np.float32);mid=np.array([.27,.42,.42],np.float32);sil=np.array([.74,.78,.78],np.float32);bel=np.array([.93,.92,.88],np.float32)
        hh=h+(nB-.5)*.25
        c=mix(np.broadcast_to(bel,(hn,n,3)),sil,ss(-.75,-.35,hh));c=mix(c,[.66,.66,.56],np.exp(-((hh-.12)/.13)**2)*.75)
        c=mix(c,mid,ss(.12,.34,hh));c=mix(c,back,ss(.30,.62,hh))
        bars=ss(.15,.6,np.sin(uu*150+np.sin(yy*95+uu*9)*1.5+(nA-.5)*3))*ss(.2,.42,h)*ss(.2,.3,t)
        c=mix(c,[.022,.05,.075],bars*.85)
        spots=ss(.0085,.006,np.hypot(((uu-.25)%.062)-.031,yy-.006))*ss(.24,.26,t)*ss(.75,.7,t);c=mix(c,[.12,.19,.22],spots*.7)
        c=mix(c,[.85,.66,.68],np.exp(-((h+.25)/.18)**2)*.28*nB)
        headc=np.array([.42,.47,.43],np.float32);gx=.225
    else:
        c=mix(np.broadcast_to(np.array([.95,.80,.72],np.float32),(hn,n,3)),[.88,.53,.43],ss(-.7,-.1,h+(nB-.5)*.3));c=mix(c,[.68,.25,.19],ss(.1,.75,h+(nB-.5)*.3))
        for y0 in(.02,-.018):c=mix(c,[.93,.66,.22],np.exp(-((yy-y0)/.007)**2)*.6)
        headc=np.array([.76,.38,.30],np.float32);gx=.25
    body=ss(gx-.004,gx+.004,t+.06*h*h-0.02)
    c=c*(1-(.13*scale*body)[...,None]);c=c+(.05*(1-scale)*body*ss(.7,.2,np.abs(h)))[...,None]
    H=(.5-.5*scale)*body*.26
    c=mix(c,headc*(.7+.6*nA)[...,None]*(1+.5*ss(.3,-.5,h))[...,None],(1-body)*.6)
    gill=np.exp(-((t+.06*h*h-.02-gx)/.0055)**2)*ss(.85,.7,np.abs(h));c=mix(c,[.17,.05,.045] if sp==0 else [.33,.05,.04],gill*.9);H-=gill*.5
    g2=np.exp(-((t+.05*h*h-gx*.72)/.004)**2)*ss(.6,.4,np.abs(h+.1));c*=(1-.35*g2)[...,None]
    mo=np.exp(-((yy+.012+t*.16)/.0022)**2)*ss(.085,.07,t);c*=(1-.75*mo)[...,None]
    ex,ey=.075*BL+.006,.016 if sp==0 else .034
    r=np.hypot(uu-ex,yy-ey);R0=.0195
    c=mix(c,[.12,.11,.10],ss(R0+.003,R0,r));c=mix(c,[.88,.80,.55] if sp==0 else[.93,.75,.5],ss(R0-.002,R0-.004,r));c=mix(c,[.015,.018,.022],ss(.0125,.0108,r));c=mix(c,[1,1,1],ss(.0042,.003,np.hypot(uu-ex+.005,yy-ey-.005)))
    H+=ss(R0+.003,R0-.004,r)*.6
    # fins outside the body, tail
    out=np.maximum(ss(.96,1.0,t),ss(1.02,1.12,np.abs(h)))
    ray=.5+.5*np.sin(np.arctan2(yy,uu-(BL-.05))*95)
    fc=np.array([.33,.36,.32] if sp==0 else[.82,.45,.33],np.float32)*(.55+.6*ray)[...,None]
    c=mix(c,fc,out);H=H*(1-out)+ray*.35*out
    # pectoral fin painted flat on the side
    ang=np.arctan2(yy+.030,uu-(gx*BL+.012));rr=np.hypot(yy+.030,uu-(gx*BL+.012))
    pf=ss(.105,.095,rr/(1-.0*rr))*ss(.36,.30,np.abs(ang+.12));pr=.5+.5*np.sin(ang*70)
    c=mix(c,fc[...]*0+np.array([.50,.50,.44] if sp==0 else[.93,.55,.35],np.float32)*(.6+.5*pr)[...,None],pf*.85);H+=pf*(.3+.2*pr)
    fish_c[sp*hn:(sp+1)*hn]=c;fish_h[sp*hn:(sp+1)*hn]=H+.4
w0=2*hn;hh_=n-w0
wv,wu=np.mgrid[0:hh_,0:n].astype(np.float32)/n
q=fbm(n,6,60,11)[:hh_];q2=fbm(n,50,50,12)[:hh_];stw=np.abs((wv/(hh_/n))-.5)*2
wd=mix(np.broadcast_to(np.array([.10,.17,.07],np.float32),(hh_,n,3)),[.25,.33,.12],ss(.4,.7,q));wd=mix(wd,[.20,.15,.06],ss(.5,.75,q2)*.6);wd*=(.75+.35*np.exp(-(stw/.12)**2))[...,None]
fish_c[w0:]=wd;fish_h[w0:]=.4+.35*q+.3*np.exp(-(stw/.12)**2)
sm=lambda a:cv2.resize(a,(1024,1024),interpolation=cv2.INTER_AREA)
save('tex/Fish_c.jpg',sm(np.clip(fish_c,0,1)),92)
hs=cv2.GaussianBlur(fish_h,(0,0),1.5);gx_=cv2.Sobel(hs,cv2.CV_32F,1,0)*1.1;gy_=cv2.Sobel(hs,cv2.CV_32F,0,1)*1.1
nr=np.dstack([-gx_,-gy_,np.ones_like(hs)]);nr/=np.linalg.norm(nr,axis=2,keepdims=True);save('tex/Fish_n.jpg',sm(nr*.5+.5),90)
def fish(sp,bend,L,plump):
    st=[0,.045,.13,.26,.42,.6,.78,.93,1.0];ar=8;vs=[];fs=[];uv=[]
    def UV(x,y):return(min(max(x,.002),.998),(sp*.4+(np.clip(y,-.19,.19)/.4+.5)*.4))
    raw=[]
    for tt in st:
        u_,d_=prof(np.float32(tt),sp);wd_=.052*plump*float((np.sin(np.pi*min(1,tt*.9+.06)**.6))**.75)+.004
        if tt==0:u_,d_,wd_=u_*.45,d_*.45,wd_*.5
        for k in range(ar):
            a=2*math.pi*k/ar;yy_=math.sin(a);raw.append((tt*BL,(u_ if yy_>0 else -d_)*yy_,wd_*math.cos(a)))
    n0=len(raw)
    for i in range(len(st)-1):
        for k in range(ar):
            l=(k+1)%ar;fs.append((i*ar+k,i*ar+l,(i+1)*ar+l,(i+1)*ar+k)[::-1])
    fs.append(tuple(range(ar)))
    # tail (a shallow forked fan with a crease) and dorsal, both sides
    e=(len(st)-1)*ar;yt=.105 if sp==0 else .095
    b=len(raw);raw+=[(BL-.012,.013,0),(BL-.012,-.013,0),(1.0,yt,.008),(.945,0,-.004),(1.0,-yt,.008)]
    fs+=[(b,b+3,b+2),(b,b+1,b+3),(b+1,b+4,b+3)];fs+=[f[::-1] for f in fs[-3:]]
    b=len(raw);u1=float(prof(np.float32(.42),sp)[0]);u2=float(prof(np.float32(.62),sp)[0]);raw+=[(.40*BL,u1-.006,0),(.46*BL,u1+.05,.006),(.62*BL,u2-.004,0)]
    fs+=[(b,b+1,b+2),(b+2,b+1,b)]
    for f in fs:
        for i in f:uv.append(UV(raw[i][0],raw[i][1]))
    for(x,y,z) in raw:
        s=(x-.5)*2;vs.append(((x-.5)*L,y*L,z*L+bend*L*(s*s-.33)))   # lies on its side: z is up
    return vs,fs,uv
protos=[]
spec=[]
for layer,cnt in((0,14),(1,13),(2,5)):
    for k in range(cnt):
        sp=1 if layer==2 and k<3 else 0
        L=rng.uniform(.235,.275) if sp==0 else rng.uniform(.215,.235)
        if layer<2:
            cx=-1 if k%2 else 1;x=cx*.139+rng.uniform(-.008,.008);y=-.155+(k//2)*.0515;yaw=(0 if cx>0 else math.pi)+rng.gauss(0,.13)
            if layer==1:yaw+=math.pi if rng.random()<.35 else 0;y+=.02
        else:
            x,y,yaw=[(-.12,-.05,.7),(-.02,.03,.35),(.05,-.06,.95),(.16,.07,2.7),(-.16,.09,-.35)][k]
        spec.append((sp,L,x,y,.09+layer*.075+rng.uniform(0,.02),yaw,rng.uniform(-.035,.05),rng.uniform(.9,1.15),rng.random()<.5))
sc_=bpy.context.scene;bpy.ops.rigidbody.world_add();rw=sc_.rigidbody_world;rw.substeps_per_frame=12;rw.solver_iterations=30;sc_.frame_end=220;rw.point_cache.frame_end=220
def rb(o,ty,sh):
    bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.rigidbody.object_add(type=ty);r=o.rigid_body;r.collision_shape=sh;r.friction=.28;r.use_margin=True;r.collision_margin=.0008;r.restitution=0
    if ty=='ACTIVE':r.mass=.15;r.linear_damping=.3;r.angular_damping=.5
FL=.030
for c_,s_ in(((0,0,FL-.05),(.8,.6,.1)),((0,.236,.3),(.8,.1,.8)),((0,-.236,.3),(.8,.1,.8)),((.336,0,.3),(.1,.6,.8)),((-.336,0,.3),(.1,.6,.8))):
    bpy.ops.mesh.primitive_cube_add(size=1,location=c_);o=bpy.context.object;o.scale=s_;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.name='wall';rb(o,'PASSIVE','BOX')
F=[]
for i,(sp,L,x,y,z,yaw,bend,pl,flip) in enumerate(spec):
    a=fish(sp,bend,L,pl);o=mk('fish%d'%i,*a);o.location=(x,y,z);o.rotation_euler=(math.pi if flip else 0,0,yaw);F.append(o);rb(o,'ACTIVE','CONVEX_HULL')
for f in range(1,221):sc_.frame_set(f)
dg=bpy.context.evaluated_depsgraph_get()
ms=[o.evaluated_get(dg).matrix_world.copy() for o in F]
for o,mw in zip(F,ms):
    bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.rigidbody.object_remove();o.matrix_world=mw
for o in [o for o in bpy.data.objects if o.name.startswith('wall')]:bpy.data.objects.remove(o)
sc_.frame_set(1)
print('fish z',[round(m.translation.z,3) for m in ms])
# weed: bed and a few blades
def wuv(a,b):return(a,.8+.2*b)
bed=mk('bed',[(-.286,-.186,FL+.004),(.286,-.186,FL+.004),(.286,.186,FL+.004),(-.286,.186,FL+.004)],[(0,1,2,3)],[wuv(0,0),wuv(1,0),wuv(1,1),wuv(0,1)])
bl=[]
from mathutils.bvhtree import BVHTree
V_=[];F_=[]
for o in F:
    b=len(V_);V_+=[o.matrix_world@v.co for v in o.data.vertices];F_+=[tuple(b+i for i in p.vertices) for p in o.data.polygons]
bv=BVHTree.FromPolygons(V_,F_)
def top(x,y):
    h=[]
    for dx in(-.007,.007):
        for dy in(-.007,.007):
            q=bv.ray_cast(Vector((x+dx,y+dy,.4)),Vector((0,0,-1)))[0];h.append(q.z if q else FL)
    return max(h)
for i in range(8):
    a=rng.uniform(0,6.28);px=max(-.25,min(.25,.33*math.cos(a)));py=max(-.16,min(.16,.24*math.sin(a)));yaw=a+rng.uniform(-.6,.6);L=rng.uniform(.11,.17);v_=[];f_=[];u_=[];zz=[]
    for k in range(6):
        q=k/5;w=.011*math.sin(math.pi*(q*.85+.1))+.002;cx=px+math.cos(yaw)*(q-.5)*L;cy=py+math.sin(yaw)*(q-.5)*L+.006*math.sin(q*7+i)
        cx=max(-.276,min(.276,cx));cy=max(-.176,min(.176,cy))
        z=top(cx,cy)+.003
        zz.append(z);z=z if k==0 else max(z,zz[-2]-.012)
        for s in(-1,1):v_.append((cx-math.sin(yaw)*w*s,cy+math.cos(yaw)*w*s,z+.004*s))
    for k in range(5):f_.append((2*k,2*k+1,2*k+3,2*k+2)[::-1]);u_+=[wuv(k/5,0),wuv(k/5,1),wuv((k+1)/5,1),wuv((k+1)/5,0)][::-1]
    bl.append(mk('bl',v_,f_,u_))
fo=join(F+[bed]+bl,'Full_fish')
bpy.context.view_layer.objects.active=fo;bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
z=np.array([v.co.z for v in fo.data.vertices]);print('fish tris',tris(fo),'zmax',z.max(),'zmin',z.min())
fo.data.materials.clear();fm=imat('CrateFish','tex/Fish_c.jpg',normal='tex/Fish_n.jpg',rv=.27,dbl=True);fo.data.materials.append(fm)
ca=fo.data.color_attributes.new('Col','FLOAT_COLOR','CORNER');fo.data.color_attributes.active_color=ca
sc_.world.light_settings.distance=.12;sc_.cycles.samples=64
bpy.ops.object.select_all(action='DESELECT');fo.select_set(True);bpy.context.view_layer.objects.active=fo
bpy.ops.object.bake(type='AO',target='VERTEX_COLORS')
a=np.empty(len(ca.data)*4,np.float32);ca.data.foreach_get('color',a);a=a.reshape(-1,4);a[:,:3]=np.clip(.22+.95*a[:,:3]**.9,0,1);a[:,3]=1;ca.data.foreach_set('color',a.ravel())
x=fm.node_tree;at=x.nodes.new('ShaderNodeVertexColor');at.layer_name='Col';mx=x.nodes.new('ShaderNodeMix');mx.data_type='RGBA';mx.blend_type='MULTIPLY';mx.inputs[0].default_value=1
pb=x.nodes['Principled BSDF'];src=pb.inputs['Base Color'].links[0].from_socket;x.links.new(src,mx.inputs[6]);x.links.new(at.outputs[0],mx.inputs[7]);x.links.new(mx.outputs[2],pb.inputs['Base Color'])
bpy.data.objects.remove(ground)
e=bpy.data.objects.new('Empty',None);f=bpy.data.objects.new('Full',None)
for o in(e,f):sc_.collection.objects.link(o)
cr.parent=e;c2=bpy.data.objects.new('Full_crate',cr.data);sc_.collection.objects.link(c2);c2.parent=f;fo.parent=f
export([e,f],'out/fish_crate.glb')
e.location=(.0,.62,0)
stage();cam((.62,-1.05,.95),(0,.05,.05),58);render('c1.png',1000,700,24)
sc_.camera.location=(.15,-.5,.55);sc_.camera.rotation_euler=(Vector((0,0,.06))-Vector((.15,-.5,.55))).to_track_quat('-Z','Y').to_euler();render('c2.png',1000,700,24)
