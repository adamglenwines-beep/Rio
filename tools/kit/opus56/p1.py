from o2 import *
def main():
    reset();rng=random.Random(8);S=Set();ir=iron();ow=oldwood(dark=(.12,.062,.028),light=(.36,.205,.10),grey=.45)
    def green(n,a=(.018,.085,.045),b=(.040,.150,.080)):
        def ex(s,c,h,d):
            w=s.add(s.mp(d['blot'],.35,.7,0,.5),s.mp(d['gr'],.35,.75,0,.6),s.mul(d['e'],.7));pm=s.mp(w,.66,.98,.97,.05);return s.mix(pm,c,s.mix(s.mp(d['blot'],.3,.7),a,b)),h
        return wood(n,(.20,.115,.055),(.50,.335,.19),.5,.05,True,ex,.0016)
    gr=green('gr')
    def hi(o,m):
        if m:setm(o,m)
        o.data.transform(Matrix.Translation(S.off[S.n]));S.hi.append(o)
    def slab(w,h,t,m,x0=None):o=planks('l',[((0,-t/2,h/2),(h,w,t),(Z,X,Y),0,0,0)],rng,9);return o
    # louvred shutter
    S.start('Shutter');W,H,T=.50,1.30,.040;b=[]
    for s in(-1,1):bx(b,(s*(W/2-.030),-T/2,H/2),(H,.06,T),(Z,X,Y),(0,.0005,.0005))
    for z in(.035,H/2,H-.035):bx(b,(0,-T/2,z),(W-.12,.07,T-.004),(X,Z,Y),(0,.0005,.0005))
    a=math.radians(38);u=Vector((0,-math.sin(a),-math.cos(a)))
    for k in range(2):
        z0=.07+k*(H/2-.0);n=13
        for i in range(n):bx(b,(0,-T/2,z0+.022+(H/2-.115)*i/(n-1)+.0),(W-.12,.050,.007),(X,tuple(u),tuple(Vector(X).cross(u))),(0,.0004,.0004))
    hi(planks('sh',b,rng),gr);S.lo.append((S.n,(lambda o:(o.data.transform(Matrix.Translation(S.off[S.n])),o)[1])(slab(W,H,T,None))))
    b=[]
    for z in(.20,H-.20):bx(b,(-W/2+.09,-T-.002,z),(.20,.030,.006),j=(0,0,0))
    hi(planks('hg',b,rng),ir)
    # window with small panes and curtains
    S.start('Window');W,H=1.0,1.30;b=[]
    for s in(-1,1):bx(b,(s*(W/2-.03),-.035,H/2),(H,.06,.07),(Z,X,Y),(0,.0005,0))
    for z in(.03,H-.03):bx(b,(0,-.035,z),(W-.12,.06,.07),(X,Z,Y),(0,.0005,0))
    bx(b,(0,-.050,H/2),(H-.12,.085,.05),(Z,X,Y),(0,.0005,0))
    for s in(-1,1):
        bx(b,(s*.415,-.030,H/2),(H-.12,.045,.035),(Z,X,Y),(0,0,0))
        for q in(1,2):bx(b,(s*.235,-.030,.06+(H-.12)*q/3),(.34,.026,.030),(X,Z,Y),(0,0,0))
    def crm(n):
        def ex(s,c,h,d):pm=s.mp(s.add(s.mp(d['blot'],.4,.75,0,.6),s.mul(d['e'],.5)),.4,.8,.95,.2);return s.mix(pm,c,(.62,.55,.42)),h
        return wood(n,bev=True,aod=.05,extra=ex,bump=.0012)
    hi(planks('w',b,rng),crm('crm'));s=Mt('gl');n=s.n(2.2,3);gm=s.done(s.mix(s.mp(s.add(n,s.mul(s.sub(s.z,.65),.25)),.35,.7),(.012,.020,.030),(.075,.110,.140)),None,rough=.12);hi(mk('g',[(-.47,-.012,.05),(.47,-.012,.05),(.47,-.012,1.25),(-.47,-.012,1.25)],[(0,1,2,3)]),gm)
    s=Mt('cu');fo=s.n(1,2,.5,(26,1,1.2));cu=s.done(s.ao(s.mix(s.mp(fo,.3,.7),(.30,.27,.22),(.62,.58,.50)),.06,.3),fo,.03,.9)
    for sd in(-1,1):
        P=[[(sd*(.44-u*(.20-.09*math.sin(min(1,z/1.2)*math.pi)*1.)),-.014,.06+z) for u in(np.linspace(0,1,8) if sd<0 else np.linspace(1,0,8))] for z in np.linspace(0,1.18,20)];o=grid('c',np.array(P),closed=False);fixn(o,Vector((0,-1,0)));hi(o,cu)
    q=mk('q',[(-W/2,-.03,0),(W/2,-.03,0),(W/2,-.03,H),(-W/2,-.03,H)],[(0,1,2,3)],smooth=False);q.data.transform(Matrix.Translation(S.off[S.n]));S.lo.append((S.n,q))
    # small barred opening
    S.start('Bars');W,H=.70,.60;b=[]
    for i in range(4):bx(b,(-.24+i*.16,-.05,H/2),(H+.02,.018,.018),(Z,X,Y),(0,0,0))
    for z in(.2,.4):bx(b,(0,-.05,z),(W,.016,.022),(X,Z,Y),(0,0,0))
    hi(planks('b',b,rng),ir);s=Mt('dk');hi(mk('d',[(-.4,0,-.05),(.4,0,-.05),(.4,0,.65),(-.4,0,.65)],[(0,1,2,3)]),s.done(s.mix(s.mp(s.z,.6,0.),(.006,.005,.004),(.035,.027,.02)),None))
    q=mk('q',[(-W/2,-.03,0),(W/2,-.03,0),(W/2,-.03,H),(-W/2,-.03,H)],[(0,1,2,3)],smooth=False);q.data.transform(Matrix.Translation(S.off[S.n]));S.lo.append((S.n,q))
    # plank doors: a green pair, a stable gate, a loft leaf
    def pdoor(n,W,H,k,m,pair=False,brace=True):
        S.start(n);T=.05;b=[];w=W/k
        for i in range(k):bx(b,(-W/2+w*(i+.5),-T/2+rng.uniform(-.002,.002),H/2+rng.uniform(-.004,.004)),(H,w-.006,T),(Z,X,Y),(0,.0008,.001))
        hi(planks('p',b,rng,9),m);o=slab(W,H,T,None);o.data.transform(Matrix.Translation(S.off[S.n]));S.lo.append((S.n,o))
        for s in((-1,1) if pair else (-1,)):
            L=W/2 if pair else W;b=[];bw=[]
            for z in(H*.16,H*.84):
                bx(b,(s*(W/2-L*.40),-T-.004,z),(L*.78,.055,.010),j=(0,0,0))
                for q_ in(.08,.3,.5,.7):bx(b,(s*(W/2-L*q_),-T-.011,z),(.022,.008,.022),j=(0,0,0))
            if brace:
                x0,x1=s*(W/2-.06),s*(W/2-L+.08);p,q=Vector((x0,0,H*.21)),Vector((x1,0,H*.79));d=(q-p).normalized();bx(bw,tuple((p+q)/2+Vector((0,-T-.010,0))),((q-p).length,.095,.022),(tuple(d),Y,tuple(d.cross(Vector(Y)))) if 0 else (tuple(d),tuple(d.cross(Vector(Y))),Y),(0,.001,.001));hi(planks('z',bw,rng,9),m)
            hi(planks('i',b,rng),ir)
        if pair:
            b=[];bx(b,(0,-T-.012,H/2),(H-.02,.07,.024),(Z,X,Y),(0,.001,0));hi(planks('c',b,rng,9),m)
        x=.10 if pair else W/2-.12;ring=[Vector((x+.045*math.cos(a),-T-.022,H*.46+.045*math.sin(a))) for a in np.arange(20)*2*np.pi/20];hi(mk('r',*sweep(ring,.008,8,True)[:2]),ir)
    pdoor('DoorGreen',2.0,2.35,10,gr,True);pdoor('DoorWood',2.0,2.35,9,ow,True);pdoor('Gate',.98,1.20,5,ow);pdoor('Loft',.90,1.35,5,ow)
    P=S.bake('BldParts','BldParts',1024,extr=.05,margin=.004,spp=5,q=90,ang=60,ground=False)
    print('BP',{k:tris(v) for k,v in P.items()});bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('parts.blend'))
    x=-3.
    for n in P:P[n].location=(x,0,0);x+=1.1 if P[n].dimensions.x<1.2 else 1.7
    stage();cam((1.3,-7,1.8),(1.2,0,.9),42);render('p1.png',1500,600,24)
main()
