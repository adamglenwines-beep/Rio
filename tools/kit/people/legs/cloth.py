"""cloth.py: paints the trousers and boots of garment.py: colour + roughness, and the little bumps. Every dot of the picture knows where on the garment it lies (row, column, place at rest), so seams run
where the pieces are sewn together, the pocket sits on the seat, the cloth is worn pale at knee and thigh, and creases sit where a leg bends.
One picture: his left leg, his right leg, the turned-up end (both), the boot (both), the sole; the trunk of the shirt, its sleeves, their edges, the neck. bumps = the slope of a height in metres, as every other picture of the game has it."""
import numpy as np,cv2
from scipy.ndimage import gaussian_filter as gf
import garment as G
W,Hh=2048,1536;RECT=dict(leg0=(4,4,640,1016),leg1=(652,4,640,1016),cuff=(1300,4,744,150),upper=(1300,162,744,380),sole=(1300,550,744,64),flat=(1300,622,744,300),torso=(4,1028,1040,504),arm0=(1052,1028,496,250),arm1=(1052,1284,496,248),edge=(1556,1028,488,130),band=(1556,1166,488,60))
rng=np.random.default_rng(11)
def noise(h,w,sy,sx,wrap=False):
    n=gf(rng.standard_normal((h,w)),(sy,sx),mode=('nearest','wrap' if wrap else 'nearest'));return n/n.std()
st=lambda a,b,v:(lambda u:u*u*(3-2*u))(np.clip((v-a)/(b-a),0,1))
bell=lambda v,m,s:np.exp(-((v-m)/s)**2/2)
C3=lambda *c:np.array(c,float)
def spread(A,rc,h,w):
    """a table (rows, columns, ..) over a patch of dots: row and column of every dot -> values"""
    A=np.asarray(A,np.float32);return cv2.remap(A,rc[1].astype(np.float32),rc[0].astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE)
def slope(hgt,P):
    """height in metres and place of every dot -> the bump picture's three numbers"""
    gu=np.linalg.norm(np.gradient(P,axis=1),axis=2);gv=np.linalg.norm(np.gradient(P,axis=0),axis=2);gu=np.maximum(gf(gu,3),2e-4);gv=np.maximum(gf(gv,3),2e-4)
    x=-np.gradient(hgt,axis=1)/gu;y=np.gradient(hgt,axis=0)/gv;n=np.stack([x,y,np.ones_like(x)],2);return n/np.linalg.norm(n,axis=2,keepdims=True)
def mix(a,b,k): return a+(b-a)*k[...,None]
BASE,PALE,DEEP,THREAD=C3(58,68,85),C3(121,132,148),C3(22,28,40),C3(150,126,92)
def leg_table(g,s):
    """places of one half of the trousers as a table of rows and columns (the columns that end at the fork are filled in above it)"""
    X=g['X'];T=np.zeros((G.H+G.P-1,G.N+1,3))
    for j in range(G.H): T[j,:G.N]=X[g['leg'][s,j]];T[j,G.N]=X[g['leg'][s,j,0]]
    for j in range(1,G.P):
        r=G.H-1+j;T[r,G.C:G.N-G.C+1]=X[g['hip'][s,j]];T[r,:G.C]=T[r,G.C];T[r,G.N-G.C+1:]=T[r,G.N-G.C]
    return T
