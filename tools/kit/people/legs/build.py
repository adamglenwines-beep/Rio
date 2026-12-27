"""build.py MOVE.bin SKEL.npz OUT.bin PICTURES_FOLDER [folds=32] [rate=26] [fresh]: a man's movement with solid legs, new trousers, boots and shirt, in one go (Adam, 26 Dec 2026).
MOVE.bin, SKEL.npz as for ../bones/pack_bones.py. Runs with the workshop's python (body.py, gar.py: see gozzo_new/README.md); WORK = a folder for what is worked out on the way, with drape.so in it
(cc -O3 -march=native -shared -fPIC drape.c -o drape.so -lm).
1. his own bones and his skin (head, arms, hands) as pack_bones.py has them; the bones under his clothes as the movement was made, for the skin there was cut away and says nothing
2. trousers and shirt round his real body, and through the whole movement; 3. turned-up ends, boots, neckband, lids; 4. painted; 5. written down."""
import sys,os,pickle,time;HERE=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[HERE,HERE+'/../bones']
import shop,numpy as np
from pose import *
from scipy.ndimage import gaussian_filter1d as g1
from scipy.spatial import cKDTree
from scipy.spatial.transform import Rotation as Ro
from PIL import Image
import pack_bones as K,garment as Ga,shirt as Sh,drape as D,cloth as Cl,pack_legs as Pk,under
G=Pk.G;WORK=os.environ.get('WORK','/tmp')+'/';SHIRT=['spine_03','clavicle_l','clavicle_r','upperarm_l','upperarm_r','neck_01'];OWN=('pelvis','spine','thigh','calf','upperarm','clavicle','neck')
OLD=('trousers','waist','tcuff0','tcuff1','upperl','upperr','solel','soler','shirt','neck','scuff0','scuff1')
def his(H,get,skel,J,rate):
    k=np.load(skel);n,m=H['man']['n'],int(H['count']);sec=H['seconds'];fps=float(k['fps'])
    P12=get(H['man']['data'],'<f2').reshape(-1,4)[:m*n,:3].reshape(m,n,3).astype(float);N12=get(H['man_n']['data'],'u1').reshape(-1,4)[:m*n,:3].reshape(m,n,3)/127.5-1.;rows=int(round(sec*rate))+1;tf=K.when(P12,sec,rows,np.array(H['hands'],float).reshape(m,-1,3));P=K.curve(P12,sec,tf);N=K.unit(K.curve(N12,sec,tf))
    R,t,V,r0,W,soft=K.skin(P,k,tf,fps);R0=np.einsum('ab,tjbc,dc->tjad',G,k['R'].astype(float),G);t0=k['t'].astype(float)@G.T;x=np.clip(tf*fps,0,len(R0)-1);i=np.minimum(x.astype(int),len(R0)-2);u=x-i;Rs=R.copy();ts=t.copy()
    for j,b in enumerate(k['BN']):                           # smoothed as the drawn points are
        if b.split('_')[0] in OWN:
            q=Ro.from_matrix(R0[:,j]).as_quat()
            for a in range(1,len(q)): q[a]*=-1 if q[a]@q[a-1]<0 else 1
            Rq=Ro.from_quat(g1(q,.7,axis=0,mode='nearest'));d=(Rq[1:]*Rq[:-1].inv()).as_rotvec();Rs[:,j]=(Ro.from_rotvec(d[i]*u[:,None])*Rq[i]).as_matrix()
            c=J[b]@G.T;p=g1(np.einsum('tab,b->ta',R0[:,j],c)+t0[:,j],.7,axis=0,mode='nearest');ts[:,j]=K.curve(p,(len(p)-1)/fps,tf)-np.einsum('tab,b->ta',Rs[:,j],c)
    return dict(tf=tf,rows=rows,P=P,N=N,R=R,t=t,r=r0,W=W,Rs=Rs,ts=ts,V=V)
