from parts import *
B=boy();reset();J=B.J
Vb,Fb=compact(B.V,[F[i] for i in bodyfaces]);Wb=WM[np.unique(np.concatenate([F[i] for i in bodyfaces]))]
Vs,Fs=subdiv(Vb,Fb,1);Vd,Fd=subdiv(Vb,Fb,2)
W1=weights(B,Vs);Wd=weights(B,Vd);Cd,Nd=collider(Vd,Fd,Wd)
P=Pack();bvc=BVHTree.FromPolygons([tuple(v) for v in Cd],Fd);ix=lambda *k:[i for i,b in enumerate(BN) if any(q in b for q in k)]
hip=J['thigh_l'][2];nk=J['neck_01'];kn=J['calf_l'];an=J['foot_l'];WAIST=hip+.10
def settle(V,Fc,R,pin,n=70,**k):
    c=Cloth(V,Fc,R,pin,**k)
    for i in range(n):
        if i==n-20:c.k['damp']=8
        c.step(Cd,Cd,Nd)
    print('sim',len(V),np.abs(c.X-V).max());return c.X.astype(float)
x,y,z=Vs.T;fore=W1[:,ix('lowerarm','hand','index','middle','ring','pinky','thumb')].sum(1);armw=fore+W1[:,ix('upperarm')].sum(1);isarm=armw>.5
sh=J['upperarm_l'];el=J['lowerarm_l'];mir=np.where(x>0,1,-1)[:,None]*np.array([1,0,0])+np.array([0,1,1]);t=((Vs*mir-sh)@(el-sh))/((el-sh)@(el-sh))
front=np.clip((nk[1]+.0-y)/.06,0,1)
f_neck=np.where(z>nk[2]-.16,np.hypot(x/.086,(y-nk[1]-.004)/.084)*.085-.085+np.clip(nk[2]-.030-.062*front-z,-.05,.2)*1.0+np.clip(np.abs(x)-.06,0,1)*.3,1)
f=np.minimum(np.minimum(f_neck,np.where(isarm,1,z-(WAIST-.03))),np.where(armw>.3,.66-t,1)*.3)
headw=W1[:,BI['head']];f=np.where(headw>.25,-1,f)
V,Fc=largest(*cut(Vs,Fs,f));V,Fc=even(V,tri(Fc));N=normals(V,Fc);V=smooth(V+N*.012,Fc,14,.5);N=normals(V,Fc)
wv=weights(B,V);aw=wv[:,ix('upperarm','lowerarm')].sum(1);V=V+N*(.004+.010*aw)[:,None];rp=V.copy()
R=V.copy();R[:,2]=nk[2]+(R[:,2]-nk[2])*(1+.115*(1-aw));R[:,0]*=1.06;R[:,1]=R[:,1].mean()+(R[:,1]-R[:,1].mean())*1.10
R+=np.stack([np.sin(V[:,2]*31+V[:,1]*17),0*V[:,0],np.sin(V[:,0]*23+V[:,1]*29+1)],1)*.004
ls=[l for l in loops(Fc) if len(l)>20];print([len(l) for l in ls]);pin=np.zeros(len(V));neckl=None;sl=[]
for l in ls:
    m=V[l].mean(0)
    if m[2]<WAIST+.02: pin[l]=1;c=V[l].mean(0);V[l]=c+(V[l]-c)*[.96,.96,1]
    elif abs(m[0])>.1: sl.append(l)
    else:
        neckl=l;pin[l]=1;V[l]=g1(V[l],3,axis=0,mode='wrap')
        for i in l: h=bvc.find_nearest(Vector(V[i]));V[i]=np.array(h[0])+np.array(h[1])*.0065
        V[l]=g1(V[l],2,axis=0,mode='wrap')
Vsh=settle(V,Fc,R,pin,bend=2.5e-6);Vsh=smooth(Vsh,Fc,1,.3);Wsh=weights(B,rp,Fc,10)
P.put('shirt',Vsh,Fc,'linen',Wsh,rp=rp)
for i,l in enumerate(sl):
    v,ff,at=cuff(Vsh,Fc,l,.034,.0065,seed=i+1,axis=(sh-el)*[np.sign(Vsh[l][:,0].mean()),1,1]);ff=flipto(v,ff,v-v.mean(0));P.put('shirtcuff%d'%i,v,ff,'linenc',weights(B,v,ff,8),at)