def denim(P,col,s,h,w):
    """colour, roughness, height of a piece of trouser leg; P place at rest, col column of every dot"""
    z=P[...,2];a=(col-G.N/2)*.0158                                               # metres from the side seam: before it negative, behind it positive
    fr,bk=col/(G.N/2)*180,None;f=G.N/4;b=G.N*3/4;hg=np.zeros((h,w));top=G.H-1
    # creases that worn trousers keep
    n1,n2=noise(h,w,14,40),noise(h,w,40,60)
    comb=lambda c0,z0,cs,zs,p,am,sl:am*bell(col,c0,cs)*bell(z,z0,zs)*np.sin(2*np.pi*((z-z0)+sl*(col-c0)*.0158*np.sign(col-c0+1e-6)+.011*n2)/p+n1*1.1)
    u_=(.45+.55*np.clip(.5+noise(h,w,16,30)*.6,0,1.3));hg+=1.45*u_*(comb(b-.6-s,.515+.012*s,3.8,.065,.043-.004*s,.0040,.35-.1*s)+comb(b-s,.225,6.,.055,.036+.005*s,.0028,.12+.1*s)+comb(f+s,.215+.01*s,5.,.045,.040,.0024,-.15)+comb(b-1.,.80,4.5,.030,.036,.0024,.35))
    wh=0
    for k,(sl,z1) in enumerate(((.30,.865),(.42,.845),(.18,.888))): d=z-(z1+sl*(col-5.5)*.0158);wh=wh+bell(d,0,.0045)*st(4.5,7,col)*(1-st(10.5,14.5,col))*(.8+.2*np.sin(k*3.))
    hg+=.0016*wh+.00035*noise(h,w,9,9)+.0005*noise(h,w,26,18)
    # worn pale
    fade=.50*bell(col,f+.4,3.6)*bell(z,.70,.12)+.60*bell(col,f+.3,3.0)*bell(z,.505,.055)+.36*bell(col,b-.4,3.8)*bell(z,.865,.075)+.22*bell(col,b,3.2)*bell(z,.66,.12)+.16*bell(col,b,4.)*bell(z,.33,.09)
    fade=fade*(1+.22*noise(h,w,22,16))+.080*noise(h,w,34,24)+.045*noise(h,w,12,10)
    ridge=gf(hg,1.2);ridge=ridge/.002;fade=fade+np.clip(ridge,-1.4,1.3)*.20*np.where(ridge>0,1,1.05)
    # threads: long pale ones, and the slanting rib
    warp=noise(h,w,15,.75);warp=.6*warp+.4*noise(h,w,42,1.1);yy,xx=np.mgrid[:h,:w];rib=np.sin((xx*.9+yy*.55)*2*np.pi/3.1);fade=fade+.050*warp+.020*rib+.030*rng.standard_normal((h,w));hg+=.00006*rib+.00005*warp
    # seams. d = metres to the seam, the seam allowance lies to one side of it and is puckered
    lines=np.zeros((h,w));dark=np.zeros((h,w));gu=.0158/ (w/G.N)
    def seam(d,along,wide=.010,two=True,high=.0011,on=1.):
        nonlocal hg,fade,dark
        pk=np.sin(2*np.pi*along/.019+1.5*np.sin(along*40))*.5+.5;body=st(-.0012,.0012,d)*(1-st(wide-.0015,wide+.0015,d));hg=hg+on*body*(high+.0005*pk)-on*.0007*bell(d,0,.0012);dark=dark+on*(.55*bell(d,-.0008,.0016)+.25*bell(d,wide+.0015,.002))
        fade=fade+on*body*(.10+.20*pk)-on*.10*bell(d,wide+.004,.003)*pk
        for q in((.0022,wide-.0022) if two else(.0022,)): lines[:]=np.maximum(lines,on*bell(d,q,.00055)*(np.sin(2*np.pi*along/.0042)>-.35))
    seam(a,z,.011,False,.0012)                                                   # side seam, laid to the back
    d0=np.where(col>G.N/2,(G.N-col),-col)*.0128;seam(d0,z,.009,True,.0010,(z<G.CROTCH+.02)*1.)      # inside seam
    up=st(top-.4,top+.2,spread(np.arange(G.H+G.P-1)[:,None]*np.ones(G.N+1),(P_rows(P),col),h,w)) if False else (z>G.CROTCH-.004)*1.
    for d,o in(((-(col-(G.N-G.C))*.0165-.0004,up*(col>G.N/2)),((col-G.C)*.0165-.0004,up*(col<G.N/2))) if s==0 else ()): dark+=o*.42*bell(d,0,.0011);hg-=o*.0008*bell(d,0,.0013);lines[:]=np.maximum(lines,.6*o*bell(d,.0030,.00055)*(np.sin(2*np.pi*z/.0042)>-.35))      # middle seam behind and before: one plain line
    if s==0: d=(col-G.C)*.0165-np.interp(z,[.86,.885,.92,1.1],[.0,.030,.036,.036]);lines[:]=np.maximum(lines,(bell(d,0,.0006)+bell(d,-.005,.0006))*(np.sin(2*np.pi*z/.0042)>-.35)*(z>.86)*(col<G.N/2))      # the fly
    # back pocket: a patch sewn on, its opening and its worn edges
    m=.110 ;p=np.array([(-.066,.944),(.066,.950),(.062,.842),(.0,.815),(-.062,.838)]);q=np.stack([a-m-.018,z],-1);sd=np.full((h,w),9.)
    for k in range(5):
        A,B=p[k],p[(k+1)%5];e=B-A;nn=np.array([-e[1],e[0]])/np.linalg.norm(e);sd=np.minimum(sd,-((q-A)@nn))
    on=st(-.0008,.0010,sd);hg+=on*.0016;edge=bell(sd,.0012,.0018);fade+=edge*.26*(1+.4*noise(h,w,5,5))-bell(sd,-.0025,.0022)*.20+on*.05+on*(.06*bell(q[...,1],.89,.03)*bell(q[...,0],0,.03));dark+=.7*bell(sd,-.0014,.0013)
    hem=(q[...,1]>np.interp(q[...,0],[-.066,.066],[.944,.950])-.016)*on;hg+=hem*.0008
    for o in(.0028,.0085): lines[:]=np.maximum(lines,bell(sd,o,.00055)*(np.sin(2*np.pi*(q[...,0]+q[...,1])/.0042)>-.35))
    dz=np.interp(q[...,0],[-.066,.066],[.944,.950])-.015-q[...,1];lines[:]=np.maximum(lines,bell(dz,0,.0006)*on*(np.sin(2*np.pi*q[...,0]/.0042)>-.35))
    # slanting front pocket
    d=(z-.985)-(-a-.115)*.0;t=np.clip((a+.118)/.118,0,1);line=1.02-.115*t;dd=(z-line)*.72;f_=(a<0)*(a>-.118);hg-=f_*st(-.0006,.0006,dd)*.0014;dark+=f_*.8*bell(dd,.0008,.0016);fade+=f_*.22*bell(dd,-.003,.0022);lines[:]=np.maximum(lines,f_*(bell(dd,-.0045,.0006)+bell(dd,-.0105,.0006))*(np.sin(2*np.pi*a/.0042)>-.35))
    # colour
    k=.17+fade*1.22;c=mix(np.broadcast_to(BASE,(h,w,3)),PALE,np.clip(k,0,1));c=mix(c,DEEP,np.clip(-k*1.3,0,.9));c=mix(c,DEEP*.75,np.clip(dark,0,1)*.62);c=mix(c,THREAD,np.clip(lines,0,1)*.42);hg+=lines*.00025
    # shade that never leaves: between the legs, behind the knee, under the turned-up end's edge
    sh=.34*st(.70,.86,z)*(bell(col,0,2.6)+bell(col,G.N,2.6))*(z<.90)+.16*bell(col,b,3)*bell(z,.51,.035)+.20*st(.175,.150,z)
    grime=np.clip(noise(h,w,34,30)*.5-.35,0,1)*.20+.16*st(.32,.16,z);c=c*(1-np.clip(sh,0,.6))[...,None];c=mix(c,C3(104,96,84),np.clip(grime,0,.4)*.6)
    return c,.90-.05*np.clip(fade,0,1),hg
