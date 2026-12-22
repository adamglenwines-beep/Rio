"""v1.311: makes the house kit's pieces from the baked parts, under the old names and sizes. The plaster of each old wall is kept as it was."""
import sys,os,json,struct,math;sys.path.insert(0,'/home/claude/w');os.chdir('/home/claude/w')
from hk.asm2 import *
from slim import rd
RK='/home/claude/rio/godot/kit/';import subprocess
OLD='/tmp/oldkit/';SLOT={}
TX={'HouseParts':('HouseParts',0),'HouseStone':('HouseParts',0),'HouseParts2':('HouseParts2',0),'HouseStone2':('HouseParts2',0),'HouseCards':('HouseCards',1),'HouseCards2':('HouseCards2',1)}
class B(New2):
    def __init__(s):
        super().__init__();s.M={}
    def mat(s,n):
        if n not in s.M:s.M[n]=bpy.data.materials.new(n)
        return s.M[n]
    # ---- one baked part, moved and coloured
    def p(s,n,mt=None,slot=None,f=None,keep=None):
        two=n in s.two;stone=n in('WinStone','DoorStone','Slab','Corbel','ArchStone','ShopStone','BoatStone','SmallStone','Pediment','RichDoor','Plinth','Cornice','Band','Step') or n.startswith('Quoin')
        sl=slot or ('HouseStone' if stone else 'HouseParts');o=s.put(n,None,s.mat(sl+('2' if two else '')))
        if keep:o=s.cut(o,keep)
        if f:
            for v in o.data.vertices:v.co=Vector(f(*v.co))
        if mt is not None:
            o.data.transform(mt)
            if mt.determinant()<0:o.data.flip_normals()
        if n in('Pipe','Gutter'):
            ca=o.data.color_attributes['Col'];ca.data.foreach_set('color',np.tile([.42,.40,.42,1],len(ca.data)).astype(np.float32))
        if n in('Door','PlankDoor','ArchDoor','Shop','Boat','Win','WinTall','SmallWin'):     # they stand deep in the wall: darker towards the head and sides, as the old pieces were
            me=o.data;ca=me.color_attributes['Col'];C_=np.zeros((len(ca.data),4),np.float32);C_[:,3]=1;xs=[v.co.x for v in me.vertices];zs=[v.co.z for v in me.vertices];hw=max(xs);z1=max(zs);k0,k1=(.58,.86) if 'in' not in n[:3] and n!='SmallWin' else (.80,1.)
            for l in me.loops:
                c=me.vertices[l.vertex_index].co;e=min(1,(hw-abs(c.x))/.45)*.5+min(1,max(0,(z1-c.z)/1.2))*.5;C_[l.index,:3]=k0+(k1-k0)*e
            ca.data.foreach_set('color',C_.ravel())
        if n=='Bar':
            ca=o.data.color_attributes['Col'];ca.data.foreach_set('color',np.tile([.55,.55,.55,1],len(ca.data)).astype(np.float32))
        o.data.update();return o
    def strut(s,p,q,k=1.):
        p,q=Vector(p),Vector(q);d=q-p;return s.p('Bar',T(*p)@d.to_track_quat('Z','Y').to_matrix().to_4x4()@Matrix.Diagonal((k,k,d.length,1)))
    def rail(s,p,q,k=1.):
        o=New.rail(s,p,q,k);setm(o,s.mat('HouseParts'));ca=o.data.color_attributes['Col'];ca.data.foreach_set('color',np.tile([.55,.55,.55,1],len(ca.data)).astype(np.float32));return o
    def fin(s,name):
        for o in s.k.out:
            o.data.uv_layers[0].name='UVMap';two=o.data.materials[0].name.startswith('HouseCards2') if o.data.materials else 0;setm(o,s.mat('HouseCards2' if two else 'HouseCards'))
        for o in s.L:
            if o.data.materials[0].name.split('.')[0] not in s.M or o.data.materials[0] is not s.M.get(o.data.materials[0].name):
                n=o.data.materials[0].name.split('.')[0];setm(o,s.mat(n))
        return s.joinn(s.L+s.k.out,name)
sg=lambda x:1 if x>0 else -1
def narrow(h0,h1,edge=.44):
    """bring the sides in (or out) without squashing the stones: beyond `edge` things move, inside it they scale"""
    d=h1-h0;return lambda x,y,z:(x+sg(x)*d if abs(x)>edge else x*(edge+d)/edge,y,z)
