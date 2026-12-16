import math,random,sys,json,numpy as np,bpy
from mathutils import Vector,noise
import os;HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE);import hts
random.seed(11);PAD=2.3;AT=(57,60);SEA=-PAD
P=[Vector((p[0],-p[1])) for p in hts.REL['ceppo']];ENT=P[2].copy();SOUTH=min(P,key=lambda p:p.y);P=P[::-1]
def soften(P,D=4.6):
    o=[]
    for i,p in enumerate(P):
        a,b=P[i-1],P[(i+1)%len(P)]
        if (p-ENT).length<.1 or p is SOUTH:o.append(p.copy());continue
        u=p+(a-p).normalized()*min(D,(a-p).length*.46);w=p+(b-p).normalized()*min(D,(b-p).length*.46)
        o+=[(1-t)**2*u+2*t*(1-t)*p+t*t*w for t in(0,.25,.5,.75,1)]
    return o
P=soften(P);json.dump([[p.x+AT[0],-p.y+AT[1]] for p in P],open(HERE+'/ceppo_outline.json','w'))
def grow(P,m):
    o=[];n=len(P)
    for i in range(n):
        a,b,c=P[i-1],P[i],P[(i+1)%n];d=(b-a).normalized();e=(c-b).normalized();n1=Vector((d.y,-d.x));n2=Vector((e.y,-e.x));k=(n1+n2);o.append(b+k*(m/max(.45,k.dot(n1))) if k.dot(n1)>.45 else b+n1*m+d*m)
    return o
Q=grow(P,1.02);E2=min(Q,key=lambda p:(p-ENT).length)
g=lambda x,y:hts.h(AT[0]+x,AT[1]-y)-PAD
V=[];F=[];COL=[];NV=0
def chamfer(c,d,out,dims,tint,cut=None,ch=.16,jit=.06,rot=0,foot=None):
    """box with cut corners: dims = length, depth, height. d = along, out = facing"""
    global NV
    L,D,H=dims;k=[min(L,D,H)*ch]*3;d=Vector((d[0],d[1],0)).normalized();o=Vector((out[0],out[1],0)).normalized();z=Vector((0,0,1))
    if rot:
        d2=(d*math.cos(rot)+z*math.sin(rot));z=(z*math.cos(rot)-d*math.sin(rot));d=d2
    half=(L/2,D/2,H/2);ids={};pts=[];cols=[];jt={}
    for sx in(-1,1):
        for sy in(-1,1):
            for sz in(-1,1):
                jt=[random.uniform(-jit,jit)*q for q in(L*.5,D*.6,H)]
                for ax in range(3):
                    p=[sx*(half[0]-(0 if ax==0 else k[0])),sy*(half[1]-(0 if ax==1 else k[1])),sz*(half[2]-(0 if ax==2 else k[2]))]
                    p=[a+b for a,b in zip(p,jt)]
                    ids[(sx,sy,sz,ax)]=len(pts);pts.append(Vector(c)+d*p[0]+o*p[1]+z*p[2]);cols.append(ax)
    fs=[]
    for ax in range(3):
        a1,a2=(ax+1)%3,(ax+2)%3
        for s in(-1,1):
            q=[]
            for t1,t2 in((-1,-1),(1,-1),(1,1),(-1,1)):
                kx=[0,0,0];kx[ax]=s;kx[a1]=t1;kx[a2]=t2;q.append(ids[(*kx,ax)])
            fs.append(q if s>0 else q[::-1])
        for s1 in(-1,1):
            for s2 in(-1,1):
                q=[]
                for t in(-1,1):
                    kx=[0,0,0];kx[ax]=t;kx[a1]=s1;kx[a2]=s2;q.append((ids[(*kx,a1)],ids[(*kx,a2)]))
                r=[q[0][0],q[1][0],q[1][1],q[0][1]];fs.append(r)
    for sx in(-1,1):
        for sy in(-1,1):
            for sz in(-1,1):fs.append([ids[(sx,sy,sz,0)],ids[(sx,sy,sz,1)],ids[(sx,sy,sz,2)]])
    cc=Vector(c);keep=[]
    for f in fs:
        n=(pts[f[1]]-pts[f[0]]).cross(pts[f[2]]-pts[f[0]]);m=sum((pts[i] for i in f),Vector())/len(f)
        if n.dot(m-cc)<0:f=f[::-1];n=-n
        if n.length<1e-9:continue
        n.normalize()
        if cut and n.dot(Vector((out[0],out[1],0)))<cut:continue
        keep.append(f)
    add(pts,keep,[tint]*len(pts),cols if True else None,foot)
