import sys;from cscene import *;from parts import *;from scipy.ndimage import gaussian_filter1d as g1
from scipy.spatial import cKDTree
kind='cart';RES=3072;HAIR=('mane','tail','earhair_l','earhair_r');I={}
reset();P=pickle.load(open('cart.pkl','rb'));im=P.pop('_im');S=bpy.context.scene;L=[];BN=['x']
for n_,k_ in [('tailcore',14),('ring',6),('rein_l',7),('rein_r',7)]:
    p=P[n_];v=p['V'];m=(len(v)//k_)*k_;c=np.repeat(v[:m].reshape(-1,k_,3).mean(1),k_,0);p['F']=flipto(v,p['F'],v-c)
for p in P.values(): p['W']=np.ones((len(p['V']),1))
def deci(V,Fs,n,uvl=None,keep=None):
    """decimate to n triangles; uv kept if given"""
    o=mk('d',V,Fs)
    if uvl is not None:
        l=o.data.uv_layers.new(name='UV');l.data.foreach_set('uv',np.asarray(uvl,np.float32).ravel())
    nt=len(tri(Fs));m=o.modifiers.new('d','DECIMATE');m.ratio=min(1,n/nt);m.use_collapse_triangulate=True
    if keep is not None:
        g=o.vertex_groups.new(name='k');
        for i,w in enumerate(keep): g.add([i],float(w),'REPLACE')
        m.vertex_group='k';m.invert_vertex_group=True;m.vertex_group_factor=1.
    ev=o.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.data;v,f=get(o,True);uv=None
    if uvl is not None: uv=np.empty(len(me.loops)*2,np.float32);me.uv_layers[0].data.foreach_get('uv',uv);uv=uv.reshape(-1,2)
    f=[f_ for f_ in f];bpy.data.objects.remove(o);return v,f,uv
def smart(V,Fs,ang=62):
    o=mk('u',V,Fs);bpy.context.view_layer.objects.active=o;o.select_set(True);o.data.uv_layers.new(name='UV');bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(ang),island_margin=.0,area_weight=0.6);bpy.ops.uv.average_islands_scale();bpy.ops.object.mode_set(mode='OBJECT')
    uv=np.empty(len(o.data.loops)*2,np.float32);o.data.uv_layers[0].data.foreach_get('uv',uv);uv=uv.reshape(-1,2).astype(float);bpy.data.objects.remove(o);return norm(V,Fs,uv)
def norm(V,Fs,uv,dens=1.):
    """scale so that 1 uv = 1 metre"""
    a3=a2=0;k=0
    for f in Fs:
        for i in range(1,len(f)-1):
            a3+=np.linalg.norm(np.cross(V[f[i]]-V[f[0]],V[f[i+1]]-V[f[0]]));p=uv[k+i]-uv[k];q=uv[k+i+1]-uv[k];a2+=abs(p[0]*q[1]-p[1]*q[0])
        k+=len(f)
    return uv*np.sqrt(a3/max(a2,1e-12))*dens
def grid(p,nu,ju,rows,wrap=True):
    """take every ju-th column and the listed rows from a swept grid; uv straight from the grid"""
    V=p['V'];cols=list(range(0,nu,ju));k=len(cols);G=np.concatenate([V[r*nu:(r+1)*nu][cols] for r in rows]);Fs=[];uv=[]
    for a in range(len(rows)-1):
        for i in range(k if wrap else k-1):
            Fs.append([a*k+i,a*k+(i+1)%k,(a+1)*k+(i+1)%k,(a+1)*k+i]);uv+=[(i/k,-a/len(rows)),((i+1)/k,-a/len(rows)),((i+1)/k,-(a+1)/len(rows)),(i/k,-(a+1)/len(rows))]
    # match the outward side of the high mesh
    n=normals(G,Fs);nh=normals(V,p['F']);nh=np.concatenate([nh[r*nu:(r+1)*nu][cols] for r in rows])
    if (n*nh).sum()<0:
        Fs=[f[::-1] for f in Fs];u=np.array(uv).reshape(-1,4,2)[:,::-1];uv=u.reshape(-1,2)
    # real proportions: average girth and height
    g3=G.reshape(len(rows),k,3);girth=np.linalg.norm(np.diff(np.concatenate([g3,g3[:,:1]],1),axis=1),axis=2).sum(1).max();hs=np.r_[0,np.cumsum(np.linalg.norm(np.diff(g3,axis=0),axis=2).mean(1))]
    uv=np.array(uv,float);uv[:,1]=-np.interp(np.round(-uv[:,1]*len(rows)),np.arange(len(rows)),hs);uv[:,0]*=girth
    return G,Fs,uv
