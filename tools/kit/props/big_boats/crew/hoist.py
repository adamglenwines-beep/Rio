"""T3-hoist, 26 Dec 2026: the man who guides a load on the leudo's hoist, on the pier or on the hatch. One long take, as Rope in moves.py.
STATION: the ground he stands on; -y = the way he faces (to the load), +x = his left. The ring the load hangs from is at (0, RING_Y, h): he holds the sling's rope just
under it with both hands, HI to LO above the ground while the load goes down (played by its height, not by the clock: crew_play.gd).
 rest      stands, the hand line loosely in his right fist, the left at his side
 pull      draws the load across by a hand line, hand over hand: PP metres a pull, two pulls in PROUND seconds; the line's place in his hands is at(l)
 take      from the pull to the ring;  steer  the ring from HI to LO;  off  he takes the hook off (his hands stay);  leave  back to rest
 step      one step to his left, STEP metres (the station moves by STEP when the clip ends)
Loading is all of it backwards."""
from moves import *
HI,LO,RING_Y=1.58,1.12,-.56
PROUND,PP,STEP=1.6,.56,1.25
def prun(t):
    p=t/(PROUND/2);n=np.floor(p);u=p-n;return PP*(n+u-.55*np.sin(2*np.pi*u)/(2*np.pi))