def P_rows(P): return P[...,2]
def cuff_cloth(R,h,w):
    """the turned-up end: the pale wrong side of the cloth, a fold at the bottom, a stitched edge at the top"""
    T=np.concatenate([R,R[:,:1]],1);yy,xx=np.mgrid[:h,:w];rows=np.linspace(len(R)-1,0,h);rc=(rows[:,None]*np.ones(w),np.ones((h,1))*np.linspace(0,G.N,w));P=spread(T,rc,h,w);r,c_=rc
    twill=np.sin((xx*.9-yy*.6)*2*np.pi/3.);k=.05*noise(h,w,1.1,12,True)+.06*noise(h,w,10,20,True)+.045*rng.standard_normal((h,w))+.03*twill;edge=bell(r,1.5,.6)+bell(r,5.2,.7);k=k+.16*edge
    c=mix(np.broadcast_to(C3(101,112,128),(h,w,3)),C3(143,151,162),np.clip(.35+k,0,1));low=st(6.0,7.2,r);c=mix(c,C3(26,34,50),low*.80);line=bell(r,2.45,.07)*(np.sin(xx*2*np.pi/5.)>-.35);c=mix(c,THREAD,line*.5);seam=(np.abs(((c_-G.N/2)))<.35)|(c_<.35)|(c_>G.N-.35);c=mix(c,C3(80,96,122),seam*.55)
    dirt=np.clip(noise(h,w,9,24,True)*.5-.1,0,1)*st(3,6,r);c=mix(c,C3(112,102,88),dirt*.45);hg=.0005*noise(h,w,9,14,True)+.00007*twill+.0009*bell(r,2.45,.18)*-.4+seam*.0008+.0007*np.sin(c_*2*np.pi/2.3+2*noise(h,w,20,40,True))*bell(r,2.9,1.)
    return c,np.full((h,w),.92),gf(hg,.6),P
