from parts import *
from scipy.spatial import cKDTree
from scipy.interpolate import PchipInterpolator as PC
reset();D=np.load('mule_body.npz');V=D['V'];Fb=D['F'].tolist();po,hd,hn,ec=D['po'],D['hd'],D['hn'],D['ec'];P=Pack();rg=rngs(4)
hp=lambda t,x,f:po+hd*t+np.array([x,0,0])+hn*f
bv=BVHTree.FromPolygons([tuple(v) for v in V],Fb);N=normals(V,Fb)
def grid_faces(nu,nv,wrap=True): return [[j*nu+i,j*nu+(i+1)%nu,(j+1)*nu+(i+1)%nu,(j+1)*nu+i] for j in range(nv-1) for i in range(nu if wrap else nu-1)]
P.put('body',V,Fb,'coat')
# --- hooves
Q=[]
for x,y,k in((.122,-.462,1.),(.126,.502,.95)):
    for s in(1,-1):
        n=40;a=np.linspace(0,2*np.pi,n,endpoint=False);pr=[(.066,.80,.018),(.060,1.0,.016),(.054,1.02,.012),(.038,1.09,.004),(.018,1.18,-.006),(.003,1.25,-.012),(.0,1.2,-.012),(.004,.7,-.010),(.004,.05,-.01)]
        R=.0335*k;rows=[]
        for z,q,dy in pr:
            fy=np.where(np.sin(a)<0,1.18,.92);rows.append(np.stack([s*x+np.cos(a)*R*q*1.0,y+dy+np.sin(a)*R*q*fy+.004,np.full(n,z)+(.010*np.clip(np.sin(a),0,1)*(-1 if z>.05 else 0))],1))
        v=np.concatenate(rows);f=grid_faces(n,len(pr));f=flipto(v,f,v-v.mean(0));P.put('hoof%d'%len(Q),v,f,'hoof',at=np.c_[np.tile(a/6.283,len(pr)),np.repeat([p[0]/.066 for p in pr],n)]);Q.append((s*x,y))
# --- eyes
for s in(1,-1):
    bm=bmesh.new();bmesh.ops.create_uvsphere(bm,u_segments=24,v_segments=16,radius=.0212);m=bpy.data.meshes.new('e');bm.to_mesh(m);o=bpy.data.objects.new('e',m);v,f=get(o);v=v+ec*[s,1,1]+np.array([s*.0005,0,0]);P.put('eye_%s'%('l' if s>0 else 'r'),v,f,'eye')
# --- ears: a leaf, cupped
def ear(s):
    nu,nv=25,40;L=.285;t=np.linspace(0,1,nv);w=PC([0,.1,.35,.6,.82,.95,1.],[.026,.036,.046,.040,.024,.010,.002])(t);cup=PC([0,.15,.5,1],[2.75,2.1,1.55,1.2])(t)
    base=hp(.005,.050*s,.035);up=np.array([s*.30,-.10,.95]);up/=np.linalg.norm(up);op=np.array([s*.50,-.86,.05]);op-=up*(op@up);op/=np.linalg.norm(op);sd=np.cross(up,op);out=[];inn=[]
    for j in range(nv):
        phi=np.linspace(-1,1,nu)*cup[j];r=w[j]/np.sin(min(cup[j],1.57));c=base+up*(L*t[j]-.02)-op*(-.012*np.sin(t[j]*3.0)+.012*t[j]**2*2)
        ring=np.sin(phi)[:,None]*sd*r+(-np.cos(phi)+np.cos(cup[j])*.5)[:,None]*op*r;out.append(c+ring);inn.append(c+ring*(1-.0045/max(r,.006))+op*.0015)
    Vo=np.concatenate(out);Vi=np.concatenate(inn);f=grid_faces(nu,nv,False);fo=[q for q in f];fi=[[i+nu*nv for i in q[::-1]] for q in f];rim=[]
    for j in range(nv-1):
        for i in(0,nu-1): q=[j*nu+i,(j+1)*nu+i,(j+1)*nu+i+nu*nv,j*nu+i+nu*nv];rim.append(q if i==0 else q[::-1])
    v=np.vstack([Vo,Vi]);n_=normals(Vo,f);
    if (n_*(-op)).sum()<0: fo,fi,rim=[q[::-1] for q in fo],[q[::-1] for q in fi],[q[::-1] for q in rim]
    u=np.tile(np.linspace(-1,1,nu),nv);tt=np.repeat(t,nu);at=np.c_[np.r_[u,u],np.r_[tt,tt],np.r_[np.zeros(nu*nv),np.ones(nu*nv)]];hair=[]
    for _ in range(420):                                       # pale tufts inside
        j=rg.integers(1,int(nv*.72));i=rg.choice([rg.integers(1,7),rg.integers(nu-7,nu-1)]);p=Vi[j*nu+i];d=up*.8+op*.55+sd*(-.5 if i>nu/2 else .5)*.6+rg.normal(0,.18,3);l=rg.uniform(.02,.042);hair.append(tube(np.array([p,p+d*l*.5,p+d*l+up*l*.2]),[.0009,.0007,.0002],3,False))
    return v,fo+fi+rim,at,join(hair)
