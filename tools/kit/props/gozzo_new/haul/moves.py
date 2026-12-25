"""P2 (26 Dec 2026): how the man and the child climb out, pull their gozzo up the beach, take the fish out; and push it down in the morning and climb in.
One clock for each of the two films: HOME (0 = the bow touches) and MORN (0 = they come to the boat). Space: metres, z up, the boat's bow at -Y (inland),
0 = the boat's middle at that moment, 0 high = the sea. The ground is a slope of ALPHA degrees; the boat lies level while they climb and on the slope while it is pulled.
Every figure is an Act: plain curves in time for the body, steps for the feet, holds for the hands."""
import json,os
from fig import *
import gozzo as gz
D=json.load(open(os.environ.get('HAUL','/home/user/wt/haul/')+'godot/data/beach_haul.json'));FPS=24
L=D['heave']['metres'];T1=D['heave']['beach'];PULL=D['heave']['pull'];OVER=D['times']['over'];ENDS=D['times']['end'];HOLD=D['times']['hold'];LEADS=dict(man=3.0,boy=3.4)
ALPHA=R(10.);TA=np.tan(ALPHA);CA,SA=np.cos(ALPHA),np.sin(ALPHA);KEEL=D['boat']['keel'];FL=gz.FLOOR;K=.76
def ground(y): return -.30-(y+2)*TA
def gone(u):
    v=np.clip((u-PULL[0])/(PULL[1]-PULL[0]),0,1);return 1-(1-v*v*(3-2*v))**1.6
def heaved(t,n=2):
    """metres the boat has gone, t seconds after the first heave began"""
    return sum(gone(t/T1-i) for i in range(n))*L
def level(p): return np.array(p,float)
def lying(p,s=0.):
    """a point of the boat when it lies on the slope and has gone s metres inland"""
    x,y,z=p;z=z+KEEL;return np.array([x,CA*y+SA*z-s*CA,-SA*y+CA*z+ground(0)+s*SA])
RING=(0,-3.40,.56)
class Step3:
    """a foot: stands at (x,y,z), turned by yaw; moves only in its steps (from, to, (x,y,z), yaw, how high it is lifted over both)"""
    def __init__(s,at,yaw,steps,sl0=0.): s.a=(np.array(at,float),yaw,sl0);s.st=sorted(steps,key=lambda q:q[0])
    def __call__(s,t):
        p,y,sl=s.a[0].copy(),s.a[1],s.a[2];air=0.;pit=0.
        for a,b,q,yy,h,sq in s.st:
            if t<=a: break
            v=np.clip((t-a)/(b-a),0,1);u=v*v*(3-2*v) if h<.1 else ramp(t,a,b);q=np.array(q,float);n=p+(q-p)*u
            if v<1: hi=max(p[2],q[2])+h;air=1.;w=np.sin(np.pi*v)**.8;n[2]=max(p[2]+(q[2]-p[2])*u,0*w-9)+w*(hi-(p[2]+(q[2]-p[2])*.5));pit=16*np.sin(2*np.pi*v)
            p=n;y=y+(yy-y)*u;sl=sl+(sq-sl)*u
        return p,y,sl,pit,air
class Man(Fig):
    def __init__(s,kind='man'): Poser.__init__(s,kind);s.miss={};s.aim={};s.k=K if kind=='boy' else 1.
    def limb(s,a,b,c,target,pole,rest): s.aim[a]=np.asarray(target,float);return super().limb(a,b,c,target,pole,rest)
    def foot3(s,sd,st,heel=0.,knee=0.):
        """like Fig.foot, but the ground may lean (slope: degrees it rises towards -Y) and lies anywhere"""
        J=s.J;p,yaw,sl,pit,air=st;ba=J['ball_'+sd];an=J['foot_'+sd];hl=np.array([ba[0],.055,0.]);b0=np.array([ba[0],ba[1],0.]);M=axr([1,0,0],R(-sl))@rz(yaw)
        heel=max(0.,heel*(1-air)+max(0,pit));toe=max(0.,-heel*0+max(0,-pit)*.7);F=axr([1,0,0],R(heel-toe));piv=b0 if heel>=toe else hl
        ank=np.array(p)/s.k+M@(np.array([0,-.06,0])+piv-b0+F@(an-piv));sg=1 if sd=='l' else -1;fw=rz(yaw)@np.array([sg*(.10+knee),-1,0.]);s.limb('thigh_'+sd,'calf_'+sd,'foot_'+sd,ank,fw+np.array([0,0,.35]),(0,-1,0))
        s.Q['foot_'+sd]=M@F;s.Q['ball_'+sd]=M@axr([1,0,0],R(-toe));return ank
