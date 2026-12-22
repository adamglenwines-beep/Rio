import sys,types,json,os;sys.path.insert(0,'/home/claude/w');os.chdir('/home/claude/w')
C=types.ModuleType('C');exec(open('cards.py').read().split("W=('vineA'")[0],C.__dict__)
from kit2 import *
def geran(nm,sd,trail):
    rng=random.Random(sd);C.scene()
    s=Mt('gl','lc');u,v,w=s.sep(s.co);i=s.nd('ShaderNodeObjectInfo').outputs['Random'];c=s.mix(i,(.055,.135,.020),(.150,.270,.050));c=s.mix(s.mul(s.mp(u,.40,.55),s.mp(u,.82,.68),.55),c,(.035,.060,.015));c=s.mix(s.mp(v,.6,.95,0,.4),c,(.28,.38,.13));lm=s.done(c,None,rough=.6)
    def fl(a,b,n):s=Mt(n,'lc');u,v,w=s.sep(s.co);i=s.nd('ShaderNodeObjectInfo').outputs['Random'];return s.done(s.mix(i,a,b),None,rough=.6)
    red=fl((.48,.010,.012),(.80,.055,.035),'red');pk=fl((.62,.07,.17),(.88,.26,.36),'pk');br=C.brown();gs=Mt('gs');gs=gs.done(gs.mix(0.,(.13,.23,.05),(0.,0,0)),None)
    def leaf(p,R):
        N=40;vs=[(0,0,.0)];lc=[(0,1,0)]
        for q in(.35,.65,1.):
            for k in range(N):
                a=2*math.pi*k/N;r=q*(1+.07*math.cos(a*8)*q);r*=.35+.65*min(1,abs(a-math.pi)/.35) if abs(a-math.pi)<.35 else 1
                vs.append((r*math.cos(a),r*math.sin(a),.20*q*q+.05*math.cos(a*8)*q));lc.append((q,max(0,math.cos(a*8))**12,0))
        fs=[(0,1+k,1+(k+1)%N) for k in range(N)]+[(1+t*N+k,1+(t+1)*N+k,1+(t+1)*N+(k+1)%N,1+t*N+(k+1)%N) for t in(0,1) for k in range(N)]
        o=mk('l',vs,fs);setattr_(o,'lc',np.array([lc[i] for f in fs for i in f],np.float32));setm(o,lm);move(o,(0,0,0),(rng.uniform(-38,38),rng.uniform(-38,38),rng.uniform(0,360)),(R,)*3);move(o,p)
    def umbel(p,R,m):
        base=mk('f',*petals());setm(base,m)
        for k in range(26):
            z=1-(k+.5)/26*1.15;a=k*2.4;q=math.sqrt(max(0,1-z*z));d=Vector((q*math.cos(a),q*math.sin(a),z));o=dup(base,False);o.location=Vector(p)+d*R*rng.uniform(.62,.92);o.rotation_euler=(d.to_track_quat('Z','Y')@Euler_((0,0,rng.uniform(0,6)))).to_euler();o.scale=(R*.52,)*3
        bpy.data.objects.remove(base)
    from mathutils import Euler
    def Euler_(e):return Euler(e).to_quaternion()
    def petals():
        vs=[];fs=[]
        for k in range(5):
            a=k*2*math.pi/5;b=len(vs);vs.append((0,0,0))
            for t in np.linspace(-1,1,7):r=1.*(1-.18*t*t);vs.append((r*math.cos(a+t*.60),r*math.sin(a+t*.60),.16))
            fs+=[(b,b+1+q,b+2+q) for q in range(6)]
        return vs,fs
    H=.5
    if not trail:
        for k in range(9):x=rng.uniform(-.34,.34);C.stems(br if k%2 else gs,[Vector((x*.8,-H-.02,0)),Vector((x,-.2,.02)),Vector((x*1.15,.02,.04))],.007)
        for k in range(120):
            x=rng.uniform(-.45,.45);top=.10*(1-(x/.5)**2)+.04;y=-.47+(top+.47)*rng.random()**.8;leaf((x,y,k*.0022),rng.uniform(.050,.078))
        for k,(x,y) in enumerate(((-.34,.13),(-.17,.27),(.02,.19),(.20,.31),(.36,.15),(-.05,.38),(-.27,-.06),(.13,.02),(.30,-.10),(-.40,.0),(.42,.02),(-.12,.06),(.24,.08),(-.42,.24))):
            C.stems(gs,[Vector((x*.8,-.15,.10)),Vector((x*.95,y-.12,.26)),Vector((x,y,.33))],.006);umbel((x,y,.40+k*.004),rng.uniform(.050,.068),red if k not in(1,8) else pk)
    else:
        for k in range(7):
            x=(k-3)*.125;L=rng.uniform(.5,.9);C.stems(gs,[Vector((x,.5-t*L,.02+.02*math.sin(t*6+k))) for t in np.linspace(0,1,8)],.006)
            for q in range(17):t=q/16;leaf((x+rng.gauss(0,.045),.46-t*L,.03+q*.002+k*.01),rng.uniform(.042,.066)*(1.1-.35*t))
            if k%2==0 or k==3:umbel((x+rng.gauss(0,.03),.46-L*rng.uniform(.35,.9),.33),rng.uniform(.052,.066),red if k!=4 else pk)
    C.shot(nm,512,512,1.,1.)