for s,k in((1,'l'),(-1,'r')):
    v,f,at,h=ear(s);P.put('ear_'+k,v,f,'ear',at=at);P.put('earhair_'+k,h[0],h[1],'pale')
# --- mane: an upright brush from between the ears to the withers
def top(y):
    r=bv.ray_cast(Vector((0,y,2)),Vector((0,0,-1)));return np.array(r[0])
ys=np.concatenate([np.linspace(-.90,-.36,140)]);cr=np.array([top(y) for y in ys]);cr=g1(cr,4,axis=0,mode='nearest');T=np.gradient(cr,axis=0);T/=np.linalg.norm(T,axis=1,keepdims=True);Up=np.stack([0*T[:,0],-T[:,2],T[:,1]],1);Up*=np.sign(Up[:,2:3]);s_=np.linspace(0,1,140);mh=PC([0,.06,.2,.6,.9,1],[.022,.060,.072,.064,.040,.012])(s_)
st=[]
for _ in range(5200):
    q=rg.uniform(0,139);i=int(q);p=cr[i]*(1-q+i)+cr[min(i+1,139)]*(q-i);h=mh[i]*rg.uniform(.6,1.12);d=Up[i]+T[i]*rg.normal(.10,.16)+np.array([rg.normal(0,.13),0,0]);x=rg.uniform(-1,1)*.013;b=p+np.array([x,0,0])-Up[i]*.012
    st.append(tube(np.array([b,b+d*h*.55,b+d*h*1.05+np.array([x*.6,0,0])+T[i]*.006]),[.0016,.0013,.0003],3,False))
v,f=join(st);P.put('mane',v,f,'dark')
fin=[];nf=70                                                     # what the light model follows
for r_,wd in((-.014,.018),(.35,.017),(.85,.010),(1.0,.002)): 
    for sg in(1,-1): fin.append(np.array([cr[int(i)]+Up[int(i)]*(mh[int(i)]*r_ if r_>0 else r_)+[sg*wd,0,0] for i in np.linspace(0,139,nf)]))