class Act:
    """body: {channel: [(t, value)]} (hip in metres of the world); feet: {'l': Step3, ..}; hands: {'l': [(t, 'w' world point or function of t / 'c' own chest, along, open)]}; heel: {'l': [(t, degrees)]}"""
    CH=('hip','yaw','lean','side','tilt','sside','tw','look')
    def __init__(s,kind,body,feet,hands,heel=None,knee=None):
        s.f=Man(kind);s.k=s.f.k;s.K={c:curve(body.get(c) or [(0,0.)]) for c in s.CH};s.feet=feet;s.hd={};s.heel={q:curve((heel or {}).get(q) or [(0,0.)]) for q in 'lr'};s.kn={q:curve((knee or {}).get(q) or [(0,0.)]) for q in 'lr'}
        for q in 'lr': s.hd[q]=sorted(hands[q],key=lambda k:k[0])
    more=staticmethod(lambda t:np.zeros(3))
    def settle(s,rounds=3):
        """where a leg or an arm is too short for what it has to do, his hips go there: worked out for every moment, then made smooth"""
        from scipy.ndimage import gaussian_filter1d as gf
        tt=np.arange(s.t0,s.t1+1e-6,1/FPS);M=np.zeros((len(tt),3))
        for r in range(rounds):
            s.more=curve(list(zip(tt,M)));N=np.zeros_like(M)
            for i,t in enumerate(tt):
                _,o=s.pose(t);d=np.zeros(3);P=s.f.pos()
                for q in 'lr':
                    m=o['miss'].get('thigh_'+q,0.)
                    if m>.002: d+=unit(s.f.aim['thigh_'+q]-P['thigh_'+q])*m*(.6 if o['foot'][q][4] else 1.05)*[.6,.8,1.]
                    m=o['miss'].get('upperarm_'+q,0.)
                    if m>.004: d+=unit(s.f.aim['upperarm_'+q]-P['upperarm_'+q])*m*.6
                N[i]=d
            M=M+gf(N,1.3,axis=0,mode='nearest')*(1.15 if r<rounds-1 else 1.)
        s.more=curve(list(zip(tt,M)));return s
    def torso(s,t):
        K=s.K;s.f.body((np.array(K['hip'](t))+s.more(t))/s.k,*(float(K[c](t)) for c in('yaw','lean','side','tilt','sside','tw')),np.array(K['look'](t))/s.k)
    def hold(s,q,t):
        """where a hand is: every key gives a place for every moment (a fixed one, one that goes with the boat, or one on his chest); between two keys the places are mixed"""
        H=s.hd[q];C,O=s.f.C,s.f.O;i=int(np.clip(np.searchsorted([h[0] for h in H],t,side='right')-1,0,len(H)-1));j=min(i+1,len(H)-1)
        def at(h):
            p=h[2](t) if callable(h[2]) else np.array(h[2],float);a=h[3](t) if callable(h[3]) else np.array(h[3],float);return (p/s.k,unit(a),h[4]) if h[1]=='w' else (O+C@p,C@unit(a),h[4])
        A,B=at(H[i]),at(H[j]);u=0. if i==j else float(np.clip((t-H[i][0])/(H[j][0]-H[i][0]),0,1));u=u*u*(3-2*u);p=A[0]*(1-u)+B[0]*u
        if i!=j and H[i][1]=='w' and H[j][1]=='w' and np.linalg.norm(A[0]-B[0])>.12: p=p+[0,0,.10*np.sin(np.pi*u)]
        return p,unit(A[1]*(1-u)+B[1]*u+1e-9),A[2]*(1-u)+B[2]*u
    def pose(s,t):
        s.torso(t);f=s.f;o={'hold':{},'foot':{}}
        for q in 'lr': o['foot'][q]=s.feet[q](t);f.foot3(q,o['foot'][q],float(s.heel[q](t)),float(s.kn[q](t)))
        for q in 'lr': p,a,op=s.hold(q,t);f.hand(q,p,a,op);o['hold'][q]=(f.held*s.k,f.axis.copy(),op)
        o['miss']={k:v*s.k for k,v in f.miss.items()};return f.snap(),o
class Body(dict):
    def put(s,t,**kw):
        for k,v in kw.items(): s.setdefault(k,[]).append((t,v))
        return s
def gp(x,y,up=0.): return (x,y,ground(y)+up)                    # a place on the ground
SL=np.degrees(ALPHA)
RAILX=.875;QY=-1.9                                             # the bow quarter: where they take hold of the rail
def rail(y,side,s=None,up=.03):
    x=side*np.interp(abs(y),[0,1,1.5,1.9,2.2,2.6,3.],[1.06,1.01,.95,.875,.80,.64,.40]);z=np.interp(abs(y),[0,1,1.5,1.9,2.2,2.6,3.],[.50,.51,.535,.57,.605,.71,.88])+up
    return level((x,y,z)) if s is None else lying((x,y,z),s)