class Body:
    """his bare body at rest, and what of it matters to which piece of clothing"""
    def __init__(s):
        B=bd.man();s.J=B.J;Vb,Fb=compact(B.V,[F[i] for i in bodyfaces]);s.V,Fd=subdiv(Vb,Fb,1);s.N=normals(s.V,Fd);s.W=weights(B,s.V);of=lambda *k:s.W[:,[i for i,b in enumerate(BN) if any(q in b for q in k)]].sum(1);hand=('hand','index','middle','ring','pinky','thumb')
        s.low=(of('arm',*hand)<.3)&(s.V[:,2]<1.15);s.high=(of('lowerarm',*hand)<.55)&(of('head')<.5)&(s.V[:,2]>.90);bs=s.W[s.low][:,[BI['pelvis'],BI['spine_01'],BI['spine_02']]];tr=cKDTree(s.V[s.low])
        def back(X): q=bs[tr.query(X,k=12)[1]].mean(1);t=q.sum(1,keepdims=True);return q[:,1:]/np.maximum(t,.05)*np.clip((X[:,2]-.93)/.05,0,1)[:,None]*(t>.05)
        s.back=back;g=lambda *k:of(*k)[:,None];s.Wt=np.c_[g('pelvis','thigh','calf','foot','ball'),g('spine_01'),g('spine_02'),g('spine_03'),g('clavicle_l'),g('clavicle_r'),*[s.W[:,[BI[b] for b in BN if b.endswith('_'+q) and any(x in b for x in('upperarm','lowerarm',*hand))]].sum(1)[:,None] for q in 'lr'],g('neck','head')];s.Wt/=s.Wt.sum(1,keepdims=True)      # pelvis, back (3), collar bones, upper arms, neck
def main():
    a=[x for x in sys.argv[1:] if '=' not in x];o=dict(x.split('=') for x in sys.argv[1:] if '=' in x);B=Body();f=WORK+'man.pkl';H,get=K.read(a[0])
    if 'fresh' in a or not os.path.exists(f): pickle.dump(his(H,get,a[1],B.J,float(o.get('rate',26))),open(f,'wb'))
    dress(pickle.load(open(f,'rb')),H,get,a[2],a[3],int(o.get('folds',32)),B)
def shut(X,W,R,t,V,joins,what='',leave={}):
    """the cloth hangs the same where two pieces of the movement meet: carried over, seen from the figure at rest. goal: a row, or a name: the cloth as another movement left it there (WORK/../joins/name.npz; leave: name -> row)"""
    way=WORK+'../joins/'
    def seen(f): A=np.einsum('ij,jab->iab',W,R[f]);return A,np.einsum('iab,ib->ia',np.linalg.pinv(A,rcond=.2),X[f]-np.einsum('iab,ib->ia',A,V)-W@t[f])
    for end,goal,near,back in joins:
        if isinstance(goal,str) and not os.path.exists(way+goal+'.npz'): print('  not there yet:',goal);continue
        S={f:seen(f) for f in {end}|set(near)};to=np.load(way+goal+'.npz')[what] if isinstance(goal,str) else seen(goal)[1]
        d=to-S[end][1];n=len(near);print('  joined %d to %s: the cloth %.1f mm apart, 99%% %.1f'%(end,goal,np.linalg.norm(d,axis=1).max()*1e3,np.percentile(np.linalg.norm(d,axis=1),99)*1e3))
        for f in near: u=1-abs(f-end)/n;X[f]+=np.einsum('iab,ib->ia',S[f][0],d*(u*u*(3-2*u)))
    for name,f in leave.items():
        os.makedirs(way,exist_ok=True);old=dict(np.load(way+name+'.npz')) if os.path.exists(way+name+'.npz') else {};old[what]=seen(f)[1];np.savez(way+name+'.npz',**old)
    return X
