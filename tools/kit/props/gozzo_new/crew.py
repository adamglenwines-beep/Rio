import sys;sys.path.insert(0,'/home/claude/w');sys.path.insert(0,'/home/claude/g')
from pose import *
import gozzo as gz
RZ=lambda a:axr([0,0,1],a)
def oar_place(sd,yh,zblade,xh=.17):
    """an oar through its rope: where the hand holds it, and its line. sd +1 = the boat's +x side"""
    s=gz.THOLES[1]/3.3;p=gz.P(s,1.);T=np.array([sd*(p[0]-.030),gz.THOLES[1]+.052,p[2]+.046+.016+.036]);LEN=3.60;IN=.95;GR=.075
    # line from grip to thole: choose the hand's height so that the middle of the blade is at zblade
    a=np.array([sd*xh,yh]);h=T[:2]-a;hl=np.linalg.norm(h);sl=(zblade-T[2])/(LEN-IN-.32);dirh=h/hl;d=np.array([dirh[0],dirh[1],sl]);d/=np.linalg.norm(d);start=T-d*IN;grip=start+d*GR;return start,d,grip
def rower(ph='pull'):
    A=dict(pull=dict(lean=3,tilt=14,yh=.58,zb=-.05),catch=dict(lean=12,tilt=22,yh=.78,zb=-.02),finish=dict(lean=-12,tilt=-4,yh=.40,zb=-.10))[ph]
    s,w=gz.SEATS[1];seat=np.array([0,s*3.3-.02,gz.seat_z(1)]);ps=Poser('man');R=RZ(np.pi);inv=lambda p:R.T@(np.asarray(p,float)-seat)   # boat -> his own space (he faces the stern)
    ps.setup((0,.03,.098),A['lean'],A['tilt'],0,-6,(4,6),(4,0))
    fz=gz.FLOOR-seat[2]
    for sd,sg in(('l',1),('r',-1)): ps.leg(sd,(sg*.155,-.60,fz+.105),(sg*.22,-.5,1.),22,sg*6)
    oars=[]
    for sd,sg in(('l',1),('r',-1)):
        bs=-sg                                                  # his left hand is on the boat's -x side
        st,d,gr=oar_place(bs,A['yh'],A['zb']);oars.append((st,d,bs));g=inv(gr);ax=R.T@d        # ax points outwards along the oar
        ps.arm(sd,g,(-.10*sg,-1,-.38),-ax,(sg*.38,.30,-1.),(70,82,40))
        print(' ',sd,'twist',round(ps.tw))
    L=dress(ps)
    for g in L: g['V']=(R@g['V'].T).T+seat
    return L,oars
def boy():
    k=.76;s,w=gz.SEATS[2];seat=np.array([.24,s*3.3-.02,gz.seat_z(2)]);R=RZ(np.radians(-10));ps=Poser('boy');inv=lambda p:R.T@(np.asarray(p,float)-seat)/k
    ps.setup((0,.02,.100),6,16,-6,-8,(6,-8),(0,0))
    for sd,sg in(('l',1),('r',-1)): ps.leg(sd,(sg*(.12 if sg>0 else .10),-.50 if sg>0 else -.43,-.36 if sg>0 else -.375),(sg*.25,-1,.8),-14 if sg>0 else -22,sg*8)
    # his right hand on the edge of the seat, his left on his knee
    P=ps.pos();kn=P['calf_l'];ps.arm('l',kn+[.0,.075,.085],(-.30,-1,-.35),(-1,.25,.1),(.8,.55,-.4),(14,18,14),(.075,.020),(8,8))
    ps.arm('r',(-.29,.03,.012),(-.45,-.9,-.10),(1,-.45,0),(-.6,1,.2),(18,20,12),(.075,.022),(8,8))
    L=dress(ps)
    for g in L: g['V']=(R@(g['V']*k).T).T+seat
    return L
if __name__=='__main__':
    ph=sys.argv[1] if len(sys.argv)>1 else 'pull';reset();L,o=rower(ph);pickle.dump(dict(man=L,oars=o,boy=boy()),open('/home/claude/g/crew.pkl','wb'))
