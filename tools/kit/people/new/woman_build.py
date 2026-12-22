from parts import *
B=woman();reset();J=B.J
Vb,Fb=compact(B.V,[F[i] for i in bodyfaces]);u_=np.unique(np.concatenate([F[i] for i in bodyfaces]))
Vs,Fs=subdiv(Vb,Fb,1);Vd,Fd=subdiv(Vb,Fb,2);W1=weights(B,Vs);Wd=weights(B,Vd);Cd,Nd=collider(Vd,Fd,Wd)
P=Pack();ix=lambda *k:[i for i,b in enumerate(BN) if any(q in b for q in k)];bvc=BVHTree.FromPolygons([tuple(v) for v in Cd],Fd)
hip=J['thigh_l'][2];nk=J['neck_01'];kn=J['calf_l'];an=J['foot_l'];x,y,z=Vs.T
# natural waist: the narrowest place
zs=np.linspace(hip+.08,hip+.28,30);aw1=Wd[:,ix('arm','hand','index','middle','ring','pinky','thumb')].sum(1)
wid=[np.ptp(Cd[(np.abs(Cd[:,2]-q)<.012)&(aw1<.3)][:,0]) for q in zs];WAIST=float(zs[int(np.argmin(wid))]);print('waist',WAIST,'hip',hip,'neck',nk,min(wid))
def settle(V,Fc,R,pin,n=70,col=None,**k):
    c=Cloth(V,Fc,R,pin,**k);C,N=(Cd,Nd) if col is None else col
    for i in range(n):
        if i==n-20:c.k['damp']=8
        c.step(C,C,N)
    print('sim',len(V),np.abs(c.X-V).max());return c.X.astype(float)
fore=W1[:,ix('lowerarm','hand','index','middle','ring','pinky','thumb')].sum(1);armw=fore+W1[:,ix('upperarm')].sum(1);headw=W1[:,BI['head']]
sh=J['upperarm_l'];el=J['lowerarm_l'];ha=J['hand_l'];mir=np.where(x>0,1,-1)[:,None]*np.array([1,0,0])+np.array([0,1,1])
t=((Vs*mir-sh)@(el-sh))/((el-sh)@(el-sh));front=np.clip((nk[1]-y)/.06,0,1)
f_neck=np.where(z>nk[2]-.17,np.hypot(x/.084,(y-nk[1]-.002)/.078)*.08-.08+np.clip(nk[2]-.030-.070*front-z,-.05,.2)+np.clip(np.abs(x)-.06,0,1)*.3,1)
f=np.minimum(np.minimum(f_neck,np.where(armw>.5,1,z-(WAIST-.03))),np.where(armw>.3,1.36-t,1)*.25);f=np.where(headw>.25,-1,f)
V,Fc=largest(*cut(Vs,Fs,f));V,Fc=even(V,tri(Fc),.0045);N=normals(V,Fc);V=smooth(V+N*.011,Fc,16,.5);N=normals(V,Fc)
wv=weights(B,V);aw=wv[:,ix('upperarm','lowerarm')].sum(1);V=V+N*(.003+.008*aw)[:,None];rp=V.copy()
R=V.copy();R[:,2]=nk[2]+(R[:,2]-nk[2])*(1+.08*(1-aw));R=np.where(aw[:,None]>.5,nk+(R-nk)*1.07,R);R[:,0]*=1.05;R[:,1]=R[:,1].mean()+(R[:,1]-R[:,1].mean())*1.09
pin=np.zeros(len(V));sl=[]
for l in [l for l in loops(Fc) if len(l)>20]:
    m=V[l].mean(0)
    if abs(m[0])>.1: sl.append(l);pin[l]=.3
    elif m[2]<WAIST+.03: pin[l]=1;c=m;V[l]=c+(V[l]-c)*[.93,.93,1]
    else:
        neckl=l;pin[l]=1;V[l]=g1(V[l],3,axis=0,mode='wrap')
        for i in l: h=bvc.find_nearest(Vector(V[i]));V[i]=np.array(h[0])+np.array(h[1])*.006
        V[l]=g1(V[l],2,axis=0,mode='wrap')
