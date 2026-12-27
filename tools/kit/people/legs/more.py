"""more.py row|net|haul RAW SKELS OUT.bin PICTURES_FOLDER [folds=32] [rate=22]: the rope man's clothes for his other movements (O3, 28 Dec 2026): at the oars, with the net, and at the beach (climbing out,
hauling, pushing, walking, the crank of the winch). build.py does the dressing; this file only says how he moves, so that the movements stay as they are drawn since H1, H2 and P2.
RAW = the figure as he was drawn (raw.gd, from the old gozzo.res, net.res and haul.res: `git show 2f80d6e5:godot/kit/props/gozzo/...`), SKELS = where his bones are (skel_more.py, from the workshop's scenes).
Rows of the bones: a movement may be made of several pieces (`clips`). Before each piece the cloth gets a run-up, so that it hangs as in the middle of the movement, and where one piece goes over into another
(joins) it hangs the same at both sides."""
import sys,os,json,pickle,numpy as np;HERE=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[HERE,HERE+'/../bones',HERE+'/../../props/gozzo_new/haul',HERE+'/../../props/gozzo_new/net']
import build as Bu,pack_bones as K,shop
from pose import *
from scipy.ndimage import gaussian_filter1d as g1
from scipy.interpolate import CubicSpline
from scipy.spatial import cKDTree
from scipy.spatial.transform import Rotation as Ro
G=Bu.G;REST=39                                             # of the 56 moments of the stroke the one he rests at (gozzo_new/pack.py)
sm=lambda u:np.clip(u,0,1)**2*(3-2*np.clip(u,0,1))
class Raw:
    def __init__(s,d): s.d=d+'/';s.J=json.load(open(s.d+'all.json'))
    def a(s,n,ty,c=1): x=np.fromfile(s.d+n,ty);return x.reshape(-1,c) if c>1 else x
    def mesh(s,n): return dict(v=s.a(n+'.v','<f4',3),n=s.a(n+'.n','<f4',3),uv=s.a(n+'.uv','<f4',2),pt=s.a(n+'.uv2','<f4',2),index=s.a(n+'.i','<i4'))
    def points(s,n,k,m): return s.a(n+'.places','<f2',4)[:m*k,:3].reshape(m,k,3).astype(np.float64),s.a(n+'.turns','u1',4)[:m*k,:3].reshape(m,k,3)/127.5-1.
class Bones:
    """how his bones lie at any second, from the workshop's frames: smoothed as the drawn points are"""
    def __init__(s,R,t,J,fps,t0=0.,wrap=False,soft=.7):
        n=len(R);R=R.astype(float);md='wrap' if wrap else 'nearest';s.J=J;s.fps=fps;s.t0=t0;s.n=n;s.wrap=wrap;q=np.array([Ro.from_matrix(R[:,j]).as_quat() for j in range(R.shape[1])]).transpose(1,0,2)
        for i in range(1,n): q[i][(q[i]*q[i-1]).sum(1)<0]*=-1
        p=np.einsum('tjab,jb->tja',R,J)+t
        if soft:
            if wrap: sg=np.sign((q[-1]*q[0]).sum(1));q=np.concatenate([q*sg[None,:,None],q,q*sg[None,:,None]]);q=g1(q,soft,axis=0)[n:2*n];p=g1(p,soft,axis=0,mode='wrap')
            else: q=g1(q,soft,axis=0,mode='nearest');p=g1(p,soft,axis=0,mode='nearest')
        s.q=q/np.linalg.norm(q,axis=2,keepdims=True);s.p=p
    def __call__(s,t):
        x=(np.asarray(t,float)-s.t0)*s.fps;x=x%s.n if s.wrap else np.clip(x,0,s.n-1);i=np.minimum(x.astype(int),s.n-1 if s.wrap else s.n-2);k=(i+1)%s.n;u=(x-i)[:,None,None];a,b=s.q[i],s.q[k];b=b*np.where((a*b).sum(2,keepdims=True)<0,-1,1);q=a*(1-u)+b*u;m=q.shape[:2];R=Ro.from_quat(q.reshape(-1,4)).as_matrix().reshape(*m,3,3)
        P=s.p if s.wrap else np.concatenate([2*s.p[:1]-s.p[1:2],s.p,2*s.p[-1:]-s.p[-2:-1]]);o=0 if s.wrap else 1;I=[(i-1+o),i+o,k+o,(i+2+o)];I=[z%s.n if s.wrap else np.clip(z,0,len(P)-1) for z in I];w=[-u+2*u*u-u**3,2-5*u*u+3*u**3,u+4*u*u-3*u**3,u**3-u*u];c=sum(P[z]*y*.5 for z,y in zip(I,w));return R,c-np.einsum('tjab,jb->tja',R,s.J)
