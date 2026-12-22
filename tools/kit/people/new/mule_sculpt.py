"""The mule's body, modelled as a smooth union of muscles and bones. Front is -y, z up, metres."""
from parts import *
from skimage.measure import marching_cubes
reset();H=.0055
lo=np.array([-.36,-1.26,.0]);hi=np.array([.36,.80,1.50]);n=np.ceil((hi-lo)/H).astype(int)
gx,gy,gz=[(lo[i]+np.arange(n[i])*H).astype(np.float32) for i in range(3)]
hx=gx[gx>=-.02];X0=len(gx)-len(hx)                       # one side only, mirrored after
def new(): return np.full((len(hx),n[1],n[2]),9.,np.float32)
def box(a,b,m):
    s=[]
    for g,q0,q1 in zip((hx,gy,gz),a,b): s.append(slice(max(0,np.searchsorted(g,q0-m)),min(len(g),np.searchsorted(g,q1+m)+1)))
    return tuple(s)
def smin(D,s,d,k):
    a=D[s];h=np.clip(.5+.5*(a-d)/k,0,1);D[s]=a*(1-h)+d*h-k*h*(1-h)
def pts(s): return np.meshgrid(hx[s[0]],gy[s[1]],gz[s[2]],indexing='ij')
def cap(D,a,b,ra,rb,k=.02,fx=1.):
    a,b=np.array(a,float),np.array(b,float);m=max(ra,rb)+k*2+.02;s=box(np.minimum(a,b),np.maximum(a,b),m);x,y,z=pts(s);d=b-a;t=np.clip(((x-a[0])*d[0]+(y-a[1])*d[1]+(z-a[2])*d[2])/(d@d),0,1)
    q=np.sqrt(((x-a[0]-t*d[0])/fx)**2+(y-a[1]-t*d[1])**2+(z-a[2]-t*d[2])**2)-(ra+(rb-ra)*t);smin(D,s,q.astype(np.float32),k)
def ell(D,c,r,k=.03,rot=0.,cutout=False):
    """ellipsoid; rot tilts it in the y-z plane (degrees, top forward)"""
    c=np.array(c,float);r=np.array(r,float);m=k*2+.02;R=max(r[1],r[2]);s=box(c-[r[0],R,R],c+[r[0],R,R],m);x,y,z=pts(s);a=np.radians(rot);y_=(y-c[1])*np.cos(a)+(z-c[2])*np.sin(a);z_=-(y-c[1])*np.sin(a)+(z-c[2])*np.cos(a)
    p=np.sqrt(((x-c[0])/r[0])**2+(y_/r[1])**2+(z_/r[2])**2);q=np.sqrt(((x-c[0])/r[0]**2)**2+(y_/r[1]**2)**2+(z_/r[2]**2)**2);d=(p*(p-1)/np.maximum(q,1e-6)).astype(np.float32)
    if cutout: D[s]=-smin2(-D[s],d,k)
    else: smin(D,s,d,k)
def smin2(a,b,k): h=np.clip(.5+.5*(a-b)/k,0,1);return a*(1-h)+b*h-k*h*(1-h)
from scipy.interpolate import PchipInterpolator as PC
def loft(D,o,ax,up,st,k=.03,sup=2.):
    """stations along an axis: (t, top, bottom, half width)"""
    o=np.array(o,float);ax=np.array(ax,float);up=np.array(up,float);st=np.array(st,float);y,z=np.meshgrid(gy,gz,indexing='ij');t=(y-o[1])*ax[1]+(z-o[2])*ax[2];v=(y-o[1])*up[1]+(z-o[2])*up[2]
    tc=np.clip(t,st[0,0],st[-1,0]);T,B_,Wd=[PC(st[:,0],st[:,i])(tc) for i in(1,2,3)];c=(T+B_)/2;h=(T-B_)/2;out=np.maximum(np.abs(t-tc),0)
    for i,x in enumerate(hx):
        q=((np.abs(x)/Wd)**sup+(np.abs(v-c)/h)**sup)**(1/sup);d=(q-1)*np.minimum(h,Wd);d=np.where(out>0,np.sqrt(np.maximum(d,0)**2+out**2)+np.minimum(d,0)*0,d);D[i]=smin2(D[i],d.astype(np.float32),k)
