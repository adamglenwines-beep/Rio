"""The game's file: the dressed takes (dress.py) -> out/crew.bin, then godot -s res://tools/bake_big_crew.gd -- --from=<that file>.
Closes the loops, joins the ways to them, keeps the moments that clips.py names, and packs the place of every point at every moment (half floats) with the
way it faces (two bytes). Everything in Godot's axes (y up), each movement in its own station (moves.py)."""
import os,sys,json,pickle
from clips import *
import boats,hoist
from scipy.ndimage import gaussian_filter1d as g1
G=np.array([[1,0,0],[0,0,1],[0,-1,0.]]);GUIDE='guide' in sys.argv;JOINS=JOIN;BOATS=() if GUIDE else ('tartana','leudo');NAME='hoist' if GUIDE else 'crew'   # T3-hoist: `moments.py guide` makes a file of its own, out/crew_hoist.bin, with the man who guides the load alone
u1=lambda v:v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12)
L=sorted(pickle.load(open(shop.S+'w/man_low.pkl','rb'))['L'],key=lambda g:g['name'] in('shirt','neck'));NM=np.concatenate([np.full(len(g['V']),g['name']) for g in L]);TAG=np.concatenate([np.full(len(g['V']),g['part']) for g in L])
cloth=np.isin(NM,['shirt','trousers','neck','waist'])|np.char.find(NM.astype(str),'cuff')>=0
P=[];rows=0;head=dict(boats={},clips={},moments=0);T=U=None
def load(what,boat):
    global T,U
    d=np.load(shop.O+f'{what}_{boat}.npz');X=d['X'].astype(float);X[:,cloth]=g1(X[:,cloth],.8,axis=0,mode='nearest')
    if T is None: T=d['T'];U=d['U'].reshape(-1,2).astype(float)
    assert (T==d['T']).all() and len(NM)==X.shape[1];return X,np.load(shop.O+f'{what}_{boat}_poses.npz')
def put(X):
    global rows
    P.append(X.astype(np.float32));rows+=1;return rows-1
gd=lambda v:[round(float(x),4) for x in np.asarray(v,float)@G.T]
XV=np.concatenate([g['V'] for g in L])[:,0];hv=np.r_[np.where((NM=='hands')&(XV>.25))[0][::4],np.where((NM=='hands')&(XV<-.25))[0][::4]];who=np.where(XV[hv]>0,0,1);so=np.array([str(n).startswith('sole') for n in NM]);sv=np.where(so)[0][::4];who=np.r_[who,np.where(XV[sv]>0,2,3)];hv=np.r_[hv,sv];bv=np.arange(0,len(NM),31)
GOOD=.0065                                                    # metres a closed hand may be from where it should be: more moments until it is so (4 more at most)
def pick(Y,n,*a):
    f=None
    for k in range(5):
        f,e,t=pick_(Y,n,f,*a)
        if e<GOOD or k==4: return f
        c=[x for x in(t,t-1,t+1) if x not in f and 0<x<len(Y)-1]
        if not c: return f
        f=np.sort(np.r_[f,c[0]]);n+=1                         # one more where it is worst
def pick_(Y,n,f,lp,before,after,shut):
    """which n+1 frames of a clip to keep: the ones that bring the curve through them nearest to the whole movement, a closed hand and a standing foot counting most, an open hand little (shut[frame] = left hand, right hand, left foot flat on the deck, right foot; Y: the clip's frames;
    before, after: 4 frames outside it, on either side)"""
    F=len(Y)-1;E=np.concatenate([Y[-41:-1] if lp else np.repeat(before[None],40,0),Y,Y[1:41] if lp else np.repeat(after[None],40,0)]);A=np.concatenate([E[:,hv],E[:,bv]*.25],1);o=40;far=max(6,int(F/n*1.5))
    if f is None: f=np.round(np.linspace(0,F,n+1)).astype(int)
    f=np.array(f)
    tell=[]
    def cost(f,i0=0,i1=None):
        k=np.r_[f[0]-(f[-1]-f[-2] if lp else 4),f,f[-1]+(f[1]-f[0] if lp else 4)];c=0.;m=0.
        for i in range(max(0,i0),min(n,n if i1 is None else i1)):
            q=k[i:i+4]
            for t in range(q[1]+1,q[2]): e=np.linalg.norm(np.tensordot(weights(float(t),q.astype(float)),A[q+o],1)-A[t+o],axis=1);nh=len(hv);sh=np.array(shut[t],float)[who];tell.append((float((e[:nh]*sh).max()),t));e=max((e[:nh]*np.array([1. if v else .18 for v in shut[t]])[who]).max(),e[nh:].max());c+=(e*100)**6;m=max(m,e)
        return c,m
    was=cost(f)[1]
    for _ in range(8):
        ch=False
        for j in range(1,n):
            b=cost(f,j-3,j+3)[0];best=0
            for d in(-1,1,-2,2,-3,3):
                g=f.copy();g[j]+=d
                if g[j]-g[j-1]<1 or g[j+1]-g[j]<1 or max(g[j]-g[j-1],g[j+1]-g[j])>far: continue
                c=cost(g,j-3,j+3)[0]
                if c<b*.98: b=c;best=d
            if best: f[j]+=best;ch=True
        if not ch: break
    tell.clear();cost(f);print('     moments',f.tolist(),'closed hands and standing feet off by %.2f cm at frame %d'%((max(tell)[0]*100,max(tell)[1]) if tell else (0,0)),flush=True);return (f,)+(max(tell) if tell else (0.,0))
