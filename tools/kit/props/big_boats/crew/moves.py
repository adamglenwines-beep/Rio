"""What the crew of the big boats does, moment by moment. Every movement in the axes of its own STATION (metres, z up, -y = the way he faces, +x = his left):
 rope      origin on the deck straight below the pin the rope comes down at. The rope is one straight line, through (0, 0, pin height), leaning as the
           rig says; his closed hands stay on that line, so a rope drawn as a straight line from the yard to the pin runs through them at every moment.
           One long take: at rest, hauling (3 rounds, the middle one is kept), at rest, gathering (3 rounds), at rest.
 tiller    origin on the stern deck straight below the rudder's axis at the tiller; -y = to the bow. One pose for every angle of the tiller.
 hatch     origin on the deck below the edge of the hatch he sits on.
Numbers that belong to a boat come in as a dictionary (boats.py reads them from godot/data/big_boats.json)."""
from fig import *
FPS=24
HAUL=2.0;GATHER=8/3;WAY=1.25;REST=6.0;DOWN=2.5;SIT=6.0                                  # seconds: a round of hauling (two pulls), a round of gathering, from rest to work or back
sm=lambda x,a=0.,b=1.: (lambda u:u*u*(3-2*u))(np.clip((x-a)/(b-a),0,1))
def clear(f,p,open_,hand=.075):
    """an open hand on its way keeps off his own legs and body: the place p, pushed out of them (f: posed, feet and all)"""
    k=min(1.,max(0.,open_)/.3)
    if k<=0: return p
    P=f.pos();q=p.copy()
    for _ in range(2):
        for sd in 'lr':
            for a,b,r0,r1 in(('thigh_','calf_',.105,.070),('calf_','foot_',.065,.05)):
                A,D=P[a+sd],P[b+sd]-P[a+sd];u=np.clip((q-A)@D/(D@D),0,1);v=q-A-D*u;d=np.linalg.norm(v)+1e-9;R_=r0+(r1-r0)*u+hand;q=q+v/d*max(0.,R_-d)
        A=P['pelvis'];D=P['neck_01']-A;u=np.clip((q-A)@D/(D@D),-.1,.9);v=s_=f.C.T@(q-A-D*u);e=np.array([.165+hand,.125+hand]);n=np.hypot(v[0]/e[0],v[1]/e[1])+1e-9
        if n<1: q=q+f.C@np.array([v[0],v[1],0])*(1/n-1)
    return p+(q-p)*k
class Line:
    """the rope: a point on it at the height h above the deck, and which way is up along it"""
    def __init__(s,pin=.85,lean=(0.,0.)): s.pin=pin;s.d=np.array([lean[0],lean[1],1.])
    def at(s,h): return s.d*(h-s.pin)+np.array([0,0,s.pin])
    def up(s): return unit(s.d)
# ---- hauling: how far the rope has run since the round began (metres); one pull is half a round
PULL=.60                                             # where the upper hand takes hold, and how far it goes down in the time the other one takes to come up
def run(t):
    p=t/(HAUL/2);n=np.floor(p);u=p-n;return PULL*(n+u-.62*np.sin(2*np.pi*u)/(2*np.pi))