IN=(0,-1,0)                                                    # inland
# ---- pushing at the rail, beside the hull: both ways, both of them -----------------------------------------------------------
def push(B,feet,hands,heel,k,side,way,t0,n,s0,out=.36,at=QY):
    """n heaves of pushing from t0 on: his hands stay on the rail at the bow quarter (or at the stern quarter: at = -QY), he goes with the boat in two steps a heave. way: -1 inland, +1 to the sea; s0 = how far the boat has gone at t0; out = how far from the hull he stands"""
    S=lambda t:s0+way*-heaved(t-t0,n)                                                                # (metres inland)
    y0=lying((0,at,0),s0)[1]-.02;yaw=0 if way<0 else 180;x=side*(RAILX+out*k**.5);sg=1 if way<0 else -1;w=.105*k
    # his hands: the near one a little behind, the far one ahead
    for q in 'lr':
        lead=.13 if (q=='l')==(side*sg<0) else -.17
        hands[q]+=[(t0-.02,'w',lambda t,l=lead*way*k:rail(at+l,side,S(t)),(side*-.35,way*-.6 if q=='l' else way*-.6,.12) if False else (side*(-1 if q=='l' else 1)*(1 if side*sg<0 else -1)*-.0+(-1 if q=='l' else 1)*sg,0.,.15),.0),(t0+n*T1,'w',lambda t,l=lead*way*k:rail(at+l,side,S(t)),((-1 if q=='l' else 1)*sg,0.,.15),.0)]
    for i in range(n):
        b=t0+i*T1;y=y0+way*i*L*CA;G=lambda dy,h:(x,y+way*dy*k**.6,ground(y+way*dy*k**.6)+h*k)          # dy: ahead of his hands' middle (minus: behind)
        for tt,dy,h,le,ti,lk in((0.,-.50,.80,22,14,(1.6,.75)),(.20,-.60,.745,30,13,(1.2,.55)),(.50,-.62+.30,.76,40,12,(1.4,.5)),(.80,-.60+.72,.775,37,12,(1.9,.6)),(1.10,-.50+.86,.80,27,13,(2.4,.9))):
            B.put(b+tt,hip=G(dy,h),yaw=yaw-side*sg*-9,lean=le,tilt=ti,side=0.,sside=0.,tw=side*sg*6.,look=(x*.8,y+way*(lk[0]+.5),ground(y)+lk[1]*k))
        # the hind foot comes past the other; the hull's side is where the outer foot stands behind first
        A,C=('l','r');sx={'l':sg*w,'r':-sg*w}
        F=lambda q,dy:(x+sx[q],y+way*dy,ground(y+way*dy))
        r=k**.6;feet['r'].append((b+.36,b+.70,F('r',(-.95)*r+L*CA),yaw,.07,SL));feet['l'].append((b+.74,b+1.08,F('l',(-.40)*r+L*CA),yaw,.07,SL))
        for q,ks in(('r',((0,8),(.2,12),(.34,34),(.36,0),(1.0,0),(1.2,6))),('l',((0,0),(.45,4),(.72,34),(.74,0),(1.1,0)))): heel[q]+=[(b+a,v) for a,v in ks]
    b=t0+n*T1;y=y0+way*n*L*CA;B.put(b,hip=(x,y-way*.50*k**.6,ground(y-way*.50*k**.6)+.80*k),yaw=yaw-side*sg*-9,lean=22,tilt=14,side=0.,sside=0.,tw=side*sg*6.,look=(x*.8,y+way*2.1,ground(y)+.75*k))
    return dict(x=x,y=y,feet={q:(x+(sg*w if q=='l' else -sg*w),y+way*(-.95 if q=='r' else -.40)*k**.6) for q in 'lr'},start={q:(x+(sg*w if q=='l' else -sg*w),y0+way*(-.95 if q=='r' else -.40)*k**.6) for q in 'lr'},yaw=yaw)
