from kit2 import *
from mathutils.bvhtree import BVHTree
which=sys.argv[1:]
def twist(name,pts,rad,strands,pitch,per=6,around=24,closed=False,amp=.22):
    """a plaited / twisted cane, modelled strand by strand"""
    pts=[Vector(p) for p in pts];n=len(pts);up=Vector((0,0,1));P=[];pn=None;s=0;L=[]
    for i,p in enumerate(pts):
        t=((pts[(i+1)%n]-pts[i-1]) if closed else (pts[min(i+1,n-1)]-pts[max(i-1,0)])).normalized()
        a=(pn-t*pn.dot(t)) if pn else (up-t*up.dot(t) if abs(t.z)<.9 else Vector((1,0,0))-t*t.x);a.normalize();pn=a;b=t.cross(a)
        if i:s+=(p-pts[i-1]).length
        r=rad(i/(n-1)) if callable(rad) else rad;row=[]
        for k in range(around):
            q=2*math.pi*k/around;f=(strands*k/around+s/pitch*strands)%1;h=math.sqrt(max(0,1-(2*f-1)**2));row.append(p+(a*math.cos(q)+b*math.sin(q))*r*(1-amp+amp*h))
        P.append([tuple(v) for v in row]);L.append(s)
    if closed:P.append(P[0]);L.append(s+.01)
    L=np.array(L);return grid(name,np.array(P),flip=False,loc=lambda i,j,di,dj:np.stack([L[np.minimum(i+di,len(L)-1)],(j+dj)*.0021+((strands*j//around)%strands)*.7,0*i],1).astype(np.float32),pid=lambda i,j:((strands*j//around+(L[i]/pitch*strands).astype(int))%5)/5.)
def wicker(prof,rows,stakes,zb=0):
    """woven wall: canes going over and under the uprights"""
    N=stakes*10;per=8;pr=dens(prof,rows*per+1);rg=np.random.default_rng(3);pid=rg.random(rows+1)
    def rf(r,z,a):
        i=np.repeat(np.arange(len(pr))[:,None],a.shape[1],1);row=np.minimum(i//per,rows-1);f=(i%per)/per
        f=np.where(i==rows*per,0,f);c=np.sqrt(np.clip(1-(2*f-1)**2,0,1));w=np.cos(a*stakes/2+np.pi*row)
        return r-.0065+c*.0062+w*.0042*c,z
    ar=2*np.pi*.2/N
    return lathe('wk',pr,N,rf,loc=lambda i,j,di,dj:np.stack([(j+dj)*ar+(i//per)*1.7,(i+di)*.0016,(i//per)*2.1],1).astype(np.float32),pid=lambda i,j:pid[np.minimum(i//per,rows)])
def cane(name='cane'):
    def ex(s,c,h,d):
        c=s.mix(s.mp(s.add(s.z,s.mul(s.sub(d['blot'],.5),.15)),.06,0,0,.5),c,(.10,.065,.035));return c,h
    return wood(name,(.27,.165,.070),(.56,.385,.190),.18,.035,False,ex,.0012,.75)
def ringpts(r,z,n):return[(r*math.cos(a),r*math.sin(a),z) for a in np.arange(n)*2*np.pi/n]
def basket(prof,rows,stakes,rim_r,rim,seg,handle=None,floor=None):
    """returns (game pieces, fine pieces)"""
    cm=cane();rt,zt=prof[-1];hi=[wicker(prof,rows,stakes)];q=smooth(dens(prof,5),0)
    lo=[lathe('lw',[(r-.003,z) for r,z in q],seg)]
    inn=[(r-.014,z) for r,z in dens(prof,3)];
    if floor is not None:inn=[(np.interp(floor,[p[1] for p in prof],[p[0] for p in prof])-.014,floor),(rt-.014,zt)]
    a=lathe('li',inn,seg,flip=True);b=wicker([(r-.007,z) for r,z in inn],max(2,int(rows*(zt-inn[0][1])/zt)),stakes);b.data.flip_normals();lo.append(a);hi.append(b)
    hi.append(twist('rm',ringpts(rt-.006,zt,300),rim,4,.085,around=28,closed=True));lo.append(mk('lr',*sweep(ringpts(rt-.006,zt,seg),rim*.93,5,True)[:2]))
    if handle:
        hp=lambda n:[(math.cos(t)*(rt-.021),0,zt-.060+math.sin(t)*(handle-zt+.060-rim)) for t in np.linspace(0,math.pi,n)]
        hi.append(twist('hd',hp(170),rim*.92,3,.075,around=24));lo.append(mk('lh',*sweep(hp(15),rim*.84,5)[:2]))
    for o in hi:setm(o,cm)
    return lo,hi
def lemon_basket():
    reset();rng=random.Random(12);prof=[(.150,0),(.168,.03),(.186,.09),(.203,.17),(.213,.245)]
    lo,hi=basket(prof,15,36,None,.0165,22,handle=.453,floor=.15)
    LP=[(.0,-.049),(.008,-.0475),(.016,-.043),(.027,-.031),(.0335,-.012),(.0335,.010),(.027,.030),(.016,.0415),(.0085,.0465),(.0065,.0520),(.0,.0535)]
    def lem(seg,n,fine,sd):
        p=smooth(dens(LP,n),2 if fine else 0) if fine else [LP[i] for i in(1,3,5,7,9)]
        p=[(max(r,.0008),z) for r,z in p]
        o=lathe('lem',p,seg,cap=True)
        for v in o.data.vertices:
            k=1+.07*noise.noise(v.co*28+Vector((sd,0,0)));v.co=Vector((v.co.x*k,v.co.y*k,v.co.z*(1+.05*math.sin(sd))))
        return o
    bpy.ops.rigidbody.world_add();ps=[]
    w=lathe('wall',[(.12,.150),(.182,.150),(.196,.25),(.196,.8)],32,flip=True);d=mk('wall2',[(-.5,-.5,.1505),(.5,-.5,.1505),(.5,.5,.1505),(-.5,.5,.1505)],[(0,1,2,3)])
    for o in(w,d):rb(o,'PASSIVE','MESH');ps.append(o)
    F=[];H=[];spec=[]
    for k in range(25):
        r=.13*math.sqrt(rng.random());a=k*2.4;s=rng.uniform(.92,1.12);z=.19+k*.022
        spec.append((s,(r*math.cos(a),r*math.sin(a),z),(rng.uniform(50,130),0,rng.uniform(0,360))))
    for k,(s,p,ro) in enumerate(spec):
        o=lem(8,0,False,k);h=lem(28,28,True,k)
        for q in(o,h):move(q,(0,0,0),ro,(s,)*3)
        o.location=p;F.append(o);H.append(h);rb(o,'ACTIVE','CONVEX_HULL')
    ms=simulate(F,ps)
    for h,m in zip(H,ms):h.data.transform(m)
    keep=[(f,h) for f,h in zip(F,H) if max(v.co.z for v in f.data.vertices)<.36 and math.hypot(*(sum((v.co for v in f.data.vertices),Vector())/len(f.data.vertices)).xy)<.2]
    print('lemons',len(keep));
    s=Mt('lemon');isl=s.geo.outputs['Random Per Island'];b=s.n(14,4);c=s.mix(s.mp(b,.35,.7),(.78,.46,.022),(.90,.63,.055));c=s.mix(s.mp(isl,.55,1.,0,.55),c,(.62,.50,.045));c=s.mix(s.mp(s.n(26,3),.62,.72,0,.4),c,(.42,.27,.05))
    lm=s.done(s.ao(c,.06,.16,(.16,.065,.006)),s.n(330,2),.0016,.42)
    for h in H:setm(h,lm)
    fl=lathe('fl',[(.186,.152),(.001,.168)],16,cap=False);fh=dup(fl);s=Mt('dk');setm(fh,s.done(s.mix(0.,(.09,.055,.012),(0.,0,0))))
    bv=BVHTree.FromPolygons([v.co.copy() for f,h in keep for v in f.data.vertices],[tuple(i+b0 for i in p.vertices) for b0,f in zip(np.cumsum([0]+[len(f.data.vertices) for f,h in keep]).tolist(),[f for f,h in keep]) for p in f.data.polygons])
    s=Mt('leaf','loc');lx,ly,lz=s.sep(s.co);v=s.mp(s.f('ABSOLUTE',ly),.0022,.0008);v2=s.mul(s.mp(s.f('ABSOLUTE',s.sub(s.f('FRACT',s.mul(s.sub(lx,s.f('ABSOLUTE',ly)),75.)),.5)),.06,.01),.45);c=s.mix(s.mp(s.n(50,3),.3,.7),(.035,.085,.015),(.10,.19,.035));c=s.mix(s.f('MAXIMUM',v,v2),c,(.27,.36,.11));gm=s.done(s.ao(c,.05,.3,(.01,.02,.005)),None,rough=.38)
    LV=[];LH=[]
    for k in range(8):
        a=k*.785+rng.uniform(-.3,.3);r=rng.uniform(.06,.165);yaw=rng.uniform(0,6.28);L=rng.uniform(.085,.11);vs=[];lc=[]
        for i,(t,wd) in enumerate(((0,.0),(.28,.019),(.62,.021),(1,0))):
            for q in((0,) if wd==0 else(-1,0,1)):
                x=(t-.5)*L;y=q*wd;px=r*math.cos(a)+math.cos(yaw)*x-math.sin(yaw)*y;py=r*math.sin(a)+math.sin(yaw)*x+math.cos(yaw)*y
                h=bv.ray_cast(Vector((px,py,1)),Vector((0,0,-1)))[0];z=(h.z if h else .2);vs.append([px,py,z+.004+abs(q)*.006]);lc.append((t*L,y,0))
        zs=[v[2] for v in vs];m=max(zs)
        for v in vs:v[2]=max(v[2],m-.022)
        fs=[(0,1,2)[::-1],(0,2,3)[::-1],(1,4,5,2),(2,5,6,3),(4,7,5),(5,7,6)]
        fs=[f if (lambda p:(Vector(p[1])-Vector(p[0])).cross(Vector(p[2])-Vector(p[0])).z>0)([vs[i] for i in f]) else f[::-1] for f in fs]
        n=len(vs);allv=vs+[[x,y,z-.0012] for x,y,z in vs];af=fs+[tuple(i+n for i in f[::-1]) for f in fs];o=mk('lf',allv,af);setattr_(o,'loc',np.array([lc[i%n] for f in af for i in f],np.float32));setattr_(o,'pid',np.zeros(sum(map(len,af))));LV.append(o);h=dup(o);setm(h,gm);LH.append(h)
    for f,h in zip(F,H):
        if (f,h) not in keep:bpy.data.objects.remove(f);bpy.data.objects.remove(h)
    for o in LV+LH:move(o,(0,0,.6))
    lo=join(lo+[fl]+[f for f,h in keep]+LV,'LemonBasket');bakeout(lo,hi+[fh]+[h for f,h in keep]+LH,'LemonBasket','LemonBasketTex',extr=.009,q=90,margin=.003);
    for v in lo.data.vertices:
        if v.co.z>.62:v.co.z-=.6
    lo.data.update();finish([lo],'out2/lemon_basket.glb')
def amphora():
    reset()
    A=[(.046,0),(.052,.006),(.062,.03),(.102,.10),(.156,.20),(.188,.29),(.196,.37),(.180,.44),(.134,.505),(.080,.547),(.054,.575),(.050,.62),(.053,.665),(.064,.685),(.075,.697),(.077,.711),(.071,.7205),(.060,.7215),(.053,.712),(.047,.69),(.045,.66)]
    pr=smooth(dens(A,320),6)
    def rf(r,z,a):
        o=.0011*np.sin(z*2*np.pi/.0135+.8*np.sin(a))*(z<.56)+.0012*np.sin(a*2+z*9);w=.442+.007*np.sin(a*14)
        o-=.0030*np.exp(-((z-w)/.0022)**2)*(r>.08);o-=.0026*(np.exp(-((z-.458)/.002)**2)+np.exp(-((z-.425)/.002)**2))*(r>.08)
        return r+o,z
    hb=lathe('h',pr,260,rf);lp=[(r,z) for r,z in A if z not in(.006,.665,.712)];lo=[lathe('l',lp,20)]
    ck=[(.049,.655),(.047,.688),(.0005,.690)];
    hc=lathe('hc',smooth(dens([(.0455,.672),(.0455,.688),(.038,.6935),(.0005,.695)],30),3),64);lc=lathe('lc',[(.0445,.672),(.0435,.690),(.002,.6945)],10)
    hi=[hb];lo.append(lc)
    for s in(-1,1):
        H=[Vector((s*x,0,z)) for x,z in((.046,.655),(.080,.690),(.128,.694),(.172,.670),(.191,.622),(.190,.570),(.174,.515),(.140,.478))]
        def cr(n):
            o=[]
            for i in range(n):
                t=i/(n-1)*(len(H)-1);k=min(int(t),len(H)-2);f=t-k;p=[H[max(0,min(len(H)-1,k+d))] for d in(-1,0,1,2)];o.append(.5*((2*p[1])+(p[2]-p[0])*f+(2*p[0]-5*p[1]+4*p[2]-p[3])*f*f+(3*p[1]-p[0]-3*p[2]+p[3])*f**3))
            return o
        def strap(name,n,ar,fine):
            C=cr(n);P=[]
            for i,p in enumerate(C):
                t=(C[min(i+1,n-1)]-C[max(i-1,0)]).normalized();b=Vector((0,1,0));a=t.cross(b).normalized();e=1+.45*(abs(2*i/(n-1)-1))**5;row=[]
                for k in range(ar):
                    q=2*math.pi*k/ar;rr=1-(.16*math.exp(-((math.cos(q))/.22)**2)*(math.sin(q)!=0) if 0 else 0);u=math.cos(q);v=math.sin(q);gv=.0022*(math.cos(u*0+v*math.pi*3)) if fine else 0
                    row.append(tuple(p+a*u*(.0125*e+gv)+b*v*.0215*e))
                P.append(row)
            return grid(name,np.array(P),flip=False)
        h=strap('s',90,40,True);l=strap('sl',9,6,False)
        for q in(h,l):
            bm=bmesh.new();bm.from_mesh(q.data)
            if bm.calc_volume(signed=True)<0:
                q.data.flip_normals()
            bm.free()
        hi.append(h);lo.append(l)
    s=Mt('clay');b=s.n(5,5,.6);f=s.n(60,4,.7);sp=s.n(210,2);str_=s.n(1,4,.6,(4,4,38))
    c=s.mix(s.mp(b,.35,.68),(.40,.150,.066),(.60,.285,.145));c=s.mix(s.mp(str_,.45,.75,0,.4),c,(.66,.36,.21));c=s.mix(s.mp(sp,.66,.74,0,.45),c,(.80,.62,.46));c=s.mix(s.mp(sp,.34,.27,0,.35),c,(.17,.06,.03))
    c=s.mix(s.mul(s.mp(s.add(b,s.mul(f,.35)),.70,.86),s.mp(s.z,.62,.15),.62),c,(.78,.70,.60))      # salts drawn out by the damp
    c=s.mix(s.mp(s.add(s.z,s.mul(s.sub(b,.5),.22)),.10,.0,0,.6),c,(.13,.075,.045))
    an=s.n(1,2,.5,(26,26,1.2));dr=s.mul(s.mp(an,.60,.67),s.mp(s.z,.33,.60),s.mp(s.z,.655,.64),.55);c=s.mix(dr,c,(.17,.055,.022))   # oil runs
    pt=s.geo.outputs['Pointiness'];c=s.mix(s.mp(pt,.52,.60,0,.5),c,(.76,.45,.28))
    m=s.done(s.ao(c,.10,.2,(.07,.018,.008)),s.add(s.mul(f,.5),s.mul(sp,.25)),.0016,s.sub(.84,s.mul(dr,.6)))
    for h in hi:setm(h,m)
    s=Mt('wax');c=s.mix(s.mp(s.n(40,4),.35,.7),(.10,.042,.016),(.30,.16,.065));setm(hc,s.done(s.ao(c,.04,.2),s.n(55,3),.004,.5))
    lo=join(lo,'Amphora');act(lo);bpy.ops.object.shade_smooth_by_angle(angle=math.radians(60));bakeout(lo,hi+[hc],'Amphora','AmphoraClay',extr=.0085);finish([lo],'out2/amphora.glb')
def net_heap():
    reset();rng=random.Random(5)
    def edge(a):return 1+.10*math.sin(a*2+.6)+.07*math.sin(a*3+2)+.04*math.sin(a*7)
    nv=noise.noise
    def ht(x,y,fine):
        a=math.atan2(y/.50,x/.66);rho=math.hypot(x/.66,y/.50)/edge(a)
        if rho>=1:return 0
        base=.27*(1-rho**2.4)*(1+.35*nv(Vector((x*2.6,y*2.6,1))))+.05*math.exp(-((x-.18)**2+(y-.05)**2)/.05)
        wx=x+.13*nv(Vector((x*2.7,y*2.7,7)));wy=y+.13*nv(Vector((x*2.7,y*2.7,17)))
        q=nv(Vector((wx*5.2,wy*3.4,3)));r=1-abs(q)*2.6;f1=max(0,r);q2=nv(Vector((wx*4.0+9,wy*8.5,6)));f2=max(0,1-abs(q2)*2.8)
        k=min(1,(1-rho)*4.5)
        z=base+k*(.075*f1**1.4+.050*f2**1.5)
        if fine:
            q3=nv(Vector((wx*17,wy*13,2)));z+=k*(.016*(1-abs(q3)*2.4)+.006*nv(Vector((x*55,y*55,2))))
        return max(0,z)*min(1,(1-rho)*9)
    def heap(R,N,fine):
        P=[]
        for i in range(R+1):
            f=(1-i/R)**(.85);row=[]
            for j in range(N):
                a=2*math.pi*j/N;rr=f*edge(a);x=.66*rr*math.cos(a);y=.50*rr*math.sin(a);row.append((x,y,ht(x,y,fine)+.002))
            P.append(row)
        return grid('hp',np.array(P))
    lo=heap(15,44,False);hi=heap(230,640,True)
    # low mesh follows the fine one closely
    s=Mt('net')
    w1=s.n(3.5,2);w2=s.n(3.5,2,.5,(1,1.3,.7));zz=s.mul(s.z,.9);u=s.add(s.x,s.mul(s.y,.75),s.mul(w1,.55),zz);v=s.add(s.x,s.mul(s.y,-.8),s.mul(w2,.55),s.mul(zz,-1.))
    ln=lambda t:s.mp(s.f('ABSOLUTE',s.sub(s.f('FRACT',s.mul(t,38.)),.5)),.16,.05)
    l1=s.f('MAXIMUM',ln(u),ln(v));u2=s.add(s.x,s.mul(s.y,-.2),s.mul(w2,.8),.3);v2=s.add(s.y,s.mul(s.x,.25),s.mul(w1,.8));l2=s.f('MAXIMUM',ln(u2),ln(v2))
    b=s.n(4,4);f=s.n(120,3);tw=s.mix(s.mp(b,.35,.68),(.21,.072,.034),(.40,.185,.090));tw=s.mix(s.mp(f,.5,.7,0,.45),tw,(.56,.33,.19));tw=s.mix(s.mp(s.n(7,3),.58,.72,0,.55),tw,(.42,.36,.27))
    c=s.mix(s.mul(l2,.75),(.040,.017,.011),s.mix(.45,tw,(.05,.02,.012)));c=s.mix(l1,c,tw)
    h=s.f('MAXIMUM',l1,s.mul(l2,.55));nm=s.done(s.ao(c,.10,.14,(.012,.006,.004)),h,.007,.92);setm(hi,nm)
    # head-line with corks, wandering over the pile
    path=[]
    for k in range(60):
        t=k/59;a=-2.5+t*5.6;r=.74-.42*t+.09*math.sin(t*11);path.append((.66*r*math.cos(a),.50*r*math.sin(a)))
    z=[max(ht(x+dx,y+dy,False) for dx in(-.03,0,.03) for dy in(-.03,0,.03)) for x,y in path]
    for _ in range(5):z=[z[0]]+[max(z[i],(z[i-1]+z[i+1])/2) if 0 else (z[i-1]+2*z[i]+z[i+1])/4 for i in range(1,59)]+[z[-1]]
    P=[Vector((x,y,q+.016)) for (x,y),q in zip(path,z)]
    def res(P,n):
        d=np.r_[0,np.cumsum([(b-a).length for a,b in zip(P,P[1:])])];t=np.linspace(0,d[-1],n);A=np.array(P);return[Vector((np.interp(q,d,A[:,0]),np.interp(q,d,A[:,1]),np.interp(q,d,A[:,2]))) for q in t],d[-1]
    fp,Ln=res(P,500);rh=twist('hr',fp,.0075,3,.05,around=14,amp=.3);lr=mk('lr',*sweep(res(P,46)[0],.0072,4)[:2])
    setm(rh,wood('rp',(.30,.20,.10),(.62,.48,.29),.2,.03,False,None,.0008,.9))
    s=Mt('cork');b=s.n(28,4,.7);c=s.mix(s.mp(b,.35,.68),(.36,.195,.085),(.62,.40,.205));c=s.mix(s.mp(s.n(75,3),.60,.68,0,.8),c,(.11,.05,.022));ckm=s.done(s.ao(c,.05,.2),b,.004,.85)
    LC=[];HC=[]
    for k in range(13):
        i=int(18+k*36.5);p=fp[i];t=(fp[i+3]-fp[i-3]).normalized();q=t.to_track_quat('Z','Y').to_matrix().to_4x4();R=rng.uniform(.028,.034);L=rng.uniform(.030,.038)
        cp=[(.006,-L),(R*.86,-L),(R,-L*.75),(R*1.03,0),(R,L*.75),(R*.86,L),(.006,L)]
        h=lathe('c',smooth(dens(cp,40),2),40,cap=True);l=lathe('cl',[(R*.9,-L),(R*1.02,-L*.5),(R*1.02,L*.5),(R*.9,L)],8,cap=True)
        for o in(h,l):o.data.transform(Matrix.Translation(p+Vector((0,0,.010)))@q)
        setm(h,ckm);LC.append(l);HC.append(h)
    lo=join([lo,lr]+LC,'NetHeap');act(lo);bpy.ops.object.shade_smooth_by_angle(angle=math.radians(70));bakeout(lo,[hi,rh]+HC,'NetHeap','NetHeapTex',extr=.028,rough=False,rv=.92,spp=4)
    # loose net spread on the ground round the pile, see-through
    n=256;v,u=np.mgrid[0:n,0:n].astype(np.float32)/n;k=4
    def L(t):return np.abs(((t*k)%1)-.5)
    d=np.minimum(L(u+v),L(u-v));al=(d<.075)|(np.hypot(((u+v)*k%1)-.5,((u-v)*k%1)-.5)<.15)
    col=np.array([.50,.26,.16],np.float32)*(.65+.5*fbm(n,30,30,2))[...,None];img4=np.dstack([col[...,::-1],al.astype(np.float32)]);cv2.imwrite('tex/NetSkirt.png',(np.clip(img4,0,1)*255).astype(np.uint8)[::-1])
    P=[];U=[];N=44
    for i,rr in enumerate((1.10,1.01,.92,.80)):
        P.append([(.66*rr*edge(a)*math.cos(a)*(1+(.05*math.sin(a*5+1)+.04*math.sin(a*9)) *(i==0)),.50*rr*edge(a)*math.sin(a)*(1+(.05*math.sin(a*5+1)+.04*math.sin(a*9))*(i==0)),max(.004,.006+.010*math.sin(a*11+i*2)*(i in(1,))+(ht(.66*rr*edge(a)*math.cos(a),.50*rr*edge(a)*math.sin(a),False)+.006 if rr<1 else 0))) for a in np.arange(N)*2*np.pi/N])
    sk=grid('Net_skirt',np.array(P));uvl=sk.data.uv_layers.new(name='UVMap')
    for lp in sk.data.loops:co=sk.data.vertices[lp.vertex_index].co;uvl.data[lp.index].uv=(co.x/.16,co.y/.16)
    m=bpy.data.materials.new('NetSkirt');m.use_nodes=True;t=m.node_tree;x=t.nodes.new('ShaderNodeTexImage');x.image=img('tex/NetSkirt.png');g=t.nodes.new('ShaderNodeMath');g.operation='GREATER_THAN';g.inputs[1].default_value=.5;p=t.nodes['Principled BSDF'];p.inputs['Roughness'].default_value=.92
    t.links.new(x.outputs[0],p.inputs['Base Color']);t.links.new(x.outputs[1],g.inputs[0]);t.links.new(g.outputs[0],p.inputs['Alpha']);m.use_backface_culling=False;setm(sk,m);sk.parent=lo
    print('net',lo.dimensions,sk.dimensions);finish([lo],'out2/net_heap.glb')
def display_bread():
    reset();rng=random.Random(9)
    b=[((0,-.30+.0755+k*.15,.009),(.82,.146,.018),((1,0,0),(0,1,0),(0,0,1)),0,.0015,.0015) for k in range(4)]
    for s in(-1,1):b.append(((s*.29,0,.0225),(.05,.0,.0),((0,1,0),(1,0,0),(0,0,1)),0,0,0))
    b=b[:4];bd=planks('bd',b,rng);bh=dup(bd);setm(bh,wood('bw',(.20,.105,.050),(.46,.285,.150),.25,.06,True))
    BP=[(.082,0),(.094,.02),(.108,.065),(.118,.112)];BX=Vector((.325,.195,.018))
    bl,bhh=basket(BP,8,24,None,.0095,16,floor=.045)
    fl=lathe('fl',[(.088,.047),(.001,.050)],12);fh=dup(fl);s=Mt('lin');wv=s.mul(s.f('SINE',s.mul(s.x,1400.)),s.f('SINE',s.mul(s.y,1400.)));setm(fh,s.done(s.ao(s.mix(s.mp(s.n(30,3),.3,.7),(.55,.48,.36),(.74,.68,.55)),.06,.2),wv,.0008,.9))
    for o in bl+bhh+[fl,fh]:move(o,BX)
    base=join([bd]+bl+[fl],'Base');bakeout(base,[bh]+bhh+[fh],'BreadBoard','BreadBoard',extr=.009,rough=False,rv=.8,margin=.004)
    # loaves: a fine and a game version of each shape, baked once and shared
    def loaf(kind,R,N,fine):
        P=[];S=[]
        for i in range(R+1):
            t=i/R;ph=math.pi*(t-.5);row=[]
            for j in range(N):
                a=2*math.pi*j/N;cx,cy,cz=math.cos(ph)*math.cos(a),math.cos(ph)*math.sin(a),math.sin(ph)
                if kind=='fil':x,y,z=cx*.150,cy*.041,cz*.036;k=(1-.30*abs(cx)**3);y*=k;z*=k;x=math.copysign(abs(cx)**.8,cx)*.150
                elif kind=='roll':x,y,z=cx*.036,cy*.034,cz*.027
                else:x,y,z=cx*.088,cy*.085,cz*(.052 if kind=='pa' else .047)
                z=z if z>0 else z*.55
                v=Vector((x,y,z));w=1+.05*noise.noise(v*18+Vector((len(kind)*3+ord(kind[-1]),0,0)));v*=w;m=0
                if cz>-.05:                                   # slashes that opened in the oven
                    if kind=='pa':d=min(abs(v.x+.006*math.sin(v.y*40)),abs(v.y+.006*math.sin(v.x*40)));lim=.060-max(abs(v.x),abs(v.y))
                    elif kind=='pb':d=min(abs(v.x-q+.010*math.cos(v.y*22)) for q in(-.036,0,.036));lim=.062-abs(v.y)
                    elif kind=='fil':d=min(abs(v.x-q-v.y*1.3) for q in(-.096,-.048,0,.048,.096))*.62;lim=.030-abs(v.y)
                    else:d=abs(v.y);lim=.024-abs(v.x)
                    wd=.0085 if kind!='roll' else .005;t2=min(1,max(0,lim/.018));wd*=max(.15,t2**.5)
                    if lim>0:
                        m=max(0,min(1,(wd-d)/.0025+.5));dz=.0055*math.exp(-((d-wd*1.15)/.0032)**2)*t2-.0065*m*(1-(d/wd)**2*.6 if d<wd else 0)*t2;v.z+=dz*(1 if fine else .4)*(.6 if kind=='roll' else 1)
                if fine:v+=v.normalized()*(.0009*noise.noise(v*70)+.0006*noise.noise(v*170))
                row.append(tuple(v));S.append(m)
            P.append(row)
        P=np.array(P);P[...,2]-=P[...,2].min();o=grid(kind,P)
        if fine:at=o.data.attributes.new('slash','FLOAT','POINT');at.data.foreach_set('value',np.array(S,np.float32))
        return o
    s=Mt('crust');sl=s.nd('ShaderNodeAttribute',attribute_name='slash').outputs['Fac'];b=s.n(20,5,.65);f=s.n(95,4,.7);up=s.mp(s.nz,-.4,.9)
    c=s.mix(s.mp(s.add(s.mul(b,.6),s.mul(up,.45)),.30,.72),(.62,.345,.125),(.31,.112,.030));c=s.mix(s.mp(f,.55,.72,0,.4),c,(.15,.045,.012));c=s.mix(s.mp(f,.42,.28,0,.45),c,(.74,.46,.20))
    cr=s.mix(s.mp(f,.35,.65),(.66,.43,.20),(.86,.68,.43));c=s.mix(s.mul(sl,.93),c,cr)
    fl2=s.mul(s.mp(s.add(s.n(34,5,.75),s.mul(up,.13)),.64,.78),s.mp(s.nz,-.1,.45),.55);c=s.mix(fl2,c,(.86,.80,.70))
    cm=s.done(s.ao(c,.03,.3,(.10,.035,.01)),s.add(s.mul(f,.6),s.mul(b,.4)),.0024,.72)
    K=['pa','pb','fil','roll'];Ls=[];Hs=[]
    for i,k in enumerate(K):
        l=loaf(k,8 if k!='roll' else 6,{'fil':12,'roll':9}.get(k,14),False);h=loaf(k,130,360 if k=='fil' else 240,True);
        for o in(l,h):move(o,(i*.5,2,0))
        setm(h,cm);Ls.append(l);Hs.append(h)
    A=join(Ls,'atlas');bakeout(A,Hs,'Bread','BreadCrust',extr=.007,ground=False,rough=False,rv=.72,margin=.008)
    for h in Hs:bpy.data.objects.remove(h)
    pr={}
    for i,k in enumerate(K):
        o=split(A,k,{p.index for p in A.data.polygons if abs(p.center.x-i*.5)<.25});move(o,(-i*.5,-2,0));pr[k]=o
    bpy.data.objects.remove(A)
    T=.0185;hp=.069;roots=[]
    plan={0:[('pa',-.27,-.14,0,20),('pb',-.07,-.17,0,70)],
     1:[('pa',-.27,-.15,0,20),('pb',-.08,-.16,0,80),('pb',-.29,.05,0,-15),('pa',-.10,.04,0,50),('fil',.24,-.16,0,8)],
     2:[('pa',-.29,-.16,0,20),('pb',-.10,-.16,0,80),('pb',-.29,.03,0,-15),('pa',-.10,.03,0,50),('pa',-.20,.21,0,5),('pb',-.195,-.065,1,33),('pa',-.02,.21,0,64),('fil',.235,-.235,0,4),('fil',.225,-.140,0,-5),('fil',.235,-.045,0,3),('fil',.230,-.185,1,2)]}
    rolls=[(-.03,-.02,0),(.045,.01,0),(-.01,.055,0),(.02,-.058,0),(-.060,.035,0),(.0,.0,1),(.052,.055,1),(-.045,-.05,1),(-.012,.045,1),(.030,-.032,1)]
    for F,items in plan.items():
        g=[]
        for k,x,y,l,ro in items:
            o=dup(pr[k]);move(o,(x,y,T+l*(.055 if k!='fil' else .050)),(rng.uniform(-3,3) if l==0 else rng.uniform(-6,6),rng.uniform(-3,3),ro+(180 if rng.random()<.5 else 0)),(rng.uniform(.95,1.06),)*3);g.append((o,k))
        for x,y,l in rolls[:[3,6,10][F]]:
            o=dup(pr['roll']);move(o,BX+Vector((x,y,.050+l*.030)),(rng.uniform(-18,18),rng.uniform(-18,18),rng.uniform(0,360)));g.append((o,'roll'))
        for o,k in g:
            t=rng.uniform(.80,1.0);ca=o.data.color_attributes.new('Col','FLOAT_COLOR','CORNER');ca.data.foreach_set('color',np.tile([t,t*rng.uniform(.95,1),t*rng.uniform(.90,1),1],len(ca.data)).astype(np.float32))
        G_=join([o for o,k in g],'Fill%d_goods'%F);G_['tinted']=True;vao([G_],.06,.3)
        r=empty('Fill%d'%F);G_.parent=r;q=link(base,'Fill%d_base'%F,r);G_.hide_render=True;q.hide_render=True;roots.append(r)
    for o in pr.values():bpy.data.objects.remove(o)
    bpy.data.objects.remove(base)
    finish(roots,'out2/display_bread.glb')
def sack_pile():
    reset();bpy.ops.import_scene.gltf(filepath='out2/sack_plain.glb');src=[o for o in bpy.data.objects if o.type=='MESH'][0];act(src);bpy.ops.object.transform_apply()
    d=src.modifiers.new('d','DECIMATE');d.ratio=.38;bpy.ops.object.modifier_apply(modifier='d')
    m=src.data.materials[0];m.name='SackPlain'
    if src.data.color_attributes:src.data.color_attributes.remove(src.data.color_attributes[0])
    plans={"Fill0":[(-0.05,-0.15,0,8),(0.1,0.35,0,-12)],"Fill1":[(0,-0.48,0,3),(0.05,0.0,0,-4),(-0.03,0.47,0,6),(0.02,-0.24,1,-8),(0.0,0.24,1,5)],
     "Fill2":[(-0.44,-0.48,0,3),(-0.42,0.0,0,-4),(-0.45,0.47,0,6),(0.44,-0.46,0,-2),(0.43,0.02,0,4),(0.44,0.49,0,-6),(-0.42,-0.24,1,-8),(-0.44,0.24,1,5),(0.43,-0.24,1,7),(0.45,0.25,1,-3),(0.0,0.17,2,86),(0.05,-0.22,2,95)]}
    roots=[]
    for F,(n,pl) in enumerate(plans.items()):
        rng=random.Random(len(pl)*3+1);S=[];V_=[];P_=[]
        for x,y,l,ro in pl:
            o=dup(src);fl=rng.random()<.5;out=1 if x>=0 else -1
            flip=0 if (abs(ro)>45 and rng.random()<.5) or (abs(ro)<45 and x>.2) else 180
            if abs(x)<.2:flip=180*fl
            move(o,(0,0,0),(0,0,ro+flip),(rng.uniform(.95,1.02),rng.choice((-1,1))*rng.uniform(.96,1.03),rng.uniform(.88,.98)))
            bm=bmesh.new();bm.from_mesh(o.data)
            if bm.calc_volume(signed=True)<0:o.data.flip_normals()
            bm.free();move(o,(x,y,0))
            if l:                                # rest on, and sag into, whatever is underneath
                bv=BVHTree.FromPolygons(V_,P_)
                def sup(px,py):
                    q=0
                    for a,b in((0,0),(.06,0),(-.06,0),(0,.06),(0,-.06),(.045,.045),(-.045,.045),(.045,-.045),(-.045,-.045)):
                        h=bv.ray_cast(Vector((px+a,py+b,3)),Vector((0,0,-1)))[0];q+=(h.z if h else 0)/9
                    return q
                cs=[v.co.copy() for v in o.data.vertices];ss_=[sup(c.x,c.y) for c in cs];top=np.percentile(ss_,92)
                for v,c,q in zip(o.data.vertices,cs,ss_):v.co.z=c.z+.55*max(q,top-.12)+.45*top-.014
            b0=len(V_);V_+=[v.co.copy() for v in o.data.vertices];P_+=[tuple(b0+i for i in p.vertices) for p in o.data.polygons]
            t=rng.uniform(.80,1.0);ca=o.data.color_attributes.new('Col','FLOAT_COLOR','CORNER');ca.data.foreach_set('color',np.tile([t,t*rng.uniform(.95,1),t*rng.uniform(.88,1),1],len(ca.data)).astype(np.float32));S.append(o)
        g=join(S,n+'_mesh');g['tinted']=True;src.hide_render=True;g.hide_render=False;vao([g],.18,.50);g.hide_render=True;g.parent=(r:=empty(n));roots.append(r);print(n,g.dimensions)
    bpy.data.objects.remove(src);finish(roots,'out2/sack_pile.glb')
G=globals()
for w in which:print('##',w);G[w]()