# ---- gathering: both hands go down together, then climb again one after the other
GAP,GPULL=.20,.62                                    # GPULL: from the boat (boats.py): his lower fist stays clear of the head of the post, 0.94 m high
def grun(t): return GPULL*sm(t,.12,1.18)                      # within one round
class Rope:
    FLAT=1.8
    def __init__(s,rig):
        global TOP,GTOP,GPULL
        TOP=rig.get('top',1.86);GTOP=TOP-.01;GPULL=rig.get('gpull',.62);s.g=rig;s.L=Line(rig.get('pin',.85),rig.get('lean',(0,0)));s.f=Fig();W=WAY
        s.H0=REST+.25+W;s.H1=s.H0+3*HAUL;s.R1=s.H1+W;s.G0=s.R1+.5+W;s.G1=s.G0+3*GATHER;s.R2=s.G1+W;s.S0=s.R2+.25;s.S1=s.S0+DOWN;s.S2=s.S1+SIT;s.END=s.S2+.25;s.NF=int(round(s.END*FPS))+1
        s.K={k:curve(v) for k,v in s.body().items()};s.h=s.hands()
        for q in 'lr': s.h[q].solve(s.chest)
    # --- the body
    def body(s):
        K={k:[] for k in('hip','yaw','lean','side','tilt','sside','tw','look')};y=s.g.get('stand',.47);dy=lambda h:s.L.at(h)[1]
        def put(t,**kw):
            for k,v in kw.items(): K[k].append((t,v))
        rest=dict(hip=(.03,y+.0,.897),yaw=10,lean=2,side=2.5,tilt=6,sside=-4,tw=6,look=(1.2,-4,2.1))
        s.rest=rest
        for t,kw in((0,{}),(1.1,dict(tilt=3.6,look=(1.0,-4,2.3))),(2.4,dict(hip=(.022,y+.0,.896),tilt=6,look=(.2,-2.2,3.6))),(3.6,dict(tilt=3.8,look=(-.3,-2.2,3.5),side=1.5,sside=-3)),(4.8,dict(hip=(.034,y+.005,.897),tilt=6,look=(2.6,-3.4,1.9))),(REST,{}),(REST+.2,{})): put(t,**{**rest,**kw})
        for r in range(3):                                    # hauling: l takes hold at the beginning of a round, r in the middle
            for k,sg in((0,1),(1,-1)):
                b=s.H0+r*HAUL+k*HAUL/2;P=HAUL/2
                put(b+.02*P,hip=(sg*.018,y-.035,.900),lean=7,tilt=6,side=sg*-2,sside=sg*-5,tw=-15*sg,yaw=-3*sg,look=(sg*.05,-1.0,2.35))        # stretched up to the new hold
                put(b+.66*P,hip=(-sg*.015,y+.065,.800),lean=2,tilt=7,side=sg*2,sside=sg*3,tw=9*sg,yaw=2*sg,look=(sg*.02,-1.0,2.05))             # his weight in it
        b=s.H1;put(b+.02,hip=(.018,y-.035,.900),lean=7,tilt=6,side=-2,sside=-5,tw=-15,yaw=-3,look=(.05,-1.,2.35))
        put(b+.5,hip=(.0,y+.01,.880),lean=4,tilt=7,side=0,sside=0,tw=-2,yaw=3,look=(.3,-2.,2.3));put(s.R1,**rest);put(s.R1+.45,**rest)
        for r in range(4):                                    # gathering (the fourth only for its beginning)
            b=s.G0+r*GATHER
            put(b,hip=(0,y-.04,.915),lean=8,tilt=5,side=0,sside=-3,tw=-6,yaw=0,look=(0,-1.0,2.4))
            if r==3: break
            put(b+.62,hip=(0,y+.025,.845),lean=11,tilt=13,tw=-1,sside=0,yaw=1,look=(0,-.7,1.7))
            put(b+1.18,hip=(0,y+.11,.745),lean=21,tilt=18,tw=2,sside=0,yaw=2,look=(0,-.55,1.0))
            put(b+1.42,hip=(0,y+.095,.757),lean=19,tilt=17,tw=0,sside=0,yaw=2,look=(0,-.6,1.2))
            put(b+1.95,hip=(.012,y-.03,.845),lean=13,tilt=9,tw=-16,sside=-5,yaw=-3,look=(.05,-1.0,2.3))
            put(b+2.2,hip=(.005,y-.035,.905),lean=8,tilt=6,tw=-15,sside=-5,yaw=-2);put(b+2.45,hip=(-.006,y-.035,.91),lean=8,tilt=6,tw=-8,sside=0,yaw=0,look=(-.03,-1.0,2.4))
        b=s.G1;put(b+.55,hip=(.0,y+.0,.895),lean=5,tilt=7,sside=0,tw=0,yaw=4,look=(.3,-2.,2.3));put(s.R2,**rest);put(s.S0,**rest)
        # to the hatch behind him, and down on its edge
        ex,ey,ez=s.g['hatch'];b=s.S0;e=s.S1;S=dict(hip=(ex,ey+.10,ez+.098),yaw=0,lean=1,side=0,tilt=14,sside=0,tw=0,look=(-.6,-4,1.3))
        put(b+.45,hip=(.0+ex*.2,y+.07,.875),lean=6,tilt=9,yaw=4,side=2,sside=0,tw=0,look=(.2,-2.5,.6))
        put(b+1.0,hip=(ex*.75,y+.22,.815),lean=17,tilt=15,yaw=1,side=0,look=(0,-1.8,.2));put(b+1.75,hip=(ex,ey-.03,ez+.20),lean=31,tilt=12,yaw=0,look=(0,-1.6,.2));put(b+2.1,hip=(ex,ey+.085,ez+.108),lean=16,tilt=14,look=(0,-2.,.5))
        for q in(e-.02,s.S2,s.END): put(q,**S)
        put(e+1.6,**{**S,'tilt':12,'look':(1.5,-4,1.6),'yaw':1});put(e+3.1,**{**S,'tilt':14.5,'look':(1.0,-3,2.6)});put(e+4.6,**{**S,'tilt':12.5,'look':(-1.8,-3.5,1.4),'yaw':-1})
        return K
    def feet(s,q):
        y=s.g.get('stand',.47);sg=1 if q=='l' else -1;hl=curve([(t,v) for t,v in s.heels(q)])
        # one foot a little before the other: he can lean into it and away from it
        at=(.155 if q=='l' else -.135,y+(-.20 if q=='l' else .10)-.12);b=s.S0;ex,ey,ez=s.g['hatch']
        return Foot(0.,at,sg*13+(-4 if q=='r' else 0),[(b+.42,b+.86,(ex+.15,ey-.47),11,.055)] if q=='l' else [(b+.92,b+1.36,(ex-.15,ey-.40),-12,.055)],hl,lambda t:0.)
    def heels(s,q):
        o=[(0,0)]
        for r in range(4):
            for k in(0,1):
                b=s.H0+r*HAUL+k*HAUL/2
                if b<s.H1+.1: o+=[(b-.22,0),(b+.0,7 if (k==0)==(q=='r') else 2),(b+.24,0)]
            b=s.G0+r*GATHER
            o+=[(b-.35,0),(b,9 if q=='r' else 4),(b+.4,0)]
            if r<3: o+=[(b+.85,0),(b+1.2,14 if q=='r' else 0),(b+1.42,12 if q=='r' else 0),(b+1.8,0)]
        return sorted(o)
    # --- the hands: on the rope while closed, off it on the way up again
    def hands(s):
        L=s.L;P=HAUL/2;K=dict(l=[],r=[]);up=L.up();s.on=dict(l=[],r=[])
        def on(q,t0,t1,h):                                    # closed on the rope from t0 to t1; h(t) = how high
            s.on[q].append((t0,t1,h));n=max(2,int(round((t1-t0)*FPS/1.5)))
            for t in np.linspace(t0,t1,n+1): K[q].append((float(t),'w',L.at(h(t)),up,0.))
        def off(q,t,h,back,out,o=.75):                        # beside the rope: towards himself and out to his own side
            sg=1 if q=='l' else -1;K[q].append((t,'w',L.at(h)+np.array([sg*out,back,0]),unit(up+np.array([-sg*.25,-.1,0])),o))
        hold=TOP-PULL                                         # where the right hand is when a round begins
        lowr=lambda t:hold;s.low=hold
        thumb=lambda q:(-.15 if q=='l' else .15,-.9,.35)
        side=lambda t:('c',(.285,-.05,-.535),(-.1,-1,.1),.55)
        # the right hand holds on at rest, and its hold runs down as the first round begins
        r0=lambda t:hold-run(max(0,t-s.H0))*1.
        def cycle(q,first,b0,rounds,last=None):
            for r in range(rounds):
                b=b0+r*HAUL+first;h=(lambda b_:lambda t:TOP-(run(t-s.H0)-run(b_-s.H0)))(b);e=b+1.10*P
                if last is not None and r==rounds-1: e=last
                on(q,b-.035,e,h)
                if last is None or r<rounds-1:
                    off(q,e+.10,h(e)-.02,.055,.045);off(q,b+1.5*P,(h(e)+TOP)/2+.03,.085,.085);off(q,b+1.86*P,TOP-.02,.035,.03,.6)
        on('r',0,s.H0+.10*P,r0);e=s.H0+.10*P;off('r',e+.10,r0(e)-.02,.055,.045);off('r',s.H0+.5*P,(r0(e)+TOP)/2+.03,.085,.085);off('r',s.H0+.86*P,TOP-.02,.035,.03,.6)
        K['l']+=[(0.,)+side(0),(REST,)+side(0),(REST+.2,)+side(0),(s.H0-.83,'c',(.285,-.20,-.46),(-.2,-1,.3),.65),(s.H0-.62,'c',(.22,-.32,-.28),(-.3,-.9,.5),.7)];off('l',s.H0-.16,TOP-.02,.05,.045,.6)
        # hauling: the last pull of each hand runs out and stands still
        for q,fi in(('l',0.),('r',P)):
            for r in range(3):
                b=s.H0+r*HAUL+fi;h=(lambda b_:lambda t:TOP-(run(t-s.H0)-run(b_-s.H0)))(b);e=b+1.10*P
                if q=='r' and r==2: break
                on(q,b-.035,e,h);off(q,e+.10,h(e)-.02,.055,.045);off(q,b+1.5*P,(h(e)+TOP)/2+.03,.085,.085);off(q,b+1.86*P,TOP-.02,.035,.03,.6)
        b=s.H0+2*HAUL+P;ease=lambda t:run(min(t,s.H1)-s.H0)+max(0.,t-s.H1)*0                      # the rope stops as the round ends
        stop=lambda t:(run(t-s.H0) if t<s.H1 else run(s.H1-s.H0)+.04*(1-np.exp(-(t-s.H1)*PULL*.38/.5/.04)))
        s.stop=stop;hr=(lambda b_:lambda t:TOP-(stop(t)-run(b_-s.H0)))(b);e=s.G0+1.20
        s.hend=hr(s.R1);corr=lambda t:hr(t)+(s.low-s.hend)*sm(t,s.H1,s.R1)                         # and he lets it settle to where he holds it at rest
        # the left takes hold once more (the beginning of a round that is not hauled), then lets go and comes down to his side
        hl=lambda t:TOP-(stop(t)-run(s.H1-s.H0));on('l',s.H1-.035,s.H1+.20,hl);off('l',s.H1+.40,TOP-.12,.08,.07);K['l']+=[(s.R1-.32,'c',(.20,-.25,-.36),(-.2,-1,.3),.65),(s.R1,)+side(0),(s.R1+.45,)+side(0)]
        # gathering: the left above, the right a span below
        gt=s.G0;K['l']+=[(s.R1+.80,'c',(.285,-.20,-.46),(-.2,-1,.3),.65),(s.R1+1.0,'c',(.22,-.32,-.28),(-.3,-.9,.5),.7)];off('l',gt-.25,GTOP-.03,.05,.045,.6)
        on('r',b-.035,s.R1+.70,corr);h0=corr(s.R1+.70);on('r',s.R1+.72,gt,lambda t:h0+(GTOP-GAP-h0)*sm(t,s.R1+.72,gt-.02))   # his hold slides up the rope
        for r in range(3):
            b=gt+r*GATHER
            on('l',b-.02,b+1.36,(lambda b_:lambda t:GTOP-grun(t-b_))(b));off('l',b+1.52,GTOP-GPULL+.03,.06,.05);off('l',b+1.80,GTOP-.25,.09,.075);off('l',b+2.02,GTOP-.01,.035,.03,.6)
            on('l',b+2.10,b+GATHER,lambda t:GTOP)
            on('r',b+.001,b+2.02,(lambda b_:lambda t:GTOP-GAP-grun(t-b_))(b));off('r',b+2.15,GTOP-GAP-GPULL+.06,.055,.045);off('r',b+2.36,GTOP-GAP-.18,.085,.07);off('r',b+2.55,GTOP-GAP-.01,.035,.03,.6)
            on('r',b+2.63,b+GATHER,lambda t:GTOP-GAP)
        b=s.G1;on('l',b+.01,b+.10,lambda t:GTOP);off('l',b+.30,GTOP-.10,.08,.07);K['l']+=[(s.R2-.32,'c',(.20,-.25,-.36),(-.2,-1,.3),.65),(s.R2,)+side(0),(s.S0+.6,)+side(0)]
        on('r',b+.01,s.S0+.10,(lambda b_:lambda t:GTOP-GAP+(s.low-GTOP+GAP)*sm(t,b_+.1,s.R2))(b))
        off('r',s.S0+.25,s.low-.03,.06,.06);K['r']+=[(s.S0+.75,'c',(-.28,-.16,-.45),(.1,-1,.1),.6)]
        s.torso(s.S1);f=s.f;[f.foot(q,s.feet(q)(s.S1),0.) for q in 'lr'];P=f.pos()
        for q,sg in(('l',1),('r',-1)):
            t_=P['thigh_'+q]*.22+P['calf_'+q]*.78;d=unit(P['calf_'+q]-P['thigh_'+q]);c=t_+[-sg*.005,0,.127];a=unit(np.cross(d,[0,0,1.])*sg*-1+d*.25)
            if np.dot(a,[-sg,0,0])<0: a=-a
            K[q]+=[(s.S1-1.0,'c',(sg*.27,-.36,-.32),(-sg*1.,-.3,.1),.7),(s.S1-.42,'w',c+[0,.02,.05],a,.84),(s.S1-.08,'w',c,a,s.FLAT),(s.END,'w',c,a,s.FLAT)]
        for q in 'lr':                                         # one key a time
            k=sorted(K[q],key=lambda k:k[0]);o=[k[0]]
            for x in k[1:]:
                if x[0]-o[-1][0]>.004: o.append(x)
            K[q]=o
        return dict(l=Hand(K['l']),r=Hand(K['r']))
    def closed(s,q,t):
        """how high on the rope (or how far along the net) his closed hand is, None while it is open"""
        return next((h(t) for a,b,h in s.on[q] if a<=t<=b),None)
    def torso(s,t):
        K=s.K;br=np.sin(2*np.pi*t/4.2)*.0;s.f.body(K['hip'](t),float(K['yaw'](t)),float(K['lean'](t)),float(K['side'](t)),float(K['tilt'](t))+br,float(K['sside'](t)),float(K['tw'](t)),K['look'](t))
    def chest(s,t): s.torso(t);return s.f.C.copy(),s.f.O.copy()
    def pose(s,t):
        s.torso(t);f=s.f;o={}
        for q in 'lr': o['foot_'+q]=f.foot(q,s.feet(q)(t),0.)
        for q in 'lr':
            p,a,op=s.h[q](t,f.C,f.O);p=clear(f,p,op if op<.86 else 0.);f.hand(q,p,a,op,r=.014,elbow=s.g.get('elbow',(.42,.22,-.9)) if t<getattr(s,'S0',99)+.8 else (1.,.2,-.3));o[q]=(f.held.copy(),f.axis.copy(),op)
        o['miss']=dict(f.miss);o['bend']=f.bend;return f.snap(),o
