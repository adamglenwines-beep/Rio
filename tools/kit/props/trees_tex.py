"""Leaf sprig sheets (painted) and bark (CC0 photos, recoloured) for the five trees. From the repo root:
python3 tools/kit/props/trees_tex.py assets/textures godot/kit/props/trees"""
import sys, os, json, math, random, numpy as np, cv2, cairocffi as cairo
SRC, OUT = sys.argv[1], sys.argv[2]
C = 512
def mix(a,b,t): return tuple(a[i]+(b[i]-a[i])*t for i in range(3))
def rgb(*c): return tuple(x/255 for x in c)
def jit(c,r,a=.06):
    k=1+r.uniform(-a,a)*1.5; return tuple(max(0,min(1,x*k+r.uniform(-a,a)*.25)) for x in c)

def lance(g,x,y,ang,L,W,col,rib=None,blunt=.5):
    """one simple leaf, growing from x,y along ang (radians, up = 0)"""
    g.save(); g.translate(x,y); g.rotate(ang)
    def outline():
        g.move_to(0,0); g.curve_to(-W*.75,-L*.25,-W*.6*(.6+blunt),-L*(.55+.3*blunt),0,-L)
        g.curve_to(W*.6*(.6+blunt),-L*(.55+.3*blunt),W*.75,-L*.25,0,0)
    p=cairo.LinearGradient(-W/2,0,W/2,0)
    hi,lo=mix(col,(1,1,.85),.16),mix(col,(0,.03,0),.22)
    for t,c in((0,col),(.48,hi),(.52,lo),(1,col)): p.add_color_stop_rgb(t,*c)
    outline(); g.set_source(p); g.fill_preserve(); g.set_source_rgba(*mix(col,(0,0,0),.55),.55); g.set_line_width(1.1); g.stroke()
    if rib: g.move_to(0,0); g.line_to(0,-L*.9); g.set_source_rgba(*rib,.7); g.set_line_width(max(1,W*.06)); g.stroke()
    g.restore()
def twig(g,pts,w,col):
    g.set_source_rgb(*col); g.set_line_cap(cairo.LINE_CAP_ROUND)
    for i in range(len(pts)-1):
        g.set_line_width(w*(1-.7*i/len(pts))); g.move_to(*pts[i]); g.line_to(*pts[i+1]); g.stroke()
def walk(x,y,a,L,n,r,bend=.12):
    P=[(x,y)];A=[a]
    for i in range(n):
        a+=r.uniform(-bend,bend); x+=math.sin(a)*L/n; y-=math.cos(a)*L/n; P.append((x,y));A.append(a)
    return P,A

def pine(g,r):
    tw=rgb(98,66,42); ends=[]
    for a,L in((-.75,190),(.75,190),(-.38,265),(.38,265),(0,290)):
        P,A=walk(C/2,C-8,a+r.uniform(-.08,.08),L*r.uniform(.9,1.05),6,r,.06); twig(g,P,9,tw); ends+=[(P[k],A[k],k/6) for k in(2,3,4,5,6)]
    N=[]
    for (x,y),a,k in ends:
        for i in range(19):
            b=a+r.gauss(0,.50); N.append((r.random()*.7+.3*k,x,y,b*.9,r.uniform(80,185)*(.62+.35*k)))
    N.sort()
    for t,x,y,b,L in N:
        c=jit(mix(rgb(26,42,18),rgb(138,154,84),t**1.5),r,.07); g.save(); g.translate(x+r.uniform(-7,7),y+r.uniform(-7,7)); g.rotate(b)
        bow=r.uniform(-12,12); w=r.uniform(2.6,3.9); g.move_to(-w,0); g.curve_to(-w+bow*.4,-L*.5,bow*.7,-L*.8,bow,-L); g.curve_to(bow*.7+w,-L*.8,w+bow*.4,-L*.5,w,0)
        p=cairo.LinearGradient(0,0,0,-L); p.add_color_stop_rgb(0,*mix(c,(.05,.07,.02),.45)); p.add_color_stop_rgb(.6,*c); p.add_color_stop_rgb(1,*mix(c,rgb(176,182,104),.3)); g.set_source(p); g.fill(); g.restore()
def olive(g,r):
    tw=rgb(112,104,84); S=[]
    P,A=walk(C/2,C-6,0,440,12,r,.1); S.append((P,A,7))
    for k in range(2,11):
        for s in(-1,1):
            if r.random()<.86:
                L=(215-15*k)*r.uniform(.75,1.15); q=walk(*P[k],A[k]+s*r.uniform(.55,.95),L,max(3,int(L/30)),r,.12); S.append((*q,4))
    LV=[]
    for P,A,w in S:
        twig(g,P,w,tw)
        for k in range(1,len(P)):
            for s in(-1,1): LV.append((r.random(),*P[k],A[k]+s*r.uniform(.4,.95),r.uniform(48,78)))
        LV.append((1,*P[-1],A[-1],62))
    LV.sort()
    for t,x,y,a,L in LV:
        c=mix(rgb(72,84,58),rgb(152,162,126),t)
        if r.random()<.24: c=mix(c,rgb(196,200,178),.65)
        lance(g,x,y,a,L,L*.235,jit(c,r,.05),mix(c,(1,1,.9),.4),.35)
