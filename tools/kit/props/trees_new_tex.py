"""Leaf sheets (painted) and bark for the three new trees: lemon, date palm, oleander. From the repo root:
python3 tools/kit/props/trees_new_tex.py assets/textures godot/kit/props/trees_new
Same method as trees_tex.py (which makes the five older trees and is not changed by this file): four 512 px cells per
sheet, each a sprig growing up from the bottom middle. The palm's trunk is drawn here too (old leaf bases in a crosshatch),
with a CC0 photo (Bark001) laid over it for the grain. Notes: TREES.md."""
import sys, os, math, random, numpy as np, cv2, cairocffi as cairo
SRC, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)
C = 512
def mix(a,b,t): return tuple(a[i]+(b[i]-a[i])*t for i in range(3))
def rgb(*c): return tuple(x/255 for x in c)
def jit(c,r,a=.06):
    k=1+r.uniform(-a,a)*1.5; return tuple(max(0,min(1,x*k+r.uniform(-a,a)*.25)) for x in c)
def lance(g,x,y,ang,L,W,col,rib=None,blunt=.5,edge=.55):
    """one simple leaf, growing from x,y along ang (radians, up = 0); the same leaf as trees_tex.py"""
    g.save(); g.translate(x,y); g.rotate(ang)
    g.move_to(0,0); g.curve_to(-W*.75,-L*.25,-W*.6*(.6+blunt),-L*(.55+.3*blunt),0,-L); g.curve_to(W*.6*(.6+blunt),-L*(.55+.3*blunt),W*.75,-L*.25,0,0)
    p=cairo.LinearGradient(-W/2,0,W/2,0); hi,lo=mix(col,(1,1,.85),.16),mix(col,(0,.03,0),.22)
    for t,c in((0,col),(.48,hi),(.52,lo),(1,col)): p.add_color_stop_rgb(t,*c)
    g.set_source(p); g.fill_preserve(); g.set_source_rgba(*mix(col,(0,0,0),edge),.55); g.set_line_width(1.1); g.stroke()
    if rib: g.move_to(0,0); g.line_to(0,-L*.9); g.set_source_rgba(*rib,.7); g.set_line_width(max(1,W*.06)); g.stroke()
    g.restore()
def twig(g,pts,w,col):
    g.set_source_rgb(*col); g.set_line_cap(cairo.LINE_CAP_ROUND)
    for i in range(len(pts)-1): g.set_line_width(w*(1-.7*i/len(pts))); g.move_to(*pts[i]); g.line_to(*pts[i+1]); g.stroke()
def walk(x,y,a,L,n,r,bend=.12):
    P=[(x,y)];A=[a]
    for i in range(n): a+=r.uniform(-bend,bend); x+=math.sin(a)*L/n; y-=math.cos(a)*L/n; P.append((x,y));A.append(a)
    return P,A

# ---------- lemon: glossy oval leaves, lemons hanging among them (cell 0: three, cell 1: two, cells 2-3: none)
def lemon_fruit(g,x,y,ang,L,r):
    W=L*.72; g.save(); g.translate(x,y); g.rotate(ang)
    g.set_source_rgb(*rgb(92,90,40)); g.set_line_width(3); g.move_to(0,-6); g.line_to(0,4); g.stroke()
    g.translate(0,4+L/2); g.save(); g.scale(W/2,L/2); g.arc(0,0,1,0,2*math.pi); g.restore()
    g.move_to(-3,L/2-2); g.line_to(0,L/2+5); g.line_to(3,L/2-2)
    base=jit(rgb(236,204,46),r,.05); p=cairo.RadialGradient(-W*.22,-L*.18,1,0,0,L*.62)
    p.add_color_stop_rgb(0,*mix(base,(1,1,.8),.45)); p.add_color_stop_rgb(.45,*base); p.add_color_stop_rgb(1,*mix(base,rgb(120,90,10),.55))
    g.set_source(p); g.fill_preserve(); g.set_source_rgba(.35,.27,.02,.6); g.set_line_width(1.2); g.stroke(); g.restore()
