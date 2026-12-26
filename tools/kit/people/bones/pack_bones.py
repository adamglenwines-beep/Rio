"""pack_bones.py MOVE.bin SKEL.npz OUT.bin [free=32] [folds=8] [rate=24] [table]      (Y9, 26 Dec 2026)
A movement kept as finished points (the MOVE.bin that haul/pack.py, net/pack.py or toss/pack_toss.py write) told again with bones: how each bone lies at each moment, how much each
point of him belongs to which four bones, and a few folds of the clothes on top. About a twelfth of the memory. godot/tools/bake_bones.gd makes the .res of it; godot/shaders/bones_man.gdshader draws it.
What it aims at is what the game draws from MOVE.bin today, also between its moments (the same smooth curve), `rate` times a second on the whole, oftener where he is swift.
SKEL.npz (toss/skel_toss.py writes it): R, t = every bone's turn and place `fps` times a second (point = R @ rest + t), V = the figure at rest, W = shares of its points in the bones, soft = which
points are clothes (0 = skin, 1, 2 .. = pieces of clothing that may have bones of their own), BN = names. All in the workshop's space (z up); the same points in the same order as in MOVE.bin.
1. His skin follows the figure's own bones. They are laid afresh, moment by moment, so that the skin lies as it is drawn today.
2. The clothes were draped, so they do not follow those bones well (up to 0.3 m off). Each piece gets `free` bones of its own, put one after another where it is farthest off, and every
   point of it is given to the four that say best where it goes.
3. What is still missing is split into a few shapes (`folds`), each with one number a moment: places and directions together.
"""
import sys,json,time,numpy as np
from scipy.optimize import nnls
from scipy.spatial import cKDTree
from scipy.spatial.transform import Rotation as Ro
G=np.array([[1,0,0],[0,0,1],[0,-1,0.]]);MOST=4;DIR=.03                  # DIR: a direction that is off by 1 counts as much as a place that is off by so many metres
def read(f):
    b=open(f,'rb').read();n=int(np.frombuffer(b[:4],'<i4')[0]);H=json.loads(b[4:4+n]);base=4+n
    return H,lambda d,ty:np.frombuffer(b[base+d[0]:base+d[0]+d[1]],ty)
def curve(P,sec,t):
    """the moments round t with the smooth curve of shaders/moments.gdshaderinc"""
    n=len(P);x=np.clip(t/sec,0,1)*(n-1);i=np.minimum(x.astype(int),n-2);u=(x-i).reshape((-1,)+(1,)*(P.ndim-1))
    I=[np.maximum(i-1,0),i,i+1,np.minimum(i+2,n-1)];w=[-u+2*u*u-u**3,2-5*u*u+3*u**3,u+4*u*u-3*u**3,u**3-u*u];return sum(P[a]*b*.5 for a,b in zip(I,w))
def best_turn(H):
    U,_,Vt=np.linalg.svd(H);D=np.ones((len(H),3));D[:,2]=np.sign(np.linalg.det(np.einsum('tba,tcb->tac',Vt,U)));return np.einsum('tba,tb,tcb->tac',Vt,D,U)
def lay(r,P,w,R,t,it):
    """the bones for given rest places and shares: one after another, all moments at once"""
    B=w.shape[1];idx=[np.nonzero(w[:,j]>1e-4)[0] for j in range(B)];Y=np.zeros(P.shape)
    for j,i in enumerate(idx):
        if len(i): Y[:,i]+=w[i,j][None,:,None]*(np.einsum('tab,ib->tia',R[:,j],r[i])+t[:,j][:,None])
    for _ in range(it):
        for j,i in enumerate(idx):
            if len(i)<4: continue
            wi=w[i,j];mine=wi[None,:,None]*(np.einsum('tab,ib->tia',R[:,j],r[i])+t[:,j][:,None]);q=P[:,i]-Y[:,i]+mine;w2=wi*wi;s=w2.sum();rc=(w2[:,None]*r[i]).sum(0)/s;qc=(wi[None,:,None]*q).sum(1)/s
            H=np.einsum('ia,tib->tab',(r[i]-rc)*w2[:,None],q/wi[None,:,None]-qc[:,None])+np.transpose(R[:,j],(0,2,1))*1e-6*s      # (holds on a little to the turn it had: a bone with few points must not spin)
            R[:,j]=best_turn(H);t[:,j]=qc-np.einsum('tab,b->ta',R[:,j],rc);Y[:,i]+=wi[None,:,None]*(np.einsum('tab,ib->tia',R[:,j],r[i])+t[:,j][:,None])-mine
    return R,t
