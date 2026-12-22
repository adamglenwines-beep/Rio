from xp import *
from scipy.spatial import ConvexHull
from scipy.ndimage import gaussian_filter1d as g1
rngs=np.random.default_rng
def head_masks(): pass
class Man_:pass
def collider(V,Fs,W,sm=70):
    keep=W[:,[i for i,b in enumerate(BN) if any(k in b for k in('hand','index','middle','ring','pinky','thumb','foot','ball','head'))]].sum(1)
    S=smooth(V,Fs,sm,.5,mask=np.clip(1-keep*3,0,1));N=normals(S,Fs);return S,N
def edgeframe(V,Fs,l,n,sm=2.):
    """even points round a boundary loop with outward normal and the way back into the cloth"""
    N=normals(V,Fs);L=np.array(l);P=V[L];Q=resample(P,n)
    from scipy.spatial import cKDTree
    nn=np.array([N[L[i]] for i in cKDTree(P).query(Q)[1]]);nn=g1(nn,3*sm,axis=0,mode='wrap');nn/=np.linalg.norm(nn,axis=1,keepdims=True)
    Q=g1(Q,sm,axis=0,mode='wrap');T=np.roll(Q,-1,0)-np.roll(Q,1,0);T/=np.linalg.norm(T,axis=1,keepdims=True)
    nn-=T*(nn*T).sum(1,keepdims=True);nn/=np.linalg.norm(nn,axis=1,keepdims=True);U=np.cross(nn,T)
    A=adj(len(V),Fs);bs=set(l);inner=np.array([V[[j for j in A.indices[A.indptr[i]:A.indptr[i+1]]]].mean(0)-V[i] for i in l]);
    if (inner.mean(0)@U.mean(0) if abs(np.linalg.norm(U.mean(0)))>.3 else (inner[cKDTree(P).query(Q)[1]]*U).sum(1).mean())<0: U=-U
    return Q,nn,U
def cuff(V,Fs,l,h,th,n=96,seed=0,slant=.006,axis=None):
    Q,N,U=edgeframe(V,Fs,l,n);r=rngs(seed)
    Ax=U.mean(0) if axis is None else np.array(axis,float);Ax/=np.linalg.norm(Ax);cc_=Q.mean(0);D=Q-cc_;D-=Ax*(D@Ax)[:,None];R0=np.linalg.norm(D,axis=1);N=D/R0[:,None]
    e1=N[0];e2=np.cross(Ax,e1);ang=lambda X:np.arctan2(X@e2,X@e1);near=V-cc_;hh=near@Ax;pr=near-Ax*hh[:,None];rr=np.linalg.norm(pr,axis=1);m=(hh>-.01)&(hh<h+.004)&(rr<R0.max()*1.5);aa=ang(pr[m]);qa=ang(N);R1=np.array([np.where(np.abs(np.angle(np.exp(1j*(aa-q))))<.16,rr[m],0).max() for q in qa]);R1=np.maximum(R1,R0*.9);R1=g1(R1,3,mode='wrap')
    Q=cc_+N*(R1+.0005)[:,None]+Ax*g1(((Q-cc_)@Ax),6,mode='wrap')[:,None]*.5;U=np.tile(Ax,(n,1));a=np.linspace(0,2*np.pi,n,endpoint=False)
    w=sum(np.sin(a*k+r.uniform(0,6))/k for k in(1,2,3,5))*slant*.5;w=w[:,None]
    prof=[(-.004,.012),(-.003,.0),(.001,-.005),(th*.7,-.006),(th,-.001),(th*1.12,h*.2),(th*.95,h*.45),(th*1.08,h*.7),(th*1.0,h*.93),(th*.75,h),(th*.35,h*.985),(th*.1,h*.93)]
    k=[]
    for a_,b_ in prof: k.append(Q+N*(a_+ (np.sin(a*7+b_*90+seed)*.0012*(b_>0.005))[:,None])+U*(b_*(1+w*8)+w*(b_>.0)))
    V2=np.concatenate(k);F2=[]
    for j in range(len(prof)-1):
        for i in range(n): F2.append([j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i])
    v=np.repeat([p[1] for p in prof],n);u=np.tile(np.arange(n)/n,len(prof));return V2,F2,np.stack([u,v/h],1)
def orient(V,Fs,c=None):
    """faces outward"""
    o=mk('t',V,Fs);bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);bm.to_mesh(o.data);bm.free();r=get(o);bpy.data.objects.remove(o);return r
