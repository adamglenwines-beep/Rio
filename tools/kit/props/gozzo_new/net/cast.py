"""He throws the round net and hauls it in: what his body does, second by second.
Three parts on one clock: UP (from sitting with the oars laid in, to standing with the net in his hands), CAST (gather, throw, wait, haul, empty it
into the crate; ends in the pose it began with, so it can be done again) and DOWN (lays the net away, turns, sits)."""
from fig import *
import gozzo as gz
FL=gz.FLOOR;FPS=24
UP,CAST,DOWN=5.0,26.625,4.625                                   # seconds
HEAP=np.array([.02,-.42]);CRATE=np.array([.27,1.25]);RAIL=1.0;AIM=np.array([4.7,.25])
OARS=2.5                                                      # a fourth part after the others: he puts the oars out (backwards: lays them in), oars.py
B0=UP;C0=UP+CAST;END=UP+CAST+DOWN;NF=int(round(END*FPS))+1;NO=int(round(OARS*FPS))
WOUND,REL,LAND=B0+5.45,B0+6.05,B0+7.20                       # wound up, the net leaves his hands, it meets the water
HAUL0,PULL,NP=B0+10.5,.82,8                                  # the hauling: from when, seconds a pull, how many pulls
JERK,NJ=.50,3                                                # shaking the fish out: seconds a jerk, how many
LIFT=HAUL0+PULL*NP                                           # both hands on the net itself
SHAKE=LIFT+4.55;GRAB=[LIFT+1.20,LIFT+1.95,LIFT+2.70]        # when his right hand takes the net at the rail, three times
def jerks(): return [SHAKE+i*JERK for i in range(NJ)]
def at(b,K): return [(b+k[0],)+tuple(k[1:]) for k in K]
def loop(K,fill): return K
# --- the body ---------------------------------------------------------------
G0=dict(hip=(.01,.50,.705),yaw=40,lean=5,side=0,tilt=11,sside=0,tw=-6,look=(.15,-.5,.5))     # standing with the net in his hands
def pulls():
    """(time, which hand pulls, how far through) of every pull"""
    return [(HAUL0+i*PULL,'lr'[i%2]) for i in range(NP)]