def shares(r,P,B,R,t,cand,pen=30.):
    out=np.zeros((len(r),B))
    for i in range(len(r)):
        c=cand[i];A=(np.einsum('tjab,b->tja',R[:,c],r[i])+t[:,c]).transpose(0,2,1).reshape(-1,len(c));b=np.r_[P[:,i].reshape(-1),pen];sol=lambda A:nnls(np.vstack([A,pen*np.ones(A.shape[1])]),b)[0];x=sol(A)
        if (x>1e-3).sum()>MOST: k=np.argsort(-x)[:MOST];y=np.zeros_like(x);y[k]=sol(A[:,k]);x=y
        x[x<4e-3]=0;out[i,c]=x/x.sum()
    return out
def mats(w,R,t): return np.einsum('ij,tjab->tiab',w,R),np.einsum('ij,tja->tia',w,t)
def rest(r,P,w,R,t,keep=1e-2):
    A,b=mats(w,R,t);M=np.einsum('tiba,tibc->iac',A,A)+keep*np.eye(3);return np.linalg.solve(M,(np.einsum('tiba,tib->ia',A,P-b)+keep*r)[...,None])[...,0]
def norms(P,T):
    o=np.zeros(P.shape);q=np.cross(P[:,T[:,1]]-P[:,T[:,0]],P[:,T[:,2]]-P[:,T[:,0]])
    for a in range(3):
        for x in range(3):
            for f in range(len(P)): o[f,:,x]+=np.bincount(T[:,a],q[f,:,x],minlength=P.shape[1])
    return o/(np.linalg.norm(o,axis=2,keepdims=True)+1e-12)
def unit(v): return v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12)
def cof(A): return np.stack([np.cross(A[...,1],A[...,2]),np.cross(A[...,2],A[...,0]),np.cross(A[...,0],A[...,1])],-1)          # how directions go when places go with A
def said(n,e): e=e*1000;print(f'{n:44s} largest {e.max():6.1f} mm  99.9% {np.percentile(e,99.9):5.1f}  99% {np.percentile(e,99):5.1f}  mean {e.mean():5.2f}',flush=True)
def skin(P,k,tf,fps):
    """the figure's own bones, and which points really go with them"""
    R0=np.einsum('ab,tjbc,dc->tjad',G,k['R'].astype(float),G);t0=k['t'].astype(float)@G.T;V=k['V']@G.T;W=k['W'].copy();B=W.shape[1];x=np.clip(tf*fps,0,len(R0)-1);i=np.minimum(x.astype(int),len(R0)-2);u=x-i;R=np.empty((len(tf),B,3,3));c=(W.T@V)/np.maximum(W.sum(0),1e-9)[:,None]
    for j in range(B): a=Ro.from_matrix(R0[i,j]);d=(Ro.from_matrix(R0[i+1,j])*a.inv()).as_rotvec();R[:,j]=(Ro.from_rotvec(d*u[:,None])*a).as_matrix()
    m=np.einsum('tjab,jb->tja',R0,c)+t0;t=m[i]*(1-u)[:,None,None]+m[i+1]*u[:,None,None]-np.einsum('tjab,jb->tja',R,c);soft=k['soft'].copy();s=np.nonzero(soft==0)[0]
    for _ in range(3):                                                    # points that the clothes push about (an arm in a sleeve) are not skin that goes with the bones
        R,t=lay(V[s],P[:,s],W[s],R,t,5);A,b=mats(W[s],R,t);d=np.linalg.norm(np.einsum('tiab,ib->tia',A,V[s])+b-P[:,s],axis=2);bad=np.percentile(d,90,axis=0)>.008;s=s[~bad]
    r=V.copy();r[s]=rest(r[s],P[:,s],W[s],R,t,1.);out=(soft==0);out[s]=False;near=cKDTree(V[soft>0]).query(V[out])[1] if out.any() else [];soft[out]=soft[soft>0][near];print(out.sum(),'points of his skin go with the clothes they lie under');return R,t,V,r,W,soft
