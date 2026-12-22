import sys,os,json,random;sys.path.insert(0,'/home/claude/w');os.chdir('/home/claude/w')
from hk.asm import *
import hk.old2
CELL2={'petA':(0,.5,.5,1),'petB':(.5,.5,1,1),'bay':(0,0,.5,.5),'lav':(.5,0,.75,.5),'ivy':(.75,0,1,.5)}
CELL1={'succ':(.5,.25,.75,.5),'yel':(.75,.25,1,.5),'basil':(.5,0,.75,.25),'whi':(.75,0,1,.25),'sheet':(0,0,.125,.25),'shirt':(.125,0,.25,.25),'trous':(.25,0,.375,.25),'towel':(.375,0,.5,.25)}
o3.CARD.update(CELL1);o3.CARD.update(CELL2)
def tex2():
    c=cv2.imread('tex/HouseParts2_c.jpg').astype(np.float32)/255;lin=c**2.2;mx=c.max(-1);sat=(mx-c.min(-1))/np.maximum(mx,.02);sat=cv2.GaussianBlur(sat,(0,0),.8);m=1-ss(.10,.26,sat);cv2.imwrite('tex/HousePaint2_mask.png',(m*255).astype(np.uint8));g=lin.mean(-1,keepdims=True)/.62
    for n,h in HUES.items():cv2.imwrite('tex/HousePaint2_%s.jpg'%n,(np.clip(lin*(1-m[...,None])+np.array(h[::-1],np.float32)*g*m[...,None],0,1)**(1/2.2)*255).astype(np.uint8),[1,91])