def cypress(g,r):
    S=[]
    P,A=walk(C/2,C-4,0,480,16,r,.05); S.append((P,A,1))
    for k in range(0,15):
        for s in(-1,1):
            for _ in(0,1):
                L=(190*math.sin(math.pi*min(1,(k+4)/18))**.9+14)*r.uniform(.7,1.1); S.append((*walk(*P[k],s*r.uniform(.22,.62),L,max(3,int(L/17)),r,.1),r.random()))
    S.sort(key=lambda q:q[2])
    for P,A,t in S:
        for k in range(len(P)):
            f=k/len(P)
            for s in(-1,0,1):
                c=mix(rgb(24,38,18),rgb(92,118,54),min(1,t*.62+f*.4)); L=r.uniform(26,44)*(1.1-.3*f); a=A[k]+s*r.uniform(.3,.6)
                lance(g,*P[k],a,L,L*.36,jit(c,r,.08),None,.5)
def figleaf(g,x,y,ang,L,col,r,sq):
    g.save(); g.translate(x,y); g.rotate(ang); g.scale(sq,1)
    lob=[(-2.15,.50),(-1.02,.80),(0,1.0),(1.02,.80),(2.15,.50)]; cy=-L*.36; pts=[]
    for i in range(121):
        th=-math.pi+2*math.pi*i/120; v=.36
        for m,h in lob: v=max(v,h*.66*math.exp(-((th-m)/.43)**2)+.24*math.exp(-((th-m)/.70)**2))
        v*=1+.025*math.sin(th*31); 
        if abs(abs(th)-math.pi)<.25: v*=.45
        pts.append((math.sin(th)*v*L*.74,cy-math.cos(th)*v*L*.74))
    g.move_to(*pts[0]); [g.line_to(*p) for p in pts[1:]]; g.close_path()
    p=cairo.LinearGradient(-L*.5,-L*.8,L*.5,0); p.add_color_stop_rgb(0,*mix(col,rgb(190,214,110),.28)); p.add_color_stop_rgb(.5,*col); p.add_color_stop_rgb(1,*mix(col,rgb(18,40,12),.38))
    g.set_source(p); g.fill_preserve(); g.set_source_rgba(.07,.14,.04,.7); g.set_line_width(1.6); g.stroke()
    g.set_line_cap(cairo.LINE_CAP_ROUND)
    for m,h in lob:
        e=(math.sin(m)*h*L*.6,cy-math.cos(m)*h*L*.6); b=(0,cy+L*.26); g.set_source_rgba(*rgb(188,206,130),.8); g.set_line_width(2.6); g.move_to(*b); g.line_to(*e); g.stroke()
        g.set_line_width(1.1); g.set_source_rgba(*rgb(178,200,120),.5)
        for q in(.4,.58,.76):
            x0,y0=b[0]+(e[0]-b[0])*q,b[1]+(e[1]-b[1])*q
            for s in(-1,1): g.move_to(x0,y0); g.line_to(x0+math.sin(m+s*.8)*L*.11,y0-math.cos(m+s*.8)*L*.11); g.stroke()
    g.restore()
def fig(g,r):
    tw=rgb(120,122,70); P,A=walk(C/2,C-4,0,215,6,r,.1); twig(g,P,13,tw); LV=[]
    for k,s,a in((3,-1,1.5),(3,1,1.42),(5,-1,.86),(5,1,.8),(6,0,0)): LV.append((k,P[k],s*a+r.uniform(-.13,.13) if s else r.uniform(-.15,.15)))
    for i,(k,(x,y),a) in enumerate(LV):
        st=46 if k<6 else 14; x2,y2=x+math.sin(a)*st,y-math.cos(a)*st; twig(g,[(x,y),(x2,y2)],6,rgb(150,166,96))
        figleaf(g,x2,y2,a,r.uniform(232,262)*(1 if k<6 else .95),jit(mix(rgb(62,98,34),rgb(122,158,66),i/4),r,.05),r,r.uniform(.78,1))