def put(name,V,Fs,uv,dens,hi,W=None,part=0,ext=.012,ray=.03,bind=None):
    if W is None:                               # weights from the nearest place of its first high piece
        h=P[hi[0]];W=h['W'][cKDTree(h['V']).query(V)[1]]
    L.append(dict(name=name,V=np.asarray(V,float),F=Fs,uv=np.asarray(uv,float)*dens,W=W,hi=hi,part=part,ext=ext,ray=ray,bind=bind))

hvs=['girth1','noseband','crown','cheek0','cheek1','crupper']+[a+b for a in('breech_','hip_') for b in 'lr']
v0,f0=P['body']['V'],P['body']['F'];D=np.load('mule_body.npz');t=(v0-D['po'])@D['hd'];z=v0[:,2]
v,f,_=deci(v0,f0,16000);t=(v-D['po'])@D['hd'];kp=np.where((v[:,1]<-.84)&(t>-.02),1.,np.where(v[:,2]<.62,.65,.30));v2,f2,_=deci(v,f,4300,None,kp);v2=smooth(v2,f2,0);put('body',v2,f2,smart(v2,f2,66),1.,['body']+hvs,None,5,.0095,.022);print('body',len(f2))
for i in range(4):
    nn=40;G_,f,uu=grid(P['hoof%d'%i],nn,4,[0,1,3,5,8]);put('hoof%d'%i,G_,f,uu,1.1,['hoof%d'%i],None,0,.005,.012)
for s in 'lr':
    p=P['eye_'+s];sg=1 if s=='l' else -1;c=p['V'].mean(0);f=[q for q in p['F'] if ((p['V'][q].mean(0)-c)[0]*sg)>.006];v,f=compact(p['V'],f);v2,f2,_=deci(v,f,30);put('eye'+s,v2,f2,smart(v2,f2,89),1.6,['eye_'+s],None,0,.003,.006)
    p=P['ear_'+s];nu,nv=25,40;v=p['V'];rows=[0,5,11,18,26,33,39];cols=[0,4,8,12,16,20,24];k=len(cols);F3=[];uv=[];VV=np.concatenate([v[[r*nu+c for r in rows for c in cols]],v[[nu*nv+r*nu+c for r in rows for c in cols]]]);n_=normals(v,p['F'])
    for layer in(0,1):
        o=layer*k*len(rows)
        for a in range(len(rows)-1):
            for i in range(k-1):
                q=[o+a*k+i,o+a*k+i+1,o+(a+1)*k+i+1,o+(a+1)*k+i];u=[(layer*.16+cols[w]*.0055,rows[r]*.007) for w,r in((i,a),(i+1,a),(i+1,a+1),(i,a+1))];nq=np.cross(VV[q[1]]-VV[q[0]],VV[q[3]]-VV[q[0]]);vi=(layer*nu*nv)+rows[a]*nu+cols[i]+1
                if nq@n_[vi]<0:q=q[::-1];u=u[::-1]
                F3.append(q);uv+=u
    put('ear'+s,VV,F3,uv,1.15,['ear_'+s,'earhair_'+s],None,5,.0035,.007)
p=P['mane'];y0=P['fin'] if 'fin' in P else None
fin=np.load('mule_fin.npy');nf=fin.shape[1];ii=np.linspace(0,nf-1,24).astype(int);r_=rngs(2);lv=[0,2,4,6];VV=[];F3=[];uv=[]
for sg in(0,1):
    for a in range(4):
        q=fin[lv[a]+sg][ii].copy()
        if a==3: q=fin[4+sg][ii]+(fin[6][ii]-fin[4][ii])*r_.uniform(.2,1.6,len(ii))[:,None]
        VV.append(q)
