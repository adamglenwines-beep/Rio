"""The round net and its line through the whole movement: poses.pkl -> net.npz (every knot, every line node, 24 a second).
Net: NR rows from the horn (row 0, where the line is tied) to the leads (last row), NS knots round. Line: NL nodes, node 0 at the horn, the last one tied in the boat."""
import sys;OPT=sys.argv[1:]
from cast import *
import ctypes,time
_l=ctypes.CDLL(shop.S+'net.so');fp=np.ctypeslib.ndpointer(np.float32,flags='C');ip=np.ctypeslib.ndpointer(np.int32,flags='C');cf=ctypes.c_float;ci=ctypes.c_int
_l.sim.argtypes=[ci,fp,fp,fp,fp,fp,fp,ci,ip,fp,fp,ip,ci,fp,fp,fp,cf,fp,ip,fp,cf,cf,ci,ci,fp,fp,ci,cf,fp,cf,ip,cf,fp,cf,ip];_l.sim.restype=None;_l.set_rail.argtypes=[cf];_l.set_oar.argtypes=[fp,cf]
import oars as _oa;_l.set_oar(np.ascontiguousarray(np.r_[_oa.LAID['H'],_oa.LAID['d']],np.float32),.040);f32=lambda a:np.ascontiguousarray(a,np.float32);i32=lambda a:np.ascontiguousarray(a,np.int32)
NR,NS,RAD,NL,DL=28,80,2.5,112,.065
rr=np.linspace(.035,RAD,NR);dr=rr[1]-rr[0];phi=np.arange(NS)*2*np.pi/NS;N=NR*NS;NT=N+NL
P=pickle.load(open(shop.S+'poses.pkl','rb'));HH=P['H'];sol=np.load(shop.S+'solid.npz')
FR=lambda t:int(round(t*FPS))
# --- threads
E=[];L=[];K=[];C=[];nd=lambda i,j:i*NS+j%NS
def th(a,b,l,k,c=1e-9): E.append((a,b));L.append(l);K.append(k);C.append(c)
for i in range(NR):
    for j in range(NS):
        if i+1<NR: th(nd(i,j),nd(i+1,j),dr,1);
        if i+2<NR: th(nd(i,j),nd(i+2,j),dr*.75,2,2e-4)                       # a net does not fold flat on itself
        ch=2*rr[i]*np.sin(np.pi/NS);th(nd(i,j),nd(i,j+1),ch,1)
        if i+1<NR: q=np.hypot(dr,ch)*.96;th(nd(i,j),nd(i+1,j+1),q,1,2e-8);th(nd(i,j+1),nd(i+1,j),q,1,2e-8)
        if i==NR-1: th(nd(i,j),nd(i,j+2),ch*.6,2,2e-4)                        # the lead line is stiffer
nE0=len(E)
for j in range(0,NS,2): th(N,nd(0,j),.035,1)
for k in range(NL-1): th(N+k,N+k+1,DL,0 if k<0 else 1);
for k in range(NL-2): th(N+k,N+k+2,DL*1.7,2,1e-5)
rg=np.random.default_rng(3);pm=rg.permutation(len(E));E=i32(np.array(E)[pm]);L=f32(np.array(L)[pm]);K=i32(np.array(K)[pm]);C=f32(np.array(C)[pm])
w=np.ones(NT);w[(NR-1)*NS:N]=.22;w[(NR-2)*NS:(NR-1)*NS]=.6;w[N:]=1.;w=f32(w)
air=np.full(NT,.10);air[(NR-1)*NS:N]=.02;air[N:]=.05;air=f32(air)
sink=np.repeat(np.linspace(.42,.68,NR),NS);sink=f32(np.r_[sink,np.full(NL,.06)]);HEAVY=sink*2.6;tag=i32(np.r_[np.arange(N),np.full(NL,-1)])
# --- him, as something the net does not go through (his hands and wrists are left out)
W=b_W=None;BB=Bare(getattr(bd,'man')());hw=BB.W[:,[i for i,n in enumerate(BN) if any(k in n for k in('hand','index','middle','ring','pinky','thumb'))]].sum(1);body=hw<.05
XB=P['X'].astype(float);Tn=P['T'];BT=.016
import os
if 'bare' not in OPT and os.path.exists(shop.S+'dressed.npz'):                             # against his clothes, if they are worked out for these poses
    D_=np.load(shop.S+'dressed.npz')
    if len(D_['X'])==len(P['X']):
        XB=D_['X'].astype(float);Tn=D_['T'];order_=sorted(pickle.load(open(shop.S+'w/man_low.pkl','rb'))['L'],key=lambda g:g['name'] in('shirt','neck'));body=np.concatenate([np.full(len(g['V']),g['name']) for g in order_])!='hands';x_=XB[FR(B0)];h_=HH[FR(B0)]      # the bare forearms belong to the hands' piece: from a little behind the wrist they count
        for q_ in 'lr': d_=h_[q_][4]-h_[q_][3];u_=((x_-h_[q_][3])@d_)/(d_@d_);body|=(u_>.22)&(np.linalg.norm(x_-h_[q_][3]-u_[:,None]*d_,axis=1)<.08)&(u_<1.1)
        BT=.010;print('against his clothes')