D=new()
loft(D,(0,0,0),(0,1,0),(0,0,1),[(-.575,1.00,.82,.07),(-.53,1.08,.745,.125),(-.46,1.17,.69,.158),(-.36,1.262,.658,.175),(-.30,1.272,.648,.190),(-.18,1.248,.636,.222),(0,1.218,.630,.250),(.15,1.216,.648,.254),(.28,1.242,.700,.240),(.40,1.252,.765,.222),(.50,1.222,.80,.195),(.58,1.150,.83,.150),(.64,1.05,.88,.085)],.01,2.15)
# neck
a=np.array([0,-.40,1.045]);b=np.array([0,-.865,1.345]);L_=np.linalg.norm(b-a);ax=(b-a)/L_;up=np.array([0,ax[2],-ax[1]]);up=up if up[2]>0 else -up
loft(D,a,ax,up,[(-.02,.18,-.24,.125),(.10,.165,-.205,.105),(.22,.142,-.165,.084),(.34,.122,-.135,.070),(.46,.108,-.118,.064),(.55,.085,-.095,.058)],.10)
# head
po=np.array([0,-.868,1.372]);hd=np.array([0,-np.cos(np.radians(57)),-np.sin(np.radians(57))]);hn=np.array([0,hd[2],-hd[1]]);hn=hn if hn[1]<0 else -hn
hp=lambda t,x,f:po+hd*t+np.array([x,0,0])+hn*f
Dh=new()
loft(Dh,po,hd,hn,[(-.035,.035,-.075,.045),(.02,.066,-.115,.068),(.08,.078,-.138,.083),(.14,.080,-.146,.086),(.20,.070,-.135,.078),(.26,.060,-.104,.064),(.33,.053,-.080,.053),(.40,.050,-.069,.049),(.46,.047,-.066,.052),(.505,.036,-.060,.050),(.535,.008,-.040,.032)],.01,2.25)
cap(Dh,hp(.10,.062,.030),hp(.17,.071,.026),.026,.022,.02)                         # brow
ell(Dh,hp(.115,.058,-.085),(.034,.066,.076),.02,33)                              # jaw
cap(Dh,hp(.17,.066,-.022),hp(.29,.049,-.018),.014,.010,.018)                      # the ridge of the cheek
cap(Dh,hp(.20,.022,.050),hp(.40,.018,.036),.020,.016,.02)                        # nose bone
ell(Dh,hp(.475,.033,.012),(.025,.040,.034),.018,33);ell(Dh,hp(.500,.016,-.052),(.030,.028,.022),.014,33)   # nostril wing, chin
ell(Dh,hp(.490,.047,.020),(.013,.021,.011),.007,-10,True)                         # nostril
cap_=hp(.43,.05,-.030);
s=box(hp(.40,.0,-.05)-.03,hp(.55,.07,-.0)+.03,.02);x,y,z=pts(s);t=(y-po[1])*hd[1]+(z-po[2])*hd[2];f=(y-po[1])*hn[1]+(z-po[2])*hn[2];g=np.abs(f+.030+.10*(t-.5)*-.4);m=np.clip((t-.425)/.02,0,1);Dh[s]+=(.0045*np.exp(-(g/.0035)**2)*m).astype(np.float32)   # mouth
ec=hp(.148,.0705,.018);ell(Dh,ec+np.array([.004,0,0]),(.024,.031,.026),.010,33);ell(Dh,ec+np.array([.024,-.003,0]),(.018,.0205,.0125),.004,33,True)
D=smin2(D,Dh,.035)
# shoulder and forearm
ell(D,(.128,-.405,1.02),(.052,.115,.235),.045,-24);ell(D,(.150,-.345,.835),(.044,.115,.105),.04,-20);ell(D,(.112,-.505,.915),(.055,.062,.11),.06)   # shoulder blade, triceps, point of the shoulder
ell(D,(.048,-.540,.87),(.060,.060,.13),.06)                                      # breast
F_=[]
Df=new();cap(Df,(.128,-.385,.80),(.126,-.415,.60),.082,.052,.03);cap(Df,(.126,-.415,.60),(.122,-.418,.42),.050,.033,.03);ell(Df,(.140,-.43,.66),(.036,.045,.10),.03,4)
ell(Df,(.122,-.421,.392),(.036,.036,.048),.018);cap(Df,(.122,-.402,.415),(.122,-.402,.372),.022,.022,.015)
cap(Df,(.122,-.421,.36),(.122,-.419,.165),.0245,.0225,.012);cap(Df,(.122,-.395,.355),(.122,-.396,.155),.0135,.014,.010);ell(Df,(.122,-.412,.132),(.030,.034,.034),.014);cap(Df,(.122,-.392,.128),(.122,-.392,.116),.016,.014,.012)
cap(Df,(.122,-.418,.12),(.122,-.452,.055),.0245,.030,.016)
D=smin2(D,Df,.035)
# quarters
ell(D,(.118,.415,1.02),(.105,.20,.225),.05,18);ell(D,(.128,.46,.86),(.078,.150,.185),.045,8);cap(D,(.095,.585,1.03),(.115,.545,.72),.075,.050,.04);ell(D,(.145,.275,.755),(.062,.075,.095),.045,25)
ell(D,(.13,.33,1.15),(.10,.10,.07),.05)
Dr=new();cap(Dr,(.138,.315,.76),(.132,.455,.60),.088,.054,.04);cap(Dr,(.132,.455,.60),(.128,.555,.505),.052,.036,.03);cap(Dr,(.126,.535,.72),(.126,.606,.548),.034,.017,.035);cap(Dr,(.127,.52,.66),(.126,.592,.535),.016,.012,.04)
ell(Dr,(.126,.572,.492),(.033,.043,.056),.02,-10);cap(Dr,(.126,.617,.545),(.126,.595,.44),.0215,.0185,.018);cap(Dr,(.126,.566,.45),(.126,.548,.17),.0275,.0245,.014);cap(Dr,(.126,.596,.43),(.126,.576,.16),.0145,.0145,.010)
ell(Dr,(.126,.553,.138),(.031,.036,.035),.014);cap(Dr,(.126,.574,.134),(.126,.574,.120),.016,.014,.012);cap(Dr,(.126,.548,.125),(.126,.512,.055),.0255,.030,.016)
D=smin2(D,Dr,.04)
# hollows: flank, groove of the neck, between the thighs
ell(D,(.262,.245,.95),(.030,.055,.10),.04,15,True);ell(D,(.135,-.60,1.05),(.045,.12,.035),.04,-35,True)
i0=int(np.argmin(np.abs(hx)));half=D[i0:];full=np.concatenate([half[:0:-1],half],0);ox=hx[i0]-H*(len(half)-1)
from scipy.ndimage import gaussian_filter
full=gaussian_filter(full,.7);v,f,_,_=marching_cubes(np.pad(full,1,constant_values=1),0.);v=(v-1)*H+[ox,lo[1],lo[2]];f=f[:,::-1];v,f=largest(v,f.tolist());f=flipto(v,f,v-np.array([0,0,.95]) )
v=smooth(v,f,4,.5);print('mule',len(v),v.min(0),v.max(0))
np.savez('mule_body.npz',V=v,F=np.array(f),po=po,hd=hd,hn=hn,ec=ec)
