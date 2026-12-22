from kit2 import *
which=sys.argv[1:]
def barrel():
    reset();rng=np.random.default_rng(2);ns=20;per=14;N=ns*per;rj=rng.uniform(-.0016,.0016,ns);zj=rng.uniform(-.0025,.002,ns);pidv=rng.random(ns)
    H=.90
    def R(z):return .252+.046*(1-((z-H/2)/(H/2))**2)
    zz=np.r_[np.linspace(0,H,90)];zz=list(zz)
    prof=[(R(z),z) for z in zz]+[(R(H)-.004,H+.0005),(R(H)-.014,H+.001),(R(H)-.021,H-.002)]+[(R(H)-.022-.001*k,H-.002-.03*k/6) for k in range(1,7)]
    def rf(r,z,a):
        s=(np.floor(a/(2*np.pi)*ns).astype(int))%ns;x=(a/(2*np.pi)*ns)%1;g=np.minimum(x,1-x)*2*np.pi*.27/ns
        return r+rj[s]-.006*np.exp(-(g/.0022)**2)+.0012*np.sin(np.pi*x),z+zj[s]*(z>H-.005)
    loc=lambda i,j,di,dj:np.stack([np.minimum(i+di,95)*.0101+(j//per)*3.7,((j%per)+dj)*.0065+(j//per)*1.9,(j//per)*5.3+0*i],1).astype(np.float32)
    hb=lathe('hb',prof,N,rf,loc=loc,pid=lambda i,j:pidv[j//per])
    # head: six boards
    bx=[];rh=R(H)-.026;w=2*rh/6;zh=H-.034
    head=[];pr=random.Random(5)
    def headgrid(res):
        q=[]
        for k in range(6):
            y0=-rh+k*w;P=[]
            for i in range(res+1):
                y=y0+w*i/res;e=min(i,res-i)/res;yy=max(-rh*.9999,min(rh*.9999,y));l=math.sqrt(rh*rh-yy*yy);P.append([(x*l,y,zh+(-.004 if res>1 and i in(0,res) else 0)+pr.uniform(-1,1)*0) for x in np.linspace(-1,1,14 if res>1 else 6)])
            q.append(P)
        return q
    hh=[]
    for k,P in enumerate(headgrid(8)):
        o=grid('hd',np.array(P)[:, ::1],closed=False,flip=True,loc=lambda i,j,di,dj,k=k:np.stack([(j+dj)*.04+k*2.3,(i+di)*.011+k*4.1,0*i+k*3.3],1).astype(np.float32),pid=lambda i,j,k=k:np.full(len(i),[.1,.7,.3,.9,.2,.6][k]));hh.append(o)
    hoops=[(.035,.045),(.155,.04),(.705,.04),(.820,.045)]
    hz=[]
    def hoop(z,w,seg,fine):
        t=.0042;pf=[(R(z)-.004,z),(R(z)+t,z),(R(z+w/2)+t+.0004,z+w/2),(R(z+w)+t,z+w),(R(z+w)-.004,z+w)]
        return pf
    hi_h=[]
    for z,w_ in hoops:
        p=hoop(z,w_,0,1);hi_h.append(lathe('hp',[p[0],(p[1][0]-.001,p[1][1]),(p[1][0],p[1][1]+.0015),p[2],(p[3][0],p[3][1]-.0015),(p[3][0]-.001,p[3][1]),p[4]],160))
    # rivets where each hoop overlaps
    for i,(z,w_) in enumerate(hoops):
        a=1.1+i*.9
        for d in(-.03,.03):
            r=R(z+w_/2)+.004;bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=8,radius=.0062,location=(r*math.cos(a+d),r*math.sin(a+d),z+w_/2));o=bpy.context.object;bpy.ops.object.transform_apply();hi_h.append(o)
    def ex(s,c,h,d):
        an=s.mul(s.add(s.f('ARCTAN2',s.y,s.x),6.2831853),20/6.2831853);fr=s.f('ABSOLUTE',s.sub(s.f('FRACT',an),.5));rim=s.mp(s.f('SQRT',s.add(s.mul(s.x,s.x),s.mul(s.y,s.y))),.232,.238)
        c=s.mix(s.mul(s.mp(fr,.435,.492),rim,.85),c,(.022,.012,.008));ids=s.nd('ShaderNodeAttribute',attribute_name='pid').outputs['Fac'];c=s.mix(s.mp(ids,.55,1.,0,.45),c,(.09,.045,.02));c=s.mix(s.mp(ids,.4,.0,0,.30),c,(.52,.34,.18))
        k=nailmask(s,[(-.0,-R(.47)-.0,.47)])
        c=s.mix(s.mp(k,.075,.03,0,.45),c,(.07,.035,.022))     # wine stain round the bung
        for z,w_ in hoops:c=s.mix(s.mul(s.mp(s.z,z-.035,z),s.mp(s.z,z+.004,z),.45),c,(.09,.045,.025))
        low=s.mp(s.add(s.z,s.mul(s.sub(d['blot'],.5),.25)),.13,.0,0,.5);c=s.mix(low,c,(.07,.06,.045));return c,h
    wm=wood('bw',(.135,.070,.032),(.40,.235,.115),.38,.07,False,ex)
    for o in[hb]+hh:setm(o,wm)
    im=iron()
    for o in hi_h:setm(o,im)
    bz=.47;bung=lathe('bg',[(.030,-.01),(.030,.008),(.026,.011),(.0005,.012)],24);move(bung,(0,-R(bz),bz),(90,0,0));cb=wood('ck',(.33,.20,.11),(.58,.40,.24),.1,.03,False);setattr_(bung,'loc',np.zeros((len(bung.data.loops),3))+.3);setm(bung,cb)
    # game model
    sg=20
    zs=[0,.035,.08,.155,.195,.32,.45,.58,.705,.745,.82,.865,H]
    body=lathe('lb',[(R(z),z) for z in zs]+[(R(H)-.021,H),(R(H)-.026,H-.034)],sg)
    lh=[]
    cap=mk('cp',[((R(H)-.026)*math.cos(a),(R(H)-.026)*math.sin(a),H-.034) for a in np.arange(sg)*2*np.pi/sg],[tuple(range(sg))])
    for z,w_ in hoops:lh.append(lathe('lh',hoop(z,w_,0,0)[0:2]+hoop(z,w_,0,0)[3:],sg))
    lbg=lathe('lbg',[(.030,-.01),(.030,.010),(.022,.012)],8,cap=True);move(lbg,(0,-R(bz),bz),(90,0,0))
    lo=join([body,cap,lbg]+lh,'Barrel')
    act(lo);bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38))
    bakeout(lo,[hb,bung]+hh+hi_h,'Barrel','BarrelOak',extr=.012);
    finish([lo],'out2/barrel.glb')
def crate():
    reset();rng=random.Random(8);W,D,H,t=.6,.4,.36,.016
    X,Y,Z=(1,0,0),(0,1,0),(0,0,1);b=[];j=(0,.0018,.003)
    for k in range(4):b.append(((0,-D/2+.06+k*.0935,.014),(W-.05,.088,.016),(X,Y,Z),*j))
    hs=[(.012,.098),(.126,.100),(.242,.100)]
    for z,w in hs:
        for s in(-1,1):
            b.append(((0,s*(D/2-.022),z+w/2),(W-.044,w,t),(X,Z,Y),*j));b.append(((s*(W/2-.022),0,z+w/2),(D-.066,w,t),(Y,Z,X),*j))
    for sx in(-1,1):
        for sy in(-1,1):b.append(((sx*(W/2-.019),sy*(D/2-.019),H/2),(H,.037,.037),(Z,X,Y),0,.0012,.001))
    nb=len(b)
    up=.8
    for k in range(4):b.append(((0,-D/2+.0525+k*.0975,H+.009+up),(W,.093,.017),(X,Y,Z),*j))
    for s in(-1,1):b.append(((s*.215,0,H+.027+up),(D-.03,.05,.018),(Y,X,Z),*j))
    lo=planks('Crate',b,rng)
    fpl=[p.index for p in lo.data.polygons if p.center.z>.7]
    nails=[(sx*(W/2-.0365),sy*(D/2-.0135),z+w*q) for sx in(-1,1) for sy in(-1,1) for z,w in hs for q in(.25,.75)]
    nails=[(sx*(W/2-.049),sy*(D/2-.014),z+w*q) for sx in(-1,1) for sy in(-1,1) for z,w in hs for q in(.25,.75)]
    nails+=[(s*.215,-D/2+.0525+k*.0975,H+.036+up) for s in(-1,1) for k in range(4)]
    def ex(s,c,h,d):
        k=nailmask(s,nails);c=s.mix(s.mp(k,.017,.004,0,.55),c,(.13,.055,.025));c=s.mix(s.mp(k,.0056,.0044),c,(.055,.035,.028))
        # branded merchant's mark on the long sides: ring, cross and bar
        zc=s.sub(s.z,.176);r=s.f('SQRT',s.add(s.mul(s.x,s.x),s.mul(zc,zc)));ax=s.f('ABSOLUTE',s.x);az=s.f('ABSOLUTE',zc)
        ring=s.mp(s.f('ABSOLUTE',s.sub(r,.040)),.0042,.0026);v=s.mul(s.mp(ax,.0036,.0022),s.mp(r,.041,.039));hz=s.mul(s.mp(s.f('ABSOLUTE',s.sub(zc,.012)),.0036,.0022),s.mp(ax,.022,.020));dg=s.mul(s.mp(s.f('ABSOLUTE',s.add(zc,.016)),.0036,.0022),s.mp(ax,.013,.011))
        m=s.f('MAXIMUM',s.f('MAXIMUM',ring,v),s.f('MAXIMUM',hz,dg));m=s.mul(m,s.mp(s.f('ABSOLUTE',s.ny),.6,.8),s.mp(s.f('ABSOLUTE',s.y),.165,.168),s.mp(d['gr'],.2,.5,.6,1.))
        c=s.mix(s.mul(m,.9),c,(.022,.012,.008));h=s.sub(h,s.mul(m,.5))
        low=s.mp(s.add(s.z,s.mul(s.sub(d['blot'],.5),.2)),.09,.0,0,.45);c=s.mix(low,c,(.09,.07,.05))
        return c,h
    setm(lo,wood('cw',(.24,.140,.065),(.56,.385,.215),.45,.10,True,ex))
    # straw for the open crate, modelled blade by blade and baked to a lumpy sheet
    n1=len(lo.data.polygons)
    hx,hy=W/2-.032,D/2-.032;zf=lambda x,y:.215+.03*noise.noise(Vector((x*7,y*7,3)))+.018*noise.noise(Vector((x*17,y*17,8)))-.03*(abs(x)/hx)**6
    g=[[(-hx+2*hx*i/10,-hy+2*hy*j/7,zf(-hx+2*hx*i/10,-hy+2*hy*j/7)) for i in range(11)] for j in range(8)]
    sl=grid('sl',np.array(g),closed=False)
    vs=[];fs=[]
    for q in range(2600):
        x,y=rng.uniform(-hx,hx),rng.uniform(-hy,hy);a=rng.uniform(0,6.28);L=rng.uniform(.05,.12);w=rng.uniform(.0012,.0022);cv=rng.uniform(-.02,.02);b0=len(vs);hgt=rng.uniform(-.006,.007)
        for k in range(5):
            u=k/4-.5;px=x+math.cos(a)*u*L-math.sin(a)*cv*(4*u*u);py=y+math.sin(a)*u*L+math.cos(a)*cv*(4*u*u);px=max(-hx,min(hx,px));py=max(-hy,min(hy,py));z=zf(px,py)+hgt+.006*math.sin(u*5+q)
            for (e,dz) in((-w,0),(0,w*1.1),(w,0)):vs.append((px-math.sin(a)*e,py+math.cos(a)*e,z+dz))
        for k in range(4):
            for m in(0,1):o=b0+k*3+m;fs.append((o,o+3,o+4,o+1))
    sh=mk('sh',vs,fs);under=dup(sl);move(under,(0,0,-.012))
    s=Mt('straw');isl=s.geo.outputs['Random Per Island'];c=s.mix(isl,(.42,.27,.085),(.78,.60,.27));c=s.mix(s.mp(isl,.9,.95),c,(.25,.16,.06));sm_=s.done(s.ao(c,.02,.12,(.05,.03,.012)),None,rough=.8);setm(sh,sm_);s=Mt('su');setm(under,s.done(s.mix(0.,(.10,.065,.025),(0.,0,0))))
    bakeout(lo,None,'Crate2','CratePine',margin=.004,ang=30)
    bakeout(sl,[sh,under],'Straw','CrateStraw',S=512,extr=.02,ground=False,rough=False)
    for o in(sh,under):bpy.data.objects.remove(o)
    lid=split(lo,'Closed_lid',set(fpl));move(lid,(0,0,-up));body=split(lo,'Closed_body',set(range(n1))-set(fpl));bpy.data.objects.remove(lo)
    sl.name='Open_straw';finish([empty('Closed',[body,lid]),empty('Open',[link(body,'Open_body'),sl])],'out2/crate.glb')
def bench():
    reset()
    def fn(tag):
        def f(p,n,fine):
            q=p.copy();d=.008*nzv(p,2.3,tag*7.1)+.004*nzv(p,6,tag*3.3)
            if tag==0 and p.z>.42:q.z-=.013*math.exp(-((p.x+.33)/.2)**2)*(1-.6*(p.y/.23)**2)+.011*math.exp(-((p.x-.30)/.2)**2)*(1-.6*(p.y/.23)**2)
            if fine:
                d+=chips(p,n)
                if tag==0 and abs(n.y)>.8:    # moulded groove along the front edge
                    d-=.007*math.exp(-((p.z-.408)/.0055)**2)
                if tag in(1,2) and abs(n.x)>.8:  # sunk panel in each leg
                    i=min(.125-abs(p.y),p.z-.07,.30-p.z);t=min(1,max(0,i/.012));d-=.009*t*t*(3-2*t)
            return q+n*d
        return f
    A=block('seat',1.65,.462,.365,.463,(8,3),.0,.02,.018,True);h=[carve(A,fn(0))];L=[A]
    for k,s in((1,-1),(2,1)):
        b=block('leg',.15,.34,-.004,.375,(1,2),-.0,.018,.012);move(b,(s*.55,0,0));L.append(b);h.append(carve(b,fn(k)))
        c=block('foot',.21,.40,-.006,.06,(1,2),.006,.02,.014);move(c,(s*.55,0,0));L.append(c);h.append(carve(c,fn(k+2)))
    m=stone('bs',.10,.8,.40,.16)
    for o in h:setm(o,m)
    lo=join(L,'BenchStone');bakeout(lo,h,'Bench','BenchStoneTex',extr=.026);finish([lo],'out2/bench_stone.glb')
def bollard():
    reset()
    prof=smooth(dens([(.205,.07),(.200,.10),(.165,.17),(.142,.26),(.138,.34),(.150,.40),(.190,.43),(.215,.475),(.213,.53),(.175,.585),(.09,.612),(.002,.616)],180),18)
    lp=[prof[i] for i in(0,16,38,60,80,98,110,122,134,148,160,172)]
    def shape(fine):
        def rf(r,z,a):
            x=r*np.cos(a);y=r*np.sin(a);o=np.zeros_like(r)
            for i in range(r.shape[0]):
                for j in range(r.shape[1]):
                    p=Vector((x[i,j],y[i,j],z[i,j]));d=.007*nzv(p,3.1,4)+.004*nzv(p,7,2)
                    if fine:
                        d+=-max(0,nzv(p,10,3)-.25)*.02+.0028*nzv(p,24,5)+.0014*nzv(p,60,9)
                        for zz,dp in((.262,.006),(.288,.0075),(.318,.005)):d-=dp*math.exp(-((p.z-zz-.010*math.sin(a[i,j]+1))/.0085)**2)*(.6+.4*math.cos(a[i,j]+1.57))
                    o[i,j]=d
            return r+o*np.minimum(1,r/.05),z
        return rf
    hi=lathe('h',prof,320,shape(True),cap=True);lo=lathe('l',lp,18,shape(False),cap=True)
    b=block('b',.575,.575,-.002,.085,(3,3),.006,.03,.018);hb=carve(b,lambda p,n,f:p+n*(.007*nzv(p,3,8)+(chips(p,n) if f else 0)))
    def ex(s,c,h,d):
        pol=s.mul(s.mp(s.z,.215,.25),s.mp(s.z,.37,.335));c=s.mix(s.mul(pol,.45),c,(.24,.205,.165))
        salt=s.mul(s.mp(d['med'],.5,.66),s.mp(s.z,.42,.5),.45);c=s.mix(salt,c,(.62,.60,.55));return c,s.mul(h,s.sub(1.,s.mul(pol,.55))),s.sub(.88,s.mul(pol,.38))
    m=stone('bo',.13,.55,.12,.16,ex);setm(hi,m);setm(hb,m)
    lo=join([lo,b],'Bollard');bakeout(lo,[hi,hb],'Bollard','BollardStoneTex',extr=.022)
    rm=rope_tex();rr=.0165
    from mathutils.bvhtree import BVHTree
    bv=BVHTree.FromPolygons([v.co for v in lo.data.vertices],[tuple(p.vertices) for p in lo.data.polygons])
    def surf(a,z):
        h=bv.ray_cast(Vector((math.cos(a)*.6,math.sin(a)*.6,z)),Vector((-math.cos(a),-math.sin(a),0)))[0];return math.hypot(h.x,h.y) if h else .15
    pts=[];turns=3.0;ns=62;a0=-math.pi/2+.2
    for i in range(ns):
        t=i/(ns-1);a=a0+turns*2*math.pi*t;z=.345-.030*turns*t+.004*math.sin(a*2);r=surf(a,z)+rr*.93;pts.append(Vector((math.cos(a)*r,math.sin(a)*r,z)))
    tl=[(.158,-.150,.247),(.152,-.205,.215),(.132,-.255,.168),(.10,-.300,.125),(.062,-.345,.075),(.02,-.41,.032),(-.025,-.49,.018),(-.07,-.60,.0165),(-.06,-.78,.0165),(.02,-.95,.0165),(.09,-1.12,.0165),(.10,-1.30,.0165),(.04,-1.48,.0165),(-.02,-1.64,.0165),(-.01,-1.795,.0165)]
    P=pts+[Vector(q) for q in tl]
    for _ in range(1):
        for i in range(ns-1,ns+4):P[i]=(P[i-1]+P[i]*2+P[i+1])/4
    ro=rope('Roped_rope',P,rr,6,rm);vao([ro],.08)
    lo.name='Plain_bollard';finish([empty('Plain',[lo]),empty('Roped',[link(lo,'Roped_bollard'),ro])],'out2/bollard_stone.glb')
def coil():
    reset();rm=rope_tex();rng=random.Random(4);rr=.0135;P=[];
    # laid down as a sailor does it: outward on the ground, back in on top
    for lay,(ra,rb_,tn) in enumerate(((.145,.232,3.35),(.222,.158,2.6))):
        n=int(tn*22);base=0 if lay==0 else a1
        for i in range(n):
            t=i/(n-1);a=base+t*tn*2*math.pi;r=ra+(rb_-ra)*t+.004*noise.noise(Vector((a*1.3,lay*5,0)));z=rr+(lay*rr*1.72)*(min(1,t*n/7) if lay else 1)+.0025*max(0,noise.noise(Vector((a*2.1,lay*9,4))))
            P.append(Vector((math.cos(a)*r,math.sin(a)*r,z)))
        a1=base+tn*2*math.pi+.13
    a=math.atan2(P[-1].y,P[-1].x);d=(P[-1]-P[-2]).normalized()
    # the free end crosses the coil and falls outside it
    q=P[-1];out=Vector((math.cos(a+.9),math.sin(a+.9),0))
    for k in range(1,13):
        t=k/12;r=.158+(.345-.158)*t**1.1;aa=a+.13*k*(1-.35*t);z=max(rr,rr*(4.75 if .12<t<.60 else 4.75-(t-.6)*16 if t>=.6 else 2.72+t*17));P.append(Vector((math.cos(aa)*r,math.sin(aa)*r,min(z,rr*4.75))))
    for _ in range(2):
        for i in range(len(P)-14,len(P)-1):P[i]=(P[i-1]+P[i]*2+P[i+1])/4
    o=rope('RopeCoil',P,rr,6,rm)
    # whipped end: a tight binding of thin twine
    e=P[-1];dd=(P[-1]-P[-3]).normalized();w=rope('wh',[e-dd*.024,e-dd*.012,e+dd*.002],rr*1.13,6,rm)
    for l in w.data.uv_layers[0].data:l.uv=(l.uv.y*3,l.uv.x*.33+.1)
    rot=0
    o=join([o,w],'RopeCoil')
    y=max(v.co.y for v in o.data.vertices);print('coil',o.dimensions)
    vao([o],.05,.18);finish([o],'out2/rope_coil.glb')
G=globals()
for w in which:print('##',w);G[w]()
