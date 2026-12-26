"""garment.py: work trousers and boots of a man, built round his legs (Adam, 26 Dec 2026: "solid legs and better trousers").
The older trousers were a loose open tube with no leg in it. These are one closed skin of even squares laid round the real legs of the figure (body.py), with room to spare only where trousers
have it, and sewn as trousers are: each half is one piece of cloth, u = round the leg from the inside seam over the front, the side seam and the back to the inside seam again, v = up from the hem.
So a seam, a pocket or a fold is painted (cloth.py) where a tailor would put it. All in the workshop's space at rest: z up, he looks to -y, his left = +x.
N columns round a leg; the C columns either side of the inside seam end at the crotch, the others go on up to the waist; H rows from the hem to the crotch, P rows from there to the waist."""
import numpy as np
from scipy.spatial import cKDTree
N,C,H,P=36,4,38,13;U=N-2*C+1
HEM,CROTCH,TOP=.150,.838,1.062                      # the trousers go on this far under the turned-up end; the fork; how high they reach under the shirt
def grid():
    """numbers of the points: leg[side][row][column], hip[side][row][column] (row 0 = the uppermost row of the leg); squares; what lies on the middle seam"""
    n=0;leg=np.zeros((2,H,N),int);hip=np.zeros((2,P,U),int)
    for s in(0,1): leg[s]=n+np.arange(H*N).reshape(H,N);n+=H*N
    for k in range(-C,C+1): leg[1,H-1,k%N]=leg[0,H-1,k%N]                       # (the fork is one line for both legs)
    for s in(0,1):
        hip[s,0]=leg[s,H-1,C:N-C+1];hip[s,1:]=n+np.arange((P-1)*U).reshape(P-1,U);n+=(P-1)*U
        if s: hip[1,1:,0]=hip[0,1:,0];hip[1,1:,-1]=hip[0,1:,-1]
    q=[];uv=[]
    for s in(0,1):
        for j in range(H-1):
            for i in range(N): q.append((leg[s,j,i],leg[s,j,(i+1)%N],leg[s,j+1,(i+1)%N],leg[s,j+1,i]));uv.append((s,j,i))
        for j in range(P-1):
            for i in range(U-1): q.append((hip[s,j,i],hip[s,j,i+1],hip[s,j+1,i+1],hip[s,j+1,i]));uv.append((s,H-1+j,i+C))
    q=np.array(q);sd=np.array(uv)                                                # (the right leg goes the other way round than the left one: its squares are turned over below)
    use=np.unique(q);m=np.full(n,-1);m[use]=np.arange(len(use));q=m[q];leg=m[leg];hip=m[hip];mid=np.unique(np.r_[leg[0,H-1,[k%N for k in range(-C,C+1)]],hip[0,:,0],hip[0,:,-1]])
    q[sd[:,0]==1]=q[sd[:,0]==1][:,::-1];return dict(n=len(use),leg=leg,hip=hip,q=q,sq=sd,mid=mid)
def edges(q): e=np.sort(np.concatenate([q[:,[0,1]],q[:,[1,2]],q[:,[2,3]],q[:,[3,0]]]),1);return np.unique(e,axis=0)
def normals(X,q):
    n=np.zeros_like(X);c=np.cross(X[q[:,2]]-X[q[:,0]],X[q[:,3]]-X[q[:,1]])
    for k in range(4): np.add.at(n,q[:,k],c)
    return n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-12)
def axis(J,z):
    """the middle of his left leg at a height, a little behind the bones as flesh lies"""
    a,k,h=J['foot_l'],J['calf_l'],J['thigh_l'];return np.stack([np.interp(z,[a[2],k[2],h[2]],[a[0]-.002,k[0]+.006,h[0]]),np.interp(z,[a[2],.36,k[2],h[2]],[a[1]+.001,.001,k[1]+.006,-.016]),z],-1)
def room(z,front):
    """how far the cloth stands off the skin, and how wide it is at least about the middle of the leg"""
    off=np.interp(z,[.1,.3,.5,.62,.85,1.0,1.1],[.010,.010,.010,.011,.009,.006,.0035]);wide=np.interp(z,[.10,.16,.30,.45,.54,.68,.80,.84],[.060,.0605,.066,.0700,.0745,.082,.070,.0]);return off,wide
class Skin:
    """how far a point is from his bare skin, and which way is out (a dense cloud of its points)"""
    def __init__(s,V,Nn): s.V=V;s.N=Nn;s.t=cKDTree(V)
    def __call__(s,X,k=5):
        d,i=s.t.query(X,k=k);w=1/(d*d+1e-7);w/=w.sum(1,keepdims=True);n=(s.N[i]*w[...,None]).sum(1);n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-12;p=(s.V[i]*w[...,None]).sum(1);return ((X-p)*n).sum(1),n