T=lambda x,y,z:Matrix.Translation((x,y,z))
class New2(New):
    def __init__(s):
        super().__init__();s.pm2={}
        with bpy.data.libraries.load(os.path.abspath('hk/house2.blend')) as (a,b):b.objects=[n for n in a.objects if '.' not in n and n not in('Camera','Sun')]
        s.m2=imat('HouseParts2','tex/HouseParts2_c.jpg',rough='tex/HouseParts2_r.jpg',normal='tex/HouseParts2_n.jpg');s.two=set()
        for o in b.objects:
            if o.type!='MESH' or not o.data.uv_layers:continue
            setm(o,s.m2);o.data.uv_layers[0].name='UVMap';n=o.name.split('.')[0];s.P[n]=o;s.two.add(n)
        s.cm1=s.cm;s.cm2=cardm();s.cm2.name='HouseCards2'
        for n in s.cm2.node_tree.nodes:
            if n.type=='TEX_IMAGE':n.image=img('tex/HouseCards2.png')
    def paint2(s,h):
        if h not in s.pm2:s.pm2[h]=imat('HousePaint2','tex/HousePaint2_%s.jpg'%h,rough='tex/HouseParts2_r.jpg',normal='tex/HouseParts2_n.jpg')
        return s.pm2[h]
    def cut(s,o,f):
        ks={p.index for p in o.data.polygons if f(p.center)};q=split(o,o.name,ks);bpy.data.objects.remove(o);return q
    def archdoor(s,h):return s.joinn([s.put('ArchDoor',None,s.paint2(h)),s.put('ArchStone')],'house_arch_door')
    def shop(s,h):return s.joinn([s.put('Shop',None,s.paint2(h)),s.put('ShopStone')],'house_shop')
    def boat(s,h):return s.joinn([s.put('Boat',None,s.paint2(h)),s.put('BoatStone')],'house_boat_store')
    def small(s):return s.joinn([s.put('SmallWin'),s.put('SmallStone')],'house_small_window')
    def richwin(s):return s.joinn([s.put('Win'),s.cut(s.put('WinStone'),lambda c:c.z<1.6),s.put('Pediment')],'house_window_rich')
    def poorwin(s):return s.joinn([s.put('Win'),s.cut(s.put('WinStone'),lambda c:c.z<.007),s.put('Lintel',T(0,0,1.60))],'house_window_poor')
    def richdoor(s,h):return s.joinn([s.put('Door',None,s.paint(h)),s.put('DoorStone'),s.put('RichDoor')],'house_door_rich')
    def poordoor(s,h):return s.joinn([s.put('PlankDoor',None,s.paint2(h)),s.cut(s.put('DoorStone'),lambda c:c.z<=.1501),s.put('Lintel',T(0,0,2.60))],'house_door_poor')
    def closed(s,h):return s.joinn([s.put('Leaf',Matrix.Diagonal((g,1,1,1))@T(.498,.04,.008)@Matrix.Diagonal((-.880,1,.995,1)),s.paint(h)) for g in(1,-1)],'house_shutters_closed')
    def planksh(s,h):return s.joinn([s.put('PlankLeaf',Matrix.Diagonal((g,1,1,1))@T(.52,-.045,0)@Matrix.Rotation(-math.radians(a),4,'Z'),s.paint2(h)) for g,a in((1,3),(-1,6))],'house_shutters_plank')
    def shortsh(s,h):
        o=s.shutters(h);o.data.transform(Matrix.Diagonal((1,1,.75,1)));o.name='house_shutters_small';return o
    # ---------- plants
    def K(s,sd):s.k=s.kit(sd);s.L=[];return s.k
    def c(s,nm,*a):s.k.cm=s.cm2 if nm in CELL2 else s.cm1;return s.k.card(nm,*a)
    def fin(s,name):
        for o in s.k.out:o.data.uv_layers[0].name='UVMap'
        return s.joinn(s.L+s.k.out,name)
    def tuft(s,nm,x,y,z,w,h,n=1,t=1.,rot=None):
        a=s.k.r.uniform(0,3.1) if rot is None else rot
        for q in range(2):b=a+q*1.571;s.c(nm,(x,y,z+h),(math.cos(b),math.sin(b),0),(0,0,-1),w,h,.02,n,t)
    def pot(s,k,x,y,z,sc=1.,plant=None,pw=.4,ph=.4):
        s.L.append(s.put(k,T(x,y,z)@Matrix.Rotation(s.k.r.uniform(0,6),4,'Z')@Matrix.Diagonal((sc,)*3+(1,))));top={'Pot':.27,'Urn':.55,'Bowl':.11}[k]*sc
        if plant:s.tuft(plant,x,y,z+top-.02,pw,ph)
    def row(s,st,x0,x1,y,z,front=True):
        """plants along a box from x0 to x1; z is the soil"""
        r=s.k.r;n=max(2,round((x1-x0)/.30));dx=(x1-x0)/n
        A,Bk={'Trailing':('petA','petB'),'Mixed':('gerA','ivy'),'Herbs':('lav','basil'),'Geranium':('gerA','gerB')}[st]
        for i in range(n):
            x=x0+dx*(i+.5);nm=A
            if st=='Mixed':nm=('gerA','whi','gerA','yel')[i%4]
            if st=='Herbs':nm='lav' if i%2 else 'basil'
            h=r.uniform(.34,.42) if nm!='basil' else .28;w=dx*1.35 if nm not in('lav',) else .24
            s.c(nm,(x,y+.05,z+h-.03),(1,r.uniform(-.25,.25),0),(0,-.10,-1),w,h,.05,2,.85);s.c(nm,(x+r.uniform(-.05,.05),y-.13,z+h*.82),(1 if i%2 else -1,r.uniform(-.3,.3),0),(0,.33,-1),w,h*.85,.05,2,1.)
        if st=='Trailing' or st=='Geranium':
            for i in range(n):
                x=x0+dx*(i+.5);h=r.uniform(.34,.52) if st=='Trailing' else r.uniform(.25,.35);g=1 if i%2 else -1;s.c(Bk,(x,y-.105,z+.035),(g,0,0),(0,-.09,-1),dx*1.3,h,-.05*g,2,1.)
        elif st=='Mixed':
            for x in(x0+.18*(x1-x0),x1-.12):s.c('ivy',(x,y-.105,z+.03),(1,0,0),(0,-.06,-1),.24,.48,-.04,2,1.)
    def winbox(s,st,sd=2):
        s.K(sd);s.L=[s.put('Box',T(0,-.205,-.012))]
        for x in(-.32,.32):s.L+=[s.strut((x,-.02,-.018),(x,-.315,-.018)),s.strut((x,-.02,-.19),(x,-.27,-.022))]
        s.row(st,-.45,.45,-.205,.175);return s.fin('house_window_box_'+st.lower())
    def sill(s,v):
        s.K(3+v);r=s.k.r;L=[('Pot',.55,'gerA',.27,.28),('Pot',.45,'basil',.22,.20),('Bowl',.7,'yel',.24,.22),('Pot',.42,'succ',.22,.20)] if v==0 else [('Bowl',.75,'yel',.26,.24),('Pot',.50,'gerA',.26,.27),('Pot',.55,'lav',.20,.42),('Bowl',.6,'succ',.22,.20)]
        for i,(k,sc,p,w,h) in enumerate(L):s.pot(k,-.36+i*.24+r.uniform(-.02,.02),.045,.006,sc,p,w,h)
        return s.fin('house_sill_pots')
    def rail(s,p,q=None,k=1.):
        return super().rail(p,q,k)
    def railbox(s,st,sd=4):
        s.K(sd);z=.86
        for x in(-.52,.52):
            s.L.append(s.put('Box',T(x,-.895,z)@Matrix.Diagonal((1.02,.85,.9,1))))
            for e in(-.3,.3):s.L.append(s.strut((x+e,-.78,z-.004),(x+e,-.99,z-.004)))
        s.row(st,-1.0,1.0,-.895,z+.165);return s.fin('house_rail_boxes_'+st.lower())
    def balpots(s,sd=7):
        s.K(sd);z=.05
        for k,x,y,sc,p,w,h in(('Pot',-.86,-.28,.95,None,0,0),('Pot',.86,-.30,.8,'gerA',.42,.42),('Bowl',.62,-.52,.95,'succ',.30,.27),('Pot',-.60,-.50,.6,'whi',.32,.30),('Urn',.88,-.60,.42,'lav',.26,.50)):s.pot(k,x,y,z,sc,p,w,h)
        s.tree(-.86,-.28,z+.25,.62,.40);return s.fin('house_balcony_pots')
    def tree(s,x,y,z,h,d):
        s.L.append(s.put('Bar',T(x,y,z)@Matrix.Diagonal((1.6,1.6,h,1)),None,.8));ct=Vector((x,y,z+h+d*.18));r=s.k.r
        for i in range(10):
            zz=1-2*(i+.5)/10;a=i*2.4;n=Vector((math.sqrt(1-zz*zz)*math.cos(a),math.sqrt(1-zz*zz)*math.sin(a),zz*.9)).normalized();u=n.cross(Vector((0,0,1)));u=u.normalized() if u.length>.1 else Vector((1,0,0));dn=-(u.cross(n)).normalized();dn=dn if dn.z<0 or abs(n.z)>.9 else -dn
            if u.cross(dn).dot(n)<0:u=-u
            w=d*.92;s.c('bay',ct+n*d*.22-dn*w/2,u,dn,w,w,.05,1,1.0+.35*max(0,n.z))
    def doorstep(s,k,sd=5):
        s.K(sd)
        if k=='Pair':
            for g in(-1,1):s.pot('Pot',g*1.02,-.22,0,1.15);[s.tuft('gerA',g*1.02+dx,-.22+dy,.30,.50,.48) for dx,dy in((-.06,-.05),(.07,.04))]
        if k=='Bay':
            for g in(-1,1):s.pot('Pot',g*1.04,-.24,0,1.2);s.tree(g*1.04,-.24,.32,.62,.52)
        if k=='Jumble':
            s.pot('Urn',-1.12,-.24,0,.95);[s.tuft('petA',-1.12+dx,-.24+dy,.50,.50,.42) for dx,dy in((-.05,-.05),(.06,.04))]
            for pk,x,y,sc,p,w,h in(('Pot',-1.42,-.20,.7,'basil',.34,.30),('Bowl',-.98,-.62,1.,'yel',.34,.30),('Pot',1.05,-.22,.95,'gerA',.46,.44),('Pot',1.36,-.20,.75,'lav',.28,.52),('Bowl',1.18,-.58,1.05,'succ',.34,.32),('Pot',1.45,-.50,.5,'whi',.28,.27)):s.pot(pk,x,y,0,sc,p,w,h)
        return s.fin('house_doorstep_'+k.lower())
    def wallpot(s,p='gerA'):
        s.K(9);s.pot('Pot',0,-.15,0,.75);s.tuft('basil' if p=='ivy' else p,0,-.15,.18,.36,.34 if p!='ivy' else .22);s.c('gerB' if p=='gerA' else 'petB' if p=='petA' else 'ivy',(0,-.29,.22),(1,0,0),(0,-.05,-1),.26,.36,-.03,2);s.L+=[s.strut((0,-.01,.12),(0,-.03,.121)),s.rail((-.10,-.012,.14),(.10,-.012,.14),.6)];return s.fin('house_wall_pot')
    def washing(s):
        s.K(2);sag=lambda x:-.05*(1-(x/1.2)**2);y=-.24;xs=np.linspace(-1.2,1.2,7);s.L+=[s.strut((a,y,sag(a)),(b,y,sag(b)),.45) for a,b in zip(xs,xs[1:])]
        for x in(-1.2,1.2):s.L.append(s.strut((x,0,.02),(x,y-.02,0),.9))
        for nm,x,w,h in(('sheet',-.86,.56,.80),('shirt',-.33,.46,.62),('trous',.17,.40,.70),('towel',.60,.36,.56),('shirt',1.0,.34,.46)):s.c(nm,(x,y,sag(x)+.01),(1,s.k.r.uniform(-.06,.06),0),(0,s.k.r.uniform(-.08,.08),-1),w,h,.05,3)
        return s.fin('house_washing')
    # ---------- corners and long trims
    def corner(s,h,z0=.60,cap=True):
        L=[];z=z0;i=0
        while z<h-.10:
            n=('QuoinL','QuoinS','QuoinM','QuoinN')[i%4];hh=min(.41,h-z);L.append(s.put(n,T(0,0,z)@Matrix.Diagonal((1,1,hh/.41,1))));z+=hh;i+=1
        if z0>0:L.append(s.put('QuoinL',Matrix.Diagonal((.92,1.4,z0/.41,1))@T(.012,-.012,0)))
        return s.joinn(L,'house_corner')
    def lamp(s):return s.joinn([s.put('Lamp')],'house_lamp')
    def pipe(s,h):
        n=round(h/1.4);L=[s.put('Pipe',T(0,-.09,.12+i*(h-.12)/n)@Matrix.Diagonal((1,1,(h-.12)/n/1.4,1))) for i in range(n)];L.append(s.put('Pipe',T(0,-.09,.14)@Matrix.Rotation(math.radians(40),4,'X')@T(0,0,-.2)@Matrix.Diagonal((1,1,.143,1))));return s.joinn(L,'house_drainpipe')