def add(pts,fs,tints,axs,foot=None):
    global NV
    for i,p in enumerate(pts):
        a=1.0
        V.append(p)
        wet=1.0
        zz=p.z+.18*noise.noise(p*1.3)
        if zz<SEA+.3:wet=.42+.58*max(0,(zz-SEA+.05)/.35) if zz>SEA-.05 else .42
        if foot is not None:a*=.6+.4*min(1,max(0,(p.z-foot)/.5))
        t=tints[i];gr=(1,1.04,.9) if wet<.9 else (1,1,1)
        COL.append((t[0]*a*wet*gr[0],t[1]*a*wet*gr[1],t[2]*a*wet*gr[2],axs[i] if axs else -1))
    F.extend([[i+NV for i in f] for f in fs]);NV+=len(pts)
vary=lambda c,s=.2:tuple(max(0,q*(1+random.uniform(-s,s)*.0+k)) for q in c) if (k:=random.uniform(-s,s)) is not None else c
TAN=[(.62,.45,.30),(.50,.38,.27),(.72,.55,.38),(.44,.35,.27),(.58,.40,.25),(.66,.54,.42)];GREY=[(.72,.63,.52),(.62,.55,.46),(.80,.72,.60)];DRY=[(.60,.48,.35),(.50,.42,.33),(.70,.58,.44)]
BACK=[]
def wall(a,b,ztop,zbot,rough):
    L=(b-a).length
    if L<.05:return
    d=(b-a)/L;o=Vector((d.y,-d.x));z=ztop;lo=min(zbot(a+(b-a)*t/12) for t in range(13));BACK.append([a-o*.14,b-o*.14,lo-.3,ztop-.02]);ph=random.random()*9
    while z>lo-.05:
        hh=random.uniform(.15,.24) if rough else random.uniform(.21,.31);s=-random.uniform(0,.3)
        while s<L:
            w=random.uniform(.22,.5) if rough else random.uniform(.34,.78);s0,s1=max(s,0),min(s+w,L);s+=w
            if s1-s0<.1:continue
            q=a+d*(s0+s1)/2
            if z<zbot(q)-.12:continue
            wv=0 if z==ztop else .035*math.sin(q.x*.9+q.y*.7+ph+z*2);tall=(not rough) and z<ztop-.3 and random.random()<.07
            pr=random.uniform(-.04,.05) if rough else random.uniform(-.025,.035)
            chamfer((q.x-o.x*(.15-pr),q.y-o.y*(.15-pr),z-hh/2+wv-(.1 if tall else 0)),d,o,(s1-s0-(.02 if not tall else .06),.34+(.05 if tall else 0),hh-.02+(.2 if tall else 0)),vary(random.choice(DRY if rough else TAN)),cut=-.25,ch=.2 if rough else .14,jit=.11 if rough else .05,rot=random.gauss(0,.05) if rough else random.gauss(0,.01),foot=zbot(q))
        z-=hh
def caps(a,b,z,wd,rough=False):
    L=(b-a).length
    if L<.05:return
    d=(b-a)/L;o=Vector((d.y,-d.x));s=0
    while s<L-.05:
        w=random.uniform(.55,.95) if not rough else random.uniform(.35,.7);w=L-s if L-s-w<.3 else w;q=a+d*(s+w/2)-o*(wd/2-.07)
        chamfer((q.x,q.y,z+random.uniform(-.012,.012)),d,o,(w-.02,wd+random.uniform(-.03,.03),.17),vary(random.choice(GREY),.12),ch=.17,jit=.04,rot=random.gauss(0,.008));s+=w