def nrm(X): n=np.cross(X[Tn[:,1]]-X[Tn[:,0]],X[Tn[:,2]]-X[Tn[:,0]]);o=np.zeros_like(X);[np.add.at(o,Tn[:,k],n) for k in range(3)];return o/(np.linalg.norm(o,axis=1,keepdims=True)+1e-12)
# --- his holds
def fist(h,f): c,a,o=HH[f][h][:3];d=unit(HH[f][h][0]-HH[f][h][3]);d=unit(d-a*(d@a));return c,a,np.cross(a,d),d      # middle, along the thumb, out of the palm, towards the knuckles
def fore(f,k):                                       # a place on the left forearm, k metres behind the wrist
    c,a,_,wr,el=HH[f]['l'];d=unit(el-wr);u=unit(np.array([0,0,1.])-d*d[2]);return wr+d*k+u*.052,unit(np.cross(d,u)),u,d
spin=np.stack([np.cos(phi*1.),np.sin(phi*1.)],1)*(.55+.45*np.cos(phi*NS/2))[:,None]
def waist(anchor,f,row,lay=0.,r=.024,drop=(0,)):
    """where the knots of the rows round `row` are, drawn together at an anchor"""
    c,a,n,d=fist(anchor,f) if anchor in 'lr' else fore(f,float(anchor));ix=[];pt=[]
    hang=float(np.clip(a[2]*4,-1,1)) if anchor in 'lr' else 1.                      # thumb up or thumb down, what is further from the horn hangs below his hand
    for q in(-1,0,1):
        i=row+q
        if 0<=i<NR:
            s=spin*(r*(1 if q==0 else 1.25) if i>0 else .012);down=np.array([0,0,-1.])*abs(q)*.0
            for j in range(NS): ix.append(nd(i,j));pt.append(c+n*(s[j,0]+lay)+d*s[j,1]*.7+a*(-q*dr*.55*hang))
    return np.array(ix),np.array(pt)
class Hold:
    def __init__(s,t0,t1,anchor,row,lay=0.,near=None,soft=8,fade=0): s.fade=fade;s.a=FR(t0);s.b=FR(t1);s.an=anchor;s.row=row;s.lay=lay;s.near=near;s.soft=soft
REL_=REL;H=LIFT;b=B0;c0=C0;R1=11;R2=23
HOLDS=[Hold(-9,b+5.4,'l',0,.0),Hold(-9,b+5.4,'l',R1,.012)]
E_=jerks()[-1]+JERK
def holds(part):
    if part=='C': return [Hold(-99,c0+1.05,'l',0),Hold(-99,c0+1.05,'l',R1,.010),Hold(-99,c0+1.10,'r',R2)]
    if part=='A': return [Hold(4.0,99,'l',0,soft=7),Hold(4.0,99,'l',R1,.010,soft=7),Hold(4.05,99,'r',R2,soft=7)]
    return [Hold(-9,REL,'l',0),Hold(-9,REL,'l',R1,.010),Hold(-9,b+.95,'r',R2),Hold(b+.90,REL,'l',R2,-.012),
            Hold(b+1.62,b+2.18,'r',None,near=(13,17),soft=12),Hold(b+2.14,REL-.03,'.06',None,near='prev'),
            Hold(b+2.74,b+3.22,'r',None,near=(3,6),soft=11),Hold(b+3.18,REL-.03,'.13',None,near='prev'),
            Hold(b+3.80,REL+.03,'r',NR-2,near=None,soft=11),
            Hold(H+.36,99,'l',0,soft=4),Hold(GRAB[0]+.04,GRAB[0]+.52,'r',None,near=(3,8),soft=8),Hold(GRAB[0]+.48,E_+2.60,'l',None,.010,near='prev',fade=11),
            Hold(GRAB[1]+.04,GRAB[1]+.52,'r',R1,soft=8),Hold(GRAB[1]+.48,99,'l',None,-.010,near='prev'),Hold(GRAB[2]+.04,E_+.13,'r',None,near=(16,21),soft=8),Hold(E_+.10,E_+2.36,'l',None,.0,near='prev',fade=12),Hold(E_+.56,E_+1.12,'r',None,near=(21,23),soft=8),Hold(E_+1.04,E_+2.12,'l',None,.014,near='prev',soft=6,fade=12),Hold(E_+1.52,E_+2.50,'r',None,near=(25,26),soft=9,fade=8),Hold(E_+2.2,99,'r',R2,soft=12)]