def tcount(o):return tris(o),len(o.data.materials)

def oget(f,n,x,z,y=0,rot=0):
    L=get(f,n,(0,0,0));M=T(x,y,z)@Matrix.Rotation(math.radians(rot),4,'Z')
    for o in L:o.matrix_world=M@o.matrix_world
    return L
OC=[]
def O(f,n,x,z,**k):
    L=oget(f,n,x,z,**k)
    for o in L:
        o.data.calc_loop_triangles();ms=[o.data.materials[q.material_index].name.split('.')[0] for q in o.data.loop_triangles];OC.append((sum(m!='Plaster' for m in ms),len(set(ms)-{'Plaster'})))
    return L
PP='props/plants/'
def corners_plain():
    for x,r in((2.7,0),(-2.7,-90)):
        for f,z in(('corner_90_ground',0),('corner_90_upper',3.3)):oget(f,['Corner'],x,z,rot=r)
def old_rich():
    O('archdoor_2400_ground',['Wall','Surround','Plinth'],-1.2,0);O('shop_2400_ground',['Wall','Surround'],1.2,0);O('balcony_2400_upper',['Wall','Balcony','Surround'],-1.2,3.3);O('shutter_1050x2300',['ShutL_Open','ShutR_Open'],-1.2,3.35);O(PP+'balcony_rail_boxes',['Rail2200_Trailing'],-1.2,3.3);O('window_2400_upper',['Wall','Surround'],1.2,3.3);O('shutter_1000x1600',['ShutL_Open','ShutR_Open'],1.2,4.15);O(PP+'windowbox_flowers',['Box1000_Geranium'],1.2,4.15);O(PP+'doorstep_pots',['Wide_Bay'],-1.2,0)
    for x,r in((2.7,0),(-2.7,-90)):O('corner_90_ground',['Corner','Quoins','Plinth','String'],x,0,rot=r);O('corner_90_upper',['Corner','Quoins','CorniceRich'],x,3.3,rot=r)
    for x in(-1.2,1.2):O('trim_2400',['String'],x,3.3);O('trim_2400',['CorniceRich'],x,6.25)
    O('walllamp',['Lamp'],0,2.35)