np.save('mule_fin.npy',np.array(fin));F_=np.array(fin);v=np.concatenate([F_[0],F_[2],F_[4],F_[5],F_[3],F_[1]])*1.0;v[:,0]*=.75;f=grid_faces(nf,6,False);f=flipto(v[:2*nf],f[:nf-1],np.tile([1.,0,0],(2*nf,1)))==f[:nf-1] and f or [q[::-1] for q in f];P.put('manecore',v,f,'dark')
# --- tail
tb=np.array([0,.655,1.085]);tc=PC([0,.08,.25,.5,.8,1.],np.array([[0,.0,0],[0,.045,-.015],[0,.085,-.12],[0,.085,-.29],[0,.075,-.50],[0,.07,-.64]]))(np.linspace(0,1,60))+tb-np.array([0,.035,-.01]);tr=PC([0,.15,.4,.7,.9,1],[.026,.023,.027,.036,.026,.004])(np.linspace(0,1,60))
np.savez('mule_tail.npz',c=tc,r=tr);v,f=tube(tc,np.maximum(tr*.80,.003),14);P.put('tailcore',v,f,'dark');st=[]
for _ in range(2600):
    q=rg.uniform(.0,.72)**1.15;a_=rg.uniform(0,6.283);L=rg.uniform(.16,.34);n=7;us=np.clip(np.linspace(q,min(1.03,q+L),n),0,1);i=(us*59).astype(int);w=np.linspace(.75,rg.uniform(.3,1.1),n);a2=a_+np.linspace(0,rg.normal(0,.5),n)
    p=tc[i]+np.stack([np.cos(a2)*tr[i]*w,np.sin(a2)*tr[i]*w,np.linspace(0,-.02*rg.random(),n)],1);st.append(tube(p,np.linspace(.0017,.0004,n),3,False))
v,f=join(st);P.put('tail',v,f,'dark')
# --- the harness. rings round the body, found with rays
def around(c,ax,n,off,span=(0,2*np.pi),r0=.6):
    c=np.array(c,float);ax=np.array(ax,float);ax/=np.linalg.norm(ax);e1=np.array([1.,0,0]);e2=np.cross(ax,e1);out=[];no=[]
    for a in np.linspace(*span,n,endpoint=span[1]-span[0]<6.28):
        d=e1*np.cos(a)+e2*np.sin(a);r=bv.ray_cast(Vector(c+d*r0),Vector(-d));out.append(np.array(r[0])+np.array(r[1])*off if r[0] else c+d*.05);no.append(np.array(r[1]) if r[0] else d)
    return np.array(out),np.array(no)
def strap(path,no,w,th=.0035,closed=True,sm=2.):
    n=len(path);m='wrap' if closed else 'nearest';path=g1(path,sm,axis=0,mode=m);no=g1(no,sm*1.5,axis=0,mode=m);T=(np.roll(path,-1,0)-np.roll(path,1,0)) if closed else np.gradient(path,axis=0);T/=np.linalg.norm(T,axis=1,keepdims=True)+1e-9;no-=T*(no*T).sum(1,keepdims=True);no/=np.linalg.norm(no,axis=1,keepdims=True)+1e-9;S=np.cross(T,no)
    pr=[(-w,-.002),(-w,th*.7),(-w*.85,th),(w*.85,th),(w,th*.7),(w,-.002)];v=np.concatenate([path+S*a+no*b for a,b in pr]);f=[[j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i] for j in range(5) for i in range(n if closed else n-1)];nn=np.tile(no,(6,1));f=flipto(v[2*n:4*n],[[q-0 for q in g] for g in f if min(g)>=2*n and max(g)<4*n] and f,nn[2*n:4*n]) if False else f
    fn=normals(v,f);
    if (fn[2*n:4*n]*nn[2*n:4*n]).sum()<0: f=[g[::-1] for g in f]
    L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(path,axis=0),axis=1))];return v,f,np.c_[np.tile(L,6),np.repeat([0,.05,.15,.85,.95,1],n)]
# saddle cloth, laid on the back
nu,nv=61,44;ph=np.linspace(-1.42,1.42,nu);yy=np.linspace(-.345,.285,nv);v=[]
for j,y0 in enumerate(yy):
    for a in ph:
        c=np.array([0,y0,.93]);d=np.array([np.sin(a),0,np.cos(a)]);r=bv.ray_cast(Vector(c+d*.6),Vector(-d));p=np.array(r[0])+np.array(r[1])*(.016+.002*np.sin(a*9+j*.3));v.append(p)
v=np.array(v);f=grid_faces(nu,nv,False);f=flipto(v,f,v-[0,0,.9]);v=smooth(v,f,4,.5);nn=normals(v,f);cl0,clf=v,f
v2=np.vstack([v,v-nn*.013]);k=nu*nv;bd=[]
for l in loops(f):
    for a_,b_ in zip(l,l[1:]+l[:1]): bd.append([a_,b_,b_+k,a_+k])
