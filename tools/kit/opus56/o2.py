from o1 import *
import json
def hexa(n,p):return mk(n,p,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],smooth=False)
def stonehi(o,k=1.):
    h=dup(o);act(h);m=h.modifiers.new('b','BEVEL');m.width=.016;m.segments=2;m=h.modifiers.new('a','SUBSURF');m.subdivision_type='SIMPLE';m.levels=4
    for q in('b','a'):bpy.ops.object.modifier_apply(modifier=q)
    d=[(v.co.copy(),v.normal.copy()) for v in h.data.vertices]
    for v,(p,n) in zip(h.data.vertices,d):v.co=p+n*(.007*nzv(p,7,3)+chips(p,n,.9)*k)
    h.data.polygons.foreach_set('use_smooth',[True]*len(h.data.polygons));h.data.update();return h
def signs():
    reset();rng=random.Random(2);S=Set();ir=iron()
    def lett(n='lt'):
        s=Mt(n);w=s.add(s.n(28,5,.7),s.mul(s.n(120,2),.35));c=s.mix(s.mp(w,.70,.86),(.075,.028,.014),(.30,.20,.12));return s.done(c,None,rough=.75)
    lm=lett()
    def pale(n):
        def ex(s,c,h,d):
            pm=s.mp(s.add(s.mul(d['blot'],.7),s.mul(d['gr'],.45)),.46,.70,.92,.25);e=d['e'];pm=s.mul(pm,s.sub(1.,s.mul(e,.8)));return s.mix(pm,c,(.66,.56,.40)),h
        return wood(n,(.16,.09,.042),(.42,.27,.14),.45,.06,True,ex,.002)
    pw=pale('pw');dk=oldwood('fr',dark=(.085,.040,.018),light=(.26,.135,.062),grey=.3)
    def put(o,m):setm(o,m);o.data.transform(Matrix.Translation(S.off[S.n]));S.hi.append(o)
    def board(n,W,H,lines):
        S.start(n);z0=2.55;b=[];k=3 if H>.45 else 2;h=(H-.07)/k
        for i in range(k):bx(b,(0,-.030,z0+.035+h*(i+.5)),(W-.06,h-.004,.030),(X,Z,Y),(0,.001,.001))
        S.self_(planks('b',b,rng),pw);b=[]
        for z in(z0+.022,z0+H-.022):bx(b,(0,-.036,z),(W,.044,.062),(X,Z,Y),(0,.001,.001))
        for s in(-1,1):bx(b,(s*(W/2-.022),-.036,z0+H/2),(H-.088,.044,.060),(Z,X,Y),(0,.001,.001))
        S.self_(planks('f',b,rng),dk)
        for t,sz,z,sp in lines:put(text(t,sz,'sign.ttf',(0,-.047,z0+z),.004,sp),lm)
    board('Cucina',2.5,.50,[('OSTERIA CON CUCINA',.205,.245,1.0),('VINO  ·  CUCINA  ·  RISTORO',.105,.105,1.05)])
    board('Osteria',1.7,.40,[('OSTERIA',.275,.105,1.12)])
    board('VinoCucina',2.1,.40,[('VINO E CUCINA',.245,.115,1.0)])
    board('Porto',2.5,.40,[('OSTERIA DEL PORTO',.232,.12,1.0)])
    def bracket():
        def rod(P,r,k=3):h=mk('h',*sweep(P,r,10)[:2]);l=mk('l',*sweep(P[::k]+([P[-1]] if (len(P)-1)%k else []),r*1.1,4)[:2]);S.add(l,h,ir)
        rod([Vector((0,-.83*t,3.03)) for t in np.linspace(0,1,4)],.012)
        P=[Vector((0,-.02-.60*t,2.63+.36*math.sin(t*math.pi/2))) for t in np.linspace(0,1,13)];rod(P,.009)
        def spiral(cy,cz,r,t0,t1,n=16):return[Vector((0,cy+r*(1-.055*k)*math.cos(t),cz+r*(1-.055*k)*math.sin(t))) for k,t in enumerate(np.linspace(t0,t1,n))]
        rod(spiral(-.17,2.905,.105,0,7.5),.0065,1);rod(spiral(-.80,3.03,.045,3.1,9.,12),.006,1)
        b=[];bx(b,(0,-.004,2.86),(.52,.05,.012),(Z,X,Y),(0,0,0));S.self_(planks('p',b,rng),ir)
        for y in(-.30,-.66):rod([Vector((0,y,3.02)),Vector((.008,y,2.985)),Vector((-.008,y,2.955)),Vector((0,y,2.92))],.004)
    def outl(n,pts,th,m,frame=True):
        """a sign cut to an outline (y,z) hanging across the street, lettered on both sides"""
        N=len(pts);vs=[(s*th/2,y,z) for s in(-1,1) for y,z in pts];fs=[tuple(range(N)),tuple(range(N,2*N))[::-1]]+[(i,i+N,(i+1)%N+N,(i+1)%N) for i in range(N)]
        o=mk(n,vs,fs,smooth=False);bm=bmesh.new();bm.from_mesh(o.data);v=bm.calc_volume(signed=True);bm.free()
        if v<0:o.data.flip_normals()
        setattr_(o,'loc',np.array([(vs[i][2],vs[i][1],vs[i][0]) for f in o.data.polygons for i in f.vertices],np.float32));setattr_(o,'pid',np.full(len(o.data.loops),.3));S.self_(o,m)
        if frame:
            P=[Vector((0,y,z)) for y,z in pts];h=mk('h',*sweep(P,.013,8,True)[:2]);l=None
            for v in h.data.vertices:v.co.x*=1.7
            setattr_(h,'loc',np.zeros((len(h.data.loops),3)));setattr_(h,'pid',np.zeros(len(h.data.loops)));put(h,dk)
    def both(o,m):
        """lettering made on the wall plane, turned to face both ways along the street"""
        for a in(90,-90):
            q=dup(o);q.data.transform(Matrix.Translation((0,-.48,0))@Matrix.Rotation(math.radians(a),4,'Z'));put(q,m)
        bpy.data.objects.remove(o)
    cy=-.48
    S.start('Grapes');bracket();sh=[(-.235,2.92),(-.12,2.905),(0,2.93),(.12,2.905),(.235,2.92),(.245,2.70),(.21,2.52),(.13,2.38),(0,2.295),(-.13,2.38),(-.21,2.52),(-.245,2.70)];outl('s',[(cy+a,z) for a,z in sh],.030,pw)
    both(text('OSTERIA',.098,'sign.ttf',(0,-.014,2.775),.006),lm)
    gm=Mt('gr');i=gm.nd('ShaderNodeNewGeometry').outputs['Random Per Island'];gm=gm.done(gm.ao(gm.mix(i,(.075,.018,.085),(.18,.05,.16)),.03,.3),None,rough=.4);s=Mt('lv');lv=s.done(s.ao(s.mix(s.mp(s.n(40,3),.3,.7),(.05,.11,.02),(.14,.22,.05)),.03,.3),None,rough=.6)
    gs=[]
    for r in range(6):
        for c in range(6-r):
            bpy.ops.mesh.primitive_uv_sphere_add(segments=14,ring_count=8,radius=.0235,location=((c-(5-r)/2)*.036+rng.uniform(-.004,.004),-.012,2.605-r*.036));o=bpy.context.object;bpy.ops.object.transform_apply();act(o);bpy.ops.object.shade_smooth();gs.append(o)
    both(join(gs,'g'),gm)
    def leafpoly(x,z,sz,a):
        pts=[]
        for t in np.linspace(0,2*math.pi,30,endpoint=False):
            r=sz*(.62+.38*abs(math.cos(t*2.5)));pts.append((x+r*math.cos(t+a),-.017,z+r*math.sin(t+a)))
        n=len(pts);vs=pts+[(p[0],-.026,p[2]) for p in pts]+[(x,-.032,z)];return mk('lf',vs,[(k,(k+1)%n,n+(k+1)%n,n+k) for k in range(n)]+[(n+k,n+(k+1)%n,2*n) for k in range(n)])
    both(join([leafpoly(-.085,2.655,.062,.3),leafpoly(.080,2.66,.066,1.)],'l'),lv)
    S.start('Oval');bracket();outl('s',[(cy+.285*math.cos(a),2.70+.215*math.sin(a)) for a in np.arange(20)*2*np.pi/20],.030,pw);both(text('OSTERIA',.118,'sign.ttf',(0,-.014,2.665),.006),lm)
    S.start('Board');bracket();outl('s',[(cy-.215,2.93),(cy+.215,2.93),(cy+.215,2.42),(cy-.215,2.42)],.030,pw);both(text('VINO',.150,'sign.ttf',(0,-.014,2.785),.006),lm)
    jg=lathe('j',smooth(dens([(r*.95,z*.95) for r,z in JUG],50),3),40,cap=True);move(jg,(0,0,2.505));jh=mk('jh',*sweep([(.045,0,2.70),(.10,0,2.69),(.115,0,2.63),(.080,0,2.57)],.010,8)[:2])
    for v in jg.data.vertices:v.co.y*=.35
    for v in jh.data.vertices:v.co.y*=.35
    both(join([jg,jh],'j'),clay())
    P=S.bake('OstSigns','OsteriaSigns',1024,extr=.016,margin=.003,spp=4,q=92,ang=50,ground=False)
    # nobody sees the backs of the wall boards
    for k in('Cucina','Osteria','VinoCucina','Porto'):
        o=P[k];P[k]=split(o,k,{p.index for p in o.data.polygons if not(p.normal.y>.9)});bpy.data.objects.remove(o)
    ds=empty
    for k,v in P.items():v.name=v.data.name=k+'_mesh'
    print('SIGNS',{k:tris(v) for k,v in P.items()})
    finish([empty(k,[P[k]]) for k in('Cucina','Osteria','VinoCucina','Porto')],OUT+'osteria_board.glb');finish([empty(k+'',[P[k]]) for k in('Grapes','Oval','Board')],OUT+'osteria_sign.glb')