# ================================================================ the helmsman
class Steer:
    """he sits on the bench at the starboard side with his left hand round the tiller, turned towards the bow; one pose for every angle (degrees, + = the
    tiller's end goes to port) and for three things to do: 0 looks ahead, 1 breathes in and looks up at the sail, 2 looks out over the port side"""
    def __init__(s,g):
        s.g=g;s.f=Fig();s.n=unit(np.array(g['axis'],float));s.v=np.array([0,-g['out'],0.]);s.x=g['seat_x'];s.h=g['seat'];s.top=g['tiller']
    def stick(s,a):
        """where the hand holds the tiller, and which way the tiller points there"""
        Q=axr(s.n,R(a));p=Q@s.v;return p+np.array([0,0,s.top]),unit(p)
    def pose(s,a,look=0.):
        f=s.f;u=(a/25+1)/2;far=curve([(0,0.),(.5,.5),(1,1.)]);w=float(far(u));K=lambda *v:float(curve(list(zip((0,.25,.5,.75,1),v)))(u))
        eye=[np.array([.9,-9,1.75]),np.array([1.6,-5.5,4.2]),np.array([6.5,-4.5,1.5])];i=min(1,int(look));l=eye[i]+(eye[i+1]-eye[i])*(look-i);br=1-abs(look-1)
        hip=(s.x+K(-.05,-.035,-.02,.015,.07),-s.g['out']+.02,s.h+.098)
        f.body(hip,K(62,62,64,68,72),K(-14,-6,3,16,32),K(0,0,0,0,0),K(6,7,9,15,22)-1.6*br,K(3,2,0,-3,-6),K(-10,-8,0,16,32),l);o={}
        for q,sg in(('l',1),('r',-1)):
            p=(s.x+(.50 if q=='l' else .44),-s.g['out']+(.19 if q=='l' else -.22));o['foot_'+q]=f.foot(q,(np.array(p),66+sg*12,0.,0.,0.,1.),0.)
        c,ax=s.stick(a);f.hand('l',c,ax,0.,r=s.g.get('thick',.022),pole=(.55,.25,-.7),mina=62);o['l']=(f.held.copy(),f.axis.copy(),0.);o['miss']=dict(f.miss)
        # the right hand lies on his thigh
        P=f.pos();k=.70;t=P['thigh_r']*(1-k)+P['calf_r']*k;d=unit(P['calf_r']-P['thigh_r']);side=np.cross(d,[0,0,1.]);f.hand('r',t+np.array([0,0,.110])+side*-.01,unit(side*-1),1.,r=.03,pole=(-.6,.3,-.7));o['r']=(f.held.copy(),f.axis.copy(),1.)
        o['miss'].update({k:v for k,v in f.miss.items()});o['bend']=f.bend;return f.snap(),o
