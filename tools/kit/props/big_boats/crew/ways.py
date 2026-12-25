"""T3-net (25 Dec 2026): the ways the two men of a tartana go between their work and the net: tiller_net, net_tiller, rope_net, net_rope. Real steps: a foot that stands does not move.
Worked out in the boat's own metres with this folder's axes (x to port, y to the STERN, z up from the water; yaw 0 = to the bow, 90 = to port); handed on in the frame of the station
the man has when he is not at the net ("tiller" or "rope"; both face the bow, so that is only a move). Each begins and ends exactly as he stands or sits there (moves.py)."""
from moves import *
from scipy.ndimage import gaussian_filter1d as _g1
LATE=.5                                                      # the two stand half a metre fore and aft of the middle of the net's station
def deck(p): return float(np.interp(-p[1],[-4.15,-2.55,-1.05,0.],[.586,.485,.463,.448]))-.05*p[0]**2      # (from data/big_boats.json: the deck at tiller, nets, hatch and rope; a little lower to the side)
d_=lambda a: np.array([np.sin(R(a)),-np.cos(R(a))]);l_=lambda a: np.array([np.cos(R(a)),np.sin(R(a))])
# the steps: which foot, the place under his hips, which way he goes there
STEPS=dict(rope_net=[('l',.55,.16,62),('r',.68,.42,108),('l',.78,.78,112)],net_rope=[('r',.84,.80,32),('l',.72,.48,2),('r',.60,.20,-4)],
    tiller_net=[('l',-.33,3.74,24),('r',-.24,3.30,24),('l',.08,2.88,36),('r',.42,2.50,44),('l',.70,2.22,62)],
    net_tiller=[('l',.80,2.28,150),('r',.56,2.58,208),('l',.24,2.96,214),('r',-.08,3.36,204),('l',-.33,3.72,168),('r',-.40,4.02,112)])