def build(J,skin,it=400):
    g=grid();X=np.zeros((g['n'],3));z=HEM+(CROTCH-HEM)*np.arange(H)/(H-1);ph=2*np.pi*np.arange(N)/N
    for s,sg in((0,1),(1,-1)):
        for j in range(H):
            c=axis(J,np.array(z[j]));r=np.interp(z[j],[.1,.5,.84],[.062,.076,.095]);X[g['leg'][s,j]]=np.c_[sg*(c[0]-r*np.cos(ph)),c[1]-r*np.sin(ph),np.full(N,z[j])]
        a=np.pi*np.arange(U)/(U-1)
        for j in range(P): zz=CROTCH+.045+(TOP-CROTCH-.045)*j/(P-1);X[g['hip'][s,j]]=np.c_[sg*.185*np.sin(a),-.02-.125*np.cos(a),np.full(U,zz)]
        for k in range(-C,C+1): X[g['leg'][s,H-1,k%N]]=[0,-.02-.125*np.sin(k/C*np.pi/2),CROTCH+.045*(1-np.cos(k/C*np.pi/2))]
    E=edges(g['q']);deg=np.bincount(E.ravel(),minlength=g['n'])[:,None];top=np.r_[g['hip'][0,-1],g['hip'][1,-1]];hem=g['leg'][:,0].ravel();mid=g['mid']
    lg=np.unique(g['leg'][:,:H-3]);sg=np.sign(X[lg,0]);
    for k in range(it):
        S=np.zeros_like(X);np.add.at(S,E[:,0],X[E[:,1]]);np.add.at(S,E[:,1],X[E[:,0]]);D=S/deg-X;D[hem]=0;D[top]=0;X=X+D*.5
        z0=X[:,2];off,wide=room(z0,None);d,n=skin(X);X+=n*np.clip(off-d,0,.02)[:,None]*.8
        p=X[lg]*np.c_[sg,np.ones(len(lg)),np.ones(len(lg))];c=axis(J,p[:,2]);v=p-c;v[:,2]=0;r=np.linalg.norm(v,axis=1);p+=v/r[:,None]*np.clip(wide[lg]-r,0,.02)[:,None]*.8;X[lg]=p*np.c_[sg,np.ones(len(lg)),np.ones(len(lg))]
        for t in(top,): 
            d,n=skin(X[t]);n[:,2]=0;X[t]+=n*(.0035-d)[:,None]*.5;X[t,2]=TOP
        X[mid,0]=0
    g['X']=X;g['E']=E;return g
def shares(X,J,back):
    """how much of him goes with which bone: pelvis, half way at the hip, thigh, half way at the knee, calf, foot. The half-way bones keep a bent knee and a bent hip as thick as a straight one.
    back(X) = how much of a point goes with the two lowest bones of the back. His bare legs, which hold the cloth out, are bent by the same shares."""
    n=len(X);W=np.zeros((n,13));side=(X[:,0]<0).astype(int);x=np.abs(X[:,0]);z=X[:,2];st=lambda a,b,v:(lambda u:u*u*(3-2*u))(np.clip((v-a)/(b-a),0,1))
    # the hip: a slanting line from the fork to the hip bone at the side
    h=z-(CROTCH+.012+(J['thigh_l'][2]+.028-CROTCH)*np.clip(x/.17,0,1));up=st(-.085,.085,h);hp=1-np.abs(up*2-1);lo=np.where(up<.5,1-up*2,0);hi=np.where(up>.5,up*2-1,0)
    k=st(J['calf_l'][2]-.075,J['calf_l'][2]+.075,z);kp=1-np.abs(k*2-1);th=np.where(k>.5,k*2-1,0);ca=np.where(k<.5,1-k*2,0);ft=st(.19,.10,z)*.30
    q=np.arange(n);m=x<.004
    for s in(0,1):
        w=np.where(m,.5,(side==s)*1.)                                            # what lies on the middle seam belongs to both
        a=1+s*5;W[q,0]+=w*hi;W[q,a]+=w*hp;W[q,a+1]+=w*lo*th;W[q,a+2]+=w*lo*kp;W[q,a+3]+=w*lo*ca*(1-ft);W[q,a+4]+=w*lo*ca*ft
    b=back(X);W[:,11]=W[:,0]*b[:,0];W[:,12]=W[:,0]*b[:,1];W[:,0]*=1-b.sum(1);W[np.arange(n)[:,None],np.argsort(-W,1)[:,4:]]=0;return W/W.sum(1,keepdims=True)      # (the card takes four bones a point)
BONES=['pelvis','hiphalf_l','thigh_l','kneehalf_l','calf_l','foot_l','hiphalf_r','thigh_r','kneehalf_r','calf_r','foot_r','spine_01','spine_02']