def clothes(P,R,t,V,r,W,soft,free,rounds=3,batch=4,last=5):
    nb=W.shape[1];w=W.copy();t0=time.time();sub=slice(None,None,2)
    for g in range(1,soft.max()+1):
        c=np.nonzero(soft==g)[0];near=np.nonzero(W[c].max(0)>.02)[0];hub=np.nonzero(W[c].sum(0)>1.)[0];near=np.union1d(near,hub);m=len(near);Rc=R[:,near];tc=t[:,near];Pc=P[:,c];rc=V[c].copy();cen=np.zeros((0,3));nn=cKDTree(V[c]).query(V[c],30)[1]
        def sh():
            B=Rc.shape[1];far=np.linalg.norm(cen[None]-V[c][:,None],axis=2);return shares(rc,Pc[sub],B,Rc[sub],tc[sub],[np.r_[np.arange(m),m+np.argsort(far[i])[:9]].astype(int) for i in range(len(c))])
        def off(): A,b=mats(wc,Rc,tc);return np.linalg.norm(np.einsum('tiab,ib->tia',A,rc)+b-Pc,axis=2)
        wc=sh();rc=rest(rc,Pc[sub],wc,Rc[sub],tc[sub]);wc=sh()
        while True:
            more=len(cen)<free
            if more:
                q=(off()**2).sum(0)[nn].mean(1)
                for _ in range(min(batch,free-len(cen))):
                    a=int(np.argmax(q));i=nn[a];a0=rc[i].mean(0);b0=Pc[:,i].mean(1);R1=best_turn(np.einsum('ia,tib->tab',rc[i]-a0,Pc[:,i]-b0[:,None]));Rc=np.concatenate([Rc,R1[:,None]],1);tc=np.concatenate([tc,(b0-np.einsum('tab,b->ta',R1,a0))[:,None]],1);cen=np.r_[cen,V[c[a]][None]];q=q*(1-np.exp(-(np.linalg.norm(V[c]-V[c[a]],axis=1)/.12)**2))
            for _ in range(rounds if more else last):
                if not free: break
                wc=sh();rc=rest(rc,Pc[sub],wc,Rc[sub],tc[sub]);f=np.arange(m,Rc.shape[1]);cen=(wc[:,f].T@V[c]+cen*1e-3)/(wc[:,f].sum(0)+1e-3)[:,None]
                A,b=mats(wc[:,:m],Rc[:,:m],tc[:,:m]);Rc[:,f],tc[:,f]=lay(rc,Pc-np.einsum('tiab,ib->tia',A,rc)-b,wc[:,f],Rc[:,f],tc[:,f],5)      # only the clothes' own bones may move
            if not more: break
        said(f'clothes {g}, {len(c)} points, {len(cen)} bones, {time.time()-t0:.0f} s',off());full=np.zeros((len(V),len(cen)));full[c]=wc[:,m:];w[c]=0;w[c[:,None],near[None]]=wc[:,:m];w=np.hstack([w[:,:R.shape[1]],full]);r[c]=rc;R=np.concatenate([R,Rc[:,m:]],1);t=np.concatenate([t,tc[:,m:]],1)
    return R,t,r,w
