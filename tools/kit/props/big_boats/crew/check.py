"""Numbers about the crew as the game plays them (out/crew.bin: the kept moments and the curve through them, 30 looks a second): does each closed hand keep
its place on the rope, the tiller or the net; do the feet stand still and not go into the deck; does anything go through him; do elbows and knees bend the
right way; how large are the jumps where one movement goes over into the next. check.py [boat]"""
import sys;arg=sys.argv[1:];sys.argv=['x']
import json,pickle
from clips import *
import boats
from scipy.spatial import cKDTree as KD
raw=open(shop.O[:-1]+'.bin','rb').read();n=int.from_bytes(raw[:4],'little');H=json.loads(raw[4:4+n]);base=4+n;Gi=np.array([[1,0,0],[0,0,-1],[0,1,0.]]);M,N=H['moments'],H['points']
A=np.frombuffer(raw,'<f2',H['places']['data'][1]//2,base+H['places']['data'][0]).reshape(-1,4)[:M*N,:3].reshape(M,N,3).astype(np.float64)@Gi.T
L=sorted(pickle.load(open(shop.S+'w/man_low.pkl','rb'))['L'],key=lambda g:g['name'] in('shirt','neck'));K=np.load(shop.O+'kept.npz');T0=K['T'];used=np.unique(T0);new=np.full(T0.max()+1,-1);new[used]=np.arange(len(used));T=new[T0]
NM=np.concatenate([np.full(len(g['V']),g['name']) for g in L])[used];W=np.concatenate([g['W']/g['W'].sum(1,keepdims=True) for g in L])[used]
bone=lambda *k:W[:,[i for i,b in enumerate(BN) if any(b.startswith(q) for q in k)]].sum(1)
hand={q:bone(*[f'{b}_{z}{q}' if z else f'{b}_{q}' for b in('hand',) for z in('',)],*[f'{f}_0{k}_{q}' for f in('index','middle','ring','pinky','thumb') for k in(1,2,3)])>.9 for q in 'lr'}
sole={q:(bone('ball_'+q)>.9)&(NM!='hands') for q in 'lr'}
if min(s.sum() for s in sole.values())<4: sole={q:bone('ball_'+q)>.9 for q in 'lr'}
arm={q:(hand[q]|(bone('lowerarm_'+q)>.9)) for q in 'lr'};torso=(bone('spine','pelvis')>.7);legs=(bone('thigh','calf')>.7)
def normals_(X):
    a,b,c=X[T[:,0]],X[T[:,1]],X[T[:,2]];f=np.cross(b-a,c-a);o=np.stack([np.bincount(T.ravel(),np.repeat(f[:,j],3),len(X)) for j in range(3)],1);return o/(np.linalg.norm(o,axis=1,keepdims=True)+1e-12)
LASTN=[None,None]
def inside(X,P,sel,by=.006):
    """how many of the places P lie more than `by` inside the part `sel` of him, and how deep the deepest"""
    nn=LASTN[1] if LASTN[0] is X else normals_(X);LASTN[:]=[X,nn];ix=np.where(sel)[0];d,i=KD(X[ix]).query(P,distance_upper_bound=.06);ok=np.isfinite(d);dep=np.zeros(len(P));j=ix[i[ok]];dep[ok]=-((P[ok]-X[j])*nn[j]).sum(1);return int((dep>by).sum()),float(dep.max())
def joints(q,off,f):
    s=f.B.mats(q,f.J,off)[2];o={}
    for sd in 'lr':
        for nm,a,b,c in(('knee','thigh_','calf_','foot_'),('elbow','upperarm_','lowerarm_','hand_')):
            u,v=unit(s[b+sd]-s[a+sd]),unit(s[c+sd]-s[b+sd]);g=np.degrees(np.arccos(np.clip(u@v,-1,1)));mid=s[b+sd]-(s[a+sd]*.5+s[c+sd]*.5)
            fr=q['pelvis' if nm=='knee' else 'spine_03']@np.array([0,-1 if nm=='knee' else 1,0.]);dn=np.array([0,0,-1. if nm=='elbow' else 0.]);out=q['spine_03']@np.array([1. if sd=='l' else -1.,0,0]);ok=(mid@fr>-.02) if nm=='knee' else (mid@fr>-.02 or mid@dn>-.02 or mid@out>-.02);o[nm+sd]=(g,ok or g<8)
    return o
top=lambda V:'%.2f cm (at %.2f s)'%(max(V)[0]*100,max(V)[1]) if V else '-'
worst=dict(hold=0,foot=0,deck=0,jump=0,bent=0)
def report(name,m,c,takeframes,Z,closed,line):
    at=c['at'];hold={q:[] for q in 'lr'};slip=[];deck=[];thr=[];selfin=[];prev=None;step=[];f=m.f;bad=[];last=[None,None];legin=[];up=[]
    pts=line
    for t in np.arange(0,c['length']+1e-6,1/30):
        t=min(t,c['length']);X=played(A,c,t);tt=takeframes[0]/FPS+t
        for i,q in enumerate('lr'):
            h=closed(q,tt)
            if h is not None:
                if last[0]!=tt: last[:]=[tt,m.pose(tt)]
                (qq,off),o=last[1];miss=np.linalg.norm(o[q][0]-h);c_=X[hand[q]].mean(0);F=f.B.skin(f.B.mats(qq,f.J,off),VV[hand[q]],W[hand[q]]).mean(0)
                hold[q].append((np.linalg.norm(c_-F)+miss,t))
        fs=[X[sole[q]] for q in 'lr'];deck.append((max(0.,-min(s[:,2].min() for s in fs)),t))
        n_,d_=inside(X,pts,torso|legs);thr.append((n_,round(d_*100,1),t))
        s_=[inside(X,X[arm[q]],torso,.012) for q in 'lr'];selfin.append((max(s_)[0],round(max(s_)[1]*100,1),round(t,2)));l_=[inside(X,X[hand[q]],legs,.012) for q in 'lr'];legin.append((max(l_)[0],round(max(l_)[1]*100,1),round(t,2)))
        fr=int(round(tt*FPS));fr=min(fr,len(Z['Q'])-1);J_=joints({b:Z['Q'][fr][i] for i,b in enumerate(BN)},Z['O'][fr],f);bad+=[(k,round(v[0]),round(t,2)) for k,v in J_.items() if not v[1] or v[0]>150]
        ft=np.array([m.feet(q)(tt)[0].tolist()+[m.feet(q)(tt)[2],m.feet(q)(tt)[3]] for q in 'lr']);
        for i,q in enumerate('lr'): up.append((q,t,X[sole[q]].mean(0),ft[i]))
        if prev is not None: step.append((np.linalg.norm(X-prev,axis=1).max(),t))
        prev=X
    for q in 'lr':
        r=[(t,p,w) for s,t,p,w in up if s==q and w[2]==0 and w[3]==0]
        for key in {tuple(np.round(w[:2],3)) for _,_,w in r}:
            g=[(t,p) for t,p,w in r if tuple(np.round(w[:2],3))==key]
            if len(g)>6: o=np.median([p for _,p in g],0);slip+=[(np.linalg.norm((p-o)[:2]),t) for t,p in g]
    hm=max([x[0] for q in 'lr' for x in hold[q]]+[0]);worst['hold']=max(worst['hold'],hm);worst['foot']=max(worst['foot'],max(slip+[(0,0)])[0]);worst['deck']=max(worst['deck'],max(deck)[0]);worst['bent']+=len(bad)
    print('%-22s hold: left %s, right %s | foot slides %s | into the deck %s | rope in him: %s points, deepest %s cm at %.2f | arm in body: %s points, %s cm at %s | hand in leg: %s, %s cm at %s | %s'%(name,top(hold['l']),top(hold['r']),top(slip),top(deck),*max(thr),*max(selfin),*max(legin),('BENT WRONG '+str(bad[:4])) if bad else 'joints fine'),flush=True)
VV=np.concatenate([g['V'] for g in L])[used]
def joins(name,clips,J):
    o=[]
    for a in clips:
        for b in clips:
            if J[a][1]==J[b][0]: o.append((np.linalg.norm(played(A,clips[a],clips[a]['length'])-played(A,clips[b],0.),axis=1).max(),a+' > '+b))
    worst['jump']=max(worst['jump'],max(o)[0]);print(name,'largest jump from one movement to the next: %.2f mm (%s)'%(max(o)[0]*1000,max(o)[1]))
if __name__=='__main__':
    for boat in(arg or list(H['boats'])):
        B=H['boats'][boat]
        for what,mk in(('rope',rope_clips),('net',net_clips)):
            if what=='net' and 'net' not in B: continue
            m=boats.mover(what,boat);Z=np.load(shop.O+f'{what}_{boat}_poses.npz');C=mk(m)
            if what=='rope': pts=np.array([m.L.at(h) for h in np.linspace(m.L.pin,2.5,60)]);closed=lambda q,t:(lambda h:None if h is None else m.L.at(h))(m.closed(q,t))
            else: pts=np.array([m.at(l) for l in np.linspace(0,.62,40)]);closed=lambda q,t:(lambda h:None if h is None else m.at(h))(m.closed(q,t))
            for nm,(a,b,n_,lp) in C.items(): report(boat+' '+nm,m,B['clips'][nm],(int(round(a*FPS)),),Z,closed,pts)
            joins(boat+' '+what,{k:B['clips'][k] for k in C},JOIN)
    m=boats.mover('tiller','tartana');S=H['steer'];ang=np.array(S['angles']);na=len(ang);g=[];leg=[];dk=[];arm_=[];st=[]
    for k in(0,1,2):
        for a in np.linspace(-25,25,101):
            u=(a+25)/50*(na-1);i=min(int(u),na-2);u-=i;f0=S['first']+k*na+i;X=A[f0]*(1-u)+A[f0+1]*u;(qq,off),o=m.pose(a,k);F=m.f.B.skin(m.f.B.mats(qq,m.f.J,off),VV[hand['l']],W[hand['l']]).mean(0);g.append((np.linalg.norm(X[hand['l']].mean(0)-F)+o['miss']['upperarm_l'],a))
            c,ax=m.stick(a);piv=np.array([0,0,m.top]);P=np.array([piv+ax*l for l in np.linspace(.2,1.2,60)]);st.append(inside(X,P,torso|legs,.0)+(a,));dk.append((max(0,-min(X[sole[q]][:,2].min() for q in 'lr')),a));arm_.append(max(inside(X,X[arm[q]],torso,.012) for q in 'lr')+(a,))
    foot=max(np.linalg.norm(A[S['first']+k*na+i][sole[q]].mean(0)-A[S['first']][sole[q]].mean(0)) for k in(0,1,2) for i in range(na) for q in 'lr')
    print('helmsman: left hand from the tiller at most %.2f cm (at %.1f degrees) | feet move %.2f cm | into the deck %.2f cm | tiller in him: %d points, %.1f cm at %.1f | arm in body: %d points, %.1f cm at %.1f'%(max(g)[0]*100,max(g)[1],foot*100,max(dk)[0]*100,*max(st),*max(arm_)));worst['hold']=max(worst['hold'],max(g)[0]);worst['foot']=max(worst['foot'],foot)
    print('worst of all: '+', '.join('%s %.2f cm'%(k,v*100) if k!='bent' else 'joints bent wrong %d'%v for k,v in worst.items()))