bn=normals(v2,bd);bd=bd if ((bn*(v2-v2.mean(0))).sum()>0) else [q[::-1] for q in bd]
P.put('cloth',v2,f+bd,'blanket',at=np.tile(np.c_[np.tile(np.linspace(0,1,nu),nv),np.repeat(np.linspace(0,1,nv),nu)],(2,1)))
# girths, breast strap, breeching
def ringstrap(name,c,ax,w,off,mat,n=110): p,no=around(c,ax,n,off);v,f,at=strap(p,no,w,sm=2.5);P.put(name,v,f,mat,at=at)
ringstrap('girth1',(0,-.235,.95),(0,1,.03),.021,.004,'leather');ringstrap('girth2',(0,.045,.93),(0,1,0),.017,.004,'leather')
def bodypath(pts,off,n):                                          # a line laid on the hide through given points, both sides
    p=PC(np.linspace(0,1,len(pts)),np.array(pts,float))(np.linspace(0,1,n));o=[];no=[]
    for q in p: h=bv.find_nearest(Vector(q));o.append(np.array(h[0])+np.array(h[1])*off);no.append(np.array(h[1]))
    return np.array(o),np.array(no)
half=[(.0,-.66,.965),(.10,-.60,.965),(.19,-.46,.965),(.215,-.33,.955),(.235,-.22,.945)];pt=[(-x,y,z) for x,y,z in half[:0:-1]]+half;p,no=bodypath(pt,.003,90);v,f,at=strap(p,no,.016,closed=False);P.put('breast',v,f,'leather',at=at)
for s in(1,-1):
    p,no=bodypath([(s*.17,-.50,.955),(s*.16,-.44,1.08),(s*.10,-.40,1.20),(s*.02,-.385,1.29)],.003,40);v,f,at=strap(p,no,.012,closed=False);P.put('neckstrap%d'%(s>0),v,f,'leather',at=at)
# halter, dark green
def headring(name,t0,f0,t1,f1,w,n=64):
    a=hp(t0,0,f0);b=hp(t1,0,f1);c=(a+b)/2;d=(b-a)/np.linalg.norm(b-a);ax=np.cross([1.,0,0],d);p,no=around(c,ax,n,.003,r0=.35);v,f,at=strap(p,no,w,.003,sm=1.6);P.put(name,v,f,'halter',at=at)
headring('noseband',.315,.06,.300,-.09,.0135);headring('crown',.012,.07,.150,-.15,.0115)
for s in(1,-1):
    p,no=bodypath([hp(.105,s*.09,-.055),hp(.20,s*.085,-.040),hp(.312,s*.06,-.012)],.003,30);v,f,at=strap(p,no,.0105,.003,closed=False);P.put('cheek%d'%(s>0),v,f,'halter',at=at)
rn=hp(.318,0,-.100);u=np.linspace(0,2*np.pi,20);v,f=tube(rn+np.stack([np.cos(u)*.014,0*u,np.sin(u)*.014-.012],1),.0024,6,False);P.put('ring',v,f,'iron')
kp=[rn+[0,0,-.022],rn+[.03,.08,-.13],rn+[.10,.24,-.17],rn+[.17,.42,-.06],np.array([.245,-.32,1.02]),np.array([.262,-.24,1.10])];p=PC(np.linspace(0,1,6),np.array(kp))(np.linspace(0,1,60));v,f=tube(p,.0052,7);P.put('rope',v,f,'rope',at=np.c_[np.tile(np.arange(7)/7,60),np.repeat(np.linspace(0,1.1,60),7)]) if len(v)==420 else None
# --- the packs: stuffed canvas, let settle, with straps pulled in
def stuff(c,r,e,nu=88,nv=60,ax='z'):
    m=34;q=np.linspace(-1,1,m+1);idx={};v=[];f=[]
    def g(p):
        k=tuple(np.round(p,5))
        if k not in idx: idx[k]=len(v);v.append(p)
        return idx[k]
    for ax_ in range(3):
        for sg in(-1,1):
            for a in range(m):
                for b in range(m):
                    c4=[]
                    for u,w in((a,b),(a+1,b),(a+1,b+1),(a,b+1)): p=np.zeros(3);p[ax_]=sg;p[(ax_+1)%3]=q[u];p[(ax_+2)%3]=q[w];c4.append(g(p))
                    f.append(c4 if sg>0 else c4[::-1])
    v=np.array(v);v=v/((np.abs(v)**(2/e)).sum(1)**(e/2))[:,None]
    return np.array(c)+v*np.array(r),f