def new_rich(N,h='green',dh='brown',sh='brown'):
    R=[];A=lambda o,x,z:(o.data.transform(T(x,0,z)),R.append(o));plaster('archdoor_2400_ground',(-1.2,0,0));plaster('shop_2400_ground',(1.2,0,0));plaster('balcony_2400_upper',(-1.2,0,3.3));plaster('window_2400_upper',(1.2,0,3.3));corners_plain()
    A(N.archdoor(dh),-1.2,0);A(N.shop(sh),1.2,0);A(N.balcdoor(),-1.2,3.3);A(N.balcony(),-1.2,3.3);A(N.shutters(h,True),-1.2,3.35);A(N.railbox('Trailing'),-1.2,3.3);A(N.window(),1.2,4.15);A(N.shutters(h),1.2,4.15);A(N.box(),1.2,4.15);A(N.doorstep('Bay'),-1.2,0)
    for x,r in((2.7,0),(-2.7,-90)):
        c=N.corner(6.25-.42);c.data.transform(T(x,0,0)@Matrix.Rotation(math.radians(r),4,'Z'));R.append(c)
    R+=trims(N,6.25,True);A(N.lamp(),0,2.35);return R
def trims(N,top,pl):
    R=[]
    for n,z in(('Cornice',top-.42),('Band',3.24)):
        for x0,x1,rot in((-2.7,0,0),(0,2.7,0),(0,.3,90),(0,.3,-90)):
            o=N.put(n)
            for v in o.data.vertices:
                t=(v.co.x+1.2)/2.4;q=x0+(x1-x0)*t;d=-v.co.y
                if rot==0:q+=(d if x1==2.7 and t>.5 else 0)-(d if x0==-2.7 and t<.5 else 0)
                elif rot==90:q-=d if t<.5 else 0           # right side: runs back from the front corner
                else:q=-(x0+(x1-x0)*(1-t))+(d if t>.5 else 0)
                v.co.x=q
            M=T(0,0,z) if rot==0 else(T(2.7,0,z)@Matrix.Rotation(math.radians(90),4,'Z') if rot==90 else T(-2.7,0,z)@Matrix.Rotation(math.radians(-90),4,'Z'));o.data.transform(M);o.data.update();R.append(o)
    return R