def body_keys():
    K={k:[] for k in G0}
    def put(t,**kw):
        for k,v in kw.items(): K[k].append((t,v))
    # UP: feet back, lean, stand, turn to the bow by his right, over the seat, up with the net
    put(0.,hip=(0,.056,.50),yaw=180,lean=SIT['lean'],tilt=SIT['tilt'],side=0,sside=0,tw=0,look=(0,3.2,.5))
    put(.35,hip=(0,.060,.50),yaw=180,lean=SIT['lean'],tilt=SIT['tilt'],tw=0,look=(0,2.5,.2))
    put(.95,hip=(0,.20,.52),yaw=180,lean=38,tilt=22,tw=0,look=(.05,1.9,-.1))
    put(1.65,hip=(.02,.43,.70),yaw=174,lean=9,tilt=10,tw=-6,look=(.7,1.6,.3))
    put(2.45,hip=(.02,.50,.695),yaw=95,lean=5,tilt=9,tw=-20,side=0,sside=0,look=(1.6,-.6,.1))
    put(3.10,hip=(.02,.50,.70),yaw=28,lean=14,tilt=16,tw=-10,look=(.1,-.6,-.1))
    put(3.80,hip=(.01,.44,.560),yaw=14,lean=55,tilt=30,tw=0,side=0,sside=0,look=(.02,-.55,-.1))
    put(4.05,hip=(.01,.445,.560),yaw=14,lean=52,tilt=30,tw=0,look=(.02,-.50,-.1))
    put(B0,**G0)
    # CAST
    b=B0
    # each gather is a dip (knees, back and shoulder go down with the right hand) and a rise (he straightens, the shoulders turn to the hand that takes the fold)
    put(b+.24,hip=(.005,.50,.692),yaw=39,lean=8,tilt=16,side=0,sside=-1,tw=-8,look=(.12,-.40,.35))
    for t,x,z in((.88,.035,.712),(2.16,.035,.714),(3.22,.030,.712)): put(b+t,hip=(x,.500,z),yaw=44,lean=1,tilt=6,side=1.5,sside=3,tw=-13,look=(.34,-.52,.62))
    for t,x,z in((1.60,-.02,.662),(2.72,-.01,.655)): put(b+t,hip=(x,.480,z),yaw=36,lean=14,tilt=22,side=-2,sside=-5,tw=5,look=(.14,-.25,.25))
    put(b+3.72,hip=(.02,.47,.652),lean=15,tilt=25,yaw=38,tw=2,side=0,sside=-3,look=(.12,.1,.3))
    put(b+4.25,hip=(.02,.50,.695),yaw=42,lean=4,tilt=9,tw=2,side=0,sside=0,look=(4.5,-.2,.2))
    put(b+4.65,hip=(.09,.52,.69),yaw=46,lean=4,tilt=9,tw=6,side=2,sside=0,look=(4.7,0,.2))                      # a small swing forward first
    put(b+5.45,hip=(-.15,.455,.635),yaw=4,lean=6,tilt=8,tw=-52,side=-7,sside=-3,look=(4.7,.1,.4))              # wound up: weight on the right foot
    put(b+5.58,hip=(-.12,.46,.64),yaw=9,tw=-54,look=(4.7,.2,.5))
    put(b+5.74,hip=(.01,.495,.655),yaw=32,tw=-50,lean=5,tilt=7,side=0,sside=2)                                     # the hips first, low, and forward on to the left foot
    put(b+6.05,hip=(.165,.525,.668),yaw=76,tw=-8,lean=13,tilt=12,side=3,sside=2,look=(4.6,.25,1.0))
    put(b+6.32,hip=(.225,.535,.655),yaw=91,tw=12,lean=18,tilt=15,side=4,sside=0,look=(4.6,.25,.8))
    put(b+6.62,hip=(.235,.54,.645),yaw=93,tw=18,lean=20,tilt=16,side=4,sside=-2,look=(4.6,.25,.4))                  # carried on after the net, right out over the front foot
    put(b+7.15,hip=(.03,.525,.675),yaw=88,tw=14,lean=-5,tilt=3,side=-3,sside=1,look=(4.6,.25,0))                    # and back from it, arms out, to stand
    put(b+7.65,hip=(.09,.53,.688),yaw=82,tw=2,lean=6,tilt=10,side=1)
    put(b+8.1,hip=(.045,.52,.698),yaw=81,tw=0,lean=2,tilt=8,side=0)
    put(b+8.6,hip=(.04,.52,.70),yaw=80,tw=0,lean=3,tilt=9,side=0,sside=0,look=(4.4,.25,0))
    put(b+9.6,hip=(.055,.525,.698),yaw=81,tw=2,lean=4,tilt=11,side=0,sside=0,look=(4.2,.3,0))
    put(b+10.2,hip=(.06,.525,.69),yaw=80,tw=0,lean=5,tilt=10,side=0,sside=0,look=(3.6,.3,0))
    for i,(t,h) in enumerate(pulls()):
        sg=1 if h=='l' else -1;u=i/(NP-1);d=1+.35*u                                                             # each pull a little heavier
        put(t+.05,hip=(.08,.53,.655),lean=13,tilt=20,tw=-14*sg,yaw=80-2*sg,side=0,sside=0,look=(3.2-1.6*u,.4,0))
        put(t+PULL*.62,hip=(-.075*d,.515,.645),lean=-13*d,tilt=6,tw=9*sg,yaw=80+2*sg,side=0,sside=0)
    L=LIFT
    put(L+.35,hip=(.12,.53,.640),yaw=76,lean=20,tilt=27,tw=-20,side=0,sside=0,look=(1.35,.5,.1))                 # over the rail: the left hand takes the top of the net
    put(L+.90,hip=(-.02,.53,.665),yaw=80,lean=-3,tilt=10,tw=4,look=(1.2,.6,.2))
    for g in GRAB:                                                                                              # the right hand a fold lower, and again, and again
        put(g,hip=(.115,.54,.650),yaw=80,lean=15,tilt=21,tw=20,sside=0,look=(1.25,.6,.1));put(g+(.42 if g<GRAB[2] else .74),hip=(-.035,.53,.67),yaw=80,lean=-5,tilt=8,tw=0,look=(1.2,.6,.25))
    put(L+3.50,hip=(-.055,.53,.680),yaw=84,lean=-9,tilt=2,tw=6,side=-2,sside=-2,look=(1.0,.75,.5))                 # up and over, close to him: elbows bent, the weight carried by back and knees
    put(L+3.92,hip=(-.045,.56,.715),yaw=104,lean=-9,tilt=-1,tw=14,look=(.7,1.05,.4))
    put(L+4.35,hip=(.045,.64,.695),yaw=127,lean=4,tilt=9,tw=16,side=0,sside=0,look=(.42,1.50,.1))
    for i,t in enumerate(jerks()):                                                                              # from the knees and the shoulders: up, and sharply down
        put(t,hip=(.062,.65,.660),lean=7,tilt=13,sside=0,look=(.42,1.55,.05));put(t+.15,hip=(.040,.635,.716),lean=-1,tilt=1,sside=-3,look=(.42,1.55,.2));put(t+.39,hip=(.068,.655,.640),lean=9,tilt=16,sside=2)
    e=jerks()[-1]+JERK
    put(e+.14,hip=(.055,.645,.680),yaw=127,lean=5,tilt=11,tw=16,sside=0,look=(.42,1.55,.1))
    put(e+.52,hip=(.065,.640,.645),yaw=126,lean=8,tilt=14,tw=22,sside=3,look=(.42,1.50,.25))                        # his right hand goes down the hanging net,
    put(e+1.02,hip=(.035,.625,.710),yaw=126,lean=0,tilt=5,tw=6,sside=-4,look=(.50,1.40,.65))                         # a fold up to the left
    put(e+1.46,hip=(.060,.625,.640),yaw=122,lean=8,tilt=14,tw=20,sside=3,look=(.45,1.35,.25))                        # down again, nearer to the leads
    put(e+2.02,hip=(.028,.580,.712),yaw=108,lean=-1,tilt=4,tw=6,sside=-2,look=(.60,.75,.6))                           # and up with the heavy end
    put(e+2.56,hip=(.015,.525,.712),yaw=70,lean=1,tilt=6,tw=0,side=0,sside=0,look=(.35,-.30,.5))                      # and round, over the seat
    put(e+3.08,hip=(.01,.505,.707),yaw=46,lean=4,tilt=9,tw=-4,look=(.16,-.5,.45))
    put(C0,**G0)
    # DOWN: lays the net where it was, turns back by his left, sits
    c=C0
    put(c+.85,hip=(.01,.458,.562),yaw=14,lean=55,tilt=30,tw=0,side=0,sside=0,look=(.02,-.55,-.1))
    put(c+1.15,hip=(.01,.460,.562),yaw=14,lean=51,tilt=30,tw=0,look=(.02,-.55,-.1))
    put(c+1.85,hip=(.02,.52,.71),yaw=48,lean=8,tilt=11,tw=10,look=(1.2,.6,.1))
    put(c+2.65,hip=(.02,.52,.71),yaw=135,lean=6,tilt=9,tw=14,side=0,sside=0,look=(.4,2.2,.2))
    put(c+3.15,hip=(.01,.38,.67),yaw=176,lean=18,tilt=16,tw=0,look=(0,1.8,-.1))
    put(c+3.75,hip=(0,.10,.515),yaw=180,lean=30,tilt=20,tw=0,look=(0,2.0,.0))
    put(END,hip=(0,.056,.50),yaw=180,lean=SIT['lean'],tilt=SIT['tilt'],side=0,sside=0,tw=0,look=(0,3.2,.5))
    return K