SP=1.95
def arch(a,r):return(r*math.cos(a),SP+r*math.sin(a))
def room():
    """a small lamp-lit cellar room, photographed once for the open doors"""
    bpy.ops.wm.open_mainfile(filepath=os.path.abspath('furn.blend'));keep={}
    s=bpy.context.scene
    for o in list(bpy.data.objects):
        if o.type!='MESH':bpy.data.objects.remove(o)
        else:o.hide_render=True
    def use(n,loc,rot=0,k=1.):
        q=dup(bpy.data.objects[n],False);q.hide_render=False;q.location=loc;q.rotation_euler=(0,0,rot);q.scale=(k,)*3;return q
    pl=Mt('pl');c=pl.mix(pl.mp(pl.n(3,5,.7),.35,.7),(.36,.22,.11),(.60,.42,.24));pw=pl.done(c,pl.n(20,4),.02,.95)
    b=mk('bw',[(-2,3.2,0),(2,3.2,0),(2,3.2,6),(-2,3.2,6)],[(0,1,2,3)]);setm(b,pw);b=mk('sw',[(-1.6,0,0),(-1.6,3.2,0),(-1.6,3.2,6),(-1.6,0,6),(1.6,0,0),(1.6,3.2,0),(1.6,3.2,6),(1.6,0,6)],[(0,1,2,3),(7,6,5,4)]);setm(b,pw)
    fl=Mt('fl');b=mk('fl',[(-2,0,0),(2,0,0),(2,3.3,0),(-2,3.3,0)],[(0,1,2,3)]);setm(b,fl.done(fl.mix(fl.mp(fl.n(4,4),.3,.7),(.13,.075,.045),(.27,.17,.10)),None))
    use('Table',(.25,1.25,0),.25);use('Demijohns',(-.95,.9,0),.5);use('Crate',(-.55,2.95,1.22),0);use('Crate',(.35,2.95,1.22),.1)
    b=[];rng=random.Random(1);bx(b,(0,2.98,1.2),(2.6,.36,.04));o=planks('sf',b,rng);setm(o,oldwood())
    bar=[o for o in bpy.data.objects if o.name.startswith('BarrelTable')][0]
    for x in(-1.,-.3,.45):use(bar.name,(x,2.7,0),x)
    for x,y,z,e in((.15,1.0,2.3,46),(-.9,2.2,2.6,30),(.6,-.2,1.2,14)):l=bpy.data.lights.new('p','POINT');l.energy=e;l.color=(1,.62,.28);l.shadow_soft_size=.08;q=bpy.data.objects.new('p',l);q.location=(x,y,z);coll().link(q)
    bpy.context.scene.world.node_tree.nodes['Background'].inputs[1].default_value=.02 if 'Background' in bpy.context.scene.world.node_tree.nodes else 0
    for o in list(bpy.data.objects):
        if o.type=='LIGHT' and o.data.type=='SUN':bpy.data.objects.remove(o)
    s.view_settings.view_transform='AgX';cam((0,-2.6,1.55),(0,1,1.27),50);c=s.camera;c.data.sensor_fit='VERTICAL';c.data.sensor_height=24;c.rotation_euler=(math.radians(90),0,0);d=2.6;c.data.lens=24*d/2.75;c.location.z=1.34
    s.render.film_transparent=False;s.render.image_settings.color_mode='RGB';render('tex/room.png',320,576,64)
    im=cv2.imread('tex/room.png');h=576;y=np.linspace(0,1,h)[:,None,None];im=im*(.80+.2*y);cv2.imwrite('tex/OstRoom.jpg',im,[1,88])
