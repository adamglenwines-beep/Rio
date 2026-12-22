from bkit import *
O3='out3/'
def goods(B):
    return dict(barrel=B.use('out2/barrel.glb'),crate=B.use('out2/crate.glb','Closed'),sack=B.use('out/sack.glb',None,.30),basket=B.use(O3+'osteria_extras.glb','Demijohns'))
def store_house():
    B=Bld(3);W,D,H,RI=5.2,4.4,2.5,1.0;x0,x1,y0,y1=-W/2,W/2,-D/2,D/2;G=goods(B);B.base(x0,x1,y0,y1)
    dr=(1.0,3.0,0,2.12);wn=(3.95,4.60,1.15,1.78);f=B.wall((x0,y0),(x1,y0),0,H,'BldPeelOchre',[dr,wn],warm=.5)
    r=B.wall((x1,y0),(x1,y1),0,H,'BldPeelOchre',[(1.9,2.5,1.45,2.0)],gable=RI,warm=.5);b=B.wall((x1,y1),(x0,y1),0,H,'BldPeelOchre',warm=.5);l=B.wall((x0,y1),(x0,y0),0,H,'BldPeelOchre',[(1.9,2.5,1.45,2.0)],gable=RI,warm=.5)
    B.footing((x0,y0),(x1,y0),[dr],.70);B.footing((x1,y0),(x1,y1),top=.75);B.footing((x1,y1),(x0,y1),top=.6);B.footing((x0,y1),(x0,y0),top=.8)
    for x,y,sx,sy in((x0,y0,-1,-1),(x1,y0,1,-1),(x1,y1,1,1),(x0,y1,-1,1)):B.quoins(x,y,sx,sy,0,H-.06)
    # door in a stone frame, standing a little open
    B.reveal(f,dr,.22);
    B.face('BldDark',[f[0](1.0,0,-.22),f[0](3.0,0,-.22),f[0](3.0,2.12,-.22),f[0](1.0,2.12,-.22)],[(0,0)]*4)
    B.part('DoorGreen',f,2.0,.03,-.13,.98,.885)
    z=0
    for i,h in enumerate((.42,.38,.46,.40,.46)):
        for q in(-1,1):w=.34 if (i+(q>0))%2 else .24;B.box(f[0](2.0+q*(1.0+w/2),z+h/2,.02),(w,.10,h-.012),(f[1],f[2],Z),'BldStone',jit=.006)
        z+=h
    n=9
    for i in range(n):x=-1.22+2.44*(i+.5)/n;B.box(f[0](2.0+x,2.27+(.035 if i==4 else 0),.025),(2.44/n-.012,.11,.30+(.07 if i==4 else 0)),(f[1]+Vector((0,0,-x*.14)),f[2],Vector((0,0,1))+f[1]*x*.14),'BldStone',jit=.005)
    B.reveal(f,wn,.14);B.part('Bars',f,4.275,1.15,-.12,.93,1.05);B.box(f[0](4.275,1.105,.05),(.90,.17,.085),(f[1],f[2],Z),'BldStone',jit=.004);B.box(f[0](4.275,1.86,.012),(.86,.05,.15),(f[1],f[2],Z),'BldStone');B.part('Shutter',f,3.70,1.13,.012,.72,.52)
    for w in(r,l):B.reveal(w,(1.9,2.5,1.45,2.0),.14);B.part('Bars',w,2.2,1.45,-.12,.86,.92);B.box(w[0](2.2,1.41,.04),(.82,.15,.08),(w[1],w[2],Z),'BldStone')
    ov=.30;e=H-RI*ov/(D/2)*.9;rz=H+RI+.05
    B.tiles((x0-.24,y0-ov,e),(x1+.24,y0-ov,e),(x0-.24,0,rz),(x1+.24,0,rz));B.tiles((x1+.24,y1+ov,e),(x0-.24,y1+ov,e),(x1+.24,0,rz),(x0-.24,0,rz));B.ridge((x0-.26,0,rz+.03),(x1+.26,0,rz+.03))
    for i in range(12):
        x=x0+.12+(W-.24)*i/11
        for s in(-1,1):B.beam((x,s*(D/2-.1),H-.02),(x,s*(D/2+.26),e-.075),.07,.09)
    B.box((x0+2.0,y0-.42,-.02),(2.5,.86,.16),m='Paving_Flags',tint=(.9,.88,.84))
    B.put(G['barrel'],(1.05,y0-.42,0),40,.92);B.put(G['barrel'],(1.72,y0-.36,0),160,.86);B.put(G['sack'],(2.28,y0-.42,0),80,.9);B.put(G['sack'],(2.2,y0-.40,.20),250,.86)
    B.put(G['crate'],(-2.15,y0-.38,0),5,1.0);B.put(G['crate'],(-2.12,y0-.40,.40),-9,.85);B.put(G['basket'],(-1.62,y0-.78,0),30,.8)
    return B.done('store_house')
