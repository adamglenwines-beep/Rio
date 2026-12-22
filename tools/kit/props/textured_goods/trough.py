import sys,random;sys.path.insert(0,'.')
from lib import *
reset();S=1024
# carved stone shapes: a coarse block mesh, a smooth "carving" function and a fine copy for the bake
def nzv(p,s,o=0):return noise.noise(Vector((p.x*s+o,p.y*s+o*1.7,p.z*s-o)))
def block(name,sx,sy,z0,z1,seg,taper=0,cav=None,tag=0):
    """box with rounded edges; cav=(wall,floor) hollows it"""
    bm=bmesh.new();hx,hy=sx/2,sy/2
    def ring(ix,iy,z,rc):
        r=[];nx,ny=seg
        for (ax,ay,bx,by,m) in((-1,-1,1,-1,nx),(1,-1,1,1,ny),(1,1,-1,1,nx),(-1,1,-1,-1,ny)):
            for k in range(m):
                f=k/m
                if k==0:pass
                x=(ax+(bx-ax)*f)*ix;y=(ay+(by-ay)*f)*iy
                r.append((x,y,z))
        # chamfer the vertical corners: replace each corner by two points
        out=[];n=len(r);cs={0,nx,nx+ny,2*nx+ny}
        for i,p in enumerate(r):
            if i in cs:
                a=Vector(r[i-1]);b=Vector(r[(i+1)%n]);q=Vector(p);out+=[q+(a-q).normalized()*rc,q+(b-q).normalized()*rc]
            else:out.append(Vector(p))
        return [bm.verts.new(p) for p in out]
    e=.022;R=[]
    H=z1-z0
    lv=[(0,z0),(0,z0+H*.33),(0,z0+H*.66),(0,z1-e)] if H>.2 else [(0,z0+.0),(0,z1-e)]
    for d,z in lv:
        t=taper*(z-z0)/H;R.append(ring(hx-t,hy-t,z,.028))
    R.append(ring(hx-taper-e,hy-taper-e,z1,.022))
    if cav:
        w,fl=cav
        R.append(ring(hx-taper-w+.018,hy-taper-w+.018,z1,.03));R.append(ring(hx-taper-w,hy-taper-w,z1-.02,.035));R.append(ring(hx-taper-w-.012,hy-taper-w-.012,fl,.04))
    for a,b in zip(R,R[1:]):
        n=len(a)
        for i in range(n):bm.faces.new((a[i],a[(i+1)%n],b[(i+1)%n],b[i]))
    if name=='plinth':
        q=ring(hx-.09,hy-.09,z1,.02);a=R[-1];n=len(a)
        for i in range(n):bm.faces.new((a[i],a[(i+1)%n],q[(i+1)%n],q[i]))
    elif not cav:bm.faces.new(R[-1])
    me=bpy.data.meshes.new(name);bm.to_mesh(me);bm.free();o=bpy.data.objects.new(name,me);bpy.context.scene.collection.objects.link(o)
    return o
WL=.475
def carve(p,n,tag,fine):
    """moves a point of the stone: broad wear always, chips and tool marks only on the fine copy"""
    q=p.copy();d=0
    d+=.010*nzv(p,2.3,tag*7.1)+.005*nzv(p,6,tag*3.3)
    if tag==0 and p.z>.5:          # lip worn down where people lean and buckets rest
        q.z-=.020*math.exp(-((p.x+.28)/.17)**2)*(p.y<0)+.010*math.exp(-((p.x-.36)/.12)**2)*(p.y<0)+.006*(1+nzv(p,4))
        ox=math.exp(-((p.x+.62)/.045)**4)*(p.y<-.15) # overflow notch
        q.z-=.030*ox
    if fine:
        e=0
        if tag==0 and p.y<0 and abs(n.y)>.8 and p.z<.5 and p.y<-.24:       # sunk panel on the front
            ax=abs(abs(p.x)-0)
            inn=min(.79-abs(p.x),p.z-.165,.455-p.z)
            t=min(1,max(0,(inn+.004)/.012));e-=.0105*t*t*(3-2*t)
            if inn<0:e+=.0008
        g=nzv(p,11,2);chip=max(0,g-.22)*.05;e-=chip*(1 if abs(max(abs(n.x),abs(n.y),abs(n.z)))<.96 else .12)
        e+=.0024*nzv(p,24,5)+.0012*nzv(p,60,9)
        d+=e
    return q+n*d