def rows_of(f,a,b,rate,least=5):
    """seconds of the rows between a and b: close together where he is swift (as pack_bones.when)"""
    d=np.linspace(a,b,max(9,int((b-a)*96)+1));X=f(d);h=d[1]-d[0];c=np.percentile(np.linalg.norm(X[2:]-2*X[1:-1]+X[:-2],axis=2),97,axis=1)/h**2;c=np.r_[c[0],c,c[-1]];w=min(13,len(c)//2*2-1);c=np.sqrt(np.convolve(np.pad(c,w//2,'edge'),np.ones(w)/w,'valid'));c+=c.mean()*.35+1e-6;s=np.r_[0,np.cumsum((c[1:]+c[:-1])/2)];return np.interp(np.linspace(0,s[-1],max(least,int(round((b-a)*rate))+1)),s,d)
def turned(R,t,Rb,tb,k,J):
    """R, t carried a part k towards another way of lying: (how that lies at the join, how this lies there)"""
    (R1,t1),(R2,t2)=Rb,tb;m=R.shape[1];D=np.array([Ro.from_matrix(R1[j]@R2[j].T).as_rotvec() for j in range(m)]);dp=np.einsum('jab,jb->ja',R1,J)+t1-np.einsum('jab,jb->ja',R2,J)-t2;p=np.einsum('tjab,jb->tja',R,J)+t+k[:,None,None]*dp;R=np.array([[Ro.from_rotvec(D[j]*k[i]).as_matrix()@R[i,j] for j in range(m)] for i in range(len(R))]);return R,p-np.einsum('tjab,jb->tja',R,J)
class Made:
    """the rows as they are put together: add() a piece, then run() in what order the cloth goes through them"""
    def __init__(s): s.P=[];s.N=[];s.R=[];s.t=[];s.tf=[];s.n=0;s.clips={};s.take=[];s.clock=[];s.pick={};s.joins=[];s.leave={};s.c=0.
    def add(s,name,tf,P,N,R,t,clock=None): s.P.append(P);s.N.append(K.unit(N));s.R.append(R);s.t.append(t);s.tf.append(np.asarray(tf)+0. if clock is None else np.asarray(clock));s.clips[name]=[s.n,len(P)];s.n+=len(P)
    def go(s,name,a=0,b=None,keep=False,fresh=False):
        """the cloth goes through rows a to b of a piece; fresh: it settles first"""
        f,m=s.clips[name];b=m if b is None else b;tf=np.concatenate(s.tf)[f:f+m]
        if fresh: s.c+=9.;s.take+=[f+a]*6;s.clock+=(s.c+np.arange(6)*.04).tolist();s.c+=.24
        for i in range(a,b):
            s.c+=max(.004,tf[i]-tf[i-1]) if i>a else .004
            if keep: s.pick[f+i]=len(s.take)
            s.take.append(f+i);s.clock.append(s.c)
def figure():
    L=sorted(pickle.load(open(shop.S+'w/man_low.pkl','rb'))['L'],key=lambda g:g['name'] in('shirt','neck'));cat=lambda f:np.concatenate([f(g) for g in L]);top=('shirt','neck','scuff0','scuff1');legs=('trousers','waist','tcuff0','tcuff1')
    return dict(V=cat(lambda g:g['V']).astype(float),W=cat(lambda g:g['W']/g['W'].sum(1,keepdims=True)),soft=cat(lambda g:np.full(len(g['V']),1 if g['name'] in top else 2 if g['name'] in legs else 0)),BN=np.array(BN),name=np.concatenate([np.full(len(g['V']),g['name'],object) for g in L]))
def row(raw,sk,J,rate):
    X=np.load(HERE+'/../../props/gozzo_new/data/row.npz')['X'].astype(float)@G.T;at=np.round(np.array(raw.J['row']['at'])*56)/56;keep=np.round(at*56).astype(int);M=raw.mesh('row0');V=np.concatenate([raw.a('row%d.v'%i,'<f4',3) for i in(0,5,10)],1);Y=np.concatenate([X[keep[i]] for i in(0,5,10)],1);d,ci=cKDTree(Y).query(V);print('corners found again, mm off at most %.3f'%(d.max()*1e3));n=X.shape[1]
    def pt(name,c): A=np.zeros((n,3));A[ci]=raw.a(name+'.'+c,'<f4',3);m=np.ones(n,bool);m[ci]=False;return A,m
    Q=np.array([pt('row%d'%i,'v')[0] for i in range(16)]);NQ=np.array([pt('row%d'%i,'n')[0] for i in range(16)]);S,miss=pt('sit','v');SN,_=pt('sit','n');Q[:,miss]=X[keep][:,miss];S[miss]=X[REST][miss]
    def at_(A,ph):
        o=[]
        for p in ph%1:
            i=(np.searchsorted(at,p+1e-9)-1)%16;gap=(at[(i+1)%16]-at[i])%1;u=((p-at[i])%1)/gap;o.append(A[i]*(1-u)+A[(i+1)%16]*u)
        return np.array(o)
    z=np.load(sk+'/row.npz');T=np.diag([-1.,-1,1]);import gozzo as gz;SEAT=np.array([0,gz.SEATS[1][0]*3.3+.02,gz.seat_z(1)]);R0=np.einsum('ab,tjbc->tjac',T,z['R'].astype(float));t0=z['t'].astype(float)@T.T+SEAT
    B=Bones(R0,t0,J,56.,wrap=True,soft=0);sec=56/float(z['fps']);ph=np.arange(57)/56;R,t=B(ph);m=Made();m.add('stroke',ph*sec,at_(Q,ph),at_(NQ,ph),R,t)
    r,tt=B(np.array([REST/56.]*2));y=np.load(sk+'/net.npz');y=Bones(y['R'],y['t'],J,24.)(np.zeros(1));r[0],tt[0]=y[0][0],y[1][0];m.add('laid',[0,.5],np.array([S,at_(Q,np.array([REST/56.]))[0]]),np.array([SN,at_(NQ,np.array([REST/56.]))[0]]),r,tt)
    m.go('stroke',20,56,fresh=True);m.go('stroke',0,57,keep=True);m.go('stroke',1,14);m.go('laid',0,1,fresh=True,keep=True);m.pick[58]=m.pick[REST];m.joins=[(56,0,range(48,57),True),(57,'sit',[57],True)];m.leave={'rest':REST};M['pt']=np.c_[M['pt'][:,0],ci];return m,M,dict(seconds=sec,rest=REST)
def net(raw,sk,J,rate):
    I=raw.J['net'];at=np.array(I['at']);k=I['parts'];P,N=raw.points('net',I['n'],len(at));T=I['times'];z=np.load(sk+'/net.npz');B=Bones(z['R'],z['t'],J,24.);seg=[(0.,T['up'],0,k[1]),(T['up'],T['lay'],k[1],k[2]-1),(T['lay'],T['end'],k[2] if at[k[2]]<=T['lay']+1e-6 else k[2]-1,k[3]-1),(T['end'],T['out'],k[3],k[4]-1)];m=Made()
    for q,(a,b,i,j) in zip(('up','cast','down','oars'),seg):
        print(q,a,b,at[i],at[j]);kt=at[i:j+1]
        def f(A,kt=kt,i=i,j=j):                              # the game's own curve (NetShow.moment)
            Y=A[i:j+1];h=np.diff(kt);d=np.diff(Y,axis=0)/h.reshape((-1,)+(1,)*(Y.ndim-1));s=np.empty_like(Y);s[0]=d[0];s[-1]=d[-1];w=(h[:-1]/(h[:-1]+h[1:])).reshape((-1,)+(1,)*(Y.ndim-1));s[1:-1]=d[1:]*w+d[:-1]*(1-w)
            def g(t):
                t=np.clip(t,kt[0],kt[-1]);c=np.clip(np.searchsorted(kt,t,'right')-1,0,len(kt)-2);u=((t-kt[c])/h[c]).reshape((-1,)+(1,)*(Y.ndim-1));H=h[c].reshape(u.shape);return Y[c]*(2*u**3-3*u*u+1)+Y[c+1]*(3*u*u-2*u**3)+s[c]*H*(u**3-2*u*u+u)+s[c+1]*H*(u**3-u*u)
            return g
        sub=np.arange(0,P.shape[1],7);tf=rows_of(f(P[:,sub]),a,b,rate);R,t=B(tf);m.add(q,tf,f(P)(tf),f(N)(tf),R,t)
    m.go('up',keep=True,fresh=True)
    for q in('cast','down','oars'): m.go(q,keep=True)
    c,u=m.clips['cast'],m.clips['up'];m.joins=[(c[0]+c[1]-1,c[0],range(c[0]+c[1]-12,c[0]+c[1]),True)];w,o=m.clips['down'],m.clips['oars'];e,z=w[0]+w[1]-1,o[0]+o[1]-1;m.joins+=[(w[0],c[0],range(w[0],w[0]+10),False),(e,u[0],range(e-20,e+1),True),(o[0],u[0],range(o[0],o[0]+12),False),(z,'rest',range(z-14,z+1),True)];m.leave={'sit':u[0]};return m,raw.mesh('net'),dict(seconds=T['out'])
def haul(raw,sk,J,rate):
    I=raw.J['haul'];C=I['clips'];P,N=raw.points('haul',I['n'],max(c['row']+c['count'] for c in C.values()));import moves as mv;sl=float(I['slope']);L,CA,SA=mv.L,mv.CA,mv.SA;step=np.array([0,-L*CA,L*SA]);g0=np.array([0,0,mv.ground(0)]);print('made for',I['made_for'],'now',mv.OVER,mv.HOLD,mv.T1);S={}
    for q in('home1','home-1','morn1','morn-1'): z=np.load(sk+'/'+q+'.npz');S[q]=Bones(z['R'],z['t'],J,24.,int(z['i0'])/24.)
    m=Made();src=dict(loop=('home1',1),endR=('home1',2),endL=('home-1',2),dawnR=('morn1',0),dawnL=('morn-1',0),push=('morn1',-1),out=('morn1',-2));src['in']=('home1',0);w=np.load(sk+'/walk.npz')
    for n in('in','loop','endR','endL','dawnR','dawnL','push','out','carry','stand','stroll','rest','crank'):
        c=C[n];a=slice(c['row'],c['row']+c['count']);f=lambda A,s=c['seconds']:(lambda t:K.curve(A,s,t));sub=np.arange(0,P.shape[1],7)
        if n in src:
            q,n0=src[n];tf=rows_of(f(P[a][:,sub]),0,c['seconds'],rate);R,t=S[q](tf+c['starts']);t=t-step*n0-g0;m.add(n,tf,f(P[a])(tf),f(N[a])(tf),R,t)
        else:                                                # a round of 16 moments: the game goes in a straight line from one to the next
            k=33 if c['count']>2 else 2;tf=np.linspace(0,1,k);x=tf*(c['count']-1);i=np.minimum(x.astype(int),c['count']-2);u=(x-i)[:,None,None];lin=lambda A:A[i]*(1-u)+A[i+1]*u;B=Bones(w[n+'_R'],w[n+'_t'],J,len(w[n+'_R']),wrap=True,soft=0) if k>2 else None;R,t=B(tf) if B else (np.repeat(w[n+'_R'][:1].astype(float),2,0),np.repeat(w[n+'_t'][:1].astype(float),2,0));m.add(n,tf,lin(P[a]),lin(N[a]),R,t)
    # the pieces meet: his bones as his points were made to (gozzo_new/haul/pack.py)
    end=lambda n:m.clips[n][0]+m.clips[n][1]-1;first=lambda n:m.clips[n][0];nm=list(m.clips)
    def meet(n,goal,by,back):
        i=nm.index(n);tf=m.tf[i];k=sm(1-(tf[-1]-tf if back else tf)/.35);e=-1 if back else 0;g=nm.index(goal);R1,t1=m.R[g][0],m.t[g][0]+by;d=np.linalg.norm(np.einsum('jab,jb->ja',R1,J)+t1-np.einsum('jab,jb->ja',m.R[i][e],J)-m.t[i][e],axis=1).max();print('  %s meets %s: bones %.0f mm apart'%(n,goal,d*1e3));m.R[i],m.t[i]=turned(m.R[i],m.t[i],(R1.copy(),t1.copy()),(m.R[i][e].copy(),m.t[i][e].copy()),k,J)
        near=[r for r in range(first(n),end(n)+1) if (tf[-1]-tf[r-first(n)] if back else tf[r-first(n)])<.35];m.joins.append((end(n) if back else first(n),first(goal),near,back))
    for lp,ins,outs,way in(('loop',('in',),('endR','endL'),1),('push',('dawnR','dawnL'),('out',),-1)):
        meet(lp,lp,step*way,True)
        for n in ins: meet(n,lp,0,True)
        for n in outs: meet(n,lp,0,False)
    m.go('in',keep=True,fresh=True);m.go('loop');m.go('loop',keep=True);m.go('endR',keep=True);m.go('loop',fresh=True);m.go('endL',keep=True);m.go('dawnR',keep=True,fresh=True);m.go('push');m.go('push',keep=True);m.go('out',keep=True);m.go('dawnL',keep=True,fresh=True)
    for n in('carry','stroll','crank'): m.go(n,12,32,fresh=True);m.go(n,keep=True);m.go(n,1,8);m.joins.append((end(n),first(n),range(end(n)-6,end(n)+1),True))
    for n in('stand','rest'): m.go(n,fresh=True,keep=True)
    return m,raw.mesh('haul'),dict(seconds=1.,stride=I['stride'],slope=sl)
def main():
    a=[x for x in sys.argv[1:] if '=' not in x];o=dict(x.split('=') for x in sys.argv[1:] if '=' in x);B=Bu.Body();J=np.array([B.J[b] for b in BN]);raw=Raw(a[1]);m,M,head=dict(row=row,net=net,haul=haul)[a[0]](raw,a[2],J,float(o.get('rate',22)))
    P,N,R,t,tf=(np.concatenate(x) for x in(m.P,m.N,m.R,m.t,m.tf));F=figure();n=len(P);k=dict(R=R,t=t,V=F['V'],W=F['W'],soft=F['soft'],BN=F['BN']);print(a[0],n,'rows,',len(m.take),'for the cloth')
    f=np.arange(n,dtype=float);Rk,tk,V,r0,W,soft=K.skin(P,k,f,1.);Rg=np.einsum('ab,tjbc,dc->tjad',G,R,G);tg=t@G.T
    b=dict(tf=tf,rows=n,P=P,N=N,R=Rk,t=tk,r=r0,W=W,Rs=Rg,ts=tg,V=V,take=np.array(m.take),clock=np.array(m.clock),pick=np.array([m.pick[i] for i in range(n)]),joins=m.joins,leave=m.leave)
    A,at=K.mats(W,Rg,tg);e=np.linalg.norm(np.einsum('tiab,ib->tia',A,V)+at-P,axis=2);nam=F['name'];K.said('the workshop\'s bones: head off where it is drawn',e[:,nam=='head']);K.said('   hands and lower arms',e[:,(nam=='hands')&(F['V'][:,2]<1.13)&(F['V'][:,2]>.6)])
    H=dict(head,man_mesh=M,clips=m.clips);Bu.dress(b,H,lambda x,ty:x,a[3],a[4],int(o.get('folds',32)),B)
if __name__=='__main__': main()