def trade_post():
    B=Bld(7);W,D,H,RI=6.0,4.5,3.2,1.5;x0,x1,y0,y1=-W/2,W/2,-D/2,D/2;G=goods(B);B.base(x0,x1,y0,y1)
    dr=(2.0,4.0,0,2.25);wn=(4.75,5.40,1.3,1.92);f=B.wall((x0,y0),(x1,y0),0,H,'BldRubble',[dr,wn])
    sd=(2.55,3.45,0,2.0);r=B.wall((x1,y0),(x1,y1),0,H,'BldRubble',[sd]);b=B.wall((x1,y1),(x0,y1),0,H,'BldRubble');l=B.wall((x0,y1),(x0,y0),0,H,'BldRubble',[(1.9,2.6,1.35,1.95)])
    for x,y,sx,sy in((x0,y0,-1,-1),(x1,y0,1,-1),(x1,y1,1,1),(x0,y1,-1,1)):B.quoins(x,y,sx,sy,0,H-.10,.46,.62,.36)
    # boarded gables: planks cut to the slope
    for yy,s in((y0,-1),(y1,1)):
        n=26
        for i in range(n):
            u=x0+W*(i+.5)/n;t=H+RI*(1-abs(u)/(W/2))
            if t-H<.12:continue
            B.box((u,yy+s*.02,(H+t)/2-.03),(t-H-.02,W/n-.012,.05),(Z,X,Y),'BldTimber',tint=B.r.uniform(.62,1.),jit=.003,skip=(4,))
        B.box((0,yy+s*.05,H+.02),(W+.10,.16,.20),m='BldTimberDark')
    B.reveal(f,dr,.24);B.face('BldDark',[f[0](u,z,-.24) for u,z in((2,0),(4,0),(4,2.25),(2,2.25))],[(0,0)]*4);B.part('DoorWood',f,3.0,.03,-.14,.98,.94);B.box(f[0](3.0,2.37,.04),(2.7,.16,.24),(f[1],f[2],Z),'BldTimberDark',jit=.006)
    z=0
    for i,h in enumerate((.45,.42,.48,.44,.46)):
        for q in(-1,1):w=.38 if (i+(q>0))%2 else .26;B.box(f[0](3.0+q*(1.0+w/2),z+h/2,.02),(w,.10,h-.012),(f[1],f[2],Z),'BldStone',jit=.006)
        z+=h
    B.reveal(f,wn,.14);B.part('Bars',f,5.075,1.3,-.12,.93,1.03);B.box(f[0](5.075,1.255,.05),(.92,.17,.085),(f[1],f[2],Z),'BldStone');B.box(f[0](5.075,2.0,.03),(.95,.12,.15),(f[1],f[2],Z),'BldTimberDark')
    B.reveal(l,(1.9,2.6,1.35,1.95),.14);B.part('Bars',l,2.25,1.35,-.12,1.,1.);B.box(l[0](2.25,1.30,.05),(.95,.16,.085),(l[1],l[2],Z),'BldStone')
    B.reveal(r,sd,.2);B.face('BldDark',[r[0](u,z,-.2) for u,z in((2.55,0),(3.45,0),(3.45,2.),(2.55,2.))],[(0,0)]*4);B.part('Loft',r,3.0,.02,-.10,1.,1.46)
    # loft door and hoist
    B.part('Loft',f,3.0,H+.16,.055,.95,.66);B.box((0,y0-.07,H+1.12),(1.15,.09,.12),m='BldTimberDark')
    ov=.38;sl=RI/(W/2);e=H-sl*ov;rz=H+RI+.07
    B.tiles((x0-ov,y1+.35,e),(x0-ov,y0-.35,e),(0,y1+.35,rz),(0,y0-.35,rz));B.tiles((x1+ov,y0-.35,e),(x1+ov,y1+.35,e),(0,y0-.35,rz),(0,y1+.35,rz));B.ridge((0,y0-.42,rz+.03),(0,y1+.38,rz+.03))
    for s in(-1,1):
        for yy in(y0-.30,y1+.30):B.beam((s*(W/2+ov-.03),yy,e-.10),(0,yy,rz-.11),.09,.16)
    B.beam((0,y0+.2,rz-.20),(0,y0-1.30,rz-.20),.15,.19);B.beam((0,y0-.05,rz-.75),(0,y0-.75,rz-.26),.09);hy=y0-1.12;w=lathe('pw',[(.10,-.035),(.075,-.012),(.075,.012),(.10,.035)],12,cap=True);move(w,(0,hy,rz-.42),(0,90,0));B.F.setdefault(('BldTimberDark',False),([],[],[],[]))
    for p in w.data.polygons:B.face('BldTimberDark',[w.data.vertices[i].co.copy() for i in p.vertices],[(w.data.vertices[i].co.y,w.data.vertices[i].co.z) for i in p.vertices],(.9,.9,.9))
    bpy.data.objects.remove(w)
    def line(P,r,m,seg=5):
        a=sweep(P,r,seg);
        for q in a[1]:B.face(m,[a[0][i] for i in q],[(a[0][i].z/.3,k*.2) for k,i in enumerate(q)],(1,1,1),True)
    line([(0,hy-.09,rz-.42),(0,hy-.09,2.15)],.014,'BldRope');line([(0,hy+.08,rz-.42),(.6,y0-.30,2.2),(1.62,y0-.08,1.25)],.012,'BldRope');line([(0,hy-.09,2.16),(0,hy-.09,2.07),(.05,hy-.09,2.0),(.10,hy-.09,2.05),(.095,hy-.09,2.12)],.014,'BldIron')
    # goods on the hook
    B.put(G['crate'],(0,hy-.09,1.50),20,.9);[line([(0,hy-.09,2.02),(sx*.24,hy-.09+sy*.15,1.86)],.008,'BldRope',4) for sx in(-1,1) for sy in(-1,1)]
    # lean-to with a counting table
    lx=x1+2.05;ly0,ly1=y0+.35,y1-.32;zt=2.72;zb=2.12
    B.tiles((lx+.18,ly0-.18,zb),(lx+.18,ly1+.18,zb),(x1+.02,ly0-.18,zt),(x1+.02,ly1+.18,zt))
    for yy in(ly0,(ly0+ly1)/2,ly1):B.beam((lx,yy,0),(lx,yy,zb+.0),.13,.13,'BldTimber',up=(1,0,0));B.box((lx,yy,.05),(.26,.26,.14),m='BldStone');B.beam((x1,yy,zt-.11),(lx+.15,yy,zb-.05),.08,.10)
    B.beam((lx,ly0-.15,zb-.02),(lx,ly1+.15,zb-.02),.11,.13)
    for yy,s in((ly0,1),(ly1,-1)):B.beam((lx,yy,1.62),(lx,yy+s*.42,zb-.06),.07,.07)
    B.put(B.use('furn.blend','Table'),(x1+1.12,ly0+1.05,0),90,.86);B.put(B.use(O3+'osteria_extras.glb','Crate'),(x1+.42,ly1-.45,0),80)
    # goods and the flag
    B.put(G['barrel'],(x0+.35,y0-.55,0),30);B.put(G['barrel'],(x0-.33,y0-.40,0),200,.95);B.put(G['crate'],(x0+1.02,y0-.50,0),8,1.15);B.put(G['crate'],(x0+1.0,y0-.52,.46),-14,.95);B.put(G['sack'],(x0+1.55,y0-.95,0),20);B.put(G['sack'],(2.45,y0-.45,0),10);B.put(G['sack'],(2.38,y0-.42,.22),190,.95);B.put(B.use('out2/rope_coil.glb'),(1.75,y0-.62,.08),0,1.)
    B.box((0,y0-.42,-.02),(2.5,.80,.16),m='BldStone',tint=(.8,.78,.74),jit=.01)
    fx,fy=-3.55,-2.7;line([(fx,fy,0),(fx+.01,fy,6.55)],.045,'BldTimber',7);line([(fx,fy,6.55),(fx,fy,6.68)],.03,'BldBronze',6)
    def fl(u,v):return Vector((fx+.05+u*1.35,fy+.10*math.sin(u*5)*u,6.42-v*.62*(1-u)-u*.30-.10*u*u))
    for i in range(7):
        for sgn in(1,-1):
            q=[fl(i/7,0),fl((i+1)/7,0),fl((i+1)/7,1),fl(i/7,1)];q=q if sgn<0 else q[::-1];uv=[(i/7,0),((i+1)/7,0),((i+1)/7,.5),(i/7,.5)];B.face('BldCloth',q,uv if sgn<0 else uv[::-1],(1,1,1),False)
    return B.done('trade_post')