def lemon(g,r,fruit):
    tw=rgb(96,84,58); S=[]; P,A=walk(C/2,C-6,0,430,11,r,.1); S.append((P,A,7))
    for k in range(2,10):
        for s in(-1,1):
            if r.random()<.8: L=(200-14*k)*r.uniform(.75,1.1); S.append((*walk(*P[k],A[k]+s*r.uniform(.6,1.0),L,max(3,int(L/32)),r,.14),4))
    LV=[]
    for P,A,w in S:
        twig(g,P,w,tw)
        for k in range(1,len(P)):
            for s in(-1,1): LV.append((r.random(),*P[k],A[k]+s*r.uniform(.5,1.05),r.uniform(56,74)))
        LV.append((1,*P[-1],A[-1],66))
    LV.sort(); spots=[S[i][0][len(S[i][0])//2] for i in r.sample(range(1,len(S)),min(fruit,len(S)-1))]
    for j,(t,x,y,a,L) in enumerate(LV):
        if spots and j==int(len(LV)*.92):
            for (fx,fy) in spots: lemon_fruit(g,fx,fy,r.uniform(-.35,.35),r.uniform(72,84),r)
        c=mix(rgb(20,44,22),rgb(70,110,44),t)
        if r.random()<.18: c=mix(c,rgb(118,146,60),.5)
        lance(g,x,y,a,L,L*.5,jit(c,r,.05),mix(c,(1,1,.85),.35),.75)

# ---------- oleander: narrow leaves in threes, pink clusters at the tips (cells 0-1: big cluster, 2: small, 3: none)
def flower(g,x,y,R,col,r):
    g.save(); g.translate(x,y); g.rotate(r.uniform(0,6.3))
    for i in range(5):
        g.save(); g.rotate(i*2*math.pi/5); g.move_to(0,0); g.curve_to(-R*.55,-R*.25,-R*.55,-R*1.0,0,-R); g.curve_to(R*.75,-R*.9,R*.35,-R*.2,0,0)
        p=cairo.LinearGradient(0,0,0,-R); p.add_color_stop_rgb(0,*mix(col,rgb(150,30,80),.45)); p.add_color_stop_rgb(.5,*col); p.add_color_stop_rgb(1,*mix(col,(1,1,1),.1))
        g.set_source(p); g.fill_preserve(); g.set_source_rgba(*mix(col,rgb(110,20,60),.6),.5); g.set_line_width(.8); g.stroke(); g.restore()
    g.arc(0,0,R*.16,0,2*math.pi); g.set_source_rgb(*rgb(250,220,190)); g.fill(); g.restore()
def cluster(g,x,y,R,n,r):
    pts=[]
    for i in range(n):
        a=i*2.4; q=R*math.sqrt((i+.5)/n); pts.append((r.random()*.4+(1-q/R),x+math.cos(a)*q*1.15,y-R*.35+math.sin(a)*q*.8))
    g.set_source_rgb(*rgb(100,90,60)); g.set_line_width(2)
    for _,px,py in pts: g.move_to(x,y+R*.4); g.line_to(px,py); g.stroke()
    for t,px,py in sorted(pts):
        flower(g,px,py,r.uniform(13,17),jit(mix(rgb(204,48,112),rgb(238,98,156),min(1,t)),r,.05),r)
def oleander(g,r,big):
    tw=rgb(88,96,62); P,A=walk(C/2,C-6,r.uniform(-.1,.1),400 if big else 440,9,r,.08); twig(g,P,8,tw); LV=[]; tips=[]
    for s_ in(-1,1):
        Q,B=walk(*P[3],A[3]+s_*r.uniform(.5,.7),250,5,r,.08); twig(g,Q,5,tw); tips.append(Q[-1])
        for k in range(1,6):
            for j in range(3): LV.append((k/6+r.uniform(-.2,.2),*Q[k],B[k]+(j-1)*r.uniform(.55,.8)+r.uniform(-.25,.25),r.uniform(100,130)*(1-.25*k/6)))
    for k in range(1,10):
        for j in range(3):
            a=A[k]+(j-1)*r.uniform(.55,.8)+r.uniform(-.25,.25)+(.3 if j==1 else 0)*(1 if k%2 else -1); L=r.uniform(115,150)*(1-.25*k/10)
            LV.append((k/10+r.uniform(-.2,.2),*P[k],a,L))
    LV.sort()
    for t,x,y,a,L in LV:
        c=mix(rgb(28,50,26),rgb(78,110,56),max(0,min(1,t)))
        lance(g,x,y,a,L,L*.2,jit(c,r,.05),mix(c,rgb(210,220,170),.45),.15,.4)
    if big: cluster(g,P[-1][0],P[-1][1]+25,84 if big>1 else 56,24 if big>1 else 12,r)
    if big>1:
        for x,y in tips: cluster(g,x,y+18,50,10,r)

# ---------- date palm: one frond per cell, rachis up the middle, leaflets out to both edges (cell 3: an older, yellower frond)
def frond(g,r,old):
    base=rgb(96,98,54) if old else rgb(32,60,34); tip=rgb(132,122,70) if old else rgb(72,104,60); LF=[]
    for side in(-1,1):
        y=C-10
        while y>10:
            t=(C-10-y)/(C-20); spine=t<.12; y-=r.uniform(6.0,8.5)*(1.4 if spine else 1)
            L=(C/2-8)*(r.uniform(.35,.6) if spine else r.uniform(.82,1.0)); fw=(1-t)**.25
            LF.append((r.random(),side,y,L,t,spine))
    LF.sort()
    for q,side,y,L,t,spine in LF:
        c=jit(mix(base,tip,q*.7+t*.3),r,.06)
        if spine: c=mix(c,rgb(170,160,96),.5)
        rise=r.uniform(50,80)*(1-.5*t); droop=r.uniform(-30,10); w=r.uniform(2.6,3.6)*(.6 if spine else 1)
        x0=C/2; x1=C/2+side*L; y1=y-rise
        g.move_to(x0,y-w); g.curve_to(x0+side*L*.4,y-rise*.7-w,x0+side*L*.8,y1-droop*.5,x1,y1+droop*.2)
        g.curve_to(x0+side*L*.8,y1-droop*.5+w*1.2,x0+side*L*.4,y-rise*.7+w,x0,y+w); g.close_path()
        p=cairo.LinearGradient(x0,0,x1,0); p.add_color_stop_rgb(0,*mix(c,(0,0,0),.25)); p.add_color_stop_rgb(.5,*c); p.add_color_stop_rgb(1,*mix(c,(1,1,.8),.12))
        g.set_source(p); g.fill()
    for w,col in((9,rgb(70,70,36)),(5,mix(base,rgb(200,190,120),.55))):
        g.set_source_rgb(*col); g.set_line_cap(cairo.LINE_CAP_ROUND)
        for i in range(8): y0=C-4-(C-12)*i/8; y1=C-4-(C-12)*(i+1)/8; g.set_line_width(w*(1-.8*i/8)); g.move_to(C/2,y0); g.line_to(C/2,y1); g.stroke()

def sheet(name,fns,seed,tint=(1,1,1),scale=.9):
    S=cairo.ImageSurface(cairo.FORMAT_ARGB32,2*C,2*C)
    for i in range(4):
        g=cairo.Context(S); g.rectangle((i%2)*C+3,(i//2)*C+3,C-6,C-6); g.clip(); g.translate((i%2)*C,(i//2)*C)
        g.translate(C/2,C-6); g.scale(scale,scale); g.translate(-C/2,-C+6); fns[i](g,random.Random(seed+i))
    a=np.frombuffer(bytes(S.get_data()),np.uint8).reshape(2*C,2*C,4).copy()
    al=a[...,3:4].astype(np.float32)/255; col=np.where(al>0,a[...,:3]/np.maximum(al,1e-3),0).clip(0,255)
    acc,w=col*al,al.copy(); out,fill=acc.copy(),w.copy()
    for s in(2,6,20,80):
        b=cv2.GaussianBlur(acc,(0,0),s); bw=cv2.GaussianBlur(w,(0,0),s)[...,None]; k=(fill<.02); out=np.where(k,b/np.maximum(bw,1e-5)*.999,out); fill=np.where(k&(bw>1e-3),1,fill)
    col=np.where(al>.02,col,out).clip(0,255); col=(col*np.array(tint[::-1],np.float32)).clip(0,255)
    cv2.imwrite(f'{OUT}/{name}_leaf.png',np.dstack([col,a[...,3]]).astype(np.uint8)); print(name,'cover %.2f'%al.mean())

def bark(name,src,dark,light,contrast,blur=0,n=1.0):
    """as in trees_tex.py: the photo's grey detail, recoloured between two colours"""
    q=lambda k:cv2.resize(cv2.imread(f'{SRC}/{src}/{src}_{k}.jpg'),(512,512),interpolation=cv2.INTER_AREA).astype(np.float32)
    c=q('color').mean(2); c=c-cv2.GaussianBlur(c,(0,0),60,borderType=cv2.BORDER_REFLECT)
    if blur: c=cv2.GaussianBlur(c,(0,0),blur)
    t=np.clip(.5+c/c.std()*.2*contrast,0,1)[...,None]; o=np.array(dark[::-1],np.float32)*(1-t)+np.array(light[::-1],np.float32)*t
    cv2.imwrite(f'{OUT}/{name}_bark.jpg',o.clip(0,255).astype(np.uint8),[1,90])
    nm=q('normal'); nm=128+(nm-128)*np.array([1,n,n],np.float32); nm[...,0]=np.maximum(nm[...,0],140); cv2.imwrite(f'{OUT}/{name}_bark_n.jpg',nm.clip(0,255).astype(np.uint8),[1,92])

def palm_bark():
    """old leaf bases: a lattice of diamonds (the crosshatch), each a stub raised at its lower edge, dark grooves between; tiles"""
    N=512; y,x=np.mgrid[0:N,0:N].astype(np.float32)/N; rs=np.random.RandomState(9); n=5
    a=(x+y)*n; b=(x-y)*n; fa=a%1-.5; fb=b%1-.5; ia=np.floor(a).astype(int)%n; ib=np.floor(b).astype(int)%(2*n)
    cid=rs.rand(n,2*n).astype(np.float32)[ia,ib]
    d=np.maximum(np.abs(fa),np.abs(fb))*2                       # 0 middle .. 1 edge
    vy=(fa-fb)                                                   # +: lower part of the diamond (image rows grow downwards)
    h=np.clip(1-d,0,1)**.6*(1+.35*np.clip(vy,0,1))
    groove=np.clip((d-.82)/.18,0,1)**1.5
    q=lambda k:cv2.resize(cv2.imread(f'{SRC}/Bark001/Bark001_{k}.jpg'),(N,N),interpolation=cv2.INTER_AREA).astype(np.float32)
    ph=q('color').mean(2); ph=(ph-cv2.GaussianBlur(ph,(0,0),40,borderType=cv2.BORDER_REFLECT)); ph/=ph.std()
    fib=cv2.resize(cv2.GaussianBlur(rs.rand(N,N//16).astype(np.float32),(0,0),.8),(N,N)); fib=(fib-fib.mean())/fib.std()
    H=h*.9-groove*.5+.06*ph+.04*fib
    t=np.clip(.30+.55*h+.07*ph+.05*fib+.18*(cid-.5)-.25*np.clip(vy,0,1)*h,0,1)[...,None]
    dark=np.array((46,36,28)[::-1],np.float32); light=np.array((176,146,104)[::-1],np.float32)
    o=dark*(1-t)+light*t; o*=(1-.6*groove)[...,None]
    cv2.imwrite(f'{OUT}/palm_bark.jpg',o.clip(0,255).astype(np.uint8),[1,90])
    Hb=cv2.GaussianBlur(H,(0,0),1.2,borderType=cv2.BORDER_WRAP if False else cv2.BORDER_REFLECT); gx=(np.roll(Hb,-1,1)-np.roll(Hb,1,1))*N/60; gy=(np.roll(Hb,-1,0)-np.roll(Hb,1,0))*N/60
    nv=np.dstack([-gx,gy,np.ones_like(gx)]); nv/=np.linalg.norm(nv,axis=2,keepdims=True)
    enc=((nv*.5+.5)*255).clip(0,255); cv2.imwrite(f'{OUT}/palm_bark_n.jpg',enc[...,::-1].astype(np.uint8),[1,92])

sheet('lemon',[lambda g,r:lemon(g,r,4),lambda g,r:lemon(g,r,3),lambda g,r:lemon(g,r,2),lambda g,r:lemon(g,r,0)],100)
sheet('oleander',[lambda g,r:oleander(g,r,2),lambda g,r:oleander(g,r,2),lambda g,r:oleander(g,r,1),lambda g,r:oleander(g,r,0)],120)
sheet('palm',[lambda g,r:frond(g,r,False)]*3+[lambda g,r:frond(g,r,True)],140,scale=1.0)
bark('lemon','Bark002',(84,66,52),(150,124,98),.75,1.0,.5)
bark('oleander','Bark002',(78,74,62),(146,138,118),.6,1.2,.4)
palm_bark()
