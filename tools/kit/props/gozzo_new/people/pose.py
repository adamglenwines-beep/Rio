import sys,pickle;from xp import *;import body as bd
from scipy.spatial import cKDTree
def frame2(d,u):
    d=np.asarray(d,float);u=np.asarray(u,float);d=d/np.linalg.norm(d);u=u-d*(u@d);u/=np.linalg.norm(u);return np.stack([d,u,np.cross(d,u)],1)
def unit(v): v=np.asarray(v,float);return v/np.linalg.norm(v)
def slerp(Q,u):
    """part of a turn"""
    from scipy.spatial.transform import Rotation as R;return R.from_rotvec(R.from_matrix(Q).as_rotvec()*u).as_matrix()
class Poser:
    def __init__(s,kind): s.kind=kind;s.B=getattr(bd,kind)();s.J=s.B.J;s.palm={}
    def setup(s,hip,lean,tilt,twist=0.,neck=0.,head=(0,0),clav=(0,0)):
        """hip = where the middle of the two hip joints goes; lean of the pelvis and more in the back (degrees, + forward)"""
        J=s.J;X=[1,0,0];Q={b:np.eye(3) for b in BN};r=np.radians;tw=lambda k:axr([0,0,1],r(twist*k))
        Q['pelvis']=axr(X,r(lean));
        for i,b in enumerate(('spine_01','spine_02','spine_03')): Q[b]=tw((i+1)/3)@axr(X,r(lean+tilt*(i+1)/3))
        Q['neck_01']=tw(1)@axr(X,r(lean+tilt+neck));Q['head']=axr([0,0,1],r(head[1]))@axr(X,r(head[0]))
        s.Q=Q;s.follow();h=(J['thigh_l']+J['thigh_r'])/2;s.off=np.array(hip,float)-(J['pelvis']+Q['pelvis']@(h-J['pelvis']));
        for sd,sg in(('l',1),('r',-1)): Q['clavicle_'+sd]=axr([0,0,1],r(sg*-clav[0]))@axr([0,1,0],r(sg*-clav[1]))@Q['spine_03']
    def follow(s):
        for b in BN:
            if any(k in b for k in('clavicle','upperarm','lowerarm','hand','index','middle','ring','pinky','thumb')): s.Q[b]=s.Q['spine_03']
    def pos(s): return s.B.mats(s.Q,s.J,s.off)[2]
    def limb(s,a,b,c,target,pole,rest):
        J=s.J;p=s.pos()[a];l1=np.linalg.norm(J[b]-J[a]);l2=np.linalg.norm(J[c]-J[b]);d=np.asarray(target,float)-p;L=np.linalg.norm(d);m=(l1+l2)*.997
        if L>m: print('  out of reach',a,round(L,3),round(m,3));d=d/L*m;L=m
        d=d/L;ca=(l1*l1+L*L-l2*l2)/(2*l1*L);h=l1*np.sqrt(max(0,1-ca*ca));pl=np.asarray(pole,float);pl=unit(pl-d*(pl@d));k=p+d*l1*ca+pl*h;e=p+d*L
        s.Q[a]=frame2(k-p,pl)@frame2(J[b]-J[a],rest).T;s.Q[b]=frame2(e-k,pl)@frame2(J[c]-J[b],rest).T;return e
    def leg(s,sd,ankle,pole,pitch=0,yaw=0):
        s.limb('thigh_'+sd,'calf_'+sd,'foot_'+sd,ankle,pole,(0,-1,0));R=axr([0,0,1],np.radians(yaw))@axr([1,0,0],np.radians(-pitch));s.Q['foot_'+sd]=R;s.Q['ball_'+sd]=R
    def arm(s,sd,grip,d,u,pole,curl=(62,75,45),hold=(.080,.024),thumb=(20,30)):
        """grip = middle of what the hand holds; d = where the knuckles point, u = the thumb's side"""
        J=s.J;f=lambda k:J[f'{k}_{sd}'];d0=f('middle_01')-f('hand');u0=f('index_01')-f('pinky_01');H=frame2(d,u)@frame2(d0,u0).T
        n0=np.cross(unit(d0),unit(u0));n0*=np.sign((f('thumb_02')-f('index_01'))@n0) or 1.;n=H@n0         # out of the palm
        wrist=np.asarray(grip,float)-unit(d)*hold[0]-n*hold[1];s.limb('upperarm_'+sd,'lowerarm_'+sd,'hand_'+sd,wrist,pole,(0,1,0))
        lo='lowerarm_'+sd;ax=unit(s.Q[lo]@(J['hand_'+sd]-J[lo]));from scipy.spatial.transform import Rotation as R;rv=R.from_matrix(H@s.Q[lo].T).as_quat();ang=2*np.arctan2(rv[:3]@ax,rv[3]);ang=(ang+np.pi)%(2*np.pi)-np.pi;s.tw=np.degrees(ang);s.Q[lo]=axr(ax,ang*.55)@s.Q[lo];s.Q['hand_'+sd]=H
        a=np.cross(unit(d),n)                                       # curls the fingers in to the palm
        for x in('index','middle','ring','pinky'):
            t=0
            for k,c in enumerate(curl): t+=c;s.Q[f'{x}_0{k+1}_{sd}']=axr(a,np.radians(t))@H
        for k,t in enumerate((thumb[0]*.5,thumb[0],thumb[0]+thumb[1])): s.Q[f'thumb_0{k+1}_{sd}']=axr(a,np.radians(t))@axr(unit(d),np.radians(0))@H
        return wrist
    def grip(s,sd,c,ax,r,pole,skin=.0085,palm=.013,reach=.088,roll=0.,flat=1.,it=7):
        """close the hand over a round handle: c = the middle of the hold, ax = along the handle to the thumb's side, r = its radius.
        The wrist stays in line with the forearm (as far as the handle allows), every finger is laid against the handle joint by joint, the thumb goes under."""
        J=s.J;f=lambda k:J[f'{k}_{sd}'];c=np.asarray(c,float);ax=unit(ax);d0=f('middle_01')-f('hand');u0=f('index_01')-f('pinky_01');u0=u0-unit(d0)*(u0@unit(d0));n0=np.cross(unit(d0),unit(u0));n0*=np.sign((f('thumb_02')-f('index_01'))@n0) or 1.
        hnd=np.sign(np.cross(unit(d0),unit(u0))@n0);sh=s.pos()['upperarm_'+sd];fore=unit(c-sh)
        for _ in range(it):
            d=unit(fore-ax*(fore@ax));d=axr(ax,np.radians(roll))@d;n=np.cross(d,ax)*hnd;H=np.stack([d,ax,np.cross(d,ax)],1)@np.stack([unit(d0),unit(u0),np.cross(unit(d0),unit(u0))],1).T
            mid=H@((f('index_01')+f('middle_01')+f('ring_01')+f('pinky_01'))/4-f('hand'))                 # knuckles from the wrist
            wrist=c-n*(r+palm)-d*(reach-.012)-ax*(mid@ax);e=s.limb('upperarm_'+sd,'lowerarm_'+sd,'hand_'+sd,wrist,pole,(0,1,0));fore=unit(s.Q['lowerarm_'+sd]@(f('hand')-f('lowerarm')))
        lo='lowerarm_'+sd;from scipy.spatial.transform import Rotation as R;rv=R.from_matrix(H@s.Q[lo].T).as_quat();ang=2*np.arctan2(rv[:3]@fore,rv[3]);ang=(ang+np.pi)%(2*np.pi)-np.pi;s.bend=np.degrees(np.arccos(np.clip(fore@d,-1,1)));s.tw=np.degrees(ang)
        s.Q[lo]=axr(fore,ang*.55)@s.Q[lo];s.Q['hand_'+sd]=H;Rg=r+skin;turn=np.cross(d,n)                    # fingers turn from d towards the palm
        def lay(b,nx,sense,slant=0.,k=1.):
            p=s.pos()[b];v=c-p;v=v-ax*(v@ax);D=np.linalg.norm(v);v/=D;g=np.arcsin(min(1.,Rg*k/D));t=axr(turn,-sense*g)@v;t=unit(t+ax*slant);rd=(J[nx] if nx else s.B.T[b])-J[b];s.Q[b]=frame2(t,ax)@frame2(rd,u0).T
        for x in('index','middle','ring','pinky'):
            for k in(1,2,3): lay(f'{x}_0{k}_{sd}',f'{x}_0{k+1}_{sd}' if k<3 else None,1.,0.,.94 if x=='pinky' else 1.)
        s.Q[f'thumb_01_{sd}']=axr(d,np.radians(s.TH[0])*hnd)@axr(turn,np.radians(s.TH[1]))@H
        for b in(f'thumb_02_{sd}',f'thumb_03_{sd}'): s.Q[b]=s.Q[f'thumb_01_{sd}']
        for k,sl in((2,s.TH[2]),(3,s.TH[3])): lay(f'thumb_0{k}_{sd}',f'thumb_03_{sd}' if k==2 else None,-1.,sl)
    TH=(28,18,.55,.25)
    def full(s): return s.B.mats(s.Q,s.J,s.off)