def leather(R,h,w):
    """the upper of a boot: waxed brown leather, a toe cap, laces up the instep, creases where the toes bend"""
    k=R.shape[1];T=np.concatenate([R,R[:,:1]],1);cu=np.r_[0,np.cumsum(np.linalg.norm(np.diff(T.mean(0),axis=0),axis=1))];cu=np.arange(k+1.);rows=np.linspace(len(R)-1,0,h);rc=(rows[:,None]*np.ones(w),np.ones((h,1))*np.linspace(0,k,w));P=spread(T,rc,h,w);x,y,z=(P[...,0]-.187),P[...,1],P[...,2]
    worn=.10*noise(h,w,18,18,True)+.05*noise(h,w,3,3,True)+.03*rng.standard_normal((h,w));hg=.00022*noise(h,w,2.5,2.5,True)+.0004*noise(h,w,12,12,True)
    yc=-.150;cr=np.sin((y-yc)*2*np.pi/.016+noise(h,w,20,30,True)*.7)*bell(y,-.128,.020)*st(.028,.05,z);hg+=.0011*cr;worn+=.10*cr
    cap=y+.176-.10*x*x/.05**2*.10;hg+=st(.001,-.001,cap)*.0010;dark=.6*bell(cap,.0008,.0016);lines=(bell(cap,-.0025,.0007)+bell(cap,-.006,.0007))*(np.sin(x*2*np.pi/.0045)>-.3);worn+=.30*bell(y,-.205,.016)*st(.05,.03,z)+.14*bell(y,.055,.02)*bell(z,.04,.02)
    # quarters laid over the tongue, with eyelets and laces
    in_=np.abs(x-.002);op=np.interp(z,[.07,.18],[.0095,.014]);fr=(y<np.interp(z,[.06,.12,.18],[-.05,-.018,-.012]))&(z>.066);tong=fr*st(.0008,-.0008,in_-op);hg-=tong*.0020;dark+=.6*fr*bell(in_-op,0,.0016)+.35*tong
    lz=.0125;ph=(z-.075)/lz;e=np.abs((ph%1)-.5)*2;s_=(x-.002)/op;lace=np.zeros((h,w))
    for sg in(1,-1): lace=np.maximum(lace,fr*(np.abs(s_)<1.35)*bell(((ph-sg*s_*.42)%1)-.5,0,.13))
    ey=fr*bell(in_-op*1.35,0,.0016)*bell((ph%1)-.5,0,.16);hg+=lace*.0022
    q=np.abs(y-(-.045+.5*(z-.05)))*(z<.10)+9*(z>=.10);sd=bell(q,.0,.0012)*(np.abs(x)>.012);dark+=.5*sd;hg+=.0006*st(0,.002,y+.045-.5*(z-.05))*(np.abs(x)>.012);he=bell(y-.030-.25*z,0,.0012)*(np.abs(x)>.01);dark+=.45*he*(z<.09)
    c=mix(np.broadcast_to(C3(82,54,35),(h,w,3)),C3(132,95,63),np.clip(.28+worn,0,1));c=mix(c,C3(48,30,20),np.clip(.20-worn,0,1)*.6);c=mix(c,C3(26,17,12),np.clip(dark,0,1)*.75);c=mix(c,C3(150,118,80),np.clip(lines,0,1)*.5);c=mix(c,C3(58,42,30),np.clip(lace*1.3,0,1)*.0+0*z);c=mix(c,C3(186,164,124),np.clip(lace*1.4-.2,0,1)*.85);c=mix(c,C3(150,130,80),np.clip(ey,0,1)*.7)
    c=c*(1-.45*st(.028,.014,z))[...,None];return c,.62-.10*np.clip(worn,-1,1),hg,P
