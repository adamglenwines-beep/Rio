"""T5 (28 Dec 2026): the man of the fishing gozzo tosses his rope on to a bollard. The whole of it is done standing in the boat, so everything is in the boat's own space
(z up, bow at -Y, his left = +X while he looks to the bow). Seconds from the moment the oars lie in the boat. In the game his upper body is turned to the bollard.
Uses the figure and the way of writing a movement of P2 (haul/moves.py)."""
from moves import *
M=dict(up=1.0,over=2.05,take=2.55,ready=3.08,back1=3.42,fore1=3.78,back2=4.16,go=4.52,lands=5.22,grip=5.62,pull=.62,pulls=4,fast=8.10,turn1=8.55,turn2=8.95,end=9.45)
COIL=np.array([.20,-2.72,.775]);POST=np.array([0,-2.89,.885])            # where the coil lies while he rows, on the little foredeck; the bitt on it, where the rope is made fast (its cross-bar is at .93)
LEAD=np.array([-.12,-3.22,1.05])                                         # the rope comes in over the rail here, close beside the stem
def pull_hand(i,q):
    """the i-th pull: he takes hold far forward and draws to his ribs"""
    sg=1 if q=='l' else -1;return np.array([-.13+sg*.02,-2.86,1.09]),np.array([sg*.17-.03,-2.36,.84])