def flipto(V,Fs,N):
    n=normals(V,Fs);return Fs if (n*N).sum()>0 else [f[::-1] for f in Fs]
def tube(P,r,k=5,cap=True):
    P=np.asarray(P,float);n=len(P);r=np.broadcast_to(r,(n,));T=np.gradient(P,axis=0);T/=np.linalg.norm(T,axis=1,keepdims=True)+1e-9
    ref=np.array([0,0,1.]) if abs(T[0][2])<.9 else np.array([1.,0,0]);V=[];U=np.cross(T,ref);U/=np.linalg.norm(U,axis=1,keepdims=True)+1e-9;W=np.cross(T,U)
    for j in range(k): a=2*np.pi*j/k;V.append(P+(U*np.cos(a)+W*np.sin(a))*r[:,None])
    V=np.stack(V,1).reshape(-1,3);Fs=[[i*k+j,i*k+(j+1)%k,(i+1)*k+(j+1)%k,(i+1)*k+j] for i in range(n-1) for j in range(k)]
    if cap: Fs+=[list(range(k))[::-1],[(n-1)*k+j for j in range(k)]]
    return V,[f[::-1] for f in Fs]
def join(L):
    V=[];Fs=[];o=0
    for v,f in L: V.append(v);Fs+=[[i+o for i in q] for q in f];o+=len(v)
    return np.concatenate(V),Fs