CELL=float(sol['c']);SD=f32(sol['D']);DIM=i32(SD.shape);LO=f32(sol['lo'])
pile=np.array([.56,.27]);FZ=FL+.024
pk=np.arange(NL)*DL;PT=np.stack([pile[0]+(.10+.045*np.sin(pk*1.9))*np.cos(pk/.125+.3*np.sin(pk*2.3)),pile[1]+(.13+.04*np.cos(pk*1.3))*np.sin(pk/.125+.4*np.cos(pk*1.7)),FZ+.020*np.clip((pk[-1]-pk)/5,0,1)*3+.008*np.sin(pk*7)],1);PT[-1]=[gz.inx(.33/3.3,.02)-.05,.33,.02]
def sinking(t):
    """how fast each row goes down: the leads at once, the middle last. While its turn has not come the net lies on the water"""
    if t>LAND+3.: return sink
    q=np.arange(NR)/(NR-1);ts=LAND+.06+.80*(1-q)**.8;s_=np.array([smooth01((t-a)/.55) for a in ts]);s_[-2:]=1.;return f32(np.r_[np.repeat(np.linspace(.42,.68,NR)*s_,NS),np.full(NL,.06)])
class Sim:
    def __init__(s): s.out=np.zeros(NT,np.int32)
    def run(s,X,V,f,f1,T0,T1,ps,cap,sub=40,selfd=.021,wd=11.):
        ad=air if f/FPS<HAUL0-1 or f/FPS>C0-.5 else f32(np.r_[np.full(N,.8 if f/FPS>GRAB[1]+.3 else 1.8),air[N:]])
        if LAND-.06<f/FPS<LAND+1.2: ad=ad.copy();ad[:N]=np.repeat(np.interp(np.arange(NR)/(NR-1),[0,.8,.97,1],[3.2,2.6,.3,.02]),NS)      # it comes down like a sheet, with the air under it
        _l.sim(NT,X,V,w,f32(T0),f32(T1),f32(ps),len(E),E,L,C,K,int(body.sum()),f32(XB[f][body]),f32(XB[f1][body]),f32(nrm(XB[f1])[body]),BT,SD,DIM,LO,CELL,.021,NR,NS,f32(BAG),f32(cap),sub,1/FPS,ad,selfd,tag,.55,sinking(f/FPS) if f/FPS<HAUL0-1 else HEAVY,wd,s.out)
BAG=np.zeros(NR)                                      # how wide the fish hold it open, row by row
SHAPE=np.exp(-((np.arange(NR)-22.5)/2.9)**2)*(np.arange(NR)<NR-1)
FISHED=jerks()[0]+.35,jerks()[-1]+.45                      # from when until when they fall out
def smooth01(u): u=np.clip(u,0,1);return u*u*(3-2*u)
def heapat():
    """the net laid down in folds, as it leaves his hands: the horn, the first and the second fold on top, by his left and his right hand"""
    k=[0,R1/2,R1,(R1+R2)/2,R2,R2+3,NR-1];x=[.085,.13,.10,.04,-.055,-.09,.02];y=[-.335,-.46,-.33,-.45,-.345,-.44,-.50];z=[.285,.05,.25,.05,.25,.07,.05];i=np.arange(NR);p=[PC(k,q)(i) for q in(x,y,z)]
    th_=i*.8;p[0]=p[0]+.02*np.cos(th_);p[1]=p[1]+.02*np.sin(th_);return np.stack([p[0],p[1],FL+p[2]],1)
def rigid(f,f0):                                     # how he and his left hand have moved from pose f0 to f: his turning only, so that what hangs from the hand hangs, however the fist lies
    d=HH[f]['C'][:,1];d0=HH[f0]['C'][:,1];a=np.arctan2(d[1],d[0])-np.arctan2(d0[1],d0[0]);Q=axr([0,0,1],a);return Q,HH[f]['l'][0]-Q@HH[f0]['l'][0]
