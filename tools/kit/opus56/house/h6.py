import sys,os,json;sys.path.insert(0,'/home/claude/w');os.chdir('/home/claude/w')
from hk.h5 import *
import hk.h5 as H5
rng=random.Random(33)
def apoly(hw,z0,sp,y,n=10,ins=0.):
    P=[(-hw,z0),(hw,z0)]+[(hw*math.cos(a),sp+hw*math.sin(a)) for a in np.linspace(0,math.pi,n+1)];o=mk('ap',[(x,y,z) for x,z in P],[tuple(range(len(P)))],smooth=False);bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=bm.faces);bm.to_mesh(o.data);bm.free();return fixn(o,Vector((0,-1,0)))
def main():
    reset();S=Set();H5.rng=rng;ir=Mt('ir2');ir=ir.done(ir.ao(ir.mix(ir.mp(ir.n(38,5,.7),.58,.78,0,.7),(.036,.036,.040),(.12,.050,.022)),.05,.3),ir.n(90,3),.0018,.5)
    pt=paint('pt');dpt=paint('dp',wear=(.70,1.05));ow=oldwood('ow',dark=(.12,.062,.028),light=(.34,.195,.095),grey=.4)
    st=stone('ds',.02,.25,.35,.08,lambda s,c,h,d:(s.mix(.45,c,(.60,.53,.42)),h,.9),.0035)
    pale=Mt('pale');b=pale.n(3,4);f=pale.n(40,5,.7);c=pale.mix(pale.mp(b,.3,.7),(.46,.41,.32),(.66,.60,.49));c=pale.mix(pale.mp(f,.5,.72,0,.45),c,(.30,.26,.20));c=pale.mix(pale.mul(pale.mp(pale.nz,-.2,-.8),.5),c,(.20,.17,.13));pale=pale.done(pale.ao(c,.06,.25),f,.0022,.88)
    br=Mt('br');br=br.done(br.ao(br.mix(br.mp(br.n(30,4),.35,.7),(.10,.065,.022),(.36,.24,.075)),.04,.3),None,rough=.42)
    cop=Mt('cop');k=cop.n(5,5,.65,(1,1,.35));cop=cop.done(cop.ao(cop.mix(cop.mp(k,.55,.75,0,.6),cop.mix(cop.mp(k,.3,.6),(.10,.045,.022),(.24,.115,.055)),(.12,.22,.17)),.04,.3),cop.n(50,3),.0012,.5)
    bk=Mt('bk');i=bk.nd('ShaderNodeObjectInfo').outputs['Random'];k=bk.n(45,5,.7);bk=bk.done(bk.ao(bk.mix(bk.mp(k,.4,.75,0,.6),bk.mix(i,(.30,.085,.045),(.52,.21,.115)),(.18,.10,.07)),.04,.2),k,.003,.92)
    def glassm(n,z0,z1):s=Mt(n);k=s.n(1.6,3);q=s.add(k,s.mul(s.sub(s.z,(z0+z1)/2),.22));return s.done(s.mix(s.mp(q,.35,.72),(.010,.016,.022),(.080,.115,.140)),None,rough=.10)
    dark=Mt('dk');dark=dark.done(dark.mix(0.,(.008,.007,.006),(0.,0,0)),None)
    def hi(o,m):setm(o,m);o.data.transform(Matrix.Translation(S.off[S.n]));S.hi.append(o)
    def lo(o):o.data.transform(Matrix.Translation(S.off[S.n]));S.lo.append((S.n,o))
    def blk(m,ends=(),k_=.6,**k):
        o=boxh(**k);h=stonehi(o,k_);noback(o,(Vector((0,1,0)),)+tuple(Vector(e) for e in ends));hi(h,m);lo(o)
    def ball(p,r,m):bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,radius=r,location=p);o=bpy.context.object;act(o);bpy.ops.object.shade_smooth();hi(o,m)
    def knock(x,y,z):hi(mk('kn',*sweep([Vector((x+.052*math.cos(a),y-.016,z-.05+.052*math.sin(a))) for a in np.arange(24)*2*np.pi/24],.010,8,True)[:2]),br);ball((x,y-.004,z),.026,br)
    def fan(hw,sp,y,m,R,n=8,r=.0085,a0=.0):
        for k in range(n+1):a=math.pi*k/n;d=Vector((math.cos(a),0,math.sin(a)));hi(mk('fr',*sweep([Vector((0,y,sp))+d*R[0],Vector((0,y,sp))+d*(hw-.005)],r,8)[:2]),m)
        for q in R:hi(mk('fa',*sweep([Vector((q*math.cos(a),y,sp+q*math.sin(a))) for a in np.linspace(0,math.pi,40)],r,8)[:2]),m)
    def rim(hw,sp,y,m,w=.05):   # wooden frame along the arch
        hi(mk('ri',*sweep([Vector(((hw-w/2)*math.cos(a),y,sp+(hw-w/2)*math.sin(a))) for a in np.linspace(0,math.pi,40)],w/2,8)[:2]),m)
    def panels(b,w,z0,z1,rows,y,cs=.05):
        for s in(-1,1):
            for x in(w-.045,cs):bx(b,(s*x,y+.025,(z0+z1)/2),(z1-z0,.09,.05),(Z,X,Y),(0,.0004,.0005))
            rs=[z0]+rows+[z1]
            for i in range(0,len(rs),2):bx(b,(s*w/2,y+.026,(rs[i]+rs[i+1])/2),(w-.18,rs[i+1]-rs[i],.048),(X,Z,Y),(0,.0004,.0005))
            yield s,rs
    def stonearch(hw,sp,widths,hs,z0,nv,m,y0=-.065,key=.05,step=None,y1=.10):
        for s in(-1,1):
            z=z0
            for i,h in enumerate(hs):
                w=widths[(i+(s>0))%2];a,b_=sorted((s*(hw-.006),s*(hw+w)));blk(m,() if w==max(widths) else((0,0,1),(0,0,-1)),x0=a,x1=b_,y0=y0+rng.uniform(-.006,.006),y1=y1,z0=z+.003,z1=z+h-.003);z+=h
        for i in range(nv):
            a0,a1=math.pi*i/nv+.004,math.pi*(i+1)/nv-.004;k=i==nv//2;R=hw+(max(widths) if i%2 else max(widths)*.86)+(key if k else 0);y=y0-(.03 if k else 0)+rng.uniform(-.005,.005);pp=lambda a,r:(r*math.cos(a),sp+r*math.sin(a));q=[pp(a0,hw-.006-(.03 if k else 0)),pp(a0,R),pp(a1,R),pp(a1,hw-.006-(.03 if k else 0))];o=fixn(hexa('v',[(x,y1,z) for x,z in q]+[(x,y,z) for x,z in q]));h=stonehi(o,.5);noback(o)
            # joints between arch stones are never seen
            tg=[Vector((-math.sin(a0),0,math.cos(a0)))*-1,Vector((-math.sin(a1),0,math.cos(a1)))]
            if not k:noback(o,tuple(tg))
            hi(h,m);lo(o)
        if step:blk(m,((0,0,-1),),x0=-hw-step,x1=hw+step,y0=-.36,y1=.36,z0=0,z1=.15)
    # ---- arched front door
    S.start('ArchDoor');w,y,z0,sp=.60,.33,.15,1.90;b=[]
    for s,rs in panels(b,w,z0,sp-.04,[.33,.80,.92,1.48,1.58,1.74],y):
        for i in(1,3,5):
            h=rs[i+1]-rs[i];c=(rs[i]+rs[i+1])/2;bx(b,(s*w/2,y+.046,c),(h,w-.17,.02),(Z,X,Y),(0,0,0));bx(b,(s*w/2,y+.034,c),(h-.075,w-.25,.026) if h>.2 else (w-.25,h-.06,.026),(Z,X,Y) if h>.2 else (X,Z,Y),(0,.0004,.0005))
        knock(s*w/2,y+.022,1.30)
    bx(b,(0,y-.010,(z0+sp)/2),(sp-z0,.048,.03),(Z,X,Y),(0,.0004,.0005));bx(b,(0,y-.004,sp+.0),(2*w,.09,.075),(X,Z,Y),(0,.0004,.0005));hi(planks('d',b,rng),dpt);rim(w,sp,y+.03,dpt)
    gl=apoly(w,z0,sp,y+.05,24);hi(gl,glassm('g1',sp,2.5));fan(w-.04,sp+.045,y+.02,ir,(.14,.33));lo(apoly(w,z0,sp,y,10));lo(noback(boxh(-w,w,y-.042,y,sp-.04,sp+.042),(Vector((0,1,0)),Vector((1,0,0)),Vector((-1,0,0)))));lo(noback(boxh(-.024,.024,y-.025,y,z0,sp-.04),(Vector((0,1,0)),Vector((0,0,1)),Vector((0,0,-1)))))
    S.start('ArchStone');stonearch(.60,1.90,(.225,.145),(.44,.36,.42,.53),.15,9,st,step=.26)
    # ---- shop front
    S.start('Shop');w,y,sp=.92,.33,1.55;b=[]
    for s in(-1,1):
        for x in(w-.045,.050):bx(b,(s*x,y+.025,(z0+sp)/2),(sp-z0,.09,.05),(Z,X,Y),(0,.0004,.0005))
        for za,zb in((z0,.30),(.74,.84),(1.42,sp)):bx(b,(s*w/2,y+.026,(za+zb)/2),(w-.18,zb-za,.048),(X,Z,Y),(0,.0004,.0005))
        bx(b,(s*w/2,y+.046,.52),(w-.17,.46,.02),(X,Z,Y),(0,0,0));bx(b,(s*w/2,y+.034,.52),(w-.27,.35,.026),(X,Z,Y),(0,.0004,.0005));bx(b,(s*w/2,y+.036,1.13),(.60,.030,.030),(Z,X,Y),(0,0,0))
    bx(b,(0,y-.010,(z0+sp)/2),(sp-z0,.048,.03),(Z,X,Y),(0,.0004,.0005));bx(b,(0,y-.004,sp),(2*w,.10,.075),(X,Z,Y),(0,.0004,.0005));bx(b,(.09,y-.01,1.0),(.0,.0,.0)) if 0 else None;hi(planks('d',b,rng),dpt);rim(w,sp,y+.03,dpt);fan(w-.03,sp+.05,y+.028,dpt,(.20,),6,.014)
    s=Mt('sg');k=s.n(2.5,3);sm=s.done(s.mix(s.mp(s.add(k,s.mul(s.sub(1.6,s.z),.35)),.35,.85),(.022,.012,.005),(.34,.185,.060)),None,rough=.10);hi(apoly(w,z0,sp,y+.052,24),sm)
    b=[];bx(b,(.075,y-.004,1.0),(.16,.045,.012),(Z,X,Y),(0,0,0));hi(planks('k',b,rng),br);ball((.075,y-.002,1.03),.022,br)
    lo(apoly(w,z0,sp,y,12));lo(noback(boxh(-w,w,y-.042,y,sp-.05,sp+.05),(Vector((0,1,0)),Vector((1,0,0)),Vector((-1,0,0)))));lo(noback(boxh(-.024,.024,y-.025,y,z0,sp-.05),(Vector((0,1,0)),Vector((0,0,1)),Vector((0,0,-1)))))
    S.start('ShopStone');stonearch(.92,1.55,(.20,.20),(.70,.70),.15,11,pale,y0=-.05,step=.20)
    # ---- boat store
    S.start('Boat');w,y,z0b,sp=.98,.33,.04,1.35;n=10
    for i in range(n):
        x0=-w+2*w*i/n+.003;x1=x0+2*w/n-.006;t=lambda x:sp+math.sqrt(max(0,.978**2-x*x));xs=np.linspace(x0,x1,4);P=[(x1,z0b),(x0,z0b)]+[(x,t(x)) for x in xs];N=len(P);yy=y+rng.uniform(-.003,.003);o=mk('p',[(x,yy,z) for x,z in P]+[(x,y+.05,z) for x,z in P],[tuple(range(N)),tuple(range(N,2*N))[::-1]]+[(q,q+N,(q+1)%N+N,(q+1)%N) for q in range(N)],smooth=False);fixn(o);L=[(o.data.vertices[v].co.z+i*3,o.data.vertices[v].co.x+i*7,.0) for f in o.data.polygons for v in f.vertices];setattr_(o,'loc',np.array(L,np.float32));setattr_(o,'pid',np.full(len(L),rng.random()));hi(o,dpt)
    b=[]
    for zz in(.30,1.12):
        for s in(-1,1):bx(b,(s*.50,y-.002,zz),(.90,.13,.024),(X,Z,Y),(0,.001,.001))
    bx(b,(0,y-.004,1.18),(2.2,.075,.03),(Z,X,Y),(0,.001,.001));hi(planks('z',b,rng),dpt);b=[]
    for zz in(.58,1.50):
        for s in(-1,1):
            bx(b,(s*.60,y-.004,zz),(.62,.055,.010),j=(0,0,0))
            for q in(.36,.52,.68,.84):bx(b,(s*q,y-.010,zz),(.020,.008,.020),j=(0,0,0))
    hi(planks('i',b,rng),ir);hi(mk('r',*sweep([Vector((.13+.05*math.cos(a),y-.010,1.0+.05*math.sin(a))) for a in np.arange(24)*2*np.pi/24],.009,8,True)[:2]),ir)
    lo(apoly(w,z0b,sp,y,12));lo(noback(boxh(-.036,.036,y-.026,y,z0b,sp+.94),(Vector((0,1,0)),Vector((0,0,1)),Vector((0,0,-1)))))
    S.start('BoatStone');stonearch(.98,1.35,(.20,.135),(.40,.32,.36,.27),0,11,st,y1=.36);blk(st,((1,0,0),(-1,0,0),(0,0,-1)),x0=-.98,x1=.98,y0=-.03,y1=.36,z0=0,z1=.045)
    # ---- small window, 1.0 by 1.2, and its stone
    cr=wood('cr',(.20,.115,.055),(.50,.335,.19),.5,.05,True,lambda s,c,h,d:(s.mix(s.mp(s.add(s.mp(d['blot'],.4,.75,0,.55),s.mul(d['e'],.6)),.45,.95,.97,.15),c,(.66,.60,.48)),h),.0012)
    cu=Mt('cu');fo=cu.n(1,2,.5,(30,1,1.1));cu=cu.done(cu.ao(cu.mix(cu.mp(fo,.3,.7),(.26,.235,.19),(.60,.56,.48)),.06,.3),fo,.03,.9)
    S.start('SmallWin');W,z1=1.0,1.2;w=.5;y=GLZ-.05;b=[]
    for s in(-1,1):
        for x,q,t in((w-.022,.044,.05),(w-.068,.046,.04),(.028,.040,.045)):bx(b,(s*x,y+.02,z1/2),(z1-.0,q,t),(Z,X,Y),(0,.0004,0))
        bx(b,(s*.23,y+.036,.6),(.37,.022,.024),(X,Z,Y),(0,0,0))
    bx(b,(0,y+.006,z1/2),(z1-.09,.040,.03),(Z,X,Y),(0,.0004,0))
    for z in(.022,z1-.022,.066,z1-.066):bx(b,(0,y+.023,z),(W-.1,.044,.046),(X,Z,Y),(0,.0004,0))
    hi(planks('w',b,rng),cr);hi(mk('g',[(-w,y+.05,0),(w,y+.05,0),(w,y+.05,z1),(-w,y+.05,z1)],[(0,1,2,3)]),glassm('g3',0,z1))
    P=[[(x,y+.0485,.09+.44*t) for x in np.linspace(-.42,.42,30)] for t in np.linspace(0,1,6)];o=grid('c',np.array(P),closed=False);fixn(o,Vector((0,-1,0)));hi(o,cu)
    hi(mk('cr',*sweep([Vector((-.43,y+.044,.53)),Vector((.43,y+.044,.53))],.006,8)[:2]),br);lo(rec([-w,-w+.09,-.048,.048,w-.09,w],[0,.09,z1-.09,z1],{(1,1),(3,1)},y,.034))
    S.start('SmallStone');blk(pale,x0=-.62,x1=.62,y0=-.085,y1=GLZ-.02,z0=-.075,z1=.006)
    for s in(-1,1):
        z=0
        for h in(.62,.58):a,b_=sorted((s*.495,s*.635));blk(pale,((0,0,1),(0,0,-1),(-s,0,0)),x0=a,x1=b_,y0=-.030,y1=.04,z0=z+.002,z1=z+h-.002);z+=h
    blk(pale,((0,0,1),),x0=-.655,x1=.655,y0=-.038,y1=.04,z0=1.20,z1=1.345);blk(pale,((0,0,-1),),x0=-.70,x1=.70,y0=-.10,y1=0,z0=1.345,z1=1.405)
    # ---- rich window head: frieze, cornice and pediment on two brackets; and the rich door's head
    def bracket(x,z,h,d,wd=.055):
        pr=[(0,z),(-d,z),(-d,z-.03),(-d*.80,z-h*.22),(-d*.55,z-h*.34),(-d*.62,z-h*.55),(-d*.45,z-h*.85),(0,z-h)];n=len(pr);vs=[(x-wd,q,r) for q,r in pr]+[(x+wd,q,r) for q,r in pr];o=mk('co',vs,[tuple(range(n)),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],smooth=False);bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4]);bm.to_mesh(o.data);bm.free();fixn(o);h_=stonehi(o,.35);noback(o,(Vector((0,1,0)),Vector((0,0,1))));hi(h_,pale);lo(o)
    S.start('Pediment');blk(pale,((0,0,1),),x0=-.655,x1=.655,y0=-.038,y1=.04,z0=1.60,z1=1.79);[bracket(s*.58,1.79,.26,.10) for s in(-1,1)];blk(pale,((0,0,-1),),x0=-.74,x1=.74,y0=-.125,y1=0,z0=1.79,z1=1.845)
    q=[(-.70,1.845),(.70,1.845),(0,2.045)];o=fixn(mk('t',[(x,-.045,z) for x,z in q]+[(x,.02,z) for x,z in q],[(0,1,2),(3,5,4),(0,1,4,3),(1,2,5,4),(2,0,3,5)],smooth=False));hi(stonehi(o,.3),pale);lo(noback(o,(Vector((0,1,0)),Vector((0,0,-1)))))
    for s in(-1,1):
        d=Vector((-s*.74,0,.212)).normalized();u=Vector((0,-1,0));v=d.cross(u);v=v if v.z>0 else -v;p,e=Vector((s*.76,0,1.838)),Vector((0,0,2.055));P=[]
        for c_ in(p,e):P.append([c_+u*.13,c_+u*.13+v*.055,c_+v*.055,c_])
        o=fixn(hexa('r',[tuple(x) for x in P[0]]+[tuple(x) for x in P[1]]));hi(stonehi(o,.3),pale);lo(noback(o))
    S.start('RichDoor');blk(pale,((0,0,1),(0,0,-1)),x0=-.76,x1=.76,y0=-.055,y1=.05,z0=2.845,z1=2.985);[bracket(s*.68,2.985,.30,.13,.065) for s in(-1,1)];blk(pale,((0,0,-1),),x0=-.88,x1=.88,y0=-.17,y1=0,z0=2.985,z1=3.05)
    # ---- the poor house: timber lintel, plank shutter, plank door
    S.start('Lintel');b=[];bx(b,(0,-.02,.075),(1.36,.15,.12),(X,Z,Y),(0,.004,.004));o=planks('l',b,rng);h=dup(o);S.add(noback(o),h,ow)
    S.start('PlankLeaf');W,H=.565,1.60;T=.032;b=[];n=4
    for i in range(n):bx(b,(W*(i+.5)/n,-T/2+rng.uniform(-.002,.002),H/2+rng.uniform(-.006,.006)),(H,W/n-.007,T),(Z,X,Y),(0,.0012,.001))
    for z in(.24,H-.24):bx(b,(W/2,-T-.010,z),(W-.04,.10,.022),(X,Z,Y),(0,.001,.001))
    p,q=Vector((.07,0,.30)),Vector((W-.07,0,H-.30));d=(q-p).normalized();bx(b,tuple((p+q)/2+Vector((0,-T-.009,0))),((q-p).length,.085,.02),(tuple(d),tuple(d.cross(Vector(Y))),Y),(0,.001,.001));hi(planks('pl',b,rng),pt);b=[]
    for z in(.24,H-.24):bx(b,(.14,-T-.024,z),(.26,.030,.006),j=(0,0,0))
    hi(planks('h',b,rng),ir);lo(rec([0,W],[0,H],(),-T-.008,0,0,True))
    S.start('PlankDoor');w,y,z0,z1=.52,.33,.15,2.12;b=[]
    for i in range(6):bx(b,(-w+2*w*(i+.5)/6,y+.025+rng.uniform(-.003,.003),(z0+z1)/2),(z1-z0,2*w/6-.013,.05),(Z,X,Y),(0,.001,.001))
    bx(b,(0,y-.004,z1+.045),(1.04,.09,.075),(X,Z,Y),(0,.0004,.0005));bx(b,(0,y+.02,2.585),(1.04,.03,.05),(X,Z,Y),(0,0,0))
    for x in(-.505,-.25,0,.25,.505):bx(b,(x,y+.02,2.38),(.42,.028,.035),(Z,X,Y),(0,0,0))
    hi(planks('d',b,rng),dpt);hi(mk('fg',[(-w,y+.045,2.2),(w,y+.045,2.2),(w,y+.045,2.6),(-w,y+.045,2.6)],[(0,1,2,3)]),glassm('g4',2.2,2.6));b=[]
    for z in(.50,1.75):
        bx(b,(-w+.36,y-.006,z),(.70,.05,.010),j=(0,0,0))
        for q in(.05,.2,.36,.52,.66):bx(b,(-w+q,y-.013,z),(.019,.008,.019),j=(0,0,0))
    bx(b,(.40,y-.005,1.05),(.17,.06,.010),(Z,X,Y),(0,0,0));hi(planks('i',b,rng),ir);hi(mk('r',*sweep([Vector((.40+.042*math.cos(a),y-.018,1.06+.042*math.sin(a))) for a in np.arange(20)*2*np.pi/20],.008,8,True)[:2]),ir)
    lo(rec([-w,w],[z0,z1],(),y,0));lo(noback(boxh(-w,w,y-.042,y+.04,z1+.008,z1+.082),(Vector((0,1,0)),Vector((1,0,0)),Vector((-1,0,0)))));lo(rec([-w,w],[z1+.082,2.6],(),y+.020,0))
    # ---- corner stones, foot course, cornice, floor band
    for n,a,b_ in(('QuoinL',.42,.27),('QuoinS',.27,.42),('QuoinM',.40,.26),('QuoinN',.26,.40)):
        S.start(n);S.off[n].z=1.5;o=boxh(-a,.030,-.030,b_,.004,.406);h=stonehi(o,.6);noback(o,(Vector((0,1,0)),Vector((-1,0,0)))) if 0 else None;hi(h,pale);lo(o)
    S.start('Plinth')
    x=-1.2
    for k in(.86,.70,.84):h=stonehi(boxh(x+.003,x+k-.003,-.06,0,0,.60),.6);hi(h,st);x+=k
    o=boxh(-1.2,1.2,-.06,0,0,.60);lo(noback(o,(Vector((0,1,0)),Vector((0,0,-1)),Vector((1,0,0)),Vector((-1,0,0)))))
    def mould(n,Pf,dent=None):
        S.start(n);S.off[n].z=2.;X_=1.2;vs=[(sx,-d,z) for d,z in Pf for sx in(-X_,X_)];f=[(i*2,i*2+1,i*2+3,i*2+2) for i in range(len(Pf)-1)];return vs,f
    Pr=[(0,0),(.035,.0),(.035,.10),(.055,.115),(.055,.225),(.13,.235),(.13,.285),(.165,.33),(.185,.365),(.185,.42),(0,.42)];vs,f=mould('Cornice',Pr);h=mk('c',vs,f,smooth=False);fixn(h,Vector((0,-1,.0001)));bm=bmesh.new();bm.from_mesh(h.data);bm.normal_update()
    for q in bm.faces:
        if q.normal.y>.01 or (abs(q.normal.y)<.01 and ((q.normal.z>0)!=(q.calc_center_median().z>S.off['Cornice'].z*0+.40))):q.normal_flip()
    bm.to_mesh(h.data);bm.free();hi(h,pale)
    for i in range(20):hi(boxh(-1.2+.12*i+.025,-1.2+.12*i+.095,-.118,-.05,.135,.225),pale)
    def strip(P):
        vs=[(sx,-d,z) for d,z in P for sx in(-1.2,1.2)];return mk('l',vs,[(i*2,i*2+1,i*2+3,i*2+2) for i in range(len(P)-1)],smooth=False)
    lo(strip([(.0,0),(.035,0),(.035,.105),(.115,.135),(.120,.228),(.13,.235),(.185,.365),(.185,.42),(0,.42)]))
    S.start('Band');S.off['Band'].z=2.;h=strip([(0,0),(.03,.012),(.03,.05),(.055,.075),(.055,.11),(0,.13)]);hi(h,pale);lo(strip([(0,0),(.03,.012),(.055,.075),(.055,.11),(0,.13)]))
    # ---- pipe, gutter, lamp
    S.start('Pipe');lath(S,[(.042,0),(.042,1.40)],6,cop,(0,0,0),top=False)
    for z in(.10,1.10):h=lathe('h',[(.043,z),(.054,z+.006),(.054,z+.044),(.043,z+.05)],40);hi(h,ir)
    S.start('Gutter');a=np.linspace(math.pi,2*math.pi,7);A=np.linspace(math.pi,2*math.pi,24);g=lambda a:grid('g',np.array([[(x,.065*math.cos(t),.065*math.sin(t)+.065) for t in a] for x in(-.6,.6)]),closed=False);h,l=g(A),g(a)
    for o in(h,l):
        bm=bmesh.new();bm.from_mesh(o.data);bm.normal_update()
        for f_ in bm.faces:
            c_=f_.calc_center_median()
            if f_.normal.dot(Vector((0,c_.y,c_.z-.065)))<0:f_.normal_flip()
        bm.to_mesh(o.data);bm.free()
    S.add(l,h,cop)
    S.start('Lamp');gw=Mt('gw');k=gw.sub(gw.z,-.02);gwm=gw.done(gw.mix(gw.mp(gw.z,-.11,.06),(.95,.62,.22),(.80,.42,.10)),None,rough=.3);cy=-.30;bz,tz=-.14,.06;rb_,rt=.062,.095
    sq=lambda r,z:[(-r,cy-r,z),(r,cy-r,z),(r,cy+r,z),(-r,cy+r,z)]
    body=fixn(hexa('bd',sq(rb_,bz)+sq(rt,tz)));roof=fixn(mk('rf',sq(.115,tz)+[(0,cy,tz+.105)],[(3,2,1,0),(0,1,4),(1,2,4),(2,3,4),(3,0,4)],smooth=False));h=dup(body);hi(h,gwm);hi(dup(roof),ir);b=[]
    for sx in(-1,1):
        for sy in(-1,1):p,q=Vector((sx*rb_,cy+sy*rb_,bz)),Vector((sx*rt,cy+sy*rt,tz));hi(mk('e',*sweep([p,q],.008,6)[:2]),ir)
    for r,z in((rb_,bz+.004),(rt,tz-.002)):
        for k_ in range(4):p=sq(r,z);hi(mk('e',*sweep([Vector(p[k_]),Vector(p[(k_+1)%4])],.009,6)[:2]),ir)
    lo(body);lo(roof);arm=boxh(-.010,.010,cy-.01,0,.185,.205);hi(dup(arm),ir);lo(noback(arm));o=boxh(-.03,.03,-.015,0,.05,.24);hi(dup(o),ir);lo(noback(o));o=boxh(-.007,.007,cy-.007,cy+.007,.160,.19);hi(dup(o),ir);lo(noback(o,(Vector((0,0,1)),Vector((0,0,-1)))))
    o=mk('sc',*sweep([Vector((0,-.015,.07)),Vector((0,-.10,.10)),Vector((0,-.17,.185))],.008,4)[:2]);hi(dup(o),ir);lo(o)
    # ---- cellar door in the house's foot
    S.start('Cellar');S.off['Cellar'].z=1.;w,sp,y=.50,1.02,.06;ch=.20;R=(w*w+ch*ch)/(2*ch);cz=sp+ch-R;aa=math.asin(w/R);tp=lambda x:cz+math.sqrt(R*R-x*x);n=6
    for i in range(n):
        x0=-w+2*w*i/n+.003;x1=x0+2*w/n-.006;P=[(x1,0),(x0,0)]+[(x,tp(x)-.002) for x in np.linspace(x0,x1,3)];N=len(P);yy=y+rng.uniform(-.004,.004);o=mk('p',[(x,yy,z) for x,z in P]+[(x,y+.05,z) for x,z in P],[tuple(range(N)),tuple(range(N,2*N))[::-1]]+[(q,q+N,(q+1)%N+N,(q+1)%N) for q in range(N)],smooth=False);fixn(o);L=[(o.data.vertices[v].co.z+i*3,o.data.vertices[v].co.x+i*7,.0) for f in o.data.polygons for v in f.vertices];setattr_(o,'loc',np.array(L,np.float32));setattr_(o,'pid',np.full(len(L),rng.random()));hi(o,ow)
    b=[]
    for z in(.22,.92):
        for s in(-1,1):bx(b,(s*.25,y-.005,z),(.40,.045,.010),j=(0,0,0))
    bx(b,(0,y-.010,.55),(1.05,.05,.022),(Z,X,Y),(0,0,0));hi(planks('i',b[:4],rng),ir);hi(planks('c',b[4:],rng),ow);hi(mk('r',*sweep([Vector((.10+.04*math.cos(a),y-.014,.58+.04*math.sin(a))) for a in np.arange(20)*2*np.pi/20],.007,8,True)[:2]),ir)
    P=[(-w,0),(w,0)]+[(x,tp(x)) for x in np.linspace(w,-w,7)];o=mk('l',[(x,y,z) for x,z in P],[tuple(range(len(P)))],smooth=False);bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=bm.faces);bm.to_mesh(o.data);bm.free();lo(fixn(o,Vector((0,-1,0))))
    for s in(-1,1):
        z=0
        for i,h in enumerate((.36,.32,.34)):w2=.25 if (i+(s>0))%2 else .18;a,b_=sorted((s*(w-.005),s*(w+w2)));blk(st,((0,0,-1),) if 0 else (),.7,x0=a,x1=b_,y0=-.10,y1=.14,z0=z+.003,z1=z+h-.003);z+=h
    nb=15
    for i in range(nb):
        a0=-aa*1.12+2*aa*1.12*i/nb;a1=a0+2*aa*1.12/nb-.008;q=[(r*math.sin(a),cz+r*math.cos(a)) for a,r in((a0,R),(a1,R),(a1,R+.19),(a0,R+.19))];hi(stonehi(fixn(hexa('b',[(x,.14,z) for x,z in q]+[(x,-.085+rng.uniform(-.008,.008),z) for x,z in q])),.35),bk)
    m_=5
    for i in range(m_):
        a0=-aa*1.12+2*aa*1.12*i/m_;a1=a0+2*aa*1.12/m_;q=[(r*math.sin(a),cz+r*math.cos(a)) for a,r in((a0,R),(a1,R),(a1,R+.19),(a0,R+.19))];o=fixn(hexa('b',[(x,.14,z) for x,z in q]+[(x,-.085,z) for x,z in q]));dl=[Vector((0,1,0))]
        if i:dl.append(Vector((-math.cos(a0),0,math.sin(a0))))
        if i<m_-1:dl.append(Vector((math.cos(a1),0,-math.sin(a1))))
        lo(noback(o,tuple(dl)))
    blk(st,((0,0,-1),),x0=-.76,x1=.76,y0=-.20,y1=.10,z0=-.10,z1=.0)
    S.start('Step');blk(st,((0,0,-1),),x0=-.65,x1=.65,y0=-.33,y1=.0,z0=0,z1=.16)
    # ---- pots
    tc=clay('tc',(.34,.125,.05),(.58,.28,.14),.85);tc2=clay('t2',(.46,.24,.13),(.68,.44,.28),.85)
    s=Mt('gz');k=s.n(8,4);zz=s.sub(s.z,.0);bl=s.mix(s.mp(k,.3,.7),(.030,.095,.25),(.07,.19,.40));band=s.mul(s.mp(s.z,.085,.088),s.mp(s.z,.112,.109));pat=s.mp(s.f('PINGPONG',s.mul(s.f('ARCTAN2',s.y,s.x),0) if 0 else s.mul(s.add(s.x,s.y),14.),.5),.2,.26);gz=s.done(s.ao(s.mix(band,bl,(.75,.68,.50)),.05,.3),None,rough=.28)
    soil=Mt('soil');soil=soil.done(soil.ao(soil.mix(soil.mp(soil.n(60,4),.3,.7),(.035,.020,.012),(.13,.08,.045)),.05,.3),soil.n(50,4),.01,.95)
    def potm(n,hi_,lo_,seg,m,zs,rs,hs=48):
        S.start(n);h=lathe('h',smooth(dens(hi_,80),2),hs);l=lathe('l',lo_,seg);S.add(l,h,m);g=lathe('g',[(rs*1.06,zs-.003),(rs*.5,zs+.008),(.002,zs+.012)],32,cap=True);hi(g,soil);a=[2*math.pi*k/seg for k in range(seg)];lo(mk('s',[(rs*math.cos(q),rs*math.sin(q),zs) for q in a],[tuple(range(seg))],smooth=False))
    potm('Pot',[(.105,0),(.112,.01),(.148,.235),(.168,.238),(.172,.30),(.160,.302),(.152,.27)],[(.108,0),(.149,.236),(.171,.240),(.172,.300),(.153,.272)],8,tc,.275,.153)
    potm('Urn',[(.12,0),(.14,.02),(.24,.20),(.262,.33),(.235,.45),(.20,.52),(.245,.545),(.25,.585),(.225,.588),(.19,.545)],[(.13,0),(.24,.20),(.262,.33),(.20,.52),(.250,.560),(.19,.552)],9,tc2,.555,.19,60)
    potm('Bowl',[(.07,0),(.085,.008),(.130,.07),(.150,.13),(.140,.132),(.125,.11)],[(.078,0),(.130,.07),(.150,.13),(.126,.112)],8,gz,.115,.126)
    P=S.bake('HouseParts2','HouseParts2',2048,extr=.022,margin=.0022,spp=4,q=91,ang=50,ground=False)
    print('PARTS',{k:tris(v) for k,v in P.items()})
    bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('hk/house2.blend'))
if __name__=='__main__':main()