# ---- the turned-up ends, the boots, the lid at the waist. Each is a list of rows of K points (a closed ring), so cloth.py can paint them by row and column as well.
def rows_q(r,k): return np.array([(j*k+i,j*k+(i+1)%k,(j+1)*k+(i+1)%k,(j+1)*k+i) for j in range(r-1) for i in range(k)])
CUFF=[(-.0008,.0035),(.0030,.0068),(.0062,.0045),(.0076,-.0100),(.0080,-.0310),(.0068,-.0445),(.0030,-.0490),(-.0022,-.0450),(-.0030,-.0220)]
def cuff(X,up,seed=3,high=1.,thick=1.,lid=.60):
    """a turned-up end with the thickness of folded cloth round the ring X (up = away from the opening): from inside over the top edge, down, round and up again, and a lid in to the limb, so that nobody
    looks up a leg or a sleeve"""
    c=X.mean(0);d=X-c;d-=np.outer(d@up,up);d/=np.linalg.norm(d,axis=1,keepdims=True);n=len(X);a=2*np.pi*np.arange(n)/n+seed;w=(1+.10*np.sin(2*a)+.07*np.sin(5*a+1))*thick;sl=.0035*np.cos(a-1.2)*high
    R=[X+d*(o*w)[:,None]+np.outer(z*high+sl*(np.clip(-z/.03,0,1) if z<0 else 0),up) for o,z in CUFF];R.append(c+(X-c)*lid-up*.016*high);return np.array(R)
OUT=np.array([(0,.068),(-.028,.057),(-.0345,.025),(-.030,-.030),(-.038,-.095),(-.0465,-.140),(-.042,-.182),(-.022,-.213),(.006,-.2215),(.031,-.201),(.047,-.162),(.0505,-.118),(.043,-.058),(.0365,0.),(.034,.030),(.026,.057)])
K=30
def outline(k=K):
    from scipy.interpolate import CubicSpline
    P=np.vstack([OUT,OUT[:1]]);t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))];c=CubicSpline(t,P,bc_type='periodic');return c(np.linspace(0,t[-1],k,endpoint=False))
UP=[.013,.021,.032,.043,.053,.063,.074,.086,.098,.111,.124,.137]
def boot(x0=.187):
    """his left boot (the right one is its mirror): rows of the upper from the sole to the top of the leg (it ends under the trousers), and of the sole with its heel"""
    O=outline();yh,yt=O[:,1].max(),O[:,1].min();w=np.linspace(yt,yh,200);lat=np.array([np.interp(w,OUT[8:][:,1],OUT[8:][:,0])]).ravel();med=np.interp(w,OUT[:9][::-1][:,1],OUT[:9][::-1][:,0])
    topz=lambda y:np.interp(y,[-.2215,-.215,-.195,-.165,-.13,-.10,-.075,-.056,-.050],[.014,.034,.049,.057,.069,.082,.096,.112,.190]);front=lambda z:np.interp(z,[.014,.034,.049,.057,.069,.082,.096,.112,.2],[-.2215,-.215,-.195,-.165,-.13,-.10,-.075,-.054,-.048])
    R=[]
    s=(yh-O[:,1])/(yh-yt)
    for z in UP:
        back=yh-np.interp(z,[.013,.05,.09,.13,.18],[0,.003,.013,.017,.014]);y=back-s*(back-front(max(z,.0141)));t=np.clip((z-.013)/(topz(y)-.013),0,1);dome=np.sqrt(np.clip(1-t**2.6,0,1))
        W_=np.where(O[:,0]>0,np.interp(y,w,lat),np.interp(y,w,med));sh=np.clip((z-.06)/.06,0,1);sh=sh*sh*(3-2*sh);cy,ay=(back+front(z))/2,(back-front(z))/2;e=np.sqrt(np.clip(1-((y-cy)/ay)**2,0,1))*np.interp(z,[.06,.12,.18],[.037,.0365,.036])*np.sign(O[:,0])
        x=W_*dome*(1-.10*(z-.013)/.05*(z<.07)*(1-sh));x=x*(1-sh)+e*sh;R.append(np.c_[x0+x,y,np.full(len(y),z)])
    c=np.array([x0,-.075]);S=[]
    for z,o in((.0,.0005),(.004,.003),(.0135,.0035),(.0175,.0032),(.0185,-.004)):
        d=O-(c-[x0,0]);l=np.linalg.norm(d,axis=1,keepdims=True);p=O+d/l*o;arch=np.interp(O[:,1],[-.105,-.075,-.012,-.008],[0,.007,.008,0]);S.append(np.c_[x0+p[:,0],p[:,1],np.maximum(z,arch)*1.])
    return np.array(R),np.array(S)
def boot_shares(X,J):
    """[foot, ball, calf]: the toes go with the ball of the foot, the top of the boot a little with the shin"""
    st=lambda a,b,v:(lambda u:u*u*(3-2*u))(np.clip((v-a)/(b-a),0,1));yb=J['ball_l'][1];b=st(yb+.03,yb-.025,X[:,1])*st(.09,.05,X[:,2]);c=st(.085,.140,X[:,2])*.92;return np.c_[(1-b)*(1-c),b,(1-b)*c]