def play(S,X,V,f0,f1,hl,part,goal=None,log=True):
    """frames f0..f1; hl = the holds; goal = the state it has to end in"""
    X=X.copy();V=V.copy();out=[X.copy()];T=X.copy();st={};pay=None;info=[]
    for f in range(f0,f1):
        g=f+1;t=g/FPS;T1=T.copy();ps=np.zeros(NT);cap=np.linspace(.05,.13,NR)+.0;prev=None
        ending=0. if goal is None else smooth01((g-(f1-24))/22)
        for q,h in enumerate(hl):
            if h.b<g<=h.b+h.fade and q in st:         # let go a little at a time: the fold is paid out of the hand, it does not drop
                u=(g-h.b)/h.fade;ix,pt=waist(h.an,g,h.row,h.lay);pt=pt-[0,0,.34*u*u];T1[ix]=pt;ps[ix]=np.maximum(ps[ix],.60*(1-u)**1.5);continue
            if g<h.a or g>h.b: continue
            if h.row is None:                        # takes the fold that is nearest to his hand
                if h.near=='prev': h.row=hl[q-1].row
                else:
                    m=X[:N].reshape(NR,NS,3).mean(1);c=HH[g][h.an][0];lo,hi=h.near;h.row=lo+int(np.argmin(np.linalg.norm(m[lo:hi+1]-c,axis=1)))
            if g==h.a or q not in st:
                m=X[:N].reshape(NR,NS,3).mean(1)[h.row];an=HH[g][h.an][0] if h.an in 'lr' else fore(g,float(h.an))[0];st[q]=1
                if g>=h.a and h.a>f0: A_=X[:N].reshape(NR,NS,3).mean(1);C_=HH[g]['C'];O_=HH[g]['O'];k0=int(np.argmin(np.linalg.norm(A_-an,axis=1)));info.append((part,round(t,2),h.an,'row',h.row,'was %.3f from the hand; it is at'%np.linalg.norm(m-an),m.round(2),'(chest',(C_.T@(m-O_)).round(2),'), the hand at',an.round(2),(C_.T@(an-O_)).round(2),'; nearest row',k0,'%.3f'%np.linalg.norm(A_[k0]-an)))
            ix,pt=waist(h.an,g,h.row,h.lay);u=min(1.,(g-h.a+1)/h.soft) if h.a>f0-5 else 1.;s_=1. if u>=1 else .10+.75*u*u;T1[ix]=pt;ps[ix]=np.maximum(ps[ix],s_)
        # the line
        lt=line(part,g,X,st,f0);T1,ps=lt(T1,ps) if lt else (T1,ps)
        if part=='C' and t>c0+.75:
            s_=np.arange(NR)/NR;th_=s_*2*np.pi*2.1+1.2;q=heapat();D=(np.repeat(q,NS,0)+np.tile(np.c_[spin*.045,np.zeros(NS)],(NR,1)));k_=.16*smooth01((t-c0-.75)/.6);m=ps[:N]<=0;T1[:N][m]=D[m];ps[:N][m]=k_
        if part=='A' and t<4.6: u_=.16*(1-smooth01((t-4.0-.35*np.repeat(np.arange(NR)/NR,NS))/.25));m=(ps[:N]<=0)&(u_>.002);T1[:N][m]=X0H[m];ps[:N][m]=u_[m]
        if part=='B': T1,ps,cap,X,V=flight(g,X,V,T1,ps,cap,st)
        if ending>0:
            Q,o=rigid(g,FR(B0));G=goal@Q.T+o;G[N+int(1.3/DL):]=goal[N+int(1.3/DL):];free=ps<ending;T1[free]=G[free];ps[free]=np.maximum(ps[free],ending*.55)
        moved=ps>0;T0=T.copy();T0[(ps>0)&(st.get('ps',np.zeros(NT))<=0)]=X[(ps>0)&(st.get('ps',np.zeros(NT))<=0)];st['ps']=ps
        S.run(X,V,f,g,T0,T1,ps,cap,sub=60 if part=='B' and REL-1<t<LAND+.6 else 40,wd=11. if t<HAUL0-1 else 4.);T=np.where(ps[:,None]>0,T1,X);out.append(X.copy())
        if not np.isfinite(X).all(): print('blew up at',t);break
    if log:
        for i in info: print(' ',*i)
    return np.array(out),X,V
def m0(g):                                           # until he throws the line runs through his right hand; no more of it hangs between his hands than has to
    f=min(g,len(HH)-1);return float(np.clip(np.linalg.norm(HH[f]['l'][0]-HH[f]['r'][0])*1.08+.03,.14,.75))
def ropepin(T1,ps,m,p,strength=1.,X=None,second=False):
    m=np.clip(m/DL,0,NL-1.001);k=int(m);u=m-k
    if X is None or k<1 or k+2>=NL: T1[N+k]=p;ps[N+k]=max(ps[N+k],strength);return T1,ps
    e=unit(X[N+k-1]-X[N+k+2]+1e-6)*DL                # between two knots: both are held, so that the line runs through his hand evenly
    for q,w_ in((k,p+e*u),(k+1,p-e*(1-u))):
        if strength>=ps[N+q] and not(second and ps[N+q]>=1): T1[N+q]=w_;ps[N+q]=strength                 # (where both hands are on the same bit of line, the one that has it keeps it)
    return T1,ps