# ---- climbing out over the side: from sitting on a seat to standing in the shallow water at the bow quarter ---------------------
def climb(kind):
    """returns body, feet steps, hands and heels up to the moment he stands beside the bow quarter, and that moment"""
    k=K if kind=='boy' else 1.;B=Body();s=-1 if kind=='boy' else 1;q1,q2=('l','r') if s>0 else('r','l')       # q1: the leg on the side he goes out over
    st={'l':[],'r':[]};hd={'l':[],'r':[]};he={'l':[],'r':[]};SEAT=gz.seat_z(1);t=-LEADS[kind]
    if kind=='man':
        # he sits with his face to the stern: swings his legs round over the seat, to the bow
        for a,ya,hy,le,ti,lk in((0,180,.056,2,10,(0,3.2,.5)),(.15,176,.05,-4,8,(.6,3.,.4)),(.45,100,.02,-9,6,(2.5,-.4,.4)),(.80,12,-.03,2,10,(.2,-3.,.3)),(1.0,0,-.06,22,20,(.1,-3.,.0))): B.put(t+a,hip=(0,hy,SEAT+.095),yaw=ya,lean=le,tilt=ti,side=0.,sside=0.,tw=0.,look=lk)
        F0={'l':(-.155,.60,FL),'r':(.155,.60,FL)};Y0=180
        st['l']+=[(t+.10,t+.62,(.13,-.34,FL),0,.16,0)];st['r']+=[(t+.34,t+.86,(-.13,-.30,FL),0,.14,0)]
        for q,sg in(('l',1),('r',-1)): hd[q]+=[(t-.01,'c',(sg*.16,-.38,-.22),(sg*-1,0,0),.5),(t+.25,'w',(sg*-.30,.12,SEAT+.03),(0,-1,0),.9),(t+.45,'c',(sg*.26,-.12,-.42),(0,-1,0),.8),(t+.9,'c',(sg*.20,-.30,-.40),(0,-1,.2),.7)]
        up=t+1.0;y=-.34;c=0.
    else:
        F0={'l':(-.36+.09,1.16,FL),'r':(-.36-.09,1.20,FL)};Y0=0
        for a,le,ti in((0,6,14),(.25,30,22)): B.put(t+a,hip=(-.36,1.62,gz.seat_z(2)+.075),yaw=-6,lean=le,tilt=ti,side=0.,sside=0.,tw=0.,look=(-.3,-2.,.3))
        for q,sg in(('l',1),('r',-1)): hd[q]+=[(t-.01,'c',(sg*.12,-.30,-.42),(0,-1,0),.7)]
        up=t+.3;c=-.36
        # up, and over the man's seat to the middle of the front part
        st['l']+=[(t+.95,t+1.35,(-.10,.42,FL),0,.05,0),(t+1.62,t+2.12,(-.06,-.36,FL),0,.50+.04,0)];st['r']+=[(t+.62,t+.98,(-.28,.78,FL),0,.05,0),(t+1.30,t+1.66,(-.26,.38,FL),0,.05,0),(t+2.06,t+2.55,(-.24,-.52,FL),0,.50+.04,0)]
        for a,x,y,h,le,ti,lk in((.62,-.34,1.18,.80,18,12,(-.3,-2.,0)),(1.0,-.24,.82,.88,6,8,(-.2,-2,0)),(1.55,-.17,.36,.88,8,10,(-.2,-1.5,-.1)),(1.95,-.17,.02,.90,8,10,(-.2,-2.,0)),(2.45,-.18,-.38,.88,6,8,(-.3,-3.,0))): B.put(t+a,hip=(x,y,FL+h*k),yaw=0,lean=le,tilt=ti,side=0.,sside=0.,tw=0.,look=lk)
        for q,sg in(('l',1),('r',-1)): hd[q]+=[(t+.5,'c',(sg*.20,-.22,-.42),(0,-1,.2),.6),(t+2.3,'c',(sg*.30,-.16,-.40),(0,-1,.3),.6)]
        up=t+2.4;y=-.52
    # over the front seat, one leg after the other, his hand going for the rail
    e=up+(.55 if kind=='man' else .15);j=.92 if kind=='man' else .85
    if kind=='man': B.put(up+.42,hip=(.03,-.32,FL+.88),yaw=0,lean=12,tilt=12,side=0.,sside=0.,tw=0.,look=(.3,-3.,.1))
    f1=(s*.30,-1.72,FL);f2=(s*.12,-1.92,FL)
    if kind=='man': st[q2]+=[(up+.35,up+.62,(s*-.10,-.78,FL),0,.04,0)]
    else: st[q1]+=[(up+.05,up+.33,(s*.22,-.98,FL),0,.04,0)];st[q2]+=[(up+.36,up+.64,(s*.06,-1.06,FL),0,.04,0)]
    e=up+(.62 if kind=='man' else .66);yy=-.78 if kind=='man' else -1.02
    st[q1]+=[(e,e+.44,f1,0,.47-FL*0,0)];st[q2]+=[(e+.40,e+.84,f2,0,.47,0)]
    B.put(e+.05,hip=(s*.10,yy-.02,FL+.90*k),yaw=0,lean=6,tilt=10,side=0.,sside=0.,tw=0.,look=(s*.6,-3.,.1));B.put(e+.45,hip=(s*.20,yy-.50 if kind=='man' else yy-.36,FL+.90*k),yaw=s*4.,lean=8,tilt=12,side=0.,sside=0.,tw=0.,look=(s*.9,-2.6,.2))
    B.put(e+.84,hip=(s*.30,-1.72,FL+.86*k),yaw=s*6.,lean=14,tilt=14,side=s*2.,sside=0.,tw=0.,look=(s*1.1,-2.4,0.))
    r1=lambda y:tuple(rail(y,s))
    hd[q1]+=[(e+.30,'c',(s*.32,-.25,-.36),(0,-1,.2),.6),(e+.80,'w',r1(-2.22),(s*-.4,-1,0),.0)];hd[q2]+=[(e+.45,'c',(s*-.28,-.22,-.40),(0,-1,.2),.6)]
    # the outer leg over the rail, sits astride for a moment, the other one after it, down
    a=e+.90;wx=s*(RAILX+.36*k**.5);o1=gp(wx+s*.06,-1.86);o2=gp(wx-s*.12,-1.98)
    st[q1]+=[(a,a+.50,o1,s*8,.62-FL*0-(FL)*0,SL)];st[q2]+=[(a+.62,a+1.14,o2,s*4,.24,SL)]
    B.put(a+.22,hip=(s*.44,-1.68,.57+.24*k),yaw=s*4.,lean=4,tilt=10,side=s*-9.,sside=s*6.,tw=0.,look=(s*1.2,-2.4,-.1))
    B.put(a+.48,hip=(s*.80,-1.66,.57+.155*k),yaw=s*4.,lean=10,tilt=14,side=s*-2.,sside=s*2.,tw=0.,look=(s*1.4,-2.2,-.3))
    B.put(a+.85,hip=(s*(RAILX+.21),-1.70,.57+.165*k if kind=='man' else .57+.12*k),yaw=s*10.,lean=10,tilt=12,side=s*7.,sside=s*-3.,tw=0.,look=(s*1.3,-2.6,-.2))
    B.put(a+1.16,hip=(wx,-1.80,ground(-1.85)+.80*k),yaw=s*6.,lean=14,tilt=14,side=0.,sside=0.,tw=0.,look=(s*1.0,-3.4,.2))
    hd[q2]+=[(a+.18,'w',r1(-1.98),(s*-.4,-1,0),.0),(a+.62,'w',r1(-1.98),(s*-.4,-1,0),.0),(a+1.1,'w',tuple(rail(-1.72,s)),(s*-.4,-1,0),.0)];hd[q1]+=[(a+.72,'w',r1(-2.22),(s*-.4,-1,0),.0)]
    return B,st,hd,he,a+1.16,F0,Y0,s,(q1,q2),dict(o1=o1,o2=o2,wx=wx,k=k)