def carob(g,r):
    tw=rgb(100,70,48); P,A=walk(C/2,C-4,0,330,9,r,.1); twig(g,P,8,tw); F=[]
    for k in range(1,10):
        for s in(-1,1):
          if k%2==(s>0) or r.random()<.35: F.append((k/9+r.uniform(-.25,.25),P[k],A[k]+s*r.uniform(.5,1.15)*(1.15-.045*k),r.uniform(155,205)))
    F.append((1.2,P[-1],0,150)); F.sort(key=lambda f:f[0])
    for t,(x,y),a,L in F:
        n=5; Q,B=walk(x,y,a,L,n,r,.07); twig(g,Q,4,tw)
        base=mix(rgb(40,60,28),rgb(112,140,70),max(0,min(1,t*.85)))
        for k in range(1,n+1):
            for s in(-1,1): lance(g,*Q[k],B[k]+s*r.uniform(.75,1.05),r.uniform(42,52),r.uniform(27,33),jit(mix(base,rgb(150,172,100) if r.random()<.5 else rgb(24,40,16),r.uniform(.05,.42)),r,.06),mix(base,(1,1,.8),.35),1.0)
        lance(g,*Q[-1],B[-1],50,38,jit(base,r,.06),mix(base,(1,1,.8),.35),1.0)

TINT=json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'trees_tint.json')))
def sheet(name,fn,seed):
    S=cairo.ImageSurface(cairo.FORMAT_ARGB32,2*C,2*C)
    for i in range(4):
        g=cairo.Context(S); g.rectangle((i%2)*C+3,(i//2)*C+3,C-6,C-6); g.clip(); g.translate((i%2)*C,(i//2)*C)
        g.translate(C/2,C-6); g.scale(.9,.9); g.translate(-C/2,-C+6); fn(g,random.Random(seed+i))
    a=np.frombuffer(bytes(S.get_data()),np.uint8).reshape(2*C,2*C,4).copy()
    al=a[...,3:4].astype(np.float32)/255; col=np.where(al>0,a[...,:3]/np.maximum(al,1e-3),0).clip(0,255)
    # bleed colour outwards so edges never go black or white
    acc,w=col*al,al.copy(); out,fill=acc.copy(),w.copy()
    for s in(2,6,20,80):
        b=cv2.GaussianBlur(acc,(0,0),s); bw=cv2.GaussianBlur(w,(0,0),s)[...,None]; k=(fill<.02); out=np.where(k,b/np.maximum(bw,1e-5)*.999,out); fill=np.where(k&(bw>1e-3),1,fill)
    col=np.where(al>.02,col,out).clip(0,255)
    col=(col*np.array(TINT.get(name,[1,1,1])[::-1],np.float32)).clip(0,255)
    cv2.imwrite(f'{OUT}/{name}_leaf.png',np.dstack([col,a[...,3]]).astype(np.uint8)); print(name,'cover %.2f'%al.mean())

def bark(name,src,dark,light,contrast,blur=0,blotch=None,n=1.0):
    q=lambda k:cv2.resize(cv2.imread(f'{SRC}/{src}/{src}_{k}.jpg'),(512,512),interpolation=cv2.INTER_AREA).astype(np.float32)
    c=q('color').mean(2); lo=cv2.GaussianBlur(c,(0,0),60,borderType=cv2.BORDER_WRAP if False else cv2.BORDER_REFLECT); c=c-lo
    if blur: c=cv2.GaussianBlur(c,(0,0),blur)
    t=np.clip(.5+c/c.std()*.2*contrast,0,1)[...,None]
    o=np.array(dark[::-1],np.float32)*(1-t)+np.array(light[::-1],np.float32)*t
    rs=np.random.RandomState(5)
    def noise(k):
        z=rs.rand(k,k).astype(np.float32); z=np.tile(z,(3,3)); return cv2.resize(z,(1536,1536),interpolation=cv2.INTER_CUBIC)[512:1024,512:1024,None]
    o*=.88+.24*noise(6)
    if blotch is not None: m=np.clip((noise(9)*.6+noise(22)*.4-.56)*7,0,1); o=o*(1-.6*m)+np.array(blotch[::-1],np.float32)*.6*m
    cv2.imwrite(f'{OUT}/{name}_bark.jpg',o.clip(0,255).astype(np.uint8),[1,90])
    nm=q('normal'); nm=128+(nm-128)*np.array([1,n,n],np.float32); nm[...,0]=np.maximum(nm[...,0],140); cv2.imwrite(f'{OUT}/{name}_bark_n.jpg',nm.clip(0,255).astype(np.uint8),[1,92])
sheet('stone_pine',pine,1); sheet('olive',olive,20); sheet('cypress',cypress,40); sheet('fig',fig,60); sheet('carob',carob,80)
bark('stone_pine','Bark001',(52,33,26),(150,108,86),1.0)
bark('olive','Bark002',(58,50,40),(168,154,132),1.25)
bark('cypress','Bark002',(70,52,40),(150,124,102),1.1)
bark('fig','Bark002',(84,82,76),(140,136,127),.6,1.2,(168,164,154),.35)
bark('carob','Bark001',(38,29,22),(122,100,80),1.0)