def mule_stable():
    B=Bld(5);x0,x1,y0,y1=-1.7,4.3,-2.1,2.1;W,D,H,F1,RI=6.,4.2,5.,2.6,1.15;G=goods(B);B.base(-4.3,x1,y0,y1)
    st=(.55,4.35,0,2.3);gw=(4.98,5.48,1.15,1.72);f=B.wall((x0,y0),(x1,y0),0,F1,'BldRubble',[st,gw]);r=B.wall((x1,y0),(x1,y1),0,F1,'BldRubble',[(1.8,2.4,1.2,1.75)]);b=B.wall((x1,y1),(x0,y1),0,F1,'BldRubble');l=B.wall((x0,y1),(x0,y0),0,F1,'BldRubble')
    lf=(2.48,3.52,3.05,4.40);u1=(.82,1.58,3.32,4.32);u2=(4.77,5.53,3.32,4.32)
    F=B.wall((x0,y0),(x1,y0),F1,H,'BldPeelOchre',[lf,u1,u2],warm=.5,foot=.01);R_=B.wall((x1,y0),(x1,y1),F1,H,'BldPeelOchre',[(1.72,2.48,3.32,4.32)],gable=RI,warm=.5,foot=.01);B.wall((x1,y1),(x0,y1),F1,H,'BldPeelOchre',warm=.5,foot=.01);L_=B.wall((x0,y1),(x0,y0),F1,H,'BldPeelOchre',gable=RI,warm=.5,foot=.01)
    for a,b_ in(((x0,y0),(x1,y0)),((x1,y0),(x1,y1)),((x1,y1),(x0,y1)),((x0,y1),(x0,y0))):    # stone showing above the first floor line
        q=Vector((*a,0));e=Vector((*b_,0));B2=len(B.F.get(('BldRubble',False),([],))[0]);B.footing(a,b_,top=.42)
        v=B.F['BldRubble',False][0]
        for i in range(B2,len(v)):v[i]=(v[i][0],v[i][1],v[i][2]+F1)
    for x,y,sx,sy in((x0,y0,-1,-1),(x1,y0,1,-1),(x1,y1,1,1),(x0,y1,-1,1)):B.quoins(x,y,sx,sy,0,H-.08,.44)
    # inside the stalls
    P=f[0];d,nr=f[1],f[2];dp=1.9
    B.wall((x0+.55,y0+dp),(x0+4.35,y0+dp),0,2.3,'BldRubble');B.wall((x0+.55,y0),(x0+.55,y0+dp),0,2.3,'BldRubble');B.wall((x0+4.35,y0+dp),(x0+4.35,y0),0,2.3,'BldRubble');B.face('BldTimberDark',[P(.55,2.29,-dp),P(4.35,2.29,-dp),P(4.35,2.29),P(.55,2.29)],[(0,0),(3,0),(3,1.6),(0,1.6)],(.5,.5,.5));B.face('CrateStraw',[P(.55,.02),P(4.35,.02),P(4.35,.02,-dp),P(.55,.02,-dp)],[(0,0),(6.9,0),(6.9,3.4),(0,3.4)],(.62,.58,.52))
    for k in(1,2):
        u=.55+3.8*k/3;B.beam(P(u,0,-.10),P(u,2.18,-.10),.20,.20,'BldTimber',up=(0,1,0));B.box(P(u,.04,-.10),(.34,.32,.14),m='BldStone')
        for s in(-1,1):B.beam(P(u,1.72,-.10),P(u+s*.44,2.16,-.10),.10,.10,'BldTimber',up=(0,1,0))
        for z in(.35,.75,1.15):B.beam(P(u,z,-.2),P(u,z,-dp),.05,.22,'BldTimber')
    B.box(P(2.45,2.36,.0),(4.35,.30,.27),(d,nr,Z),'BldTimberDark',jit=.01)
    for i in range(9):B.box(P(.55+3.8*(i+.5)/9,2.56,.14),(.44,.13,.13),(nr,d,Z),'BldTimber')
    for u,sw in((1.18,0),(3.72,-28)):B.part('Gate',f,u,.06,-.06,1.18,1.,swing=sw)
    def bale(c,rot,k=1.):
        a=Matrix.Rotation(math.radians(rot),3,'Z');B.box(c,(.95*k,.46*k,.40*k),(a@Vector(X),a@Vector(Y),Vector(Z)),'CrateStraw',tint=(.95,.86,.66),jit=.02)
        for s in(-1,1):B.box(Vector(c)+(a@Vector((s*.24*k,0,0))),(.018,.475*k,.415*k),(a@Vector(X),a@Vector(Y),Vector(Z)),'BldRope',tint=(.7,.6,.45))
    bale(P(2.45,.22,-1.5),4);bale(P(2.5,.62,-1.5),-6);bale(P(3.7,.22,-1.45),90);bale(P(1.1,.22,-1.5),10)
    B.reveal(f,gw,.14);B.part('Bars',f,5.23,1.15,-.12,.71,.95);B.box(P(5.23,1.105,.05),(.74,.17,.085),(d,nr,Z),'BldStone');B.box(P(5.23,1.80,.03),(.80,.12,.15),(d,nr,Z),'BldTimberDark');B.reveal(r,(1.8,2.4,1.2,1.75),.14);B.part('Bars',r,2.1,1.2,-.12,.86,.92)
    # hay loft
    B.reveal(F,lf,.3,'BldTimber');Q=F[0];B.face('BldDark',[Q(u,z,-1.) for u,z in((2.48,3.05),(3.52,3.05),(3.52,4.4),(2.48,4.4))],[(0,0)]*4)
    for a in((2.48,3.52,3.05),):
        B.face('BldTimberDark',[Q(2.48,3.05),Q(3.52,3.05),Q(3.52,3.05,-1),Q(2.48,3.05,-1)],[(0,0),(1,0),(1,1),(0,1)],(.6,.6,.6))
        for u in(2.48,3.52):q=[Q(u,3.05),Q(u,3.05,-1),Q(u,4.4,-1),Q(u,4.4)];B.face('BldTimberDark',q if u<3 else q[::-1],[(0,0),(1,0),(1,1),(0,1)],(.4,.4,.4))
    bale(Q(3.0,3.28,-.45),0,.98);bale(Q(3.02,3.66,-.55),5,.95)
    for q,c,s in(((1.42,.09,.10),(3.0,3.0),d),((1.42,.09,.12),(3.0,4.46),d)):B.box(Q(*c,.03),(q[0],q[1],q[2]),(d,nr,Z),'BldTimberDark')
    for u in(2.42,3.58):B.box(Q(u,3.73,.03),(1.40,.09,.10),(Z,nr,d),'BldTimberDark')
    B.part('Loft',F,4.02,3.06,.03,1.02,1.0)
    B.window(F,1.2,3.32,.76,1.0);B.window(F,5.15,3.32,.76,1.0,ajar=(0,35));B.window(R_,2.1,3.32,.76,1.0)
    ov=.34;e=H-RI/(D/2)*ov*.9;rz=H+RI+.05
    B.tiles((x0-.26,y0-ov,e),(x1+.26,y0-ov,e),(x0-.26,0,rz),(x1+.26,0,rz));B.tiles((x1+.26,y1+ov,e),(x0-.26,y1+ov,e),(x1+.26,0,rz),(x0-.26,0,rz));B.ridge((x0-.28,0,rz+.03),(x1+.28,0,rz+.03))
    for i in range(13):
        x=x0+.12+(W-.24)*i/12
        for s in(-1,1):B.beam((x,s*(D/2-.1),H-.02),(x,s*(D/2+.30),e-.075),.07,.09)
    B.chimney(-.6,.75,rz-.75,6.50)
    # hoist
    hx=x0+3.0;B.beam((hx,y0+.2,4.80),(hx,y0-.98,4.80),.13,.16);B.beam((hx,y0,4.42),(hx,y0-.55,4.76),.08)
    def line(Pt,r_,m,seg=5):
        a=sweep(Pt,r_,seg)
        for q in a[1]:B.face(m,[a[0][i] for i in q],[(a[0][i].z/.3,k*.2) for k,i in enumerate(q)],(1,1,1),True)
    line([(hx,y0-.86,4.72),(hx,y0-.86,3.35)],.013,'BldRope');line([(hx,y0-.86,3.36),(hx,y0-.86,3.28),(hx+.05,y0-.86,3.21),(hx+.10,y0-.86,3.26),(hx+.09,y0-.86,3.33)],.013,'BldIron');line([(hx+.03,y0-.84,4.70),(hx+1.3,y0-.35,2.75),(hx+1.95,y0-.06,1.35)],.011,'BldRope')
    # lean-to
    lx=-4.3;zt,zb=2.75,2.10;B.tiles((lx-.15,y1+.05,zb),(lx-.15,y0-.05,zb),(x0-.02,y1+.05,zt),(x0-.02,y0-.05,zt))
    for yy in(y0+.12,0,y1-.12):B.beam((lx+.10,yy,0),(lx+.10,yy,zb),.13,.13,'BldTimber',up=(1,0,0));B.box((lx+.10,yy,.05),(.26,.26,.14),m='BldStone');B.beam((x0,yy,zt-.11),(lx-.05,yy,zb-.05),.08,.10)
    B.beam((lx+.10,y0-.02,zb-.02),(lx+.10,y1+.02,zb-.02),.11,.13)
    B.box(((lx+x0)/2,0,-.03),(x0-lx,D,.10),m='Paving_Flags',tint=(.8,.78,.74))
    for i,(yy,z) in enumerate(((1.7,.22),(1.2,.22),(1.45,.62),(.7,.22))):bale((-2.35,yy,z+.02),B.r.uniform(-6,6))
    B.put(G['barrel'],(-2.1,-1.55,.02),70,.95);B.put(G['sack'],(-2.6,-1.25,.02),30);B.put(G['sack'],(-3.3,.2,.02),110);B.put(G['basket'],(-3.5,1.4,.02),0)
    # trough, lamp, climbing vine
    t=B.use('/home/claude/w/tex/none.glb') if 0 else None
    B.box((3.62,y0-.36,.17),(1.05,.46,.34),m='BldStone',jit=.012,skip=(0,));B.box((3.62,y0-.36,.24),(.92,.34,.10),m='BldDark',skip=())
    for sx in(-1,1):B.box((3.62+sx*.49,y0-.36,.36),(.07,.46,.06),m='BldStone')
    for sy in(-1,1):B.box((3.62,y0-.36+sy*.20,.36),(1.05,.06,.06),m='BldStone')
    B.put(B.use(O3+'osteria_extras.glb','Lamp'),(x0+4.66,y0,-.35))
    vines(B,(4.12,y0-.05),4.5,(x1,y0))
    return B.done('mule_stable')
