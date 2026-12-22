"""The mule cart: planks, wheels, harness, two loads made of the game's own props. Built in the mule's space (front -y); shifted later."""
src=open('mule_build.py').read()
a=src.index("# saddle cloth");b=src.index("# girths, breast");c=src.index("def bodypath");d=src.index("half=[(.0,-.66");e=src.index("# halter, dark green");f0=src.index("kp=[rn+[0,0,-.022]");g=src.index("# --- where the coat is pale")
_bits=[src[:a],src[src.index("def ringstrap"):src.index("ringstrap('girth1'")],src[c:d],src[e:f0],src[g:src.index("P.save('mule.pkl')")]]
for _b in _bits: exec(_b)
rg=rngs(11);r01=lambda a,b:rg.uniform(a,b)
AX=1.85;RW=.5825;ZF=.80                               # axle, wheel radius, floor height
_id=[0]
def beam(path,w,h,up=(0,0,1),n=None,bev=.006,taper=None,warp=.0015,mat='wood',name=None,seg=.06):
    """a squared timber along a path; w across, h along up. at: metres along, metres across, a number of its own"""
    path=np.array(path,float);L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(path,axis=0),axis=1))];n=n or max(3,int(L[-1]/seg)+1);t=np.linspace(0,L[-1],n);t=np.sort(np.r_[t,bev,L[-1]-bev]);p=np.stack([(PC(L,path[:,i])(t) if len(L)>2 else np.interp(t,L,path[:,i])) for i in range(3)],1)
    T=np.gradient(p,axis=0);T/=np.linalg.norm(T,axis=1,keepdims=True);U=np.array(up,float)-T*(T@np.array(up,float))[:,None];U/=np.linalg.norm(U,axis=1,keepdims=True);S=np.cross(T,U);tp=np.ones(len(t)) if taper is None else np.interp(t/L[-1],*taper)
    _id[0]+=1;k=_id[0];ph=rg.uniform(0,6.28,4);wob=lambda q:warp*(np.sin(t*7+ph[q])+.6*np.sin(t*17+ph[q-1]))
    W=w/2*tp+wob(0);Hh=h/2*tp+wob(1);end=np.where((t<bev*.5)|(t>L[-1]-bev*.5),bev,0);cs=[(-1,-1,0,1),(-1,-1,1,0),(1,-1,-1,0),(1,-1,0,1),(1,1,0,-1),(1,1,-1,0),(-1,1,1,0),(-1,1,0,-1)];V_=[];A_=[]
    acr=0
    for j,(sx,sz,bx,bz) in enumerate(cs): 
        x=sx*(W-end)+bx*bev;z=sz*(Hh-end)+bz*bev;V_.append(p+S*x[:,None]+U*z[:,None]+wob(2)[:,None]*S);acr_=[0,bev,w,w+bev,w+h,w+h+bev,2*w+h,2*w+h+bev][j];A_.append(np.c_[t,np.full(len(t),acr_),np.full(len(t),k)])
    m=len(t);V_=np.concatenate(V_);F2=[[j*m+i,j*m+i+1,((j+1)%8)*m+i+1,((j+1)%8)*m+i] for j in range(8) for i in range(m-1)]+[[j*m for j in range(8)],[j*m+m-1 for j in range(7,-1,-1)]];V_,F2=orient(V_,F2);return V_,F2,np.concatenate(A_)
def putall(name,L,mat):
    v,f=join([(a,b) for a,b,_ in L]);P.put(name,v,f,mat,at=np.concatenate([c for _,_,c in L]));P[name]['parts']=[(len(a),len(b)) for a,b,_ in L]