def comp(*fs):
    def g(x,y,z):
        for f in fs:x,y,z=f(x,y,z)
        return x,y,z
    return g
mv=lambda dx,dy,dz:(lambda x,y,z:(x+dx,y+dy,z+dz))
# ---------- strips (mouldings, foot course) laid from one point to another in plan, with the picture kept to scale
def strip(b,n,P0,P1,z0,sz=1.,sd=1.,t0=0.,t1=1.,sl=None):
    """P0(d), P1(d): plan points of the two ends at depth d"""
    o=b.p(n,slot=sl);me=o.data;uv=me.uv_layers[0].data
    for p in me.polygons:
        L=[(l,me.vertices[me.loops[l].vertex_index].co.copy()) for l in p.loop_indices];U={l:uv[l].uv.copy() for l,_ in L}
        for l,c in L:
            m=[k for k,q in L if k!=l and abs(q.y-c.y)<1e-4 and abs(q.z-c.z)<1e-4 and abs(q.x-c.x)>.5]
            if not m:continue
            a,z=(l,m[0]) if c.x<0 else (m[0],l);t=t0 if c.x<0 else t1;uv[l].uv=U[a].lerp(U[z],t)
    for v in me.vertices:
        d=-v.co.y*sd;t=(v.co.x+1.2)/2.4;a,z=P0(d),P1(d);v.co=Vector((a[0]+(z[0]-a[0])*t,a[1]+(z[1]-a[1])*t,z0+v.co.z*sz))
    me.update();return o
def flat(b,n,x0,x1,z0,sz=1.,sd=1.,t0=0.,sl=None):
    t0=t0%max(1e-6,1-min(1,(x1-x0)/2.4)) if x1-x0<2.39 else 0;return strip(b,n,lambda d:(x0,-d),lambda d:(x1,-d),z0,sz,sd,t0,min(1,t0+(x1-x0)/2.4),sl)
def bend(b,n,th,z0,sz=1.,sd=1.):
    a=math.radians(th);S,Cc=math.sin(a),math.cos(a);leg=.30;M=lambda d:(d/S*(1+Cc),-d/S*S+0*Cc)
    d2=(-Cc,S);n2=(S,Cc);Mt_=lambda d:(d/S+d/S*Cc,-d);q=leg/2.4
    return [strip(b,n,lambda d:(-leg,-d),Mt_,z0,sz,sd,.40,.40+q),strip(b,n,Mt_,lambda d:(d2[0]*leg+n2[0]*d,d2[1]*leg+n2[1]*d),z0,sz,sd,.55,.55+q)]
TR={'String':('Band',-.11,.21/.13,1.75),'CornicePoor':('Band',-.20,.20/.13,1.1),'Cornice':('Cornice',-.42,1.,.76),'CorniceRich':('Cornice',-.52,.52/.42,1.03)}
def trimnode(b,k,W):n,z,sz,sd=TR[k];return [flat(b,n,-W/2,W/2,z,sz,sd,.0 if W>2 else .12)]
def cornernode(b,k,th,H,g):
    if k in TR:n,z,sz,sd=TR[k];return bend(b,n,th,(3.3 if k=='String' else H)+z,sz,sd)
    if k=='Plinth':return bend(b,'Plinth',th,0,.64/.60,1.1)
    a=math.radians(th);S,Cc=math.sin(a),math.cos(a);N=8 if H>3 else 7;h=(H-.02)/N;L=[]
    for i in range(N):
        def f(x,y,z):
            x=x/S if x>0 else x;y=y/S if y<0 else y;return x-y*Cc,y*S,z
        L.append(b.p(('QuoinL','QuoinS','QuoinM','QuoinN')[i%4],T(0,0,.01+i*h)@Matrix.Diagonal((1,1,h/.41,1)),f=f))
    return L
# ---------- windows
def lintel(b,hw,z,k=1.):return b.p('Lintel',T(0,0,z)@Matrix.Diagonal(((hw+.17)/.68,1,1,1)))
def winwall(b,hw,z,kind):
    q=narrow(.5,hw)
    if kind=='small':return [b.p('SmallWin',T(0,0,z),f=q),b.p('SmallStone',T(0,0,z),f=q,keep=lambda c:c.z<.007)]
    return [b.p('Win',T(0,0,z),f=q),b.p('WinStone',T(0,0,z),f=q,keep=lambda c:c.z<.007)]
