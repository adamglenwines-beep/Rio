"""He lays his oars in, and backwards: he puts them out. Both oars at once, his left a moment after the right: he presses the handles down so that the
blades come up, lifts them off the pins, lets them swing forward over the water while his hands slide up the loom to where an oar can be carried, brings
them in over the rail and lays them on the seats; then his hands go to his thighs. Seconds from the pose he rests at when rowing. The boat's own space."""
from fig import *
import gozzo as gz
from cast import SIT,END,OARS,feet,FPS,FL
LAID=dict(H=np.array([.67,1.28,.508]),d=unit([-.055,-1,-.056]))            # further out than pack.py lays them, clear of the crate and the child (this is the one on the +x side; the other is its mirror)
H0,D0=np.array([.086,.531,.743]),unit([.986,.041,-.163]);LEN=3.8;DOWN_=1.98;LATE=.10
import row as _r
_k=_r.stroke(39/56);H0,D0=_r.oar_line(1,_k['ang'],_k['zb'])
al0=np.degrees(np.arctan2(-D0[1],D0[0]));al1=np.degrees(np.arctan2(-LAID['d'][1],LAID['d'][0]));h0=H0+D0*_r.GR;K1=.73;h1=LAID['H']+LAID['d']*K1
_al=curve([(0,al0),(.12,al0),(.40,2.),(.80,38.),(1.20,71.),(1.55,84.),(DOWN_-.12,al1),(DOWN_,al1)])
_kk=curve([(0,_r.GR),(.35,.085),(.80,.34),(1.20,.56),(1.60,K1),(DOWN_,K1)])
_h=curve([(0,h0),(.10,h0),(.36,(.185,.560,.672)),(.62,(.34,.62,.715)),(.90,(.53,.645,.760)),(1.25,(.675,.60,.760)),(1.55,(.665,.57,.715)),(DOWN_,h1)])
_up=curve([(0,0.),(.36,0.),(.60,.14),(1.30,.13),(1.6,.10),(DOWN_,.06)])                                    # how far the loom is carried over the rail
_ro=curve([(0,0),(.40,0.),(1.25,90.),(DOWN_,90.)])                                                      # the blade turns flat
TH0=_r.thole(1)
def rail(y): return float(gz.P(y/3.3,1.)[0])-.04
def crossing(p,d2):
    """how far from the hand (in plan) the loom passes over the rail; None: it lies all inside"""
    r=np.linspace(0,LEN,381);q=p[:2]+r[:,None]*d2;x=np.array([rail(np.clip(y,-3.2,3.2)) for y in q[:,1]]);o=np.where(q[:,0]>x)[0];return None if not len(o) else r[o[0]]
def _z(w):
    a=np.radians(float(_al(w)));d2=np.array([np.cos(a),-np.sin(a)]);p=_h(w);r=crossing(p,d2);ln=LEN-float(_kk(w));
    if r is None or r>ln*.985: return None,d2,p,ln
    y=p[1]+d2[1]*r;zc=(TH0[2]+(p[0]+d2[0]*r-TH0[0])*D0[2]/D0[0] if w<.36 else gz.sheer(y/3.3)+.050)+float(_up(w));v=smooth((w-.36)/.2) if w<.56 else 1.
    if w>=.36: zc=zc*v+(1-v)*TH0[2]
    return p[2]+(zc-p[2])/r*ln,d2,p,ln                                              # the height of the blade's end, so that the loom lies over the rail