def heappins(T1,ps,m0,s=.06):
    k=np.arange(NL)*DL;q=np.where(k>m0)[0];T1[N+q]=PT[q];ps[N+q]=np.maximum(ps[N+q],s*smooth01((k[q]-m0)/.8));T1[NT-1]=PT[-1];ps[NT-1]=1.;return T1,ps
def fall(T1,ps,m,p,s=.10):
    """what is behind the hand drops from it to the floor, clear of his legs (on the side of the rail), and runs along the floor to the coil"""
    away=smooth01((p[1]-.45)/.40);q=np.array([max(pile[0],p[0]+.10)-.04*away,pile[1]+away*(p[1]-.16-pile[1]),FZ+.03]);a=np.array([pile[0],pile[1],FZ+.03]);k=np.arange(NL)*DL-m;i=np.where(k>.04)[0]
    if away<.02: way=np.stack([p,a])
    else: way=np.stack([p,p+(q-p)*.5+[.05*away,0,-.04],q+(p-q)*[.12,.12,.16],q,a])
    d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(way,axis=0),axis=1))]*1.02;W=np.stack([np.interp(k[i],d,way[:,c]) for c in range(3)],1);u=np.clip(k[i]/d[1],0,1)
    if away<.02: W[:,2]-=.10*u*(1-u)
    W[:,1]=np.where(W[:,2]<.50,np.maximum(W[:,1],.25),W[:,1]);W=np.where(k[i][:,None]>d[-1],PT[i],W);T1[N+i]=W;ps[N+i]=np.maximum(ps[N+i],s);T1[NT-1]=PT[-1];ps[NT-1]=1.;return T1,ps
HAULM={}
def haulplan():
    """which length of the line each hand takes hold of, worked back from the horn"""
    pl=pulls();g=lambda h,t:HH[FR(t)][h][0];dists=[];
    for i in range(1,NP): t=pl[i][0]+.02;dists.append(np.linalg.norm(g(pl[i][1],t)-g(pl[i-1][1],t)))
    t=H+.42;last=np.linalg.norm(g('l',t)-g(pl[-1][1],t));m=[0.]*NP;m[-1]=last
    for i in range(NP-2,-1,-1): m[i]=m[i+1]+dists[i]
    t=pl[0][0]+.02;mR=m[0]+np.linalg.norm(g(pl[0][1],t)-g('r',t));return m,mR
MP,MR=haulplan();print('line to haul in %.2f m'%MR)
_ow=np.array([[.10,-.335,.12],[.24,-.30,.05],[.45,-.26,FZ],[.66,-.17,FZ+.01],[.74,-.105,.20],[.76,-.10,.442],[.77,.06,.440],[.77,.226,.442],[.755,.25,.22],[.73,.28,FZ+.03],[.66,.30,FZ+.02]]);_os=np.r_[0,np.cumsum(np.linalg.norm(np.diff(_ow,axis=0),axis=1))];OVL=2.1;print('over the seat %.2f m'%_os[-1],'floor at the side',gz.inx(-.17/3.3,.02),gz.inx(.28/3.3,.02))
OVER=lambda m:np.stack([np.interp(m/OVL*_os[-1],_os,_ow[:,q]) for q in range(3)],1)
def line(part,g,X,st,f0):
    t=g/FPS
    def go(T1,ps):
        R=HH[g]['r'][0];Lh=HH[g]['l'][0]
        if part=='C':
            if t<c0+1.1: T1,ps=ropepin(T1,ps,m0(g),R,X=X)
            if t<c0+.4: return fall(T1,ps,m0(g),R,.10*(1-smooth01((t-c0)/.4)))
            if t>c0+1.15:                             # the line lies over the seat beside where he will sit, not under him
                k=np.arange(int(OVL/DL));ps[N+k]=np.maximum(ps[N+k],.14*smooth01((t-c0-1.15)/.5)+.45*smooth01((t-c0-2.2)/1.2));T1[N+k]=OVER(k*DL)
            return heappins(T1,ps,2.2,.06+.10*smooth01((t-c0-1.4)/.6))
        if part=='A':
            if t>=4.05: T1,ps=ropepin(T1,ps,m0(g),R,min(1.,.3+(t-4.05)*4),X=X)
            return fall(T1,ps,m0(g),R,.10*smooth01((t-4.35)/.3)) if t>4.4 else heappins(T1,ps,2.2)
        if part=='settle': T1,ps=ropepin(T1,ps,m0(g),R,X=X);return fall(T1,ps,m0(g),R)
        if t<=REL+.02: st['m']=m0(g);T1,ps=ropepin(T1,ps,m0(g),R,X=X);return fall(T1,ps,m0(g),R)
        if t<HAUL0:
            d=np.linalg.norm(X[N]-R);m=max(st['m'],min(d*1.03+.05,5.2)) if t<LAND+1.2 else MR+(st['mx']-MR)*(1-smooth01((t-LAND-1.2)/(HAUL0-1.0-LAND-1.2)))**1.
            if t<LAND+1.2: st['mx']=m
            st['m']=m;T1,ps=ropepin(T1,ps,m,R,X=X);
            if t>b+8.7: d2=np.linalg.norm(Lh-R);T1,ps=ropepin(T1,ps,m-d2,Lh,.03+.97*smooth01((t-b-8.7)/.2)**2,X=X,second=True)
            return fall(T1,ps,m,R)
        far=0.;hd=Lh
        for i,(tp,h) in enumerate(pulls()):
            nxt=pulls()[i+1][0] if i+1<NP else H+.42
            if tp-.14<=t<=nxt+PULL*.12:
                T1,ps=ropepin(T1,ps,MP[i],HH[g][h][0],min(1.,.02+max(0,t-tp+.14)**2/.0100),X=X)
                if t>=tp and MP[i]>far: far=MP[i];hd=HH[g][h][0]
        if t<pulls()[0][0]+.1 or t<pulls()[0][0]+.4 and HH[g]['r'][2]<.05: T1,ps=ropepin(T1,ps,MR,R,X=X);far=MR;hd=R
        if t>E_+2.7: T1,ps=ropepin(T1,ps,m0(g),R,min(.9,.03+(t-E_-2.7)*1.4),X=X)
        if t>E_+2.75: far=m0(g);hd=R
        return fall(T1,ps,far,hd,.085)
    return go