STEP,SWING=.46,.45                                           # seconds from one step to the next; how long a foot is in the air
class Way(Rope):
    def __init__(s,name,g):
        s.name=name;s.g=g;s.f=Fig();s.a,s.b=name.split('_');s.o=np.array([g['origin'][0],-g['origin'][2],g['origin'][1]]);n=g['net'];zc=-n[2]+(-LATE if 'rope' in name else LATE);nx=n[0]
        Y=.47                                                 # how each stands or sits at his place: hips, body, feet (moves.py Rope.rest, Net.body rest, Steer.pose(0,0))
        s.AT=dict(rope=dict(hip=np.array([.03,Y,.897])+s.o,yaw=10.,lean=2.,side=2.5,tilt=6.,sside=-4.,tw=6.,look=np.array([1.2,-4,2.1])+s.o,l=(.155+s.o[0],Y-.32+s.o[1],13.),r=(-.135+s.o[0],Y-.02+s.o[1],-17.)),
            net=dict(hip=np.array([nx-.60,zc+.02,.895+n[1]]),yaw=86.,lean=3.,side=-2.,tilt=8.,sside=3.,tw=-6.,look=np.array([nx+3.2,zc+.4,.2+n[1]]),l=(nx-.30,zc+.155,102.),r=(nx-.62,zc-.155,78.)),
            tiller=dict(hip=np.array([-.64,-.83,.528])+s.o,yaw=64.,lean=3.,side=0.,tilt=9.,sside=0.,tw=0.,look=np.array([.9,-9,1.75])+s.o,l=(-.12,-.66+s.o[1],78.),r=(-.18,-1.07+s.o[1],54.)))
        if s.a=='haul': return s.heave(nx,zc,n[1])
        A,B=s.AT[s.a],s.AT[s.b];up=.95 if s.a=='tiller' else .12;dn=1.25 if s.b=='tiller' else .45;s.up,s.dn=up,dn
        F=[(q,)+s.fall(q,(x,y),w) for q,x,y,w in STEPS[name]];q=F[-1][0];q2='r' if q=='l' else 'l';F+=[(q2,)+B[q2],(q,)+B[q]]
        t=up;s.st=dict(l=[],r=[]);s.when=[]
        for i,(q,x,y,w) in enumerate(F):
            s.st[q].append((t,t+SWING,(x,y),w,.05 if i<len(F)-1 else .035));s.when.append((t,q));t+=STEP
        s.t1=t-STEP+SWING;s.END=round((s.t1+dn)*FPS)/FPS;s.NF=int(round(s.END*FPS))+1
        s.ft={q:Foot(0.,A[q][:2],A[q][2],s.st[q],curve(sorted([(0.,0.)]+[k for a,*_ in s.st[q] for k in((max(.01,a-.24),0.),(a,27. if s.a=='tiller' else 20.),(a+.22,0.))])),lambda t:0.) for q in 'lr'}
        s.body_();s.hands_()
    def fall(s,q,c,w): sg=1 if q=='l' else -1;p=np.array(c)+d_(w)*.15+l_(w)*sg*.095;return (p[0],p[1],w+sg*7)
    def body_(s):
        T=np.arange(0,s.END+1e-9,1/96);A,B=s.AT[s.a],s.AT[s.b];n=len(T);e=lambda t0,t1:sm(T,t0,t1)
        fp={q:np.array([[*s.ft[q](t)[0],s.ft[q](t)[1]] for t in T]) for q in 'lr'};air={q:np.array([s.ft[q](t)[2] for t in T])/.05 for q in 'lr'}
        w=(fp['l'][:,2]+fp['r'][:,2])/2;w=_g1(w,16,mode='nearest');mid=(fp['l'][:,:2]+fp['r'][:,:2])/2;mid=np.stack([_g1(mid[:,i],15,mode='nearest') for i in(0,1)],1)
        xy=mid-np.array([d_(a) for a in w])*.14;L=np.array([l_(a) for a in w]);sw=_g1(air['r']-air['l'],8,mode='nearest');xy=xy+L*(sw*.022)[:,None]      # his weight over the foot that stands
        dk=np.array([deck(p) for p in xy]);step=_g1(np.clip(air['l']+air['r'],0,1),7,mode='nearest');z=dk+(.848 if s.name=='tiller_net' else .868)+.022*step
        lo=lambda t0,t1:(1-e(t0,t1));en=lambda t0,t1:e(t0,t1)
        h=np.c_[xy,z]
        if s.a=='tiller': a0=1-e(.28,s.up+.12)                # up from the bench: first the body bends forward, then the legs lift him
        else: a0=1-e(.0,s.up+.55)
        b0=e(s.t1-.05,s.END-.18) if s.b=='tiller' else e(s.t1-.45,s.END-.12)
        c0=A['hip']-h[0];c1=B['hip']-h[-1];s.T=T
        go=e(s.up-.05,s.up+.35)*(1-e(s.t1-.35,s.t1+.1))       # 1 while he walks
        mix=lambda k,v:(A[k]*a0+B[k]*b0+(1-a0-b0)*v)
        ws=np.interp(T,T,w);yaw=ws+(A['yaw']-ws[0])*a0+(B['yaw']-ws[-1])*b0
        bend=np.zeros(n)
        if s.a=='tiller': bend+=26*np.exp(-((T-.42)/.26)**2)
        if s.b=='tiller': bend+=27*np.exp(-((T-(s.END-.62))/.27)**2)
        s.air=sw*go
        K=dict(hip=h+c0*a0[:,None]+c1*b0[:,None],yaw=yaw+3*s.air,lean=mix('lean',4.)+bend*.6,side=mix('side',0.)+s.air*1.5,tilt=mix('tilt',5.)+bend*.4,sside=mix('sside',0.)-s.air*1.5,tw=mix('tw',0.)-7*s.air)
        eye=np.c_[xy,z]+np.c_[np.array([d_(a) for a in _g1(w,1)])*2.6,np.full(n,-.05)];K['look']=A['look']*a0[:,None]+B['look']*b0[:,None]+eye*(1-a0-b0)[:,None]
        s.K={k:curve(list(zip(T[::4],np.asarray(v)[::4]))) for k,v in K.items()}
    def torso(s,t): K=s.K;s.f.body(K['hip'](t),float(K['yaw'](t)),float(K['lean'](t)),float(K['side'](t)),float(K['tilt'](t)),float(K['sside'](t)),float(K['tw'](t)),K['look'](t))
    def keys(s,who):
        """where his hands are at that place, from the movement made there: in this frame"""
        import boats
        hl=who=='haul';who='net' if hl else who;m=boats.mover(who,'tartana');w=(0.,0.) if who=='tiller' else (m.H0+NROUND if hl else 0.,);m.pose(*w);_,o=m.pose(*w);g=m.g['origin'];q={}
        for h in 'lr':
            c,a,op=o[h]
            if who=='net':
                M=rz(90);c=M@c+np.array([g[0],s.AT['net']['hip'][1]-.02,g[1]]);a=M@a
            else: c=c+np.array([g[0],-g[2],g[1]])
            q[h]=(c,a,op)
        return q
    def hands_(s):
        A,B=s.keys(s.a),s.keys(s.b);s.h={};side=lambda q,y:('c',((.275 if q=='l' else -.275),-.07+y,-.53+abs(y)*.18),((-.1 if q=='l' else .1),-1,.1),.62)
        for q in 'lr':
            K=[(0.,'w')+A[q]];o='r' if q=='l' else 'l'
            if A[q][2]<.1: K.append((.10,'w',A[q][0],A[q][1],.0));K.append((.24,'w',A[q][0]+np.array([0,.0,.03]),A[q][1],.7))      # lets go of tiller or rope
            for t,f in s.when[:-1]:                          # the arm swings with the other leg
                K.append((t+SWING*.75,)+side(q,-.15 if f==o else .11))
            if B[q][2]<.1: K+=[(s.END-.30,'w',B[q][0]+np.array([0,.0,.05]),B[q][1],.7),(s.END-.10,'w',B[q][0],B[q][1],0.)]
            K.append((s.END,'w')+B[q]);s.h[q]=Hand(K);s.h[q].solve(s.chest)
    def closed(s,q,t): return None
    def feet(s,q): return s.ft[q]
    def pose(s,t):
        s.torso(t);f=s.f;o={}
        for q in 'lr': st=s.ft[q](t);o['foot_'+q]=f.foot(q,st,deck(st[0]) if 0<t<s.END else deck(st[0]))
        for q in 'lr':
            p,a,op=s.h[q](t,f.C,f.O);p=clear(f,p,op if op<.86 else 0.)
            f.hand(q,p,a,op,r=.018,elbow=(.42,.22,-.9));o[q]=(f.held.copy(),f.axis.copy(),op)
        o['miss']=dict(f.miss);o['bend']=f.bend;q,off=f.snap();return (q,off-s.o),o

