"""The man, posed in the boat's own space (z up, bow at -Y, metres), from a few channels that are plain curves in time.
Facing: yaw 0 = to the bow (-Y), 90 = over the +X side, 180 = to the stern. In his own frame x = his left, -y = in front, z = up."""
import shop
from pose import *
from scipy.interpolate import PchipInterpolator as PC
from scipy.spatial.transform import Rotation as Ro
R=np.radians
def rz(a): return axr([0,0,1],R(a))
def curve(K):
    K=sorted(K,key=lambda k:k[0]);t=np.array([k[0] for k in K],float);v=np.array([k[1] for k in K],float)
    if len(t)==1: return lambda x:v[0]
    p=PC(t,v,axis=0);return lambda x:p(np.clip(x,t[0],t[-1]))
def ramp(x,a,b): u=np.clip((x-a)/(b-a),0,1);return u*u*u*(u*(u*6-15)+10)
class Foot:
    """a foot on the floor: where its ball is, which way it points; it only moves in a step. steps: (from, to, (x,y), yaw, lift)"""
    def __init__(s,floor,at,yaw,steps,heel,toe): s.f=floor;s.at=np.array(at,float);s.yaw=yaw;s.st=sorted(steps);s.heel=heel;s.toe=toe
    def __call__(s,t):
        p=s.at.copy();y=s.yaw;z=0.;w=1.;pit=0.
        for a,b,q,yy,h in s.st:
            if t<=a: break
            u=ramp(t,a,b);p=p+(np.array(q)-p)*u;y=y+(yy-y)*u;v=np.clip((t-a)/(b-a),0,1);z=h*np.sin(np.pi*v)**1.2 if v<1 else 0.;w=1. if v>=1 else 0.
            pit=18*np.sin(2*np.pi*v) if v<1 and h>0 else 0.
        return p,y,z,max(0.,float(s.heel(t))+max(0,pit)),max(0.,float(s.toe(t))+max(0,-pit)*.7),w