def old_poor():
    O('door_2400_ground',['Wall','SurroundPoor'],-1.2,0);O(PP+'doorstep_pots',['Narrow_Jumble'],-1.2,0);O('windowsmall_2400_ground' if 0 else 'window_2400_ground',['Wall','SurroundPoor'],1.2,0);O('shutter_1000x1600',['ShutL_Open_Poor','ShutR_Open_Poor'],1.2,1.0);O(PP+'windowbox_flowers',['Box1000_Herbs'],1.2,1.0);O('window_2400_upper',['Wall','SurroundPoor'],-1.2,3.3);O('shutter_1000x1600',['ShutL_Open_Poor','ShutR_Open_Poor'],-1.2,4.15);O(PP+'sill_pots',['Sill1000_B'],-1.2,4.15);O('window_2400_upper',['Wall','SurroundPoor'],1.2,3.3);O('shutter_1000x1600',['ShutL_Open_Poor','ShutR_Open_Poor'],1.2,4.15);O(PP+'windowbox_flowers',['Box1000_Mixed'],1.2,4.15);O('washing',['LineA'],0,3.95);O('walllamp',['Lamp'],0,2.35)
    for f,z,n in(('PipeGround',0,0),('PipeUpperTop',3.3,0)):O('drainpipe',[f],2.55,z)
    for x,r in((2.7,0),(-2.7,-90)):O('corner_90_ground',['Corner'],x,0,rot=r);O('corner_90_upper',['Corner'],x,3.3,rot=r)
def new_poor(N,h='green',dh='brown'):
    R=[];A=lambda o,x,z:(o.data.transform(T(x,0,z)),R.append(o));plaster('door_2400_ground',(-1.2,0,0));plaster('window_2400_ground',(1.2,0,0));plaster('window_2400_upper',(-1.2,0,3.3));plaster('window_2400_upper',(1.2,0,3.3));corners_plain()
    A(N.poordoor(dh),-1.2,0);A(N.doorstep('Jumble'),-1.2,0)
    for x,z in((1.2,1.0),(-1.2,4.15),(1.2,4.15)):A(N.poorwin(),x,z);A(N.planksh(h),x,z)
    A(N.winbox('Herbs'),1.2,1.0);A(N.winbox('Mixed'),1.2,4.15);A(N.sill(1),-1.2,4.15);A(N.washing(),0,3.95);A(N.lamp(),0,2.35);A(N.pipe(6.2),2.55,0);return R