def shoe(B,side,n=72,boot=0.0):
    sg=1 if side=='l' else -1;Wf=WM[:,BI['foot_'+side]]+WM[:,BI['ball_'+side]];b=rng('body');P=B.V[b][Wf[b]>.5]
    an=B.J['foot_'+side].copy();toe=B.J['ball_'+side];Q=P[:,:2];c=np.array([Q[:,0].mean(),(Q[:,1].min()+Q[:,1].max())/2])
    fwd=np.array([toe[0]-an[0],toe[1]-an[1]]);fwd/=np.linalg.norm(fwd);rt=np.array([fwd[1],-fwd[0]])*-1  # rt: to +x
    if rt[0]<0: rt=-rt
    L=(Q-c)@fwd;X=(Q-c)@rt;l0,l1=L.min()-.006,L.max()+.012
    s=np.linspace(0,1,60);wl=[];wr=[]
    for q in s:
        m=np.abs(L-(l0+(l1-l0)*q))<.012;wl.append(X[m].min() if m.any() else np.nan);wr.append(X[m].max() if m.any() else np.nan)
    f=lambda a:g1(np.interp(s,s[~np.isnan(a)],np.array(a)[~np.isnan(a)]),3);wl=f(np.array(wl))-.005;wr=f(np.array(wr))+.005
    a=np.linspace(0,2*np.pi,n,endpoint=False);q=.5+.5*np.cos(a)*1.0;rnd=np.abs(np.sin(a))**.62
    lat=np.where(np.sin(a)>0,np.interp(q,s,wr),np.interp(q,s,wl));mid=(np.interp(q,s,wr)+np.interp(q,s,wl))/2;lat=mid+(lat-mid)*rnd
    along=l0+(l1-l0)*q
    S2=c+along[:,None]*fwd+lat[:,None]*rt
    ZC=an[2]+.012+boot;w=P if boot==0 else B.V[b][(WM[b][:,[BI['foot_'+side],BI['calf_'+side]]].sum(1)>.5)];sl=w[np.abs(w[:,2]-min(ZC,w[:,2].max()-.01))<.012][:,:2];cc=(sl.min(0)+sl.max(0))/2
    rad=np.array([max((sl-cc)@(fwd*np.cos(t)+rt*np.sin(t))) for t in a])+.006;rad=g1(rad,2,mode='wrap')
    C=cc+rad[:,None]*(np.cos(a)[:,None]*fwd+np.sin(a)[:,None]*rt);zc=ZC+.010*np.cos(a)*(boot==0)+.007*np.clip(-np.cos(a),0,1)**3-.010*(np.abs(np.sin(a))**4)*(boot==0)
    S3=np.c_[S2,np.full(n,.016)];C3=np.c_[C,zc];front=np.clip(np.cos(a),0,1)
    h=np.interp(np.cos(a),[-1,-.3,.4,1],[.040,.030,.030,.034]);M1=S3+np.c_[(S2-c)*.055,h]
    M2=C3*.5+S3*.5;M2[:,2]=np.interp(np.cos(a),[-1,-.2,.5,1],[.055,.060,.066,.064]);M2[:,:2]=np.where((np.cos(a)<0)[:,None],C*.75+S2*.25,C*.42+S2*.58)
    t=np.linspace(0,1,26)[:,None,None];up=(1-t)**3*S3+3*(1-t)**2*t*M1+3*(1-t)*t*t*M2+t**3*C3
    m=len(t);V=up.reshape(-1,3);Fs=[[j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i] for j in range(m-1) for i in range(n)]
    d=C3-np.array([cc[0],cc[1],0])*[1,1,0];d[:,2]=0;d/=np.linalg.norm(d,axis=1,keepdims=True)
    V=np.vstack([V,C3-d*.004+[0,0,.0015],C3-d*.006-[0,0,.02]]);
    for j in(m-1,m): Fs+=[[j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i] for i in range(n)]
    N=normals(V,Fs);Fs=Fs if N[5*n:10*n,2].mean()>-.2 and ((N[8*n:9*n,:2]*(S2-c)).sum()>0) else [f[::-1] for f in Fs];N=normals(V,Fs)
    # creases across the vamp, facings, wear
    y=((V[:,:2]-c)@fwd-l0)/(l1-l0);r=rngs(3+sg);xx=(V[:,:2]-c)@rt
    cre=sum(np.exp(-((y-k-.02*np.sin(xx*60+i))/.010)**2) for i,k in enumerate((.63,.665,.70)));V=V-N*(cre*np.clip((V[:,2]-.03)/.02,0,1)*.0022)[:,None]
    J_=np.repeat(np.arange(m+2),n);A=np.tile(a,m+2);fac=(np.abs(np.sin(A)*1.)<.62)&(np.cos(A)>0)&(np.abs(xx-0)<9);k=J_/(m-1.)
    quarter=(k>.52)&(J_<m);V=V+N*(np.where(quarter,.0016,0)[:,None])
    pieces=[('upper',V,Fs,np.c_[A/(2*np.pi),k,y])]
    prof=[(-.012,.017),(.002,.0175),(.0055,.016),(.0062,.010),(.0050,.0092),(.0056,.0085),(.0052,.0),(-.004,-.0005),(-.03,0)]
    dn=S2-np.roll(S2,1,0);tn=np.roll(S2,-1,0)-np.roll(S2,1,0);no=np.c_[tn[:,1],-tn[:,0]];no/=np.linalg.norm(no,axis=1,keepdims=True)+1e-9;no=no if (no*(S2-c)).sum()>0 else -no;no=g1(no,1.5,axis=0,mode='wrap')
    V2=np.concatenate([np.c_[S2+no*o,np.full(n,z+ (0))] for o,z in prof]);V2[:,2]=np.where(V2[:,2]<.002,np.where((V2[:,:2]-c)@fwd< l0+.085,0,.004),V2[:,2])
    F2=[[j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i] for j in range(len(prof)-1) for i in range(n)];F2+=[[(len(prof)-1)*n+i for i in range(n)]]
    V2,F2=orient(V2,F2);pieces.append(('sole',V2,F2,None))
    # laces
    lac=[];bv=BVHTree.FromPolygons([tuple(v) for v in V],Fs)
    cen=lambda q,e:(c+fwd*(l0+(l1-l0)*q)+rt*e)
    qs=np.linspace(.40,.56,5);mx=(np.interp(.5,s,wl)+np.interp(.5,s,wr))/2
    def drop(p,l=.002):
        r=bv.ray_cast(Vector((p[0],p[1],.3)),Vector((0,0,-1)));return np.array(r[0])+np.array(r[1])*l if r[0] else None
    for i,qv in enumerate(qs):
        for d in(1,-1):
            pts=[drop(cen(qv+(.03*u if d>0 else .03*(1-u)),mx+(-.017+.034*u)),.0028) for u in np.linspace(0,1,7)]
            if all(p is not None for p in pts): lac.append(tube(pts,.0021,6))
    for d in(1,-1):                                    # the bow
        for w_ in(.9,1.35):
            pts=[drop(cen(qs[0]+.012-.012*np.sin(np.pi*u)*w_+.02*u*(w_>1),mx+d*(.030*np.sin(np.pi*min(u*1.0,1)) if w_<1 else .034*u)),.0045) for u in np.linspace(0,1,9)]
            if all(p is not None for p in pts): lac.append(tube(pts,.0019,6))
    if lac and boot==0: pieces.append(('laces',)+join(lac)+(None,))
    return pieces