W2=.545;Y0,Y1=.98,2.74
# the two long timbers: under the bed, then out on either side of him
sh=[]
for s in(1,-1): sh.append(beam([(s*.40,Y1-.02,ZF-.065),(s*.40,1.6,ZF-.065),(s*.395,1.0,ZF-.055),(s*.372,.55,ZF+.0),(s*.352,.05,ZF+.075),(s*.335,-.55,ZF+.115)],.066,.082,taper=([0,.52,.7,1.],[1,1,.86,.62]),bev=.012,warp=.001))
putall('shafts',sh,'wood')
fr=[beam([(-.60,y,ZF-.010),(.60,y,ZF-.010)],.075,.05) for y in(1.04,1.5,2.15,2.66)]+[beam([(-.57,AX,RW),(.57,AX,RW)],.095,.105,bev=.012),beam([(-.50,AX,ZF-.085),(.50,AX,ZF-.085)],.085,.13,bev=.01)];putall('frame',fr,'wood')
fl=[];wd=2*W2/7
for i in range(7): x=-W2+wd*(i+.5);fl.append(beam([(x,Y0+r01(-.012,.012),ZF+.03+r01(-.002,.002)),(x,Y1+r01(-.015,.015),ZF+.03+r01(-.002,.002))],wd-.006,.028,bev=.004))
putall('floor',fl,'wood')
SH=lambda q:.085*(2*np.abs(q-.5))**2.2
bd=[]
for s in(1,-1):
    for j in range(3): bd.append(beam([(s*(W2+.004+j*.016+.018*np.sin(np.pi*q)),Y0-.01-j*.022+(Y1-Y0+.02+j*.044)*q,ZF+.096+j*.114+SH(q)*(.30+.35*j)) for q in np.linspace(0,1,9)],.024,.106,up=(s*.15,0,1),bev=.004))
for y,q in((Y0+.01,-1),(Y1-.01,1)):
    for j in range(4): bd.append(beam([(-W2-.0-j*.014,y+q*j*.020,ZF+.105+j*.112),(W2+.0+j*.014,y+q*j*.020,ZF+.105+j*.112)],.024,.106,bev=.004))
putall('sides',bd,'wood')
st=[]
for s in(1,-1):
    for y in(1.08,1.55,2.10,2.62): q=(y-Y0)/(Y1-Y0);o_=.018*np.sin(np.pi*q);st.append(beam([(s*(W2+.036+o_),y,ZF-.05),(s*(W2+.082+o_),y,ZF+.41+SH(q))],.046,.034,up=(1,0,0),bev=.005))
    st.append(beam([(s*(W2+.056+.018*np.sin(np.pi*q)),Y0-.09+(Y1-Y0+.18)*q,ZF+.402+SH(q)) for q in np.linspace(0,1,9)],.058,.032,bev=.008))
for y,q in((Y0-.016,-1),(Y1+.016,1)):
    for x in(-.30,.30): st.append(beam([(x,y,ZF-.02),(x,y+q*.068,ZF+.50)],.05,.026,up=(0,1,0),bev=.004))
putall('stakes',st,'wood')
ir=[]
for s in(1,-1):
    for y in(1.08,1.55,2.10,2.62):
        for z in(.105,.217,.329): 
            u=np.linspace(0,2*np.pi,9)[:-1];c_=np.array([s*(W2+.066+(z-.105)*.10+.018*np.sin(np.pi*(y-Y0)/(Y1-Y0))),y,ZF+z+SH((y-Y0)/(Y1-Y0))*.8]);v=np.vstack([c_+np.stack([0*u,np.cos(u)*.0085,np.sin(u)*.0085],1),[c_+[s*.006,0,0]]]);f=[[i,(i+1)%8,8] for i in range(8)];f=flipto(v,f,np.tile([s,0,0],(9,1)));ir.append((v,f,np.zeros((9,3))))
    for y in(Y0+.035,Y1-.035): ir.append(beam([(s*(W2+.020),y,ZF+.05),(s*(W2+.056),y,ZF+.45)],.046,.006,up=(1,0,0),bev=.001))
putall('irons',ir,'ironw')
# --- a wheel: nave, twelve spokes, six felloes, the tyre. Axis along x, centre at the origin, outside +x
def lathe(pr,n,x0=0.):
    a=np.linspace(0,2*np.pi,n,endpoint=False);v=np.concatenate([np.stack([np.full(n,x0+x),np.cos(a)*r,np.sin(a)*r],1) for x,r in pr]);f=grid_faces(n,len(pr));f=flipto(v,f,v*[.3,1,1]);return v,f,np.c_[np.repeat(np.r_[0,np.cumsum(np.hypot(*np.diff(np.array(pr),axis=0).T))],n),np.tile(a*.08,len(pr)),np.full(len(v),50.)]