# ================================================================ a net over the rail (T3)
NROUND,NPULL=2.25,.36                                          # seconds a round (two pulls), metres a pull
def nrun(t):
    p=t/(NROUND/2);n=np.floor(p);u=p-n;return NPULL*(n+u-.55*np.sin(2*np.pi*u)/(2*np.pi))
class Net(Rope):
    """he hauls a net in over the rail, hand over hand: origin on the deck straight below the inner edge of the rail, -y = outboard. The gathered net runs as one
    straight line from the rail (0, 0, rail + 5 cm) up to his belly; two men stand beside each other, half a round apart. A take: stands and looks at the
    water, bends to it, three rounds, stands up again."""
    def __init__(s,g):
        s.g=g;s.f=Fig();s.d=unit(np.array([0,.66,.50]));s.p0=np.array([0,0,g['rail']+.05]);W=1.5;s.T0=5.;s.H0=s.T0+.25+W;s.H1=s.H0+3*NROUND;s.R1=s.H1+W;s.END=s.R1+.3;s.NF=int(round(s.END*FPS))+1
        s.K={k:curve(v) for k,v in s.body().items()};s.h=s.hands()
        for q in 'lr': s.h[q].solve(s.chest)
    def at(s,l): return s.p0+s.d*l
    def body(s):
        K={k:[] for k in('hip','yaw','lean','side','tilt','sside','tw','look')}
        def put(t,**kw):
            for k,v in kw.items(): K[k].append((t,v))
        rest=dict(hip=(.02,.60,.895),yaw=-4,lean=3,side=-2,tilt=8,sside=3,tw=-6,look=(.4,-3.2,.2))
        for t,kw in((0,{}),(1.2,dict(tilt=5.5)),(2.5,dict(tilt=8.5,look=(1.4,-3.0,.5))),(3.8,dict(tilt=6,look=(-.6,-2.4,-.2))),(s.T0,{}),(s.T0+.2,{})): put(t,**{**rest,**kw})
        P=NROUND/2
        def reach(b,sg): put(b+.02*P,hip=(sg*.02,.68,.800),lean=38,tilt=18,side=0,sside=-sg*4,tw=-17*sg,yaw=-4*sg,look=(sg*.05,-.7,-.2))
        def heave(b,sg): put(b+.70*P,hip=(-sg*.02,.745,.755),lean=20,tilt=17,side=0,sside=sg*2,tw=12*sg,yaw=3*sg,look=(sg*.05,-1.1,-.1))
        put(s.H0-.65,hip=(.0,.62,.86),lean=19,tilt=17,tw=0,yaw=0,side=0,sside=0,look=(0,-1.0,-.1))
        for r in range(3):
            for k,sg in((0,1),(1,-1)): b=s.H0+r*NROUND+k*P;reach(b,sg);heave(b,sg)
        reach(s.H1,1);put(s.H1+.7,hip=(0,.62,.845),lean=20,tilt=17,tw=0,yaw=0,side=0,sside=0,look=(.1,-1.2,0));put(s.R1,**rest);put(s.END,**rest);return K
    def feet(s,q):
        sg=1 if q=='l' else -1;o=[(0,0)]
        for r in range(3):
            for k in(0,1):
                b=s.H0+r*NROUND+k*NROUND/2;o+=[(b-.30,0),(b+.02,16 if q=='r' else 0),(b+.36,0)]
        o+=[(s.H1-.3,0),(s.H1+.02,16 if q=='r' else 0),(s.H1+.5,0)]
        return Foot(0.,(sg*.155,.30 if q=='l' else .62),sg*12,[],curve(sorted(o)),lambda t:0.)
    def hands(s):
        P=NROUND/2;K=dict(l=[],r=[]);s.on=dict(l=[],r=[]);ax=-s.d;LO,HI=.13,.13+NPULL;nrm=unit(np.cross(s.d,[1,0,0]));nrm=nrm*np.sign(nrm[2])
        def on(q,t0,t1,h):
            s.on[q].append((t0,t1,h));n=max(2,int(round((t1-t0)*FPS/1.5)))
            for t in np.linspace(t0,t1,n+1): K[q].append((float(t),'w',s.at(h(t)),ax,0.))
        def off(q,t,l,up,out,o=.75): sg=1 if q=='l' else -1;K[q].append((t,'w',s.at(l)+nrm*up+np.array([sg*out,0,0]),unit(ax+np.array([-sg*.15,0,0])),o))
        side=lambda q:('c',((.285 if q=='l' else -.285),-.05,-.535),((-.1 if q=='l' else .1),-1,.1),.55)
        for q,fi in(('l',0.),('r',P)):
            K[q]+=[(0.,)+side(q),(s.T0+.2,)+side(q)]
            for r in range(4 if q=='l' else 3):
                b=s.H0+r*NROUND+fi;h=(lambda b_:lambda t:LO+(nrun(min(t,s.H1)-s.H0)-nrun(min(b_,s.H1)-s.H0)))(b)
                if r==0 and q=='r':                            # holds what the left has just let go of
                    e=s.H0+.10*P;h0=lambda t:HI+nrun(max(0,t-s.H0));on('r',s.H0-.40,e,h0);off('r',e+.12,h0(e)-.02,.06,.05);off('r',s.H0+.5*P,.35,.10,.09);off('r',s.H0+.84*P,LO+.03,.045,.035,.6)
                if r==0 and q=='l': off('l',s.H0-.30,LO+.06,.07,.05,.7)
                if r==3: on('l',b-.035,b+.08,h);off('l',b+.28,LO+.10,.08,.06);break
                last=q=='r' and r==2;e=s.H1+.26 if last else b+1.10*P;on(q,b-.035,e,h)
                if last: off(q,e+.18,h(e)-.02,.07,.07);break
                off(q,e+.12,h(e)-.02,.06,.05);off(q,b+1.5*P,(h(e)+LO)/2,.10,.09);off(q,b+1.84*P,LO+.03,.045,.035,.6)
            K[q]+=[(s.R1-.35,'c',((.20 if q=='l' else -.20),-.25,-.40),(-.2 if q=='l' else .2,-1,.3),.65),(s.R1,)+side(q),(s.END,)+side(q)]
        for q in 'lr':
            k=sorted(K[q],key=lambda k:k[0]);o=[k[0]]
            for x in k[1:]:
                if x[0]-o[-1][0]>.004: o.append(x)
            K[q]=o
        return dict(l=Hand(K['l']),r=Hand(K['r']))