class Fig(Poser):
    def __init__(s): super().__init__('man');s.miss={}
    def limb(s,a,b,c,target,pole,rest):
        J=s.J;p=s.pos()[a];l=np.linalg.norm(J[b]-J[a])+np.linalg.norm(J[c]-J[b]);d=np.linalg.norm(np.asarray(target,float)-p)
        s.miss[a]=max(0.,d-l*.997);t0=np.asarray(target,float)
        if d>l*.996: target=p+(t0-p)*(l*.996/d)
        s.slip=t0-np.asarray(target,float)
        return super().limb(a,b,c,target,pole,rest)
    def body(s,hip,yaw,lean,side,tilt,sside,tw,look,nod=0.):
        """hip = middle of the hip joints; lean, side = of the pelvis (forward, to his left); tilt, sside, tw = what the back adds up to the shoulders"""
        J=s.J;X=[1,0,0];Y=[0,1,0];Q={b:np.eye(3) for b in BN};mk=lambda k:rz(yaw+tw*k)@axr(Y,R(side+sside*k))@axr(X,R(lean+tilt*k))
        Q['pelvis']=mk(0)
        for i,b in enumerate(('spine_01','spine_02','spine_03')): Q[b]=mk((i+1)/3)
        s.Q=Q;s.follow();h=(J['thigh_l']+J['thigh_r'])/2;s.off=np.array(hip,float)-(J['pelvis']+Q['pelvis']@(h-J['pelvis']))
        C=Q['spine_03'];e=s.pos()['head']+C@np.array([0,-.08,.05]);d=C.T@unit(np.asarray(look,float)-e)          # where he looks, seen from his chest
        a=np.clip(np.degrees(np.arctan2(d[0],-d[1])),-72,72);b=np.clip(np.degrees(np.arcsin(np.clip(d[2],-1,1))),-55,40)-nod
        t=lambda k:C@rz(a*k)@axr(X,R(-b*k));s.Q['neck_01']=t(.42);s.Q['head']=t(.88)
        P=s.pos();s.C=C;s.O=(P['upperarm_l']+P['upperarm_r'])/2;s.shr={q:P['upperarm_'+q].copy() for q in 'lr'}
    def foot(s,sd,st,floor,knee=0.):
        J=s.J;p,yaw,z,heel,toe,_=st;ba=J['ball_'+sd];an=J['foot_'+sd];hl=np.array([ba[0],.055,0.]);b0=np.array([ba[0],ba[1],0.]);M=rz(yaw)
        F=axr([1,0,0],R(heel-toe));piv=b0 if heel>=toe else hl;ank=np.array([p[0],p[1],floor+z])+M@(piv-b0+F@(an-piv))
        sg=1 if sd=='l' else -1;fw=M@np.array([sg*(.10+knee),-1,0.]);s.limb('thigh_'+sd,'calf_'+sd,'foot_'+sd,ank,fw+np.array([0,0,.35]),(0,-1,0))
        s.Q['foot_'+sd]=M@F;s.Q['ball_'+sd]=M@axr([1,0,0],R(-toe));return ank
    def hand(s,sd,c,ax,open_=0.,r=.016,pole=None,mina=52.,roll=0.,elbow=(.62,.55,-.75)):
        """close (open_=0; 1 = open, 2 = flat) the hand round a cord or a bundle of net at c; ax = along it, to the thumb's side"""
        J=s.J;sg=1 if sd=='l' else -1;c=np.asarray(c,float);ax=unit(ax);cl='clavicle_'+sd;ua='upperarm_'+sd
        # the shoulder goes with a long reach
        s.Q[cl]=s.C.copy();pc=s.pos();v0=s.C@(J[ua]-J[cl]);v1=c-pc[cl];L=np.linalg.norm(J['lowerarm_'+sd]-J[ua])+np.linalg.norm(J['hand_'+sd]-J['lowerarm_'+sd])+.09
        far=np.clip((np.linalg.norm(c-pc[ua])/L-.72)/.33,0,1);far=far*far*(3-2*far);rv=Ro.from_matrix(rotab(v0,v1)).as_rotvec();n=np.linalg.norm(rv);up=np.clip((s.C.T@unit(v1))[2],0,1)
        s.Q[cl]=Ro.from_rotvec(rv/n*min(n,R(24)*far+R(16)*up)).as_matrix()@s.Q[cl] if n>1e-6 else s.Q[cl]
        for b in BN:
            if b.endswith('_'+sd) and any(k in b for k in('upperarm','lowerarm','hand','index','middle','ring','pinky','thumb')): s.Q[b]=s.Q[cl]
        fo=unit(c-s.pos()[ua]);fo=fo if pole is None else unit(fo+0*fo)
        for _ in range(3):                                  # the cord lies askew in the fist rather than bend the wrist too far
            g=np.degrees(np.arccos(np.clip(fo@ax,-1,1)));a2=ax
            if g<mina or g>180-mina:
                k=unit(np.cross(fo,ax)+1e-6);want=mina if g<90 else 180-mina;a2=axr(k,R(want-g))@ax
            dl=s.C.T@unit(c-s.pos()[ua]);up_=np.clip(-(dl@unit(np.array([sg*.62,.55,-.75])))-.35,0,1)/.65;pl=s.C@np.array([sg*(elbow[0]+1.0*up_),elbow[1]*(1-up_),elbow[2]]) if pole is None else s.C@np.asarray(pole,float)
            s.grip(sd,c,a2,r,pl,roll=roll,it=5);fo=unit(s.Q['lowerarm_'+sd]@(J['hand_'+sd]-J['lowerarm_'+sd]))
        s.axis=a2;s.held=c-s.slip                            # what his hand really gets to
        if open_>0:
            H=s.Q['hand_'+sd];d=H@unit(J['middle_01_'+sd]-J['hand_'+sd]);u=H@unit(J['index_01_'+sd]-J['pinky_01_'+sd]);n0=np.cross(d,u);th=s.pos();n0*=np.sign((H@(J['thumb_02_'+sd]-J['index_01_'+sd]))@n0) or 1;a=unit(np.cross(d,n0));o=min(1.,open_)
            for j,x in enumerate(('index','middle','ring','pinky')):
                t=0
                for k,cu in enumerate((12+3*j,16,10)): t+=cu*(1-min(1.,max(0.,open_-1.))*1.15);b=f'{x}_0{k+1}_{sd}';q=axr(a,R(t))@axr(n0,R((1.5-j)*4)*(-sg))@H;s.Q[b]=slerp(q@s.Q[b].T,o)@s.Q[b]
            for k in(1,2,3): b=f'thumb_0{k}_{sd}';q=axr(a,R(6*k))@H;s.Q[b]=slerp(q@s.Q[b].T,o)@s.Q[b]
    def snap(s): return {b:s.Q[b].copy() for b in BN},s.off.copy()
