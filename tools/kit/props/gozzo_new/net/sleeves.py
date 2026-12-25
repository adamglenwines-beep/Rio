"""His short sleeves, put right after the cloth: when an arm reaches far the wide sleeve end hangs away from it like a torn loop, and the cuff (a piece of
its own) with it. Here the end of each sleeve, and its cuff, are drawn in towards the arm."""
import shop,pickle,numpy as np
from collections import Counter
def setup(who='man'):
    L=pickle.load(open(shop.S+'w/%s_low.pkl'%who,'rb'))['L'];order=sorted(L,key=lambda g:g['name'] in('shirt','neck'));at={};o=0
    for g in order: at[g['name']]=(o,g);o+=len(g['V'])
    return at
def loops(F):
    c=Counter()
    for f in F:
        for i in range(len(f)): a,b=f[i],f[(i+1)%len(f)];c[(min(a,b),max(a,b))]+=1
    adj={}
    for (a,b),k in c.items():
        if k==1: adj.setdefault(a,[]).append(b);adj.setdefault(b,[]).append(a)
    seen=set();out=[]
    for s in adj:
        if s in seen: continue
        q=[s];seen.add(s)
        while True:                                     # in the order they lie round it
            n=[x for x in adj[q[-1]] if x not in seen]
            if not n: break
            q.append(n[0]);seen.add(n[0])
        out.append(q)
    return out
def mend(X,arms,rmax=.056,up=.11,who='man'):
    """X: every point at every moment (frames, points, 3); arms: for l and r (frames, 2, 3), the shoulder and the elbow"""
    at=setup(who);so,sg=at['shirt'];V=np.asarray(sg['V'],float);LP=[q for q in loops(sg['F']) if len(q)>10];X=X.copy();most={}
    for side,cuff,sx in(('r','scuff0',-1),('l','scuff1',1)):
        ring=min(LP,key=lambda q:abs(V[q][:,0].mean()-sx*.22)+abs(V[q][:,2].mean()-1.24));R=V[ring];cen=R.mean(0);A=arms[side]
        # how much each point of the shirt belongs to the end of this sleeve: all of it at the end, none a hand's length up
        d=np.linalg.norm(V[:,None]-R[None],axis=2).min(1);w=np.clip(1-d/up,0,1);w=w*w*(3-2*w);u=np.clip((V[:,0]*sx-.145)/.03,0,1);w*=u*u*(3-2*u);ix=np.where(w>0)[0]
        a=A[:,0][:,None];b=A[:,1][:,None];ax=b-a;ln=np.linalg.norm(ax,axis=2,keepdims=True);ax=ax/ln
        ho,hg=at['hands'];HR=np.asarray(hg['V'],float);top=min([q for q in loops(hg['F']) if len(q)>10],key=lambda q:abs(HR[q][:,0].mean()-sx*.2)+abs(HR[q][:,2].mean()-1.31));tp=ho+np.array(top);q_=X[:,tp];m_=a+ax*((q_-a)*ax).sum(2,keepdims=True);X[:,tp]=m_+(q_-m_)*.62-ax*.055       # the skin of his arm begins only just inside the sleeve: it goes on a little further up, so that no gap shows when the sleeve slides back
        def draw(P,w_):                                 # nearer to the arm: what is further off than its own thickness comes in by most of the rest
            t=((P-a)*ax).sum(2,keepdims=True);q=P-a-ax*t;r=np.linalg.norm(q,axis=2,keepdims=True);r2=np.where(r>rmax,rmax+(r-rmax)*.22,r);r2=r+(r2-r)*w_[None,:,None];most[side]=max(most.get(side,0),round(float((r-r2).max()),3));return a+ax*t+q/np.maximum(r,1e-6)*r2
        X[:,so+ix]=draw(X[:,so+ix],w[ix]);co,cg=at[cuff];n=len(cg['V']);X[:,co:co+n]=draw(X[:,co:co+n],np.ones(n))
    return X,most
def arms_of(P):
    """from poses.pkl"""
    from fig import Fig,BN
    f=Fig();o={'l':[],'r':[]}
    for q,off in zip(P['Q'],P['O']):
        f.Q={b:q[k] for k,b in enumerate(BN)};f.off=off;p=f.pos()
        for s in 'lr': o[s].append((p['upperarm_'+s],p['lowerarm_'+s]))
    return {s:np.array(v) for s,v in o.items()}
def child():
    """the child sits still: his crew.pkl pieces with the sleeves put right in the same way, by name"""
    g={p['name']:np.asarray(p['V'],float) for p in pickle.load(open(shop.S+'g/data/crew.pkl','rb'))['boy']};at=setup('boy');n=sum(len(p['V']) for _,p in at.values());X=np.zeros((1,n,3))
    for k,(o,p) in at.items(): assert len(p['V'])==len(g[k]),k;X[0,o:o+len(g[k])]=g[k]
    R=np.asarray(at['hands'][1]['V'],float);H=g['hands'];arms={}
    for s,sx in(('l',1),('r',-1)):                       # his arm's middle just under the sleeve and just over the elbow; the shoulder lies on from there
        m=lambda a,b:H[(R[:,0]*sx>.10)&(R[:,2]>a)&(R[:,2]<b)].mean(0);hi,lo=m(1.215,1.30),m(1.10,1.16);u=(hi-lo)/np.linalg.norm(hi-lo);arms[s]=np.array([[hi+u*.14,lo]])
    Y,far=mend(X,arms,rmax=.047,who='boy');return {k:Y[0,o:o+len(p['V'])] for k,(o,p) in at.items()},far