# ---- the man on the rope ---------------------------------------------------------------------------------------------------------
ROPE=1.12
def ring(t,t0,n): return lying(RING,heaved(t-t0,n))
def rope_hand(t,t0,n,h,back=0.):
    """a place on the rope, ROPE + back metres from the ring, his fists h over the ground there"""
    r=ring(t,t0,n);y=r[1]-.98*(ROPE+back);g=ground(y)+h-r[2]
    d=np.array([0,-1,np.clip(g/(ROPE+back),-.6,.6)]);return r+unit(d)*(ROPE+back)
HH=curve([(0,.98),(.2,.90),(.5,.93),(.8,1.02),(1.1,1.03),(1.45,.98)])
def tow(B,st,hd,he,t0,n):
    """he leans back on the rope with straight arms, goes back over his feet as the boat comes, catches himself with two steps uphill and looks up"""
    m0=rope_hand(t0,t0,n,.98)[1]-.60
    hh=lambda t:float(HH(np.clip((t-t0)%T1 if t<t0+n*T1 else 0,0,T1)))
    for q,b in(('l',0.),('r',.20)): hd[q]+=[(t0-.02,'w',lambda t,b=b:rope_hand(t,t0,n,hh(t),b),lambda t:ring(t,t0,n)-rope_hand(t,t0,n,hh(t)),0.),(t0+n*T1,'w',lambda t,b=b:rope_hand(t,t0,n,hh(t),b),lambda t:ring(t,t0,n)-rope_hand(t,t0,n,hh(t)),0.)]
    def put(t,m,hy,hz,le,ti,lk,look): B.put(t,hip=(.02,m+hy,ground(m+hy)+hz),yaw=180+lk,lean=le,tilt=ti,side=0.,sside=0.,tw=-lk*.6,look=(0,m+look[0],ground(m)+look[1]))
    F=lambda m,q,d:(.13 if q=='r' else -.13,m+d,ground(m+d))
    for i in range(n+1):
        b=t0+i*T1;m=m0-i*L*CA;put(b,m,-.12,.80,30,17,8,(2.4,.9))
        if i==n: break
        for a in((.20,-.22,.735,24,15,8,(2.0,.6)),(.46,-.40,.665,-2,5,8,(2.0,.8)),(.72,-.56,.655,-17,0,7,(2.0,1.0)),(.98,-.74,.70,-13,2,5,(2.4,1.2)),(1.22,-.90,.77,8,9,6,(3.6,1.35))): put(b+a[0],m,*a[1:])
        st['l']+=[(b+.70,b+1.02,F(m,'l',-.24-.45),186,.09,-SL*0+SL)];st['r']+=[(b+1.04,b+1.36,F(m,'r',-.24-L*CA),174,.07,SL)]
    return m0,{'l':F(m0,'l',.21),'r':F(m0,'r',-.24)},m0-n*L*CA