def finish(o,tag):
    lo=o;me=lo.data
    hi=o.copy();hi.data=me.copy();bpy.context.scene.collection.objects.link(hi)
    bpy.context.view_layer.objects.active=hi
    m=hi.modifiers.new('a','SUBSURF');m.subdivision_type='SIMPLE';m.levels=5 if tag==0 else 5;bpy.ops.object.modifier_apply(modifier='a')
    m=hi.modifiers.new('b','SMOOTH');m.iterations=14;m.factor=.5;bpy.ops.object.modifier_apply(modifier='b')
    for ob,fi in((lo,False),(hi,True)):
        ns=[v.normal.copy() for v in ob.data.vertices];cs=[v.co.copy() for v in ob.data.vertices]
        for v,a,b in zip(ob.data.vertices,cs,ns):v.co=carve(a,b,tag,fi)
        ob.data.polygons.foreach_set('use_smooth',[True]*len(ob.data.polygons));ob.data.update()
    return lo,hi
L,Hs=[],[]
def put(o,tag,loc=(0,0,0)):
    a,b=finish(o,tag)
    for q in(a,b):
        for v in q.data.vertices:v.co+=Vector(loc)
    L.append(a);Hs.append(b)
put(block('body',1.76,.585,.075,.55,(8,3),.012,(.088,.40)),0)
put(block('plinth',1.80,.625,0,.085,(6,2),.004),1)
px=.9+.165
put(block('post',.29,.30,0,1.0,(1,1),.012),2,(px,0,0))
put(block('cap',.375,.375,.985,1.075,(2,2),.0),3,(px,0,0))
put(block('cap2',.27,.27,1.06,1.125,(1,1),.045),4,(px,0,0))
# round carved boss the spout comes out of
def lathe(prof,seg,m):
    vs=[];fs=[]
    for(r,z) in prof:
        for k in range(seg):
            a=2*math.pi*k/seg;vs.append(m@Vector((r*math.cos(a),r*math.sin(a),z)))
    for i in range(len(prof)-1):
        for k in range(seg):l=(k+1)%seg;fs.append((i*seg+k,i*seg+l,(i+1)*seg+l,(i+1)*seg+k))
    fs.append(tuple((len(prof)-1)*seg+k for k in range(seg)));return vs,fs
bz=.80;Mb=Matrix.Translation((px-.128,0,bz))@Matrix.Rotation(math.radians(-90),4,'Y')
a=lathe([(.088,-.01),(.088,.012),(.076,.022),(.066,.014),(.045,.016),(.034,.030),(.0,.032)][:-1],16,Mb);o=mk('boss',*a);L.append(o)
a=[(.088,-.01),(.088,.010),(.084,.018),(.076,.022),(.070,.019),(.066,.013),(.056,.012),(.045,.015),(.036,.028),(.02,.031)]
vs,fs=lathe(a,96,Mb)
hb=mk('bossh',vs,fs)
for v in hb.data.vertices:   # petals
    q=Mb.inverted()@v.co;r=math.hypot(q.x,q.y);an=math.atan2(q.y,q.x)
    if .036<r<.069:q.z+=.007*abs(math.cos(an*4))**.7*math.sin((r-.036)/.033*math.pi);v.co=Mb@q
Hs.append(hb)
sp=[(px-.13,0,bz),(px-.19,0,bz+.006),(px-.235,0,bz+.002),(px-.262,0,bz-.018),(px-.27,0,bz-.045)]
sv=sweep(sp,lambda t:.0165+.003*(t>.99)-.002*t,8);iron=mk('spout',*sv[:2]);L.append(iron);ih=iron.copy();ih.data=iron.data.copy();bpy.context.scene.collection.objects.link(ih)
lo=join(L,'Trough')
# drop faces nobody can see (undersides)
bm=bmesh.new();bm.from_mesh(lo.data);bm.normal_update();bm.to_mesh(lo.data);bm.free()
bpy.context.view_layer.objects.active=lo;lo.select_set(True)
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(58),island_margin=.006,area_weight=.3,scale_to_bounds=False);bpy.ops.object.mode_set(mode='OBJECT')
lo.data.uv_layers[0].name='UVMap'
print('trough tris',tris(lo))
# ---- stone material on the fine copy
def mat(name):
    m=bpy.data.materials.new(name);m.use_nodes=True;return m,m.node_tree