Q,NN,U=edgeframe(Vsh,Fc,neckl,140,1.5);v,ff=sweep(Q,NN,U,[(-.004,.012),(-.002,.0),(.0008,-.002),(.003,-.001),(.0037,.005),(.003,.0125),(.0012,.0135),(-.001,.0135)]);ff=flipto(v,ff,np.tile(NN,(8,1)));P.put('neckband',v,ff,'linenc',weights(B,v,ff,8),np.c_[np.tile(np.arange(140)/140,8),np.repeat(np.linspace(0,1,8),140)])
# trousers
CUFF=an[2]+.165;hands=armw
f=np.where(armw>.3,-1,np.minimum(WAIST-z,z-CUFF));V,Fc=largest(*cut(Vs,Fs,f));Fc=tri(Fc);N=normals(V,Fc);V=smooth(V+N*.010,Fc,16,.5)
s=np.where(V[:,0]>0,1,-1);k=np.clip((hip-.10-V[:,2])/.12,0,1);k=k*k*(3-2*k)
ax=np.stack([np.interp(V[:,2],[an[2],kn[2],hip],[an[0],kn[0],J['thigh_l'][0]])*s,np.interp(V[:,2],[an[2],kn[2],hip],[an[1]-.012,kn[1]+.005,J['thigh_l'][1]]),V[:,2]],1)
d=V-ax;r=np.linalg.norm(d,axis=1);want=np.interp(V[:,2],[CUFF,kn[2],kn[2]+.2,hip],[.078,.080,.088,.09]);nr=np.maximum(r+.003,want)
V=V*(1-k)[:,None]+(ax+d/np.maximum(r,1e-6)[:,None]*nr[:,None])*k[:,None];V=smooth(V,Fc,5,.5);rp=V.copy()
R=V.copy();R[:,2]=WAIST+(R[:,2]-WAIST)*1.045;R[:,:2]=ax[:,:2]*k[:,None]+(R[:,:2]-ax[:,:2]*k[:,None])*1.045
R[:,2]+=np.sin(V[:,0]*31+V[:,1]*40+V[:,2]*9)*.004
pin=np.zeros(len(V));tl=[]
for l in [l for l in loops(Fc) if len(l)>20]:
    if V[l][:,2].mean()<.5: pin[l]=.35;tl.append(l);c=V[l].mean(0);V[l,2]=c[2]
    else: pin[l]=1;wl=l
Vt=settle(V,Fc,R,pin,bend=1.0e-6);Vt=smooth(Vt,Fc,1,.3);P.put('trousers',Vt,Fc,'denim',weights(B,rp,Fc,10),rp=rp)
for i,l in enumerate(tl):
    v,ff,at=cuff(Vt,Fc,l,.048,.0065,seed=i+5,slant=.004,axis=(0,0,1));ff=flipto(v,ff,v-v.mean(0));P.put('trcuff%d'%i,v,ff,'denimc',weights(B,v,ff,8),at)
# waistband with loops
Q,NN,U=edgeframe(Vt,Fc,wl,160,3);NN[:,2]*=.2;U=np.tile([0,0,-1.],(160,1));Q=Q+NN*.002+[0,0,-.004]
v,ff=sweep(Q,NN,U,[(-.003,-.002),(.002,-.003),(.0045,.0),(.005,.018),(.0045,.036),(.003,.039),(-.002,.040)]);ff=flipto(v,ff,np.tile(NN,(7,1)));P.put('waistband',v,ff,'denimb',weights(B,v,ff,8),np.c_[np.tile(np.arange(160)/160,7),np.repeat(np.linspace(0,1,7),160)])
bl=[]
for q in(.08,.25,.42,.58,.75,.92):
    i=int(q*160);c0=Q[i];n0=NN[i]/np.linalg.norm(NN[i]);tt=np.cross(n0,[0,0,1.]);g=[]
    for o,h in((.003,-.005),(.009,-.003),(.0095,.018),(.009,.040),(.003,.043)): g+= [c0+n0*o-np.array([0,0,h])-tt*.006,c0+n0*o-np.array([0,0,h])+tt*.006]
    bl.append((np.array(g),[[2*j,2*j+1,2*j+3,2*j+2] for j in range(4)]))