def winsur(b,hw,z,kind,rich,h=1.6):
    q=narrow(.5,hw);R=[]
    if kind=='small':R.append(b.p('SmallStone',T(0,0,z),f=q,keep=lambda c:c.z>.007 and (not rich or c.z<1.2)))
    else:
        zf=lambda x,y,v:(x,y,v*h/1.6 if v<=1.603 else v+h-1.6);R.append(b.p('WinStone',T(0,0,z),f=comp(q,zf),keep=lambda c:c.z>.007 and (not rich or c.z<1.6)))
    if rich:R.append(b.p('Pediment',T(0,0,z+h-1.6),f=q))
    return R
# ---------- doors
def doorwall(b,hw,head,poor,upper):
    q=narrow(.52,hw,.40) if 0 else (lambda x,y,z:(x*hw/.52,y,z));n='PlankDoor' if poor else 'Door';R=[]
    if upper:R.append(b.p(n,slot='HpDoor',keep=lambda c:c.z<2.121,f=lambda x,y,z:(x*hw/.52,y-.12,.15+(z-.15)*(head-.15)/1.97)))
    else:R.append(b.p(n,slot='HpDoor',f=lambda x,y,z:(x*hw/.52,y,2.131 if 2.119<z<2.1215 else z)))
    R.append(b.p('DoorStone',f=narrow(.52,hw),keep=lambda c:c.z<=.1501));return R
def doorsur(b,hw,head,rich):
    f=comp(narrow(.52,hw),lambda x,y,z:(x,y,.15+(z-.15)*(head-.15)/2.45 if z<=2.602 and abs(x)>.4 and not (z>2.57 and abs(x)<.2) else z+head-2.6));R=[]
    # jambs stretch with the opening, the head and its keystone ride on top
    R.append(b.p('DoorStone',f=comp(narrow(.52,hw),lambda x,y,z:(x,y,.15+(z-.15)*(head-.15)/2.45)),keep=lambda c:.1501<c.z<2.59 and abs(c.x)>.4))
    R.append(b.p('DoorStone',f=comp(narrow(.52,hw),mv(0,0,head-2.6)),keep=lambda c:c.z>2.59 or (abs(c.x)<.3 and c.z>2.5)))
    if rich:R.append(b.p('RichDoor',T(0,0,head-2.6),f=narrow(.52,hw)))
    return R
def radial(h0,h1,sp):
    d=h1-h0
    def f(x,y,z):
        if z<=sp+1e-3:return (x+sg(x)*d if abs(x)>.45 else x*h1/h0,y,z)
        r=math.hypot(x,z-sp);k=(r+d)/r if r>.3 else h1/h0;return x*k,y,sp+(z-sp)*k
    return f