def sole_side(S,h,w):
    k=S.shape[1];T=np.concatenate([S,S[:,:1]],1);rc=(np.linspace(len(S)-1,0,h)[:,None]*np.ones(w),np.ones((h,1))*np.linspace(0,k,w));P=spread(T,rc,h,w);c=mix(np.broadcast_to(C3(52,38,28),(h,w,3)),C3(92,72,52),np.clip(.25+.2*noise(h,w,3,8,True)+.6*bell(rc[0],3,.35),0,1));xx=np.mgrid[:h,:w][1]
    c=mix(c,C3(170,145,105),bell(rc[0],3.3,.12)*(np.sin(xx*2*np.pi/7)>-.2)*.6);return c,np.full((h,w),.85),.0004*noise(h,w,2,6,True)-.0006*bell(rc[0],2.4,.15),P
CREAM,LIGHT,SOIL,BLACK=C3(172,154,127),C3(196,180,152),C3(118,99,75),C3(53,50,57)
def linen(P,h,w,row,col,cols,sleeve,wrap=True):
    """his shirt: washed-out linen, a broad black stripe round the trunk, soiled where a man soils it"""
    x,y,z=P[...,0],P[...,1],P[...,2];xx=np.mgrid[:h,:w][1];yy=np.mgrid[:h,:w][0];cl=noise(h,w,26,30,wrap);k=.16*cl+.10*noise(h,w,9,11,wrap)+.055*rng.standard_normal((h,w))+.03*np.sin(xx*2*np.pi/3.)+.03*np.sin(yy*2*np.pi/3.);k+=.022*noise(h,w,1.,9,wrap)+.022*noise(h,w,9,1.,wrap)
    fold=noise(h,w,50,10,wrap)*.8+noise(h,w,24,18,wrap)*.6;w2=noise(h,w,7,26,wrap)*bell(z,1.07,.05)*.45+noise(h,w,15,12,wrap)*.5;fold=fold+.5*w2;fold=np.sign(fold)*np.abs(fold)**.85;hg=.0030*fold+.00006*np.sin(xx*2*np.pi/3.)+.00006*np.sin(yy*2*np.pi/3.);k+=.15*fold
    soil=np.clip(noise(h,w,40,44,wrap)*.5-.18,0,1)*.62+np.clip(noise(h,w,7,9,wrap)*.4-.62,0,1)*.8+(0 if sleeve else .30*st(1.03,.96,z)+.18*bell(y,-.15,.05)*bell(z,1.05,.05))
    c=mix(np.broadcast_to(CREAM,(h,w,3)),LIGHT,np.clip(.25+k,0,1));c=mix(c,SOIL,np.clip(-.1-k*.8,0,1)*.5);c=mix(c,SOIL,np.clip(soil,0,.7)*.75)
    if not sleeve:
        zz=np.interp(row,np.arange(len(P_ROW)),P_ROW)+.0007*noise(h,w,3,9,wrap);b=st(1.129,1.132,zz)*st(1.2715,1.2685,zz);dk=mix(np.broadcast_to(BLACK,(h,w,3)),C3(88,82,84),np.clip(.16+.16*cl+.12*noise(h,w,3,3,wrap)+.10*rng.standard_normal((h,w))+.10*fold,0,1));c=mix(c,dk,b)
        d=(z-HEMZ);ln=bell(d,.017,.0007)*(np.sin(xx*2*np.pi/6.)>-.3);c=mix(c,SOIL,ln*.6);hg-=.0005*bell(d,.0175,.0015);hg+=.0006*st(.018,.016,d)
        for q in(cols/4,3*cols/4): d=(col-q)*.0205;u=(z<1.28)*1.;hg-=u*.0008*bell(d,0,.0012);hg+=u*.0006*bell(d,.004,.003);c=c*(1-u*.30*bell(d,0,.0014))[...,None]
        c=c*(1-.16*bell(z,1.27,.035)*(bell(col,cols/4,3.)+bell(col,3*cols/4,3.)))[...,None]
    else: c=c*(1-.03*st(3.5,0,row)-.13*bell(row,.10,.10))[...,None];hg-=.0008*bell(row,.10,.10);hg+=.0005*bell(row,.45,.2)
    return c,np.full((h,w),.93),hg