AIMZ=0.;Hsunk=None
CLEAR=.78                                           # what is nearer to the boat's middle than this is him
GF=3.7                                              # an open net falls slower than a stone, and sails more than it climbs
def disc(t):
    """the net in the air: a target for every knot. It leaves as a long twisted bundle, the leads in front, turns as it flies, opens slowly at first and
    fastest half way; then a shallow dome with a wavy edge, whose middle hangs back on the line until it touches the water"""
    T=LAND-REL;u=(t-REL)/T;h0=(HH[FR(REL)]['l'][0]+HH[FR(REL)]['r'][0])/2;v=np.array([(AIM[0]-h0[0])/T,(AIM[1]-h0[1])/T,(AIMZ-h0[2]+GF/2*T*T)/T]);tt=t-REL
    c=h0+v*tt-np.array([0,0,GF/2*tt*tt]);way=unit(v-np.array([0,0,GF*tt]));turn=np.radians(170*(1-np.exp(-1.7*tt)));sg=np.radians(34*(1-smooth01(u*1.1))-4);n=unit(np.array([-np.sin(sg)*.9,0.,np.cos(sg)]));e2=np.array([0,1.,0]);e1=np.cross(e2,n);X=np.zeros((NR,NS,3));q=rr/RAD
    wide=lambda x:.055+.945*smooth01(x)**1.10;om=float(wide(np.clip((tt-.10)/.80,0,1)));long_=.80*smooth01(tt/.20)*(1-om)**1.3+.20*om
    for j in range(NS):
        lead=.5-.5*np.cos(phi[j]+turn+.6);o=float(wide(np.clip((tt-.05-.11*lead)/.80,0,1)));tw=2.4*(1-om)**1.5*(1-q);a=phi[j]+turn+tw                     # twisted: the leads are ahead of the middle in their turning
        o=o*(1-.05*(.5+.5*np.sin(2*phi[j]+1.))-.03*(.5+.5*np.sin(5*phi[j]+.4)));d=np.cos(a)[:,None]*e1+np.sin(a)[:,None]*e2;k=-d[-1,0];lim=(c[0]-CLEAR)/max(k,1e-3)/RAD if k>0 else 9.;o=min(o,.05+.95*lim) if lim<o else o;rho=rr*o*.925      # not through him: on his side it opens as it gets clear
        fold=np.minimum(.20,rho/11*1.3*np.sqrt(np.maximum(0,1/min(o,1.)**2-1)))*q                                      # what is not open yet lies in folds that run out from the middle
        lie=smooth01((om-.55)/.45);fold=fold*(1-.90*lie)*(1-lie+lie*smooth01((q-.18)/.55))                                                      # uneven, and once it is open they no longer meet in the middle like the ribs of a parasol
        edge=(.115*np.sin(3*phi[j]+tt*3.4)+.085*np.sin(7*phi[j]-tt*2.6+1.)+.045*np.sin(12*phi[j]+tt*2.))*q**2.2*om*(1-.40*smooth01((u-.75)/.25))+.030*q*np.sin(13*phi[j]+q*2.+tt*2)*om*(1-.6*lie)
        sail=om*q*(.090*np.sin(2*phi[j]+q*7.-tt*4.)+.060*np.sin(5*phi[j]-q*9.+tt*5.)+.032*np.sin(3*phi[j]+q*15.+1.))     # soft waves that run across the cloth
        hgt=(.42+.20*smooth01((u-.5)/.4))*om*(1-q**(1.35+.35*lie))+sail+fold*(.62*np.sin(11*phi[j]+q*1.4+1.1*np.sin(2*phi[j]+.5))+.42*np.sin(6*phi[j]-q*1.7+2.)+.34*np.sin(17*phi[j]+q*2.6+1.4*np.sin(3*phi[j])))+edge
        X[:,j]=c+rho[:,None]*d+hgt[:,None]*n-np.outer((1-q**1.2)*long_-.35*long_*(1-om),way*[1,1,.6])
    return X.reshape(-1,3),c,c-h0