def folds(P,N,R,t,r,w,soft,K):
    """rest directions, and the K shapes that say most of what is still off -> n0, r, what each clothes point adds in each shape, how much of each at each moment"""
    A,b=mats(w,R,t);n0=unit(unit(np.einsum('tiba,tib->tia',A,N)).sum(0));c=np.nonzero(soft)[0]
    Ac,bc=A[:,c],b[:,c];E=np.einsum('tiab,tib->tia',np.linalg.pinv(Ac,rcond=.1),P[:,c]-np.einsum('tiab,ib->tia',Ac,r[c])-bc);D=unit(np.einsum('tiba,tib->tia',Ac,N[:,c]))-n0[c];C=np.concatenate([E,D*DIR],2).reshape(len(P),-1);m=C.mean(0);U,s,Vt=np.linalg.svd(C-m,full_matrices=False)
    r=r.copy();n0=n0.copy();m=m.reshape(len(c),6);r[c]+=m[:,:3];n0[c]+=m[:,3:]/DIR
    F=Vt[:K].reshape(K,len(c),6);a=U[:,:K]*s[:K];big=np.abs(F).max((1,2)) if K else np.zeros(0);return n0,r,c,F/big[:,None,None],a*big
def drawn(R,t,r,n0,w,c,F,a):
    """as the shader does it"""
    A,b=mats(w,R,t);x=np.repeat(r[None],len(R),0);n=np.repeat(n0[None],len(R),0)
    if len(F): f=np.einsum('tk,kia->tia',a,F);x[:,c]+=f[:,:,:3];n[:,c]+=f[:,:,3:]/DIR
    return np.einsum('tiab,tib->tia',A,x)+b,unit(np.einsum('tiab,tib->tia',cof(A),n))
def when(P,sec,rows,hands=None):
    """the seconds of the rows: the card goes in a straight line from row to row, so they lie close together where he is swift and far apart where he is slow (spacing as 1 / root of how much his way bends)"""
    d=np.linspace(0,sec,int(sec*192)+1);X=curve(P,sec,d);a=np.percentile(np.linalg.norm(X[2:]-2*X[1:-1]+X[:-2],axis=2),97,axis=1)*192**2
    if hands is not None: h=curve(hands,sec,d);a=np.maximum(a,np.linalg.norm(h[2:]-2*h[1:-1]+h[:-2],axis=2).max(1)*192**2*1.5)      # (his fists are on a rope: they count more)
    a=np.r_[a[0],a,a[-1]];a=np.sqrt(np.convolve(np.pad(a,12,'edge'),np.ones(25)/25,'valid'));a+=a.mean()*.2;s=np.r_[0,np.cumsum((a[1:]+a[:-1])/2)];return np.interp(np.linspace(0,s[-1],rows),s,d)