def sit_pose():
    sys.argv=['x'];import row;k=row.stroke(39/56);return dict(lean=k['lean'],tilt=k['tilt'],nod=0)
SIT=sit_pose()
# --- the feet ---------------------------------------------------------------
def feet():
    c=C0;H=LIFT
    l0=((-.155,.686+.13),187);r0=((.155,.686+.13),173)                                  # his left foot is on the boat's -x side while he sits
    Ls=[(.10,.50,(-.15,.60),184,.05),(1.75,2.20,(.13,.74),112,.07),(2.55,2.95,(.29,.52),62,.07),
        (B0+5.62,B0+6.0,(.31,.52),80,.02),(H+3.62,H+4.10,(.25,.74),120,.07),(H+8.10,H+8.55,(.29,.52),62,.07),
        (c+1.45,c+1.9,(.12,.72),118,.07),(c+2.15,c+2.6,(-.15,.60),182,.07),(c+3.85,c+4.25,l0[0],187,.05)]
    Rs=[(.40,.80,(.15,.58),176,.05),(1.38,1.80,(.05,.40),96,.06),(2.12,2.58,(-.25,.36),14,.07),
        (c+1.75,c+2.25,(.07,.40),104,.07),(c+2.45,c+2.85,(.15,.58),176,.07),(c+4.05,c+4.45,r0[0],173,.05)]
    Lh=[(0,0),(B0+5.3,0),(B0+5.45,16),(B0+5.62,14),(B0+5.80,0),(END,0)]                    # wound up, the left heel lifts; thrown, the right one
    Rh=[(0,0),(.85,0),(B0+5.55,0),(B0+5.80,10),(B0+6.05,36),(B0+6.40,52),(B0+6.70,44),(B0+7.0,6),(B0+7.12,0),(H,0),(H+.35,10),(H+.8,0),(H+1.0,0),(H+1.20,8),(H+1.55,0),(H+1.68,0),(H+1.95,8),(H+2.30,0),(H+2.43,0),(H+2.70,8),(H+3.15,0),(H+4.2,0),(H+4.45,12),(H+7.75,12),(H+8.05,0),(END,0)]
    Lt=[(0,24),(.12,22),(.5,0),(c+3.85,0),(c+4.3,24),(END,24)];Rt=[(0,24),(.42,22),(.8,0),(c+4.05,0),(c+4.45,24),(END,24)]
    # the right foot turns on its ball as he throws
    Rs+=[(B0+5.62,B0+6.2,(-.25,.36),46,0.),(B0+6.62,B0+7.12,(-.07,.37),62,.05),(H+3.75,H+4.20,(-.10,.46),88,.06),(H+8.32,H+8.77,(-.25,.36),14,.06)]
    return dict(l=Foot(FL,l0[0],l0[1],Ls,curve(Lh),curve(Lt)),r=Foot(FL,r0[0],r0[1],Rs,curve(Rh),curve(Rt)))