n=len(Q);TOP=.02
OUT=Vector((.80,.60)).normalized();SD=Vector((-OUT.y,OUT.x));SW=1.5
for i in range(n):
    a,b=Q[i].copy(),Q[(i+1)%n].copy();L=(b-a).length;d=(b-a)/L;o=Vector((d.y,-d.x))
    sea=o.x*.7-o.y*.7>.93
    if not sea and (a-E2).length<.1:a=a+d*2.6
    steps=max(1,round((b-a).length/1.5));zb=lambda q:g(q.x+o.x*.35,q.y+o.y*.35)
    RUN=[]
    for k in range(steps):
        u=a+(b-a)*k/steps;v=a+(b-a)*(k+1)/steps;mz=(zb(u)+zb(v))/2
        if sea and k==0:wall(a,b,TOP,zb,False)
        elif not sea and mz<-.3:
            if not RUN:RUN=[u,v]
            else:RUN[1]=v
        if RUN and (k==steps-1 or mz>=-.3):wall(RUN[0],RUN[1],TOP,zb,True);RUN=[]
        if sea or mz<-.3:caps(u,v,TOP+.09,.5,not sea)
        else:   # flush at the back: a low row of stones, level with the ground behind
            s=0;LL=(v-u).length
            while s<LL:
                w=random.uniform(.35,.75);q=u+d*min(s+w/2,LL)-o*.12;chamfer((q.x,q.y,max(0,min(.3,mz))+random.uniform(-.06,.02)),d,o,(w-.03,.42,.3),vary(random.choice(DRY),.15),ch=.22,jit=.1);s+=w
# steps at the road corner, going down to the north-east
p0=E2-OUT*1.0+SD*1.35;N=1
while -.17*N>g(*(p0+OUT*(.55+.34*N)))+.03 and N<14:N+=1
for k in range(N+1):
    e=p0+OUT*(.5+.34*k);z=-.17*k;x=-SW
    while x<SW-.05:
        w=random.uniform(.7,1.3);w=SW-x if SW-x-w<.4 else w;q=e+SD*(x+w/2);chamfer((q.x,q.y,z-.09),SD,-OUT,(w-.015,.42,.18),vary(random.choice(GREY),.12),ch=.14,jit=.035);x+=w
    for sd in(-1,1):
        zz=z-.18;q=e+SD*sd*(SW-.16)
        while zz>g(q.x,q.y)-.15:chamfer((q.x,q.y,zz-.1),OUT,SD*sd,(.36,.3,.19),vary(random.choice(TAN)),ch=.16,jit=.06);zz-=.2
BACK.append([p0+OUT*.3-SD*(SW-.2),p0+OUT*(.5+.34*N)-SD*(SW-.2),-2,-.4]) if False else None
# stairs from the piazza down the sea wall onto the dock
WO=Vector((.73021,-.683222)).normalized();WS=Vector((-WO.y,WO.x));WP=Vector((6.446,-5.446))-WO*1.25;WW=1.0
for k in range(7):
    z=-.17*k;e=WP+WO*(.34*k+.1)
    for h_ in range(0,2):
        x=-WW
        while x<WW-.05:
            w=random.uniform(.6,1.1);w=WW-x if WW-x-w<.35 else w;q=e+WS*(x+w/2);chamfer((q.x,q.y,z-.09-.17*h_),WS,-WO,(w-.015,.42,.18),vary(random.choice(GREY if h_==0 else TAN),.12),ch=.14,jit=.035);x+=w
    for sd in(-1,1):
        zz=z-.18;q=e+WS*sd*(WW-.14)
        while zz>-1.25:chamfer((q.x,q.y,zz-.1),WO,WS*sd,(.36,.3,.19),vary(random.choice(TAN)),ch=.16,jit=.06);zz-=.2
# flags
def inside(p,e=0):
    return all((p-P[i]).dot(Vector(((P[(i+1)%len(P)]-P[i]).normalized().y,-(P[(i+1)%len(P)]-P[i]).normalized().x)))<=e for i in range(len(P)))
FL=[]
def flag(x,y,r):
    if any((x-i)**2+(y-j)**2<(.95*(r+q))**2 for i,j,q in FL):return
    FL.append((x,y,r));k=random.randint(6,8);a0=random.random()*6;t=vary(random.choice(GREY),.12);ring=[(r*random.uniform(.85,1.1),a0+math.tau*i/k+random.uniform(-.16,.16)) for i in range(k)]
    pts=[Vector((x+q*math.cos(a),y+q*math.sin(a),.03)) for q,a in ring]+[Vector((x+q*.86*math.cos(a),y+q*.86*math.sin(a),.115)) for q,a in ring]
    add(pts,[[i,(i+1)%k,k+(i+1)%k,k+i] for i in range(k)]+[list(range(k,2*k))],[tuple(c*.5 for c in t)]*k+[t]*k,None)
