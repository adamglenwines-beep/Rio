import sys,types,json,os;sys.path.insert(0,'/home/claude/w');os.chdir('/home/claude/w')
C=types.ModuleType('C');exec(open('cards.py').read().split("W=('vineA'")[0],C.__dict__)
from kit2 import *
from mathutils import Euler
rng=random.Random(4)
def lm(a,b,vein=(.30,.40,.15),r=.6):
    s=Mt('gl','lc');u,v,w=s.sep(s.co);i=s.nd('ShaderNodeObjectInfo').outputs['Random'];c=s.mix(i,a,b);return s.done(s.mix(s.mp(v,.12,.02,0,.55),c,vein),None,rough=r)
def pm(a,b,mid=None,edge=0):
    s=Mt('pt','lc');u,v,w=s.sep(s.co);i=s.nd('ShaderNodeObjectInfo').outputs['Random'];c=s.mix(i,a,b)
    if mid:c=s.mix(s.mp(u,.38,.12),c,mid)
    c=s.mix(s.mp(v,.10,.0,0,.35),c,tuple(x*.55 for x in b));return s.done(c,None,rough=.6)
PR={}
def oval(p,L,wd,m,yaw,rx,ry,cup=.25):
    n=8;vs=[];lc=[]
    for i in range(n+1):
        t=i/n;h=wd*math.sin(math.pi*min(1,t**.85))**.8
        for j in(-1,0,1):vs.append((t*L,j*h*L,-cup*L*(t-.5)**2+abs(j)*h*L*.35));lc.append((t,abs(j),0))
    fs=[(i*3+j,i*3+3+j,i*3+4+j,i*3+1+j) for i in range(n) for j in(0,1)];o=mk('o',vs,fs);setattr_(o,'lc',np.array([lc[k] for f in fs for k in f],np.float32));setm(o,m);move(o,(0,0,0),(rx,ry,yaw));move(o,p);return o
def flower(p,R,m,n=5,tilt=35,lobes=.16,cup=.25):
    N=50;vs=[(0,0,-cup*R)];lc=[(0,1,0)]
    for q in(.3,.65,1.):
        for k in range(N):a=2*math.pi*k/N;r=q*(1-lobes*q*(1-abs(math.cos(a*n/2))));vs.append((R*r*math.cos(a),R*r*math.sin(a),R*cup*(q-1)+.05*R*math.sin(a*n*2)*q));lc.append((q,abs(math.sin(a*n/2)) if n<8 else 1,0))
    fs=[(0,1+k,1+(k+1)%N) for k in range(N)]+[(1+t*N+k,1+(t+1)*N+k,1+(t+1)*N+(k+1)%N,1+t*N+(k+1)%N) for t in(0,1) for k in range(N)]
    o=mk('f',vs,fs);setattr_(o,'lc',np.array([lc[i] for f in fs for i in f],np.float32));setm(o,m);move(o,(0,0,0),(rng.uniform(-tilt,tilt),rng.uniform(-tilt,tilt),rng.uniform(0,360)));move(o,p)
G=((.050,.125,.020),(.14,.255,.050))
def petunia(nm,trail):
    C.scene();l=lm(*G);gs=C.brown();M=[pm((.16,.02,.36),(.34,.07,.58),(.05,.005,.10)),pm((.62,.04,.26),(.86,.20,.46),(.30,.01,.10)),pm((.80,.77,.72),(.90,.88,.84),(.60,.62,.30))]
    def pt():
        if trail:
            k=rng.randrange(6);x=(k-2.5)*.155+rng.gauss(0,.035);t=rng.random()**1.1;return x,.45-t*(.95 if k%2 else .72)
        x=rng.uniform(-.44,.44);return x,-.46+(.62*(1-(x/.52)**2)+.1)*rng.random()**.8
    for k in range(6 if trail else 8):
        x=(k-2.5)*.155 if trail else rng.uniform(-.3,.3);C.stems(gs,[Vector((x,.5-t*.85,.02)) if trail else Vector((x*(.7+.6*t),-.52+t*.5,.02)) for t in np.linspace(0,1,6)],.005)
    for k in range(330):x,y=pt();oval((x,y,k*.0012),rng.uniform(.055,.085),.32,l,rng.uniform(0,360),rng.uniform(-40,40),rng.uniform(-30,20))
    P=[];n=30 if trail else 30;tr=0
    while len(P)<n and tr<4000:
        tr+=1;x,y=pt()
        if all((x-a)**2+(y-b)**2>.066**2 for a,b in P):P.append((x,y))
    for k,(x,y) in enumerate(P):flower((x,y,.33+k*.004),rng.uniform(.060,.078),M[(0,1,0,2,1,0,1)[k%7]],5,28)
    C.shot(nm,512,512,1.,1.)