geran('gerA',3,False);geran('gerB',5,True)
# wrought-iron scroll band, repeats every 0.44 m
S=4;W,Hh=512,256;a=np.zeros((Hh*S,W*S),np.uint8);k=W*S/.44
def spiral(cx,cz,R,a0,sg,turns=1.35,inner=.22):return [(cx+R*(1-(1-inner)*t)*math.cos(a0+sg*t*turns*2*math.pi),cz+R*(1-(1-inner)*t)*math.sin(a0+sg*t*turns*2*math.pi)) for t in np.linspace(0,1,90)]
def line(P,w=.0095):cv2.polylines(a,[np.array([[x*k*8,(.22-z)*k*8] for x,z in P],np.int32).reshape(-1,1,2)],False,255,int(w*k),cv2.LINE_AA,3)
for o in(0,.22,.44,-.22):
    for sg in(-1,1):
        c=o+.11
        line(spiral(c+sg*.052,.150,.044,-math.pi/2 if 1 else 0,-sg));line(spiral(c+sg*.052,.070,.044,math.pi/2,sg))
        line([(c+sg*.052,.106),(c,.110),(c,.110)])
    line([(o,-.01),(o,.23)],.012);cv2.circle(a,(int((o+.11)*k),int((.22-.110)*k)),int(.013*k),255,-1,cv2.LINE_AA)
al=cv2.resize(a,(W,Hh),interpolation=cv2.INTER_AREA).astype(np.float32)/255
b=cv2.GaussianBlur(al,(0,0),3.2);gy=cv2.Sobel(b,cv2.CV_32F,0,1);gx=cv2.Sobel(b,cv2.CV_32F,1,0);sh=np.clip(.5+1.6*(gy+gx*.6),0,1);nz=fbm(512,60,60,2,4)[:Hh,:W]
col=np.array([.036,.036,.042])[None,None]*(.55+1.9*sh)[...,None];col=col*(1-.55*np.clip((nz-.55)*4,0,1))[...,None]+np.array([.11,.045,.018])*(.55*np.clip((nz-.55)*4,0,1))[...,None]
srgb=(np.clip(col,0,1)**(1/2.2)*255).astype(np.uint8)
A=np.zeros((1024,1024,4),np.uint8)
for n,x,y in(('gerA',0,0),('gerB',512,0)):A[y:y+512,x:x+512]=cv2.imread('tex/card_%s.png'%n,-1)
A[512:768,0:512,:3]=srgb[...,::-1];A[512:768,0:512,3]=(al*255).astype(np.uint8)
al_=A[...,3].astype(np.float32)/255;bgr=A[...,:3].astype(np.float32);w_=(al_>.5).astype(np.float32);col=bgr*w_[...,None];out=col.copy();acc=w_.copy()
for s_ in(2,5,12,30):
    q=cv2.GaussianBlur(col,(0,0),s_);bw=cv2.GaussianBlur(w_,(0,0),s_);m=(acc<.5)&(bw>.004);out[m]=(q/np.maximum(bw,1e-4)[...,None])[m];acc[m]=1
A[...,:3]=np.where((al_>.5)[...,None],bgr,out).clip(0,255);cv2.imwrite('tex/HouseCards.png',A)
cv2.imwrite('hk/cards.jpg',(A[...,:3]*al_[...,None]+185*(1-al_[...,None])).astype(np.uint8))
