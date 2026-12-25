"""The game's files of the movement: dressed.npz, net.npz, poses.pkl -> net.bin (then godot/tools/bake_net.gd)
Which moments are kept (more of them where things go fast), the places of every point at each of them, and what is worked out once:
how the boat rocks, where the child looks, the fish, the drops and the splashes. Prints how far the played movement is from the full one."""
import shop,sys,json,pickle,numpy as np
from cast import *
S=shop.S;G=np.array([[1,0,0],[0,0,1],[0,-1,0.]]);unit1=lambda v:v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12)
P=pickle.load(open(S+'poses.pkl','rb'));Z=np.load(S+'net.npz');D=np.load(S+'dressed.npz');NX=Z['X'].astype(float);NR,NS,NL=int(Z['NR']),int(Z['NS']),int(Z['NL']);N=NR*NS;rr=Z['rr'];XA=D['X'].astype(float);T=D['T'];U=D['U'].astype(float)
nf=len(NX);X=XA[:nf].copy();XO=XA[nf-1:].copy();assert len(XO)==NO+1;F0,F1=int(round(B0*FPS)),int(round(C0*FPS));HH=P['H']
sm=lambda u:np.clip(u,0,1)**2*(3-2*np.clip(u,0,1))
from scipy.ndimage import gaussian_filter1d as g1
for a,b in((0,F0),(F0,F1),(F1,nf-1)): X[a:b+1]=g1(X[a:b+1],.7,axis=0,mode='nearest')          # the cloth's small shivers
# ---- joins: into the sitting man of the rowing file, and round from the end of a throw to the beginning of the next
sit=np.load(S+'sit.npy').astype(float)
def join(A,at,goal,n,back):
    d=goal-A[at].copy()
    for k in range(n):
        f=at-k if back else at+k
        if 0<=f<len(A): A[f]+=d*sm(1-k/n)
    return float(np.linalg.norm(d,axis=1).max())
stand=X[F0].copy();e=X[F1].copy();after=X[F1:F1+16].copy()
print('joins of the man: end of a throw to its beginning %.3f m,'%join(X,F1,stand,18,True),end=' ')
d=stand-e
for k in range(1,16): X[F1+k]=after[k]+d*sm(1-k/16)
print('sitting down %.3f m, standing up %.3f m'%(join(X,nf-1,sit,16,True),join(X,0,sit,16,False)))
XO[:]=g1(XO,.7,axis=0,mode='nearest');rest=np.load(S+'g/row.npz')['X'][39].astype(float);print('oars: sitting %.3f m, at the oars %.3f m'%(join(XO,0,sit,14,False),join(XO,NO,rest,14,True)))
# ---- which moments
def hermite(t,k):
    """how much each of the four moments round t counts; k: their times"""
    a,b,c,d=k;h=c-b;u=(t-b)/h;h0=b-a;h2=d-c;h00=2*u**3-3*u*u+1;h10=u**3-2*u*u+u;h01=1-h00;h11=u**3-u*u;w=np.zeros(4);w[1]+=h00;w[2]+=h01
    def slope(s,i,ha,hb):                      # at moment i, from its two neighbours
        if ha<=1e-6: w[i+1]+=s/hb;w[i]-=s/hb;return
        if hb<=1e-6: w[i]+=s/ha;w[i-1]-=s/ha;return
        q=hb/ha;w[i+1]+=s*(1/hb)*ha/(ha+hb);w[i]-=s*(1/hb)*ha/(ha+hb);w[i]+=s*(1/ha)*hb/(ha+hb);w[i-1]-=s*(1/ha)*hb/(ha+hb)
    slope(h10*h,1,h0,h);slope(h11*h,2,h,h2);return w