NS=12
def wheel(nm,s,x):
    W_=[];r_i=RW-.012
    hub=[(-.125,.0),(-.125,.050),(-.120,.056),(-.085,.060),(-.045,.078),(.045,.080),(.080,.064),(.115,.056),(.122,.050),(.122,.030),(.136,.028),(.137,.0)];v,f,at=lathe(hub,48);W_.append((v,f,at))
    for i in range(NS):
        a=2*np.pi*(i+.5)/NS;d=np.array([0,np.cos(a),np.sin(a)]);dish=.018;v,f,at=beam([d*.066+[.0,0,0],d*.20+[.004,0,0],d*.38+[dish*.7,0,0],d*(r_i-.055)+[dish,0,0]],.052,.037,up=np.cross([1.,0,0],d),taper=([0,.12,.35,.9,1],[1.15,1.1,.88,.84,.9]),bev=.009,warp=.0005,seg=.05);W_.append((v,f,at))
    for i in range(6):
        aa=np.linspace(2*np.pi*i/6+.0015,2*np.pi*(i+1)/6-.0015,16);v,f,at=beam(np.stack([0*aa+.018,np.cos(aa)*(r_i-.031),np.sin(aa)*(r_i-.031)],1),.062,.066,up=(1,0,0),bev=.007,n=22,warp=.0004)
        W_.append((v,f,at))
    ty=lathe([(-.013,RW-.013),(-.013,RW-.001),(-.011,RW),(.047,RW),(.049,RW-.001),(.049,RW-.013)],96)
    ib=[lathe([(x0-.011,r0-.006),(x0-.011,r0+.004),(x0+.011,r0+.004),(x0+.011,r0-.006)],48) for x0,r0 in((-.098,.0585),(-.052,.0755),(.052,.0775),(.100,.0600))]
    for L_,mt,k in((W_,'woodw','wood'),([ty],'tyre','tyre'),(ib,'ironw','band')):
        v,f=join([(a,b) for a,b,_ in L_]);at=np.concatenate([c for _,_,c in L_])
        if s<0: v=v*[-1,1,1];f=[q[::-1] for q in f]
        P.put(nm+k,v+[x,AX,RW],f,mt,at=at,rp=v+[x*3,0,0])
wheel('wl_',1,.665);wheel('wr_',-1,-.665)
# --- the tool box, a chain under the bed, the hoops and the cover
bx=W2+.115;tb=[beam([(bx+.06,1.22,ZF+.20),(bx+.06,1.52,ZF+.20)],.135,.15,bev=.006),beam([(bx+.055,1.205,ZF+.292),(bx+.055,1.535,ZF+.292)],.165,.022,up=(.25,0,1),bev=.005)];putall('box',tb,'wood')
bi=[beam([(bx+.131,y,ZF+.13),(bx+.131,y,ZF+.275)],.022,.005,up=(1,0,0),bev=.001) for y in(1.27,1.47)]+[beam([(bx+.134,1.35,ZF+.225),(bx+.134,1.39,ZF+.225)],.055,.010,up=(1,0,0),bev=.002)];putall('boxiron',bi,'ironw')
def chain(pts,name,r=.0048,lk=.040):
    pts=np.array(pts,float);t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))];n=int(t[-1]/(lk*.72));c=PC(t,pts)(np.linspace(0,t[-1],n));T=np.gradient(c,axis=0);T/=np.linalg.norm(T,axis=1,keepdims=True);o=[]
    for i in range(n):
        a_=np.cross(T[i],[1.,.2,.1]);a_/=np.linalg.norm(a_);b_=np.cross(T[i],a_);w=a_ if i%2 else b_;u=np.linspace(0,2*np.pi,15);o.append(tube(c[i]+np.cos(u)[:,None]*T[i]*lk*.5+np.sin(u)[:,None]*w*lk*.30,r,5,False))
    v,f=join(o);P.put(name,v,f,'ironw',at=np.zeros((len(v),3)));return c
ch=chain([(W2+.09,2.12,ZF-.03),(W2+.095,2.17,ZF-.17),(W2+.095,2.27,ZF-.215),(W2+.095,2.37,ZF-.16),(W2+.09,2.42,ZF-.03)],'chain');np.save('cart_chain.npy',ch)
HY=np.linspace(Y0-.02,Y1+.02,5);HB=ZF+.41;HW=W2+.045;HH=.70
def arch(a_,y,g=0.): x=np.cos(a_);z=np.sin(a_);return np.stack([np.sign(x)*np.abs(x)**.72*(HW+g),np.full_like(a_,y),HB+np.abs(z)**.86*(HH+g)],-1)
hp_=[];aa=np.linspace(0,np.pi,36)
for y in HY:
    q=(y-Y0)/(Y1-Y0);v,f=tube(arch(aa,y)+[0,0,SH(np.clip(q,0,1))*.6],.013,8);hp_.append((v,f,np.c_[np.tile(aa,8)[:len(v)]*.8,np.zeros(len(v)),np.full(len(v),y)]))