def bay():
    C.scene();l=lm((.045,.115,.020),(.120,.235,.050),(.24,.36,.11),.4)
    for k in range(560):r=.43*math.sqrt(rng.random());a=rng.uniform(0,6.28);oval((r*math.cos(a),r*math.sin(a),k*.0008),rng.uniform(.075,.11),.20,l,math.degrees(a)+rng.uniform(-70,70),rng.uniform(-45,45),rng.uniform(-35,25))
    C.shot('bay',512,512,1.,1.)
def ivy():
    C.scene();l=C.leafmat();
    s=Mt('iv','lc');u,v,w=s.sep(s.co);i=s.nd('ShaderNodeObjectInfo').outputs['Random'];c=s.mix(i,(.025,.075,.018),(.085,.165,.040));l=s.done(s.mix(s.mp(v,.6,.95,0,.7),c,(.36,.45,.22)),None,rough=.45)
    for k in range(4):
        x=(k-1.5)*.115;L=(.95,.75,.98,.6)[k];C.stems(C.brown(),[Vector((x+.02*math.sin(t*7+k),.5-t*L,0)) for t in np.linspace(0,1,10)],.004)
        for q in range(26):t=q/25;C.leaf(l,(x+.02*math.sin(t*7+k)+rng.choice((-1,1))*.028,.48-t*L,.02+q*.002),rng.uniform(.030,.046)*(1.1-.3*t),rng.uniform(200,340),rng.uniform(-25,25),rng.uniform(-25,25))
    C.shot('ivy',256,512,.5,1.)
def lav():
    C.scene();g=lm((.13,.20,.11),(.27,.35,.21),(.35,.42,.28));f=pm((.17,.09,.42),(.36,.22,.62))
    for k in range(150):x=rng.uniform(-.13,.13);oval((x,-.5+rng.uniform(0,.12),k*.001),rng.uniform(.18,.36),.035,g,90-x*150+rng.uniform(-22,22),0,0,.1)
    for k in range(20):
        x=rng.uniform(-.09,.09);x1=x*2.0+rng.uniform(-.03,.03);y1=rng.uniform(.02,.44);C.stems(g,[Vector((x,-.45,.16)),Vector(((x+x1)/2,(y1-.45)/2,.17)),Vector((x1,y1,.18))],.0035)
        for q in range(26):t=q/25;oval((x1+rng.uniform(-.005,.005),y1-.13+t*.15,.2+q*.001),.026,.35,f,rng.choice((25,155))+rng.uniform(-25,25),rng.uniform(-30,30),0)
    C.shot('lav',256,512,.5,1.)
def succ():
    C.scene();g=lm((.10,.20,.13),(.25,.36,.24),(.38,.46,.34),.45)
    for ri,(n,L,r) in enumerate(((13,.40,22),(11,.34,40),(8,.26,62),(5,.16,80))):
        for k in range(n):a=math.pi*(k+.5)/n if 1 else 0;oval((0,-.30,ri*.05),L*rng.uniform(.9,1.1),.13,g,180-math.degrees(a),rng.uniform(-10,10),-r*.3)
    C.shot('succ',256,256,1.,1.)
def daisy(nm,cols,mid):
    C.scene();l=lm(*G);M=[pm(a,b,mid) for a,b in cols]
    for k in range(130):x=rng.uniform(-.42,.42);oval((x,-.48+(.55*(1-(x/.5)**2)+.12)*rng.random(),k*.0015),rng.uniform(.09,.14),.22,l,rng.uniform(20,160),rng.uniform(-30,30),rng.uniform(-25,20))
    for k in range(24):x=rng.uniform(-.38,.38);flower((x,-.28+(.60*(1-(x/.5)**2)+.08)*rng.random()**.7,.3+k*.005),rng.uniform(.065,.085),rng.choice(M),11,30,.22,.08)
    C.shot(nm,256,256,1.,1.)
def basil():
    C.scene();l=lm((.075,.20,.020),(.19,.38,.055),(.35,.5,.15),.4)
    for k in range(260):r=.38*math.sqrt(rng.random());a=rng.uniform(0,6.28);oval((r*math.cos(a),r*math.sin(a)*.85-.05,k*.002),rng.uniform(.12,.18),.34,l,rng.uniform(0,360),rng.uniform(-30,30),rng.uniform(-30,10),.4)
    C.shot('basil',256,256,1.,1.)