m,nt=mat('st');N=nt.nodes;lk=nt.links;P=N['Principled BSDF']
def nd(ty,**k):
    x=N.new(ty)
    for a,b in k.items():
        if a[0]=='_':x.inputs[a[1:].replace('_',' ')].default_value=b
        else:setattr(x,a,b)
    return x
def mth(op,a,b=None):
    x=nd('ShaderNodeMath',operation=op)
    for i,v in enumerate((a,b)):
        if v is None:continue
        if hasattr(v,'is_output'):lk.new(v,x.inputs[i])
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
geo=nd('ShaderNodeNewGeometry');pos=geo.outputs['Position'];nor=geo.outputs['Normal']
sx=nd('ShaderNodeSeparateXYZ');lk.new(pos,sx.inputs[0]);x_,y_,z_=sx.outputs
sn=nd('ShaderNodeSeparateXYZ');lk.new(nor,sn.inputs[0]);nx,ny,nz_=sn.outputs
def nz(s,det=5,rough=.6,sc=(1,1,1),dist=0):
    v=nd('ShaderNodeVectorMath',operation='MULTIPLY');lk.new(pos,v.inputs[0]);v.inputs[1].default_value=sc
    t=nd('ShaderNodeTexNoise',_Scale=s,_Detail=det,_Roughness=rough,_Distortion=dist);lk.new(v.outputs[0],t.inputs['Vector']);return t.outputs[0]
big=nz(2.2,3);med=nz(9,6,.65);fin=nz(70,4,.7);spk=nz(190,2);vein=nz(3.2,4,.55,(1,1,2.5),1.4)
c=mixc(mp(big,.35,.65),(.165,.145,.118),(.36,.315,.245))
c=mixc(mp(med,.38,.68,0,.6),c,(.45,.395,.305))
c=mixc(mp(fin,.55,.72,0,.45),c,(.13,.12,.105))
c=mixc(mp(spk,.62,.72,0,.35),c,(.60,.56,.48))
v=mth('ABSOLUTE',mth('SUBTRACT',vein,.5));c=mixc(mp(v,.012,.0,0,.45),c,(.66,.62,.54))
# worn, paler edges and dirty hollows
pt=geo.outputs['Pointiness'];c=mixc(mp(pt,.515,.57,0,.6),c,(.62,.575,.49));c=mixc(mp(pt,.488,.44,0,.75),c,(.075,.068,.055))
# ochre lichen on tops, algae and damp low down and by the water
up=mp(nz_,.2,.8);li=nz(17,5,.7)
lm=mth('MULTIPLY',mp(li,.585,.64),mth('ADD',mth('MULTIPLY',up,.75),.12));lm=mth('MULTIPLY',lm,mp(z_,.35,.6));c=mixc(mth('MULTIPLY',lm,.75),c,(.46,.33,.10))
l2=mth('MULTIPLY',mp(nz(13,5,.7,(1.3,1.1,1)),.60,.66),mth('ADD',mth('MULTIPLY',up,.6),.3));c=mixc(mth('MULTIPLY',l2,.6),c,(.62,.62,.55))
damp=mp(mth('ADD',z_,mth('MULTIPLY',mth('SUBTRACT',med,.5),.35)),.20,.02);c=mixc(mth('MULTIPLY',damp,.62),c,(.075,.078,.05))
mossn=mth('MULTIPLY',mp(mth('ADD',z_,mth('MULTIPLY',mth('SUBTRACT',li,.5),.55)),.15,.045),mp(li,.40,.55));c=mixc(mth('MULTIPLY',mossn,.85),c,(.085,.125,.03))
# streak under the overflow notch, and the wet run down the post under the spout
def streak(axis,c0,w,zt,face):
    d=mth('ABSOLUTE',mth('ADD',mth('SUBTRACT',axis,c0),mth('MULTIPLY',mth('SUBTRACT',nz(5,2,.5,(1,1,.5)),.5),.07)))
    s=mp(d,w,w*.35);s=mth('MULTIPLY',s,mp(z_,zt+.02,zt-.04));return mth('MULTIPLY',s,face)