a_=p0-OUT*.3;b_=Vector((3.1,.9));sv=Vector((-(b_-a_).y,(b_-a_).x)).normalized()
for k in range(400):
    t=random.random();q=a_+(b_-a_)*t+sv*(math.sin(t*5)*.35+random.gauss(0,.42));flag(q.x,q.y,random.uniform(.2,.32))
for k in range(220):
    an=random.random()*6.283;r=3.2+random.gauss(0,.2);flag(r*math.cos(an),r*math.sin(an),random.uniform(.18,.29))
ST=NV
# boulders: rounded cube, 8 sides a face
def cube(n):
    v=[];f=[];idx={}
    def vi(p):
        k=tuple(round(q,4) for q in p)
        if k not in idx:idx[k]=len(v);v.append(p)
        return idx[k]
    for ax in range(3):
        for s in(-1,1):
            for i in range(n):
                for j in range(n):
                    q=[]
                    for a,b in((i,j),(i+1,j),(i+1,j+1),(i,j+1)):
                        p=[0,0,0];p[ax]=s;p[(ax+1)%3]=-1+2*a/n;p[(ax+2)%3]=-1+2*b/n;q.append(vi(tuple(p)))
                    f.append(q if s>0 else q[::-1])
    return v,f
CV,CF=cube(9)
RV=[];RF=[];RC=[]
def rock(x,y,z,s):
    r_=Vector((x,y))-WP
    if -1<r_.dot(WO)<9 and abs(r_.dot(WS))<1.5+s*.6:return
    PL=[]
    for i in range(17):
        n_=Vector((random.gauss(0,1),random.gauss(0,1),random.gauss(0,1))).normalized();PL.append((n_,random.uniform(.62,1.0)))
    off=Vector((random.random()*40,random.random()*40,0));dim=Vector((random.uniform(.62,.85),random.uniform(.42,.62),random.uniform(.36,.52)))*s;an=random.random()*6.28;t=random.uniform(.62,1.0);w=random.uniform(-.06,.06);k0=len(RV);ca,sn=math.cos(an),math.sin(an)
    for q in CV:
        q=Vector(q).normalized();r=min(d_/max(q.dot(n_),.05) for n_,d_ in PL);r=min(r,1.25);r*=1+.07*noise.noise(q*3.1+off)+.035*noise.noise(q*8+off);p=Vector((q.x*r*dim.x,q.y*r*dim.y,q.z*r*dim.z))
        RV.append((x+p.x*ca-p.y*sn,y+p.x*sn+p.y*ca,z+p.z));c=t*(1+.25*noise.noise(q*2+off));RC.append((c+w*.5,c,c-w))
    RF.extend([k0+i for i in f] for f in CF)
sa=[(Q[i],Q[(i+1)%n]) for i in range(n) if (lambda d:(d.y*.7+d.x*.7))((Q[(i+1)%n]-Q[i]).normalized())>.93][0]
a,b=sa;L=(b-a).length;d=(b-a)/L;o=Vector((d.y,-d.x));s=.8
while s<L-.5:
    z=random.uniform(.8,1.7);q=a+d*s+o*random.uniform(.75,1.5);rock(q.x,q.y,max(g(q.x,q.y),SEA-.45)+z*.2,z);s+=z*random.uniform(.7,1.25)
    if random.random()<.5:q=q+o*random.uniform(1.0,2.4);z*=.7;rock(q.x,q.y,max(g(q.x,q.y),SEA-.55)+z*.2,z)
random.seed(77);LN=[((6.446,-5.446),(.73021,-.683222),17,5.5),((-3.82,-18.68),(.641732,-.766929),22,3),((22.8,5.25),(.571351,-.820706),30,3.2),((-1.95,-15.9),(.764683,-.644407),9,3.2),((29.97,-2.93),(.820706,.571351),12,6)]
def free(q,s):
    for(a,b,L,w)in LN:
        d=Vector(b).normalized();r=q-Vector(a);t=r.dot(d);c=abs(r.x*d.y-r.y*d.x)
        if -3<t<L+2 and c<w+s*.6:return False
    return True