# ---------- everything
def pieces(b):
    out={}
    for W,hw in((2400,.5),(1800,.38)):
        for id_,z,kind in(('window_%d_upper'%W,.85,''),('window_%d_ground'%W,1.,''),('windowsmall_%d_upper'%W,1.,'small')):
            h=1.2 if kind else 1.6;P=out[id_]={'Wall':lambda hw=hw,z=z,kind=kind:winwall(b,hw,z,kind),'Surround':lambda hw=hw,z=z,kind=kind:winsur(b,hw,z,kind,0),'SurroundRich':lambda hw=hw,z=z,kind=kind,h=h:winsur(b,hw,z,kind,1,h),'SurroundPoor':lambda hw=hw,z=z,h=h:[lintel(b,hw,z+h)]}
            if 'ground' in id_:P['Plinth']=lambda W=W:[flat(b,'Plinth',-W/2000,W/2000,0,.64/.60,1.1)]
    for W,hw,X in((2400,.525,1.10),(1800,.40,.86)):
        q=narrow(.5,hw)
        out['balcony_%d_upper'%W]={'Wall':lambda hw=hw:[b.p('WinTall',T(0,0,.05),f=lambda x,y,z,hw=hw:(x*hw/.525,y,z)),b.p('WinStone',T(0,0,.05),f=narrow(.5,hw),keep=lambda c:c.z<.007 and c.z>-.02)],'Balcony':lambda X=X:balc(b,X),
            'Surround':lambda hw=hw:winsur(b,hw,.05,'',0,2.3),'SurroundRich':lambda hw=hw:winsur(b,hw,.05,'',1,2.3),'SurroundPoor':lambda hw=hw:[lintel(b,hw,2.35)]}
    for W,hw in((2400,.52),(1800,.45)):
        for lv,head in(('ground',2.6),('upper',2.32)):
            up=lv=='upper';P=out['door_%d_%s'%(W,lv)]={'Wall':lambda hw=hw,head=head,up=up:doorwall(b,hw,head,0,up),'WallPoor':lambda hw=hw,head=head,up=up:doorwall(b,hw,head,1,up),'Surround':lambda hw=hw,head=head:doorsur(b,hw,head,0),'SurroundRich':lambda hw=hw,head=head:doorsur(b,hw,head,1),'SurroundPoor':lambda hw=hw,head=head:[lintel(b,hw,head)]}
            if not up:P['Plinth']='plinth'
    for W,h1,sp in((2400,.60,1.90),(1800,.50,1.90)):
        q=radial(.6,h1,1.9);k=h1/.6;st=lambda rich,q=q:[b.p('ArchStone',f=comp(q,(lambda x,y,z:(x,y*1.35 if y<0 else y,z)) if rich else (lambda *a:a)),keep=lambda c:c.z>.1501)]
        out['archdoor_%d_ground'%W]={'Wall':lambda q=q,k=k:[b.p('ArchDoor',slot='HpDoor',f=lambda x,y,z,k=k:(x*k,y,z if z<=1.901 else 1.9+(z-1.9)*k)),b.p('ArchStone',f=q,keep=lambda c:c.z<=.1501)],'Surround':lambda st=st:st(0),'SurroundRich':lambda st=st:st(1),'SurroundPoor':lambda:[],'Plinth':'plinth'}
    st=lambda rich:[b.p('ShopStone',f=(lambda x,y,z:(x,y*1.6 if y<0 else y,z)) if rich else None,keep=lambda c:c.z>.1501)]
    out['shop_2400_ground']={'Wall':lambda:[b.p('Shop',slot='HpDoor'),b.p('ShopStone',keep=lambda c:c.z<=.1501)],'Surround':lambda:st(0),'SurroundRich':lambda:st(1),'SurroundPoor':lambda:[]}
    out['boat_2400_ground']={'Wall':lambda:[b.p('Boat',slot='HpDoor')],'Surround':lambda:[b.p('BoatStone')]}
    for W in(1800,2400):
        out['plain_%d_ground'%W]={'Plinth':lambda W=W:[flat(b,'Plinth',-W/2000,W/2000,0,.64/.60,1.1)]}
        out['trim_%d'%W]={k:(lambda k=k,W=W:trimnode(b,k,W/1000)) for k in TR}
    for th,a in((90,90),(100,100),(105,105),(112,112.5),(120,120),(135,135)):
        for lv,H in(('ground',3.3),('upper',2.95)):
            out['corner_%d_%s'%(th,lv)]={k:(lambda k=k,a=a,H=H,lv=lv:cornernode(b,k,a,H,lv=='ground')) for k in ['Quoins','CornicePoor','Cornice','CorniceRich']+(['Plinth','String'] if lv=='ground' else [])}
    for w,h in((1000,1200),(1000,1600),(760,1200),(760,1600),(1050,2300),(800,2300)):
        hw=w/2000;H=h/1000;tall=h==2300;P=out['shutter_%dx%d'%(w,h)]={}
        for si,g in(('L',-1),('R',1)):
            for poor in(0,1):
                n='PlankLeaf' if poor else('LeafTall' if tall else 'Leaf');w0=.585 if n=='LeafTall' else .565;h0=2.3 if n=='LeafTall' else 1.6;Lw=hw+.008
                an=(3. if g>0 else 4.5) if not poor else (3. if g>0 else 6.5);G=Matrix.Diagonal((g,1,1,1));sc=Matrix.Diagonal((Lw/w0,1,(H-.015)/h0,1))
                P['Shut%s_Open%s'%(si,'_Poor' if poor else '')]=lambda n=n,G=G,sc=sc,an=an,hw=hw:[b.p(n,G@T(hw+.004,-.042,.008)@Matrix.Rotation(-math.radians(an),4,'Z')@sc,slot='HpShutter')]
                sc2=Matrix.Diagonal((-(hw-.004)/w0,1,(H-.015)/h0,1));P['Shut%s_Closed%s'%(si,'_Poor' if poor else '')]=lambda n=n,G=G,sc2=sc2,hw=hw:[b.p(n,G@T(hw-.002,.045,.008)@sc2,slot='HpShutter')]
    out['windowbox']={'Box1000':lambda:[b.winbox('Geranium',12)],'Box760':lambda:[wb(b,'Geranium',12)]}
    out['walllamp']={'Lamp':lambda:[b.p('Lamp')]}
    out['gutter']={'Gutter':lambda:[b.p('Gutter',T(0,0,-.065)@Matrix.Diagonal((1/1.2,1.1,1,1)))]}
    out['drainpipe']={'PipeGround':lambda:pipe(b,[(-.09,3.3),(-.09,.14),(-.27,.02)]),'PipeUpper':lambda:pipe(b,[(-.09,2.95),(-.09,0)]),'PipeUpperTop':lambda:pipe(b,[(-.62,2.98),(-.62,2.72),(-.09,2.08),(-.09,0)])}
    out['washing']={'LineA':lambda:[b.washing()],'LineB':lambda:[wash2(b)]}
    def pots(k):
        b.K({'PotS':21,'PotM':22,'PotL':23,'PotJar':24}[k]);
        if k=='PotS':b.pot('Pot',0,0,0,.60,'yel',.26,.24)
        if k=='PotM':b.pot('Pot',0,0,0,.95,'gerA',.44,.40)
        if k=='PotL':b.pot('Pot',0,0,0,1.25);b.tree(0,0,.33,.50,.46)
        if k=='PotJar':b.pot('Urn',0,0,0,.92,'petA',.50,.44)
        return [b.fin(k)]
    out['pots']={k:(lambda k=k:pots(k)) for k in('PotS','PotM','PotL','PotJar')}
    out['base_door']={'Door':lambda:[b.p('Cellar',f=lambda x,y,z:(x,y*1.25 if (z<=.001 and y<0) else y,z*2.5 if z<0 else z))]}
    def tread(v):
        fx=[1,-1,1][v];fy=[1,1,-1][v]      # the long side of the baked step runs out from the wall
        g=lambda x,y,z:(x*.44/.65,(y+.165)*.965,(z-.16)*.08/.16);Mz=lambda q:T(0,-.49,0)@Matrix.Rotation(math.radians(90),4,'Z')@Matrix.Diagonal((fx,fy*q,1,1))
        # the baked step has no back: its front, turned about, closes it, as flights go down either way
        return [b.p('Step',Mz(1),f=g),b.p('Step',Mz(-1),f=g,keep=lambda c:c.y<-.32)]
    for v,k in enumerate(('StepA','StepB','StepC')):out.setdefault('steps',{})[k]=lambda v=v:tread(v)
    big=lambda y0,y1,z0,z1:[b.p('Step',f=lambda x,y,z:(x,y1+y*(y1-y0)/.33,z0+z*(z1-z0)/.16))]
    out['steps'].update(Landing=lambda:big(-.93,-.05,-.10,0),Threshold=lambda:big(-.55,-.05,-.08,.02));return out
