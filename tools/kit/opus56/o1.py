from kit2 import *
which=sys.argv[1:] if __name__!='__main__' else []
OUT='out3/';os.makedirs(OUT,exist_ok=True)
X,Y,Z=(1,0,0),(0,1,0),(0,0,1);J=(0,.0018,.003)
def bx(b,c,s,ax=(X,Y,Z),j=J):b.append((c,s,ax,*j))
def text(t,size,font,loc,ext=.003,sp=1.,al='CENTER'):
    c=bpy.data.curves.new('t','FONT');c.body=t;c.size=size;c.font=bpy.data.fonts.load(os.path.abspath(font));c.align_x=al;c.extrude=ext;c.space_character=sp;c.resolution_u=5
    o=bpy.data.objects.new('t',c);coll().link(o);act(o);bpy.ops.object.convert(target='MESH');o=bpy.context.object;o.data.transform(Matrix.Translation(loc)@Matrix.Rotation(math.pi/2,4,'X'));return o
def oldwood(n='tw',**k):
    def ex(s,c,h,d):
        low=s.mp(s.add(s.z,s.mul(s.sub(d['blot'],.5),.2)),.10,0,0,.5);return s.mix(low,c,(.075,.06,.042)),h
    return wood(n,k.get('dark',(.13,.072,.034)),k.get('light',(.37,.225,.115)),k.get('grey',.5),.10,k.get('bev',True),ex,.0024)
def clay(n='cl',a=(.36,.135,.055),b=(.55,.25,.12),r=.6):
    s=Mt(n);c=s.mix(s.mp(s.n(22,4),.3,.7),a,b);return s.done(s.ao(c,.05,.25),s.n(120,2),.0008,r)
def glass(n,c1,r=.15):
    s=Mt(n);return s.done(s.ao(s.mix(s.mp(s.n(30,2),.3,.7),c1,tuple(v*1.8 for v in c1)),.04,.3),None,rough=r)