v,ff=join(bl);ff2=[];
for f_ in ff:
    n_=np.cross(v[f_[1]]-v[f_[0]],v[f_[2]]-v[f_[0]]);ff2.append(f_ if n_@(v[f_].mean(0)*[1,1,0]-[0,Q[:,1].mean(),0])>0 else f_[::-1])
P.put('loops',v,ff2,'denimb',weights(B,v))
# shoes
for sd in 'lr':
    for n,v,ff,at in shoe(B,sd): 
        w=np.zeros((len(v),len(BN)));yb=J['ball_'+sd][1];u=np.clip((yb+.02-v[:,1])/.04,0,1);w[:,BI['ball_'+sd]]=u;w[:,BI['foot_'+sd]]=1-u
        P.put(n+'_'+sd,v,ff,{'upper':'leather','sole':'sole','laces':'lace'}[n],w,at)
# the knitted cap
H,e,c,top=headfield(B);from scipy.spatial import cKDTree
hv=B.V[rng('body')];hv=hv[(WM[rng('body'),BI['head']]>.6)&(hv[:,2]>e[2]+.02)&(np.abs(hv[:,0])<.0945)]
def rad(D):
    return np.array([np.partition((hv-c)@d_/1,-1)[-1] for d_ in D])
nu=448;nv=64;a=np.linspace(0,2*np.pi,nu,endpoint=False)
brow=e[2]+.036;zb=brow+ .010+(-np.cos(a)*0+ (np.where(np.sin(a)>0,1,-1)*0))+.0
fr=-np.sin(a)                                     # +1 at the front (-y)
zline=e[2]+.041+.004*fr-.010*np.clip(-fr,0,1)
def ring(zz,off):                                   # head outline at a height, along angle a
    r=[]
    for ai,zi in zip(a[::8],np.broadcast_to(zz,(nu,))[::8]):
        m=np.abs(hv[:,2]-zi)<.013;q=(hv[m][:,:2]-c[:2])@np.array([np.cos(ai),np.sin(ai)]);r.append(q.max())
    r=g1(np.array(r),1.5,mode='wrap');return np.interp(a,np.r_[a[::8],2*np.pi],np.r_[r,r[0]])+off
base=ring(zline,.0065);rib=np.abs(np.cos(a*28))**.7
hat=[];htop=top+.034
for j in range(nv):
    v_=j/(nv-1);el_=v_*np.pi/2;zc=zline+ (htop-zline)*np.sin(el_)**1.0;shr=np.cos(el_)**.74 if v_<1 else 0
    amp=.0022*np.clip(shr*1.6,0,1);wob=.002*np.sin(3*a+v_*4)*np.sin(np.pi*v_)
    r_=base*shr+ (rib-.6)*amp*2*(shr>0.03)+wob;r_=np.maximum(r_,0.0004)
    cy=c[1]+.006*v_;hat.append(np.stack([np.cos(a)*r_,cy+np.sin(a)*r_,zc-(1-rib)*.0015*(1-shr)],1))
v=np.concatenate(hat);ff=[[j*nu+i,j*nu+(i+1)%nu,(j+1)*nu+(i+1)%nu,(j+1)*nu+i] for j in range(nv-1) for i in range(nu)];ff=flipto(v,ff,v-c)
wh=np.zeros((len(v),len(BN)));wh[:,BI['head']]=1;at=np.c_[np.tile(a/(2*np.pi),nv),np.repeat(np.linspace(0,1,nv),nu)];P.put('cap',v,ff,'knit',wh,at)
prof=[(-.004,.004),(.001,-.004),(.006,-.006),(.0095,-.002)]+[(.0105+.002*np.sin(np.pi*q),.046*q) for q in np.linspace(.06,.94,12)]+[(.009,.047),(.005,.0495),(.001,.047),(-.002,.040)]
k=[];rib2=np.abs(np.cos(a*28))**.7
for o,h in prof:
    r_=base+o+(rib2-.6)*.0032*(o>.005)+.0008*np.sin(5*a);dz=.0018*np.sin(3*a+.7);k.append(np.stack([np.cos(a)*r_,c[1]+np.sin(a)*r_*1.0,zline+h+dz-.002],1))
