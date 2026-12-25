"""dress.py rope tartana | rope leudo | net tartana | tiller tartana [bare]: the clothes of the man through a whole take, worked out with the cloth solver of the villagers
(tools/kit/people/new) -> out/crew_<what>_<boat>.npz: X the places of every point of the light model at every 24th of a second, T, U, and the poses.
The tiller's take: the nine angles, up and down again, for each of the three things he looks at (tiller_steps)."""
import sys;arg=sys.argv[1:];sys.argv=['x']
from moves import *
import boats,time
def dress_seq(ps,poses,NF,extra=30,pre=44,once=True):
    """the clothes through a whole stroke: from the standing figure into the first moment, on through the rest of a stroke and once round; the last round is kept.
    once: a movement that does not go round (net/dress.py): into the first pose and through all of them, nothing blended"""
    import time
    from mathutils.bvhtree import BVHTree as BT
    kind=ps.kind;B=ps.B;P=pickle.load(open(f'{shop.S}w/{kind}.pkl','rb'));I=P.pop('_info');P.pop('_skirt',None);Lw=pickle.load(open(f'{shop.S}w/{kind}_low.pkl','rb'))['L'];full=[B.mats(q,B.J,o) for q,o in poses]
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
def tiller_take():
    """[(angle, look)] for every frame: it stands 3 frames at each angle"""
    o=[]
    for k in(0,1,2):
        for a,b in((-25,25),(25,-25)):
            A=np.linspace(a,b,9)
            for i in range(9):
                o+=[(A[i],k)]*4
                if i<8: o+=[(A[i]+(A[i+1]-A[i])*(j+1)/5,k) for j in range(4)]
    return o
if __name__=='__main__':
    what,boat=arg[:2];bare='bare' in arg;m=boats.mover(what,boat);poses=[];H=[];t0=time.time()
    for x in ([i/FPS for i in range(m.NF)] if what!='tiller' else tiller_take()):
        q,o=m.pose(x) if what!='tiller' else m.pose(*x);poses.append(q);P=m.f.pos();H.append([o[h][0] for h in 'lr']+[o['foot_'+h] for h in 'lr'])
    np.savez(shop.O+f'{what}_{boat}_poses.npz',Q=np.array([[q[b] for b in BN] for q,_ in poses]),O=np.array([o for _,o in poses]),H=np.array(H))
    if bare:                                                  # without the cloth solver, to try out what comes after it
        b=Bare(m.f.B);L=sorted(pickle.load(open(shop.S+'w/man_low.pkl','rb'))['L'],key=lambda g:g['name'] in('shirt','neck'));U=[]
        for g in L:
            k=0
            for f in g['F']: U+=[[g['uv'][k+i] for i in(0,j,j+1)] for j in range(1,len(f)-1)];k+=len(f)
        np.savez(shop.O+f'{what}_{boat}.npz',X=np.array([b(q,o) for q,o in poses],np.float32),T=b.T,U=np.array(U));print('bare',len(poses));sys.exit()
    reset()
    X,T,U=dress_seq(m.f,poses,len(poses));np.savez(shop.O+f'{what}_{boat}.npz',X=X.astype(np.float32),T=T,U=U);print(what,boat,X.shape,len(T),'%.0f s'%(time.time()-t0))