Vsh=smooth(settle(V,Fc,R,pin,bend=2.5e-6),Fc,1,.3);Fbl=Fc;P.put('blouse',Vsh,Fc,'linen',weights(B,rp,Fc,10),rp=rp)
for i,l in enumerate(sl):
    v,ff,at=cuff(Vsh,Fc,l,.036,.0065,seed=i+1,axis=(el-ha)*[np.sign(Vsh[l][:,0].mean()),1,1]);ff=flipto(v,ff,v-v.mean(0));P.put('shirtcuff%d'%i,v,ff,'linenc',weights(B,v,ff,8),at)
Q,NN,U=edgeframe(Vsh,Fc,neckl,140,1.5);v,ff=sweep(Q,NN,U,[(-.004,.012),(-.002,.0),(.0008,-.002),(.003,-.001),(.0037,.005),(.003,.0125),(.0012,.0135),(-.001,.0135)]);ff=flipto(v,ff,np.tile(NN,(8,1)));P.put('neckband',v,ff,'linenc',weights(B,v,ff,8),np.c_[np.tile(np.arange(140)/140,8),np.repeat(np.linspace(0,1,8),140)])
# ---- bodice: fitted, sleeveless, open V at the front, laced
hull=BVHTree.FromPolygons([tuple(v) for v in Vsh],Fbl)
arm2=armw;f=np.minimum(np.minimum(z-(WAIST-.010),.42-arm2),nk[2]-.045-z);dv=np.abs(x)-np.clip((z-(WAIST+.03))*.42,.006,.2);f=np.where(y<nk[1]-.01,np.minimum(f,dv),f);bk=np.hypot(x/.10,(z-(nk[2]-.02))/.085)*.09-.09;f=np.minimum(f,bk);f=np.minimum(f,(.135-np.abs(x))+np.clip(nk[2]-.10-z,0,1)*2);f=np.where(headw>.2,-1,f)
V,Fc=largest(*cut(Vs,Fs,f));V,Fc=even(V,tri(Fc),.0045);
ls_=[l for l in loops(Fc)]
for l in ls_:
    if len(l)>8:V[l]=g1(V[l],2,axis=0,mode='wrap')
N=normals(V,Fc);V=smooth(V+N*.013,Fc,20,.5,mask=None);N=normals(V,Fc)
for _ in range(2):
    for i in range(len(V)):
        h=hull.ray_cast(Vector(V[i]-N[i]*.03),Vector(N[i]),.06)
        q=0
        while h[0] and q<4: last=h;h=hull.ray_cast(h[0]+Vector(N[i])*.0005,Vector(N[i]),.05);q+=1
        if q: 
            d=(np.array(last[0])-V[i])@N[i]
            if d>-.0065: V[i]+=N[i]*(d+.0065)
    V=smooth(V,Fc,2,.4)
bw=weights(B,V,Fc,6);at=np.c_[np.arctan2(V[:,0],-V[:,1])/(2*np.pi)+.5,(nk[2]-V[:,2])/.5*.6]
P.put('bodice',V,Fc,'bodice',bw,at,rp=V)
for i,l in enumerate([l for l in loops(Fc) if len(l)>12]):
    Q,NN,U=edgeframe(V,Fc,l,max(60,len(l)*2),1.5);n_=len(Q);v,ff=sweep(Q,NN,U,[(-.006,.004),(-.002,-.001),(.0015,-.002),(.0032,.0),(.0034,.006),(.0022,.0085),(-.001,.009)]);ff=flipto(v,ff,np.tile(NN,(7,1)));P.put('bodedge%d'%i,v,ff,'bodice',weights(B,v,ff,6),np.c_[np.zeros(len(v)),np.zeros(len(v))+.2])
bvb=BVHTree.FromPolygons([tuple(v) for v in V],Fc);lac=[]
def hitf(px,pz,l):
    r=None
    for b_ in(bvb,hull):
        h=b_.ray_cast(Vector((px,-1,pz)),Vector((0,1,0)))
        if h[0] and(r is None or h[0][1]<r): r=h[0][1]
    return np.array([px,r-l,pz]) if r is not None else None
zz=np.linspace(WAIST+.015,WAIST+.155,7);wd=lambda q:max(.006,(q-(WAIST+.03))*.42)+.010
for a_,b_ in zip(zz[:-1],zz[1:]):
    for s in(1,-1):
        pts=[hitf(s*(wd(a_)*(1-u)-wd(b_)*u),a_+(b_-a_)*u,.0035) for u in np.linspace(0,1,8)]
        if all(p is not None for p in pts): lac.append(tube(pts,.0016,6))