def dress(b,H,get,out,pics,KF,B):
    """b: his bones and his skin at every moment (his(), more.py), and maybe in what order the cloth goes through them (take: rows, clock: seconds, pick: where each row is found again, joins)"""
    J=B.J;so=WORK+'drape.so';a=[None,None,out,pics]
    tf=b['tf'];rows=b['rows'];take=b.get('take',np.arange(rows));clock=b.get('clock',tf);L=sorted(pickle.load(open(shop.S+'w/man_low.pkl','rb'))['L'],key=lambda x:x['name'] in('shirt','neck'));part={x['name']:x for x in L}
    # ---- the bones: his own 52, those of the trousers (half-way ones at hip and knee), those of the shirt
    R=np.einsum('ba,tjbc,cd->tjad',G,b['Rs'],G);t=b['ts']@G;R52=np.einsum('ba,tjbc,cd->tjad',G,b['R'],G);t52=b['t']@G
    for q in BN:                                             # (neck, collar bones and upper arms were clothed as well: the skin that shows says little about them)
        if q.split('_')[0] in('spine','neck','clavicle','upperarm'): R52[:,BI[q]]=R[:,BI[q]];t52[:,BI[q]]=t[:,BI[q]]
    R,t,R52,t52=R[take],t[take],R52[take],t52[take];mv=D.Move(R,t,BN,J);ix=[BI[q] for q in SHIRT];Ra=np.concatenate([R52,mv.R,R[:,ix]],1);ta=np.concatenate([t52,mv.t,t[:,ix]],1);NAME=list(BN)+['t_'+q for q in Ga.BONES]+['s_'+q for q in SHIRT];no={q:i for i,q in enumerate(NAME)};nb=len(NAME)
    for q in 'lr': no['t_foot_'+q]=no['foot_'+q]             # the boots, and the trouser ends on them, go with his feet as they are drawn
    full=lambda w,names:sum((np.outer(w[:,i],np.eye(nb)[no[q]]) for i,q in enumerate(names)),np.zeros((len(w),nb)))
    TB=['t_'+q for q in Ga.BONES];SB=['t_pelvis','t_spine_01','t_spine_02']+['s_'+q for q in SHIRT]
    # ---- trousers
    g=Ga.build(J,Ga.Skin(B.V[B.low],B.N[B.low]));Wt=full(Ga.shares(g['X'],J,B.back),TB);bl,bn=D.posed(B.V[B.low],B.N[B.low],full(Ga.shares(B.V[B.low],J,B.back),TB),Ra,ta);X,_=D.run(g['X'],Wt,Ra,ta,D.trouser_threads(g),*D.trouser_room(g),lambda f:(bl[f],bn[f]),so,clock,name='trousers')
    # ---- shirt: over his bare trunk and arms and over the trousers
    nk=np.asarray(part['neck']['V']).reshape(5,20,3)[3];ac=np.arctan2(nk[:,0],nk[:,1]-nk[:,1].mean());i=np.argsort(ac);neck=lambda x:np.stack([np.interp((x+np.pi)%(2*np.pi)-np.pi,ac[i],nk[i,c],period=2*np.pi) for c in range(3)],1);arm=[]
    for q in 'lr':
        p,e=J['upperarm_'+q],J['lowerarm_'+q];ax=(e-p)/np.linalg.norm(e-p);v=B.V[B.W[:,BI['upperarm_'+q]]>.4]-p;s=v@ax;m=np.abs(s-Sh.SLEEVE-.012)<.022;r=(v-np.outer(s,ax))[m];c=r.mean(0);th=np.linalg.norm(r-c,axis=1).mean()
        v=b['V']@G;m=(np.concatenate([np.full(len(x['V']),x['name'],object) for x in L])=='hands')&(np.abs((v-p-ax*Sh.SLEEVE)@ax)<.035)&(np.linalg.norm(v-p-ax*Sh.SLEEVE-c,axis=1)<.09);j=BI['upperarm_'+q];x=np.einsum('tba,tnb->tna',R[:,j],b['P'][take][:,m]@G-t[:,j][:,None])-p;x-=(x@ax)[...,None]*ax;c=x.mean((0,1));print('arm %s in its sleeve: thick %.0f mm, farthest from the middle %.0f mm'%(q,th*1e3,np.linalg.norm(x-c,axis=2).max()*1e3));arm.append((p+c,ax,max(th,np.percentile(np.linalg.norm(x-c,axis=2),97))-.004))
    cov=g['X'][:,2]>.86;gn=Ga.normals(g['X'],g['q']);sh=Sh.build(J,Ga.Skin(np.r_[B.V[B.high],g['X'][cov]],np.r_[B.N[B.high],gn[cov]]),neck,arm);Xs=sh['X'];ns=len(Xs);sn=Ga.normals(Xs,sh['q']);print('shirt faces out: trunk %.2f, sleeves %.2f'%tuple((((Xs[k]-Xs[k].mean(0)*[1,1,0]-[0,0,1]*Xs[k])*sn[k]).sum(1)>0).mean() if z else np.mean([((Xs[q]-Xs[q].mean(0))*sn[q]).sum(1).mean()>0 for q in sh['sleeve'][:,4]]) for k,z in((sh['body'][4],1),(None,0))));w=B.Wt[B.high][cKDTree(B.V[B.high]).query(Xs,k=10)[1]].mean(1);E=sh['E'];deg=np.bincount(E.ravel(),minlength=ns)[:,None]
    for _ in range(6): q=np.zeros_like(w);np.add.at(q,E[:,0],w[E[:,1]]);np.add.at(q,E[:,1],w[E[:,0]]);w=w*.4+q/deg*.6
    for s in(0,1):
        for j in range(1,Sh.Q): u=np.clip((j-Sh.Q+5)/3.,0,1);k=sh['sleeve'][s,j];w[k]*=1-u;w[k,6+s]+=u
    w[np.arange(ns)[:,None],np.argsort(-w,1)[:,4:]]=0;w/=w.sum(1,keepdims=True);Ws=full(w,SB);u=.7*np.clip((1.045-Xs[:,2])/.085,0,1)*(Xs[:,2]<1.05);Ws=Ws*(1-u[:,None])+Wt[cov][cKDTree(g['X'][cov]).query(Xs,k=24)[1]].mean(1)*u[:,None]      # the lower end lies on hip and thigh, and goes up with a lifted knee
    Ws[np.arange(ns)[:,None],np.argsort(-Ws,1)[:,4:]]=0;Ws/=Ws.sum(1,keepdims=True);bh,bhn=D.posed(B.V[B.high],B.N[B.high],full(B.Wt[B.high],SB),Ra,ta)
    XS,_=D.run(Xs,Ws,Ra,ta,Sh.threads(sh),*Sh.free(sh),lambda f:(np.r_[bh[f],X[f][cov]],np.r_[bhn[f],Ga.normals(X[f],g['q'])[cov]]),so,clock,down=.00003,even=.05,name='shirt')
    T=np.concatenate([sh['q'][:,[0,1,2]],sh['q'][:,[0,2,3]]]);up=np.where(np.isin(np.arange(ns),sh['body'][:Sh.A0+2]),Xs[:,2]-Sh.HEM,1.);X=under.tuck(XS,T,up,X,cov)
    if 'pick' in b: k=b['pick'];Ra,ta,X,XS=Ra[k],ta[k],shut(X[k],Wt,Ra[k],ta[k],g['X'],b['joins'],'trousers',b.get('leave',{})),shut(XS[k],Ws,Ra[k],ta[k],Xs,b['joins'],'shirt',b.get('leave',{}))
    hem,h1=sh['body'][0],sh['body'][1]                       # the shirt's lower end is turned in: a rounded edge and a finger's breadth of the inside
    def lip(x): n=Ga.normals(x,sh['q'])[hem];u=x[h1]-x[hem];u/=np.linalg.norm(u,axis=1,keepdims=True);return np.r_[x,x[hem]-n*.0035-u*.001,x[hem]-n*.0045+u*.020]
    XS=np.array([lip(x) for x in XS]);Xs=lip(Xs);Ws=np.r_[Ws,Ws[hem],Ws[hem]];l1,l2=ns+np.arange(Sh.M),ns+Sh.M+np.arange(Sh.M)
    # ---- one list of points and triangles
    V=[g['X'],Xs];W=[Wt,Ws];tag=[np.full(g['n'],2.),np.full(len(Xs),1.)];parts=[['trousers',0,g['n']],['shirt',g['n'],len(Xs)]];C=[(0,0),(0,1),(1,1),(1,0)];Q=[];U=[];o_=g['n']+len(Xs);ncl=o_;flat=Cl.RECT['flat']
    def quads(q,u):
        for x,y in zip(q,u): Q.extend([[x[0],x[1],x[2]],[x[0],x[2],x[3]]]);U.extend([[y[0],y[1],y[2]],[y[0],y[2],y[3]]])
    quads(g['q'],[[Cl.uv('leg%d'%s,j+c,i+d,Ga.H+Ga.P-1,Ga.N) for c,d in C][::-1 if s else 1] for s,j,i in g['sq']])
    quads(sh['q']+g['n'],[[Cl.uv(*(('torso',j+c,i+d,Sh.T,Sh.M) if s==0 else('arm%d'%(s-1),j+c,i+d,Sh.Q,Sh.K))) for c,d in((0,1),(0,0),(1,0),(1,1))] for s,j,i in sh['sq']])
    for lo,hi,a0,a1 in((l1,hem,.5,0.),(l2,l1,1.4,.5)): quads([[lo[(i+1)%Sh.M]+g['n'],lo[i]+g['n'],hi[i]+g['n'],hi[(i+1)%Sh.M]+g['n']] for i in range(Sh.M)],[[Cl.uv('torso',r,i+d,Sh.T,Sh.M) for r,d in((a0,1),(a0,0),(a1,0),(a1,1))] for i in range(Sh.M)])
    def ring(pic,R_,flip,what,w,tg,lid=False):
        """rows of points round something; w: shares, one row for all or one a point; lid: closed at row 0"""
        nonlocal o_
        r,k=R_.shape[:2];q=Ga.rows_q(r,k)+o_;u=[[Cl.uv(pic,j+c,i+d,r,k) for c,d in C] for j in range(r-1) for i in range(k)]
        if flip: q=q[:,::-1];u=[x[::-1] for x in u]
        quads(q,u);p=R_.reshape(-1,3);n=r*k;w=np.tile(w,(n,1)) if w.ndim==1 else w
        if lid:
            p=np.vstack([p,R_[0].mean(0)]);x,y,w_,h=flat;at=lambda v:((x+w_/2+(v[0]-R_[0,:,0].mean())*2000)/Cl.W,(y+h/2+(v[1]-R_[0,:,1].mean())*900)/Cl.Hh)
            for i in range(k): z=[o_+(i+1)%k,o_+i,o_+n];z=z[::-1] if flip else z;Q.append(z);U.append([at(p[c-o_]) for c in z])
            w=np.vstack([w,w[:k].mean(0)]);n+=1
        V.append(p);W.append(w);tag.append(np.full(n,tg));parts.append([what,o_,n]);o_+=n
    m=np.array([-1,1,1.]);one=lambda q:np.eye(nb)[no[q]];cu=[Ga.cuff(g['X'][g['leg'][s,0]],np.array([0,0,1.]),3+s) for s in(0,1)];up_,sole=Ga.boot();ed=[Ga.cuff(sh['X'][sh['ends'][s]],-arm[s][1],1+s,.76,.8,.50) for s in(0,1)];nb_=Sh.neckband(sh)
    def turned(R_):                                          # does a ring of squares, laid as rows_q has it, face outward?
        q=Ga.rows_q(*R_.shape[:2]);x=R_.reshape(-1,3);j=3*R_.shape[1];c=q[j:j+R_.shape[1]];n=np.cross(x[c[:,2]]-x[c[:,0]],x[c[:,3]]-x[c[:,1]]);return ((x[c].mean(1)-x[c].mean((0,1)))*n).sum()<0
    for s,q in((0,'l'),(1,'r')):
        w=Wt[g['leg'][s,0]].mean(0);ring('cuff',cu[s],turned(cu[s]),'cuff_'+q,w/w.sum(),2.);ring('edge',ed[s],turned(ed[s]),'edge_'+q,one('s_upperarm_'+q),1.)
        for n_,R_ in(('upper',up_),('sole',sole)): b3=Ga.boot_shares(R_.reshape(-1,3),J);ring(n_,R_*(m if s else 1),turned(R_*(m if s else 1)),n_+'_'+q,full(b3,['foot_'+q,'ball_'+q,'t_calf_'+q]),0.,n_=='sole')
    ring('band',nb_,turned(nb_),'neckband',np.tile(Ws[sh['body'][-1]],(len(nb_),1)),1.)
    top=np.r_[g['hip'][0,-1],g['hip'][1,-1][::-1][1:-1]];V.append((g['X'][top].mean(0)-[0,0,.02])[None]);W.append(Wt[top].mean(0)[None]);tag.append(np.full(1,2.));uvc=[Cl.uv('leg0',Ga.H+Ga.P-2,18,Ga.H+Ga.P-1,Ga.N)]*3
    for i in range(len(top)): Q.append([top[i],top[(i+1)%len(top)],o_]);U.append(uvc)
    parts.append(['lid',o_,1]);V,W,tag=np.concatenate(V),np.concatenate(W),np.concatenate(tag);Q,U=np.array(Q),np.array(U,float);W[np.arange(len(W))[:,None],np.argsort(-W,1)[:,4:]]=0;W/=W.sum(1,keepdims=True)
    c,nm=Cl.paint(g,cu,up_,sole,sh,ed[0],nb_);Image.fromarray(c).save(a[3]+'/legs_c.webp',quality=92,method=4);Image.fromarray(nm).save(a[3]+'/legs_n.webp',quality=94,method=4)
    # ---- in the game's space, and told: bones, and a few folds for the cloth
    Rg=np.einsum('ab,tjbc,dc->tjad',G,Ra,G);tg=ta@G.T;VG=V@G.T;A,at=K.mats(W,Rg,tg);Pp=np.einsum('tiab,ib->tia',A,VG)+at;Pp[:,:ncl]=np.concatenate([X,XS],1)@G.T;Np=K.norms(Pp,Q);cl=np.zeros(len(V),int);cl[:ncl]=1
    r_n,r_,cc,Fo,am=K.folds(Pp,Np,Rg,tg,VG,W,cl,KF);Xd,Yd=K.drawn(Rg,tg,r_,r_n,W,cc,Fo,am);e=np.linalg.norm(Xd-Pp,axis=2);K.said('trousers, %d folds for all: off the settled cloth'%KF,e[:,:g['n']]);K.said('shirt',e[:,g['n']:ncl])
    f0=int(np.argmin(abs(tf-6.)));ci,uv,idx=Pk.corners(Q,U);new=dict(name='clothes',index=idx[:,::-1].ravel(),ci=ci,uv=uv,tag=tag,v=Pp[f0],n=Np[f0],rest=r_,rest_n=r_n,w=W,F=Fo,am=am,cloth=cc,point=np.arange(len(V)),parts=parts)
    # ---- him without what he wore
    M=H['man_mesh'];pt=get(M['pt'],'<f4').reshape(-1,2);ci=pt[:,1].astype(int);ix=get(M['index'],'<i4').reshape(-1,3);nam=np.concatenate([np.full(len(x['V']),x['name'],object) for x in L]);old=np.isin(nam.astype(str),OLD)|((nam=='hands')&(b['V'][:,1]<.5));ix=ix[~old[ci[ix]].any(1)];use,inv=np.unique(ix,return_inverse=True)
    own=b['W'][:,[i for i,q in enumerate(BN) if q.split('_')[0] in('spine','neck','clavicle','upperarm')]].sum(1)>.25;b['r'][own]=b['V'][own]
    w=np.c_[b['W'],np.zeros((len(b['W']),nb-len(BN)))];A,at=K.mats(w,Rg,tg);n0=K.unit(K.unit(np.einsum('tiba,tib->tia',A,b['N'])).sum(0));e=np.linalg.norm(np.einsum('tiab,ib->tia',A,b['r'])+at-b['P'],axis=2);k=~old;K.said('his skin: off where it was',e[:,k]);K.said('   hands and lower arms',e[:,k&(nam=='hands')&(b['V'][:,1]<1.13)]);K.said('   head',e[:,k&(nam!='hands')&(b['V'][:,1]>1.5)])
    for q,(f,m) in H.get('clips',{}).items(): z=e[f:f+m];hd=k&(nam=='hands')&(b['V'][:,1]<1.13);tp=k&(nam!='hands')&(b['V'][:,1]>1.5);print('   %-7s mean %.1f; hands 99%% %.1f, largest %.1f at row %d; head 99%% %.1f, largest %.1f at row %d'%(q,z[:,k].mean()*1e3,np.percentile(z[:,hd],99)*1e3,z[:,hd].max()*1e3,z[:,hd].max(1).argmax(),np.percentile(z[:,tp],99)*1e3,z[:,tp].max()*1e3,z[:,tp].max(1).argmax()))
    h2=len(b['P'])//2;ta_=np.zeros(len(w));ta_[ci]=pt[:,0];man=dict(name='man',index=inv.ravel(),ci=ci[use],uv=get(M['uv'],'<f4').reshape(-1,2)[use],tag=ta_,v=b['P'][h2],n=b['N'][h2],rest=b['r'],rest_n=n0,w=w,F=np.zeros((0,1,6)),am=np.zeros((rows,0)),cloth=np.zeros(0,int),point=np.arange(len(w)))
    Pk.write(a[2],H,get,rows,tf,[man,new],Rg,tg);pickle.dump(dict(Pp=Xd,Q=Q,U=U,parts=parts,tf=tf,V=V,W=W,X=X,XS=XS,R=Ra,t=ta,g=g,sh=sh),open(WORK+'clothes.pkl','wb'))
if __name__=='__main__': main()
