from o1 import *
from o3 import Kit
from mathutils import Euler
import json
def cloth(n,a,b,axis=0,freq=26.):
    s=Mt(n,'loc');u,v,w=s.sep(s.co);st=s.mp(s.f('PINGPONG',s.mul((u,v)[axis],freq),.5),.20,.27);wv=s.mul(s.f('SINE',s.mul(u,1500.)),s.f('SINE',s.mul(v,1500.)));c=s.mix(st,a,b);c=s.mix(s.mp(s.n(14,4),.5,.75,0,.3),c,(.30,.24,.17));return s.done(s.ao(c,.06,.25),s.add(s.mul(wv,.3),s.n(24,3)),.0025,.95)
def cushion(S,c,sz,m,rot=(0,0,0),pl=1.):
    def cu(n):
        g=np.linspace(-1,1,n+1);P=[]
        for sg in(1,-1):
            P.append(np.array([[(x*sz[0]/2*(1-.05*y*y),y*sz[1]/2*(1-.05*x*x),sg*sz[2]/2*pl*((1-x**4)*(1-y**4))**.55) for x in g] for y in g]))
        a=grid('c',P[0],closed=False);b=grid('c',P[1],closed=False,flip=True);o=join([a,b],'c');setattr_(o,'loc',np.array([tuple(o.data.vertices[i].co) for p in o.data.polygons for i in p.vertices],np.float32));setattr_(o,'pid',np.zeros(len(o.data.loops)));return o
    l,h=cu(5),cu(28)
    for o in(l,h):
        bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=.0004);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(o.data);bm.free();move(o,(0,0,0),rot);move(o,c)
    S.add(l,h,m)