def balc(b,X):
    L=[b.p('Slab',T(0,0,.05),f=narrow(1.10,X,.9))]+[b.p('Corbel',T(x,0,-.075)) for x in(-X*.67,X*.67)];X1=X-.04;Y0,z0,z1,z2=-.775,.05,.80,1.02;run=[((-X1,0),(-X1,Y0)),((-X1,Y0),(X1,Y0)),((X1,Y0),(X1,0))];nf=round(2*X1/.118)
    for (p,q),n in zip(run,(6,nf,6)):
        for z,k in((.135,1.),(z1,.9),(z2+.012,1.25)):L.append(b.rail((*p,z),(*q,z),k))
        for i in range(1,n):x=p[0]+(q[0]-p[0])*i/n;y=p[1]+(q[1]-p[1])*i/n;L.append(b.strut((x,y,.135),(x,y,z1),1.25))
    for x in(-X1,X1):
        for y in(Y0,-.012):L.append(b.strut((x,y,z0),(x,y,z2),1.7))
    vs=[];fs=[];uv=[]
    for p,q in run:
        l=math.dist(p,q);n=max(1,round(l/.44))
        for i in range(n):
            u=[p[k]+(q[k]-p[k])*i/n for k in(0,1)];r=[p[k]+(q[k]-p[k])*(i+1)/n for k in(0,1)];k=len(vs);vs+=[(*u,z1),(*r,z1),(*r,z2),(*u,z2)];fs.append((k,k+1,k+2,k+3));uv+=[(.001,.2505),(.499,.2505),(.499,.4995),(.001,.4995)]
    o=mk('scroll',vs,fs,uv,smooth=False);setm(o,b.mat('HouseCards'));ca=o.data.color_attributes.new('Col','FLOAT_COLOR','CORNER');ca.data.foreach_set('color',np.ones(len(ca.data)*4,np.float32));o.data.uv_layers[0].name='UVMap';return L+[o]
