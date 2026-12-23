"""The mule and cart together, moment by moment: he walks, the wheels turn a third of the way round in a stride."""
import pickle,numpy as np;from gar import *
D0=pickle.load(open('cart_low.pkl','rb'));L0=D0['L'];AX=1.85;RW=.5825;OUT=[]
def turn(a): c,s=np.cos(a),np.sin(a);return np.array([[1,0,0],[0,c,-s],[0,s,c]])
for g in L0:
    if g['name'] in ('barrel','basket','crate','open','sack'): continue   # v1.339: the loads are props of their own now (scripts/cart_loads.gd)
    if g.get('wheel'):
        c=np.array([0,AX,RW])
        for side in(1,-1):
            for k in range(3):
                h=dict(g);v=(g['V']-c)@turn(k*2*np.pi/3).T+c
                if side<0:
                    v=v*[-1,1,1];uv=[];j=0;F_=[]
                    for f in g['F']: F_.append(f[::-1]);uv.append(g['uv'][j:j+len(f)][::-1]);j+=len(f)
                    h['F']=F_;h['uv']=np.concatenate(uv)
                h['V']=v;OUT.append(h)
        continue
    OUT.append(g)
    for (R0,s0,t0),(R1,s1,t1) in g.get('copies',[]): h=dict(g);h['V']=((g['V']-t0)@R0/s0)*s1@R1.T+t1;OUT.append(h)
pickle.dump(dict(L=OUT,I={}),open('cart_x.pkl','wb'))
src_=open('mule_frames.py').read();exec(src_[src_.index('import pickle'):src_.index("if __name__")].replace('mule_low.pkl','cart_x.pkl'))
MB=['body','hoof','eye','ear','mane','tail'];mulep=np.array([any(n.startswith(q) for q in MB) for n in nm]);wh=nm=='wheel'
W=np.c_[W,np.zeros((len(V),2))];iC,iW=len(BN),len(BN)+1;one=lambda i:np.eye(W.shape[1])[i]
W[~mulep]=one(iC);W[wh]=one(iW);bo=BI['body']
W[nm=='collar']=.7*one(bo)+.3*one(BI['neck1']);W[nm=='hames']=.7*one(bo)+.3*one(BI['neck1']);W[nm=='pad']=one(bo)
st=lambda x,a,b:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
m=nm=='backband';u=st(-V[m][:,2],-1.05,-.90)[:,None];W[m]=(1-u)*one(bo)+u*one(iC)
for q in('trace_l','trace_r'): m=nm==q;u=st(V[m][:,1],-.40,.9)[:,None];W[m]=(1-u)*one(bo)+u*one(iC)
for q in('rein_l','rein_r'): m=nm==q;y=V[m][:,1];a=st(y,-.95,-.45)[:,None];b=st(y,-.05,.95)[:,None];W[m]=(1-a)*one(BI['head'])+a*(1-b)*one(bo)+b*one(iC)
m=nm=='cover';lowk=np.clip((1.36-V[m][:,2])/.16,0,1);V[m]=V[m]+np.stack([np.sign(V[m][:,0])*lowk*.034,0*lowk,0*lowk],1)
c=np.array([0,AX,RW])
def full(t,still=False):
    R,T_,Pj=moment(t%1. if not still else 0,still);w=2*np.pi*t;bob=0 if still else -.012+.007*np.cos(2*w+.6);Rc=turn(-bob/AX)@axr([0,1,0],0 if still else rad(.45)*np.sin(w-.3));Rw=turn(2*np.pi/3*t if not still else 0)
    # the shafts' tips follow his back: turning about the axle
    R=np.concatenate([R,[Rc,Rw]]);T_=np.concatenate([T_,[c-Rc@c,c-Rw@c]]);return R,T_
X=[skin(*full(f/NF),V,W) for f in range(NF+1)]+[skin(*full(0,True),V,W)]
print('lowest',[round(float(x[mulep][:,2].min()),3) for x in X])
Ns=[anorm(x,T) for x in X]
def fardeci(n):
    o=mk('d',V,T);l=o.data.uv_layers.new(name='UV');l.data.foreach_set('uv',TU.astype(np.float32).ravel());[o.data.materials.append(bpy.data.materials.new(str(i))) for i in range(40)];o.data.polygons.foreach_set('material_index',TP)
    g=o.vertex_groups.new(name='k');kw=np.full(len(V),.35);kw[np.isin(nm,['earl','earr','cover'])]=.8;kw[np.isin(nm,['shafts','sidesl','sidese','rails','stakes','backband'])]=.7;kw[wh]=.75;kw[np.isin(nm,['eyel','eyer','chain','frame','hoops','hames','rein_l','rein_r'])|np.char.startswith(nm,'hoof')]=.12;kw[(nm=='body')&(V[:,2]<.62)]=.55
    [g.add([i],float(k),'REPLACE') for i,k in enumerate(kw)];m=o.modifiers.new('d','DECIMATE');m.ratio=n/len(T);m.use_collapse_triangulate=True;m.vertex_group='k';m.invert_vertex_group=True;m.vertex_group_factor=1
    me=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data;v,f=get(o,True);uv=np.empty(len(me.loops)*2,np.float32);me.uv_layers[0].data.foreach_get('uv',uv);uv=uv.reshape(-1,2);mi=np.empty(len(me.polygons),np.int32);me.polygons.foreach_get('material_index',mi)
    f=np.array(f);
    # each corner keeps to a place of its own part (the loads share the same space)
    idx=np.zeros(f.shape,int);vp=np.zeros(len(V),int)
    vp[T.ravel()]=np.repeat(TP,3)
    for q in np.unique(mi): s=np.where(vp==q)[0];k_=mi==q;idx[k_]=s[cKDTree(V[s]).query(v[f[k_]])[1]]
    k=[len(set(q))==3 for q in idx];return idx[k],uv.reshape(-1,3,2)[k],mi[k]
FF,FU,FP=fardeci(2400);print('near',len(T),'far',len(FF),{int(q):int((TP==q).sum()) for q in np.unique(TP)},{int(q):int((FP==q).sum()) for q in np.unique(FP)})
np.savez('cart_frames.npz',X=np.array(X),N=np.array(Ns),T=T,TU=TU,TP=TP,FT=FF,FU=FU,FP=FP,FN=np.array([anorm(x,FF) for x in X]),stride=STRIDE,closed=1,shift=.9)