def main():
    reset();rng=random.Random(15);S=Set();ow=oldwood();blue=None
    def painted(n,a,b):
        def ex(s,c,h,d):
            w=s.add(s.mp(d['blot'],.35,.7,0,.5),s.mp(d['gr'],.35,.75,0,.6),s.mul(d['e'],.8));return s.mix(s.mp(w,.60,.95,.96,.03),c,s.mix(s.mp(d['blot'],.3,.7),a,b)),h
        return wood(n,(.17,.095,.045),(.46,.30,.165),.45,.08,True,ex,.002)
    bl=painted('bl',(.035,.12,.19),(.075,.21,.30));cl=clay();pale=clay('pc',(.50,.40,.27),(.70,.60,.43),.45);gl=glass('gg',(.012,.030,.012));ir=iron();wh=clay('wh',(.62,.58,.50),(.78,.75,.68),.3)
    # ---- handcart
    S.start('Cart');b=[]
    zb=.56
    for k in range(5):bx(b,(rng.uniform(-.01,.01),-.28+k*.14,zb),(1.36,.134,.028))
    for s in(-1,1):
        bx(b,(.16,s*.31,zb-.05),(2.05,.065,.075));bx(b,(0,s*.355,zb+.13),(1.36,.20,.024),(X,Z,Y))
        for x in(-.60,0,.60):bx(b,(x,s*.378,zb+.10),(.34,.045,.030),(Z,X,Y))
    bx(b,(-.675,0,zb+.13),(.70,.20,.024),(Y,Z,X));bx(b,(-.10,0,zb-.12),(.98,.07,.07),(Y,X,Z));bx(b,(1.14,0,zb-.05),(.66,.045,.045),(Y,X,Z))
    for s in(-1,1):bx(b,(.62,s*.30,.245),(.50,.055,.055),(Z,X,Y))
    S.self_(planks('ct',b,rng),ow);b=[];ib=[];cx,cz,R=-.10,.44,.40
    for s in(-1,1):
        y=s*.475;n=10
        for i in range(n):
            a=2*math.pi*(i+.5)/n;t=(-math.sin(a),0,math.cos(a));r=(math.cos(a),0,math.sin(a));bx(b,(cx+R*r[0],y,cz+R*r[2]),(2*math.pi*R/n*1.02,.062,.052),(t,r,Y),(0,.001,0))
            a=2*math.pi*i/n;r=(math.cos(a),0,math.sin(a));t=(-math.sin(a),0,math.cos(a));bx(b,(cx+.225*r[0],y,cz+.225*r[2]),(.31,.032,.032),(r,t,Y),(0,.001,0))
        def tube(sg,k):return grid('ty',np.array([[(cx+rr*math.cos(a),y+yy,cz+rr*math.sin(a)) for a in np.arange(sg)*2*np.pi/sg] for rr,yy in((R+.030,-.028),(R+.040,-.028),(R+.040,.028),(R+.030,.028))]))
        l,h=tube(20,0),tube(60,0)
        for o in(l,h):
            bm=bmesh.new();bm.from_mesh(o.data);bm.normal_update();q=sum((f.calc_center_median()-Vector((cx,y,cz))).dot(f.normal) for f in bm.faces);bm.free()
            if q<0:o.data.flip_normals()
        S.add(l,h,ir)
        lath(S,[(.075,-.07),(.085,-.05),(.085,.05),(.060,.075),(.002,.078)],9,ow if 0 else ir,(cx,y,cz),(90 if s<0 else -90,0,0))
    S.self_(planks('wh',b,rng),ow)
    for x,y,k in((.42,-.10,1.05),(.38,.17,.85),(.58,.10,.7)):lath(S,[(r*k,z*k) for r,z in JUG],10,(cl,pale)[k<.9],(x,y,zb+.014))
    handle(S,cl,(.42,-.10,zb+.014),.054,.22,.06,.055,-60)
    # ---- dresser, standing against the wall (its back at y = -.02)
    S.start('Dresser');b=[];W=1.24
    for s in(-1,1):bx(b,(s*(W/2-.02),-.26,.45),(.90,.44,.035),(Z,Y,X));bx(b,(s*(W/2-.02),-.15,1.42),(1.02,.22,.030),(Z,Y,X))
    bx(b,(0,-.27,.905),(W+.08,.50,.040));bx(b,(0,-.26,.10),(W-.06,.42,.025));bx(b,(0,-.16,1.945),(W+.12,.28,.035))
    for z in(1.24,1.58):bx(b,(0,-.145,z),(W-.07,.205,.024));bx(b,(0,-.235,z+.045),(W-.07,.022,.014))
    for k in range(7):bx(b,(-W/2+.06+k*(W-.12)/6,-.035,.98),(1.90,(W-.02)/7-.006,.016),(Z,X,Y))
    for k in range(9):x=-W/2+.07+k*(W-.14)/8;bx(b,(x,-.29,1.915),(.10,.10,.015),(X,Z,Y),(0,0,0)) if 0 else None
    S.self_(planks('dr',b,rng),bl);b=[]
    for s in(-1,1):
        for q in(-1,1):bx(b,(s*.285+q*.225,-.490,.48),(.66,.075,.028),(Z,X,Y));bx(b,(s*.285,-.490,.48+q*.295),(.38,.075,.028),(X,Z,Y))
        bx(b,(s*.285,-.480,.48),(.52,.38,.012),(Z,X,Y))
    S.self_(planks('dd',b,rng),bl)
    for s in(-1,1):lath(S,[(.012,0),(.018,.018),(.010,.030),(.001,.031)],6,ir,(s*.075,-.503,.55),(90,0,0),hs=20,k=1)
    for i,x in enumerate((-.42,-.14,.14,.42)):lath(S,[(.060,0),(.112,.010),(.116,.016),(.075,.012),(.002,.010)],12,(wh,cl,wh,pale)[i],(x,-.075,1.375),(80,0,0))
    for x,m,k in((-.44,cl,.78),(-.22,pale,.62),(.02,cl,.70),(.44,pale,.80)):lath(S,[(r*k,z*k) for r,z in JUG],9,m,(x,-.150,1.592))
    for x in(.20,.28):lath(S,CUP,7,cl,(x,-.15,1.592),top=False)
    for x,y in((-.48,-.20),(-.38,-.17),(-.27,-.21)):lath(S,BOT,8,gl,(x,y,.925))
    lath(S,[(.07,0),(.14,.05),(.165,.095),(.158,.095),(.06,.035)],13,wh,(.10,-.25,.925),top=True)
    s=Mt('lem');yl=s.done(s.ao(s.mix(s.nd('ShaderNodeObjectInfo').outputs['Random'],(.72,.44,.02),(.88,.64,.06)),.05,.3),s.n(300,2),.001,.45)
    for x,y,z,ro in((.06,-.29,.985,(90,0,20)),(.14,-.21,.988,(90,0,80)),(.13,-.30,.99,(80,0,130)),(.05,-.20,.985,(95,0,-30)),(.10,-.25,1.035,(85,0,50))):lath(S,[(.006,-.046),(.026,-.030),(.034,-.004),(.028,.024),(.009,.044),(.004,.052)],8,yl,(x,y,z),ro,hs=28)
    lath(S,[(.06,0),(.075,.02),(.070,.17),(.052,.20),(.050,.22),(.060,.235)],10,cl,(.42,-.22,.925))
    # ---- bench with cushions
    S.start('Bench');b=[]
    for k in range(3):bx(b,(rng.uniform(-.008,.008),-.12-k*.135,.445),(1.70,.128,.036))
    for s in(-1,1):
        bx(b,(s*.78,-.43,.33),(.66,.062,.062),(Z,X,Y));bx(b,(s*.78,-.050,.46),(.92,.062,.055),(Z,X,Y));bx(b,(s*.78,-.24,.66),(.48,.075,.038),(Y,X,Z));bx(b,(s*.78,-.24,.395),(.34,.07,.045),(Y,Z,X));bx(b,(s*.78,-.24,.14),(.34,.05,.04),(Y,Z,X))
    for z in(.62,.86):bx(b,(0,-.052,z),(1.50,.09,.032),(X,Z,Y))
    for k in range(9):bx(b,(-.64+k*.16,-.050,.74),(.18,.07,.018),(Z,X,Y))
    bx(b,(0,-.43,.395),(1.50,.075,.035),(X,Z,Y));S.self_(planks('bn',b,rng),ow)
    red=cloth('red',(.42,.035,.025),(.72,.65,.52));blu=cloth('blu',(.055,.13,.24),(.72,.67,.56));och=cloth('och',(.55,.33,.08),(.70,.61,.44),1)
    cushion(S,(0,-.255,.492),(1.46,.40,.10),blu)
    cushion(S,(-.52,-.145,.700),(.36,.34,.13),red,(68,0,6));cushion(S,(.50,-.150,.695),(.36,.33,.13),och,(70,0,-9));cushion(S,(.17,-.165,.68),(.31,.29,.12),red,(64,0,14))
    # ---- pot for the lemon tree, tub for the bougainvillea
    S.start('Pot');s=Mt('soil');so=s.done(s.ao(s.mix(s.mp(s.n(60,4),.3,.7),(.035,.020,.012),(.13,.08,.045)),.05,.3),s.n(50,4),.01,.95)
    PO=[(.17,0),(.185,.02),(.235,.24),(.262,.385),(.290,.392),(.296,.43),(.292,.455),(.268,.458),(.258,.41)];h=lathe('h',smooth(dens(PO,140),2),200,lambda r,z,a:(r+.007*np.exp(-((z-.27-.014*np.cos(a*8))/.010)**2)+.006*np.exp(-((z-.055)/.008)**2),z));l=lathe('l',PO,18);S.add(l,h,clay('po',(.38,.15,.065),(.60,.31,.17),.85));lath(S,[(.262,.415),(.13,.43),(.002,.438)],14,so)
    S.start('Bark');RR=.05
    h=lathe('h',[(RR,z) for z in np.linspace(0,.8,60)],90,lambda r,z,a:(r*(1+.10*np.sin(a*3+z*5)+.05*np.sin(a*8+z*13)),z));l=lathe('l',[(RR,0),(RR,.8)],7);s=Mt('bk');k=s.n(1,5,.7,(50,50,9));S.add(l,h,s.done(s.mix(s.mp(k,.35,.65),(.080,.052,.034),(.30,.225,.155)),k,.006,.9))
    P=S.bake('OstFurn2','OsteriaFurnish',2048,extr=.009,margin=.0022,spp=3,q=90,ang=50)
    print('PARTS',{k:tris(v) for k,v in P.items()})
    CR=json.load(open('tex/cards_fl.json'));import o3;o3.CARD.update(CR)
    m=bpy.data.materials.new('FlowerCards');m.use_nodes=True;t=m.node_tree;x=t.nodes.new('ShaderNodeTexImage');x.image=img('tex/FlowerCards.png');q=t.nodes.new('ShaderNodeMath');q.operation='GREATER_THAN';q.inputs[1].default_value=.5;p=t.nodes['Principled BSDF'];p.inputs['Roughness'].default_value=.7;t.links.new(x.outputs[0],p.inputs['Base Color']);t.links.new(x.outputs[1],q.inputs[0]);t.links.new(q.outputs[0],p.inputs['Alpha']);m.use_backface_culling=False
    def kit(sd):K=Kit.__new__(Kit);K.r=random.Random(sd);K.cm=m;K.wm=None;K.out=[];K.bark=P['Bark'];return K
    def stem(K,pts,R,tp=.5):
        pts=[Vector(q) for q in pts]
        for i,(a,b_) in enumerate(zip(pts,pts[1:])):
            d=b_-a;k=R*(1-tp*i/len(pts))/.05;o=dup(K.bark);o.data.transform(Matrix.Translation(a-d*.05)@d.to_track_quat('Z','Y').to_matrix().to_4x4()@Matrix.Rotation(i*2.1,4,'Z')@Matrix.Diagonal((k,k,d.length*1.12/.8,1)));K.tint(o,(1,1,1))
    # lemon tree
    K=kit(4);r=K.r;K.tint(dup(P['Pot']),(1,1,1));stem(K,[(0,0,.40),(.015,.01,.62),(-.01,.0,.84),(.01,.01,1.02)],.034,.25)
    for a in range(5):q=a*1.26;stem(K,[(.01,.01,.98),(.14*math.cos(q),.14*math.sin(q),1.16),(.26*math.cos(q),.26*math.sin(q),1.36)],.018)
    ct=Vector((0,0,1.36))
    for i in range(20):
        z=1-2*(i+.5)/20;a=i*2.4;n=Vector((math.sqrt(1-z*z)*math.cos(a),math.sqrt(1-z*z)*math.sin(a),z*.9)).normalized();c=ct+Vector((n.x*.27,n.y*.27,n.z*.25));u=n.cross(Vector((0,0,1)));u=u.normalized() if u.length>.1 else Vector((1,0,0));dn=-(u.cross(n)).normalized();dn=dn if dn.z<0 or abs(n.z)>.9 else -dn;rl=Matrix.Rotation(r.uniform(-.5,.5),3,n);sz=r.uniform(.50,.62);dn=rl@dn;u=rl@u
        if u.cross(dn).dot(n)<0:u=-u
        K.card('lemon',c-dn*sz/2,u,dn,sz,sz,.07,2)
    lt=K.done('osteria_lemon',.25,.45);out=[lt]
    # bougainvillea: rises at the corner, spreads above head height
    K=kit(9);r=K.r;stem(K,[(.05,-.07,-.05),(.08,-.09,.4),(-.02,-.08,.85),(.07,-.09,1.3),(-.03,-.08,1.75),(.05,-.08,2.2),(-.05,-.08,2.6)],.034,.55);stem(K,[(-.02,-.06,-.05),(-.07,-.07,.5),(.05,-.06,1.0),(-.08,-.07,1.5),(.0,-.07,2.0)],.022,.4)
    for x in(-1,1):stem(K,[(.0,-.07,1.9),(x*.25,-.08,2.35),(x*.5,-.08,2.7)],.016)
    for i in range(30):
        t=(i+.5)/30;z=1.0+2.35*t**.75;hw=.10+.62*max(0,min(1,(z-1.0)/1.4))**.9;x=r.uniform(-hw,hw);s=r.uniform(.58,.80);K.card('bougA' if r.random()<.6 else 'bougB',(x,-.07-.10*r.random(),z+s*.45),(1,r.uniform(-.25,.25),r.uniform(-.35,.35)),(r.uniform(-.35,.35),-.10,-1),s,s,.08,2)
    for i in range(6):x=(i-2.5)*.24;K.card('bougB',(x,-.20,2.95+r.uniform(-.1,.3)),(1,r.uniform(-.3,.3),0),(r.uniform(-.1,.1),-.28,-1),.62,.80,.08,2)
    for i in range(7):K.card('bougA' if i%2 else 'bougB',(r.uniform(-.22,.22),-.12-.08*r.random(),2.75+i*.11),(1,r.uniform(-.25,.25),r.uniform(-.5,.5)),(r.uniform(-.4,.4),-.12,-1),.72,.74,.08,2)
    out.append(K.done('osteria_bougainvillea',.3,.45))
    # cart takes the game's own barrel and a crate of bottles
    def piece(f,node):
        old=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=f);N=[q for q in bpy.data.objects if q not in old];M=[q for q in N if q.type=='MESH' and (not node or q.name.startswith(node))][0];w=M.matrix_world.copy();M.parent=None;M.matrix_world=Matrix();M.data.transform(w)
        for q in N:
            if q!=M:bpy.data.objects.remove(q)
        for mm in M.data.materials:mm.name=mm.name.split('.')[0]
        return M
    br=piece('out2/barrel.glb',None);br.data.transform(Matrix.Translation((-.36,.22,.80))@Matrix.Rotation(math.radians(90),4,'X')@Matrix.Rotation(.6,4,'Z')@Matrix.Scale(.62,4)@Matrix.Translation((0,0,-.0)));zs=[v.co.y for v in br.data.vertices];br.data.transform(Matrix.Translation((0,-(max(zs)+min(zs))/2,0)));zm=min(v.co.z for v in br.data.vertices);br.data.transform(Matrix.Translation((0,0,.574-zm)))
    ct_=P['Cart'];c2=join([ct_,br],'osteria_cart');out.append(c2)
    for n,k in(('osteria_dresser','Dresser'),('osteria_bench','Bench')):P[k].name=n;P[k].data.name=n;out.append(P[k])
    for o in list(bpy.data.objects):
        if o not in out:bpy.data.objects.remove(o)
    for o in out:finish([o],OUT+o.name+'.glb')
main()