VV=np.concatenate(VV);k=len(ii);LL=np.r_[0,np.cumsum(np.linalg.norm(np.diff(fin[2][ii],axis=0),axis=1))]
hts=[0,.03,.07,.09]
for sg in(0,1):
    for a in range(3):
        for i in range(k-1):
            o=sg*4*k;q=[o+a*k+i,o+a*k+i+1,o+(a+1)*k+i+1,o+(a+1)*k+i];u=[(LL[i],sg*.12+hts[a]),(LL[i+1],sg*.12+hts[a]),(LL[i+1],sg*.12+hts[a+1]),(LL[i],sg*.12+hts[a+1])]
            n=np.cross(VV[q[1]]-VV[q[0]],VV[q[3]]-VV[q[0]])
            if n[0]*(1 if sg==0 else -1)<0:q=q[::-1];u=u[::-1]
            F3.append(q);uv+=u
put('mane',VV,F3,uv,.95,['mane','manecore'],None,0,.012,.034)
T=np.load('mule_tail.npz');tc,tr=T['c'],T['r'];ii=np.array([0,5,10,17,25,33,41,49,55,59]);rr_=np.maximum(tr[ii]*.92,.003);TT=np.gradient(tc[ii],axis=0);TT/=np.linalg.norm(TT,axis=1,keepdims=True);e2=np.cross(TT,[1.,0,0]);e2/=np.linalg.norm(e2,axis=1,keepdims=True);v=np.concatenate([tc[ii[q]]+rr_[q]*(np.cos(np.arange(10)*.6283)[:,None]*np.array([1.,0,0])+np.sin(np.arange(10)*.6283)[:,None]*e2[q]) for q in range(len(ii))]);f=[[a*10+j,a*10+(j+1)%10,(a+1)*10+(j+1)%10,(a+1)*10+j] for a in range(len(ii)-1) for j in range(10)];uv=[];LL=np.r_[0,np.cumsum(np.linalg.norm(np.diff(tc[ii],axis=0),axis=1))]
for a in range(len(ii)-1):
    for j in range(10): uv+=[(j*.018,LL[a]),((j+1)*.018,LL[a]),((j+1)*.018,LL[a+1]),(j*.018,LL[a+1])]
f0_=f;f=flipto(v,f,v-np.repeat(tc[ii],10,0));uv=uv if f is f0_ else np.array(uv).reshape(-1,4,2)[:,::-1].reshape(-1,2);put('tail',v,f,uv,.9,['tail','tailcore'],None,0,.016,.040)

for g in L: g['uv']=g['uv']*.72
LD={'A':10,'B':20,'C':30}
def corners(v8):
    q=[(v8[i]+v8[i+1])/2 for i in(0,2,4,6)];return np.array(q)