def pipe(b,P):
    L=[]
    for (y0,z0),(y1,z1) in zip(P[::-1],P[::-1][1:]):
        a,c=Vector((0,y0,z0)),Vector((0,y1,z1));d=c-a;n=max(1,round(d.length/1.4))
        for i in range(n):
            q=a+d*(i/n);e=d/n;L.append(b.p('Pipe',T(*q)@e.to_track_quat('Z','Y').to_matrix().to_4x4()@Matrix.Diagonal((.95,.95,e.length/1.4*1.01,1)),keep=None if e.length>.9 else (lambda c:c.z<9)))
    return L
def wb(b,st,sd):
    b.K(sd);b.L=[b.p('Box',T(0,-.205,-.012)@Matrix.Diagonal((.77,1,1,1)))]
    for x in(-.24,.24):b.L+=[b.strut((x,-.02,-.018),(x,-.315,-.018)),b.strut((x,-.02,-.19),(x,-.27,-.022))]
    b.row(st,-.35,.35,-.205,.175);return b.fin('box760')
def wash2(b):
    b.K(5);sag=lambda x:-.05*(1-(x/1.2)**2);y=-.24;xs=np.linspace(-1.2,1.2,7);b.L+=[b.strut((a,y,sag(a)),(c,y,sag(c)),.45) for a,c in zip(xs,xs[1:])]
    for x in(-1.2,1.2):b.L.append(b.strut((x,0,.02),(x,y-.02,0),.9))
    for nm,x,w,h in(('towel',-.92,.36,.54),('sheet',-.42,.50,.82),('shirt',.10,.46,.60),('sheet',.60,.42,.62)):b.c(nm,(x,y,sag(x)+.01),(1,b.k.r.uniform(-.06,.06),0),(0,b.k.r.uniform(-.08,.08),-1),w,h,.05,3)
    return b.fin('wash2')
def plants(b):
    o={'windowbox_flowers':{},'sill_pots':{},'balcony_rail_boxes':{},'balcony_pots':{},'doorstep_pots':{},'wall_pot':{}}
    for i,st in enumerate(('Geranium','Trailing','Mixed','Herbs')):o['windowbox_flowers']['Box1000_'+st]=lambda st=st,i=i:b.winbox(st,2+i);o['windowbox_flowers']['Box760_'+st]=lambda st=st,i=i:wb(b,st,2+i)
    def sill(v,n):
        r=b.sill(v)
        if n<900:
            for q in r.data.vertices:pass
            bpy.data.objects.remove(r);b.K(5+v);r_=b.k.r;L=[('Pot',.55,'gerA',.27,.28),('Bowl',.7,'yel',.24,.22),('Pot',.42,'succ',.22,.20)] if v==0 else [('Pot',.50,'whi',.24,.23),('Pot',.55,'lav',.20,.42),('Bowl',.6,'succ',.22,.20)]
            for i,(k,sc,p,w,h) in enumerate(L):b.pot(k,-.24+i*.24+r_.uniform(-.02,.02),.045,.006,sc,p,w,h)
            r=b.fin('s')
        return r
    for v,k in enumerate('AB'):
        for n in(760,1000):o['sill_pots']['Sill%d_%s'%(n,k)]=lambda v=v,n=n:sill(v,n)
    def rb(st,n):
        b.K(4+len(st));z=.86;c=.52 if n>2000 else .40;w=1.02 if n>2000 else .80
        for x in(-c,c):
            b.L.append(b.p('Box',T(x,-.895,z)@Matrix.Diagonal((w,.85,.9,1))))
            for e in(-.28,.28):b.L.append(b.strut((x+e*w,-.78,z-.004),(x+e*w,-.99,z-.004)))
        e=2*c-.04;b.row(st,-e,e,-.895,z+.165);return b.fin('r')
    for n in(1720,2200):
        for st in('Trailing','Geranium','Mixed'):o['balcony_rail_boxes']['Rail%d_%s'%(n,st)]=lambda st=st,n=n:rb(st,n)
    def bp(v,n):
        s=1. if n>2000 else .78;b.K(7+v);z=.05
        A=(('Pot',-.86,-.28,.95,None,0,0),('Pot',.86,-.30,.8,'gerA',.42,.42),('Bowl',.62,-.52,.95,'succ',.30,.27),('Pot',-.60,-.50,.6,'whi',.32,.30),('Urn',.88,-.60,.42,'lav',.26,.50)) if v else (('Pot',-.86,-.30,.95,'gerA',.46,.44),('Pot',-.62,-.52,.65,'basil',.32,.28),('Urn',.86,-.34,.60,'petA',.42,.38),('Bowl',.62,-.56,.9,'yel',.32,.28))
        for k,x,y,sc,p,w,h in A:b.pot(k,x*s,y,z,sc,p,w,h)
        if v:b.tree(-.86*s,-.28,z+.25,.62,.40)
        return b.fin('b')
    for v,k in enumerate('AB'):
        for n in(1720,2200):o['balcony_pots']['Floor%d_%s'%(n,k)]=lambda v=v,n=n:bp(v,n)
    for w,dx in(('Narrow',0.),('Wide',.30)):
        for k in('Pair','Bay','Jumble'):
            def f(k=k,dx=dx):
                r=b.doorstep(k)
                for v in r.data.vertices:v.co.x+=sg(v.co.x)*dx
                return r
            o['doorstep_pots'][w+'_'+k]=f
    for k,p in(('Geranium','gerA'),('Petunia','petA'),('Ivy','ivy')):o['wall_pot'][k]=lambda p=p:b.wallpot(p)
    return o