petunia('petA',False);petunia('petB',True);bay();ivy();lav();succ();daisy('yel',[((.80,.48,.02),(.92,.68,.08))],(.35,.16,.02));basil();daisy('whi',[((.82,.80,.74),(.93,.92,.88))],(.70,.45,.04))
# washing, seen flat: sheet, shirt, trousers, striped towel   (128 x 256 each)
W=np.zeros((1024,2048,4),np.float32);yy,xx=np.mgrid[0:1024,0:512].astype(np.float32)/512
def poly(P):a=np.zeros((1024,512),np.uint8);cv2.fillPoly(a,[np.array([[x*512*8,y*512*8] for x,y in P],np.int32)],255,cv2.LINE_AA,3);return a.astype(np.float32)/255
SH=[[(.05,0),(.95,0),(.95,1.78),(.05,1.80)],[(.30,.0),(.42,.05),(.58,.05),(.70,.0),(.97,.62),(.80,.72),(.73,.50),(.74,1.36),(.26,1.36),(.27,.50),(.20,.72),(.03,.62)],[(.20,0),(.80,0),(.86,1.75),(.60,1.77),(.50,.55),(.40,1.77),(.14,1.75)],[(.14,0),(.86,0),(.86,1.22),(.14,1.20)]]
CO=[(.78,.76,.70),(.36,.50,.62),(.20,.22,.27),(.78,.74,.66)]
for i,(p,c) in enumerate(zip(SH,CO)):
    a=poly(p);fo=fbm(1024,3,3,10+i,3)[:, :512];f2=np.sin((xx*(5+i)+.35*fo+.12*yy)*2*np.pi)*(.4+.6*fo);sh=.86+.13*f2+.10*(fbm(1024,30,30,20+i,3)[:,:512]-.5);sh*=1-.25*np.exp(-yy/.04);col=np.array(c)[None,None]*sh[...,None]
    if i==3:
        for y0 in(.15,.30,.90,1.05):m=((yy>y0)&(yy<y0+.07))[...,None];col=np.where(m,np.array((.55,.07,.06))*sh[...,None],col)
    if i==0:
        m=(yy>1.55)&(yy<1.60);col[m]*=.88
    if i==1:
        for q in range(5):cv2.circle(col,(256,130+q*125),7,(.75,.74,.70),-1)
        m=np.abs(xx-.5)<.012;col[m&(yy>.06)]*=.78
    W[:,i*512:(i+1)*512,:3]=np.clip(col,0,1)**(1/2.2);W[:,i*512:(i+1)*512,3]=a
w8=(cv2.resize(W,(512,256),interpolation=cv2.INTER_AREA)*255).astype(np.uint8);w8[...,:3]=w8[...,2::-1]
def fill(A):
    al=A[...,3].astype(np.float32)/255;bgr=A[...,:3].astype(np.float32);w=(al>.5).astype(np.float32);col=bgr*w[...,None];out=col.copy();acc=w.copy()
    for s in(2,5,12,30):
        q=cv2.GaussianBlur(col,(0,0),s);bw=cv2.GaussianBlur(w,(0,0),s);m=(acc<.5)&(bw>.004);out[m]=(q/np.maximum(bw,1e-4)[...,None])[m];acc[m]=1
    A[...,:3]=np.where((al>.5)[...,None],bgr,out).clip(0,255);return A
rd=lambda n:cv2.imread('tex/card_%s.png'%n,-1)
A=cv2.imread('tex/HouseCards.png',-1)
for n,x,y in(('succ',512,512),('yel',768,512),('basil',512,768),('whi',768,768)):A[y:y+256,x:x+256]=fill(rd(n))
A[768:1024,0:512]=fill(w8);cv2.imwrite('tex/HouseCards.png',A)
B=np.zeros((1024,1024,4),np.uint8)
for n,x,y in(('petA',0,0),('petB',512,0),('bay',0,512),('lav',512,512),('ivy',768,512)):q=rd(n);B[y:y+q.shape[0],x:x+q.shape[1]]=q
cv2.imwrite('tex/HouseCards2.png',fill(B))
f=lambda Q:(Q[...,:3]*(Q[...,3:]/255.)+185*(1-Q[...,3:]/255.)).astype(np.uint8)
cv2.imwrite('hk/cards.jpg',np.hstack([f(A),f(B)]))