class Hand:
    """keys (t, frame, place, along, open): frame 'w' = the boat, 'c' = his chest. Both ways of going from key to key are worked out; `w` keys lead near themselves"""
    def __init__(s,keys): s.K=sorted(keys,key=lambda k:k[0])
    def solve(s,chest):
        """chest(t) -> (C, O)"""
        W=[];Cc=[]
        for t,f,p,a,o in s.K:
            C,O=chest(t);p=np.array(p,float);a=unit(a)
            if f=='w': W.append((p,a));Cc.append((C.T@(p-O),C.T@a))
            else: W.append((O+C@p,C@a));Cc.append((p,a))
        t=[k[0] for k in s.K];mk=lambda L,i:PC(t,np.array([x[i] for x in L]),axis=0);s.w=(mk(W,0),mk(W,1));s.c=(mk(Cc,0),mk(Cc,1));s.m=PC(t,[1. if k[1]=='w' else 0. for k in s.K]);s.o=PC(t,[k[4] for k in s.K]);s.chest=chest;s.t0,s.t1=t[0],t[-1]
    def __call__(s,t,C,O):
        t=np.clip(t,s.t0,s.t1);m=float(s.m(t));p=m*s.w[0](t)+(1-m)*(O+C@s.c[0](t));a=unit(m*unit(s.w[1](t))+(1-m)*(C@unit(s.c[1](t))));return p,a,float(np.clip(s.o(t),0,2))
class Bare:
    """the light model without cloth, for quick films"""
    def __init__(s,B):
        L=pickle.load(open(f'{shop.S}w/man_low.pkl','rb'))['L'];L=sorted(L,key=lambda g:g['name'] in('shirt','neck'));s.B=B;col=dict(shirt=(190,200,205),trousers=(150,90,60),head=(130,160,205),hands=(130,160,205),cap=(60,60,150),hair=(30,30,40));s.V=[];s.W=[];s.T=[];s.C=[];o=0
        for g in L:
            c=next((v for k,v in col.items() if k in g['name']),(190,200,205) if g['name'][0]=='s' and 'cuff' in g['name'] or g['name'] in('neck',) else (150,90,60) if 'cuff' in g['name'] or g['name']=='waist' else (40,50,70));W=g['W']/g['W'].sum(1,keepdims=True)
            t=[[f[0],f[i],f[i+1]] for f in g['F'] for i in range(1,len(f)-1)];s.V.append(g['V']);s.W.append(W);s.T.append(np.array(t)+o);o+=len(g['V']);s.C.append(np.tile(c,(len(t),1)))
        s.V,s.W,s.T,s.C=map(np.concatenate,(s.V,s.W,s.T,s.C))
    def __call__(s,q,off): return s.B.skin(s.B.mats(q,s.B.J,off),s.V,s.W)