# ---- try 2 (26 Dec 2026): the end of the haul and the way back in one: haul_tiller (the after man), haul_rope (the fore man). Out of the last pull each takes his side of the bag's neck
#      at the rail, together they heave it over, carry it inboard, let the fish run out at its bottom, throw the empty bag on the net and go back to tiller or ropes.
#      Where the neck is when: data/tar_net.json "bag" (seconds after the after or fore half is in: the net's clock "end"), the same keys as net/tarsim.py has.
import json,shop
BAG=json.load(open(shop.REPO+'godot/data/tar_net.json'))['bag']
def neck(e):
    """the middle of the bag's neck at e seconds after the net's `end`, in this folder's axes"""
    K=BAG['neck'];c=[curve([(k[0],k[i]) for k in K]) for i in(1,2,3)];e=min(max(e,K[0][0]),K[-1][0]);return np.array([float(c[0](e)),-float(c[2](e)),float(c[1](e))])
# (e, foot, middle of the two feet, which way): how they step while they have the bag; then their steps back, as in STEPS
HEAVE=dict(tiller=[(2.35,'r',.70,2.22,48),(2.95,'l',.62,2.40,16),(3.50,'r',.60,2.46,-10)],rope=[(2.35,'l',1.00,1.34,138),(2.95,'r',.90,1.50,180),(3.50,'l',.84,1.62,212)])
BACK=dict(tiller=[('l',.72,2.60,95),('r',.50,2.84,170),('l',.22,3.10,208),('r',-.08,3.40,204),('l',-.33,3.72,168),('r',-.40,4.02,112)],rope=[('r',.98,1.42,128),('l',.94,1.12,60),('r',.84,.80,22),('l',.72,.48,2),('r',.60,.20,-4)])
def _heave(s,nx,zc,dk):
    after=s.b=='tiller';s.e0=1.125 if after else 0.;sd=1 if after else -1;s.sd=sd;R0=s.AT['net'];B=s.AT[s.b];s.AT['haul']=dict(R0,hip=np.array([nx-.68,zc+.02,.80+dk]),yaw=86.,lean=38.,side=0.,tilt=18.,sside=-4.,tw=-17.,look=np.array([nx+.7,zc+.05,-.2+dk]))
    A=s.AT['haul'];s.c=lambda e:e-s.e0;G=BAG['lets_go'];tw=s.c(G-.12);s.tw=tw;s.dn=1.25 if after else .45;s.up=tw
    st=dict(l=[],r=[]);s.when=[]
    for e,q,x,y,w in HEAVE[s.b]: sg=1 if q=='l' else -1;p=np.array([x,y])+l_(w)*sg*.12;st[q].append((s.c(e),s.c(e)+SWING,(p[0],p[1]),w+sg*8,.05))
    F=[(q,)+s.fall(q,(x,y),w) for q,x,y,w in BACK[s.b]];q=F[-1][0];q2='r' if q=='l' else 'l';F+=[(q2,)+B[q2],(q,)+B[q]];t=tw
    for i,(q,x,y,w) in enumerate(F): st[q].append((t,t+SWING,(x,y),w,.05 if i<len(F)-1 else .035));s.when.append((t,q));t+=STEP
    s.st=st;s.t1=t-STEP+SWING;s.END=round((s.t1+s.dn)*FPS)/FPS;s.NF=int(round(s.END*FPS))+1
    heel={q:curve(sorted([(0.,16. if q=='r' else 0.),(.34,0.)]+[k for a,*_ in st[q] for k in((max(.36,a-.24),0.),(a,16. if a<tw else 20.),(a+.22,0.))])) for q in 'lr'}
    s.ft={q:Foot(0.,A[q][:2],A[q][2],st[q],heel[q],lambda t:0.) for q in 'lr'}
    # ---- the body: keys while he has the bag, then Way's own walk
    N=lambda e,z=0.:neck(e)+np.array([0,sd*BAG['apart'],z]);K={k:[] for k in A if k not in 'lr'}
    def put(e,**kw):
        for k,v in kw.items(): K[k].append((s.c(e),v))
    put(s.e0,**{k:A[k] for k in K});h=lambda x,y,z:np.array([x,y,z+dk])
    if after:
        put(1.78,hip=h(.80,1.99,.790),yaw=74.,lean=36.,side=0.,tilt=17.,sside=-6.,tw=-12.,look=N(1.8)+[.1,-.2,-.3]);put(2.30,hip=h(.74,2.02,.810),yaw=66.,lean=25.,tilt=12.,sside=-3.,tw=-10.,look=N(2.3)+[.1,-.2,-.3])
        put(2.80,hip=h(.64,2.12,.850),yaw=50.,lean=10.,side=0.,tilt=6.,sside=0.,tw=-9.,look=N(2.8)+[0,-.2,-.3]);put(3.35,hip=h(.62,2.36,.850),yaw=16.,lean=4.,tilt=5.,tw=-10.,look=N(3.4)+[-.1,-.2,-.4])
        put(4.0,hip=h(.60,2.48,.850),yaw=-14.,lean=10.,side=0.,tilt=11.,sside=0.,tw=-10.,look=N(4.)+[-.2,-.1,-.6]);put(4.45,hip=h(.60,2.48,.862),yaw=-14.,lean=7.,tilt=8.,tw=-9.,look=np.array([-.2,2.05,.5]));put(4.95,hip=h(.60,2.47,.855),yaw=-12.,lean=9.,tilt=10.,tw=-9.,look=np.array([-.2,2.05,.5]))
        put(5.55,hip=h(.64,2.36,.845),yaw=12.,lean=15.,tilt=12.,tw=-3.,look=np.array([.6,1.7,.6]));put(G+.3,hip=h(.66,2.42,.870),yaw=34.,lean=4.,side=0.,tilt=5.,sside=0.,tw=4.,look=np.array([.7,1.6,.6]))
    else:
        put(.55,hip=h(.79,1.14,.785),yaw=106.,lean=36.,side=0.,tilt=17.,sside=3.,tw=8.,look=N(.6)+[.1,.2,-.3]);put(1.75,hip=h(.79,1.14,.785),yaw=107.,lean=36.,side=0.,tilt=17.,sside=4.,tw=9.,look=N(1.8)+[.1,.2,-.3]);put(2.30,hip=h(.76,1.15,.805),yaw=114.,lean=26.,tilt=12.,sside=3.,tw=10.,look=N(2.3)+[.1,.2,-.3])
        put(2.80,hip=h(.80,1.25,.850),yaw=138.,lean=10.,side=0.,tilt=6.,sside=0.,tw=9.,look=N(2.8)+[0,.2,-.3]);put(3.35,hip=h(.84,1.46,.850),yaw=182.,lean=7.,tilt=7.,tw=12.,look=N(3.4)+[-.1,.2,-.4])
        put(4.0,hip=h(.75,1.65,.845),yaw=214.,lean=14.,side=0.,tilt=13.,sside=0.,tw=12.,look=N(4.)+[-.2,.1,-.6]);put(4.45,hip=h(.75,1.65,.857),yaw=214.,lean=11.,tilt=10.,tw=11.,look=np.array([-.2,2.05,.5]));put(4.95,hip=h(.75,1.64,.850),yaw=212.,lean=13.,tilt=12.,tw=11.,look=np.array([-.2,2.05,.5]))
        put(5.55,hip=h(.82,1.60,.845),yaw=192.,lean=12.,tilt=12.,tw=6.,look=np.array([.6,1.8,.6]));put(G+.3,hip=h(.90,1.50,.870),yaw=168.,lean=4.,side=0.,tilt=5.,sside=0.,tw=-4.,look=np.array([.7,1.8,.6]))
    end=s.END
    for k in K: K[k].append((end,K[k][-1][1]))
    M={k:curve(v) for k,v in K.items()}
    s.a='net';keep=s.AT['net'];s.AT['net']=A;s.body_();s.AT['net']=keep;s.a='haul';W=s.K;w=lambda t:float(sm(t,tw-.10,tw+.55))
    s.K={k:(lambda t,k=k:np.asarray(M[k](t),float)*(1-w(t))+np.asarray(W[k](t),float)*w(t)) for k in M}
    # ---- the hands: out of the last pull, on the neck (one fist over the other), off it, and swinging as he walks
    H0,B1=s.keys('haul'),s.keys(s.b);s.h={};side=lambda q,y:('c',((.275 if q=='l' else -.275),-.07+y,-.53+abs(y)*.18),((-.1 if q=='l' else .1),-1,.1),.62);near='r' if after else 'l'
    g0=1.45 if after else .42;g1=1.75 if after else .70
    for q in 'lr':
        top=q!=near;t0=s.c(g1 if top else g0);t1=s.c(G-(.10 if top else .0));hold=lambda t,b=0.:N(t+s.e0)+np.array([-.045-b,0,.055 if top else -.045]);ax=lambda t:unit(np.array([.25,-sd*.1,-1.]))
        K_=[(0.,'w')+H0[q]]
        if H0[q][2]<.1: K_+=[(.13,'w',H0[q][0]+np.array([-.02,0,.01]),H0[q][1],0.),(.24,'w',H0[q][0]+np.array([-.05,0,.05]),H0[q][1],.7)]
        K_.append((t0-.14,'w',hold(t0,.09)+np.array([0,0,.05]),ax(t0),.75))
        K_+=[(float(t),'w',hold(t),ax(t),0.) for t in np.linspace(t0,t1,max(2,int(round((t1-t0)*FPS/1.5)))+1)]
        K_.append((t1+.13,'w',hold(t1,.07)+np.array([0,sd*.05,.05]),ax(t1),.75));o='r' if q=='l' else 'l'
        for t,f in s.when[:-1]:
            if t+SWING*.75>t1+.34: K_.append((t+SWING*.75,)+side(q,-.15 if f==o else .11))
        if B1[q][2]<.1: K_+=[(s.END-.30,'w',B1[q][0]+np.array([0,.0,.05]),B1[q][1],.7),(s.END-.10,'w',B1[q][0],B1[q][1],0.)]
        K_.append((s.END,'w')+B1[q]);s.h[q]=Hand(K_);s.h[q].solve(s.chest)
Way.heave=_heave