v=np.concatenate(k);ff=[[j*nu+i,j*nu+(i+1)%nu,(j+1)*nu+(i+1)%nu,(j+1)*nu+i] for j in range(len(prof)-1) for i in range(nu)];ff=flipto(v,ff,v-c)
wh=np.zeros((len(v),len(BN)));wh[:,BI['head']]=1;P.put('brim',v,ff,'knit',wh,np.c_[np.tile(a/(2*np.pi),len(prof)),np.repeat([h/.05*.35 for o,h in prof],nu)])
# body, eyes, hair, brows
W_=W1;P.put('skin',Vs,Fs,'skin',W1)
for sd in 'lr':
    g=GID['helper-%s-eye'%sd];v,ff=compact(B.V,[F[i] for i in range(len(F)) if FG[i]==g]);ff=flipto(v,ff,v-v.mean(0));w=np.zeros((len(v),len(BN)));w[:,BI['head']]=1;P.put('eye_'+sd,v,ff,'eye',w)
bv=BVHTree.FromPolygons([tuple(v) for v in Vs],Fs);rg=rngs(5)
earx=.0;ax_=np.abs(x);hw=W1[:,BI['head']]
zl=e[2]+.045;back=np.clip((y-(c[1]+.012))/.01,0,1)      # behind the ears and down to the nape, and a sideburn before the ear
nape=e[2]-.055
near=np.linalg.norm(Vs-[0,0,0],axis=1)*0
hb=(back>0)*(z<zl)*(z>nape+.006*np.sin(x*140))*(ax_<.098)*(hw+W1[:,BI['neck_01']]>.7)
eary=B.V[rng('body')];ear=np.array([.085,c[1]-.0,e[2]-.01])
sb=(y>c[1]-.026)*(y<c[1]-.004)*(z<zl)*(z>e[2]-.014+.004*np.sin(y*900))*(ax_>.055)*(ax_<.102)
from PIL import Image
uvv=np.zeros((len(B.V),2))
for f_,t_ in zip(F,FT): uvv[f_]=UV[t_]
def tex(n):
    im=np.asarray(Image.open(D+'textures/mpfb_%s.jpg'%n).convert('L'),float)/255;h=im.shape[0];return im[np.clip(((1-uvv[:,1])*h).astype(int),0,h-1),np.clip((uvv[:,0]*h).astype(int),0,h-1)]
u_=np.unique(np.concatenate([F[i] for i in bodyfaces]));M3=[tex(n)[u_] for n in('lips','eyelids','fingernails','ears','inside-mouth','face')]
att1,_=subdiv(np.stack(M3[:3],1),Fb,1);att2,_=subdiv(np.stack(M3[3:],1),Fb,1);print('masks',[ (m.min(),m.max(),m.mean()) for m in M3])
M2e=att2[:,0]
earm=smooth((M2e>.35).astype(float)[:,None],Fs,3)[:,0]
w=(hb|(sb>0)).astype(float)*(hw+W1[:,BI['neck_01']])*(earm<.12);print('hair verts',w.sum(),'e',e,'c',c,'top',top)
pts=scatter(Vs,Fs,w,8500,rg);dirs=np.stack([pts[:,0]*0,np.full(len(pts),.35),np.full(len(pts),-1.)],1);v,ff=strands(bv,pts,dirs,.014,.00036,rg,lift=.5);wh=np.zeros((len(v),len(BN)));wh[:,BI['head']]=1;P.put('hair',v,ff,'hair',wh)
v,ff=brows(bv,e,rg,170,.6,.0150,.0040,.0050);wh=np.zeros((len(v),len(BN)));wh[:,BI['head']]=1;P.put('brows',v,ff,'hair',wh)

P['skin']['m1']=att1;P['skin']['m2']=att2

hide=hidden(Vs,Fs,[P[k] for k in('shirt','trousers','shirtcuff0','shirtcuff1','upper_l','upper_r')])|(z<an[2]-.02)|((z>CUFF+.045)&(z<WAIST-.06)&(armw<.5))
q=P['skin'];keep=np.where(~hide)[0];q['F']=[f_ for f_ in q['F'] if not all(hide[i_] for i_ in f_)]
P['_info']=dict(e=e,c=c,top=top,J=J,WAIST=WAIST,CUFF=CUFF,hip=hip,kind='boy');P.save('boy.pkl')
