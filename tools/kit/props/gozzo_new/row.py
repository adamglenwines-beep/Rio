"""One stroke with the oars: poses for every moment, his clothes simulated through it, written to row.npz"""
import sys;sys.path.insert(0,'/home/claude/w');sys.path.insert(0,'/home/claude/g')
from pose import *
import gozzo as gz
RZ=lambda a:axr([0,0,1],a)
LEN,IN,GR,HR=3.80,.95,.078,.0185                       # oar length, inboard part, middle of the hold from its end, handle radius
PERIOD,DRIVE=2.35,.39                                  # seconds a stroke; the part of it with the blade in the water
def ease(t): return t*t*(3-2*t)
def keys(t,K):
    """smooth, round the clock, through (time, value) pairs, resting at each"""
    K=sorted(K);t=t%1
    for (a,x),(b,y) in zip(K,K[1:]+[(K[0][0]+1,K[0][1])]):
        q=t if t>=a else t+1
        if a<=q<=b: return x+(y-x)*ease((q-a)/(b-a))
    a,x=K[-1];b,y=K[0][0]+1,K[0][1];return x+(y-x)*ease((t+1-a)/(b-a))
def stroke(t):
    """t 0..1: 0 = the catch. the back swings first, the arms bend last; coming forward, the arms go first"""
    D=DRIVE;u=t/D if t<D else 1-(t-D)/(1-D);sw=.5-.5*np.cos(np.pi*u)                       # 0 at the catch, 1 at the finish
    lead=(.5-.5*np.cos(np.pi*min(1,u*1.18))) if t<D else (.5-.5*np.cos(np.pi*max(0,min(1,(u-.10)/.90*1.0+.10*u))))
    ang=np.radians(-13+31*sw);lean=15-26*lead;tilt=23-26*lead
    dip=keys(t,[(.035,1.),(D-.035,1.),(D+.05,0.),(.955,0.)]);zb=.17*(1-dip)-.075*dip
    return dict(ang=ang,lean=lean,tilt=tilt,zb=zb,sw=sw)
def thole(sd):
    s=gz.THOLES[1]/3.3;p=gz.P(s,1.);return np.array([sd*(p[0]-.030),gz.THOLES[1]+.050,p[2]+.040+.010+.034])
def oar_line(sd,ang,zb):
    T=thole(sd);sl=(zb-T[2])/(LEN-IN-.32);d=np.array([sd*np.cos(ang),np.sin(ang),0.]);d[2]=sl;d=unit(d);return T-d*IN,d
SEAT=np.array([0,gz.SEATS[1][0]*3.3+.02,gz.seat_z(1)]);TURN=RZ(np.pi)
def rower(ps,t):
    k=stroke(t);inv=lambda p:TURN.T@(np.asarray(p,float)-SEAT)
    ps.setup((0,.03,.098),k['lean'],k['tilt'],0,-6,(2+k['lean']*.35,5),(6-9*k['sw'],1.5));fz=gz.FLOOR-SEAT[2]
    for sd,sg in(('l',1),('r',-1)): ps.leg(sd,(sg*.155,-.60,fz+.105),(sg*.24,-.5,1.),24,sg*7)
    out=[]
    for sd,sg in(('l',1),('r',-1)):
        st,d=oar_line(-sg,k['ang'],k['zb']);out.append((st,d,-sg));a=TURN.T@d;ps.grip(sd,inv(st+d*GR),-a,HR,(sg*(.30+.25*k['sw']),.55,-1.));ps.last=(ps.bend,ps.tw)
    return out