def pack(name,c,r,e,cuts,lean=0.,seed=0,grow=1.07,wrapax=1):
    """cuts: strap places along y"""
    S_,f=stuff((0,0,0),r,e);S_=S_+normals(S_,f)*0;rr=rngs(seed)
    def pinch(v,k): 
        d=sum(np.exp(-((v[:,1]-q)/.022)**2) for q in cuts);w=v.copy();w[:,0]*=1-k*d;w[:,2]*=1-k*.55*d;return w
    lump=1+.035*np.sin(S_[:,1]*23+seed)*np.sin(S_[:,2]*19+seed*2)+.02*np.sin(S_[:,2]*41+S_[:,1]*30);St=pinch(S_*lump[:,None],.12);v0=St*1.03+normals(St,f)*.004;rest=S_*lump[:,None]*grow
    tf=tri(f);bad=[q for q in tf if len(set(q))==3];sd=mk('x',St,f);bpy.data.objects.remove(sd);Sd,Fd=subdiv(St,f,1);Nd=normals(Sd,Fd);pin=np.clip(sum(np.exp(-((v0[:,1]-q)/.010)**2) for q in cuts),0,1)*.9
    w,g=v0+rr.normal(0,.0012,v0.shape),bad;cl=Cloth(w,g,rest,np.where(pin>.6,pin,0),bend=1.0e-6,selfd=.006,thick=.004,fric=.5)
    for i in range(60):
        if i==42:cl.k['damp']=8
        cl.step(Sd,Sd,Nd,sub=40)
    X=cl.X.astype(float);R=axr([0,1,0],lean);X=X@R.T+c;return X,f,S_@R.T*1.0+c,R,St,cuts
P.pop('x',None);boxes={}
for s,k in((1,'l'),(-1,'r')):
    c=np.array([s*.322,-.02,1.080]);X,f,rp,R,St,cuts=pack('p',c,(.105,.285,.190),.42,(-.135,.135),lean=-s*.10,seed=3+s);P.put('bag_'+k,X,f,'canvas',rp=rp+[0,s,0]);tq=BVHTree.FromPolygons([tuple(q) for q in X],tri(f));boxes[k]=(tq,c,X)
