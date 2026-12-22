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
            h=rs[i+1]-rs[i];c=(rs[i]+rs[i+1])/2;bx(b,(s*w/2,y+.036,c),(h,w-.17,.02),(Z,X,Y),(0,0,0));bx(b,(s*w/2,y+.022,c),(h-.075,w-.25,.026) if h>.2 else (w-.25,h-.06,.026),(Z,X,Y) if h>.2 else (X,Z,Y),(0,.0004,.0005))
        knock(s*w/2,y+.022,1.30)
    bx(b,(0,y-.010,(z0+sp)/2),(sp-z0,.048,.03),(Z,X,Y),(0,.0004,.0005));bx(b,(0,y-.004,sp+.0),(2*w,.09,.075),(X,Z,Y),(0,.0004,.0005));hi(planks('d',b,rng),dpt);rim(w,sp,y+.022,dpt)
    gl=apoly(w,z0,sp,y+.040,24);hi(gl,glassm('g1',sp,2.5));fan(w-.04,sp+.045,y+.02,ir,(.14,.33));lo(apoly(w,z0,sp,y,10));lo(noback(boxh(-w,w,y-.042,y,sp-.04,sp+.042),(Vector((0,1,0)),Vector((1,0,0)),Vector((-1,0,0)))));lo(noback(boxh(-.024,.024,y-.025,y,z0,sp-.04),(Vector((0,1,0)),Vector((0,0,1)),Vector((0,0,-1)))))
    # ---- shop front
    S.start('Shop');w,y,sp=.92,.33,1.55;b=[]
    for s in(-1,1):
        for x in(w-.045,.050):bx(b,(s*x,y+.025,(z0+sp)/2),(sp-z0,.09,.05),(Z,X,Y),(0,.0004,.0005))
        for za,zb in((z0,.30),(.74,.84),(1.42,sp)):bx(b,(s*w/2,y+.026,(za+zb)/2),(w-.18,zb-za,.048),(X,Z,Y),(0,.0004,.0005))
        bx(b,(s*w/2,y+.036,.52),(w-.17,.46,.02),(X,Z,Y),(0,0,0));bx(b,(s*w/2,y+.022,.52),(w-.27,.35,.026),(X,Z,Y),(0,.0004,.0005));bx(b,(s*w/2,y+.036,1.13),(.60,.030,.030),(Z,X,Y),(0,0,0))
    bx(b,(0,y-.010,(z0+sp)/2),(sp-z0,.048,.03),(Z,X,Y),(0,.0004,.0005));bx(b,(0,y-.004,sp),(2*w,.10,.075),(X,Z,Y),(0,.0004,.0005));bx(b,(.09,y-.01,1.0),(.0,.0,.0)) if 0 else None;hi(planks('d',b,rng),dpt);rim(w,sp,y+.022,dpt);fan(w-.03,sp+.05,y+.028,dpt,(.20,),6,.014)
    s=Mt('sg');k=s.n(2.5,3);sm=s.done(s.mix(s.mp(s.add(k,s.mul(s.sub(1.6,s.z),.35)),.35,.85),(.022,.012,.005),(.34,.185,.060)),None,rough=.10);hi(apoly(w,z0,sp,y+.040,24),sm)
    b=[];bx(b,(.075,y-.004,1.0),(.16,.045,.012),(Z,X,Y),(0,0,0));hi(planks('k',b,rng),br);ball((.075,y+.004,1.03),.022,br)
    lo(apoly(w,z0,sp,y,12));lo(noback(boxh(-w,w,y-.042,y,sp-.05,sp+.05),(Vector((0,1,0)),Vector((1,0,0)),Vector((-1,0,0)))));lo(noback(boxh(-.024,.024,y-.025,y,z0,sp-.05),(Vector((0,1,0)),Vector((0,0,1)),Vector((0,0,-1)))))
    for q,o in S.lo:bpy.data.objects.remove(o)
    with bpy.data.libraries.load(os.path.abspath('hk/house2.blend')) as (x,z):z.objects=['ArchDoor','Shop']
    L=[]
    for o in z.objects:coll().link(o);o.data.transform(Matrix.Translation(S.off[o.name]+Vector((0,.010,0))));L.append(o)
    bpy.context.view_layer.update();A=join(L,'pt');M=np.zeros((2048,2048),np.uint8);u=A.data.uv_layers[0].data
    for p in A.data.polygons:cv2.fillPoly(M,[np.array([[u[l].uv[0]*2048,(1-u[l].uv[1])*2048] for l in p.loop_indices],np.int32)],255)
    M=cv2.dilate(M,np.ones((9,9),np.uint8));bakeout(A,S.hi,'HPatch','x',S=2048,extr=.034,uv=False,spp=4,q=95,ground=False)
    for c in 'cnr':
        P='tex/HouseParts2_%s.jpg'%c;i=cv2.imread(P);j=cv2.imread('tex/HPatch_%s.jpg'%c);m=cv2.resize(M,(i.shape[1],i.shape[0]),interpolation=cv2.INTER_NEAREST)>0;i[m]=j[m];cv2.imwrite(P,i,[1,93])
    print('PATCHED')
if __name__=='__main__':main()