def dress_seq(ps,poses,NF,extra=30,pre=44,once=False):
    """the clothes through a whole stroke: from the standing figure into the first moment, on through the rest of a stroke and once round; the last round is kept.
    once: a movement that does not go round (net/dress.py): into the first pose and through all of them, nothing blended"""
    import time
    from mathutils.bvhtree import BVHTree as BT
    kind=ps.kind;B=ps.B;P=pickle.load(open(f'/home/claude/w/{kind}.pkl','rb'));I=P.pop('_info');P.pop('_skirt',None);Lw=pickle.load(open(f'/home/claude/w/{kind}_low.pkl','rb'))['L'];full=[B.mats(q,B.J,o) for q,o in poses]
    Vb,Fb=compact(B.V,[F[i] for i in bodyfaces]);Vd,Fd=subdiv(Vb,Fb,1);from parts import collider;Wd=weights(B,Vd);Cd,_=collider(Vd,Fd,Wd,sm=30);i0=0 if once else (-extra)%NF
    def start(u): u=u*u*(3-2*u);q0,o0=poses[i0];return B.mats({b:slerp(q0[b],u) for b in BN},B.J,o0*u)
    seq=[start((i+1)/pre) for i in range(pre)]+[full[i0]]*8+[full[(i0+k)%NF] for k in range(1,extra+NF)];
    if once: seq=[start((i+1)/pre) for i in range(pre)]+[full[0]]*20+full
    keep0=len(seq)-NF;sim={};paths={}
    for g,bend in(('trousers',1.0e-6),('shirt',2.5e-6)):
        t=time.time();p=P[g];V=p['V'];Fc=tri(p['F']);c_=V.mean(0);R=c_+(V-c_)*1.012;pin=np.zeros(len(V));hem=[]
        if g=='shirt': zt=V[:,2].max();R[:,2]=zt+(R[:,2]-zt)*1.07
        for l in [l for l in loops(Fc) if len(l)>20]:
            m=V[l].mean(0)
            if g=='trousers': pin[l]=.35 if m[2]<.6 else 1
            elif m[2]<I['WAIST']+.05: pin[l]=.8;hem=l
            elif abs(m[0])>.1: pin[l]=.55
            else: pin[l]=1
        c=Cloth(V,Fc,R,pin,bend=bend,selfd=.006,thick=.005 if g=='trousers' else .007,fric=.5,damp=2.5);C0=None;out=[];path=[]
        for i,Pm in enumerate(seq):
            C=B.skin(Pm,Cd,Wd);N=normals(C,Fd)
            if g=='shirt': tq,tn=paths['trousers'][i];C=np.vstack([C[up],tq[tm]]);N=np.vstack([N[up],tn[tm]])
            T_=B.skin(Pm,V,p['W'])
            if len(hem): Rp=Pm[0][BI['pelvis']];ax_=Rp@np.array([0,0,1.]);q_=T_[hem];rd=q_-q_.mean(0);rd-=np.outer(rd@ax_,ax_);rd/=np.linalg.norm(rd,axis=1,keepdims=True);v_=min(1.,(i+1)/14);T_[hem]=q_+v_*(rd*.016-ax_*.034)
            C0=C if C0 is None else C0;c.step(C0,C,N,T_,sub=40);C0=C;X=c.X.astype(float).copy()
            if g=='trousers': path.append((X,normals(X,Fc)))
            if i>=keep0-8: out.append(smooth(X,Fc,1,.3))
        paths[g]=path;up=Cd[:,2]>I['WAIST']-.02;tm=V[:,2]>I['hip']-.22;pr,cy=out[:8],out[8:]
        for i in range(0 if once else 8): u=(i+1)/8;u=u*u*(3-2*u);cy[NF-8+i]=cy[NF-8+i]*(1-u)+pr[i]*u          # the last moments run into the first
        sim[g]=cy;print(g,'%.0fs'%(time.time()-t),'jump at the join %.4f, largest step %.4f'%(np.abs(cy[-1]-cy[0]).max(),max(np.abs(cy[i+1]-cy[i]).max() for i in range(NF-1))),flush=True)
    cl=[g for g in Lw if g['name'] in('shirt','trousers')];vv=np.concatenate([g['V'] for g in cl]);ff=[];o_=0
    for g in cl: ff+=[[i+o_ for i in f] for f in g['F']];o_+=len(g['V'])
    bv=BT.FromPolygons([tuple(v) for v in vv],ff);edge=cKDTree(np.concatenate([g['V'] for g in Lw if g['name']=='neck' or 'cuff' in g['name']]))
    def under(g,f):
        c_=g['V'][f].mean(0);n_=np.cross(g['V'][f[1]]-g['V'][f[0]],g['V'][f[-1]]-g['V'][f[0]]);n_/=np.linalg.norm(n_)+1e-12;h=bv.ray_cast(Vector(c_-n_*.015),Vector(n_),.09);return h[0] is not None and edge.query(c_)[0]>.045 and abs(c_[2]-I['WAIST'])>.035
    G=[];order=sorted(Lw,key=lambda g:g['name'] in('shirt','neck'));base=0;TT=[];UU=[]
    for g in order:
        W=g['W']/g['W'].sum(1,keepdims=True);nm=g['name'];own=None
        if 'cuff' in nm: side='l' if g['V'][:,0].mean()>0 else 'r';own=('upperarm_' if nm[0]=='s' else 'calf_')+side;W=np.eye(len(BN))[[BI[own]]*len(g['V'])]
        src='shirt' if nm in('shirt','neck') or nm.startswith('scuff') else('trousers' if nm in('trousers','waist') or nm.startswith('tcuff') else None);e=dict(g=g,W=W,nm=nm,own=own,src=src)
        if src:
            sel=[[i for i,b in enumerate(BN) if b.endswith('_'+q) and any(k in b for k in(('upperarm','lowerarm','hand') if src=='shirt' else('thigh','calf','foot')))] for q in 'lr'];hw=P[src]['W'];fa=lambda V_,W_: np.c_[V_,W_[:,sel[0]].sum(1)*.22,W_[:,sel[1]].sum(1)*.22]
            d,i=cKDTree(fa(P[src]['V'],hw)).query(fa(g['V'],W),k=6 if own is None else 14);w=1/(d+(.002 if own is None else .02));w/=w.sum(1,keepdims=True);e.update(i=i,w=w,hw=hw if own is None else np.eye(len(BN))[[BI[own]]*len(hw)])
        if nm in('hands','head'):                   # skin that goes on under a cuff or collar lies a little deeper, so that it never shows through
            vn=normals(g['V'],g['F']);cv_=np.zeros(len(g['V']))
            for i in range(len(vn)):
                h=bv.ray_cast(Vector(g['V'][i]-vn[i]*.012),Vector(vn[i]),.09);cv_[i]=0. if h[0] is None else np.clip((edge.query(g['V'][i])[0]-.004)/.012,0,1)
            e['in']=cv_*.006
        T=[];k=0
        for f in g['F']:
            q=len(f)
            if nm in('hands','head') and under(g,f): k+=q;continue
            ts=[(0,i,i+1) for i in range(1,q-1)]
            if q==4 and np.linalg.norm(g['V'][f[1]]-g['V'][f[3]])<np.linalg.norm(g['V'][f[0]]-g['V'][f[2]]): ts=[(0,1,3),(1,2,3)]
            for t in ts: T.append([f[i] for i in t]);UU.append([g['uv'][k+i] for i in t])
            k+=q
        e['T']=np.array(T);TT.append(e['T']+base);base+=len(g['V']);G.append(e)
    armW=[i for i,b in enumerate(BN) if 'arm' in b or 'hand' in b or('_0' in b and 'spine' not in b)];XX=[]
    for f in range(NF):
        fl=full[f];out=[];done=None
        for e in G:
            g,W,nm=e['g'],e['W'],e['nm'];X=B.skin(fl,g['V'],W)
            if e['src']: dl=sim[e['src']][f]-B.skin(fl,P[e['src']]['V'],e['hw']);X=X+(dl[e['i']]*e['w'][...,None]).sum(1)
            if nm in('trousers','waist'):
                cv=np.clip((g['V'][:,2]-(I['WAIST']-.085))/.03,0,1);Rp=fl[0][BI['pelvis']];ax_=Rp@np.array([0,0,1.]);cc_=Rp@np.array([0,g['V'][cv>.9][:,1].mean(),I['WAIST']])+fl[1][BI['pelvis']];rd=X-cc_;rd-=np.outer(rd@ax_,ax_);rd/=np.linalg.norm(rd,axis=1,keepdims=True);X=X-rd*(cv*.009)[:,None]
            if 'in' in e: X=X-normals(X,g['F'])*e['in'][:,None]
            if nm=='hands': X=X-normals(X,g['F'])*(.007*(np.abs(g['V'][:,2]-I['WAIST'])<.12)*(W[:,armW].sum(1)<.2))[:,None]
            if nm=='trousers': done=BT.FromPolygons([tuple(v) for v in X],e['T'].tolist())
            if nm in('shirt','neck'):
                for i in range(len(X)):
                    h=done.find_nearest(Vector(X[i]),.05)
                    if h[0] is not None:
                        n_=np.array(h[1]);d_=(X[i]-np.array(h[0]))@n_
                        if d_<.007: X[i]=X[i]+n_*(.007-d_)
            out.append(X)
        XX.append(np.concatenate(out))
    return np.array(XX),np.concatenate(TT),np.array(UU)
NF=56
if __name__=='__main__':
    reset();ps=Poser('man');poses=[];oars=[]
    for i in range(NF): o=rower(ps,i/NF);poses.append(({b:ps.Q[b].copy() for b in BN},ps.off.copy()));oars.append([np.r_[st,d,sd] for st,d,sd in o])
    X,T,U=dress_seq(ps,poses,NF);X=np.einsum('ij,fvj->fvi',TURN,X)+SEAT;print('man',len(T),'triangles',X.shape,X.min((0,1)).round(2),X.max((0,1)).round(2))
    np.savez_compressed('/home/claude/g/row.npz',X=X.astype(np.float32),T=T.astype(np.int32),U=U.astype(np.float32),oars=np.array(oars),period=PERIOD)