def flowerbox(B,W,u,z,o,w):
    P,d,nr=W;cm=vmat(B);B.box(P(u,z,o),(w,.17,.16),(d,nr,Z),'BldCoppo',tint=(.80,.70,.62),jit=.003);K=Kit.__new__(Kit);K.r=B.r;K.cm=cm;K.out=[]
    for k,(oo,t,dz) in enumerate(((.07,.30,.0),(-.02,.05,.05),(-.08,-.15,.02))):
        for q in(-1,1):K.card('geran',P(u+q*w*.24+B.r.uniform(-.03,.03),z+.36+dz,o+oo-t*.2),d*(1 if q>0 else -1)+nr*B.r.uniform(-.2,.2),Vector((0,0,-1))+nr*t,.46,.50,.05,2)
    B.extra+=K.out
def vmat(B):
    if not bpy.data.materials.get('VineCards'):B.use(O3+'osteria_strings.glb')
    return bpy.data.materials['VineCards']
def vines(B,at,h,corner):
    """a vine climbing a wall that faces the front"""
    global _K
    cm=bpy.data.materials.get('VineCards')
    if not cm:
        o=B.use(O3+'osteria_strings.glb');cm=bpy.data.materials['VineCards']
    K=Kit.__new__(Kit);K.r=B.r;K.cm=cm;K.out=[];r=B.r;x,y=at
    n=int(h/.36)
    for i in range(n):
        z=.55+i*.36;K.card('strand',(x+.10*math.sin(i*1.3)+r.uniform(-.12,.12),y-.03,z+.35),(1,r.uniform(-.3,.3),0),(r.uniform(-.2,.2),-.05,-1),.45,.80,.05,2)
        if i>n*.45:K.card('vineB' if i%2 else 'vineA',(x+r.uniform(-.28,.16),y-.05,z+.5),(1,r.uniform(-.2,.2),r.uniform(-.4,.4)),(r.uniform(-.3,.3),-.04,-1),.72,.72,.06,2)
    B.extra+=K.out