s1=streak(x_,-.62,.075,.54,mp(ny,-.1,-.6));s2=streak(y_,0,.075,.80,mp(nx,-.3,-.8));s2=mth('MULTIPLY',s2,mp(x_,.85,.9))
s=mth('MAXIMUM',s1,s2);c=mixc(mth('MULTIPLY',s,.8),c,(.060,.075,.035))
ins=mth('MULTIPLY',mth('MULTIPLY',mp(z_,WL+.045,WL+.005),mp(mth('ABSOLUTE',y_),.235,.215)),mp(mth('ABSOLUTE',x_),.825,.80));c=mixc(mth('MULTIPLY',ins,.9),c,(.04,.06,.022))
ao=nd('ShaderNodeAmbientOcclusion',samples=12,_Distance=.22);k=mth('ADD',mth('MULTIPLY',ao.outputs['AO'],.78),.22);c=mixc(k,(.02,.018,.014),c)
lk.new(c,P.inputs['Base Color'])
wet=mth('MAXIMUM',mth('MAXIMUM',s,ins),mth('MULTIPLY',damp,.35));lk.new(mth('SUBTRACT',.88,mth('MULTIPLY',wet,.5)),P.inputs['Roughness'])
# diagonal chisel strokes
co=nd('ShaderNodeCombineXYZ');al=mth('ADD',mth('ADD',x_,y_),mth('MULTIPLY',z_,.62));lk.new(al,co.inputs[0]);lk.new(mth('MULTIPLY',z_,.18),co.inputs[1])
dd=nd('ShaderNodeVectorMath',operation='SCALE');lk.new(co.outputs[0],dd.inputs[0]);dd.inputs[3].default_value=1
wv=nd('ShaderNodeTexWave',_Scale=17.,_Distortion=5.,_Detail=2.,_Detail_Scale=2.2);lk.new(dd.outputs[0],wv.inputs['Vector'])
tool=mth('MULTIPLY',mth('POWER',wv.outputs['Fac'],1.6),mth('MULTIPLY',mp(nz_,.6,.25),mp(med,.40,.62)))
h=mth('ADD',mth('ADD',mth('MULTIPLY',tool,.40),mth('MULTIPLY',fin,.42)),mth('MULTIPLY',med,.7))
bp=nd('ShaderNodeBump',_Distance=.0055,_Strength=1.);lk.new(h,bp.inputs['Height']);lk.new(bp.outputs[0],P.inputs['Normal'])
for h_ in Hs:h_.data.materials.clear();h_.data.materials.append(m)
mi,nt=mat('iron');N=nt.nodes;lk=nt.links;P=N['Principled BSDF'];geo=nd('ShaderNodeNewGeometry');pos=geo.outputs['Position']
c=mixc(mp(nz(45,5,.7),.4,.65),(.035,.032,.03),(.16,.065,.028));lk.new(c,P.inputs['Base Color']);P.inputs['Roughness'].default_value=.5
bp=nd('ShaderNodeBump',_Distance=.002);lk.new(nz(90,3),bp.inputs['Height']);lk.new(bp.outputs[0],P.inputs['Normal'])
ih.data.materials.clear();ih.data.materials.append(mi)
gr=mk('gr',[(-4,-4,0),(4,-4,0),(4,4,0),(-4,4,0)],[(0,1,2,3)])
H_=Hs+[ih];print('fine tris',sum(tris(q) for q in H_))
cc=bake('DIFFUSE',H_,lo,S,None,.032,4);nn=bake('NORMAL',H_,lo,S,None,.032,4);rr=bake('ROUGHNESS',H_,lo,S,None,.032,1)
bad=(nn.sum(-1)<.25);print('miss',bad.mean());nn[bad]=(.5,.5,1);rr[bad]=.88
c8=(np.clip(cc,0,1)*255).astype(np.uint8);cb=cv2.dilate(((cc.max(-1)<.045)).astype(np.uint8),np.ones((3,3),np.uint8));print('cbad',cb.mean());cc=cv2.inpaint(c8,cb,4,cv2.INPAINT_TELEA).astype(np.float32)/255
nb=cv2.dilate(((nn[...,2]<.62)&(nn.sum(-1)>.25)|bad).astype(np.uint8),np.ones((5,5),np.uint8));print('nbad',nb.mean())
nn=cv2.inpaint((np.clip(nn,0,1)*255).astype(np.uint8),nb,5,cv2.INPAINT_TELEA).astype(np.float32)/255
cc=cv2.inpaint((cc*255).astype(np.uint8),cv2.dilate(((nn[...,2]<.62)|(cc.max(-1)<.16)).astype(np.uint8),np.ones((3,3),np.uint8)),4,cv2.INPAINT_TELEA).astype(np.float32)/255
save('tex/Trough_c.jpg',cc,91);save('tex/Trough_n.jpg',nn,90);save('tex/Trough_r.jpg',cv2.resize(rr,(512,512),interpolation=cv2.INTER_AREA),88)
lo.data.materials.clear();lo.data.materials.append(imat('TroughStone','tex/Trough_c.jpg',rough='tex/Trough_r.jpg',normal='tex/Trough_n.jpg'))
# ---- water: rings spreading from where the spout falls
n=1024;hx,hy=.805,.222;vv,uu=np.mgrid[0:n,0:n].astype(np.float32)/n;X=(uu*2-1)*hx;Y=(vv*2-1)*hy
sx_=px-.272;r=np.hypot(X-sx_,Y);f=fbm(n,7,3,3);f2=fbm(n,30,10,4)
h=np.zeros((n,n),np.float32)
for cx,cy,g in((sx_,0,1),(sx_,2*hy,.45),(sx_,-2*hy,.45),(2*hx-sx_,0,.45)):   # rings and their reflections off the walls
    q=np.hypot(X-cx,Y-cy)+(f-.5)*.02;h+=g*np.sin(q*2*math.pi/.052)*np.exp(-q*2.6)