def F_end(m,q): return (.13 if q=='r' else -.13,m+(.21 if q=='l' else -.24),ground(m+(.21 if q=='l' else -.24)))
def walk(st,B,t0,t1,pts,yaws,k,first,look=None,hz=.87,ends=None,wide=.095,stride=.60):
    """walks along the places pts [(x,y)] from t0 to t1; yaws: [(share of the way, which way he faces)]; first: the foot that begins; ends: where the feet stand at last"""
    P=np.array(pts,float);c=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))];W=PC(c/c[-1],P);yw=curve(yaws);n=max(2,int(np.ceil(c[-1]/(stride*k**.6))));d=(t1-t0)/(n+.75);q=first;fast=min(1.,c[-1]/(t1-t0)/2.)
    for i in range(1,n+2):
        u=min(1.,i/n);p=W(u);y=float(yw(u));fw=rz(y)@np.array([(1 if q=='l' else -1)*wide*k,0,0]);at=p+fw[:2]
        if ends and i>=n: at=np.array(ends[q][:2])
        a=t0+(i-1)*d;st[q].append((a,min(t1,a+d*1.2),(at[0],at[1],ground(at[1])),y,.06*k,SL))
        if i<=n:
            for e,z in((-.5,.0),(0.,-.025)):
                v=max(0.,(i-.5+e)/n);h=W(v);yy=float(yw(v));f=rz(yy)@np.array([0,-3,0]);B.put(t0+(i+e)*d,hip=(h[0],h[1],ground(h[1])+(hz+z)*k),yaw=yy,lean=5+6*fast,tilt=7,side=0.,sside=0.,tw=(6 if q=='l' else -6)*(1 if e<0 else 0),look=look or (h[0]+f[0],h[1]+f[1],ground(h[1])+.95*k))
        q='r' if q=='l' else 'l'
    return n
def home(kind,side=1):
    """the whole homecoming; side: over which side they walk off with the fish"""
    B,st,hd,he,t,F0,Y0,s,(q1,q2),W=climb(kind);k=W['k'];S0=OVER;E=OVER+2*T1
    if kind=='man':
        # round the bow to the ring, takes the rope, backs up the beach with it
        m0=rope_hand(S0,S0,2,.98)[1]-.60;f0={'l':F_end(m0,'l'),'r':F_end(m0,'r')};a=t+.02
        walk(st,B,a,S0-.06,[(W['wx'],-1.85),(W['wx']-.12,-2.6),(.68,-3.35),(.42,-4.1),(.14,-4.6),(.02,m0)],[(0,6),(.35,14),(.55,55),(.75,130),(.92,176),(1,180)],1.,q2,look=(0,-3.4,.55),ends=f0)
        for q in 'lr':
            z=.0 if q=='l' else .2
            hd[q]+=[(a+.15,'c',((1 if q=='l' else -1)*.24,-.18,-.45),(0,-1,.2),.6),(S0-.62,'w',lambda t,z=z:lying(RING,0)+np.array([0,-.12-z,-.06]),(0,1,.0),.1),(S0-.50,'w',lambda t,z=z:lying(RING,0)+np.array([0,-.14-z,-.06]),(0,1,.0),0.)]
        tow(B,st,hd,he,S0,2);m=m0-2*L*CA;f0=None
        # lets go, to the middle of the boat on that side, lifts the fish out
        yb=lying((0,-.35,0),2*L)[1];x=side*(1.06+.34)
        walk(st,B,E+.08,E+ENDS-.80,[(0,m),(side*.50,m+.45),(side*1.02,m+1.35),(side*1.36,m+2.4),(x,yb-.5),(x,yb)],[(0,180),(.15,180-side*35),(.35,180-side*25),(.6,180),(.8,180+side*15),(1,180+side*85)],1.,'l' if side<0 else 'r',look=(0,yb+.3,ground(yb)+.5))
        hh=E+ENDS;gy=ground(yb);yw=180+side*90
        B.put(hh-.62,hip=(x,yb,gy+.84),yaw=yw,lean=16,tilt=16,side=0.,sside=0.,tw=0.,look=(0,yb,gy+.4));B.put(hh-.32,hip=(x+side*.06,yb,gy+.80),yaw=yw,lean=36,tilt=26,side=0.,sside=0.,tw=0.,look=(0,yb,gy+.4));B.put(hh,hip=(x+side*.02,yb,gy+.90),yaw=yw,lean=4,tilt=7,side=0.,sside=0.,tw=0.,look=(side*-1,yb+.4,gy+1.))
        for q,sg in(('l',1),('r',-1)): hd[q]+=[(E+.12,'w',lambda t,z=(.0 if q=='l' else .2):rope_hand(9,S0,2,.98,z),(0,1,0),.3),(E+.45,'c',(sg*.26,-.20,-.42),(0,-1,.2),.6),(hh-.75,'c',(sg*.22,-.34,-.30),(0,-1,0),.5),(hh-.33,'w',(x-side*.78,yb+sg*side*.20,gy+.66),(0,sg*side*-1.,.0),.2),(hh,'c',(sg*.20,-.34,-.24),(sg*-.4,-1,0),.2)]
    else:
        P=push(B,st,hd,he,k,s,-1,S0,2,0.);P0=P['start']
        st[q2]+=[(t+.10,t+.42,(P0[q2][0],P0[q2][1],ground(P0[q2][1])),0,.05,SL)];st[q1]+=[(t+.40,t+.70,(P0[q1][0],P0[q1][1],ground(P0[q1][1])),0,.05,SL)] if t+.72<S0 else []
        hh=E+ENDS;y1=P['y']
        x0=P['x']
        if side<0:
            x=-(1.06+.34);yb=lying((0,.55,0),2*L)[1];walk(st,B,E+.2,hh-.12,[(x0,y1-.35),(x0-.25,y1+.25),(x-.08,y1+1.1),(x,yb)],[(0,0),(.12,-60),(.3,-150),(.6,-180),(1,-200)],k,'l',stride=.5);yw=-200
        else:                                                    # round the bow to the other side
            x=1.06+.36;yb=lying((0,-1.25,0),2*L)[1];walk(st,B,E+.1,hh-.05,[(x0,y1-.35),(-.98,y1-1.1),(-.35,y1-2.05),(.45,y1-2.1),(1.12,y1-1.4),(1.42,y1-.5),(x,yb)],[(0,0),(.2,18),(.38,60),(.55,110),(.72,155),(.9,178),(1,182)],k,'l',stride=.5);yw=182
        gy=ground(yb)
        B.put(hh,hip=(x,yb,gy+.90*k),yaw=yw,lean=5,tilt=8,side=0.,sside=0.,tw=0.,look=(side*.6,yb+.6,gy+.8))
        for q,sg in(('l',1),('r',-1)): hd[q]+=[(E+.5,'c',(sg*.24,-.18,-.44),(0,-1,.2),.6),(hh,'c',(sg*.22,-.16,-.46),(0,-1,.2),.6)]
    return finish(kind,B,st,hd,he,F0,Y0,-LEADS[kind],E+ENDS)