P.put('C_hoops',*join([(v,f) for v,f,_ in hp_]),'wood',at=np.concatenate([q for *_,q in hp_]))
nu,nv=97,121;U_=np.linspace(-.035,np.pi+.035,nu);yy=np.linspace(Y0-.10,Y1+.10,nv);v=[];rs=[]
for y in yy:
    q=(y-Y0)/(Y1-Y0);e=max(0,-q,q-1)/.057;t=arch(U_,y,.016-.05*e**2*0);t[:,2]+=SH(np.clip(q,0,1))*.6;t[:,1]+=np.sign(q-.5)*e*.05*np.abs(np.sin(U_));low_=np.clip(.12-np.minimum(U_,np.pi-U_),0,.2);t[:,2]-=low_*.75;t[:,0]+=np.sign(np.cos(U_))*low_*.52;v.append(t)
v=np.concatenate(v);f=grid_faces(nu,nv,False);f=flipto(v,f,v-[0,AX,1.2]);ft=tri(f)
Rv=v.copy();Rv[:,1]=AX+(Rv[:,1]-AX)*1.035;c_=np.array([0,0,HB]);Rv[:,[0,2]]=c_[[0,2]]+(Rv[:,[0,2]]-c_[[0,2]])*1.018
hv_,hf_=join([(a,b) for a,b,_ in hp_]);hd_,hfd=subdiv(hv_,hf_,1);cen_=np.array([0,0,1.25]);nn=hd_-cen_;nn[:,1]=0;nn/=np.linalg.norm(nn,axis=1,keepdims=True)
UU=np.tile(U_,nv);edge=np.minimum(UU,np.pi-UU);row=np.repeat(np.arange(nv),nu);pin=np.where((edge<-.02)&((row%12)<2),1.,np.where((edge<.0),.25,0));ends=(row==0)|(row==nv-1);pin=np.where(ends&((np.tile(np.arange(nu),nv)%8)==0),.8,pin)
cl=Cloth(v+rngs(3).normal(0,.002,v.shape),ft,Rv,pin,bend=1.2e-6,selfd=.0,thick=.012,fric=.3)
for i in range(70):
    if i==52:cl.k['damp']=8
    cl.step(hd_,hd_,nn,sub=40)
X_=cl.X.astype(float);print('cover moved',np.abs(X_-v).max());at=np.c_[np.tile(np.linspace(0,1,nu),nv),np.repeat(np.linspace(0,1,nv),nu),np.zeros(nu*nv)]
P.put('C_cover',X_,f,'cover',at=at,rp=np.c_[np.tile(U_*.75,nv),np.repeat(yy,nu),np.zeros(nu*nv)]);P['C_cover']['load']=P['C_hoops']['load']='C'
# --- harness
def collarpath(off,n=96):
    ax=np.array([0,-.80,.60]);return around((0,-.455,1.015),ax,n,off,r0=.42)
p,no=collarpath(.030);p=g1(p,4,axis=0,mode='wrap');v,f=[],[];k=14;T=np.roll(p,-1,0)-np.roll(p,1,0);T/=np.linalg.norm(T,axis=1,keepdims=True);no=no-T*(no*T).sum(1,keepdims=True);no=g1(no,5,axis=0,mode='wrap');no/=np.linalg.norm(no,axis=1,keepdims=True);S_=np.cross(T,no);n=len(p);R_=.034+.012*np.clip(-(p[:,2]-1.05)/.25,-.4,1)
v=np.concatenate([p+(no*np.cos(q)*(R_*(1+.03*np.sin(np.arange(n)*.8)))[:,None]+S_*np.sin(q)*R_[:,None]*1.35) for q in np.linspace(0,2*np.pi,k,endpoint=False)]);f=[[j*n+i,j*n+(i+1)%n,((j+1)%k)*n+(i+1)%n,((j+1)%k)*n+i] for j in range(k) for i in range(n)];f=flipto(v,f,v-np.tile(p,(k,1)));L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))];P.put('collar',v,f,'collar',at=np.c_[np.tile(L,k),np.repeat(np.arange(k)/k,n),np.zeros(n*k)])
hm=[]
top_i=int(np.argmax(p[:,2]))
for s in(1,-1):
    q=[p[i]+no[i]*.050-S_[i]*0 for i in range(n) if p[i][0]*s>.035 and p[i][2]<1.34 and p[i][2]>.80];q=np.array(sorted(q,key=lambda w:w[2]));q=np.vstack([q[2:-2],q[-1]+[s*.03,.0,.085]]);hm.append(beam(resample(q,14,False),.026,.034,up=(s,0,0),bev=.007,warp=.0004))