class Guide(Rope):
    def __init__(s,g=None):
        s.g=g or {};s.f=Fig();s.d=unit(np.array([0,-.93,.30]));s.p0=np.array([0,.11,1.06]);W=1.1
        s.T0=REST;s.H0=s.T0+.25+W;s.H1=s.H0+3*PROUND;s.A=s.H1+1.0;s.B=s.A+1.0;s.C=s.B+.9;s.D=s.C+1.1;s.E0=s.D+.25;s.E1=s.E0+1.5;s.END=s.E1+.3;s.NF=int(round(s.END*FPS))+1
        s.K={k:curve(v) for k,v in s.body().items()};s.h=s.hands()
        for q in 'lr': s.h[q].solve(s.chest)
    def at(s,l): return s.p0+s.d*l
    def ring(s,t): return HI+(LO-HI)*sm(t,s.A,s.B)
    REST_=dict(hip=(.03,.20,.888),yaw=6,lean=2,side=2,tilt=6,sside=-3,tw=4,look=(.5,-4,2.2))
    def clips(s): return dict(rest=(0.,s.T0,8,True),to_pull=(s.T0+.25,s.H0,9,False),pull=(s.H0+PROUND,s.H0+2*PROUND,14,True),take=(s.H1,s.A,9,False),steer=(s.A,s.B,8,False),off=(s.B,s.C,7,False),leave=(s.C,s.D,9,False),step=(s.E0,s.E1,13,False))
    JOIN=dict(rest=('rest','rest'),to_pull=('rest','pull'),pull=('pull','pull'),take=('pull','high'),steer=('high','low'),off=('low','low2'),leave=('low2','rest'),step=('rest','rest_on'))   # (moments.py: rest_on = rest, STEP to the left)
    def body(s):
        K={k:[] for k in('hip','yaw','lean','side','tilt','sside','tw','look')}
        def put(t,**kw):
            for k,v in kw.items(): K[k].append((t,v))
        rest=s.REST_
        for t,kw in((0,{}),(1.2,dict(tilt=4,look=(.2,-4,2.8))),(2.6,dict(hip=(.022,.20,.894),look=(-.8,-3.4,2.4))),(4.0,dict(tilt=4.5,look=(1.4,-3.4,1.4))),(s.T0,{}),(s.T0+.2,{})): put(t,**{**rest,**kw})
        P=PROUND/2
        for r in range(4):
            for k,sg in((0,1),(1,-1)):
                b=s.H0+r*PROUND+k*P
                if b>s.H1+.01: break
                put(b+.02*P,hip=(sg*.012,.10,.862),lean=12,tilt=5,side=0,sside=-sg*3,tw=-17*sg,yaw=-4*sg,look=(sg*.05,-2.6,2.3))
                if b<s.H1-.01: put(b+.66*P,hip=(-sg*.012,.27,.838),lean=-7,tilt=4,side=0,sside=sg*2,tw=12*sg,yaw=3*sg,look=(sg*.05,-2.4,2.1))    # his weight in it
        G=dict(side=0,sside=0,tw=0,yaw=0)
        put(s.A-.02,hip=(0,.16,.885),lean=10,tilt=7,look=(0,-.75,1.1),**G);put(s.B-.05,hip=(0,.15,.840),lean=16,tilt=17,look=(0,-.7,.3),**G)
        put(s.B+.45,hip=(.02,.15,.835),lean=18,tilt=18,look=(0,-.6,.9),**G);put(s.C,hip=(0,.15,.845),lean=16,tilt=15,look=(0,-.6,1.1),**G)
        put(s.D,**rest);put(s.E0,**rest)
        for u,x,z in((.30,.18,.870),(.55,.62,.845),(.80,1.08,.865),(1.,STEP+.03,.895)): put(s.E0+u*1.5,**{**rest,'hip':(x,.20,z),'look':(x+1.0,-3,1.2) if u<1 else (STEP+.5,-4,2.2)})
        put(s.END,**{**rest,'hip':(STEP+.03,.20,.895),'look':(STEP+.5,-4,2.2)});return K
    def feet(s,q):
        sg=1 if q=='l' else -1;at=(sg*.135,.06 if q=='l' else .30);o=[(0,0)]
        for r in range(3):
            for k in(0,1): b=s.H0+r*PROUND+k*PROUND/2;o+=[(b-.22,0),(b+.02,8 if q=='r' else 0),(b+.28,0)]
        o+=[(s.H1-.2,0),(s.H1+.02,8 if q=='r' else 0),(s.H1+.4,0),(s.B-.1,8 if q=='r' else 0),(s.C,8 if q=='r' else 0),(s.D-.2,0)];e=s.E0
        st=[(e+.12,e+.72,(at[0]+STEP*.62,at[1]),10,.06),(e+1.02,e+1.44,(at[0]+STEP,at[1]),13,.04)] if q=='l' else [(e+.62,e+1.18,(at[0]+STEP,at[1]),-13,.06)]
        return Foot(0.,at,sg*13,st,curve(sorted(o)),lambda t:0.)
    def hands(s):
        P=PROUND/2;K=dict(l=[],r=[]);s.on=dict(l=[],r=[]);ax=s.d;L0,L1=.02,.02+PP;up=np.array([0,0,1.])
        def on(q,t0,t1,h):                                    # l counts outward: a pull goes from L1 in to L0
            s.on[q].append((t0,t1,h));n=max(2,int(round((t1-t0)*FPS/1.5)))
            for t in np.linspace(t0,t1,n+1): K[q].append((float(t),'w',s.at(h(t)),ax,0.))
        def off(q,t,l,dn,out,o=.75): sg=1 if q=='l' else -1;K[q].append((t,'w',s.at(l)+np.array([sg*out,0,-dn]),unit(ax+np.array([-sg*.15,0,0])),o))
        def grip(q,t0,t1):                                     # both hands round the sling under the ring
            z=.06 if q=='l' else -.08;h=lambda t:s.ring(t);s.on[q].append((t0,t1,h));n=max(2,int(round((t1-t0)*FPS/1.5)))
            for t in np.linspace(t0,t1,n+1): K[q].append((float(t),'w',np.array([0,RING_Y,s.ring(t)+z-.06]),up,0.))
        side=('c',(.285,-.05,-.535),(-.1,-1,.1),.55);hold=('c',(-.17,-.27,-.30),(.25,-1,.25),0.)
        K['l']+=[(0.,)+side,(s.T0+.2,)+side];K['r']+=[(0.,)+hold,(s.T0+.2,)+hold]
        for q,fi in(('l',0.),('r',P)):
            for r in range(4 if q=='l' else 3):
                b=s.H0+r*PROUND+fi;h=(lambda b_:lambda t:L1-(prun(min(t,s.H1)-s.H0)-prun(min(b_,s.H1)-s.H0)))(b)
                if r==0 and q=='l': off('l',b-.40,.34,.10,.10);off('l',b-.12,L1-.02,.04,.04,.6)
                if r==0 and q=='r':                            # his right holds the line meanwhile, and lets it go when the left has it
                    e=b-P+.10*P;h0=lambda t:.10-prun(max(0,t-s.H0));on('r',s.H0-.45,e,h0);off('r',e+.12,.10,.05,.06);off('r',s.H0+.5*P,.32,.09,.10);off('r',s.H0+.86*P,L1-.02,.04,.04,.6)
                if r==3: on('l',b-.035,b+.08,h);break
                last=q=='r' and r==2;e=s.H1+.04 if last else b+1.10*P;on(q,b-.035,e,h)
                if last: break
                off(q,e+.12,h(e)+.02,.05,.06);off(q,b+1.5*P,.32,.09,.10);off(q,b+1.86*P,L1-.02,.04,.04,.6)
            K[q].append((s.A-.42,'w',np.array([(.12 if q=='l' else -.12),RING_Y+.14,s.ring(s.A)-.05+(.05 if q=='l' else -.10)]),up,.8))
            grip(q,s.A-.06,s.C);K[q].append((s.C+.28,'w',np.array([(.13 if q=='l' else -.13),RING_Y+.20,LO-.05]),up,.8))
            K[q]+=[(s.D-.05,)+(side if q=='l' else hold),(s.E0,)+(side if q=='l' else hold),(s.END,)+(side if q=='l' else hold)]
        for q in 'lr':
            k=sorted(K[q],key=lambda k:k[0]);o=[k[0]]
            for x in k[1:]:
                if x[0]-o[-1][0]>.004: o.append(x)
            K[q]=o
        return dict(l=Hand(K['l']),r=Hand(K['r']))