class Set:
    """pieces kept apart while they share one bake, then put back"""
    def __init__(s):s.lo=[];s.hi=[];s.k=0;s.off={}
    def start(s,n):s.n=n;s.off[n]=Vector((s.k%5*5.,s.k//5*5.,0));s.k+=1
    def add(s,lo,hi,mat=None):
        if mat is not None:setm(hi,mat)
        for o in(lo,hi):o.data.transform(Matrix.Translation(s.off[s.n]));o.data.update()
        s.lo.append((s.n,lo));s.hi.append(hi)
    def self_(s,o,mat):s.add(o,dup(o),mat)
    def bake(s,name,slot,S,**k):
        rs=[];t=[]
        A=None
        for i,(n,o) in enumerate(s.lo):
            a=o.data.attributes.new('part','INT','FACE');a.data.foreach_set('value',[list(s.off).index(n)]*len(o.data.polygons))
        A=join([o for n,o in s.lo],name);
        bakeout(A,s.hi,name,slot,S=S,**k)
        for h in s.hi:bpy.data.objects.remove(h)
        p=np.zeros(len(A.data.polygons),np.int32);A.data.attributes['part'].data.foreach_get('value',p);A.data.attributes.remove(A.data.attributes['part']);out={}
        for i,n in enumerate(s.off):
            q=split(A,n,set(np.nonzero(p==i)[0].tolist()));q.data.transform(Matrix.Translation(-s.off[n]));q.data.update();out[n]=q
        bpy.data.objects.remove(A);return out
def lath(S,prof,seg,m,at=(0,0,0),rot=(0,0,0),hs=48,k=3,top=True,ang=None):
    h=lathe('h',smooth(dens(prof,70),k),hs,cap=top);l=lathe('l',prof,seg,cap=top)
    for o in(h,l):move(o,(0,0,0),rot);move(o,at)
    S.add(l,h,m)
JUG=[(.045,0),(.075,.03),(.088,.08),(.075,.14),(.045,.18),(.040,.21),(.052,.235)]
CUP=[(.024,0),(.032,.02),(.036,.075),(.030,.074),(.026,.02)]
BOT=[(.036,0),(.038,.01),(.038,.17),(.030,.205),(.0145,.235),(.014,.30),(.017,.302),(.0165,.318)]
def handle(S,m,at,r0,z0,z1,out,rot=0,rad=.009):
    p=[Vector((r0+out*math.sin(t)-(.012 if t in(0,) else 0),0,z0+(z1-z0)*(.5-.5*math.cos(t)))) for t in np.linspace(0,math.pi,8)];h=mk('h',*sweep([p[0].lerp(p[0],0)]+p[1:],rad,10)[:2]);l=mk('l',*sweep(p[::2]+[p[-1]],rad,4)[:2])
    for o in(h,l):move(o,(0,0,0),(0,0,rot));move(o,at)
    S.add(l,h,m)
def furniture():
    reset();rng=random.Random(6);S=Set();ow=oldwood();cl=clay();pale=clay('pc',(.50,.40,.27),(.70,.60,.43),.45);gl=glass('gg',(.012,.030,.012));wine=glass('wi',(.10,.008,.010),.2);ir=iron()
    # table and benches
    S.start('Table');b=[]
    for k in range(5):bx(b,(rng.uniform(-.012,.012),-.32+k*.16,.765),(1.70,.153,.042))
    for s in(-1,1):
        bx(b,(s*.60,0,.725),(.70,.07,.045),(Y,X,Z))
        for t in(-1,1):bx(b,(s*.68,t*.29,.372),(.745,.085,.085),(Z,X,Y))
        bx(b,(s*.68,0,.665),(.50,.12,.03),(Y,Z,X));bx(b,(s*.68,0,.17),(.50,.06,.04),(Y,Z,X))
    bx(b,(0,0,.17),(1.33,.07,.045))
    for t in(-1,1):bx(b,(0,t*.315,.67),(1.27,.11,.026),(X,Z,Y))
    for t in(-1,1):
        y=t*.66
        for q in(-1,1):bx(b,(rng.uniform(-.01,.01),y+q*.078,.44),(1.56,.150,.042))
        for s in(-1,1):bx(b,(s*.58,y,.21),(.42,.24,.045),(Z,Y,X));bx(b,(s*.58,y,.405),(.27,.05,.05),(Y,X,Z))
        bx(b,(0,y,.20),(1.20,.07,.035))
    S.self_(planks('tb',b,rng),ow)
    lath(S,JUG,10,cl,(-.15,.05,.786));handle(S,cl,(-.15,.05,.786),.052,.215,.06,.055,150);lath(S,[(r*.8,z*.8) for r,z in JUG],9,pale,(.22,-.12,.786));handle(S,pale,(.22,-.12,.786),.040,.17,.05,.045,20)
    for x,y,m in((-.52,-.18,cl),(.05,.20,pale),(.55,.12,cl),(.48,-.2,pale)):lath(S,CUP,7,m,(x,y,.786),top=False)
    lath(S,[(.10,0),(.115,.012),(.108,.013),(.09,.008),(.002,.008)],12,pale,(-.42,.13,.786));cr=Mt('cru');f=cr.n(90,4,.7);cm=cr.done(cr.ao(cr.mix(cr.mp(f,.3,.7),(.33,.13,.035),(.66,.38,.15)),.04,.3),f,.003,.75);lath(S,[(.05,0),(.072,.02),(.066,.05),(.035,.068),(.002,.072)],9,cm,(-.42,.13,.795))
    # stool, table top and bottle for the barrel table
    S.start('BarrelTop');b=[]
    n=5;R=.385;w=2*R/n
    for i in range(n):
        y0=-R+w*i+.002;y1=y0+w-.004;P=[]
        for z in(.905,.945):
            for y in(y0,y1):P.append((y,z))
        def wd(y):return math.sqrt(max(1e-4,R*R-y*y))
        vs=[];ys=np.linspace(y0,y1,4)
        ring=[(-wd(y),y) for y in ys]+[(wd(y),y) for y in ys[::-1]];ring=ring[::-1] if 0 else ring
        a=sum(ring[k][0]*ring[(k+1)%8][1]-ring[(k+1)%8][0]*ring[k][1] for k in range(8));ring=ring if a>0 else ring[::-1]
        vs=[(x,y,.905) for x,y in ring]+[(x,y,.945) for x,y in ring];fs=[tuple(range(8,16)),tuple(range(8))[::-1]]+[(k,(k+1)%8,8+(k+1)%8,8+k) for k in range(8)]
        o=mk('t',vs,fs,smooth=False);setattr_(o,'loc',np.array([(vs[q][0]+i*3,vs[q][1]+i*1.7,vs[q][2]+i*2.2) for f in fs for q in f],np.float32));setattr_(o,'pid',np.full(sum(map(len,fs)),rng.random()));S.self_(o,ow)
    lath(S,BOT,9,gl,(-.10,.08,.945));lath(S,CUP,7,cl,(.13,.06,.945),top=False);lath(S,CUP,7,cl,(.05,-.16,.945),top=False)
    for sx in(-1,1):
        at=Vector((sx*.66,.02*sx,0));b=[]
        def rd(name,prof,seg):
            o=lathe(name,prof,seg,cap=True,loc=lambda i,j,di,dj:np.stack([np.cos((j+dj)*2*np.pi/seg)*.16+sx*4,np.sin((j+dj)*2*np.pi/seg)*.16,(i+di)*.03],1).astype(np.float32),pid=lambda i,j:np.full(len(i),.3));move(o,at);return o
        S.self_(rd('seat',[(.150,.585),(.165,.595),(.165,.618),(.155,.628)],14),ow)
        legs=[(at+Vector((math.cos(a)*.085,math.sin(a)*.085,.60)),at+Vector((math.cos(a)*.155,math.sin(a)*.155,0))) for a in(.5,2.07,3.64,5.21)]
        for p,q in legs:d=(p-q);bx(b,tuple((p+q)/2),(d.length,.034,.034),(tuple(d.normalized()),tuple(d.normalized().cross(Vector((0,1,.01))).normalized()),tuple(d.normalized().cross(d.normalized().cross(Vector((0,1,.01)))).normalized())),(0,.0015,.001))
        for i in range(4):
            p=legs[i][0].lerp(legs[i][1],.62);q=legs[(i+1)%4][0].lerp(legs[(i+1)%4][1],.62);d=(q-p).normalized();bx(b,tuple((p+q)/2),((q-p).length,.022,.022),(tuple(d),Z,tuple(d.cross(Vector(Z)))),(0,.001,.001))
        S.self_(planks('st',b,rng),ow)
    # chalkboard
    S.start('Chalkboard');b=[];tl=math.radians(11)
    U=Vector((0,math.sin(tl),math.cos(tl)));N_=Vector((0,-math.cos(tl),math.sin(tl)));c0=Vector((0,-.20,0))
    for s in(-1,1):bx(b,tuple(c0+U*.50+Vector((s*.275,0,0))),(1.0,.048,.028),(tuple(U),X,tuple(N_)))
    bx(b,tuple(c0+U*.965),(.60,.05,.028),(X,tuple(U),tuple(N_)));bx(b,tuple(c0+U*.215),(.52,.05,.026),(X,tuple(U),tuple(N_)))
    U2=Vector((0,-math.sin(tl),math.cos(tl)));c1=Vector((0,.20,0))
    for s in(-1,1):bx(b,tuple(c1+U2*.48+Vector((s*.255,0,0))),(.97,.04,.024),(tuple(U2),X,Y))
    bx(b,tuple(c1+U2*.25),(.48,.045,.02),(X,tuple(U2),Y));S.self_(planks('cb',b,rng),oldwood('cbw',dark=(.10,.045,.02),light=(.30,.155,.07),grey=.2))
    M4=Matrix((( 1,0,0,c0.x),(0,N_.y*-1,U.y,c0.y),(0,-N_.z,U.z,c0.z),(0,0,0,1)))
    def panel(o):o.data.transform(M4);o.data.update();return o
    q=[(-.262,.004,.235),(.262,.004,.235),(.262,.004,.945),(-.262,.004,.945)];p1=panel(mk('p',q,[(0,1,2,3)],smooth=False));s=Mt('ch');cf=s.n(7,5,.7,(1,1,2.5));cbm=s.done(s.ao(s.mix(s.mp(cf,.35,.75),(.020,.024,.024),(.075,.082,.080)),.04,.4),None,rough=.8);S.self_(p1,cbm)
    back=panel(mk('p',[(x,y+.016,z) for x,y,z in q][::-1],[(0,1,2,3)],smooth=False));S.self_(back,ow)
    s=Mt('chk');k=s.n(160,3,.7);cw=s.done(s.mix(s.mp(k,.40,.56),(.16,.17,.165),(.86,.85,.80)),None,rough=.9)
    for t,z,sz,f in(('OSTERIA',.850,.112,'sign.ttf'),('Pesce del giorno',.755,.082,'caveat.ttf'),('Acciughe al limone',.665,.070,'caveat.ttf'),('Trofie al pesto',.590,.070,'caveat.ttf'),('Mesciua',.515,.070,'caveat.ttf'),('Focaccia calda',.440,.070,'caveat.ttf'),('Vino della casa',.345,.080,'caveat.ttf')):
        o=panel(text(t,sz,f,(0,.002,z),.0015));setm(o,cw);o.data.transform(Matrix.Translation(S.off[S.n]));S.hi.append(o)
    for x0,x1,z in((-.20,.20,.826),(-.14,.14,.415)):o=panel(mk('ln',*sweep([(x0,.002,z),(0,.002,z+.003),(x1,.002,z)],.0022,4)[:2]));setm(o,cw);o.data.transform(Matrix.Translation(S.off[S.n]));S.hi.append(o)
    # wicker wine jars and a basket
    S.start('Demijohns');sys.path.insert(0,'.')
    import importlib.util
    cm=A2.cane();
    def dj(at,k,rot):
        p=[(.150,0),(.185,.05),(.200,.14),(.185,.24),(.135,.33),(.075,.375)];p=[(r*k,z*k) for r,z in p];h=A2.wicker(p,19,30);l=lathe('l',[(r-.002,z) for r,z in dens(p,6)],14)
        for o in(h,l):move(o,at)
        S.add(l,h,cm);lath(S,[(.074*k,.365*k),(.050*k,.40*k),(.036*k,.44*k),(.036*k,.50*k),(.044*k,.505*k),(.044*k,.52*k),(.03*k,.522*k)],9,gl,at)
        lath(S,[(.026*k,.515*k),(.029*k,.56*k),(.026*k,.565*k)],7,CK,at)
        for s_ in(0,180):
            pp=[Vector((.100*k+.075*k*math.sin(t),0,(.33+.11*(.5-.5*math.cos(t))-.03)*k)) for t in np.linspace(0,math.pi,60)];h=A2.twist('hd',pp,.013*k,3,.05,around=14);l=mk('l',*sweep(pp[::12]+[pp[-1]],.012*k,4)[:2])
            for o in(h,l):move(o,(0,0,0),(0,0,rot+s_));move(o,at)
            S.add(l,h,cm)
    CK=wood('ck',(.33,.20,.11),(.58,.40,.24),.1,.03,False)
    s=Mt('ck2');CK=s.done(s.mix(s.mp(s.n(60,4),.35,.68),(.33,.19,.09),(.60,.41,.23)),None)
    dj((-.20,.06,0),1.05,20);dj((.17,-.12,0),.86,75)
    lo_,hi_=A2.basket([(.105,0),(.125,.06),(.140,.15),(.146,.21)],13,26,None,.012,13,floor=.03)
    fl=lathe('fl',[(.115,.034),(.002,.034)],10);fh=dup(fl);setm(fh,cm);setattr_(fh,'loc',np.zeros((len(fh.data.loops),3))+.2)
    for l,h in zip(lo_,hi_):move(l,(-.14,-.36,0));move(h,(-.14,-.36,0));S.add(l,h)
    for o in(fl,fh):move(o,(-.14,-.36,0))
    S.add(fl,fh)
    # crate of bottles
    S.start('Crate');b=[];bx(b,(0,0,.010),(.52,.35,.018))
    for s in(-1,1):
        for z in(.065,.165):bx(b,(0,s*.178,z),(.54,.085,.015),(X,Z,Y));bx(b,(s*.262,0,z),(.335,.085,.015),(Y,Z,X))
        for t in(-1,1):bx(b,(s*.243,t*.158,.11),(.215,.028,.024),(Z,X,Y))
    S.self_(planks('cr',b,rng),oldwood('crw',dark=(.22,.13,.06),light=(.52,.355,.195)))
    s=Mt('cap');red=s.done(s.ao(s.mix(s.nd('ShaderNodeObjectInfo').outputs['Random'],(.22,.015,.012),(.35,.05,.03)),.03,.3),None,rough=.4)
    for i in range(4):
        for j_ in range(3):
            at=(-.172+i*.115+rng.uniform(-.006,.006),-.105+j_*.105+rng.uniform(-.006,.006),.02);h=lathe('h',smooth(dens(BOT,60),2),28,cap=True);l=lathe('l',[BOT[1],BOT[2],BOT[4],BOT[5]],6)
            for o in(h,l):move(o,at)
            S.add(l,h,gl);lath(S,[(.0155,.268),(.0165,.30),(.017,.321),(.012,.324)],6,red,at,hs=24)
    # lamp on its bracket
    S.start('Lamp');P=[Vector(p) for p in((0,-.005,2.52),(0,-.10,2.585),(0,-.22,2.60),(0,-.31,2.575),(0,-.325,2.545))];h=mk('h',*sweep(P,.010,10)[:2]);l=mk('l',*sweep(P,.010,4)[:2]);S.add(l,h,ir)
    P=[Vector((0,-.008-.13*math.sin(t),2.36+.18*(t/2.6)-.02*math.sin(t*2))) for t in np.linspace(0,2.6,9)];h=mk('h',*sweep(P,.007,8)[:2]);l=mk('l',*sweep(P[::2],.007,4)[:2]);S.add(l,h,ir)
    b=[];bx(b,(0,-.006,2.45),(.24,.05,.012),(Z,X,Y),(0,0,0));c=Vector((0,-.325,0))
    for sx in(-1,1):
        for sy in(-1,1):
            p=c+Vector((sx*.050,sy*.050,2.285));q=c+Vector((sx*.072,sy*.072,2.455));d=(q-p).normalized();bx(b,tuple((p+q)/2),((q-p).length,.011,.011),(tuple(d),X,Y),(0,0,0))
    bx(b,tuple(c+Vector((0,0,2.278))),(.125,.125,.014),j=(0,0,0));bx(b,tuple(c+Vector((0,0,2.460))),(.175,.175,.014),j=(0,0,0));o=planks('lb',b,rng);S.self_(o,ir)
    def pyr(n):
        vs=[(c.x+x*.088,c.y+y*.088,2.466) for x,y in((-1,-1),(1,-1),(1,1),(-1,1))]+[(c.x+x*.022,c.y+y*.022,2.535) for x,y in((-1,-1),(1,-1),(1,1),(-1,1))];return mk(n,vs,[(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)],smooth=False)
    S.self_(pyr('py'),ir)
    # half the woodshed's parts: posts, beams, block; logs and tiles come as shared pieces
    S.start('Shed');b=[]
    for sx in(-1,1):
        for y,h_ in((-.50,1.62),(.46,1.98)):bx(b,(sx*.86,y,h_/2),(h_,.095,.095),(Z,X,Y))
        d=Vector((0,.96,.36)).normalized();bx(b,(sx*.86,-.02,1.80),(1.42,.09,.07),(tuple(d),Z,X))
        k=Vector((-sx*.7,0,.7)).normalized();bx(b,(sx*.70,-.50,1.42),(.42,.06,.05),(tuple(k),Y,tuple(k.cross(Vector(Y)))))
    bx(b,(0,-.50,1.60),(1.98,.09,.085),(X,Z,Y));bx(b,(0,.46,1.96),(1.98,.09,.085),(X,Z,Y))
    for i in range(3):bx(b,((i-1)*.6,-.02,1.86),(1.36,.06,.05),(tuple(Vector((0,.96,.36)).normalized()),X,Z))
    for i in range(6):bx(b,(rng.uniform(-.01,.01),.515,.18+i*.29),(1.80,.265,.022),(X,Z,Y))
    for y in(-.34,.32):bx(b,(0,y,.045),(1.62,.09,.08))
    S.self_(planks('sh',b,rng),ow)
    for i,(R,L) in enumerate(((.062,.80),(.050,.80),(.070,.80))):
        S.start('Log%d'%i);sg=7;ph=i
        def rf(r,z,a):return r*(1+.10*np.sin(a*2+ph)+.05*np.sin(a*3+ph*2)),z
        def rh(r,z,a):return r*(1+.10*np.sin(a*2+ph)+.05*np.sin(a*3+ph*2)+.03*np.abs(np.sin(a*9+z*3))),z
        h=lathe('h',[(R,z) for z in np.linspace(0,L,40)],90,rh,cap=True);l=lathe('l',[(R,0),(R,L)],sg,rf,cap=True)
        for o in(h,l):move(o,(0,0,0),(90,0,0));move(o,(0,.42,.5))
        s=Mt('bark%d'%i);ny=s.f('ABSOLUTE',s.ny);bk=s.n(1,5,.7,(60,9,60));rr=s.f('SQRT',s.add(s.mul(s.sub(s.x,S.off[S.n].x),s.sub(s.x,S.off[S.n].x)),s.mul(s.sub(s.z,.5),s.sub(s.z,.5))));rg=s.f('FRACT',s.mul(s.add(rr,s.mul(s.n(20,2),.012)),95.))
        c=s.mix(s.mp(bk,.35,.65),(.070,.042,.026),(.27,.18,.115));e=s.mix(s.mp(rg,.3,.9),(.60,.41,.22),(.42,.25,.115));e=s.mix(s.mp(rr,R*.35,0,0,.45),e,(.30,.16,.07));e=s.mix(s.mp(rr,R*.86,R*.95),e,(.13,.075,.04));c=s.mix(s.mp(ny,.6,.8),c,e);S.add(l,h,s.done(c,s.mul(bk,1.),.006,.9))
    s=Mt('tile');b_=s.n(9,4);c=s.mix(s.mp(b_,.3,.7),(.33,.115,.055),(.58,.27,.145));c=s.mix(s.mp(s.n(38,4,.7),.58,.7,0,.55),c,(.46,.40,.28));c=s.mix(s.mp(s.n(18,4,.7),.60,.7,0,.6),c,(.12,.075,.05));tm=s.done(s.ao(c,.05,.35),s.n(70,3),.003,.9)
    for i in range(2):
        S.start('Tile%d'%i)
        def til(n,m,th):
            P=[]
            for q in range(m+1):
                y=-.21+.42*q/m;R=.088-.016*q/m;P.append([(R*math.cos(a),y,.5+R*.72*math.sin(a)) for a in np.linspace(math.pi*1.0,0,n+1)])
            f=grid('t',np.array(P),closed=False,flip=True);R=.088;a=np.linspace(math.pi,0,n+1);lip=grid('u',np.array([[((R-.016)*math.cos(q),-.21,.5+(R-.016)*.72*math.sin(q)) for q in a],[(R*math.cos(q),-.21,.5+R*.72*math.sin(q)) for q in a]]),closed=False);return join([f,lip],'t')
        l=til(4,1,0);h=til(24,16,0)
        for o in(l,h):
            bm=bmesh.new();bm.from_mesh(o.data);bm.normal_update();up=sum(f.normal.z*f.calc_area() for f in bm.faces);bm.free()
            if up<0:o.data.flip_normals()
        S.add(l,h,tm)
    P=S.bake('OstFurn','OsteriaWood',2048,extr=.009,margin=.0022,spp=3,q=88,ang=50)
    bl=[o for o in bpy.data.objects]
    # the barrel goes in as the game's own barrel, sharing its pictures
    bpy.ops.import_scene.gltf(filepath='out2/barrel.glb');br=[o for o in bpy.context.selected_objects if o.type=='MESH'][0];act(br);bpy.ops.object.transform_apply();br.data.materials[0].name='BarrelOak'
    def B(m,k=1.):o=dup(br);o.data.transform(m@Matrix.Scale(k,4));o.data.update();return o
    bt=join([P.pop('BarrelTop'),B(Matrix.Translation((0,0,.004))@Matrix.Rotation(.8,4,'Z'))],'BarrelTable')
    lay=Matrix.Rotation(math.radians(90),4,'X')
    def lying(x,z,y,r,k):return Matrix.Translation((x,y,z))@Matrix.Rotation(r,4,'Y')@Matrix.Rotation(math.radians(90),4,'X')
    k=.80;R=.30*k;bar=[B(lying(-.44,R+.055,.52,.3,k),k),B(lying(.10,R+.055,.52,1.9,k),k),B(lying(-.17,R*2.68+.055,.50,4.,k),k),B(Matrix.Translation((.86,.16,0))@Matrix.Rotation(2.,4,'Z'),.95)]
    cr=planks('cr',[((x,y,.045),(1.1,.09,.09),(X,Y,Z),0,.002,.002) for x,y in((-.17,.0),(-.17,.34))],rng)
    return P,bt,bar,br
import types
src=open('a2.py').read().split("G=globals()")[0].replace("which=sys.argv[1:]","");A2=types.ModuleType('A2');exec(src,A2.__dict__)
if __name__=='__main__':
    P,bt,bar,br=furniture()
    bpy.data.objects.remove(br)
    print('PARTS',{k:tris(v) for k,v in P.items()},tris(bt),sum(map(tris,bar)))
    bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('furn.blend'))
    i=0
    for o in bpy.data.objects:o.location=(0,0,0)
    x=0
    for n in('Table','Chalkboard','Demijohns','Crate','Shed'):P[n].location=(x,0,0);x+=1.6 if n in('Table',) else 1.0
    bt.location=(-1.9,0,0)
    for b in bar:b.location=(-3.6,0,0)
    for i in range(3):P['Log%d'%i].location=(1+i*.3,-1.4,-.4)
    for i in range(2):P['Tile%d'%i].location=(2+i*.3,-1.4,-.4)
    P['Lamp'].location=(-1.0,-1.,-2.2);P['Shed'].location=(5.1,.6,0)
    stage();cam((.8,-7.6,4.0),(.8,0,.45),44);render('f1.png',1600,800,24);cam((-.6,-2.6,1.6),(.9,0,.35),40);render('f2.png',1600,900,24)
