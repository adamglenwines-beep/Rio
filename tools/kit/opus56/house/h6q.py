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
    S.start('PlankDoor');w,y,z0,z1=.52,.33,.15,2.12;b=[];hx,hz,hw,hh=.26,1.62,.10,.115
    for s_ in(-1,1):
        for i in range(3):
            x=s_*(.012+(w-.014)*(i+.5)/3);W_=(w-.014)/3-.013
            if s_>0 and i==1:
                for p,q in((z0+.004,hz-hh),(hz+hh,z1)):bx(b,(x,y+.017,(p+q)/2),(q-p,W_,.034),(Z,X,Y),(0,.001,.001))
            else:bx(b,(x,y+.017+rng.uniform(-.003,.003),(z0+z1)/2),(z1-z0-.008,W_,.034),(Z,X,Y),(0,.0015,.001))
    bx(b,(0,y-.004,z1+.045),(1.04,.09,.075),(X,Z,Y),(0,.0004,.0005));bx(b,(0,y+.02,2.585),(1.04,.03,.05),(X,Z,Y),(0,0,0))
    for x in(-.505,-.25,0,.25,.505):bx(b,(x,y+.02,2.38),(.42,.028,.035),(Z,X,Y),(0,0,0))
    for q in(-1,1):bx(b,(hx,y+.004,hz+q*hh),(.24,.030,.030),(X,Z,Y),(0,.0004,.0005));bx(b,(hx+q*.105,y+.004,hz),(.23,.030,.030),(Z,X,Y),(0,.0004,.0005))
    hi(planks('d',b,rng),dpt);hi(mk('dk',[(-w,y+.036,z0),(w,y+.036,z0),(w,y+.036,z1),(-w,y+.036,z1)],[(0,1,2,3)]),dark)
    hi(mk('fg',[(-w,y+.038,2.2),(w,y+.038,2.2),(w,y+.038,2.6),(-w,y+.038,2.6)],[(0,1,2,3)]),glassm('g4',2.2,2.6))
    for x in(-.05,0,.05):hi(mk('hb',*sweep([Vector((hx+x,y+.012,hz-hh)),Vector((hx+x,y+.012,hz+hh))],.007,8)[:2]),ir)
    b=[]
    for z in(.42,1.18,1.92):
        for s_ in(-1,1):
            bx(b,(s_*.275,y-.004,z),(.46,.052,.010),j=(0,0,0))
            for q in(.09,.18,.275,.37,.46):bx(b,(s_*q,y-.010,z),(.022,.010,.022),j=(0,0,0))
    bx(b,(-.045,y-.005,1.02),(.19,.055,.010),(Z,X,Y),(0,0,0));hi(planks('i',b,rng),ir);hi(mk('r',*sweep([Vector((-.12+.048*math.cos(a),y-.008,1.02+.048*math.sin(a))) for a in np.arange(20)*2*np.pi/20],.008,8,True)[:2]),ir)
    for q,o in S.lo:bpy.data.objects.remove(o)
    with bpy.data.libraries.load(os.path.abspath('hk/house2.blend')) as (x,z):z.objects=['PlankDoor']
    L=[]
    for o in z.objects:coll().link(o);o.data.transform(Matrix.Translation(S.off[o.name]+Vector((0,.010,0))));L.append(o)
    bpy.context.view_layer.update();A=L[0];M=np.zeros((2048,2048),np.uint8);u=A.data.uv_layers[0].data
    for p in A.data.polygons:cv2.fillPoly(M,[np.array([[u[l].uv[0]*2048,(1-u[l].uv[1])*2048] for l in p.loop_indices],np.int32)],255)
    M=cv2.dilate(M,np.ones((9,9),np.uint8));bakeout(A,S.hi,'HPatch','x',S=2048,extr=.034,uv=False,spp=5,q=95,ground=False)
    for c in 'cnr':
        P='tex/HouseParts2_%s.jpg'%c;i=cv2.imread(P);j=cv2.imread('tex/HPatch_%s.jpg'%c);m=cv2.resize(M,(i.shape[1],i.shape[0]),interpolation=cv2.INTER_NEAREST)>0;i[m]=j[m];cv2.imwrite(P,i,[1,93])
    ys,xs=np.where(M);cv2.imwrite('hk/pd.png',cv2.imread('tex/HouseParts2_c.jpg')[ys.min():ys.max(),xs.min():xs.max()]);print('PATCHED')
if __name__=='__main__':main()