def take(what,boat):
    m=boats.mover(what,boat);X,Z=load(what,boat);C=m.clips() if what=='guide' else (net_clips if what=='net' else rope_clips)(m);JOIN=m.JOIN if what=='guide' else JOINS;fr=lambda t:int(round(t*FPS));key={k:X[fr(C[k][0])].copy() for k in C if JOIN[k]==(k,k)};out={}
    if what=='guide':                                          # T3-hoist: he meets the ring and leaves it without a loop between; a step ends where he stands at rest, a step further on
        key.update(high=X[fr(m.A)].copy(),low=X[fr(m.B)].copy(),low2=X[fr(m.C)].copy(),rest_on=key['rest']+np.array([hoist.STEP,0,0]))
    for nm,(a,b,n,lp) in C.items():
        fa,fb=fr(a),fr(b);Y=X[fa:fb+1].copy();N=min(14,(fb-fa)//2);da=key[JOIN[nm][0]]-Y[0];db=key[JOIN[nm][1]]-Y[-1]
        for k in range(N): Y[k]+=da*sm(1-k/N);Y[-1-k]+=db*sm(1-k/N)
        print('%-8s %-12s closes by %.1f and %.1f cm (clothes), hands %.2f and %.2f'%((boat,nm)+tuple(100*np.linalg.norm(d,axis=1).max() for d in(da,db))+tuple(100*np.linalg.norm(d[NM=='hands'],axis=1).max() for d in(da,db))))
        C[nm]=(Y,fa,fb,n,lp)
    first={}
    for nm in C:                                               # the meeting points are kept once
        Y,fa,fb,n,lp=C[nm]
        for k,q in((0,0),(1,-1)):
            j=JOIN[nm][k]
            if j not in first: first[j]=put(Y[q])
    for nm,(Y,fa,fb,n,lp) in C.items():
        f=pick(Y,n,lp,X[max(0,fa-4)],X[min(len(X)-1,fb+4)],[[m.closed(q,(fa+i)/FPS) is not None for q in 'lr']+[bool(w[2]==0 and w[3]==0) for w in(m.feet(q)((fa+i)/FPS) for q in 'lr')] for i in range(fb-fa+1)]);r=[first[JOIN[nm][0]]]+[put(Y[i]) for i in f[1:-1]]+[first[JOIN[nm][1]]]
        out[nm]=dict(rows=r,at=(f/FPS).tolist(),length=(fb-fa)/FPS,loop=lp,frames=[fa,fb])
    for nm,c in out.items():                                   # one more at either end: from the loop it comes out of or goes into
        chain=dict(steer=('take','off'),off=('steer','leave'),take=('pull','steer'),leave=('off','rest'),step=('rest',None))
        if what=='guide' and nm in chain:                      # (its neighbours are not loops)
            a_,b_=chain[nm];p=out[a_];q=out[b_] if b_ else None;c['_']=([p['rows'][-2]],[-(p['length']-p['at'][-2])],[q['rows'][1] if q else c['rows'][-1]],[c['length']+(q['at'][1] if q else .3)]);continue
        p,q=out[JOIN[nm][0]],out[JOIN[nm][1]];c['_']=([p['rows'][-2]],[-(p['length']-p['at'][-2])],[q['rows'][1]],[c['length']+q['at'][1]])
    for c in out.values(): a,ta,b,tb=c.pop('_');c['rows']=a+c['rows']+b;c['at']=[round(x,5) for x in ta+c['at']+tb]
    for nm,c in out.items():                                   # where his hands are at each moment, which are closed, and how far the rope has run
        h=[];cl=[];rn=[];fa,fb=c.pop('frames')
        for t in c['at'][1:-1]:
            f=min(fa+int(round(t*FPS)),len(Z['H'])-1);tt=f/FPS;h.append([gd(Z['H'][f][0]),gd(Z['H'][f][1])]);cl.append([int(m.closed(q,tt) is not None) for q in 'lr'])
            rn.append(round(float(run(tt-m.H0-HAUL)) if nm=='haul' else float(grun(t)) if nm=='gather' else float(m.stop(m.H1+t)-m.stop(m.H1)) if nm=='from_haul' else float(nrun(tt-m.H0-NROUND)) if nm=='net' else float(hoist.prun(tt-m.H0-hoist.PROUND)) if nm=='pull' else hoist.HI-float(m.ring(tt)) if nm in('steer','off','leave') else 0.,4))
        c.update(hands=h,closed=cl,run=rn)
    return m,out
for boat in BOATS:
    m,out=take('rope',boat)
    r=boats.rig(boat);o=m.g['origin'];ex,ey,ez=m.g['hatch'];H=r['hatch']
    sit=[H['centre'][0]+(.26 if boat=='tartana' else -.5),H['deck'],H['centre'][2]+(H['length']/2 if boat=='tartana' else -H['length']/2)]
    head['boats'][boat]=dict(clips=out,rope=dict(at=list(o),yaw=0.),hatch_edge=gd((ex,ey,0)),hatch=dict(at=sit,yaw=0. if boat=='tartana' else 180.),rope_line=[gd(m.L.at(.9)),gd(m.L.at(2.))])
    if boat=='tartana':                                       # T3: the net over the rail
        m,n_=take('net',boat);out.update(n_);o=m.g['origin'];head['boats'][boat]['net']=dict(at=list(o),yaw=90.,line=[gd(m.at(0)),gd(m.at(.62))])
if GUIDE: m,out=take('guide','leudo');head['boats']['hand']=dict(clips=out,guide=dict(at=[0,0,0],yaw=0.),ring=gd((0,hoist.RING_Y,hoist.HI)),low=hoist.LO,step=hoist.STEP,line=[gd(m.at(0)),gd(m.at(1.))])
# ---- the helmsman: 9 angles x 3 looks, the mean of going up and coming down
import dress
if not GUIDE: X,Z=load('tiller','tartana')
tk=dress.tiller_take();A=np.linspace(-25,25,9);first=rows;hh=[]
for k in(() if GUIDE else (0,1,2)):
    for a in A: f=[i for i,(x,y) in enumerate(tk) if y==k and abs(x-a)<1e-6];put(X[f].mean(0));hh.append([gd(Z['H'][f[0]][0]),gd(Z['H'][f[0]][1])])
head['steer']=dict(first=first,angles=A.tolist(),looks=3,hands=hh)
# ---- T3-net: the four ways to the net and back (ways.py), each in the frame of the tiller's or the rope's station; it begins and ends on the very moments of the movements there
def ways():
    B=head['boats']['tartana'];C=B['clips'];o={}
    n0=B['net']['at'];there=dict(rope=P[C['rest']['rows'][1]],tiller=P[first+9*0+4]);NETS=dict(net=P[C['net_rest']['rows'][1]],haul=P[C['net']['rows'][1]]);Rz=np.array([[0.,-1,0],[1,0,0],[0,0,1]])
    for w in boats.WAYS:
        m=boats.mover(w,'tartana');X,Z=load(w,'tartana');a,b=w.split('_');Y=X.copy();N=9
        def key(k): return there[k] if k not in NETS else NETS[k]@Rz.T+np.array([n0[0],-(n0[2]+(.5 if 'rope' in w else -.5)),n0[1]])-m.o      # (the net's station faces port)
        da,db=key(a)-Y[0],key(b)-Y[-1]
        for k in range(N): Y[k]+=da*sm(1-k/N);Y[-1-k]+=db*sm(1-k/N)
        print('way %-10s closes by %.1f and %.1f cm (clothes), hands %.2f and %.2f'%((w,)+tuple(100*np.linalg.norm(d,axis=1).max() for d in(da,db))+tuple(100*np.linalg.norm(d[NM=='hands'],axis=1).max() for d in(da,db))))
        F=len(Y)-1;st=[[False,False]+[bool(q[2]==0 and q[3]==0) for q in(m.feet(h)(i/FPS) for h in 'lr')] for i in range(F+1)]
        f=pick(Y,int(F/3.4),False,Y[0],Y[-1],st);r=[put(Y[i]) for i in f]
        o[w]=dict(rows=[r[0]]+r+[r[-1]],at=[-.15]+[round(float(i)/FPS,5) for i in f]+[round(F/FPS+.15,5)],length=F/FPS,loop=False)
    B['ways']=o
if all(os.path.exists(shop.O+w+'_tartana.npz') for w in boats.WAYS): ways()
for boat in BOATS: g=boats.tiller(boat);head['boats'][boat]['tiller']=dict(at=list(g['origin']),yaw=0.,hand_out=g['out'],high=g['tiller'],seat=[g['seat_x'],g['seat'],g['out']-.02],axis=gd(u1(np.array(g['axis']))))
# ---- the villagers' picture has a curled scrap of the shirt's dark band under each arm, seen only when an arm goes up: those few triangles read a clean piece of
#      the shirt's side instead (its height in the picture goes with the height on his body, the band's upper edge at 1.27 m falls where it should)
V0=np.concatenate([g['V'] for g in L]);U=U.reshape(-1,3,2);px=np.stack([U[...,0],1-U[...,1]],-1)*2048;shirt=NM[T[:,0]]=='shirt';mid=px.mean(1);mend=np.zeros(len(T),bool)
for x0,y0,x1,y1 in((1643,952,1747,1018),(1643,1196,1769,1282)): mend|=shirt&(px[...,0].max(1)>x0)&(px[...,0].min(1)<x1)&(px[...,1].max(1)>y0)&(px[...,1].min(1)<y1)
for x0,y0,x1,y1 in((1705,1480,1870,1600),(985,215,1058,360)): mend|=shirt&(mid[:,0]>x0)&(mid[:,0]<x1)&(mid[:,1]>y0)&(mid[:,1]<y1)
v=V0[T[mend]];U[mend]=np.stack([(1765+62*np.clip((v[...,1]+.11)/.2,0,1))/2048,1-np.clip(895.4*v[...,2]-138.2,860,1036)/2048],-1);U=U.reshape(-1,2);print('shirt mended under the arms: %d triangles'%mend.sum())
P=np.array(P);np.savez(shop.O+('hoist_' if GUIDE else '')+'kept.npz',P=P,T=T);head['moments']=len(P)
# ---- write
blob=[];size=0
def add(a,t):
    global size
    b=np.ascontiguousarray(a,t).tobytes();blob.append(b);size+=len(b);return [size-len(b),len(b)]
def snorm(V):
    n=np.zeros_like(V);a,b,c=V[T[:,0]],V[T[:,1]],V[T[:,2]];q=np.cross(b-a,c-a)
    for i in range(3): np.add.at(n,T[:,i],q)
    return u1(n)
used=np.unique(T);new=np.full(P.shape[1],-1);new[used]=np.arange(len(used))
def tex(A,t,n):                                                 # rows of points, one block a moment, 2048 wide
    A=A.reshape(-1,A.shape[-1]);h=-(-len(A)//2048);O=np.zeros((h*2048,n),A.dtype);O[:len(A),:A.shape[1]]=A;return dict(w=2048,h=h,data=add(O,t))
Q=P[:,used].astype(float)@G.T;head['points']=len(used);head['places']=tex(Q.astype(np.float16),'<f2',4)
N=np.array([snorm(p.astype(float))[used] for p in P])@G.T;o=N/np.abs(N).sum(2,keepdims=True);xy=o[...,[0,2]].copy();lw=o[...,1]<0;s=np.where(xy>=0,1.,-1.);xy[lw]=((1-np.abs(xy[:,:,::-1]))*s)[lw];head['turns']=tex(np.round(xy*127.5+127.5).clip(0,255).astype(np.uint8),'u1',2)
k=np.c_[T.reshape(-1),np.round(U*16384)].astype(np.int64);_,ff,inv=np.unique(k,axis=0,return_index=True,return_inverse=True);c=T.reshape(-1)[ff];uv=U[ff].copy();uv[:,1]=1-uv[:,1];ref=0
head['mesh']=dict(index=add(inv.reshape(-1,3)[:,::-1].ravel(),'<i4'),uv=add(uv,'<f4'),pt=add(np.c_[TAG[c],new[c]],'<f4'),v=add((P[ref].astype(float)@G.T)[c],'<f4'),n=add((snorm(P[ref].astype(float))@G.T)[c],'<f4'))
h=json.dumps(head).encode();open(shop.O+'hoist.bin' if GUIDE else shop.O[:-1]+'.bin','wb').write(np.array([len(h)],'<i4').tobytes()+h+b''.join(blob));print(('%d moments, %d points, %d triangles, '+NAME+'.bin %.1f MB')%(len(P),len(used),len(T),size/1e6))