# ---------- writing: new parts beside the kept plaster of the old file
UV='house_tex/'
def template(n,rel):
    if n in TX:
        t,card=TX[n]
        if card:return {'name':n,'doubleSided':True,'alphaMode':'MASK','alphaCutoff':.5,'pbrMetallicRoughness':{'baseColorTexture':t+'.png','metallicFactor':0,'roughnessFactor':.75}}
        return {'name':n,'pbrMetallicRoughness':{'baseColorTexture':t+'_c.jpg','metallicRoughnessTexture':t+'_r.jpg','metallicFactor':0,'roughnessFactor':1},'normalTexture':t+'_n.jpg'}
    return {'name':n,'pbrMetallicRoughness':{'baseColorFactor':[.2,.35,.2,1],'metallicFactor':0,'roughnessFactor':.7}}
def merge(oldp,newp,dst,keep,rel,only_new=False):
    """old file's nodes with their kept slots + the new file's surfaces, matched by node name"""
    jn,bn=rd(newp);jo,bo=rd(oldp) if oldp else ({'nodes':[],'meshes':[],'materials':[],'accessors':[],'bufferViews':[]},b'')
    out=bytearray();BV=[];AC=[];MA=[];IM=[];TE=[];im={}
    def tex(u):
        if u not in im:im[u]=len(TE);IM.append({'uri':rel+u,'name':os.path.splitext(u)[0]});TE.append({'source':len(IM)-1,'sampler':0})
        return {'index':im[u]}
    def mat(n):
        for i,m in enumerate(MA):
            if m['name']==n:return i
        m=json.loads(json.dumps(template(n,rel)))
        for d in(m,m['pbrMetallicRoughness']):
            for k in list(d):
                if k.endswith('Texture'):d[k]=tex(d[k])
        MA.append(m);return len(MA)-1
    def keepmat(m):
        for i,q in enumerate(MA):
            if q['name']==m['name']:return i
        MA.append(m);return len(MA)-1
    def acc(j,b,i):
        a=dict(j['accessors'][i]);v=j['bufferViews'][a['bufferView']];cs={5120:1,5121:1,5122:2,5123:2,5125:4,5126:4}[a['componentType']];nc={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];st=v.get('byteStride') or cs*nc;o=v.get('byteOffset',0)+a.get('byteOffset',0);raw=b''.join(b[o+k*st:o+k*st+cs*nc] for k in range(a['count'])) if st!=cs*nc else b[o:o+st*a['count']]
        while len(out)%4:out.append(0)
        w={'buffer':0,'byteOffset':len(out),'byteLength':len(raw)}
        if 'target' in v:w['target']=v['target']
        out.extend(raw);BV.append(w);a['bufferView']=len(BV)-1;a.pop('byteOffset',None);AC.append(a);return len(AC)-1
    def prims(j,b,mi,f,old):
        R=[]
        for p in j['meshes'][mi]['primitives']:
            n=j['materials'][p['material']]['name'].split('.')[0]
            if not f(n):continue
            R.append({'attributes':{k:acc(j,b,v) for k,v in p['attributes'].items()},'indices':acc(j,b,p['indices']),'material':keepmat(dict(j['materials'][p['material']],name=n)) if old else mat(n),'mode':p.get('mode',4)})
        return R
    nn={n['name']:n for n in jn['nodes'] if 'mesh' in n};on={n['name']:n for n in jo['nodes'] if 'mesh' in n};names=list(on)+[n for n in nn if n not in on];NO=[];ME=[];st={}
    for n in names:
        P=[]
        src=on.get(n) or on.get({'WallPoor':'Wall'}.get(n))
        if n in on:assert not any(k in on[n] for k in('translation','rotation','scale','matrix')) or n not in nn,(n,on[n])
        if src and n in nn:P+=prims(jo,bo,src['mesh'],lambda m:m in keep and (m!='Trim' or n=='SurroundPoor'),1)
        elif src:P+=prims(jo,bo,src['mesh'],lambda m:True,1)      # a node we did not make keeps everything
        if n in nn:P+=prims(jn,bn,nn[n]['mesh'],lambda m:True,0)
        if not P:continue
        ME.append({'name':n,'primitives':P});e={'name':n,'mesh':len(ME)-1}
        if n in on and n not in nn:e.update({k:on[n][k] for k in('translation','rotation','scale','matrix') if k in on[n]})
        NO.append(e);st[n]=(sum(AC[p['indices']]['count']//3 for p in P),len(P),sorted({MA[p['material']]['name'] for p in P}),[[min(AC[p['attributes']['POSITION']]['min'][k] for p in P) for k in range(3)],[max(AC[p['attributes']['POSITION']]['max'][k] for p in P) for k in range(3)]])
    j={'asset':{'version':'2.0','generator':'tools/kit/opus56/house/mk.py'},'scene':0,'scenes':[{'nodes':list(range(len(NO)))}],'nodes':NO,'meshes':ME,'materials':MA,'accessors':AC,'bufferViews':BV,'buffers':[{'byteLength':len(out)}]}
    if IM:j.update(images=IM,textures=TE,samplers=[{'magFilter':9729,'minFilter':9987,'wrapS':10497,'wrapT':10497}])
    s=json.dumps(j,separators=(',',':')).encode();s+=b' '*(-len(s)%4)
    while len(out)%4:out.append(0)
    open(dst,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(s)+len(out))+struct.pack('<I4s',len(s),b'JSON')+s+struct.pack('<I4s',len(out),b'BIN\0')+bytes(out));return st
def plinth(b,id_):
    """the foot course either side of a door, as far as the old one ran"""
    old=json.load(open('hk/inv.json')).get(id_+'/Plinth');W=2.4 if '2400' in id_ else 1.8;e=PL[id_];return [flat(b,'Plinth',-W/2,-e,0,.64/.60,1.1,.0),flat(b,'Plinth',e,W/2,0,.64/.60,1.1,.5)]
def main(dst,only=None):
    global PL
    PL=json.load(open('hk/plinth.json'));reset();b=B();P=pieces(b);Q=plants(b);stat={};tmp='/tmp/hk_new.glb';os.makedirs(dst,exist_ok=True)
    for id_,nodes in list(P.items())+[('props/plants/'+k,v) for k,v in Q.items()]:
        if only and not any(id_.startswith(o) for o in only):continue
        base=set(bpy.data.objects);R=[]
        for n,f in nodes.items():
            L=plinth(b,id_) if f=='plinth' else f()
            L=L if isinstance(L,list) else [L]
            if not L:continue
            o=join(L,n) if len(L)>1 else L[0];R.append((n,o))
        for n,o in R:o.name='TMP_'+n
        for n,o in R:
            q=bpy.data.objects.get(n)
            if q and q is not o:q.name='zz_'+n
            o.name=n;o.data.name=n;o.data.validate()
        export([o for _,o in R],tmp);d=os.path.join(dst,id_+'.glb');os.makedirs(os.path.dirname(d),exist_ok=True)
        plant='plants' in id_;stat[id_]=merge(None if plant else OLD+id_+'.glb',tmp,d,{'Plaster','Trim','Rubble'} if id_[:4] in('wind','balc','door','arch','shop','boat','plai','corn','step','base') else set(),'../../house_tex/' if plant else UV)
        for o in list(bpy.data.objects):
            if o not in base:bpy.data.objects.remove(o)
        miss=[n for n in nodes if n not in stat[id_]];print('MK',id_,{k:v[:2] for k,v in stat[id_].items()},miss or '')
    json.dump(stat,open('hk/stat.json','w'))
if __name__=='__main__':main(sys.argv[1],sys.argv[2:])