def flight(g,X,V,T1,ps,cap,st):
    global S;t=g/FPS
    if g==FR(REL): st['bundle']=X[:N].copy()          # it leaves his hands as it lies in them, flies on whole, and opens on its way
    if t>REL+.02 and t<=LAND+.10:
        D,c,way=disc(t);u=np.repeat(smooth01((t-REL+.03-np.linspace(.05,.0,NR))/.30),NS)[:,None];D=(st['bundle']+way)*(1-u)+D*u;k=np.arange(N);s=np.repeat(np.linspace(.30,.55,NR),NS)*smooth01((t-REL)/.10);s=s*(1-smooth01((t-LAND+.05)/.09));m=ps[:N]<=0;T1[:N][m]=D[m];ps[:N][m]=s[m]*(X[:N][m][:,2]>.0);cap=np.full(NR,9.)
    elif t>LAND+.10 and t<HAUL0-.9: cap=np.full(NR,9.)
    if g==FR(HAUL0-.8):                              # out of sight, deep down: the line has closed it into a bag
        R=HH[FR(HAUL0)]['r'][0];dr_=unit(np.array([3.4,.25,-1.6])-R);hn=R+dr_*(MR*.985);q=X[:N].reshape(NR,NS,3).copy();s=spin*1.0;ra=np.array([1.11,R[1]+.02,.56]);la=np.linalg.norm(ra-R);dr_=unit(np.array([3.3,.25,-1.9])-ra);hn=ra+dr_*(MR*.99-la);S.out[:N]=1
        for i in range(NR): q[i]=hn+np.array([.10,0,-1.])*rr[i]*.97+np.c_[s*(.014+.03*(i/NR)+.11*SHAPE[i]),np.zeros(NS)]
        X=X.copy();V=V.copy();X[:N]=q.reshape(-1,3);V[:N]=0;m=st['m'];
        lb=np.linalg.norm(hn-ra)
        for k in range(int(m/DL)+1): d_=k*DL/m*(la+lb);X[N+k]=hn+(ra-hn)*d_/lb if d_<lb else ra+(R-ra)*(d_-lb)/la;S.out[N+k]=d_<lb
        V[N:]=0;X=f32(X);V=f32(V);st['hn']=hn
    if HAUL0-.8<=t<HAUL0+.1:
        for i in(0,): T1[:NS]=st['hn'];ps[:NS]=.6
    BAG[:]=0
    if t>=HAUL0-.9:                                   # narrow where it is pulled, wide low down where the fish are, drawn in again by the leads
        left=1-.95*smooth01((t-FISHED[0])/(FISHED[1]-FISHED[0]));cap=np.linspace(.022,.062,NR)+.115*SHAPE*left;cap[-3:]=.085;BAG[:]=.125*SHAPE*left
        if t>jerks()[-1]+JERK: BAG[:]=0;cap=cap+(np.linspace(.05,.13,NR)-cap)*smooth01((t-jerks()[-1]-JERK-1.9)/1.2)
    return T1,ps,cap,X,V