def osteria():
    B=Bld(12);W,D,F1,H=6.,5.,3.,5.8;x0,x1,y0,y1=-3.,3.,-2.5,2.5;B.base(x0,x1,y0,y1);G=goods(B)
    gw=(4.55,5.35,1.05,2.2);f=B.wall((x0,y0),(x1,y0),0,F1,'BldPeelOchre',[gw],warm=1.);r=B.wall((x1,y0),(x1,y1),0,F1,'BldPeelOchre',[(2.1,2.9,1.05,2.2)],warm=1.);b=B.wall((x1,y1),(x0,y1),0,F1,'BldPeelOchre',warm=1.);l=B.wall((x0,y1),(x0,y0),0,F1,'BldPeelOchre',[(2.1,2.9,1.05,2.2)],warm=1.)
    u1=(1.05,1.95,3.45,4.85);u2=(4.05,4.95,3.45,4.85);sw=[(1.05,1.85,3.65,4.80),(3.15,3.95,3.65,4.80)]
    F=B.wall((x0,y0),(x1,y0),F1,H,'BldPeelOchre',[u1,u2],warm=1.,foot=.01);R_=B.wall((x1,y0),(x1,y1),F1,H,'BldPeelOchre',sw,warm=1.,foot=.01);Bk=B.wall((x1,y1),(x0,y1),F1,H,'BldPeelOchre',[(1.1,1.9,3.65,4.8),(4.1,4.9,3.65,4.8)],warm=1.,foot=.01);L_=B.wall((x0,y1),(x0,y0),F1,H,'BldPeelOchre',sw,warm=1.,foot=.01)
    B.footing((x0,y0),(x1,y0),[(1.25,3.15)],.75);B.footing((x1,y0),(x1,y1),top=.85);B.footing((x1,y1),(x0,y1),top=.6);B.footing((x0,y1),(x0,y0),top=.8)
    for x,y,sx,sy in((x0,y0,-1,-1),(x1,y0,1,-1),(x1,y1,1,1),(x0,y1,-1,1)):B.quoins(x,y,sx,sy,0,F1-.08);B.quoins(x,y,sx,sy,F1+.10,H-.30)
    def band(z,h,o,m='BldStone'):
        for (a,b_) in(((x0,y0),(x1,y0)),((x1,y0),(x1,y1)),((x1,y1),(x0,y1)),((x0,y1),(x0,y0))):
            a,b_=Vector((*a,0)),Vector((*b_,0));d=(b_-a).normalized();nr=Vector((d.y,-d.x,0));L=(b_-a).length+2*o;n=round(L/1.2)
            for i in range(n):B.box(a-d*o+d*(L*(i+.5)/n)+nr*(o/2)+Vector((0,0,z)),(L/n-.004,o,h),(d,nr,Z),m,jit=.002)
    band(F1+.0,.13,.06);band(H-.28,.09,.07);band(H-.02,.12,.22)
    for (a,b_) in(((x0,y0),(x1,y0)),((x1,y0),(x1,y1)),((x1,y1),(x0,y1)),((x0,y1),(x0,y0))):
        a,b_=Vector((*a,0)),Vector((*b_,0));d=(b_-a).normalized();nr=Vector((d.y,-d.x,0));L=(b_-a).length;n=round(L/.27)
        for i in range(n):B.box(a+d*(L*(i+.5)/n)+nr*.08+Vector((0,0,H-.155)),(.17,.12,.15),(nr,d,Z),'BldStone',skip=(0,5))
    B.put(B.use(O3+'osteria_door.glb','WideOpen'),(-.80,y0-.015,0));B.window(f,4.95,1.05,.80,1.15);B.window(r,2.5,1.05,.80,1.15,ajar=(0,30));B.window(l,2.5,1.05,.80,1.15)
    for w in(R_,L_):B.window(w,1.45,3.65,.80,1.15);B.window(w,3.55,3.65,.80,1.15)
    B.window(Bk,1.5,3.65,.80,1.15);B.window(Bk,4.5,3.65,.80,1.15)
    # balconies with geraniums
    for u,sc in((1.5,1),(4.5,1)):
        B.window(F,u,3.45,.90,1.40,sill=False);P,d,nr=F;bw,bd=1.62,.52;B.box(P(u,3.36,bd/2),(bw,bd,.10),(d,nr,Z),'BldStone',jit=.003)
        for s in(-1,1):B.box(P(u+s*.55,3.22,.16),(.32,.12,.18),(nr,d,Z),'BldStone')
        T=.018
        for z in(3.46,4.20):
            B.box(P(u,z,bd-.03),(bw-.06,.022,.028),(d,nr,Z),'BldIron')
            for s in(-1,1):B.box(P(u+s*(bw/2-.04),z,bd/2),(bd-.04,.022,.028),(nr,d,Z),'BldIron')
        for i in range(13):B.box(P(u+(bw-.08)*(i/12-.5),3.83,bd-.03),(.76,T,T),(Z,d,nr),'BldIron',skip=(4,5))
        for s in(-1,1):
            for i in range(3):B.box(P(u+s*(bw/2-.04),3.83,.06+i*.14),(.76,T,T),(Z,d,nr),'BldIron',skip=(4,5))
        for s in(-1,1):flowerbox(B,F,u+s*.40,3.92,bd+.07,.66)
    # signs and lamps
    B.put(B.use(O3+'osteria_board.glb','Osteria'),(0,y0,1.30),0,(.78,1.,.86));B.put(B.use(O3+'osteria_sign.glb','Grapes'),(x0+.05,y0-.02,.62));lp=B.use(O3+'osteria_extras.glb','Lamp');B.put(lp,(1.05,y0,-.25))
    # hipped roof
    ov=.42;e=H+.06;rz=H+1.42;hx=1.25;a0,a1,c0,c1=x0-ov,x1+ov,y0-ov,y1+ov
    B.tiles((a0,c0,e),(a1,c0,e),(-hx,0,rz),(hx,0,rz));B.tiles((a1,c1,e),(a0,c1,e),(hx,0,rz),(-hx,0,rz));B.tiles((a1,c0,e),(a1,c1,e),(hx,0,rz),(hx,0,rz));B.tiles((a0,c1,e),(a0,c0,e),(-hx,0,rz),(-hx,0,rz))
    B.ridge((-hx,0,rz+.04),(hx,0,rz+.04))
    for sx in(-1,1):
        for sy in(-1,1):B.ridge((sx*(W/2+ov),sy*(D/2+ov),e+.05),(sx*hx,0,rz+.06),R=.115)
    B.chimney(-1.75,.55,6.35,7.05);B.chimney(2.05,-.35,6.2,7.0)
    # the terrace: pergola over the door, tables, barrels
    pg=B.use(O3+'osteria_pergola.glb');B.put(pg,(-.95,y0,0),0,(1.12,.98,1.));tb=B.use('furn.blend','Table');B.put(tb,(-2.02,y0-1.30,0),84,.84);B.put(tb,(.42,y0-1.35,0),92,.84)
    B.put(B.use('furn.blend','BarrelTable'),(2.25,y0-1.35,0),30,.94);B.put(B.use(O3+'osteria_extras.glb','Chalkboard'),(1.42,y0-2.0,0),18);B.put(G['barrel'],(2.62,y0-.36,0),80,.95);B.put(G['basket'],(1.95,y0-.42,0),10);B.put(B.use(O3+'osteria_strings.glb'),(1.95,y0,0),0,(.62,1.,1.)) if 0 else None
    vines(B,(2.78,y0-.06),4.2,(x1,y0))
    return B.done('osteria',.8,.40)
if __name__=='__main__':
    os.makedirs('out4',exist_ok=True)
    for w in sys.argv[1:]:
        print('##',w);o=globals()[w]();finish([o],'out4/%s.glb'%w)
