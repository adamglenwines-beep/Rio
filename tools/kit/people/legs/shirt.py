"""shirt.py: his shirt, built like the trousers (garment.py): one skin of even squares round his real trunk and arms, with short sleeves that close round the arm. The older one was a coarse loose cloth that
tore open at the armpits and hung away from a raised arm. A tube of M columns (column 0 = the middle of his back, a quarter on = his left side) and T rows from the lower end to the neck, with a hole of
2 HW x HH squares at each side, and a sleeve of K columns and Q rows sewn in to each hole."""
import numpy as np
import garment as G
M,T,A0,HW,HH,Q=52,28,16,3,7,9;K=2*(2*HW+HH);HEM,PIT=.955,1.272;SLEEVE=.160                  # how far down the upper arm the sleeve goes, to the middle of its turned-up edge
def grid():
    body=np.arange(T*M).reshape(T,M);n=T*M;hole=[];sl=np.zeros((2,Q,K),int);use=np.ones(n,bool);q=[];pt=[]
    for s,c in((0,M//4),(1,3*M//4)):
        a,b,l,r=A0,A0+HH,c-HW,c+HW;ring=[(a,i) for i in range(l,r)]+[(j,r) for j in range(a,b)]+[(b,i) for i in range(r,l,-1)]+[(j,l) for j in range(b,a,-1)];hole.append(ring);use[body[a+1:b,l+1:r].ravel()]=False
        sl[s,0]=[body[j,i] for j,i in ring];sl[s,1:]=n+np.arange((Q-1)*K).reshape(Q-1,K);n+=(Q-1)*K
    use=np.r_[use,np.ones(n-len(use),bool)]
    for j in range(T-1):
        for i in range(M):
            if any(A0<=j<A0+HH and c-HW<=i<c+HW for c in(M//4,3*M//4)): continue
            q.append((body[j,(i+1)%M],body[j,i],body[j+1,i],body[j+1,(i+1)%M]));pt.append((0,j,i))
    for s in(0,1):
        for j in range(Q-1):
            for i in range(K): q.append((sl[s,j,(i+1)%K],sl[s,j,i],sl[s,j+1,i],sl[s,j+1,(i+1)%K]));pt.append((1+s,j,i))
    m=np.full(n,-1);m[use]=np.arange(use.sum());return dict(n=int(use.sum()),body=m[body],sleeve=m[sl],q=m[np.array(q)],sq=np.array(pt))
def build(J,skin,neck,arm,it=500):
    """skin: G.Skin of his bare trunk and upper arms with the trousers on; neck(angle) -> the place of the neck's edge; arm[side] = (a point of the arm's middle line, its way down, its thickness)"""
    g=grid();X=np.zeros((g['n'],3));a=2*np.pi*np.arange(M)/M;nk=neck(a);nk[:,:2]+=(nk[:,:2]-nk[:,:2].mean(0))*.03
    for j in range(T):
        i=g['body'][j];k=i>=0;z=HEM+(PIT-HEM)*min(j/A0,1);e=np.c_[.185*np.sin(a),-.022+.135*np.cos(a),np.full(M,z)]
        if j>A0: u=(j-A0)/(T-1-A0);e[:,:2]=e[:,:2]*(1-u*u)+nk[:,:2]*u*u;e[:,2]=z+(nk[:,2]-z)*(1-(1-u)**1.7)
        X[i[k]]=e[k]
    ends=[]
    for s in(0,1):
        p,ax,th=arm[s];e1=np.array([0,-1.,0]);e1-=ax*(e1@ax);e1/=np.linalg.norm(e1);e2=np.cross(ax,e1);h=X[g['sleeve'][s,0]];v=h-h.mean(0);v-=np.outer(v@ax,ax);w=np.unwrap(np.arctan2(v@e2,v@e1));d=np.sign(w[-1]-w[0]);b=d*2*np.pi*np.arange(K)/K;b+=(w-b).mean()
        for j in range(1,Q): u=j/(Q-1);r=p+ax*SLEEVE*1.+np.outer(np.cos(b),e1)*(th+.0085)+np.outer(np.sin(b),e2)*(th+.0085);X[g['sleeve'][s,j]]=h*(1-u)+r*u
        ends.append(g['sleeve'][s,-1])
    E=G.edges(g['q']);deg=np.bincount(E.ravel(),minlength=g['n'])[:,None];top=g['body'][-1];hem=g['body'][0];fix=np.r_[top,np.concatenate(ends)];x0=X[fix].copy();slv=np.zeros(g['n'],bool);slv[g['sleeve'][:,1:].ravel()]=True;tr=~slv
    for k in range(it):
        S=np.zeros_like(X);np.add.at(S,E[:,0],X[E[:,1]]);np.add.at(S,E[:,1],X[E[:,0]]);D=S/deg-X;D[hem,2]=0;X=X+D*.5;X[hem,2]=HEM
        d,n=skin(X);z=X[:,2];off=np.where(slv,.0085,np.interp(z,[.95,1.05,1.2,1.33,1.42,1.5],[.010,.011,.011,.010,.0085,.0085]));X+=n*np.clip(off-d,0,.02)[:,None]*.8
        # it hangs straight down from chest and shoulder blades
        w=tr&(z<1.30);v=X[w]*[1,1,0]-[0,-.022,0];rx,ry=np.interp(X[w][:,2],[.95,1.1,1.2,1.30],[.180,.166,.166,.0]),np.interp(X[w][:,2],[.95,1.1,1.2,1.30],[.137,.133,.133,.0]);h=np.sqrt((v[:,0]/np.maximum(rx,1e-3))**2+(v[:,1]/np.maximum(ry,1e-3))**2);o=np.where((rx>.02)&(h<1),1/np.maximum(h,.3)-1,0);X[w]+=v*np.clip(o,0,.12)[:,None]*.8*[1,1,0]
        X[fix]=x0
    g['X']=X;g['E']=E;g['ends']=ends;return g
def threads(g,slack=1.05):
    e=[];kd=[];B=g['body'];X=g['X']
    def quadrow(R,closed=True):
        r,c=R.shape
        for j in range(r):
            for i in range(c):
                i1,i2=(i+1)%c,(i+2)%c
                for b,k in(((j,i1),0),((j,i2),3))+((((j+1,i),1),) if j<r-1 else ())+((((j+2,i),3),) if j<r-2 else ()):
                    if R[j,i]>=0 and R[b]>=0: e.append((R[j,i],R[b]));kd.append(k)
                if j<r-1:
                    for p,q in(((j,i),(j+1,i1)),((j,i1),(j+1,i))):
                        if R[p]>=0 and R[q]>=0: e.append((R[p],R[q]));kd.append(2)
    quadrow(B)
    for s in(0,1): quadrow(g['sleeve'][s])
    e=np.array(e,np.int32);_,i=np.unique(np.sort(e,1),axis=0,return_index=True);e=e[i];kd=np.array(kd)[i];L=np.linalg.norm(X[e[:,0]]-X[e[:,1]],axis=1);k=L<.075;return e[k],kd[k],(L*np.where(kd==1,slack,np.where(kd==2,1+(slack-1)*.7,1.028)))[k]
def free(g):
    """how far the cloth may go from where the bones have it: nothing at neck and sleeve edges, most at the belly"""
    X=g['X'];z=X[:,2];far=np.interp(z,[.95,1.05,1.25,1.38,1.42],[.045,.050,.040,.016,.006]);sl=g['sleeve']
    for s in(0,1):
        for j in range(1,Q): far[sl[s,j]]=np.interp(j,[1,4,Q-3,Q-1],[.026,.024,.014,.0008])
    far[g['body'][-1]]=.0008;return far,np.where(np.isin(np.arange(g['n']),sl[:,1:].ravel()),.006,np.interp(z,[.955,1.0,1.42],[.012,.009,.0075]))
BAND=[(-.0030,-.0120),(.0016,-.0110),(.0034,-.0020),(.0030,.0050),(-.0002,.0066),(-.0032,.0045),(-.0036,-.0080)]
def neckband(g):
    B=g['body'];X=g['X'];p=X[B[-1]];up=p-X[B[-2]];up/=np.linalg.norm(up,axis=1,keepdims=True);n=G.normals(X,g['q'])[B[-1]];return np.array([p+n*a+up*b for a,b in BAND])