if lac: v,ff=join(lac);P.put('bodlace',v,ff,'lacew',weights(B,v))
# ---- skirt: gathered into the waist, simulated, later swung by the walk
nu,nv=224,64;a=np.linspace(0,2*np.pi,nu,endpoint=False)          # angle 0 = front (-y)
dr=np.stack([np.sin(a),-np.cos(a),0*a],1);LEN=WAIST+.012-(an[2]+.03)
def wring(zq,off):
    pts=Cd[(np.abs(Cd[:,2]-zq)<.012)&(aw1<.3)];c_=np.array([0,(pts[:,1].min()+pts[:,1].max())/2,0]);r=np.array([((pts-c_)@d).max() for d in dr]);return c_,g1(r,3,mode='wrap')+off
c0,r0=wring(WAIST,.012);c1,r1=wring(hip+.02,.03)
gr=[];rr_=rngs(8);ph=np.cumsum(rr_.uniform(.7,1.3,30));ph=ph/ph[-1]*2*np.pi;ple=np.interp(a,np.r_[0,ph],np.arange(31)*2*np.pi)
for j in range(nv):
    v_=j/(nv-1);zq=WAIST+.012-LEN*v_*.97;hipk=min(1,v_*LEN/(WAIST-hip+.01));r=r0*(1-hipk)+np.maximum(r1,r0)*hipk if hipk<1 else np.maximum(r1,r0)+(v_*LEN-(WAIST-hip))*.20
    c_=c0*(1-hipk)+c1*hipk;amp=.0035+.017*np.clip(v_*1.6,0,1);r=r+amp*np.sin(ple)+amp;gr.append(c_+dr*r[:,None]+[0,0,zq])
V=np.concatenate(gr);Fk=[[j*nu+i,j*nu+(i+1)%nu,(j+1)*nu+(i+1)%nu,(j+1)*nu+i] for j in range(nv-1) for i in range(nu)];Fk=flipto(V,Fk,V-V.mean(0)*[1,1,0]-[0,0,0]*1)
vv=np.repeat(np.linspace(0,1,nv),nu);uu=np.tile(np.arange(nu)/nu,nv)
circ=np.interp(vv,[0,.15,1],[1.35,1.75,2.55])/(2*np.pi);an_=uu*2*np.pi;R=np.stack([np.sin(an_)*circ,-np.cos(an_)*circ,-vv*LEN*1.0],1)
R=np.c_[R[:,0],R[:,1],-(np.sqrt(np.maximum((vv*LEN)**2-(circ-circ[0])**2,0)))]
# rest lengths straight from the pattern (a cone developed flat)
pin=np.where(vv<.001,1,np.where(vv<.02,.9,0)).astype(float)
P['_skirt']=dict(V=V,F=Fk,R=R,pin=pin,nu=nu,nv=nv,uu=uu,vv=vv)
c=Cloth(V,Fk,R,pin,bend=5e-7,selfd=.007,thick=.006,fric=.15)
for i in range(70): 
    if i==50:c.k['damp']=8
    c.step(Cd,Cd,Nd)
Vk=c.X.astype(float);print('skirt',np.abs(Vk-V).max());P.put('skirt',Vk,Fk,'skirt',weights(B,V),np.c_[uu,vv],rp=np.stack([an_*.33,vv*0,-vv*LEN],1))
def apron_from(Vk,half=.72,ln=.80,off=.0055):
    g=Vk.reshape(nv,nu,3);h=int(half/(2*np.pi)*nu);ii=np.arange(-h,h+1)%nu;m=int(ln*nv);g=g[1:m][:,ii];g2=g1(g1(g,2.2,axis=1,mode='nearest'),1.0,axis=0,mode='nearest');k=2*h+1
    fa=[[j*k+i,j*k+i+1,(j+1)*k+i+1,(j+1)*k+i] for j in range(m-2) for i in range(k-1)];v=g2.reshape(-1,3);n=normals(v,fa)
    if (n*np.array([0,-1,0])).sum()<0: fa=[f_[::-1] for f_ in fa];n=-n
    n=smooth(n,fa,4);d=((g.reshape(-1,3)-v)*n).sum(1).reshape(m-1,k);from scipy.ndimage import maximum_filter,gaussian_filter
    d=gaussian_filter(maximum_filter(d,5),1.5).reshape(-1);v=v+n*(np.maximum(d,0)+off)[:,None]
    return v,fa,np.c_[np.tile(np.linspace(0,1,k),m-1),np.repeat(np.linspace(0,1,m-1),k)]
