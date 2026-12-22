import sys,os,json;sys.path.insert(0,'/home/claude/w');os.chdir('/home/claude/w')
from o2 import *
GREEN=(.045,.19,.10);GLZ=.20
rng=random.Random(21)
def paint(n,base=(.12,.062,.028),light=(.32,.185,.09),wear=(.56,.92)):
    """neutral light paint worn through to brown wood; the game colours the paint only"""
    def ex(s,c,h,d):
        w=s.add(s.mp(d['blot'],.35,.7,0,.5),s.mp(d['gr'],.35,.75,0,.62),s.mul(d['e'],.40));pm=s.mp(w,*wear,.99,.02);p=s.mix(s.mp(d['blot'],.3,.7),(.50,.50,.50),(.78,.78,.78));p=s.mix(s.mp(d['gr'],.55,.72,0,.35),p,(.36,.36,.36));return s.mix(pm,c,p),h
    return wood(n,base,light,.10,.11,True,ex,.0016)
def rec(xs,zs,holes,y0,dy,sidey=None,back=False):
    """a flat front (facing -y) cut into cells; cells in `holes` lie dy deeper, with sides"""
    vs=[];fs=[]
    def q(*p):
        b=len(vs);vs.extend(p);fs.append((b,b+1,b+2,b+3))
    for i,(a,b) in enumerate(zip(xs,xs[1:])):
        for j,(c,d) in enumerate(zip(zs,zs[1:])):
            y=y0+(dy if (i,j) in holes else 0);q((a,y,c),(b,y,c),(b,y,d),(a,y,d))
            if (i,j) in holes:q((a,y0,c),(a,y,c),(a,y,d),(a,y0,d));q((b,y,c),(b,y0,c),(b,y0,d),(b,y,d));q((a,y0,c),(b,y0,c),(b,y,c),(a,y,c));q((a,y,d),(b,y,d),(b,y0,d),(a,y0,d))
    if sidey is not None:
        a,b,c,d=xs[0],xs[-1],zs[0],zs[-1];q((a,sidey,c),(a,y0,c),(a,y0,d),(a,sidey,d));q((b,y0,c),(b,sidey,c),(b,sidey,d),(b,y0,d));q((a,sidey,c),(b,sidey,c),(b,y0,c),(a,y0,c));q((a,y0,d),(b,y0,d),(b,sidey,d),(a,sidey,d))
        if back:q((b,sidey,c),(a,sidey,c),(a,sidey,d),(b,sidey,d))
    return mk('rec',vs,fs,smooth=False)
def noback(o,want=(Vector((0,1,0)),)):
    bm=bmesh.new();bm.from_mesh(o.data);bm.normal_update();bmesh.ops.delete(bm,geom=[f for f in bm.faces if any(f.normal.dot(w)>.95 for w in want)],context='FACES');bm.to_mesh(o.data);bm.free();return o
