"""Numbers about the movement as the game plays it (net.bin: the kept moments and the curve through them), 48 times a second: does each closed hand hold
the net or the line, do the feet stay where they are, does the net go through him, the child, the boat; how large the largest jump is at each join."""
import shop,sys,json,pickle,numpy as np
from cast import *
from scipy.spatial import cKDTree as KD
S=shop.S;raw=open(S+'net.bin','rb').read();n=int.from_bytes(raw[:4],'little');H=json.loads(raw[4:4+n]);base=4+n;Gi=np.array([[1,0,0],[0,0,-1],[0,1,0.]])
def tex(h,m): a=np.frombuffer(raw,'<f2',h['data'][1]//2,base+h['data'][0]).reshape(-1,4);return a[:m*h['n']].reshape(m,h['n'],4).astype(np.float32)
A=tex(H['man'],len(H['times']))[...,:3]@Gi.T;B=tex(H['net'],H['parts'][3]);B=B[...,:3]@Gi.T;NR,NS,NL=H['NR'],H['NS'],H['NL'];N=NR*NS;at=np.array(H['times']);pt=H['parts'];W=H['when']
idx=np.frombuffer(raw,'<i4',H['man_mesh']['index'][1]//4,base+H['man_mesh']['index'][0]);p_=np.frombuffer(raw,'<f4',H['man_mesh']['pt'][1]//4,base+H['man_mesh']['pt'][0]).reshape(-1,2);T=p_[idx,1].astype(int).reshape(-1,3)[:,::-1]
exec(compile(open(__file__.replace('check.py','moments.py')).read().split("# ---- which moments")[1].split("hand=D[")[0],'h','exec'))
def played(Y,t):
    a,z=(0,pt[1]) if t<W['up'] else (pt[1],pt[2]-1) if t<W['lay'] else (pt[2],pt[3]-1) if t<W['end'] else (pt[3],pt[4]-1);i=min(max(a,int(np.searchsorted(at[a:z+1],t,side='right'))-1+a),z-1);q=[max(a,i-1),i,i+1,min(z,i+2)];return np.tensordot(hermite(t,at[q]),Y[q],1)
P=pickle.load(open(S+'poses.pkl','rb'));names=pickle.load(open(S+'w/man_low.pkl','rb'))
sol=np.load(S+'solid.npz');SD,lo,c=sol['D'],sol['lo'],float(sol['c'])
def sd(X): i=np.clip(np.round((X-lo)/c).astype(int),0,np.array(SD.shape)-1);ok=((X>lo)&(X<lo+c*(np.array(SD.shape)-1))).all(1);return np.where(ok,SD[i[:,0],i[:,1],i[:,2]],9)
mv=Mover();b0=Bare(mv.f.B);ft=lambda t:{q:mv.feet[q](t) for q in 'lr'}
sole={q:np.where((b0.W[:,[i for i,nm in enumerate(BN) if nm in('ball_'+q,)]].sum(1)>.9))[0] for q in 'lr'}
ts=np.arange(0,W['end'],1/48);gap={q:[] for q in 'lr'};slip={q:[] for q in 'lr'};sinks=[];inb=[];ins=[];prev=None;stepmax=0
off={q:None for q in 'lr'};runs=[]
for t in ts:
    X=played(A,t);V=played(B,t);f=min(int(round(t*FPS)),len(P['H'])-1);h=P['H'][f];g0=int(t*FPS);u=t*FPS-g0;g1=min(g0+1,len(P['H'])-1);L=V[N:N+NL];ln=np.concatenate([L[:-1]*(1-k)+L[1:]*k for k in(0,.25,.5,.75)]);kd=KD(np.concatenate([V[:N],ln]))
    for q in 'lr':
        cen=P['H'][g0][q][0]*(1-u)+P['H'][g1][q][0]*u;closed=P['H'][g0][q][2]<.05 and P['H'][g1][q][2]<.05
        if closed and 4.2<t<W['lay']+1.0: gap[q].append((kd.query(cen)[0],t))
        p,yaw,z,heel,toe,w=mv.feet[q](t);m=X[sole[q]].mean(0)
        if w and z==0 and heel==0 and toe==0 and t>.9 and t<31:
            key=(round(p[0],3),round(p[1],3),round(yaw))
            if off[q] is None or off[q][0]!=key: off[q]=(key,[]);runs.append((q,off[q][1]))
            off[q][1].append((m,t))
        else: off[q]=None
    a_,b_,c_=X[T[:,0]],X[T[:,1]],X[T[:,2]];fn=np.cross(b_-a_,c_-a_);nn=np.zeros_like(X);[np.add.at(nn,T[:,k],fn) for k in range(3)];nn/=np.linalg.norm(nn,axis=1,keepdims=True)+1e-12
    d,i=KD(X).query(V[:N+NL],distance_upper_bound=.05);ok=np.isfinite(d);hands=np.stack([h['l'][0],h['r'][0]]);far=np.linalg.norm(V[:N+NL,None]-hands[None],axis=2).min(1)>.13
    dep=np.zeros(N+NL);dep[ok]=-((V[:N+NL][ok]-X[i[ok]])*nn[i[ok]]).sum(1);inb.append(((dep>.006)&far).sum());ins.append(((sd(V[:N+NL])<.004)&(V[:N+NL,2]>-.16)).sum()+0)
for q,r in runs:                                                     # against the middle of the time it stands there
    r=r[2:-2]
    if len(r)>4:
        o=np.median([m for m,_ in r],0)
        for m,t in r: slip[q].append((np.linalg.norm((m-o)[:2]),t));sinks.append((abs(m[2]-o[2]),t))
def top(L): m=max(L);return '%.1f cm at %.2f s; in 95 of 100 looks under %.1f cm'%(m[0]*100,m[1],np.percentile([x[0] for x in L],95)*100)
for q,nm in(('l','left'),('r','right')): print('the %s hand, closed: nearest cord at most'%nm,top(gap[q]));print('the %s foot, planted: moves at most'%nm,top(slip[q]))
print('a planted foot goes up or down at most',top(sinks));inb=np.array(inb);ins=np.array(ins)
print('of %d points of net and line, inside him by more than 6 mm: at most %d (at %.2f s), %.1f on average; touching or inside boat, child, crate: at most %d (at %.2f s), %.1f on average'%(N+NL,inb.max(),ts[inb.argmax()],inb.mean(),ins.max(),ts[ins.argmax()],ins.mean()))
j=lambda Y,a,b,m=None:np.linalg.norm((Y[a]-Y[b])[:m],axis=1).max()*1000
print('jump at the joins, mm: standing up into the throw %.1f (net %.1f), throw into throw %.1f (net %.1f), throw into laying away %.1f (net %.1f), net at the end and the beginning %.1f'%(j(A,pt[1],pt[1]-1) if 0 else np.linalg.norm(played(A,W['up']-1e-6)-played(A,W['up']),axis=1).max()*1000,np.linalg.norm((played(B,W['up']-1e-6)-played(B,W['up']))[:N+NL],axis=1).max()*1000,j(A,pt[2]-1,pt[1]),j(B,pt[2]-1,pt[1],N+NL),j(A,pt[2]-1,pt[2]),j(B,pt[2]-1,pt[2],N+NL),j(B,0,pt[3]-1,N+NL)))
for q in 'lr':
    g=np.array(gap[q]);b=np.where(g[:,0]>.03)[0]
    for r in np.split(b,np.where(np.diff(b)>1)[0]+1):
        if len(r): print(' ',q,'%.2f to %.2f s: up to %.1f cm'%(g[r[0],1],g[r[-1],1],g[r,0].max()*100))

# ---- the oars, laid in and put out: his hands round their handles, and the join with the sitting man at both ends
import oars as OA
raw_=np.array(H['oars'])@np.eye(9);O=raw_.reshape(len(raw_),2,3,3)@Gi.T;far=[]
fist_={q:np.where((b0.W[:,[i for i,nm in enumerate(BN) if nm in('hand_'+q,)]].sum(1)>.9))[0] for q in 'lr'}
for t in np.arange(W['end'],W['out'],1/48):
    w=OARS-(t-W['end']);x=(t-W['end'])/OARS*(len(O)-1);i=min(int(x),len(O)-2);o=O[i]*(1-x+i)+O[i+1]*(x-i);f=min(int(round((t)*FPS)),len(P['H'])-1);X=played(A,t)
    for s_,q in((0,'l'),(1,'r')) if P['H'][int(round(W['end']*FPS))]['l'][0][0]>0 else ((0,'r'),(1,'l')):
        if P['H'][f][q][2]<.05: c=X[fist_[q]];h,d=o[s_][0],o[s_][1]/np.linalg.norm(o[s_][1]);k=np.clip((c-h)@d,0,3);far.append((np.linalg.norm(c-h-k[:,None]*d,axis=1).min(),t))
print('hands on the oars: nearest skin to the middle of the loom at most',top(far) if far else 'none')
print('jump, mm: from laying the net away to taking up the oars %.1f; at the oars, to the rowing man %.1f'%(np.linalg.norm(played(A,W['end']-1e-6)-played(A,W['end']),axis=1).max()*1000,np.linalg.norm(played(A,W['out']-1e-6)-np.load(S+'g/row.npz')['X'][39],axis=1).max()*1000))