def doors():
    room();reset();rng=random.Random(4);S=Set();ir=iron();st=stone('ds',.035,.4,.5,.10,None,.0045);ow=oldwood('dw',dark=(.105,.050,.022),light=(.33,.175,.080),grey=.35)
    def add(o):S.add(o,stonehi(o),st)
    def pr(xz,y0,y1,n='q'):return hexa(n,[(x,y,z) for y in(y1,) for x,z in xz]+[(x,y0,z) for x,z in xz]) # front y0
    S.start('Frame');z=-.02;hs=[.42,.36,.44,.34,.41]
    for s in(-1,1):
        z=-.02
        for i,h in enumerate(hs):
            w=.335 if (i+(s>0))%2 else .245;x0,x1=sorted((s*.60,s*(.60+w)));g=.004;y=-.14+rng.uniform(-.008,.008);o=pr([(x0,z+g),(x1,z+g),(x1,z+h-g),(x0,z+h-g)],y,0);fixn(o);add(o);z+=h
    n=9
    for i in range(n):
        a0,a1=math.pi*i/n+.006,math.pi*(i+1)/n-.006;R=.60+(.30 if i%2 else .255)+(.05 if i==n//2 else 0);y=-.14+rng.uniform(-.008,.008)-(.02 if i==n//2 else 0);o=pr([arch(a0,.60),arch(a0,R),arch(a1,R),arch(a1,.60)],y,0);fixn(o);add(o)
    o=pr([(-.90,-.25),(.90,-.25),(.90,.03),(-.90,.03)],-.44,0);fixn(o);add(o)
    # one leaf, seen from both sides; its hinge is at the jamb
    S.start('Leaf');W=.595;ys=(-.085,-.045)
    def topz(x):return SP+math.sqrt(max(0,.594**2-(.60-x)**2))   # x from the hinge
    def leaf(xa,xb,seg,y0,y1,n):
        xs=np.linspace(xa,xb,seg+1);ring=[(xb,.035),(xa,.035)]+[(x,topz(x)) for x in xs];N=len(ring);vs=[(x,y0,z) for x,z in ring]+[(x,y1,z) for x,z in ring];fs=[tuple(range(N)),tuple(range(N,2*N))[::-1]]+[(i,i+N,(i+1)%N+N,(i+1)%N) for i in range(N)]
        o=mk(n,vs,fs,smooth=False);fixn(o);L=[(vs[i][2]+xa*9,vs[i][0]+xa*5,vs[i][1]) for f in o.data.polygons for i in f.vertices];setattr_(o,'loc',np.array(L,np.float32));setattr_(o,'pid',np.full(len(L),rng.random()));return o
    lo=leaf(.004,W,6,*ys,'lf');pk=[]
    for i in range(4):x0=.004+i*(W-.004)/4;pk.append(leaf(x0+.0022,x0+(W-.004)/4-.0022,4,ys[0]+rng.uniform(-.002,.002),ys[1],'pk'))
    hi=join(pk,'pk');S.add(lo,hi,ow)
    def ironbit(c,s):
        b=[];bx(b,c,s,j=(0,0,0));o=planks('i',b,rng);setm(o,ir);o.data.transform(Matrix.Translation(S.off[S.n]));S.hi.append(o)
    for zz in(.42,1.62):
        ironbit((.24,ys[0]-.003,zz),(.46,.010,.048))
        for x in(.06,.20,.34,.44):ironbit((x,ys[0]-.010,zz),(.018,.008,.018))
    for zz in(.30,1.12,1.86):
        b=[];bx(b,(.30,ys[1]+.009,zz),(.52,.10,.020),(X,Z,Y),(0,.001,.001));o=planks('br',b,rng);setm(o,ow);o.data.transform(Matrix.Translation(S.off[S.n]));S.hi.append(o)
    ring=[Vector((.535+.045*math.cos(a),ys[0]-.012,1.02+.045*math.sin(a))) for a in np.arange(20)*2*np.pi/20];h=mk('r',*sweep(ring,.008,8,True)[:2]);l=mk('rl',*sweep(ring[::3],.009,3,True)[:2]);S.add(l,h,ir);ironbit((.535,ys[0]-.004,1.07),(.05,.010,.07))
    P=S.bake('OstDoor','OsteriaDoor',1024,extr=.022,margin=.004,spp=5,q=90,ang=50)
    rm=imat('OsteriaRoom','tex/OstRoom.jpg',rv=.95);t=rm.node_tree;p=t.nodes['Principled BSDF'];im=[q for q in t.nodes if q.type=='TEX_IMAGE'][0];t.links.new(im.outputs[0],p.inputs['Emission Color']);p.inputs['Emission Strength'].default_value=.30
    a=[math.pi*k/12 for k in range(13)];ring=[(-.61,.03),(.61,.03)]+[arch(q,.61) for q in a];pic=mk('room',[(x,-.012,z) for x,z in ring],[tuple(range(len(ring)))],[((x+.61*1.25)/(1.22*1.25),(z-.0)/2.75) for x,z in ring],smooth=False);fixn(pic,Vector((0,-1,0)));setm(pic,rm)
    dk=mk('dark',[(x,-.040,z) for x,z in ring],[tuple(range(len(ring)))],smooth=False)
    def wide(o):
        for v in o.data.vertices:
            x,z=v.co.x,v.co.z
            if z>SP+1e-4:
                r=math.hypot(x,z-SP);k=(r*1.25 if r<.60 else r+.15)/max(r,1e-6);v.co.x=x*k;v.co.z=SP+(z-SP)*k
            else:v.co.x=x*1.25 if abs(x)<=.60 else x+math.copysign(.15,x)
        o.data.update();return o
    roots=[]
    bpy.data.objects.remove(dk)
    for nm,wd,op in(('Closed',0,0),('Open',0,1),('WideClosed',1,0),('WideOpen',1,1)):
        L=[]
        f=dup(P['Frame']);
        for s in(-1,1):
            q=dup(P['Leaf'])
            if wd:
                # widen in place first, then swing
                for v in q.data.vertices:
                    x=v.co.x-.60;z=v.co.z
                    if z>SP:r=math.hypot(x,z-SP);x*=1.25;z=SP+(z-SP)*1.25
                    else:x*=1.25
                    v.co.x=x+.75;v.co.z=z
            if s>0:
                for v in q.data.vertices:v.co.x*=-1
                q.data.flip_normals()
            hx=(.75 if wd else .60)*s
            m=Matrix.Translation((hx,-.06 if not op else -.135,0))@(Matrix.Rotation(math.radians(s*-(96 if s<0 else -101)*1 if 0 else (s*104)),4,'Z') if op else Matrix())@Matrix.Translation((0,.06 if not op else .065,0));q.data.transform(m);L.append(q)
        if wd:wide(f)
        pc=dup(pic)
        if wd:wide(pc)
        L.append(pc)
        o=join([f]+L,nm+'_mesh');roots.append(empty(nm,[o]));print(nm,tris(o),[tuple(round(c,2) for c in (min(v.co[k] for v in o.data.vertices),max(v.co[k] for v in o.data.vertices))) for k in range(3)])
    for o in list(P.values())+[pic]:bpy.data.objects.remove(o)
    finish(roots,OUT+'osteria_door.glb')
def fixn(o,want=None):
    bm=bmesh.new();bm.from_mesh(o.data)
    if want is None:bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    else:
        bm.normal_update()
        for f in bm.faces:
            if f.normal.dot(want)<0:f.normal_flip()
    bm.to_mesh(o.data);bm.free();o.data.update();return o
if __name__=='__main__':
    for w in which:print('##',w);globals()[w]()