def headfield(B,extra=0):
    b=rng('body');P=B.V[b][WM[b,BI['head']]>.6];e=B.V[rng('helper-l-eye')].mean(0);top=P[:,2].max()
    c=np.array([0,(P[P[:,2]>e[2]+.03][:,1].min()+P[P[:,2]>e[2]+.03][:,1].max())/2,e[2]+.03]);return P,e,c,top
def strands(bv,pts,dirs,L,r0,rg,lift=.35,seg=4,curl=.0,k=3):
    out=[]
    for p,d in zip(pts,dirs):
        l=L*rg.uniform(.7,1.25);q=np.array(p,float);P=[q.copy()];d=d+rg.normal(0,.16,3)
        for i in range(seg):
            h=bv.find_nearest(Vector(q));n=np.array(h[1]);t=d-n*(d@n);t/=np.linalg.norm(t)+1e-9
            q=np.array(h[0])+n*(np.linalg.norm(q-np.array(h[0]))*0+ .0006+lift*l*(i+1)/seg*(.25))+t*l/seg;P.append(q.copy());d=d+rg.normal(0,curl,3)
        out.append(tube(P,np.linspace(r0,r0*.25,seg+1),k,False))
    return join(out)
def scatter(V,Fs,w,n,rg):
    T=np.array(tri(Fs));a=np.linalg.norm(np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]),axis=1)*w[T].mean(1);i=rg.choice(len(T),n,p=a/a.sum());u=rg.random((n,2));m=u.sum(1)>1;u[m]=1-u[m]
    return V[T[i,0]]+(V[T[i,1]]-V[T[i,0]])*u[:,:1]+(V[T[i,2]]-V[T[i,0]])*u[:,1:]
class Pack(dict):
    def put(s,name,V,Fs,mat,W=None,at=None,rp=None): s[name]=dict(V=np.asarray(V,float),F=Fs,mat=mat,W=W,at=at,rp=np.asarray(V if rp is None else rp,float))
    def save(s,fn):
        import pickle;pickle.dump(dict(s),open(fn,'wb'))

def even(V,Fs,d=.0052):
    """melt together the places where the body's mesh is very dense"""
    o=mk('t',V,Fs);bm=bmesh.new();bm.from_mesh(o.data);bpy.data.objects.remove(o)
    bmesh.ops.remove_doubles(bm,verts=[v for v in bm.verts if not v.is_boundary],dist=d);bmesh.ops.triangulate(bm,faces=bm.faces[:]);bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
    m=bpy.data.meshes.new('q');bm.to_mesh(m);bm.free();o=bpy.data.objects.new('q',m);r=get(o);bpy.data.objects.remove(o);return r
def brows(bv,e,rg,n=300,thick=1.,z0=.0150,rise=.0045,drop=.0045,L=.0075,r=.00030):
    br=[]
    for sg in(1,-1):
        u=rg.random(n)**1.0;xb=(.0125+.043*u);zc=e[2]+z0+rise*np.sin(np.clip(u/.62,0,1)*np.pi/2)-drop*np.clip(u-.62,0,1)/.38;th=np.interp(u,[0,.12,.6,1],[.0028,.0040,.0030,.0008])*thick;zz=zc+rg.uniform(-1,1,n)*th
        pt=[];dr=[]
        for a_,b_,uu in zip(xb,zz,u):
            h=bv.ray_cast(Vector((sg*a_,-1,b_)),Vector((0,1,0)))
            if h[0]: pt.append(np.array(h[0]));dr.append(np.array([sg*(.45+uu*1.0),0,.75-1.15*uu]))
        br.append(strands(bv,pt,dr,L,r,rg,lift=.4,seg=3))
    return join(br)

def hidden(V,Fs,garments,rings=2):
    """skin that a garment covers, kept a couple of rings in from its edge"""
    v,f=join([(g['V'],g['F']) for g in garments]);bv=BVHTree.FromPolygons([tuple(q) for q in v],f);N=normals(V,Fs);h=np.zeros(len(V))
    for i in range(len(V)):
        r=bv.ray_cast(Vector(V[i]-N[i]*.012),Vector(N[i]),.050);h[i]=r[0] is not None
    A=adj(len(V),Fs);d=np.asarray(A.sum(1)).ravel()
    for _ in range(rings): h=h*((A@h)>=d-.5)
    return h>.5