HEMZ=.955;P_ROW=[]
def edging(R,h,w,wrap=True):
    r=np.linspace(len(R)-1,0,h)[:,None]*np.ones(w);T=np.concatenate([R,R[:,:1]],1);P=spread(T,(r,np.ones((h,1))*np.linspace(0,R.shape[1],w)),h,w);xx=np.mgrid[:h,:w][1];k=.14*noise(h,w,8,22,True)+.08*noise(h,w,3,5,True)+.05*rng.standard_normal((h,w));m=len(R)
    c=mix(np.broadcast_to(CREAM*.94,(h,w,3)),LIGHT,np.clip(.2+k,0,1));c=mix(c,SOIL,np.clip(-.05-k,0,1)*.7+.0*r);c=mix(c,SOIL,bell(r,m*.30,.10)*(np.sin(xx*2*np.pi/6.)>-.3)*.6);c=mix(c,C3(58,48,38),st(m-3.2,m-1.6,r)*.92*(m>8));return c,np.full((h,w),.93),.0006*noise(h,w,8,14,True)-.0004*bell(r,m*.30,.18),P
def paint(g,cuffs,up,so,sh,edge,band):
    col=np.zeros((Hh,W,4),np.float32);nor=np.zeros((Hh,W,3),np.float32);nor[...]=[0,0,1];col[...,:3]=BASE;col[...,3]=.9*255
    def put(name,c,r,hg,P):
        x,y,w,h=RECT[name];col[y:y+h,x:x+w,:3]=c;col[y:y+h,x:x+w,3]=r*255;nor[y:y+h,x:x+w]=slope(hg,P)
    for s in(0,1):
        x,y,w,h=RECT['leg%d'%s];T=leg_table(g,s);rc=(np.linspace(G.H+G.P-2,0,h)[:,None]*np.ones(w),np.ones((h,1))*np.linspace(0,G.N,w));P=spread(T,rc,h,w);put('leg%d'%s,*denim(P,rc[1],s,h,w),P)
    for n,f,R in(('cuff',cuff_cloth,cuffs[0]),('upper',leather,up),('sole',sole_side,so)): x,y,w,h=RECT[n];put(n,*f(R,h,w))
    B=np.array(sh['body']);X=sh['X'];T=np.array([[X[i] if i>=0 else [np.nan]*3 for i in r] for r in B])
    for j in range(len(T)):                                                      # (the armholes: what lies across them)
        for c in range(3): v=T[j,:,c];b=np.isnan(v);v[b]=np.interp(np.nonzero(b)[0],np.nonzero(~b)[0],v[~b])
    T=np.concatenate([T,T[:,:1]],1);x,y,w,h=RECT['torso'];r,c=np.linspace(len(T)-1,0,h)[:,None]*np.ones(w),np.ones((h,1))*np.linspace(0,B.shape[1],w);P=spread(T,(r,c),h,w);P_ROW[:]=[np.median(X[i[i>=0]][:,2]) if (i>=0).all() else 9. for i in B];k=[q for q in range(len(P_ROW)) if P_ROW[q]==9.];P_ROW[:]=np.interp(np.arange(len(P_ROW)),[q for q in range(len(P_ROW)) if q not in k],[P_ROW[q] for q in range(len(P_ROW)) if q not in k]);put('torso',*linen(P,h,w,r,c,B.shape[1],False),P)
    for s in(0,1): T=X[sh['sleeve'][s]];T=np.concatenate([T,T[:,:1]],1);x,y,w,h=RECT['arm%d'%s];r,c=np.linspace(len(T)-1,0,h)[:,None]*np.ones(w),np.ones((h,1))*np.linspace(0,T.shape[1]-1,w);P=spread(T,(r,c),h,w);put('arm%d'%s,*linen(P,h,w,r,c,T.shape[1]-1,True),P)
    for n,R in(('edge',edge),('band',band)): x,y,w,h=RECT[n];put(n,*edging(R,h,w))
    x,y,w,h=RECT['flat'];col[y:y+h,x:x+w,:3]=C3(44,34,27)+noise(h,w,3,3)[...,None]*4;return np.clip(col,0,255).astype(np.uint8),np.clip(nor*127.5+127.5,0,255).astype(np.uint8)
def uv(name,r,c,R,C_):
    """where a point of a table (row r of R, column c of C_) lies in the picture; v from the top, as the game counts"""
    x,y,w,h=RECT[name];return (x+.5+np.asarray(c,float)/C_*(w-1))/W,(y+.5+(1-np.asarray(r,float)/(R-1))*(h-1))/Hh