putall('hames',hm,'woodw')
# saddle, back band, girth
nu,nv=33,20;ph=np.linspace(-1.05,1.05,nu);yy=np.linspace(-.205,.045,nv);v=[]
for y0 in yy:
    for q in ph:
        c_=np.array([0,y0,.95]);d_=np.array([np.sin(q),0,np.cos(q)]);r=bv.ray_cast(Vector(c_+d_*.6),Vector(-d_));e_=min(1,min(1.05-abs(q),.0+min(y0+.205,.045-y0)*4)*5);v.append(np.array(r[0])+np.array(r[1])*(.008+.034*np.sqrt(max(e_,0))))
v=np.array(v);f=grid_faces(nu,nv,False);f=flipto(v,f,v-[0,0,.9]);v=smooth(v,f,3,.5);P.put('pad',v,f,'pad',at=np.c_[np.tile(np.linspace(0,1,nu),nv),np.repeat(np.linspace(0,1,nv),nu),np.zeros(nu*nv)])
ringstrap('girth1',(0,-.08,.94),(0,1,0),.019,.004,'leather')
pb,nb=around((0,-.08,.95),(0,1,0),121,.050,span=(0,np.pi)) if False else (None,None)
q=[];
for a_ in np.linspace(-1.25,1.25,50):
    d_=np.array([np.sin(a_),0,np.cos(a_)]);c_=np.array([0,-.08,.95]);r=bv.ray_cast(Vector(c_+d_*.6),Vector(-d_));q.append(np.array(r[0])+d_*(.047+.012*abs(a_)))
q=np.array(q);q=np.vstack([np.linspace([-.372,-.08,.875],q[0],8)[:-1],q,np.linspace(q[-1],[.372,-.08,.875],8)[1:]]);no_=q-[0,-.08,.80];no_[:,1]=0;v,f,at=strap(q,no_/np.linalg.norm(no_,axis=1,keepdims=True),.022,.005,closed=False,sm=2.);P.put('backband',v,f,'leather2',at=at)
def flat(pts,w,mat,name,out,n=40,sm=1.):
    pts=np.array(pts,float);t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))];q=PC(t,pts)(np.linspace(0,t[-1],n));v,f,at=strap(q,np.tile(np.array(out,float),(n,1)),w,.004,closed=False,sm=sm);P.put(name,v,f,mat,at=at)
for s,k in((1,'l'),(-1,'r')):
    flat([(s*.262,-.455,.93),(s*.292,-.1,.90),(s*.33,.4,.84),(s*.36,1.0,.765)],.015,'leather','trace_'+k,(s,0,.1))
    p_,n_=bodypath([(s*.29,.12,.915),(s*.262,.30,.945),(s*.20,.52,.955),(s*.10,.655,.96),(s*.0,.69,.96)],.004,50);v,f,at=strap(p_,n_,.019,closed=False);P.put('breech_'+k,v,f,'leather',at=at)
    flat([(s*.345,.05,.885),(s*.30,.09,.905),(s*.275,.15,.92)],.013,'leather','tie_'+k,(s,0,.2),12)
    p_,n_=bodypath([(s*.235,.42,.95),(s*.20,.44,1.12),(s*.10,.46,1.23),(s*.0,.46,1.26)],.004,34);v,f,at=strap(p_,n_,.012,closed=False);P.put('hip_'+k,v,f,'leather',at=at)
    kp=np.array([hp(.312,s*.066,-.016),[s*.135,-.76,1.19],[s*.150,-.52,1.24],[s*.125,-.30,1.335],[s*.115,-.08,1.342],[s*.15,.45,1.30],[s*.22,1.0,1.245]]);t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(kp,axis=0),axis=1))];p_=PC(t,kp)(np.linspace(0,t[-1],70));v,f=tube(p_,.0046,7);P.put('rein_'+k,v,f,'rope',at=np.c_[np.tile(np.arange(7)/7,70),np.repeat(np.linspace(0,t[-1],70),7)])