hand=D['hand'] if 'hand' in D else None
names=pickle.load(open(S+'w/man_low.pkl','rb'));order=sorted(names['L'],key=lambda g:g['name'] in('shirt','neck'));NM=np.concatenate([np.full(len(g['V']),g['name']) for g in order]);TAG=np.concatenate([np.full(len(g['V']),g['part']) for g in order]);assert len(NM)==X.shape[1]
hv=np.where(NM=='hands')[0][::2];bv=np.arange(0,X.shape[1],9);vis=np.where(NX[:,:,2]>-1.0,1,0)
key=np.concatenate([X[:,hv],X[:,bv]],1);nk=NX[:,::5];nv=(nk[:,:,2]>-.8)
SEG=[(0,F0),(F0,F1),(F1,nf-1)]
LIM=(.018,.034,.085)                                               # metres: how far his hands, the rest of him (but for a fiftieth of it) and the net may be from the full movement
nh=len(hv);line=NX[:,N:N+75:2];lv=(line[:,:,2]>.1)&(line[:,:,0]<1.3)
def off_hand(L,f):                                                  # how far a closed hand is from the line
    o=0.
    for q in 'lr':
        if HH[f][q][2]<.05 and REL-.1<f/FPS<LIFT+.3:
            a=L[:-1];d=L[1:]-a;c=HH[f][q][0];u=np.clip(((c-a)*d).sum(1)/((d*d).sum(1)+1e-9),0,1);o=max(o,np.linalg.norm(a+d*u[:,None]-c,axis=1).min())
    return o
Zh=[-.55,-.45,-.35,-.2,-.1,0,.2,.4,.53];Hh=[0,.28,.52,.73,.86,.95,1.04,1.09,1.105]
def in_wood(L):
    o=0.
    for u in np.linspace(0,1,9): q=L[:-1]*(1-u)+L[1:]*u;h=np.interp(q[:,2],Zh,Hh);d=np.minimum(np.minimum(.535-q[:,2],h-q[:,0]),q[:,0]-(h-.065));d[(abs(q[:,1])>1.9)|(q[:,2]<-.05)]=-1;o=max(o,d.max())
    return o
def in_hand(V,f,q):
    c=HH[f][q][0];L=V[N:];a=L[:-1];d=L[1:]-a;u=np.clip(((c-a)*d).sum(1)/((d*d).sum(1)+1e-9),0,1);return min(np.linalg.norm(V[:N]-c,axis=1).min(),np.linalg.norm(a+d*u[:,None]-c,axis=1).min())
def err(f,ks):
    w=hermite(f,ks);a=np.abs(np.tensordot(w,key[ks],1)-key[f]).max(1);b=np.linalg.norm(np.tensordot(w,nk[ks],1)-nk[f],axis=1)*nv[f]
    if off_hand(np.tensordot(w,NX[ks][:,N:],1),f)>max(.016,off_hand(NX[f][N:],f)+.004): return 9.
    if 4.2<f/FPS<C0+1.:                                              # a closed hand has a cord of the net or the line in it, played too
        v=np.tensordot(w,NX[ks],1)
        for q in 'lr':
            if HH[f][q][2]<.05 and in_hand(v,f,q)>max(.016,in_hand(NX[f],f,q)+.004): return 9.
    if LAND<f/FPS<LIFT+2.8:                                          # and how deep the line would run in the wood of the rail
        if in_wood(np.tensordot(w,NX[ks][:,N:],1))>max(.008,in_wood(NX[f][N:])+.005): return 9.
    return max(a[:nh].max()/LIM[0],np.percentile(a[nh:],98)/LIM[1],np.percentile(b,97)/LIM[2],(np.linalg.norm(np.tensordot(w,line[ks],1)-line[f],axis=1)*lv[f]).max()/.14)