def throw():
    B=Body();st={'l':[],'r':[]};hd={'l':[],'r':[]};he={'l':[],'r':[]};SEAT=gz.seat_z(1);m=M;z0=dict(side=0.,sside=0.)
    # round on his seat and up (as he does before he climbs out on a beach)
    for a,ya,hy,le,ti,lk in((0,180,.056,2,10,(0,3.2,.5)),(.15,176,.05,-4,8,(.6,3.,.4)),(.45,100,.02,-9,6,(2.5,-.4,.4)),(.80,12,-.03,2,10,(.2,-3.,.3)),(1.0,0,-.06,22,20,(.1,-3.,.0))): B.put(a,hip=(0,hy,SEAT+.095),yaw=ya,lean=le,tilt=ti,tw=0.,look=lk,**z0)
    F0={'l':(-.155,.60,FL),'r':(.155,.60,FL)}
    st['l']+=[(.10,.62,(.13,-.34,FL),0,.16,0)];st['r']+=[(.34,.86,(-.13,-.30,FL),0,.14,0)]
    for q,sg in(('l',1),('r',-1)): hd[q]+=[(-.01,'c',(sg*.16,-.38,-.22),(sg*-1,0,0),.5),(.25,'w',(sg*-.30,.12,SEAT+.03),(0,-1,0),.9),(.45,'c',(sg*.26,-.12,-.42),(0,-1,0),.8),(.9,'c',(sg*.20,-.30,-.40),(0,-1,.2),.7)]
    # two steps to the front seat and over it
    st['r']+=[(1.02,1.30,(-.12,-1.02,FL),2,.05,0),(1.52,1.98,(-.17,-1.80,FL),-14,.54,0)];st['l']+=[(1.26,1.70,(.13,-1.84,FL),4,.54,0),(1.98,2.28,(.12,-2.12,FL),2,.05,0)]
    for a,x,y,h,le,ti,lk in((1.30,-.02,-.62,.87,14,10,(.05,-3.,0)),(1.55,-.05,-1.05,.90,10,10,(.05,-2.8,-.1)),(1.85,.02,-1.50,.92,9,12,(.05,-2.5,-.1)),(m['over']+.12,.0,-1.92,.87,12,14,(.04,-2.5,-.1))): B.put(a,hip=(x,y,FL+h),yaw=0,lean=le,tilt=ti,tw=0.,look=lk,**z0)
    hd['l']+=[(1.45,'c',(.32,-.14,-.36),(0,-1,.2),.7)];hd['r']+=[(1.45,'c',(-.32,-.16,-.36),(0,-1,.2),.7)]
    # bends, takes the coil off the foredeck, up with it
    B.put(m['take'],hip=(.02,-2.08,FL+.84),yaw=-3,lean=30,tilt=24,tw=0.,look=tuple(COIL),**z0)
    B.put(m['ready'],hip=(-.02,-1.94,FL+.89),yaw=-4,lean=8,tilt=8,tw=-4,look=(-.4,-7,.8),**z0)
    hd['l']+=[(m['take']-.08,'w',COIL+[.11,.03,.05],(0,-1,.1),.5),(m['take']+.06,'w',COIL+[.11,.03,.03],(0,-1,.1),0.),(m['ready'],'c',(.19,-.34,-.28),(-.5,-1,.1),0.)]
    hd['r']+=[(m['take']-.04,'w',COIL+[-.11,-.02,.05],(0,-1,.1),.5),(m['take']+.08,'w',COIL+[-.11,-.02,.03],(0,-1,.1),0.),(m['ready'],'c',(-.22,-.30,-.42),(0,-1,.1),0.)]
    # two easy swings of his right arm, from behind his hip, and the toss
    W=lambda t,hy,h,ya,le,ti,tw,ss: B.put(t,hip=(-.02,hy,FL+h),yaw=ya,lean=le,tilt=ti,tw=tw,side=0.,sside=ss,look=(-.1,-7,.7))
    W(m['back1'],-1.90,.875,-12,8,6,-14,-3);W(m['fore1'],-1.98,.885,-4,7,4,4,0);W(m['back2'],-1.84,.855,-18,10,8,-22,-5);W(m['go'],-2.06,.895,4,9,5,12,2);W(m['go']+.32,-2.10,.90,6,8,3,14,2);W(m['lands'],-2.06,.89,2,6,6,4,0)
    he['r']+=[(m['back2'],0.),(m['go'],16.),(m['go']+.3,26.),(m['lands'],4.),(m['lands']+.2,0.)];he['l']+=[(m['back1'],0.),(m['back2'],8.),(m['go']-.1,0.)]
    hd['r']+=[(m['back1'],'c',(-.30,.12,-.50),(0,-1,.0),0.),(m['fore1'],'c',(-.18,-.46,-.32),(0,-.5,.8),0.),(m['back2'],'c',(-.33,.24,-.44),(0,-1,-.2),0.),(m['back2']+.20,'c',(-.24,-.14,-.52),(0,-1,.2),0.),(m['go'],'c',(-.13,-.60,-.02),(0,-.4,1),.1),(m['go']+.07,'c',(-.12,-.58,.08),(0,-.4,1),.9),(m['go']+.32,'c',(-.12,-.52,.10),(0,-.5,1),.8),(m['lands'],'c',(-.18,-.42,-.22),(-.1,-1,.4),.6)]
    hd['l']+=[(m['back2'],'c',(.20,-.32,-.30),(-.5,-1,.1),0.),(m['go'],'c',(.16,-.40,-.18),(-.4,-1,.2),.0),(m['go']+.12,'c',(.15,-.42,-.14),(-.4,-1,.2),.45),(m['lands'],'c',(.16,-.38,-.22),(-.4,-1,.2),.35)]
    # hand over hand: the right takes hold first
    P=m['pull'];g=m['grip'];hd['r']+=[]
    for i in range(m['pulls']):
        q='rl'[i%2];a,b=pull_hand(i,q);t=g+i*P*.96;hd[q]+=[(t-.10,'w',a+[0,0,.05],(0,-1,.1),.5),(t,'w',a,(0,-1,.05),0.),(t+P*.95,'w',b,(0,-1,.1),0.)]
        if i<m['pulls']-1: hd[q]+=[(t+P*1.12,'w',b+[0,.04,.0],(0,-1,.1),.5)]
        sg=1 if q=='l' else -1
        W(t,-2.16,.865,0,20,10,sg*12,0);W(t+P*.62,-2.00,.85,0,-1,4,-sg*8,0)
    hd['l']+=[(m['grip']-.02,'w',COIL+[.02,.13,.075],(-.5,-1,.1),.1),(m['grip']+.10,'w',COIL+[.02,.12,.09],(-.4,-1,.1),.5)]   # he lays what is left of the coil down on the foredeck
    # a step to the stem; two turns round it and one tug
    st['r']+=[(m['fast']-.10,m['fast']+.22,(-.13,-2.08,FL),-6,.05,0)];f=m['fast'];st['l']+=[(f-.32,f-.04,(.11,-2.32,FL),2,.05,0)]
    for t,le,ti,tw in((f+.12,20,16,0),(m['turn1'],24,19,6),(m['turn2'],24,19,-6),(m['turn2']+.22,16,14,0),(m['end'],6,8,0)): B.put(t,hip=(0,-2.20 if t<m['end'] else -2.12,FL+(.86 if t<m['end'] else .90)),yaw=0,lean=le,tilt=ti,tw=tw,side=0.,sside=0.,look=(0,-2.95,.9) if t<m['end'] else (-.6,-6,1.2))
    def round_(a,ph,r=.10): return lambda t:POST+np.array([r*np.sin(ph+2*np.pi*np.clip((t-a)/.8,0,1)),.05+r*.8*np.cos(ph+2*np.pi*np.clip((t-a)/.8,0,1)),.02])
    hd['r']+=[(f+.02,'w',POST+[-.12,.12,.03],(0,-1,.1),0.),(m['turn1'],'w',POST+[.10,-.02,.04],(.3,-1,.1),0.),(m['turn1']+.16,'w',POST+[.10,.12,.03],(.3,-1,.1),0.),(m['turn2'],'w',POST+[-.12,.02,.0],(-.3,-1,.1),0.),(m['turn2']+.22,'w',POST+[-.14,.26,-.02],(-.2,-1,.1),0.),(m['turn2']+.32,'w',POST+[-.15,.27,-.02],(-.2,-1,.1),.6),(m['end'],'c',(-.25,-.12,-.46),(0,-1,.2),.6)]
    hd['l']+=[(f+.10,'w',POST+[.10,.16,.0],(0,-1,.1),.2),(m['turn1'],'w',POST+[-.08,.14,-.06],(.2,-1,.1),.2),(m['turn2'],'w',POST+[.12,.14,-.03],(-.2,-1,.1),.0),(m['turn2']+.24,'w',POST+[.14,.24,-.03],(-.2,-1,.1),0.),(m['turn2']+.34,'w',POST+[.15,.25,-.03],(-.2,-1,.1),.6),(m['end'],'c',(.25,-.12,-.46),(0,-1,.2),.6)]
    return finish('man',B,st,hd,he,F0,180,0,m['end'])