def main():
    a=[x for x in sys.argv[1:] if '=' not in x];o=dict(x.split('=') for x in sys.argv[1:] if '=' in x);free,K,rate=int(o.get('free',32)),int(o.get('folds',8)),float(o.get('rate',24));H,get=read(a[0]);k=np.load(a[1]);n,m=H['man']['n'],int(H['count']);sec=H['seconds']
    P12=get(H['man']['data'],'<f2').reshape(-1,4)[:m*n,:3].reshape(m,n,3).astype(float);N12=get(H['man_n']['data'],'u1').reshape(-1,4)[:m*n,:3].reshape(m,n,3)/127.5-1.;rows=int(round(sec*rate))+1;tf=when(P12,sec,rows,np.array(H['hands'],float).reshape(m,-1,3) if 'hands' in H else None);P=curve(P12,sec,tf);N=unit(curve(N12,sec,tf));fps=float(k['fps'])
    size=lambda B,K,c:(B*16*(rows+1)+c*K*8+(K+3)//4*8*(rows+1))/1e6
    R,t,V,r0,W,soft=skin(P,k,tf,fps)
    for free in ((0,8,16,32,48) if 'table' in a else (free,)):
        R1,t1,r,w=clothes(P,R.copy(),t.copy(),V,r0.copy(),W,soft,free)
        for q in ((0,4,8,16,32) if 'table' in a else (K,)):
            n0,rr,c,F,am=folds(P,N,R1,t1,r,w,soft,q);X,Y=drawn(R1,t1,rr,n0,w,c,F,am);d=np.linalg.norm(X-P,axis=2);g=np.degrees(np.arccos(np.clip((Y*N).sum(2),-1,1)))
            said(f'{free} free bones a piece, {q} folds, {size(R1.shape[1],q,len(c)):.2f} MB: all',d);said('      clothes',d[:,c]);print('      directions, degrees: skin mean %.1f, clothes mean %.1f, 95%% %.1f'%(np.delete(g,c,1).mean(),g[:,c].mean(),np.percentile(g[:,c],95)),flush=True)
    if 'table' in a: return
    # ---- written down: turns as four numbers (the short way from row to row), places of each bone's middle, both beside its middle at rest
    B=R1.shape[1];mid=(w.T@rr)/np.maximum(w.sum(0),1e-9)[:,None];q=np.array([Ro.from_matrix(R1[:,j]).as_quat() for j in range(B)]).transpose(1,0,2)
    for i in range(1,rows): q[i][(q[i]*q[i-1]).sum(1)<0]*=-1
    p=np.einsum('tjab,jb->tja',R1,mid)+t1;about=np.round((p.min((0,1))+p.max((0,1)))/2,2);tex=np.zeros((rows+1,B*2+(K+3)//4,4),np.float32);tex[0,1:B*2:2,:3]=mid;tex[1:,0:B*2:2]=q;tex[1:,1:B*2:2,:3]=p-about
    for f in range(K): tex[1:,B*2+f//4,f%4]=am[:,f]
    jj=np.argsort(-w,axis=1)[:,:MOST];ww=np.take_along_axis(w,jj,1);wi=np.floor(ww*255+.5).astype(int);wi[:,0]+=255-wi.sum(1);cell=np.zeros((len(c),max(K*2,1),4),np.uint8);cell[...]=128
    for f in range(K): cell[:,f*2,:3]=np.round(F[f][:,:3]*127+128).clip(1,255);cell[:,f*2+1,:3]=np.round(F[f][:,3:]*127+128).clip(1,255)
    blob=[];pos=0;head={x:H[x] for x in H if x not in('man','man_n','man_mesh')}
    def add(x,ty):
        nonlocal pos;b=np.ascontiguousarray(x,ty).tobytes();blob.append(b);pos+=len(b);return [pos-len(b),len(b)]
    M=H['man_mesh'];pt=get(M['pt'],'<f4').reshape(-1,2);ci=pt[:,1].astype(int);place=np.full(n,-1);place[c]=np.arange(len(c))
    head['bones']=dict(w=tex.shape[1],h=rows+1,n=B,data=add(tex.astype(np.float16),'<f2'));head['folds']=dict(w=cell.shape[1],h=len(c),n=K,data=add(cell,'u1'))
    head['man_mesh']=dict(index=add(get(M['index'],'<i4'),'<i4'),uv=add(get(M['uv'],'<f4'),'<f4'),v=add(get(M['v'],'<f4'),'<f4'),n=add(get(M['n'],'<f4'),'<f4'),pt=add(np.c_[pt[:,0],place[ci]],'<f4'),rest=add(rr[ci],'<f4'),rest_n=add(n0[ci],'<f4'),who=add(jj[ci],'u1'),share=add(wi[ci],'u1'),point=add(ci,'<i4'))
    head.update(rows=rows,times=np.round(tf,4).tolist(),about=about.tolist(),dir=DIR);j=json.dumps(head).encode();open(a[2],'wb').write(np.array([len(j)],'<i4').tobytes()+j+b''.join(blob));print('%d bones, %d rows, %d clothes points, written: %.2f MB of pictures'%(B,rows,len(c),(tex.size*2+cell.size)/1e6))
if __name__=='__main__': main()