def astern():
    """the child goes from the bow quarter to the stern quarter while the man heaves twice alone: one heave at the bow, back along the hull with his face to the land, one heave at the stern"""
    k=K;s=-1;B=Body();st={'l':[],'r':[]};hd={'l':[],'r':[]};he={'l':[],'r':[]};P=push(B,st,hd,he,k,s,-1,0.,1,0.);b=3*T1;c=T1
    R_=push(B,st,hd,he,k,s,-1,b,1,3*L,at=-QY)
    walk(st,B,c+.05,b-.12,[(P['x'],P['y']+.42),(P['x']-.10,P['y']+1.1),(R_['x']-.08,R_['start']['l'][1]-.5),(R_['x'],R_['start']['r'][1]-.30)],[(0,0),(.5,-14),(1,0)],k,'l',ends=R_['start'],stride=.46,look=(-.5,P['y']-.6,ground(P['y'])+.8))
    for q in 'lr':
        sg=1 if q=='l' else -1;lead=(.13 if q=='r' else -.17)*-1*k;y=(1 if q=='r' else -1);hd[q]+=[(c+.40,'c',(sg*.22,-.20,-.44),(0,-1,.2),.6),(b-.62,'c',(sg*.22,-.22,-.42),(0,-1,.2),.5)]
    f=P['start'];A=finish('boy',B,st,hd,he,{q:(f[q][0],f[q][1],ground(f[q][1])) for q in 'lr'},0.,0.,4*T1,SL);return A
def leaves(kind,side):
    """the child lets go at the stern quarter after the last heave (one heave comes first, for the join) and goes to the boat's side where the fish goes: forward along the hull, or round the stern"""
    k=K;s=-1;B=Body();st={'l':[],'r':[]};hd={'l':[],'r':[]};he={'l':[],'r':[]};P=push(B,st,hd,he,k,s,-1,0.,1,0.,at=-QY);x,y=P['x'],P['y'];E=T1;m=lying((0,0,0),L)[1]
    if side<0: X=-1.42;Y=m+.55;walk(st,B,E+.35,E+ENDS-.7,[(x,y+.32),(x-.12,y-.35),(X,Y)],[(0,0),(.5,-6),(1,30)],k,'l',stride=.5);yw=30
    else: X=1.44;Y=m+.95;walk(st,B,E+.1,E+ENDS-.05,[(x,y+.32),(-1.02,y+1.15),(-.42,y+2.05),(.45,y+2.05),(1.12,y+1.2),(1.44,y+.2),(X,Y)],[(0,0),(.12,-60),(.25,-140),(.45,-255),(.65,-320),(.85,-358),(1,-352)],k,'l',stride=.5);yw=-352
    B.put(E+ENDS,hip=(X,Y,ground(Y)+.90*k),yaw=yw,lean=5,tilt=8,side=0.,sside=0.,tw=0.,look=(side*.5,Y-.8,ground(Y)+1.))
    for q,sg in(('l',1),('r',-1)): hd[q]+=[(E+.45,'c',(sg*.24,-.18,-.44),(0,-1,.2),.6),(E+ENDS,'c',(sg*.22,-.16,-.46),(0,-1,.2),.6)]
    f=P['start'];return finish('boy',B,st,hd,he,{q:(f[q][0],f[q][1],ground(f[q][1])) for q in 'lr'},0.,0.,E+ENDS,SL)