c=np.array([0.0,-.03,1.385]);X,f,rp,R,St,cuts=pack('p',c,(.150,.325,.112),.55,(-.135,.135),seed=9,grow=1.06);P.put('roll',X,f,'canvas2',rp=rp+[3,0,0]);rq=BVHTree.FromPolygons([tuple(q) for q in X],tri(f))
allb=np.concatenate([boxes['l'][2],boxes['r'][2],X]);F3=tri(f);n3=len(X);un=BVHTree.FromPolygons([tuple(q) for q in allb],F3+[[i+n3 for i in q] for q in F3]+[[i+2*n3 for i in q] for q in F3])
for i,y0 in enumerate((-.155,.115)):                            # straps over everything, hull of the load
    a=np.linspace(0,2*np.pi,160,endpoint=False);c=np.array([0,y0,1.16]);pp=[]
    sl=np.vstack([allb[np.abs(allb[:,1]-y0)<.012][:,[0,2]]]);h=ConvexHull(sl);hh=sl[h.vertices];hh=np.c_[hh[:,0],np.full(len(hh),y0),hh[:,1]];p=resample(hh,170);cc=p.mean(0);no=p-cc;no[:,1]=0
    T=np.roll(p,-3,0)-np.roll(p,3,0);no=np.stack([T[:,2],0*T[:,0],-T[:,0]],1);no*=np.sign((no*(p-cc)).sum(1).mean());no/=np.linalg.norm(no,axis=1,keepdims=True)
    # sink on to the canvas where it can
    for q in range(len(p)):
        r=un.ray_cast(Vector(p[q]+no[q]*.05),Vector(-no[q]),.09)
        if r[0] is not None: p[q]=np.array(r[0])
    q0=(p*no).sum(1)*0;p0=p.copy();p=g1(p,4,axis=0,mode='wrap');lift=np.maximum(((p0-p)*no).sum(1),0);from_=__import__('scipy.ndimage',fromlist=['x']);lift=g1(from_.maximum_filter1d(lift,7,mode='wrap'),2,mode='wrap');p=p+no*(lift+.0045)[:,None];v,f_,at=strap(p,no,.0195,.0045,sm=1.);P.put('over%d'%i,v,f_,'leather2',at=at)
    for s in(1,-1):                                               # buckle
        q=int(np.argmin(np.linalg.norm(p-np.array([s*.45,y0,1.13]),axis=1)));o=p[q]+no[q]*.0065;tt=p[(q+1)%170]-p[q-1];tt/=np.linalg.norm(tt);sd=np.cross(tt,no[q]);sq=np.array([[-1,-1],[-1,1],[1,1],[1,-1],[-1,-1]],float);pth=np.concatenate([np.linspace(sq[m],sq[m+1],6)[:-1] for m in range(4)]+[sq[:1]]);v,f_=tube(o+tt*pth[:,:1]*.018+sd*pth[:,1:]*.025,.0032,6);P.put('buckle%d%d'%(i,s>0),v,f_,'iron')

# --- where the coat is pale, dark, or worn
x,y,z=V.T;ax_=np.abs(x);t=(V-po)@hd;fn_=(V-po)@hn;B1=lambda v,a,b:np.clip((v-a)/(b-a),0,1)**2*(3-2*np.clip((v-a)/(b-a),0,1));G_=lambda d,s:np.exp(-(d/s)**2)
hdm=B1(-y,.80,.90)*B1(t,-.02,.05);wob=.012*np.sin(y*31+x*17)+.010*np.sin(y*57+z*41)
pale=np.maximum.reduce([hdm*B1(t+wob*.6,.345,.415),hdm*G_(np.linalg.norm(np.abs(V)*[1,0,0]+V*[0,1,1]-ec*[1,1,1],axis=1),.030)*.85,(1-hdm)*B1(-(z+wob*.9),-.80,-.655)*B1(y,-.33,-.27)*B1(-y,-.34,-.22)*.9,(1-hdm)*B1(-(z+wob),-.86,-.70)*B1(-ax_,-.10,-.06)*B1(z,.58,.66)*(y<-.3)*.6,B1(-ax_,-.125,-.085)*B1(-z,-.80,-.62)*B1(z,.10,.3)*.72,B1(-z,-.60,-.30)*.42,hdm*B1(-fn_,.06,.12)*B1(t,.10,.22)*.6])
dark=np.maximum.reduce([hdm*B1(t,.445,.515)*.75,.55*G_(z-.40,.055)*(y<0)*(z<.6),.5*G_(z-.49,.06)*(y>.4)*(z<.62),.75*B1(-z,-.17,-.09),(1-hdm)*G_(ax_,.028)*B1(z,1.1,1.2)*.8,hdm*G_(np.linalg.norm(np.abs(V)*[1,0,0]+V*[0,1,1]-ec,axis=1),.0165)*1.,hdm*G_(np.linalg.norm(np.abs(V)*[1,0,0]+V*[0,1,1]-hp(.490,.047,.020),axis=1),.013)])
leg=np.maximum(B1(-z,-.72,-.60),hdm*.9)
P['body']['cm']=np.stack([pale,dark,leg],1)
P.save('mule.pkl');print({k:len(p['V']) for k,p in P.items()})
