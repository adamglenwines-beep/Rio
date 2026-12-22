import types,json
src=open('cards.py').read().split("W=('vineA'")[0];C=types.ModuleType('C');exec(src,C.__dict__)
from kit2 import *
rng=random.Random(8)
def gm(a,b,r=.45,vein=(.30,.38,.14)):
    s=Mt('gl','lc');u,v,w=s.sep(s.co);i=s.nd('ShaderNodeObjectInfo').outputs['Random'];c=s.mix(i,a,b);c=s.mix(s.mp(v,.10,.02,0,.6),c,vein);return s.done(c,None,rough=r)
def oval(p,L,wd,m,yaw,rx,ry,cup=.25):
    n=9;vs=[];lc=[]
    for i in range(n+1):
        t=i/n;h=wd*math.sin(math.pi*min(1,t**.85))**.8
        for j in(-1,0,1):vs.append((t*L,j*h*L,-cup*L*(t-.5)**2+abs(j)*h*L*.35));lc.append((t,abs(j),0))
    fs=[(i*3+j,i*3+3+j,i*3+4+j,i*3+1+j) for i in range(n) for j in(0,1)];o=mk('o',vs,fs);setattr_(o,'lc',np.array([lc[k] for f in fs for k in f],np.float32));setm(o,m);move(o,(0,0,0),(rx,ry,yaw));move(o,p);return o
def lemon():
    C.scene();lm=gm((.030,.085,.012),(.085,.19,.030),.32);br=C.brown();s=Mt('ye');i=s.nd('ShaderNodeObjectInfo').outputs['Random'];ye=s.done(s.mix(i,(.80,.50,.02),(.93,.70,.06)),None,rough=.4)
    for k in range(7):a=k*.9;C.stems(br,[Vector((t*.40*math.cos(a+.6*t),t*.40*math.sin(a+.6*t),-.05)) for t in np.linspace(-.3,1,9)],.007)
    P=[(0,-.046),(.010,-.043),(.026,-.030),(.034,-.008),(.032,.014),(.022,.033),(.009,.044),(.006,.050),(.001,.053)]
    for k in range(190):r=.41*math.sqrt(rng.random());a=rng.uniform(0,6.28);oval((r*math.cos(a),r*math.sin(a),k*.0016),rng.uniform(.095,.135),.21,lm,math.degrees(a)+rng.uniform(-75,75),rng.uniform(-45,45),rng.uniform(-35,25))
    for k in range(9):r=.10+.27*math.sqrt(rng.random());a=k*2.4;o=lathe('l',smooth(dens(P,30),2),26);move(o,(r*math.cos(a),r*math.sin(a),.30+k*.004),(rng.uniform(60,115),0,rng.uniform(0,360)),(1.12,)*3);setm(o,ye)
    for k in range(26):r=.38*math.sqrt(rng.random());a=rng.uniform(0,6.28);oval((r*math.cos(a),r*math.sin(a),.36+k*.002),rng.uniform(.08,.115),.21,lm,rng.uniform(0,360),rng.uniform(-40,40),rng.uniform(-30,20))
    C.shot('lemon',512,512,1.,1.)
def boug(nm,sd,cnt,long):
    global rng;rng=random.Random(sd);C.scene();lm=gm((.040,.10,.018),(.11,.20,.045),.5);bm=gm((.42,.012,.17),(.80,.075,.38),.6,(.45,.03,.22));br=C.brown();s=Mt('wh');wh=s.done(s.mix(0.,(.85,.80,.62),(0.,0,0)),None)
    for k in range(6):
        a=k*1.05;R=.42
        C.stems(br,[Vector((t*R*math.cos(a+.5*t)*(.5 if long else 1),t*R*math.sin(a+.5*t)*(1.1 if long else 1),-.05)) for t in np.linspace(-.5,1,9)],.005)
    def pt():
        r=math.sqrt(rng.random())*.42;a=rng.uniform(0,6.28);x,y=r*math.cos(a),r*math.sin(a);return(x*(.52 if long else 1),y*(1.1 if long else 1))
    for k in range(int(cnt*.9)):x,y=pt();oval((x,y,k*.002),rng.uniform(.055,.085),.30,lm,rng.uniform(0,360),rng.uniform(-40,40),rng.uniform(-30,20))
    cs=[pt() for _ in range(cnt//5)]
    for j,(x,y) in enumerate(cs):
        for q in range(6):
            px,py=x+rng.gauss(0,.030),y+rng.gauss(0,.030);b=rng.uniform(0,120)
            for t in range(3):oval((px,py,.30+j*.004+q*.002),rng.uniform(.038,.050),.42,bm,b+t*120,rng.uniform(-15,15),rng.uniform(-55,-25),.6)
            bpy.ops.mesh.primitive_uv_sphere_add(segments=8,ring_count=6,radius=.0045,location=(px,py,.33+j*.004+q*.002));setm(bpy.context.object,wh)
    C.shot(nm,512,512,1.,1.)
lemon();boug('bougA',3,190,False);boug('bougB',6,150,True)
A=np.zeros((1024,1024,4),np.uint8);R={}
for n,x,y in(('lemon',0,0),('bougA',512,0),('bougB',0,512)):im=cv2.imread('tex/card_%s.png'%n,-1);A[y:y+512,x:x+512]=im;R[n]=(x/1024,1-(y+512)/1024,(x+512)/1024,1-y/1024)
v=cv2.imread('tex/VineCards.png',-1);A[512:896,896:1024]=0
a=A[...,3].astype(np.float32)/255;bgr=A[...,:3].astype(np.float32);col=bgr*(a[...,None]>.5);w_=(a>.5).astype(np.float32);out=col.copy();acc=w_.copy()
for s_ in(2,5,12,30):
    b=cv2.GaussianBlur(col,(0,0),s_);bw=cv2.GaussianBlur(w_,(0,0),s_);m=(acc<.5)&(bw>.004);out[m]=(b/np.maximum(bw,1e-4)[...,None])[m];acc[m]=1
A[...,:3]=np.where((a>.5)[...,None],bgr,out).clip(0,255);cv2.imwrite('tex/FlowerCards.png',A);json.dump(R,open('tex/cards_fl.json','w'))
cv2.imwrite('cards_look2.jpg',(A[...,:3]*a[...,None]+190*(1-a[...,None])).astype(np.uint8))