def dress(ps,n=46,hold=26,log=True):
    """let the clothes fall into the pose; returns the light model's points and triangles, in the pose"""
    kind=ps.kind;B=ps.B;P=pickle.load(open(f'/home/claude/w/{kind}.pkl','rb'));I=P.pop('_info');P.pop('_skirt',None);D=pickle.load(open(f'/home/claude/w/{kind}_low.pkl','rb'));Lw=D['L']
    Vb,Fb=compact(B.V,[F[i] for i in bodyfaces]);Vd,Fd=subdiv(Vb,Fb,1);from parts import collider;Wd=weights(B,Vd);Cd,_=collider(Vd,Fd,Wd,sm=30)
    def mid(u):
        u=u*u*(3-2*u);Q={b:slerp(ps.Q[b],u) for b in BN};return B.mats(Q,B.J,ps.off*u)
    delta={};sim={}
    for g,bend in(('trousers',1.0e-6),('shirt',2.5e-6)):
        p=P[g];V=p['V'];Fc=tri(p['F']);R=V.copy();c_=V.mean(0);R=c_+(V-c_)*1.012;pin=np.zeros(len(V));hem=[]
        if g=='shirt': zt=V[:,2].max();R[:,2]=zt+(R[:,2]-zt)*1.07
        for l in [l for l in loops(Fc) if len(l)>20]:
            m=V[l].mean(0)
            if g=='trousers': pin[l]=.35 if m[2]<.6 else 1
            elif m[2]<I['WAIST']+.05: pin[l]=.8;hem=l
            elif abs(m[0])>.1: pin[l]=.55
            else: pin[l]=1
        path=[];c=Cloth(V,Fc,R,pin,bend=bend,selfd=.006,thick=.005 if g=='trousers' else .010,fric=.5,damp=2.5);C0=None
        for i in range(n+hold):
            u=min(1.,(i+1)/n);Pm=mid(u);C=B.skin(Pm,Cd,Wd);N=normals(C,Fd)
            if g=='shirt':                              # the shirt hangs over the trousers
                tq,tn=tpath[i];C=np.vstack([C[up],tq[tm]]);N=np.vstack([N[up],tn[tm]])
            T_=B.skin(Pm,V,p['W'])
            if len(hem):                                # its edge comes down over the waistband
                Rp=Pm[0][BI['pelvis']];ax_=Rp@np.array([0,0,1.]);q_=T_[hem];rd=q_-q_.mean(0);rd-=np.outer(rd@ax_,ax_);rd/=np.linalg.norm(rd,axis=1,keepdims=True);v_=min(1.,(i+1)/14);T_[hem]=q_+v_*(rd*.016-ax_*.034)
            C0=C if C0 is None else C0
            if i>n+hold-12: c.k['damp']=8
            c.step(C0,C,N,T_,sub=40);C0=C
            if g=='trousers': path.append((c.X.astype(float).copy(),normals(c.X.astype(float),Fc)))
        if g=='trousers': tpath=path;tm=V[:,2]>I['hip']-.22;up=Cd[:,2]>I['WAIST']-.02
        X=c.X.astype(float);X=smooth(X,Fc,1,.3);sim[g]=X;delta[g]=X-B.skin(ps.full(),V,p['W']);
        if log: print(' cloth',g,'%.3f'%np.abs(delta[g]).max())
    full=ps.full();out=[];from mathutils.bvhtree import BVHTree as BT
    cl=[g for g in Lw if g['name'] in('shirt','trousers')];vv=np.concatenate([g['V'] for g in cl]);ff=[];o_=0
    for g in cl: ff+=[[i+o_ for i in f] for f in g['F']];o_+=len(g['V'])
    bv=BT.FromPolygons([tuple(v) for v in vv],ff);edge=cKDTree(np.concatenate([g['V'] for g in Lw if g['name']=='neck' or 'cuff' in g['name']]))
    def under(g,f):                                 # skin well inside the clothes is left out, so that it cannot show through
        c_=g['V'][f].mean(0);n_=np.cross(g['V'][f[1]]-g['V'][f[0]],g['V'][f[-1]]-g['V'][f[0]]);n_/=np.linalg.norm(n_)+1e-12;h=bv.ray_cast(Vector(c_-n_*.015),Vector(n_),.09);return h[0] is not None and edge.query(c_)[0]>.012 and abs(c_[2]-I['WAIST'])>.035
    done=[];order_=sorted(Lw,key=lambda g:g['name'] in('shirt','neck'))
    for g in order_:
        W=g['W']/g['W'].sum(1,keepdims=True);own=None
        if 'cuff' in g['name']:                     # a cuff belongs to its own limb, whatever hangs near it
            side='l' if g['V'][:,0].mean()>0 else 'r';own=('upperarm_' if g['name'][0]=='s' else 'calf_')+side;W=np.eye(len(BN))[[BI[own]]*len(g['V'])]
        X=B.skin(full,g['V'],W);nm=g['name'];src='shirt' if nm in('shirt','neck') or nm.startswith('scuff') else('trousers' if nm in('trousers','waist') or nm.startswith('tcuff') else None)
        if src:
            sel=[[i for i,b in enumerate(BN) if b.endswith('_'+q) and any(k in b for k in(('upperarm','lowerarm','hand') if src=='shirt' else('thigh','calf','foot')))] for q in 'lr'];hw=P[src]['W']
            fa=lambda V_,W_: np.c_[V_,W_[:,sel[0]].sum(1)*.22,W_[:,sel[1]].sum(1)*.22]
            d,i=cKDTree(fa(P[src]['V'],hw)).query(fa(g['V'],W),k=6 if own is None else 14);w=1/(d+(.002 if own is None else .02));w/=w.sum(1,keepdims=True);dl=delta[src] if own is None else sim[src]-B.skin(full,P[src]['V'],np.eye(len(BN))[[BI[own]]*len(P[src]['V'])]);X=X+(dl[i]*w[...,None]).sum(1)
        if nm in('trousers','waist'):
            cv=np.clip((g['V'][:,2]-(I['WAIST']-.085))/.03,0,1);Rp=full[0][BI['pelvis']];ax_=Rp@np.array([0,0,1.]);cc_=Rp@np.array([0,g['V'][cv>.9][:,1].mean(),I['WAIST']])+full[1][BI['pelvis']];rd_=X-cc_;rd_-=np.outer(rd_@ax_,ax_);rd_/=np.linalg.norm(rd_,axis=1,keepdims=True);X=X-rd_*(cv*(.009 if nm=='trousers' else .009))[:,None]
        if nm=='hands': n_=normals(X,g['F']);X=X-n_*(.007*(np.abs(g['V'][:,2]-I['WAIST'])<.12)*(W[:,[i for i,b in enumerate(BN) if 'arm' in b or 'hand' in b or '_0' in b and 'spine' not in b]].sum(1)<.2))[:,None]
        T=[];U=[];k=0
        for f in g['F']:
            if nm in('hands','head') and under(g,f): k+=len(f);continue
            q=len(f);ts=[(0,i,i+1) for i in range(1,q-1)]
            if q==4 and np.linalg.norm(g['V'][f[1]]-g['V'][f[3]])<np.linalg.norm(g['V'][f[0]]-g['V'][f[2]]): ts=[(0,1,3),(1,2,3)]
            for t in ts: T.append([f[i] for i in t]);U.append([g['uv'][k+i] for i in t])
            k+=q
        if nm in('shirt','neck'):                    # the shirt lies over the trousers, not in them
            tv=np.concatenate([o['V'] for o in done]);tt=[];o_=0
            for o in done: tt+=(o['T']+o_).tolist();o_+=len(o['V'])
            bt=BT.FromPolygons([tuple(v) for v in tv],tt)
            for i in range(len(X)):
                h=bt.find_nearest(Vector(X[i]),.05)
                if h[0] is not None:
                    q_=np.array(h[0]);n_=np.array(h[1]);e_=(X[i]-q_)@n_
                    if e_<.007: X[i]=X[i]+n_*(.007-e_)
        if nm=='trousers': done.append(dict(V=X,T=np.array(T)))
        out.append(dict(name=nm,V=X,T=np.array(T),uv=np.array(U)))
    print(kind,'triangles',sum(len(o['T']) for o in out));return out