if __name__=='__main__':
    S=Sim();fb,fc,fe=FR(B0),FR(C0),NF-1
    # the pose it all hangs on: the net folded in his hands
    X=np.zeros((NT,3));LH,RH=HH[fb]['l'][0],HH[fb]['r'][0];fw=np.array([.45,-.9,0])*.05
    way=[(0,LH),(.40,LH+[.02,-.03,-.36]),(rr[R1],LH),((rr[R1]+rr[R2])/2,np.array([(LH[0]+RH[0])/2,max(.33,(LH[1]+RH[1])/2),.36])),(rr[R2],RH),(rr[R2]+.24,np.array([RH[0]-.01,.13,.60])),(RAD,np.array([RH[0]-.02,.07,.46]))]
    cen=np.stack([np.interp(rr,[k[0] for k in way],[k[1][q] for k in way]) for q in range(3)],1)
    for i in range(NR): X[i*NS:(i+1)*NS]=cen[i]+np.c_[spin*(.012+.05*rr[i]/RAD),np.zeros(NS)]
    k=np.arange(NL)*DL;q=[(0,LH),(np.linalg.norm(LH-RH)*1.08+.03,RH),(1.3,np.array([.42,.30,.15])),(2.1,PT[int(2.1/DL)]+[0,0,.05])];X[N:]=np.stack([np.interp(k,[a[0] for a in q],[a[1][z] for a in q]) for z in range(3)],1);X[N:][k>2.1]=PT[k>2.1]
    X=f32(X);V=np.zeros_like(X);t0=time.time()
    HH.append(HH[fb]);hl=[Hold(-99,999,'l',0),Hold(-99,999,'l',R1,.010),Hold(-99,999,'r',R2)]
    keep=(HH,XB);HH=[HH[fb]]*200;XB=np.repeat(XB[fb:fb+1],200,0);o,X,V=play(S,X,V,60,130,hl,'settle');HH,XB=keep;star=X.copy();print('settled %.0f s'%(time.time()-t0),flush=True)
    V=np.zeros_like(X);oc,XC,VC=play(S,X,V,fc,fe,holds('C'),'C');print('C %.0f s'%(time.time()-t0),flush=True)
    X0=XC.copy();X0[N:]=np.concatenate([OVER(np.arange(int(OVL/DL))*DL),PT[int(OVL/DL):]])
    for q in range(36): Sim().run(XC,VC,fe,fe,X0,X0,np.r_[np.full(N,.16),np.full(int(OVL/DL),.6),np.full(NL-1-int(OVL/DL),.06),1.],np.linspace(.05,.13,NR))
    heap=XC.copy();VC[:]=0;X0H=heap[:N].copy();HP=heap[:N].reshape(NR,NS,3).mean(1);print('the heap: horn',HP[0].round(2),'row R1',HP[R1].round(2),'R2',HP[R2].round(2),'top %.2f'%heap[:N,2].max())
    for turn in range(2):                             # the pose with the net in his hands is the one he comes to by himself, taking it up: no join there
        oa,XA,VA=play(S,heap,VC,0,fb,holds('A'),'A',log=turn>0);star=XA.copy();VS=VA.copy()
        if turn: break
        oc,XC,VC=play(S,star,np.zeros_like(star),fc,fe,holds('C'),'C',log=False);X0=XC.copy();X0[N:]=np.concatenate([OVER(np.arange(int(OVL/DL))*DL),PT[int(OVL/DL):]])
        for q in range(36): Sim().run(XC,VC,fe,fe,X0,X0,np.r_[np.full(N,.16),np.full(int(OVL/DL),.6),np.full(NL-1-int(OVL/DL),.06),1.],np.linspace(.05,.13,NR))
        heap=XC.copy();VC[:]=0;X0H=heap[:N].copy()
    oc,XC,_=play(S,star,np.zeros_like(star),fc,fe,holds('C'),'C',goal=None,log=False);print('A %.0f s'%(time.time()-t0),flush=True)
    ob,XE,VE=play(S,star,VS*.5,fb,fc,holds('B'),'B',goal=star);print('B %.0f s'%(time.time()-t0),flush=True)
    def close(o,goal,n=10):                          # what is left of the way to the pose it must end in, spread over the last moments
        d=goal-o[-1];q_=np.linalg.norm(d,axis=1);print('  left over at the join: net %.3f m, line %.3f m (node %d)'%(q_[:N].max(),q_[N:].max(),q_[N:].argmax()));
        for i in range(n): o[-1-i]=o[-1-i]+d*smooth01(1-i/n)
        return o
    ob=close(ob,star,20);oc=close(oc,heap,24)
    for nm,o in(('star',star),('A',oa[-24]),('B',ob[-24])): m=o[:N].reshape(NR,NS,3).mean(1);print('  shape',nm,*[f'{q}:{m[q].round(2)}' for q in(4,9,13,16,19,22,25,27)])
    np.savez(shop.S+'net.npz',X=np.concatenate([oa[:-1],ob[:-1],oc]).astype(np.float32),NR=NR,NS=NS,NL=NL,rr=rr)