def smooth(u): u=np.clip(u,0,1);return u*u*(3-2*u)
_W=np.arange(0,DOWN_+1e-6,1/96);_T=[_z(w)[0] for w in _W];_i=next((i for i,q in enumerate(_T) if q is None),len(_T)-1);_i=max(i for i in range(len(_T)) if _T[i] is not None)
zl=(LAID['H']+LAID['d']*LEN)[2];WC=_W[_i];_T=[q if q is not None else np.nan for q in _T]
for i in range(_i+1,len(_T)): _T[i]=zl+(_T[_i]-zl)*(1-smooth((_W[i]-WC)/(DOWN_-WC)))
from scipy.ndimage import gaussian_filter1d as _g
_T=np.array(_T);_s=_g(_T,4,mode='nearest');_e=smooth(np.minimum(_W/.12,(DOWN_-_W)/.12));_T=_T*(1-_e)+_s*_e;_tip=curve(list(zip(_W,_T)))
def oar(w,side):
    """where the handle's end is, which way the oar points, which way the blade is broad, and the hold on it; side 1 = the oar over +x"""
    w=np.clip(w-(LATE if side<0 else 0),0,DOWN_);a=np.radians(float(_al(w)));p=np.array(_h(w));k=float(_kk(w));ln=LEN-k;zt=float(_tip(w));dz=zt-p[2]
    d=np.array([np.cos(a)*np.sqrt(max(0,1-(dz/ln)**2)),-np.sin(a)*np.sqrt(max(0,1-(dz/ln)**2)),dz/ln]);H=p-d*k
    s=unit(np.cross([0,0,1.],d));up=np.cross(d,s);b=np.radians(float(_ro(w)));W=up*np.cos(b)-s*np.sin(b)
    m=np.array([side,1,1.]);return H*m,d*m,W*m,p*m,k
def rad(k): return np.interp(k,[0,.16,.30,1.],[.0185,.0185,.028,.0315])
def body(w):
    f=lambda K:float(curve(K)(w));L,T=SIT['lean'],SIT['tilt']
    return dict(hip=(0,.056,.50),yaw=180,lean=f([(0,L),(.3,L+3),(.9,L+15),(1.3,L+15),(1.95,L+21),(2.45,L),(OARS,L)]),tilt=f([(0,T),(.3,T+3),(.9,T+11),(1.3,T+10),(1.95,T+20),(2.45,T),(OARS,T)]),
                side=0,sside=0,tw=f([(0,0),(.9,-4),(1.5,4),(2.2,0)]),look=curve([(0,(0,3.2,.5)),(.6,(.9,1.6,.4)),(1.2,(1.0,.4,.4)),(1.8,(.7,.3,.3)),(2.3,(0,2.8,.4)),(OARS,(0,3.2,.5))])(w))
THIGH=lambda sg:np.array([sg*.135,.36,.475])
def pose(f,w):
    """f: the figure (fig.Fig); w: seconds since he began to lay them in"""
    B=body(w);f.body(B['hip'],B['yaw'],B['lean'],B['side'],B['tilt'],B['sside'],B['tw'],B['look']);F=feet();out={}
    for q in 'lr': out['foot_'+q]=f.foot(q,F[q](0.),FL)
    for q,s in (('l',-1),('r',1)):
        H,d,W,p,k=oar(w,s);wl=w-(LATE if s<0 else 0);u=smooth((wl-DOWN_)/(OARS-LATE-DOWN_));op=np.interp(wl,[DOWN_,DOWN_+.10,DOWN_+.25,OARS-LATE],[0,.8,.7,0]);up=np.array([0,0,.05*np.sin(np.pi*u)])
        th=THIGH(s);c=p*(1-u)+th*u+up;ax=unit(-d*(1-u)+np.array([-s,0,0])*u);f.hand(q,c,ax,float(op),r=float(rad(k)*(1-u)+.016*u),mina=52.);out[q]=(f.held.copy(),f.axis.copy(),float(op))
    out['miss']=dict(f.miss);return f.snap(),out
if __name__=='__main__':
    print('crosses the rail until',WC,'tip then',_T[_i]);print('SIT',SIT)
    for w in np.arange(0,2.01,.2): H,d,W,p,k=oar(w,1);print('%.1f H %s hand %s k %.2f d %s tip %s'%(w,H.round(2),p.round(2),k,d.round(2),(H+d*3.8).round(2)))