va,fa,ata=apron_from(Vk);fa=orient_=fa;P.put('apron',va,fa,'apron',weights(B,va),ata,rp=np.c_[ata[:,0]*.5,ata[:,1]*0,-ata[:,1]*LEN*.8]);P['_skirt']['apron']=(.72,.80,.0055)
# waistband: apron strings round the waist, tied at the back
bo=P['bodice']['V'];bo=bo[bo[:,2]<WAIST+.03]-c0;rb=g1(np.array([(bo@d).max() for d in dr]),3,mode='wrap')
Q=c0+dr*(np.maximum(r0+.010,rb+.002)[:,None])+[0,0,WAIST+.008];tn=dr;v,ff=sweep(Q,tn,np.tile([0,0,-1.],(nu,1)),[(-.008,-.016),(.000,-.017),(.0035,-.012),(.0045,.0),(.0035,.013),(.001,.017),(-.006,.016)]);v[:,2]+=.0025*np.sin(np.tile(a,7)*3);ff=flipto(v,ff,np.tile(tn,(7,1)));P.put('strings',v,ff,'strap',weights(B,v,ff,4))
bk_=Q[nu//2];bow=[]
def ribbon(P_,w,th=.0016):
    P_=np.array(P_,float);T=np.gradient(P_,axis=0);T/=np.linalg.norm(T,axis=1,keepdims=True)+1e-9;S_=np.cross(T,[0,1.,0]);S_/=np.linalg.norm(S_,axis=1,keepdims=True)+1e-9;N_=np.cross(S_,T);n=len(P_);w=np.broadcast_to(w,(n,))[:,None]
    V=np.concatenate([P_+S_*w+N_*th,P_-S_*w+N_*th,P_-S_*w-N_*th,P_+S_*w-N_*th]);return orient(V,[[a*n+i,a*n+i+1,b*n+i+1,b*n+i] for a,b in((0,1),(1,2),(2,3),(3,0)) for i in range(n-1)]+[[0,n,2*n,3*n],[n-1,2*n-1,3*n-1,4*n-1]])
for s in(1,-1):
    u=np.linspace(0,1,14);bow.append(ribbon(np.stack([bk_[0]+s*.055*np.sin(np.pi*u)*(.6+.4*u),bk_[1]+.010+.014*np.sin(np.pi*u),bk_[2]+.012*np.sin(2*np.pi*u)-.012*np.sin(np.pi*u)],1),.009))
    bow.append(ribbon(np.stack([bk_[0]+s*(.012+.022*u),bk_[1]+.012+.03*u**.5,bk_[2]-.23*u],1),.0085))
v,ff=join(bow);wb=np.zeros((len(v),len(BN)));wb[:,BI['pelvis']]=1;P.put('bow',v,ff,'strap',wb)
for sd in 'lr':
    for n,v,ff,at in shoe(B,sd):
        w=np.zeros((len(v),len(BN)));yb=J['ball_'+sd][1];u=np.clip((yb+.02-v[:,1])/.04,0,1);w[:,BI['ball_'+sd]]=u;w[:,BI['foot_'+sd]]=1-u;P.put(n+'_'+sd,v,ff,{'upper':'leather','sole':'sole','laces':'lace'}[n],w,at)
# ---- head: hair parted and drawn back, a low bun, a kerchief tied behind
H,e,c,top=headfield(B);bv=BVHTree.FromPolygons([tuple(v) for v in Vs],Fs);one=lambda n:np.eye(len(BN))[[BI['head']]*n]
from PIL import Image
uvv=np.zeros((len(B.V),2))
for f_,t_ in zip(F,FT): uvv[f_]=UV[t_]
def tex(n):
    im=np.asarray(Image.open(D+'textures/mpfb_%s.jpg'%n).convert('L'),float)/255;h=im.shape[0];return im[np.clip(((1-uvv[:,1])*h).astype(int),0,h-1),np.clip((uvv[:,0]*h).astype(int),0,h-1)]
M3=[tex(n)[u_] for n in('lips','eyelids','fingernails','ears','inside-mouth','face')];att1,_=subdiv(np.stack(M3[:3],1),Fb,1);att2,_=subdiv(np.stack(M3[3:],1),Fb,1)
earm=smooth((att2[:,0]>.35).astype(float)[:,None],Fs,3)[:,0]
hc=c.copy();bun=np.array([0,c[1]+.098,e[2]-.050])
# hair shell: the head, puffed a little
hl=lambda V:np.minimum(np.minimum(V[:,2]-(e[2]+.050+ -np.clip((V[:,1]-(c[1]-.052))/.030,0,1)*.050-np.clip((V[:,1]-(c[1]-.004))/.03,0,1)*.062),.2),.2)
q=hl(Vs);q=np.where(headw>.5,q,-1);q=np.where(earm>.25,-.01,q);vh,fh=largest(*cut(Vs,Fs,q));Nh=normals(vh,fh)
dp=np.clip(cut_:=hl(vh),0,.03)/.03;vh=smooth(vh+Nh*(.0015+.010*dp[:,None]),fh,3,.5);part=np.exp(-(vh[:,0]/.004)**2)*(vh[:,1]<c[1]+.02);vh=vh-Nh*(part*.004)[:,None];P.put('hairshell',vh,fh,'hair',one(len(vh)))
bh=BVHTree.FromPolygons([tuple(v) for v in vh],fh);rg=rngs(3);pts=scatter(vh,fh,np.ones(len(vh)),9000,rg);sx=np.sign(pts[:,0]+1e-6)
fr=np.clip((c[1]+.02-pts[:,1])/.09,0,1);dirs=np.stack([sx*(1.1*fr*np.clip((pts[:,2]-e[2]-.02)/.06,0,1)),np.full(len(pts),1.),-.25-.55*fr],1);tb=bun-pts;tb/=np.linalg.norm(tb,axis=1,keepdims=True);dirs=dirs*.6+tb*.6
v,ff=strands(bh,pts,dirs,.034,.00055,rg,lift=.10,seg=5);P.put('hair',v,ff,'hair',one(len(v)))
bn=[]
for i in range(150):                                # the bun: strands wound round
    ph_=rg.uniform(0,6.28);rr=rg.uniform(.2,1)**.6;tt=np.linspace(0,rg.uniform(3,5),16)+ph_;tl=rg.uniform(-.35,.35);R_=.030*rr*(1+.04*np.sin(tt*2));dep=np.sqrt(max(1-rr*rr,0))*.021+.004+rg.uniform(-.001,.001)
    bn.append(tube(np.stack([bun[0]+np.cos(tt)*R_,bun[1]+dep+.0*tt+tl*.003*np.sin(tt),bun[2]+np.sin(tt)*R_*.9],1),np.full(16,.0022),5))
sp=mk('u',*[None]*0) if 0 else None
bm=bmesh.new();bmesh.ops.create_uvsphere(bm,u_segments=24,v_segments=14,radius=1);m=bpy.data.meshes.new('b');bm.to_mesh(m);o=bpy.data.objects.new('b',m);bs,bf=get(o);bpy.data.objects.remove(o);bn.append((bun+bs*[.030,.021,.027],bf))
v,ff=join(bn);P.put('bun',v,ff,'hair',one(len(v)))
# kerchief
allh=np.vstack([vh,v]);hv=np.vstack([Vs[headw>.5],vh]);hv=hv[hv[:,2]>e[2]-.07]
nk1=np.array([0,c[1]+.080,e[2]-.028]);ft=np.array([0,c[1]-.060,e[2]+.083]);ax_=ft-nk1;L_=np.linalg.norm(ax_);ax_/=L_;pn=np.cross([1,0,0],ax_);pn=pn if pn[2]>0 else -pn;ce=(ft+nk1)/2-pn*.012
nu2,nv2=120,40;a2=np.linspace(0,2*np.pi,nu2,endpoint=False);K=[]
dirs2=[]
for j in range(nv2):
    el_=(j/(nv2-1))*np.pi/2
    for ai in a2: dirs2.append((np.array([1.,0,0])*np.cos(ai)+ax_*np.sin(ai))*np.cos(el_)+pn*np.sin(el_))
dirs2=np.array(dirs2);rel=hv-ce;dn=rel/np.linalg.norm(rel,axis=1,keepdims=True);rl=np.linalg.norm(rel,axis=1);from scipy.spatial import cKDTree
kd=cKDTree(dn);r=np.array([rl[i].max() if len(i) else np.nan for i in kd.query_ball_point(dirs2,.10)]);r=np.where(np.isnan(r),np.nanmedian(r),r).reshape(nv2,nu2)
from scipy.ndimage import gaussian_filter
r=gaussian_filter(np.vstack([r[::-1],r]),(2,3),mode=('nearest','wrap'))[nv2:]
A2,E2=np.meshgrid(a2,np.linspace(0,1,nv2));bkk=np.clip(-np.sin(A2),0,1);r=r+.0065+.0022*np.sin(E2*9+np.abs(np.cos(A2))*6)*bkk+.0016*np.sin(A2*9+E2*5)*(1-E2)
v=ce+dirs2*r.reshape(-1)[:,None];ff=[[j*nu2+i,j*nu2+(i+1)%nu2,(j+1)*nu2+(i+1)%nu2,(j+1)*nu2+i] for j in range(nv2-1) for i in range(nu2)];rim=v[:nu2]
inn=ce+dirs2[:nu2]*(r[0]-.008)[:,None]+pn*.004;lo=rim-pn*.004-dirs2[:nu2]*.001;v=np.vstack([v,lo,inn]);n0=nv2*nu2
ff+=[[n0+i,n0+(i+1)%nu2,(i+1)%nu2,i] for i in range(nu2)]+[[n0+nu2+i,n0+nu2+(i+1)%nu2,n0+(i+1)%nu2,n0+i] for i in range(nu2)];ff=flipto(v,ff,v-ce)
at=np.c_[np.r_[np.tile(a2/6.283,nv2+2)],np.r_[np.repeat(np.linspace(0,1,nv2),nu2),np.zeros(2*nu2)]];P.put('scarf',v,ff,'scarf',one(len(v)),at)
kt=ce+dirs2[int(.75*nu2)]*(r[0][int(.75*nu2)]+.004)-pn*.004;kn_=[(kt+bs*[.014,.009,.011],bf)]
for s in(1,-1):
    u=np.linspace(0,1,12);kn_.append(ribbon(np.stack([kt[0]+s*(.010+.036*u),kt[1]+.006+.012*np.sin(u*3),kt[2]-.004-.085*u-.01*s*u],1),np.interp(u,[0,.3,.85,1],[.005,.012,.017,.006])))
v,ff=join(kn_);P.put('knot',v,ff,'scarf',one(len(v)),np.c_[np.zeros(len(v)),np.full(len(v),.5)])
P.put('skin',Vs,Fs,'skin',W1);P['skin']['m1']=att1;P['skin']['m2']=att2
for sd in 'lr':
    g=GID['helper-%s-eye'%sd];v,ff=compact(B.V,[F[i] for i in range(len(F)) if FG[i]==g]);ff=flipto(v,ff,v-v.mean(0));P.put('eye_'+sd,v,ff,'eye',one(len(v)))
v,ff=brows(bv,e,rg,230,.62,.0165,.0050,.0050,.0065,.00026);P.put('brows',v,ff,'hair',one(len(v)))
la=[]                                               # lashes: a fine dark line along the upper lid
for sd in 'lr':
    g=GID['helper-%s-eyelashes-2'%sd] if 'helper-%s-eyelashes-2'%sd in GID else None
    if g is not None: vv_,ff_=compact(B.V,[F[i] for i in range(len(F)) if FG[i]==g]);la.append((vv_,ff_))
if la: v,ff=join(la);P.put('lashes',v,ff,'hair',one(len(v)))
er=[]
for s in(1,-1):
    m=(earm>.5)&(np.sign(x)==s);lb=Vs[m][np.argmin(Vs[m][:,2])];u=np.linspace(0,2*np.pi,20);er.append(tube(np.stack([np.full(20,lb[0]),lb[1]+np.sin(u)*.0075,lb[2]-.006+np.cos(u)*.0075],1),.0009,6,False))
v,ff=join(er);P.put('earring',v,ff,'gold',one(len(v)))
hide=hidden(Vs,Fs,[P[k] for k in('blouse','skirt','shirtcuff0','shirtcuff1','upper_l','upper_r','hairshell')])|(z<an[2]-.02)|((z<WAIST)&(z>an[2]+.10)&(armw<.5))
q=P['skin'];q['F']=[f_ for f_ in q['F'] if not all(hide[i_] for i_ in f_)]
P['_info']=dict(e=e,c=c,top=top,J=J,WAIST=WAIST,CUFF=0,hip=hip,kind='woman',LEN=LEN);P.save('woman.pkl')