quick=lambda f:WOUND-.5<=f/FPS<=LAND+.9                              # the throw itself: every one of the 24 a second
keep=[]
for a,b in SEG:
    ks=sorted(set(list(range(a,b,8))+[b]+[f for f in range(a,b) if quick(f)]))
    while True:
        bad=[]
        for i in range(len(ks)-1):
            q=[ks[max(0,i-1)],ks[i],ks[i+1],ks[min(len(ks)-1,i+2)]]
            es=[(err(f,q),f) for f in range(ks[i]+1,ks[i+1])]
            if es and max(es)[0]>1: bad.append((ks[i]+ks[i+1])//2)
        if not bad: break
        ks=sorted(set(ks+bad))
    keep.append(ks);print('  part %d: %d moments of %d'%(len(keep),len(ks),b-a+1),flush=True)
def err_o(f,ks): a=np.abs(np.tensordot(hermite(f,ks),XO[ks],1)-XO[f]).max(1);return max(a[hv].max()/.012,np.percentile(a,98)/.025)
ko=sorted(set(list(range(0,NO,6))+[NO]))
while True:                                                          # putting the oars out
    bad=[]
    for i in range(len(ko)-1):
        q=[ko[max(0,i-1)],ko[i],ko[i+1],ko[min(len(ko)-1,i+2)]];es=[err_o(f,q) for f in range(ko[i]+1,ko[i+1])]
        if es and max(es)>1: bad.append((ko[i]+ko[i+1])//2)
    if not bad: break
    ko=sorted(set(ko+bad))
print('  the oars: %d moments of %d'%(len(ko),NO+1))
KS=keep[0][:-1]+keep[1]+keep[2]                                     # the end of a throw and the beginning of the next stand for the same pose, both are kept
kt=np.array(KS)/FPS;parts=[0,len(keep[0])-1,len(keep[0])-1+len(keep[1]),len(KS)]
print('moments',len(KS))
# ---- the boat rocks: his weight to one side, and the push of the throw
hip=np.array([ (P['O'][f]+0) for f in range(nf)]);C=np.array([X[f].mean(0) for f in range(nf)]);x=C[:,0]-C[0,0];y=C[:,1]-C[0,1];ax=np.gradient(np.gradient(x))*FPS*FPS
load=np.interp(np.arange(nf)/FPS,[0,HAUL0,HAUL0+.4,LIFT,LIFT+2.6,LIFT+3.4,END],[0,0,.4,.8,1.2,0,0])
def swing(force,w0=2*np.pi/2.3,z=.16,g=1.):
    o=np.zeros(nf);a=v=0.
    for rnd in range(2):
        for f in range(nf):
            for _ in range(8): v+=(w0*w0*(force[f]*g-a)-2*z*w0*v)/FPS/8;a+=v/FPS/8
            o[f]=a
    return o
roll=swing(np.clip(x*6-ax*.08,-3,3)+load*1.3);pitch=swing(y*1.4,2*np.pi/1.9,.2)          # degrees; + = the +x side goes down
for A in(roll,pitch): A-=A[0]
def ring(A):
    A[:14]*=sm(np.arange(14)/13);A[-20:]*=sm(np.arange(19,-1,-1)/19);j=A[F0]-A[F1]
    for k in range(20): A[F1-k]+=j*sm(1-k/20);
    for k in range(1,20): A[F1+k]+=j*sm(1-k/20)
ring(roll);ring(pitch);print('the boat rocks up to %.1f degrees sideways, %.1f lengthways'%(np.abs(roll).max(),np.abs(pitch).max()))
# ---- where the child looks: from his own head (kit: he sits turned to the bow)
E_=jerks()[-1]+JERK;hd=np.array([-.17,1.50,.86])+shop.BOY;mid=NX[:,:N].mean(1);lk=[]
for f in range(nf):
    t=f/FPS;hs=(HH[f]['l'][0]+HH[f]['r'][0])/2;q=hs if t<REL else mid[f]*[1,1,0]+[0,0,max(0,mid[f][2])] if t<LAND+1.5 else np.array([2.2,.6,0.]) if t<LIFT-1.5 else mid[f];
    if t>C0: q=hs
    if E_+.35<t<E_+2.1: q=np.array([.27,1.22,-.1])                  # at the fish that have just fallen
    if t<1.2 or t>END-.8: q=np.array([0,.3,.9])
    d=q-hd;lk.append([np.clip(np.degrees(np.arctan2(d[0],-d[1])),-20,78),np.clip(np.degrees(np.arctan2(d[2],np.hypot(d[0],d[1]))),-42,30)])
lk=np.array(lk);lk=g1(lk,3.5,axis=0,mode='nearest')
# how he leans: (degrees forward, degrees to the water's side). Back when the net, the man's hand or an oar comes near, forward to see it fly, and over the crate
le=curve([(0,(0,0)),(1.2,(2,0)),(4.,(2,0)),(B0+2.,(3,1)),(B0+4.2,(1,0)),(WOUND-.55,(-9,-6)),(WOUND+.10,(-12,-8)),(REL+.20,(-7,-4)),(LAND-.2,(6,4)),(LAND+1.6,(8,5)),(HAUL0-.8,(4,3)),
  *[(HAUL0+PULL*i,(4+(i%2)*1.5,3+(i%3))) for i in range(0,NP,2)],(LIFT+.6,(8,5)),(LIFT+2.2,(4,2)),(LIFT+3.3,(-9,-6)),(jerks()[0]+.2,(-12,-7)),(jerks()[1],(-10,-6)),(E_,(-7,-3)),(E_+.60,(9,6)),(E_+1.9,(11,8)),(E_+2.9,(3,2)),(C0+1.4,(3,1)),(C0+3.,(1,0)),(END,(0,0)),
  (END+.25,(0,0)),(END+.70,(-13,-8)),(END+1.50,(-12,-8)),(END+2.15,(-1,0)),(END+OARS,(0,0))]);lean=[]
for f in range(nf+NO): t=f/FPS;v=np.array(le(t),float);w=float(np.clip(min(t,END-t,2)/2,0,1));v[0]+=w*1.1*np.sin(t*.93);v[1]+=w*.8*np.sin(t*.61+1.);lean.append([round(float(x_),2) for x_ in v])
for f in range(nf): lk[f][1]=np.clip(lk[f][1]+.6*lean[f][0],-42,34)                                          # his head stays more level than his back
# ---- fish: in the bottom of the bag while he hauls, then into the crate
rg=np.random.default_rng(5);NFISH=20;fish=np.zeros((nf,NFISH*2,3));SHK=jerks()[0];GONE=np.array([.27,1.25,-5.]);landed=[];turns_=[0]*6+[1]*8+[2]*6
for k in range(NFISH):
    a=rg.integers(NS);row=int(rg.integers(NR-9,NR-3));deep=rg.uniform(.55,.98);t0=jerks()[turns_[k]]+.42+rg.uniform(0,.12);f0=int(round(t0*FPS));wr=rg.uniform(0,6);to=np.array([rg.uniform(.13,.41),rg.uniform(1.03,1.47),-.105+.03*rg.random()]);turn=unit1(np.array([rg.normal(),rg.normal(),0.]))
    def held(f):
        q=NX[f][row*NS:(row+1)*NS];c=q.mean(0);up=NX[f][(row-2)*NS:(row-1)*NS].mean(0);p=c+(q[a]-c)*deep;s=np.sin(f*2.3+wr);d=unit1(unit1(up-c)+.5*s*unit1(np.cross(up-c,q[a]-c)));return p+.010*s*unit1(q[a]-c),d
    p0,d0=held(f0);v0=np.clip((held(f0)[0]-held(f0-2)[0])*FPS/2,-1.6,.3);T_=(v0[2]+np.sqrt(v0[2]**2+19.6*max(.05,p0[2]-to[2])))/9.8;landed.append(t0+T_)
    for f in range(nf):
        t=f/FPS;s_=t-f0/FPS
        if t<HAUL0 or s_>T_+.75: p,d=GONE,turn
        elif s_<=0: p,d=held(f)
        elif s_<=T_: u=s_/T_;p=np.r_[p0[:2]+(to[:2]-p0[:2])*u,p0[2]+v0[2]*s_-4.9*s_*s_];d=unit1(d0*(1-u)+turn*u+.55*np.sin(s_*26+wr)*np.array([turn[1],-turn[0],.3]))
        else: w_=s_-T_;hop=.05*abs(np.sin(w_*13))*np.exp(-w_*4);p=to+[0,0,hop-.12*sm((w_-.45)/.3)];d=unit1(turn+.6*np.exp(-w_*3)*np.sin(w_*24+wr)*np.array([turn[1],-turn[0],.4]))       # flaps, and is one of the heap
        fish[f,2*k]=p;fish[f,2*k+1]=d
landed=sorted(landed)
# ---- how open the net is at each knot (1 = pulled out flat, 0 = folded together): the cords stand closer
Q=NX[:,:N].reshape(nf,NR,NS,3);rad=np.linalg.norm(np.diff(Q,axis=1,append=Q[:,-1:]*2-Q[:,-2:-1]),axis=3)/(rr[1]-rr[0]);ch=np.linalg.norm(np.roll(Q,-1,2)-Q,axis=3)/(2*np.pi*rr[None,:,None]/NS);op=np.clip(np.sqrt(np.clip(rad,0,1.1)*np.clip(ch,0,1.1)),.02,1.1);op=g1(op,1.0,axis=2,mode='wrap')
mid_=Q.mean(2,keepdims=True);far_=np.linalg.norm(Q-mid_,axis=3);out_=np.clip(far_/(np.percentile(far_,85,axis=2)[:,:,None]+1e-6),0,1);out_=g1(out_,.6,axis=2,mode='wrap')       # drawn together, the number says instead how far out of the bundle a cord lies (net_cord.gdshader)
k_=sm((op.mean(2)-.26)/.16)[:,:,None];op=(.02+.13*out_)*(1-k_)+op*k_
low=Q.reshape(nf,NR,NS,3)
# ---- splashes where the leads come down, drops from the net as it comes up
spl=[]
for j in range(NS):
    for f in range(int(REL*FPS),int((LAND+.6)*FPS)):
        a,b=Q[f,-1,j,2],Q[f+1,-1,j,2]
        if a>0>=b: u=a/(a-b);p=Q[f,-1,j]*(1-u)+Q[f+1,-1,j]*u;spl.append([p[0],p[1],(f+u)/FPS]);break
spl=np.array(spl);print('leads meet the water between %.2f and %.2f s (%d of %d)'%(spl[:,2].min(),spl[:,2].max(),len(spl),NS));cen=spl[:,:2].mean(0);rad_=np.linalg.norm(spl[:,:2]-cen,axis=1);a_=np.arctan2(-(spl[:,1]-cen[1]),spl[:,0]-cen[0]);fit=np.linalg.lstsq(np.stack([np.ones(len(a_)),np.cos(2*a_),np.sin(2*a_),np.cos(3*a_),np.sin(3*a_)],1),rad_,rcond=None)[0];print('the edge on the water: %.2f to %.2f m from its middle, round but for'%(rad_.min(),rad_.max()),fit[1:].round(2));q=spl[:,:2]-cen;A_=np.linalg.lstsq(np.c_[q/np.linalg.norm(q,axis=1)[:,None],np.ones(len(q))],spl[:,2],rcond=None)[0];touched=-A_[:2]*2*min(1.,(spl[:,2].max()-spl[:,2].min())/(2*np.linalg.norm(A_[:2])+1e-9));touch=float(np.percentile(spl[:,2],3));print('it touches first at',touched.round(3));print('ring: middle',cen.round(2),'radius %.2f to %.2f'%(rad_.min(),rad_.max()))
drops=[];rate=np.interp(np.arange(nf)/FPS,[0,LIFT-1.6,LIFT-.4,LIFT+2.8,LIFT+4.2,SHK+1.6,SHK+3.4,END],[0,0,60,85,45,30,0,0])/FPS;acc=0.
for f in range(nf-1):
    acc+=rate[f]
    while acc>1:
        acc-=1;i=rg.integers(NR*2//5,NR);j=rg.integers(NS);p=Q[f,i,j]
        if p[2]<.10: continue
        v=(Q[f+1,i,j]-p)*FPS*.4;out=p[0]>1.1;z1=0. if out else (-.16 if p[1]>.2 and abs(p[0])<.5 else .42 if p[1]<.2 else -.05);
        if p[2]-z1<.08: continue
        T_=(v[2]+np.sqrt(max(0,v[2]**2+19.6*(p[2]-z1))))/9.8;drops.append([*p,*v,f/FPS,T_,1. if out else 0.])
drops=np.array(drops);print('drops',len(drops))
# ---- where the line, and then the net, comes out of the water at each pull
pulls_=[]
for t,_ in pulls()+[(LIFT+.45,0),(GRAB[0]+.05,0),(GRAB[1]+.05,0)]:
    f=int(round((t+.35)*FPS));l=NX[f][N:N+80];k=next((k for k in range(79) if (l[k,2]<=0)!=(l[k+1,2]<=0) and l[k,0]>1.),None);q=Q[f][(np.abs(Q[f][...,2])<.12)&(Q[f][...,0]>1.)]
    p=l[k] if k is not None and Q[f][0,:,2].mean()<0 else q.mean(0) if len(q) else None
    if p is not None: pulls_.append([round(f/FPS,3),round(float(p[0]),3),round(float(-p[1]),3)])
print('comes out of the water at',pulls_)
# ---- how good is it: numbers over the whole movement
def played(A,f):
    for a,b in((0,parts[1]),(parts[1],parts[2]-1),(parts[2],parts[3]-1)):
        if KS[a]<=f<=KS[b]:
            i=max(a,int(np.searchsorted(KS[a:b+1],f,side='right'))-1+a);i=min(i,b-1);q=[KS[max(a,i-1)],KS[i],KS[i+1],KS[min(b,i+2)]];return np.tensordot(hermite(f,q),A[q],1)
rep={}
mh=[];mn=[]
for f in range(0,nf):
    a=played(X,f);mh.append(np.linalg.norm(a-X[f],axis=1).max());b=np.linalg.norm(played(NX,f)-NX[f],axis=1);mn.append((b*(NX[f][:,2]>-.5)).max())
rep['played_man_cm']=round(max(mh)*100,2);rep['played_net_cm']=round(max(mn)*100,2);print('played against the full movement: he %.1f cm (at %.2f s), the net %.1f cm (at %.2f s) at most'%(max(mh)*100,np.argmax(mh)/FPS,max(mn)*100,np.argmax(mn)/FPS))
# ---- write
blob=[];head={};size=0
def add(a,t):
    global size
    b=np.ascontiguousarray(a,t).tobytes();blob.append(b);size+=len(b);return [size-len(b),len(b)]
def snorm(V):
    n=np.zeros_like(V);a,b,c=V[T[:,0]],V[T[:,1]],V[T[:,2]];q=np.cross(b-a,c-a)
    for i in range(3): np.add.at(n,T[:,i],q)
    return unit1(n)
def tex(A,fill=0.):                                                 # rows of points, one block a moment, four half floats
    W=2048;m,n,c=A.shape;B=np.full((m,n,4),fill,np.float32);B[:,:,:c]=A;B=B.reshape(-1,4);h=-(-len(B)//W);O=np.zeros((h*W,4),np.float32);O[:len(B)]=B;return dict(w=W,h=h,n=n,data=add(O.astype(np.float16),'<f2'))
XM=np.concatenate([X[KS],XO[ko]]);MX=XM@G.T;head['man']=tex(MX);nn=np.array([snorm(x) for x in XM])@G.T;W=2048;B=np.zeros((-(-nn.shape[0]*nn.shape[1]//W)*W,4),np.uint8);B[:nn.shape[0]*nn.shape[1],:3]=np.round(nn.reshape(-1,3)*127+128).clip(0,255);head['man_n']=dict(w=W,h=len(B)//W,n=nn.shape[1],data=add(B,'u1'))
A=np.concatenate([np.concatenate([Q[KS].reshape(len(KS),N,3)@G.T,op[KS].reshape(len(KS),N,1)],2),np.concatenate([NX[KS][:,N:]@G.T,np.ones((len(KS),NL,1))],2),np.concatenate([fish[KS]@G.T,np.ones((len(KS),NFISH*2,1))],2)],1);head['net']=tex(A)
key_=np.c_[T.reshape(-1),np.round(U.reshape(-1,2)*16384)].astype(np.int64);_,first,inv=np.unique(key_,axis=0,return_index=True,return_inverse=True);c=T.reshape(-1)[first];uv=U.reshape(-1,2)[first].copy();uv[:,1]=1-uv[:,1]
ref=int(round((B0+.1)*FPS));head['man_mesh']=dict(index=add(inv.reshape(-1,3)[:,::-1].ravel(),'<i4'),uv=add(uv,'<f4'),pt=add(np.c_[TAG[c],c],'<f4'),v=add((X[ref]@G.T)[c],'<f4'),n=add((snorm(X[ref])@G.T)[c],'<f4'))
head.update(NR=NR,NS=NS,NL=NL,rr=rr.tolist(),fish=NFISH,times=kt.tolist()+[END+k/FPS for k in ko],parts=parts+[len(KS)+len(ko)],oars=[[np.round(np.asarray(s_).reshape(3,3)@G.T,4).ravel().tolist() for s_ in o_] for o_ in P['oars']],when=dict(up=B0,gathered=B0+3.9,release=REL,land=touch,sunk=LAND+2.4,haul=HAUL0,lift=LIFT,shake=SHK,lay=F1/FPS,end=END,out=END+OARS),landed=[round(t,3) for t in landed],first=[float(touched[0]),float(-touched[1])],roll=[round(float(v),3) for v in roll[::2]],pitch=[round(float(v),3) for v in pitch[::2]],look=[[round(float(a),1),round(float(b),1)] for a,b in lk[::2]],fps=FPS/2,
  splash=[[round(float(p[0]),3),round(float(-p[1]),3),round(float(p[2]),3)] for p in spl],middle=[float(cen[0]),float(-cen[1])],wide=float(fit[0]),shape=[float(v) for v in fit[1:]],lean=lean,pulls=pulls_,drops=[[round(float(v),3) for v in (d[0],d[2],-d[1],d[3],d[5],-d[4],d[6],d[7],d[8])] for d in drops],report=rep)
h=json.dumps(head).encode();open(S+'net.bin','wb').write(np.array([len(h)],'<i4').tobytes()+h+b''.join(blob));print('net.bin %.1f MB: him %.1f, his normals %.1f, the net %.1f'%(size/1e6,head['man']['data'][1]/1e6,head['man_n']['data'][1]/1e6,head['net']['data'][1]/1e6))