# --- the hands --------------------------------------------------------------
def hand_keys():
    b,c,H=B0,C0,LIFT;thigh=lambda sg:(sg*.135,.36,.475)
    L=[(0.,'w',thigh(-1),(1,0,0),0.),(.30,'w',thigh(-1),(1,.1,0),.1),(.95,'c',(.20,-.36,-.36),(-1,-.2,.1),.5),(1.65,'c',(.22,-.12,-.50),(-.2,-1,.2),.6),(2.45,'c',(.22,-.12,-.50),(-.2,-1,.2),.6),(3.0,'c',(.18,-.28,-.40),(-.4,-1,0),.6),(3.42,'w',(.17,-.29,.60),(-.6,-.6,.3),.7),
       (3.78,'w',(.12,-.30,.27),(-.6,-.5,.4),.75),(4.0,'w',(.09,-.30,.23),(-.6,-.5,.4),0.)]
    Rr=[(0.,'w',thigh(1),(-1,0,0),0.),(.30,'w',thigh(1),(-1,.1,0),.1),(.95,'c',(-.20,-.36,-.36),(1,-.2,.1),.5),(1.65,'c',(-.22,-.12,-.50),(.2,-1,.2),.6),(2.45,'c',(-.22,-.14,-.50),(.2,-1,.2),.6),(3.0,'c',(-.18,-.28,-.40),(.4,-1,0),.6),(3.44,'w',(-.12,-.31,.60),(.6,-.6,.3),.7),
       (3.82,'w',(-.08,-.32,.23),(.6,-.5,.4),.75),(4.05,'w',(-.06,-.32,.20),(.6,-.5,.4),0.)]
    g0L=('c',(.13,-.31,-.20),(-.35,-.25,1),0.);g0R=('c',(-.10,-.33,-.22),(.45,-.2,1),0.)
    L+=[(b,)+g0L];Rr+=[(b,)+g0R]
    # gathering: the left holds, forearm across; the right brings fold after fold up to it
    L+=[(b+.30,'c',(.13,-.32,-.17),(-.4,-.25,1),0.)]+[(b+t,'c',(.10,-.31,-.24),(-.45,-.25,1),0.) for t in(.86,2.12,3.18)]+[(b+t,'c',(.14,-.33,-.12),(-.45,-.25,1),0.) for t in(1.60,2.72)]+[(b+3.75,'c',(.11,-.33,-.15),(-.45,-.25,1),0.)]
    Rr+=[(b+.26,'c',(-.12,-.35,-.29),(.45,-.2,1),0.),(b+.85,'c',(.07,-.37,-.15),(.8,-.3,.6),0.),(b+1.02,'c',(.07,-.38,-.16),(.8,-.3,.6),.6)]
    Rr+=[(b+1.30,'c',(-.06,-.45,-.38),(.6,-.3,1),.6),(b+1.50,'c',(.03,-.36,-.46),(.5,-.3,1),.6),(b+1.62,'c',(.03,-.36,-.465),(.5,-.3,1),0.),(b+1.88,'c',(.0,-.47,-.30),(.65,-.3,.8),0.),(b+2.10,'c',(.12,-.36,-.08),(.8,-.3,.6),0.),(b+2.23,'c',(.12,-.36,-.09),(.8,-.3,.6),.6)]
    Rr+=[(b+2.44,'c',(-.05,-.46,-.34),(.6,-.3,1),.6),(b+2.62,'c',(.05,-.37,-.43),(.5,-.3,1),.6),(b+2.74,'c',(.05,-.37,-.435),(.5,-.3,1),0.),(b+2.96,'c',(.01,-.46,-.27),(.65,-.3,.8),0.),(b+3.15,'c',(.13,-.33,-.08),(.8,-.3,.6),0.),(b+3.28,'c',(.13,-.33,-.09),(.8,-.3,.6),.6)]
    Rr+=[(b+3.64,'c',(.10,-.40,-.43),(.5,-.3,1),.65),(b+3.80,'c',(.10,-.40,-.44),(.5,-.3,1),0.)]
    # the throw
    L+=[(b+4.25,'c',(.09,-.34,-.24),(-.45,-.3,1),0.),(b+4.65,'c',(.10,-.40,-.22),(-.45,-.3,1),0.),(b+5.45,'c',(-.10,-.38,-.26),(-.3,-.5,1),0.),(b+5.62,'c',(-.09,-.39,-.25),(-.3,-.5,1),0.),(b+5.85,'c',(.05,-.47,-.08),(-.3,-.4,1),0.),
        (b+REL-B0,'c',(.10,-.50,.02),(-.4,.2,1),0.),(b+6.15,'c',(.14,-.535,.17),(-.4,.2,1),.9),(b+6.36,'c',(.13,-.51,.29),(-.5,.1,1),.9),(b+6.68,'c',(.25,-.49,.18),(-.5,-.1,1),.7),(b+7.12,'c',(.40,-.30,-.15),(-.4,-.4,.9),.5),(b+7.55,'c',(.27,-.24,-.42),(-.3,-.8,.5),.45)]
    Rr+=[(b+4.25,'c',(-.17,-.36,-.33),(.5,-.3,1),0.),(b+4.65,'c',(-.13,-.42,-.30),(.5,-.3,1),0.),(b+5.45,'c',(-.34,-.30,-.32),(.5,-.5,.9),0.),(b+5.62,'c',(-.34,-.31,-.31),(.5,-.5,.9),0.),(b+5.85,'c',(-.20,-.47,-.12),(.5,-.4,.9),0.),
        (b+REL-B0,'c',(-.05,-.55,.02),(.5,.2,.9),0.),(b+6.15,'c',(.0,-.56,.17),(.5,.2,.9),.6),(b+6.38,'c',(-.08,-.545,.27),(.5,.0,.9),.35),(b+6.72,'c',(-.07,-.55,.12),(.4,-.5,.5),.12),(b+7.2,'c',(-.06,-.43,-.18),(.3,-.9,.1),0.),(b+7.6,'c',(-.09,-.35,-.28),(.25,-1,0),0.)]
    # the wait: the line in the right hand, then in both
    L+=[(b+8.1,'c',(.14,-.30,-.42),(-.3,-1,.1),.45),(b+8.7,'c',(.05,-.40,-.34),(-.25,-1,-.05),.25),(b+9.0,'c',(.05,-.40,-.34),(-.25,-1,-.05),0.),(b+9.9,'c',(.05,-.42,-.33),(-.25,-1,-.05),0.)]
    Rr+=[(b+8.1,'c',(-.08,-.32,-.35),(.25,-1,0),0.),(b+9.0,'c',(-.08,-.26,-.40),(.25,-1,0),0.),(b+10.2,'c',(-.08,-.27,-.40),(.25,-1,0),0.)]
    # hand over hand
    far=lambda sg:(sg*.035,-.55,-.20);near=lambda sg:(sg*.07-.02,-.29,-.35);way=lambda sg:(sg*.15,-.40,-.31)
    Rr+=[(HAUL0+.10,'c',(-.08,-.27,-.40),(.25,-1,0),0.),(HAUL0+.43,'c',way(-1),(.2,-1,-.1),.38)]
    for i,(t,h) in enumerate(pulls()):
        sg=1 if h=='l' else -1;K=L if h=='l' else Rr;ax=(-sg*.15,-1,-.25)
        K+=[(t-.10,'c',far(sg),ax,.34),(t+.02,'c',far(sg),ax,0.),(t+PULL*.95,'c',near(sg),(-sg*.3,-1,.1),0.),(t+PULL*1.12,'c',near(sg),(-sg*.3,-1,.1),.45),(t+PULL*1.5,'c',way(sg),(-sg*.2,-1,-.1),.38)]
    L=[k for k in L if not(H-.02<k[0]<H+.30)];Rr=[k for k in Rr if not(H<k[0])]
    # the net itself: over the rail, three holds, up, over the crate
    # What his hand holds only goes up: the hands are placed in the boat, not on his chest, so that the net does not sink back while he leans out for more.
    rail=(.91,.35,.59);dn=(-.2,.1,-1);dr=(.2,.1,-1);du=(-.3,-.2,-1);dv=(.3,-.2,-1)
    L+=[(H+.30,'w',rail,dn,.5),(H+.42,'w',rail,dn,0.),(H+.92,'w',(.53,.37,.99),du,0.)]
    Rr+=[(H+.22,'c',(-.12,-.21,-.42),(.7,-.7,-.1),0.),(H+.46,'c',(-.10,-.24,-.38),(.8,-.4,-.3),0.),(H+.62,'c',(-.10,-.28,-.32),(.7,-.4,-.6),.7)]
    for i,g in enumerate(GRAB):
        z=.02*i;L+=[(g,'w',(.50,.31,.98+z),du,0.),(g+.45,'w',(.47,.40,1.11+z) if i<2 else (.54,.37,1.03),du,0.)]     # (the third time he is still bent over the rail: his face is where the hand was)
        Rr+=[(g-.10,'w',(.77,.42,.77),dr,.6),(g+.03,'w',(.77,.39,.74),dr,0.),(g+(.42 if i<2 else .72),'w',(.50,.49,1.15+z),dv,0.)]+([(g+.52,'w',(.52,.51,1.12+z),dv,.4)] if i<2 else [])
    L+=[(H+3.50,'w',(.37,.47,1.17),du,0.),(H+3.94,'w',(.27,.82,1.29),du,0.)];Rr+=[(H+3.50,'w',(.45,.57,1.12),dv,0.),(H+3.94,'w',(.34,.90,1.21),dv,0.)]
    P0,P1=np.array([.24,1.10,.98]),np.array([.33,1.13,.90])
    for i,t in enumerate(jerks()):
        for dt,z,y in((0,-.07,.02),(.14,.15,-.02),(.38,-.13,.03)): L+=[(t+dt,'w',tuple(P0+[0,y,z]),du,0.)];Rr+=[(t+dt+.01,'w',tuple(P1+[0,y,z*1.1]),dv,0.)]
    e=jerks()[-1]+JERK
    L+=[(e+.10,'w',tuple(P0),du,0.),(e+.52,'w',tuple(P0+[.0,-.01,.02]),du,0.),(e+1.02,'w',tuple(P0+[.02,-.02,.03]),du,0.),(e+1.46,'w',tuple(P0+[.03,.02,.0]),du,0.),(e+2.02,'w',(.27,.76,1.08),du,0.),(e+2.54,'w',(.30,.30,1.08),(-.3,-.25,-.6),0.),(e+3.05,'w',(.29,.15,1.02),(-.35,-.25,1),0.),(c,)+g0L]
    Rr+=[(e+.12,'w',tuple(P0+[.065,.03,-.01]),dv,0.),(e+.20,'w',tuple(P0+[.08,.04,-.05]),dv,.35),(e+.46,'w',(.32,1.10,.70),dv,.38),(e+.56,'w',(.32,1.10,.675),dv,0.),(e+.66,'w',(.32,1.10,.69),dv,0.),(e+1.02,'w',tuple(P0+[.09,.03,.02]),dv,0.),(e+1.12,'w',tuple(P0+[.09,.02,.02]),dv,.25),(e+1.20,'w',tuple(P0+[.10,.02,-.05]),dv,.35),
        (e+1.42,'w',(.34,1.05,.72),dv,.38),(e+1.52,'w',(.34,1.05,.69),dv,0.),(e+1.62,'w',(.34,1.04,.70),dv,0.),(e+2.05,'w',(.38,.79,.88),dv,0.),(e+2.54,'w',(.20,.27,.98),(.45,-.2,.6),0.),(e+3.05,'w',(.12,.10,.98),(.45,-.2,1),0.),(c,)+g0R]
    # laying it away
    L+=[(c+.90,'w',(.09,-.30,.23),(-.6,-.5,.4),0.),(c+1.10,'w',(.11,-.31,.27),(-.6,-.5,.4),.75),(c+1.42,'w',(.16,-.27,.60),(-.6,-.6,.3),.7),(c+1.85,'c',(.20,-.18,-.48),(-.3,-1,.1),.6),(c+2.65,'c',(.22,-.12,-.50),(-.2,-1,.2),.6),(c+3.2,'c',(.20,-.30,-.40),(-.6,-.6,.1),.5),(c+4.0,'w',thigh(-1),(1,.1,0),.2),(END,'w',thigh(-1),(1,0,0),0.)]
    Rr+=[(c+.95,'w',(-.06,-.32,.20),(.6,-.5,.4),0.),(c+1.13,'w',(-.08,-.33,.25),(.6,-.5,.4),.75),(c+1.42,'w',(-.12,-.28,.60),(.6,-.6,.3),.7),(c+1.85,'c',(-.20,-.18,-.48),(.3,-1,.1),.6),(c+2.65,'c',(-.22,-.12,-.50),(.2,-1,.2),.6),(c+3.2,'c',(-.20,-.30,-.40),(.6,-.6,.1),.5),(c+4.0,'w',thigh(1),(-1,.1,0),.2),(END,'w',thigh(1),(-1,0,0),0.)]
    return L,Rr