def beamlow(name,src,which,nseg,dens,hi,part=0,ext=.005,ray=.012):
    """light timbers: four edges, a few lengths"""
    p=P[src];o=0;VV=[];F3=[];uv=[];b=0
    for i,(nv,nf) in enumerate(p['parts']):
        v=p['V'][o:o+nv];at=p['at'][o:o+nv];o+=nv
        if which is not None and i not in which: continue
        m=nv//8;r=v.reshape(8,m,3)
        # push the edges out to the real corners of the timber
        ii=np.unique(np.linspace(0,m-1,nseg+1).round().astype(int));c=[]
        for t in ii:
            q=r[:,t];mid=q.mean(0);e=[];
            for a in(0,2,4,6): 
                h=(q[a]+q[a+1])/2;e.append(mid+(h-mid)*1.04)
            c.append(e)
        c=np.array(c);k=len(ii);LL=at.reshape(8,m,3)[0,ii,0];pr=np.r_[0,np.cumsum([np.linalg.norm(c[k//2][(j+1)%4]-c[k//2][j]) for j in range(4)])];off=len(VV)*0+b
        VV.append(c.reshape(-1,3));fs=[];us=[]
        for t in range(k-1):
            for j in range(4): fs.append([t*4+j,t*4+(j+1)%4,(t+1)*4+(j+1)%4,(t+1)*4+j]);us.append([(LL[t],pr[j]),(LL[t],pr[j+1]),(LL[t+1],pr[j+1]),(LL[t+1],pr[j])])
        w,h=pr[1]-pr[0],pr[2]-pr[1]
        fs.append([3,2,1,0]);us.append([(-.02-h,0),(-.02-h,w),(-.02,w),(-.02,0)][::1]);e=(k-1)*4;fs.append([e,e+1,e+2,e+3]);us.append([(LL[-1]+.02,0),(LL[-1]+.02,w),(LL[-1]+.02+h,w),(LL[-1]+.02+h,0)])
        x=c.reshape(-1,3);f2=flipto(x,fs,x-np.repeat(c.mean(1),4,0));fl=f2 is not fs
        for q,u in zip(f2,us): F3.append([z+b for z in q]);uv+=(u[::-1] if fl else u)
        b+=len(x)
    put(name,np.concatenate(VV),F3,np.array(uv),dens,hi,None,part,ext,ray);print(name,len(tri(F3)));return L[-1]
beamlow('shafts','shafts',None,8,.62,['shafts']);beamlow('frame','frame',None,1,.40,['frame']);beamlow('floor','floor',None,1,.45,['floor'])
beamlow('sidesl','sides',[0,1,2,3,4,5],4,.72,['sides','irons'],0,.012,.022);beamlow('sidese','sides',list(range(6,14)),1,.72,['sides','irons'],0,.012,.022)
beamlow('stakes','stakes',[0,1,2,3,5,6,7,8,10,11,12,13],1,.72,['stakes','irons'],0,.012,.022);beamlow('rails','stakes',[4,9],4,.8,['stakes'])
beamlow('box','box',None,1,.9,['box','boxiron'],0,.013,.024);beamlow('hames','hames',None,6,.8,['hames'])
c=np.load('cart_chain.npy');c=c[np.linspace(0,len(c)-1,7).astype(int)];v,f=tube(c,.011,4,False);f=flipto(v,f,v-np.repeat(c,4,0));put('chain',v,f,[((w%4)*.02 if not(w%4==0 and 3 in [e%4 for e in q]) else .08,(w//4)*.07) for q in f for w in q],.8,['chain'],None,0,.006,.022)
# --- one third of the left wheel; the rest are copies of it
RW=.5825;NS=12;x0=.665;sec=2*np.pi/3;VV=[];F3=[];uv=[];off=0
def addgrid(rows,uvr,nrm):
    global off
    k=len(rows[0]);v=np.concatenate(rows);fs=[];us=[]
    for a in range(len(rows)-1):
        for i in range(k-1): fs.append([a*k+i,a*k+i+1,(a+1)*k+i+1,(a+1)*k+i]);us.append([uvr[a][i],uvr[a][i+1],uvr[a+1][i+1],uvr[a+1][i]])
    for q,u in zip(fs,us):
        n=np.cross(v[q[1]]-v[q[0]],v[q[3]]-v[q[0]])
        if n@nrm(v[q].mean(0))<0:q=q[::-1];u=u[::-1]
        F3.append([z+off for z in q]);uv.extend(u)
    VV.append(v);off+=len(v)
th=np.linspace(0,sec,9);ring=lambda x,r:np.stack([np.full(len(th),x),np.cos(th)*r,np.sin(th)*r],1);rad_=lambda c:np.array([0,c[1],c[2]]);RWi=RW-.012-.031-.034
addgrid([ring(-.0135,RW),ring(.0495,RW)],[[(t*RW,0) for t in th],[(t*RW,.063) for t in th]],rad_)
addgrid([ring(.0495,RW),ring(.0495,RWi)],[[(t*RW,.08) for t in th],[(t*RW,.08+RW-RWi) for t in th]],lambda c:np.array([1.,0,0]))
addgrid([ring(-.0135,RW),ring(-.0135,RWi)],[[(t*RW,.18) for t in th],[(t*RW,.18+RW-RWi) for t in th]],lambda c:np.array([-1.,0,0]))
addgrid([ring(-.0135,RWi),ring(.0495,RWi)],[[(t*RW,.28) for t in th],[(t*RW,.343) for t in th]],lambda c:-rad_(c))
th=np.linspace(0,sec,5);hb=[(-.125,.02),(-.123,.054),(-.045,.0815),(.045,.0835),(.115,.060),(.136,.027),(.138,.001)];ls=np.r_[0,np.cumsum(np.hypot(*np.diff(np.array(hb),axis=0).T))]
for a in range(len(hb)-1): addgrid([ring(*hb[a]),ring(*hb[a+1])],[[(1.35+t*.08,ls[a]) for t in th],[(1.35+t*.08,ls[a+1]) for t in th]],lambda c,m=(np.array(hb[a])+np.array(hb[a+1]))/2,d=np.array(hb[a+1])-np.array(hb[a]):(lambda u:np.array([-d[1]*1.,0,0])*1.+rad_(c)/np.linalg.norm(rad_(c))*d[0])(0))
for i in range(4):
    a=2*np.pi*(i+.5)/NS;d=np.array([0,np.cos(a),np.sin(a)]);t=np.array([0,-np.sin(a),np.cos(a)]);X=np.array([1.,0,0]);P0=d*.070;P1=d*.30+X*.010;P2=d*(RWi+.01)+X*.018;rows=[]
    for q,k in((P0,1.1),(P1,.90),(P2,.86)): rows.append([q+X*.0195*k*sx+t*.0265*k*sy for sx,sy in((-1,-1),(1,-1),(1,1),(-1,1),(-1,-1))])
    addgrid([np.array(r) for r in rows],[[(1.62+i*.2+[0,.039,.092,.131,.184][j],[0,.22,.45][a_]) for j in range(5)] for a_ in range(3)],lambda c,d=d,m=P0*0+X*.010:(c-m)-d*((c-m)@d))
put('wheel',np.concatenate(VV)+[x0,1.85,RW],F3,np.array(uv),.95,['wl_wood','wl_tyre','wl_band'],None,3,.008,.018);L[-1]['wheel']=True;print('wheel third',len(tri(F3)))
# --- harness
p=P['collar'];n=len(p['V'])//14;cc=np.arange(0,n,n//16)[:16];rr=[0,2,5,7,9,12];v=np.concatenate([p['V'][r*n:(r+1)*n][cc] for r in rr]);k=len(cc);f=[];uv=[]
for a in range(6):
    for i in range(k): f.append([a*k+i,a*k+(i+1)%k,((a+1)%6)*k+(i+1)%k,((a+1)%6)*k+i]);uv.append([(i*.095,a*.045),((i+1)*.095,a*.045),((i+1)*.095,(a+1)*.045),(i*.095,(a+1)*.045)])
c=v.reshape(6,k,3).mean(0);f2=flipto(v,f,v-np.tile(c,(6,1)));uv=[u[::-1] if f2 is not f else u for u in uv];put('collar',v,f2,np.array(uv).reshape(-1,2),.8,['collar'],None,0,.014,.03)
def sheet(nm,src,nu,cols,rows,dens,hi,part=0,ext=.006,ray=.014,su=1.,sv=1.):
    p=P[src];v=np.array([p['V'][r*nu+c] for r in rows for c in cols]);k=len(cols);nn=normals(p['V'],p['F']);f=[];uv=[]
    for a in range(len(rows)-1):
        for i in range(k-1):
            q=[a*k+i,a*k+i+1,(a+1)*k+i+1,(a+1)*k+i];u=[(cols[x]*su,rows[y]*sv) for x,y in((i,a),(i+1,a),(i+1,a+1),(i,a+1))]
            if np.cross(v[q[1]]-v[q[0]],v[q[3]]-v[q[0]])@nn[rows[a]*nu+cols[i]]<0:q=q[::-1];u=u[::-1]
            f.append(q);uv+=u
    put(nm,v,f,np.array(uv),dens,hi,None,part,ext,ray);print(nm,len(tri(f)))
sheet('pad','pad',33,[0,3,7,12,16,20,25,29,32],[0,3,10,16,19],.8,['pad'],0,.010,.022,.024,.0132)
def striplow(nm,src,cnt,dens):
    p=P[src];n=len(p['V'])//6;cc=np.linspace(0,n-1,cnt).round().astype(int);A=p['at'][:n,0];v=np.concatenate([p['V'][r*n:(r+1)*n][cc] for r in(0,2,3,5)]);nn=normals(p['V'],p['F']);w=np.linalg.norm(p['V'][2*n]-p['V'][3*n]);h=[0,.006,.006+w,.012+w];f=[];uv=[];k=cnt
    for a in range(3):
        for i in range(k-1):
            q=[a*k+i,a*k+i+1,(a+1)*k+i+1,(a+1)*k+i];u=[(A[cc[i]],h[a]),(A[cc[i+1]],h[a]),(A[cc[i+1]],h[a+1]),(A[cc[i]],h[a+1])]
            if np.cross(v[q[1]]-v[q[0]],v[q[3]]-v[q[0]])@nn[[0,2,5][a]*n+cc[i]]<0:q=q[::-1];u=u[::-1]
            f.append(q);uv+=u
    put(nm,v,f,np.array(uv),dens,[src],None,0,.004,.010)
striplow('backband','backband',18,.75);striplow('trace_l','trace_l',7,.6);striplow('trace_r','trace_r',7,.6)
for s in 'lr':
    p=P['rein_'+s];ii=np.linspace(0,69,14).astype(int);cc=p['V'].reshape(70,7,3).mean(1)[ii];v,f=tube(cc,.0058,3,False);f=flipto(v,f,v-np.repeat(cc,3,0));put('rein_'+s,v,f,[((w%3)*.012 if not(w%3==0 and 2 in [e%3 for e in q]) else .036,(w//3)*.19) for q in f for w in q],.4,['rein_'+s],None,0,.004,.008)
# --- the cover and its hoops
sheet('cover','C_cover',97,[0,4,10,17,25,33,41,48,55,63,71,79,86,92,96],[0,4,12,20,28,36,44,52,60,68,76,84,92,100,108,116,120],.72,['C_cover'],31,.022,.05,.0185,.0163)
p=P['C_hoops'];VV=[];F3=[];uv=[];b=0
for q in range(5):
    v=p['V'][q*36*8:(q+1)*36*8].reshape(36,8,3).mean(1)[np.linspace(0,35,11).astype(int)];x,f=tube(v,.0135,3,False);f=flipto(x,f,x-np.repeat(v,3,0));VV.append(x);F3+=[[z+b for z in g] for g in f];b+=len(x);uv+=[((w%3)*.027+q*.1 if not(w%3==0 and 2 in [e%3 for e in g]) else .081+q*.1,(w//3)*.19) for g in f for w in g]
put('hoops',np.concatenate(VV),F3,np.array(uv),.4,['C_hoops'],None,30,.006,.012)
# --- the loads; the repeats are copies
def loadlow(nm,srcs,n,dens,copies):
    v,f=join([(P[q]['V'],P[q]['F']) for q in srcs]);bm=mk('w',v,f);b_=bmesh.new();b_.from_mesh(bm.data);bmesh.ops.remove_doubles(b_,verts=b_.verts[:],dist=.0004);b_.to_mesh(bm.data);b_.free();v,f=get(bm);bpy.data.objects.remove(bm)
    v2,f2,_=deci(v,f,n);ld=P[srcs[0]]['load'];put(nm,v2,f2,smart(v2,f2,66),dens,srcs,np.ones((len(v2),1)),LD[ld],.012,.030);L[-1]['copies']=[(P[srcs[0]]['tf'],P[c]['tf']) for c in copies];print(nm,len(f2))
loadlow('sack',['A0_0'],420,.75,['A1_0','A2_0']);loadlow('basket',['A3_0'],640,.75,['A4_0']);loadlow('barrel',['B0_0'],420,.7,['B1_0']);loadlow('crate',['B2_0','B2_1'],330,.65,['B3_0']);loadlow('open',['B4_0','B4_1'],420,.65,[])
print('triangles',sum(len(tri(g['F'])) for g in L))
# --- pack everything on one sheet
V=np.concatenate([g['V'] for g in L]);off=np.cumsum([0]+[len(g['V']) for g in L]);Fa=[[i+o for i in f] for g,o in zip(L,off) for f in g['F']]
o=mk('all',V,Fa);l=o.data.uv_layers.new(name='UV');
# keep each group's islands apart before packing
uvs=[];x0=0
for g in L: q=g['uv']-g['uv'].min(0);q[:,0]+=x0;x0=q[:,0].max()+1;uvs.append(q)
l.data.foreach_set('uv',np.concatenate(uvs).astype(np.float32).ravel());bpy.context.view_layer.objects.active=o;o.select_set(True)
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.select_all(action='SELECT');bpy.ops.uv.pack_islands(rotate=True,rotate_method='CARDINAL',scale=True,margin_method='FRACTION',margin=.0025,shape_method='CONCAVE');bpy.ops.object.mode_set(mode='OBJECT')
uv=np.empty(len(o.data.loops)*2,np.float32);o.data.uv_layers[0].data.foreach_get('uv',uv);uv=uv.reshape(-1,2);bpy.data.objects.remove(o)
print('uv range',uv.min(0),uv.max(0));k=0
for g in L: n=sum(len(f) for f in g['F']);g['uv']=uv[k:k+n];k+=n
a=0
for g in L:
    j=0
    for f in g['F']:
        for i in range(1,len(f)-1): p,q=g['uv'][j+i]-g['uv'][j],g['uv'][j+i+1]-g['uv'][j];a+=abs(p[0]*q[1]-p[1]*q[0])/2
        j+=len(f)
print('sheet used %.0f%%'%(a*100))
pickle.dump(dict(L=L,I=I),open('cart_low.pkl','wb'))
# --- shade in the creases, worked out once per corner of the detailed pieces
def ao(P):
    from collections import OrderedDict as OD
    def tree(ld): 
        hv,hf=join([(p['V'],p['F']) for n,p in P.items() if n not in HAIR and p.get('load') in(None,ld)]);return BVHTree.FromPolygons([tuple(v) for v in hv],hf)
    BV={k:tree(k) for k in('A','B','C')};r=rngs(1);D=r.normal(size=(40,3));D/=np.linalg.norm(D,axis=1,keepdims=True)
    for n,p in P.items():
        if n in HAIR: p['ao']=np.full(len(p['V']),.85);continue
        N=normals(p['V'],p['F']);V=p['V'];st=8 if len(V)>25000 else 1;a=np.ones(len(V))
        for i in range(0,len(V),st):
            nn=N[i];c=0;o=Vector(V[i]+nn*.0025)
            for d in D[(i//st)%4::2][:18]:
                d=d if d@nn>0 else -d
                h=BV[p.get('load') or 'A'].ray_cast(o,Vector(d*.6+nn*.4).normalized(),.13)
                if h[0] is not None: c+=(1-h[3]/.13)*1.
            a[i:i+st]=1-c/18
        p['ao']=smooth(a[:,None],p['F'],60 if len(V)>25000 else 3)[:,0]
from parts import rngs,join
ao(P)
obs=cbuild(P,im)
for n,o in obs.items(): setattr3(o,'ao',P[n]['ao'])
S.render.engine='CYCLES';S.cycles.samples=1;S.cycles.use_denoising=False
lows={}
imgs={c:bpy.data.images.new(c,RES,RES,float_buffer=False) for c in('albedo','normal','rough')};imgs['normal'].colorspace_settings.name='Non-Color';imgs['rough'].colorspace_settings.name='Non-Color'
imgs['normal'].generated_color=(.5,.5,1,1)
lm=bpy.data.materials.new('low');lm.use_nodes=True;tn=lm.node_tree.nodes.new('ShaderNodeTexImage');lm.node_tree.nodes.active=tn
for g in L:
    o=mk('low_'+g['name'],g['V'],g['F']);l=o.data.uv_layers.new(name='UV');l.data.foreach_set('uv',g['uv'].astype(np.float32).ravel());o.data.materials.append(lm);lows[g['name']]=o
B_=S.render.bake;B_.use_selected_to_active=True;B_.margin=10;B_.use_clear=False;B_.margin_type='EXTEND';B_.normal_space='TANGENT'
t0=time.time()
def run(ch):
    tn.image=imgs[ch]
    for M in MAT.values():
        t=M.t
        if ch=='normal': t.links.new(M.bs.outputs[0],M.out.inputs[0]);continue
        em=t.nodes.get('EM') or t.nodes.new('ShaderNodeEmission');em.name='EM';[t.links.remove(l_) for l_ in list(em.inputs[0].links)]
        if ch=='albedo':
            f=M.ss(M.attr('ao','Fac'),.15,.95,.42,1.0);mx=M.mix(1.,M.col,(1,1,1),'MULTIPLY');n=mx.node;t.links.new(f,n.inputs[7]);t.links.new(mx,em.inputs[0])
        else: M.link(M.rough if not isinstance(M.rough,float) else (M.rough,)*3,em.inputs[0])
        t.links.new(em.outputs[0],M.out.inputs[0])
    for g in L:
        bpy.ops.object.select_all(action='DESELECT')
        hi=[n for n in g['hi'] if not(ch=='normal' and n in HAIR)]
        for n,q in obs.items(): q.hide_render=n not in hi;q.select_set(n in hi)
        for n,q in lows.items(): q.hide_render=n!=g['name']
        lo=lows[g['name']];lo.select_set(True);bpy.context.view_layer.objects.active=lo;B_.cage_extrusion=g['ext'];B_.max_ray_distance=g['ray'];S.cycles.samples=4 if ch!='rough' else 1
        bpy.ops.object.bake(type='NORMAL' if ch=='normal' else 'EMIT')
    im=imgs[ch];im.filepath_raw=f'/home/claude/w/{kind}_{ch}.png';im.file_format='PNG';im.save();print(ch,'%.0fs'%(time.time()-t0))
for ch in('albedo','normal','rough'): run(ch)