h+=(f-.5)*1.3+(f2-.5)*.35
gx=cv2.Sobel(h,cv2.CV_32F,1,0,ksize=3)*n/(2*hx)/8*.0016;gy=cv2.Sobel(h,cv2.CV_32F,0,1,ksize=3)*n/(2*hy)/8*.0016
nr=np.dstack([-gx,-gy,np.ones_like(h)]);nr/=np.linalg.norm(nr,axis=2,keepdims=True)
ed=np.minimum(hx-np.abs(X),hy-np.abs(Y))
wc=mix(np.broadcast_to(np.array([.085,.175,.165],np.float32),(n,n,3)),[.13,.22,.17],ss(.4,.7,f));wc=mix(wc,[.10,.13,.07],ss(.05,.0,ed)*.8)
wc=mix(wc,[.30,.40,.38],ss(.55,1.0,h*np.exp(-r*3))*.35)
foam=ss(.055,.012,r+(f2-.5)*.05)*ss(.35,.6,fbm(n,60,20,9)+.25*(r<.02));wc=mix(wc,[.80,.86,.85],foam*.75)
rs=lambda a:cv2.resize(a.astype(np.float32),(512,256),interpolation=cv2.INTER_AREA)
save('tex/Water_c.jpg',rs(wc),90);save('tex/Water_n.jpg',rs(nr*.5+.5),92)
wa=mk('Water',[(-hx,-hy,WL),(hx,-hy,WL),(hx,hy,WL),(-hx,hy,WL)],[(0,1,2,3)],[(0,0),(1,0),(1,1),(0,1)]);wa.data.materials.append(imat('TroughWater','tex/Water_c.jpg',normal='tex/Water_n.jpg',rv=.07))
# ---- the falling water, its own node so the game can hide or animate it
z0=bz-.05;pts=[Vector((px-.270-.004*t-.001*math.sin(t*9),.001*math.sin(t*7),z0+(WL-.004-z0)*t)) for t in(0,.15,.35,.6,.85,1)]
st=mk('Stream',*sweep(pts,lambda t:.0125-.0045*math.sin(t*math.pi*.6)+.007*max(0,t-.85)/.15,7))
g=np.mgrid[0:128,0:64].astype(np.float32);sn_=fbm(256,2,24,5,3)[:64,:256]
save('tex/Stream_c.jpg',mix(np.broadcast_to(np.array([.52,.64,.66],np.float32),(64,256,3)),[.93,.97,.98],ss(.45,.7,sn_)),90)
st.data.materials.append(imat('TroughStream','tex/Stream_c.jpg',rv=.12))
rt=bpy.data.objects.new('Trough_root',None);bpy.context.scene.collection.objects.link(rt)
for o in(lo,wa,st):o.parent=rt
export([rt],'out/trough.glb');print('all tris',sum(tris(o) for o in(lo,wa,st)),lo.dimensions,'min z',min(v.co.z for v in lo.data.vertices))