K=0
for k in range(9000):
    q=Vector((random.uniform(-45,62),random.uniform(-48,38)));h=g(q.x,q.y)+2.3
    if not(-1.5<h<.35):continue
    cl=noise.noise(Vector((q.x*.11+5,q.y*.11,0)))
    if cl<-.08 or random.random()>.6:continue
    z=random.choice([.6,.8,1.0,1.3,1.7,2.3,3.0])*(.75+.8*cl)
    if not free(q,z) or K>260 or (q-Vector((4,-5))).length<14.5:continue
    K+=1;rock(q.x,q.y,g(q.x,q.y)+z*.12,z)
for cx,cy in((2,-32),(-16,-38),(44,-2)):
    for k in range(6):
        z=random.uniform(1.2,3.6);q=Vector((cx+random.gauss(0,2.2),cy+random.gauss(0,1.6)))
        if free(q,z):rock(q.x,q.y,SEA-.2+random.uniform(-.5,.1),z)
print('coast rocks',K)
# to mesh
def out(name,V,F,COL,smooth):
    me=bpy.data.meshes.new(name);me.from_pydata([tuple(v) for v in V],[],F);m=bpy.data.materials.new(name);me.materials.append(m)
    if COL:
        a=me.color_attributes.new('Col','FLOAT_COLOR','CORNER');data=[]
        for p in me.polygons:
            for vi in p.vertices:
                c=COL[vi];ax=c[3];k=1.0
                data+= [min(1,c[0]*k),min(1,c[1]*k),min(1,c[2]*k),1]
        a.data.foreach_set('color',data);me.color_attributes.active_color=a;me.color_attributes.render_color_index=0
    me.polygons.foreach_set('use_smooth',[smooth]*len(me.polygons));ob=bpy.data.objects.new(name,me);bpy.context.scene.collection.objects.link(ob);return ob
bpy.ops.wm.read_factory_settings(use_empty=True)
so=out('Stone',V,F,COL,True)
# darken joints: corner verts on chamfer faces
me=so.data;a=me.color_attributes['Col'];
for p in me.polygons:
    for li in p.loop_indices:
        ax=COL[me.loops[li].vertex_index][3]
        if ax>=0 and len(p.vertices)==4:
            axs={COL[v][3] for v in p.vertices}
            if len(axs)>1:
                c=a.data[li].color;a.data[li].color=(c[0]*.42,c[1]*.40,c[2]*.38,1)
        elif ax>=0:
            c=a.data[li].color;a.data[li].color=(c[0]*.35,c[1]*.33,c[2]*.31,1)
mod=so.modifiers.new('w','WEIGHTED_NORMAL');mod.keep_sharp=False
me=bpy.data.meshes.new('Rocks');me.from_pydata(RV,[],RF);me.materials.append(bpy.data.materials.new('Rocks'));ca_=me.color_attributes.new('Col','FLOAT_COLOR','POINT');ca_.data.foreach_set('color',[v for c in RC for v in(*c,1)]);me.color_attributes.active_color=ca_;me.color_attributes.render_color_index=0
me.polygons.foreach_set('use_smooth',[True]*len(me.polygons));ro=bpy.data.objects.new('Rocks',me);bpy.context.scene.collection.objects.link(ro);es=ro.modifiers.new('e','EDGE_SPLIT');es.split_angle=math.radians(38)
bv=[];bf=[]
for a_,b_,lo,hi in BACK:k=len(bv);bv+=[(a_.x,a_.y,lo),(b_.x,b_.y,lo),(b_.x,b_.y,hi),(a_.x,a_.y,hi)];bf.append((k,k+1,k+2,k+3))
out('Back',bv,bf,None,False)
fl=grow(P,.95);out('Floor',[(p.x,p.y,.07) for p in fl],[list(range(len(fl)))],None,False)
for ob in bpy.data.objects:ob.select_set(True)
print('rockfaces',len(RF));bpy.ops.export_scene.gltf(filepath=HERE+'/piazza_ceppo.glb',export_apply=True,export_vertex_color='ACTIVE',export_all_vertex_colors=True)
so.data.calc_loop_triangles();print('TRIS',len(so.data.loop_triangles),'steps',N,'stones+',len(V))