def boxh(x0,x1,y0,y1,z0,z1):return fixn(hexa('b',[(x0,y0,z0),(x1,y0,z0),(x1,y1,z0),(x0,y1,z0),(x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1)]))
def main():
    reset();S=Set();ir=Mt('ir2');ir=ir.done(ir.ao(ir.mix(ir.mp(ir.n(38,5,.7),.58,.78,0,.7),(.036,.036,.040),(.12,.050,.022)),.05,.3),ir.n(90,3),.0018,.5);pt=paint('pt');dpt=paint('dp',wear=(.70,1.05));st=stone('ds',.02,.25,.35,.08,lambda s,c,h,d:(s.mix(.45,c,(.60,.53,.42)),h,.9),.0035)
    pale=Mt('pale');b=pale.n(3,4);f=pale.n(40,5,.7);c=pale.mix(pale.mp(b,.3,.7),(.46,.41,.32),(.66,.60,.49));c=pale.mix(pale.mp(f,.5,.72,0,.45),c,(.30,.26,.20));c=pale.mix(pale.mul(pale.mp(pale.nz,-.2,-.8),.5),c,(.20,.17,.13));pale=pale.done(pale.ao(c,.06,.25),f,.0022,.88)
    def hi(o,m):setm(o,m);o.data.transform(Matrix.Translation(S.off[S.n]));S.hi.append(o)
    def lo(o):o.data.transform(Matrix.Translation(S.off[S.n]));S.lo.append((S.n,o))
    def blk(m,ends=(),**k):
        o=boxh(**k);h=stonehi(o,.6);noback(o,(Vector((0,1,0)),)+tuple(Vector(e) for e in ends));hi(h,m);lo(o)
    def shutter(n,W,H):
        S.start(n);T=.040;fr=.058;mid=H*.42;b=[]
        for x in(fr/2,W-fr/2):bx(b,(x,-T/2,H/2),(H,fr,T),(Z,X,Y),(0,.0005,.0005))
        zs=[.0,.080,mid-.038,mid+.038,H-.065,H]
        for a,c in((0,1),(2,3),(4,5)):bx(b,(W/2,-T/2,(zs[a]+zs[c])/2),(W-2*fr,zs[c]-zs[a],T-.003),(X,Z,Y),(0,.0005,.0005))
        a=math.radians(40);u=Vector((0,-math.sin(a),-math.cos(a)))
        for z0,z1 in((zs[1],zs[2]),(zs[3],zs[4])):
            k=round((z1-z0)/.043)
            for i in range(k):bx(b,(W/2,-T/2+.002,z0+(z1-z0)*(i+.5)/k),(W-2*fr+.004,.048,.008),(X,tuple(u),tuple(Vector(X).cross(u))),(0,.0004,.0006))
        hi(planks('sh',b,rng),pt);lo(rec([0,fr,W-fr,W],zs,{(1,1),(1,3)},-T,.014,0,True));b=[]
        for z in(.22,H-.22):
            bx(b,(.11,-T-.002,z),(.20,.030,.006),j=(0,0,0))
            for x in(.05,.12,.19):bx(b,(x,-T-.006,z),(.013,.006,.013),j=(0,0,0))
        hi(planks('hg',b,rng),ir)
    shutter('Leaf',.565,1.60);shutter('LeafTall',.585,2.30)
    # the casement: x -.5...5, front at y = GLZ-.05
    cream=lambda n:wood(n,(.20,.115,.055),(.50,.335,.19),.5,.05,True,lambda s,c,h,d:(s.mix(s.mp(s.add(s.mp(d['blot'],.4,.75,0,.55),s.mul(d['e'],.6)),.45,.95,.97,.15),c,(.66,.60,.48)),h),.0012);cr=cream('cr')
    def glassm(n,z0,z1):s=Mt(n);k=s.n(1.6,3);q=s.add(k,s.mul(s.sub(s.z,(z0+z1)/2),.22));return s.done(s.mix(s.mp(q,.35,.72),(.010,.016,.022),(.080,.115,.140)),None,rough=.10)
    cu=Mt('cu');fo=cu.n(1,2,.5,(30,1,1.1));cu=cu.done(cu.ao(cu.mix(cu.mp(fo,.3,.7),(.26,.235,.19),(.60,.56,.48)),.06,.3),fo,.03,.9)
    def casement(n,W,z0,z1,bars,pan=0,curtain=True):
        S.start(n);y=GLZ-.05;b=[];w=W/2;zb=z0+.085+pan
        for s in(-1,1):
            bx(b,(s*(w-.022),y+.025,(z0+z1)/2),(z1-z0,.044,.05),(Z,X,Y),(0,.0004,0));bx(b,(s*(w-.068),y+.022,(z0+z1)/2),(z1-z0-.09,.046,.04),(Z,X,Y),(0,.0004,0));bx(b,(s*.028,y+.018,(z0+z1)/2),(z1-z0-.09,.040,.045),(Z,X,Y),(0,.0004,0))
            for q in range(1,bars):bx(b,(s*(w/2-.02),y+.036,zb+(z1-.085-zb)*q/bars),(w-.13,.022,.024),(X,Z,Y),(0,0,0))
            if pan:bx(b,(s*(w/2-.02),y+.030,z0+.045+pan/2),(w-.14,pan+.02,.02),(X,Z,Y),(0,0,0));bx(b,(s*(w/2-.02),y+.022,z0+.045+pan/2+.02),(w-.24,pan-.13,.018),(X,Z,Y),(0,0,0));bx(b,(s*(w/2-.02),y+.02,zb-.01),(w-.13,.07,.036),(X,Z,Y),(0,0,0))
        bx(b,(0,y+.006,(z0+z1)/2),(z1-z0-.09,.040,.03),(Z,X,Y),(0,.0004,0))
        for z in(z0+.022,z1-.022):bx(b,(0,y+.024,z),(W-.09,.044,.048),(X,Z,Y),(0,.0004,0))
        for z in(z0+.066,z1-.066):bx(b,(0,y+.022,z),(W-.14,.042,.04),(X,Z,Y),(0,.0004,0))
        hi(planks('w',b,rng),cr);hi(mk('g',[(-w,y+.050,z0),(w,y+.050,z0),(w,y+.050,z1),(-w,y+.050,z1)],[(0,1,2,3)]),glassm('g'+n,zb,z1))
        if curtain:
            for sd in(-1,1):
                P=[[(sd*(w-.085-u*(.17-.035*t)),y+.0485,zb+(z1-.09-zb)*t) for u in(np.linspace(0,1,8) if sd<0 else np.linspace(1,0,8))] for t in np.linspace(0,1,24)];o=grid('c',np.array(P),closed=False);fixn(o,Vector((0,-1,0)));hi(o,cu)
        b=[];bx(b,(.0,y-.014,(z0+z1)/2),(.10,.014,.012),(Z,X,Y),(0,0,0));hi(planks('hd',b,rng),ir)
        lo(rec([-w,-w+.09,-.048,.048,w-.09,w],[z0,zb,z1-.09,z1],{(1,1),(3,1)},y,.034))
    casement('Win',1.0,0,1.6,3);casement('WinTall',1.05,0,2.30,3,.50)
    # stone round the window (0 = sill) and round the balcony door
    S.start('WinStone')
    blk(pale,x0=-.62,x1=.62,y0=-.085,y1=GLZ-.02,z0=-.075,z1=.006)
    for s in(-1,1):
        z=0
        for h in(.52,.56,.52):a,b_=sorted((s*.495,s*.635));blk(pale,((0,0,1),(0,0,-1),(-s,0,0)),x0=a,x1=b_,y0=-.030,y1=.04,z0=z+.002,z1=z+h-.002);z+=h
    blk(pale,((0,0,1),),x0=-.655,x1=.655,y0=-.038,y1=.04,z0=1.60,z1=1.775);blk(pale,((0,0,-1),),x0=-.70,x1=.70,y0=-.105,y1=0,z0=1.775,z1=1.840)
    # the front door: opening x -.52...52, z 0.. 2.6 (step 0...15)
    S.start('Door');y=.33;w=.52;b=[];z0,z1=.15,2.12
    for s in(-1,1):
        for x in(w-.045,.050):bx(b,(s*x,y+.025,(z0+z1)/2),(z1-z0,.09,.05),(Z,X,Y),(0,.0004,.0005))
        zz=[z0,z0+.17,.86,1.00,1.62,1.72,z1-.10,z1]
        for i in(0,2,4,6):bx(b,(s*w/2-s*.0,y+.026,(zz[i]+zz[i+1])/2),(w-.18,zz[i+1]-zz[i],.048),(X,Z,Y),(0,.0004,.0005))
        for i in(1,3,5):
            h=zz[i+1]-zz[i];c=(zz[i]+zz[i+1])/2;bx(b,(s*w/2,y+.046,c),(h,w-.17,.02) if h>.33 else (w-.17,h,.02),(Z,X,Y) if h>.33 else (X,Z,Y),(0,0,0));bx(b,(s*w/2,y+.034,c),(h-.075,w-.25,.026) if h>.33 else (w-.25,h-.075,.026),(Z,X,Y) if h>.33 else (X,Z,Y),(0,.0004,.0005))
    bx(b,(0,y-.010,(z0+z1)/2),(z1-z0,.048,.03),(Z,X,Y),(0,.0004,.0005));bx(b,(0,y-.004,z1+.045),(1.04,.09,.075),(X,Z,Y),(0,.0004,.0005))
    hi(planks('dr',b,rng),dpt);b=[]
    br=Mt('br');br=br.done(br.ao(br.mix(br.mp(br.n(30,4),.35,.7),(.10,.065,.022),(.36,.24,.075)),.04,.3),None,rough=.42)
    for s in(-1,1):
        rg=[Vector((s*.26+.052*math.cos(a),y-.016,1.30+.052*math.sin(a)-.03)) for a in np.arange(24)*2*np.pi/24];hi(mk('kn',*sweep(rg,.010,8,True)[:2]),br);bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,radius=.028,location=(s*.26,y-.004,1.322));o=bpy.context.object;act(o);bpy.ops.object.shade_smooth();hi(o,br)
    bx(b,(.075,y-.004,1.06),(.15,.045,.012),(Z,X,Y),(0,0,0));hi(planks('kp',b,rng),br);bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,radius=.024,location=(.075,y-.028,1.09));hi(bpy.context.object,br)
    # fanlight: glass and wrought iron
    fz0,fz1=z1+.082,2.6;hi(mk('fg',[(-w,y+.045,fz0),(w,y+.045,fz0),(w,y+.045,fz1),(-w,y+.045,fz1)],[(0,1,2,3)]),glassm('fg',fz0,fz1));c0=Vector((0,y+.018,fz0))
    for k in range(9):
        a=math.pi*k/8;d=Vector((math.cos(a),0,math.sin(a)));t=min((w-.01)/max(abs(d.x),1e-4),(fz1-fz0-.01)/max(d.z,1e-4));hi(mk('fr',*sweep([c0+d*.10,c0+d*t],.0075,8)[:2]),ir)
    for R in(.10,.27):hi(mk('fa',*sweep([c0+Vector((R*math.cos(a),0,R*math.sin(a))) for a in np.linspace(0,math.pi,24)],.0075,8)[:2]),ir)
    b=[];
    for a_ in((0,y+.018,fz1-.012,1.04,0),(-w+.012,y+.018,(fz0+fz1)/2,0,1),(w-.012,y+.018,(fz0+fz1)/2,0,1)):bx(b,a_[:3],(1.04,.022,.022) if not a_[4] else (fz1-fz0,.022,.022),(X,Z,Y) if not a_[4] else (Z,X,Y),(0,0,0))
    hi(planks('ff',b,rng),ir)
    lo(rec([-w,-.024,.024,w],[z0,z1],{(0,0),(2,0)},y-.025,.025));lo(noback(boxh(-w,w,y-.042,y+.04,z1+.008,z1+.082),(Vector((0,1,0)),Vector((1,0,0)),Vector((-1,0,0)))));lo(rec([-w,w],[fz0,fz1],(),y+.020,0))
    S.start('DoorStone')
    blk(st,((0,0,-1),),x0=-.86,x1=.86,y0=-.36,y1=.36,z0=0,z1=.15)
    for s in(-1,1):
        z=.15
        for i,h in enumerate((.44,.36,.46,.38,.42,.39)):
            o=.745 if (i+(s>0))%2 else .665;a,b_=sorted((s*.514,s*o));e=((0,0,1),(0,0,-1));blk(st,() if o>.7 else e,x0=a,x1=b_,y0=-.065+rng.uniform(-.006,.006),y1=.10,z0=z+.003,z1=min(2.6,z+h)-.003);z+=h
    for x0,x1 in((-.745,-.15),(.15,.745)):blk(st,((1 if x0<0 else -1,0,0),),x0=x0+.003,x1=x1-.003,y0=-.065,y1=.10,z0=2.603,z1=2.84)
    o=fixn(hexa('k',[(-.13,-.10,2.575),(.13,-.10,2.575),(.13,.10,2.575),(-.13,.10,2.575),(-.17,-.10,2.90),(.17,-.10,2.90),(.17,.10,2.90),(-.17,.10,2.90)]));hi(stonehi(o,.6),st);lo(noback(o))
    # balcony: slab with a moulded edge, one corbel, one bar, one rail
    S.start('Slab');S.off['Slab'].z=1.5;Pf=[(.0,0),(.0,-.040),(.022,-.055),(.034,-.085),(.060,-.095),(.060,-.125)]
    def slab(Pf):
        vs=[];n=len(Pf);X0,D=1.10,.82
        for d,z in Pf:vs+=[(-X0+d,0,z),(-X0+d,-D+d,z),(X0-d,-D+d,z),(X0-d,0,z)]
        fs=[(i*4+k+4,i*4+k+5,i*4+k+1,i*4+k) for i in range(n-1) for k in range(3)]+[(0,1,2,3)[::1],tuple((n-1)*4+k for k in(3,2,1,0))]
        return fixn(mk('sl',vs,fs,smooth=False))
    L=slab([Pf[0],Pf[1],Pf[4],Pf[5]]);S.add(L,slab(Pf),pale)
    S.start('Corbel');S.off['Corbel'].z=1.5;pr=[(0,0)]+[(-.60+.0*t,0) for t in(0,)]+[(-.60,-.07),(-.545,-.115),(-.45,-.115),(-.36,-.15),(-.27,-.235),(-.16,-.29),(-.10,-.31),(-.085,-.39),(0,-.42)]
    def cor(pr,ww):
        n=len(pr);vs=[(-ww,y,z) for y,z in pr]+[(ww,y,z) for y,z in pr];o=mk('co',vs,[tuple(range(n)),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],smooth=False);bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4]);bm.to_mesh(o.data);bm.free();return fixn(o)
    o=cor(pr,.075);h=stonehi(o,.5);noback(o,(Vector((0,1,0)),Vector((0,0,1))));hi(h,pale);lo(o)
    S.start('Bar');h=lathe('h',[(.0095,z) for z in np.linspace(0,1,60)],24,lambda r,z,a:(r*(1+.0*z),z));l=lathe('l',[(.0115,0),(.0115,1)],3);S.add(l,h,ir)
    S.start('Rail');b=[];bx(b,(0,0,.5),(1.,.042,.020),(Z,Y,X),(0,0,0));o=planks('r',b,rng,9);h=dup(o);o.data.transform(Matrix.Diagonal((1,1,1,1)));S.add(noback(o,(Vector((0,0,1)),Vector((0,0,-1)))),h,ir)
    # window box
    S.start('Box');tc=clay('tc',(.34,.125,.05),(.58,.28,.14),.85);x,d=.47,.105
    def tub(k,z0,z1,g):return fixn(hexa('t',[(-x+.03+g,-d+.02+g,z0),(x-.03-g,-d+.02+g,z0),(x-.03-g,d-.02-g,z0),(-x+.03+g,d-.02-g,z0),(-x+.012+g,-d+.004+g,z1),(x-.012-g,-d+.004+g,z1),(x-.012-g,d-.004-g,z1),(-x+.012+g,d-.004-g,z1)]))
    def fine(o,f=None):
        h=dup(o);act(h);m=h.modifiers.new('b','BEVEL');m.width=.008;m.segments=2;bpy.ops.object.modifier_apply(modifier='b');return h
    up,dn=Vector((0,0,1)),Vector((0,0,-1));o=tub(0,0,.150,0);h=fine(o);hi(h,tc);lo(noback(o,(Vector((0,.99,-.1)),up)));r_=boxh(-x,x,-d-.006,d,.150,.192);h=fine(r_);hi(h,tc);lo(noback(r_))
    for k in range(5):     # hanging garlands pressed into the clay
        cx=(k-2)*.176;P=[Vector((cx+t*.080,-d+.008-.0125*(.055+.045*t*t)/.1*0-.0,.055+.052*t*t)) for t in np.linspace(-1,1,14)];hi(mk('gl',*sweep(P,.0085,8)[:2]),tc);bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10,radius=.013,location=(cx-.088,-d+.008,.112));hi(bpy.context.object,tc)
    P=S.bake('HouseParts','HouseParts',2048,extr=.022,margin=.0025,spp=4,q=91,ang=50,ground=False)
    print('PARTS',{k:tris(v) for k,v in P.items()})
    bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('hk/house.blend'))
if __name__=="__main__":main()