CTB=1.72                                                        # when the child has climbed out, coming home: in the morning he goes in first by as much as he came out last
TURN=.80                                                        # seconds to turn round at the bow quarter, from pushing to climbing in
def morn(kind,side=1):
    """the whole morning: comes from the middle of the boat on that side, takes hold at the bow quarter, pushes it down, climbs in (climbing out, the other way round), sits"""
    k=K if kind=='boy' else 1.;s=-1 if kind=='boy' else 1;B=Body();st={'l':[],'r':[]};hd={'l':[],'r':[]};he={'l':[],'r':[]};S0=HOLD
    P=push(B,st,hd,he,k,s,1,S0,2,0.);pf=P['start'];y0=lying((0,QY,0),0)[1];x=P['x'];x0=side*1.42;ys=(-.35 if kind=='man' else -1.25)
    if s==side: way=[(x0,ys),(x0+side*.05,(ys+y0-.5)/2),(x+side*.12,y0-.75),(x,y0-.5)];yw=[(0,side*90-0.),(.2,side*30),(.6,side*10),(.85,side*-100),(1,side*-180)]                    # (turns by the outside, away from the hull? no: with his face past it)
    else: way=[(x0,ys),(x0+side*.05,y0+.3),(side*1.05,y0-.95),(side*.35,y0-2.1),(-side*.45,y0-2.1),(-side*1.05,y0-1.2),(x,y0-.5)];yw=[(0,side*60),(.15,0),(.35,side*-35),(.52,side*-90),(.72,side*-140),(1,side*-180)]
    sg=-1 if s==side and False else 1;end=yw[-1][1];d=180-end;yw=[(u,v+d) for u,v in yw];Y0=yw[0][1]
    t0=0. if s!=side else S0-1.75;walk(st,B,t0,S0-.10,way,yw,k,'l',ends=pf,stride=.62 if kind=='man' else .5)
    f0=rz(Y0);F0={q:tuple(np.array(way[0])+(f0@np.array([(1 if q=='l' else -1)*.10*k,0,0]))[:2]) for q in 'lr'};F0={q:(v[0],v[1],ground(v[1])) for q,v in F0.items()}
    if s==side: B.put(0.,hip=(way[0][0],way[0][1],ground(way[0][1])+.90*k),yaw=Y0,lean=4,tilt=7,side=0.,sside=0.,tw=0.,look=(-side*.5,ys-2.,ground(ys)+.9))
    for q,sgn in(('l',1),('r',-1)): hd[q]+=[(0.,'c',(sgn*.24,-.16,-.46),(0,-1,.2),.6),(S0-.45,'c',(sgn*.26,-.20,-.42),(0,-1,.2),.5)]
    # in over the side: the way out, backwards
    cB,cs,ch,_,ct,cF,cY,_,(q1,q2),W=climb(kind);E=S0+2*T1;t1=E+TURN+CTB;E=t1-ct-TURN;Dy=2*L*CA;V=lambda p:(p[0],p[1]+Dy,p[2]-Dy*TA);full=360. if kind=='man' else 0.
    for c,K_ in cB.items():
        for t,v in K_: B.put(t1-t,**{c:V(v) if c in('hip','look') else v+full if c=='yaw' else v})
    for q in 'lr':
        prev=(cF[q],cY,0.);R_=[]
        for a,b,p_,yy,h,sq in sorted(cs[q],key=lambda z:z[0]): R_.append((t1-b,t1-a,V(prev[0]),prev[1]+full,h,prev[2]));prev=(p_,yy,sq)
        st[q]+=R_;o=V(prev[0]);sg=1 if q=='l' else -1                       # and before that he turns round where he stands, in two steps each
        n=.0 if q==q1 else .20
        mid=(o[0]+s*.02,o[1]-.10*(1 if q=='l' else 0),0);st[q]+=[(E+.04+n,E+.32+n,(mid[0],mid[1],ground(mid[1])),180+(prev[1]+full-180)*.5,.06,SL),(E+.42+n,E+.40+n+.22,(o[0],o[1],ground(o[1])),prev[1]+full,.05,SL)]
        hd[q]+=[(t1-h_[0],h_[1],V(h_[2]) if h_[1]=='w' else h_[2],h_[3],h_[4]) for h_ in ch[q]]
    if E>S0+2*T1+.1: B.put(E,hip=(P['x'],P['y']-.50*k**.6,ground(P['y']-.50*k**.6)+.80*k),yaw=180.+s*9.*-1*-1,lean=20,tilt=12,side=0.,sside=0.,tw=0.,look=(0,P['y']+2,.4));[hd[q].append((E,)+hd[q][[i for i,h_ in enumerate(hd[q]) if abs(h_[0]-(S0+2*T1))<1e-6][0]][1:]) for q in 'lr']
    B.put(E+.38,hip=(W['wx'],-1.95+Dy,ground(-1.95+Dy)+.84*k),yaw=(180+cB['yaw'][-1][1]+full)/2,lean=8,tilt=8,side=0.,sside=0.,tw=0.,look=(0,-2.+Dy,.4-Dy*TA))
    return finish(kind,B,st,hd,he,F0,Y0,0.,t1+LEADS[kind],SL)
def morn_boat(t): return None if t>HOLD+2*T1+.25 else -heaved(t-HOLD,2)
def finish(kind,B,st,hd,he,F0,Y0,a,b,sl=0.,knee=None):
    A=Act(kind,B,{q:Step3(F0[q],Y0,st[q],sl) for q in 'lr'},hd,he,knee);A.t0,A.t1=a,b;return A.settle()