class Mover:
    def __init__(s):
        s.f=Fig();s.K={k:curve(v) for k,v in body_keys().items()};s.feet=feet();L,Rr=hand_keys();s.hd=dict(l=Hand(L),r=Hand(Rr))
        for h in s.hd.values(): h.solve(s.chest)
        # each pull takes hold of the line where it runs: from the other hand to the rail
        KK=dict(l=L,r=Rr)
        for i,(t,h) in enumerate(pulls()):
            C,O=s.chest(t);o=s.hd['r' if h=='l' else 'l'](t,C,O)[0];v=np.array([1.09,.40,.575])-o;sh=s.f.shr[h];S_=[o+v*k for k in np.linspace(.12,.9,60)];d=[np.linalg.norm(q-sh) for q in S_];ok=[q for q,e in zip(S_,d) if e<.565];p=ok[-1] if ok else S_[int(np.argmin(d))];s.took=getattr(s,'took',[])+[(round(t,2),h,p.round(2),(C.T@(p-O)).round(2),round(float(np.linalg.norm(p-o)),2))]
            for k,(a,q) in enumerate([(z,z) for z in list(KK[h])]):
                if abs(a[0]-(t-.10))<1e-6 or abs(a[0]-(t+.02))<1e-6: KK[h][KK[h].index(a)]=(a[0],'w',tuple(p+(0,0,.03 if a[0]<t else 0)),tuple(unit(-v)*[1,1,1]),a[4])
        s.hd=dict(l=Hand(L),r=Hand(Rr))
        for h in s.hd.values(): h.solve(s.chest)
    def torso(s,t):
        K=s.K;br=np.sin(t*1.7)*.6;s.f.body(K['hip'](t),float(K['yaw'](t)),float(K['lean'](t)),float(K['side'](t)),float(K['tilt'](t))+br*.5,float(K['sside'](t)),float(K['tw'](t)),K['look'](t))
    def chest(s,t): s.torso(t);return s.f.C.copy(),s.f.O.copy()
    def pose(s,t):
        s.torso(t);f=s.f;o={}
        for q in 'lr': o['foot_'+q]=f.foot(q,s.feet[q](t),FL)
        for q in 'lr':
            p,a,op=s.hd[q](t,f.C,f.O);f.hand(q,p,a,op);o[q]=(f.held.copy(),f.axis.copy(),op)
        o['miss']=dict(f.miss);o['bend']=f.bend;return f.snap(),o