p_,n_=bodypath([(0,.03,1.24),(0,.2,1.23),(0,.45,1.26),(0,.6,1.17),(0,.645,1.12)],.005,40);v,f,at=strap(p_,n_,.013,closed=False);P.put('crupper',v,f,'leather',at=at)
# --- the loads: the game's own props
K='/home/claude/rio/godot/kit/props/'
def prop(fn,pick):
    old=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=K+fn);new_=[o for o in bpy.data.objects if o not in old];out=[]
    for o in new_:
        if o.type!='MESH' or not pick(o.name): continue
        m=o.data;m.calc_loop_triangles();V_=np.array([o.matrix_world@v.co for v in m.vertices]);uv=np.array([l.uv for l in m.uv_layers[0].data]);Fs_=[list(q.vertices) for q in m.polygons];mi=[q.material_index for q in m.polygons];ls=[list(q.loop_indices) for q in m.polygons]
        for mt in sorted(set(mi)):
            fi=[i for i,x in enumerate(mi) if x==mt];nt=m.materials[mt].node_tree;im={}
            for l_ in nt.links:
                if l_.from_node.type=='TEX_IMAGE' and l_.to_node.type in('BSDF_PRINCIPLED','MIX','NORMAL_MAP'): im['n' if l_.to_node.type=='NORMAL_MAP' else 'c']=bpy.path.abspath(l_.from_node.image.filepath)
            u=np.unique([x for i in fi for x in Fs_[i]]);mp={a:b for b,a in enumerate(u)};out.append((V_[u],[[mp[x] for x in Fs_[i]] for i in fi],np.concatenate([uv[ls[i]] for i in fi]),im,m.materials[mt].name))
    print(fn,[o.name for o in new_],[(len(o[1]),o[3],o[4]) for o in out]);[bpy.data.objects.remove(o) for o in new_];return out
IM={}
def place(pre,parts,at,yaw=0,sc=1.,tilt=0.):
    R=axr([0,0,1],yaw)@axr([1,0,0],tilt)
    for i,(v,f,uv,im,mn) in enumerate(parts):
        nm='%s%d'%(pre,i);P.put(nm,(v*sc)@R.T+np.array(at),f,'img:'+mn);P[nm]['uv']=uv;P[nm]['tf']=(R,sc,np.array(at,float));P[nm]['load']=pre[0];IM[mn]=im
sack=prop('resources/sack.glb',lambda n:True);bar=prop('resources/barrel.glb',lambda n:True);cr=prop('resources/crate.glb',lambda n:True);lb=prop('resources/lemon_basket.glb',lambda n:True)
bb=lambda L:(np.min([v.min(0) for v,*_ in L],0),np.max([v.max(0) for v,*_ in L],0));print('sizes',[np.round(bb(q)[1]-bb(q)[0],2) for q in(sack,bar,cr,lb)])
KK=K+'resources/'
IMF=dict(SackCloth='sack_Sack',BarrelOak='barrel_Barrel',CratePine='crate_Crate2',CrateStraw='crate_Straw',LemonBasketTex='lemon_basket_LemonBasket')
cen=lambda L:[(v-[*(bb(L)[0]+bb(L)[1])[:2]/2,bb(L)[0][2]],f,u,i_,m) for v,f,u,i_,m in L]
sack,bar,lb=cen(sack),cen(bar),cen(lb);closed=cen(cr[:2]);openc=cen(cr[2:]);Z=ZF+.046
for j,(p_,yaw,sc) in enumerate((((.02,1.27,Z),.05,1.12),((-.03,1.76,Z),3.10,1.12),((.05,1.50,Z+.225),.16,1.05))): place('A%d_'%j,sack,p_,yaw,sc,0)
place('A3_',lb,(.265,2.36,Z),.5,1.08);place('A4_',lb,(-.265,2.38,Z),2.2,1.08)
place('B0_',bar,(.262,1.29,Z),.4,.84);place('B1_',bar,(-.262,1.30,Z),2.6,.84)
place('B2_',closed,(.27,1.92,Z),1.571,1.05);place('B3_',closed,(-.27,1.90,Z),1.60,1.05);place('B4_',openc,(.02,2.46,Z),.03,1.08)
P['_im']={k:(KK+v+'_c.jpg',KK+v+'_n.jpg') for k,v in IMF.items()};P.save('cart.pkl');print(len(P))
