import sys; sys.path.insert(0,'/home/claude/light')
import skymap, base
from base import *
import json,re,time
from scipy import ndimage as nd
R=lambda n:np.fromfile('/home/claude/light/s_'+n+'.f32',np.float32).reshape(H,W,3).astype(np.float32)
t=R('topdep'); HF=(200-(t[...,0]*256+t[...,1])).astype(np.float32); HF=np.where(HF<-3,-0.2,HF)
tw=np.clip(R('topwhite'),0,.8); tw=cv2.medianBlur((tw*255).astype(np.uint8),5).astype(np.float32)/255
skymap.HF=HF; skymap.tw=tw
from skymap import CX,CZ,HX,HZ,shadowheight,gather,campos
fv=lambda s:tuple(float(x) for x in s.strip('()').split(','))
NUM={m.group(1):json.loads(m.group(2)) for m in re.finditer(r'^SNUM(\w) (\{.*\})$',open('/home/claude/mock/log.txt',errors='replace').read(),re.M)}
STEP=1.0; YS=1.5; x0,x1,z0,z1,y0,y1=10,118,-116,-10,0.6,33
gx=np.arange(x0,x1,STEP,np.float32); gz=np.arange(z0,z1,STEP,np.float32); gy=np.arange(y0,y1,YS,np.float32)
DIR=np.array([[1,0,0],[-1,0,0],[0,1,0],[0,-1,0],[0,0,1],[0,0,-1]],np.float32)
def build(sd,SS,naz=24):
    Y,Zz,Xx=np.meshgrid(gy,gz,gx,indexing='ij'); pts=np.stack([Xx,Y,Zz],-1).reshape(-1,3).astype(np.float32)
    ii=((pts[:,2]-CZ+HZ)/(2*HZ)*H).astype(int).clip(0,H-1); jj=((pts[:,0]-CX+HX)/(2*HX)*W).astype(int).clip(0,W-1)
    inside=HF[ii,jj]>pts[:,1]+.2
    n=np.broadcast_to(DIR[None],(len(pts),6,3)).copy(); P=(pts[:,None,:]-n*np.array([.45,.15,.45],np.float32)-np.array([0,.05,0],np.float32)).astype(np.float32)
    ok=np.broadcast_to(~inside[:,None],(len(pts),6)).copy(); SHD=shadowheight(HF,*[float(v) for v in sd],CX,CZ,HX,HZ); wall=np.array([.42,.33,.25],np.float32)
    t=time.time(); a=gather(P,n,ok,HF,SHD,tw,wall,SS.astype(np.float32),sd,np.zeros(3,np.float32),CX,CZ,HX,HZ,naz,60.0)
    b=gather(P,n,ok,HF,SHD,tw,wall,np.zeros(3,np.float32),sd,np.ones(3,np.float32),CX,CZ,HX,HZ,naz,60.0)
    print('points',len(pts),'in houses or hill',inside.mean().round(2),round(time.time()-t),'s')
    sh=(len(gy),len(gz),len(gx),6); E=np.concatenate([a[...,:3],b[...,:3],a[...,3:4]],-1).reshape(*sh,7)
    idx=nd.distance_transform_edt(inside.reshape(sh[:3]),sampling=(YS,STEP,STEP),return_distances=False,return_indices=True)
    return E[idx[0],idx[1],idx[2]]
def normals(P,z,O):
    Ps=np.stack([cv2.bilateralFilter(P[...,k],7,.35,2.2) for k in range(3)],-1); n=skymap.normals(Ps,z,O)
    n=np.stack([cv2.GaussianBlur(n[...,k],(5,5),1.0) for k in range(3)],-1); return n/(np.linalg.norm(n,axis=-1,keepdims=True)+1e-9)
def sample(E,P,n):
    c=np.stack([(P[...,1]+n[...,1]*.5-y0)/YS,(P[...,2]+n[...,2]*.6-z0)/STEP,(P[...,0]+n[...,0]*.6-x0)/STEP],0); w=n**2; out=np.zeros(P.shape[:2]+(7,),np.float32)
    for ax,(p,m) in enumerate([(0,1),(2,3),(4,5)]):
        for d,s in [(p,1),(m,-1)]:
            ww=np.where(n[...,ax]*s>0,w[...,ax],0)
            for k in range(7): out[...,k]+=ww*nd.map_coordinates(E[...,d,k],c,order=1,mode='nearest')
    return out
def parts(tag,E):
    q=NUM[tag]; O=fv(q['O']); d=R('dep'+tag); z=(d[...,0]*256+d[...,1]).astype(np.float32); ok=z<230
    P=campos(z,O,fv(q['X']),fv(q['Y']),fv(q['Z'])); n=normals(P,z,O); e=sample(E,P,n)
    no=R('none'+tag); return dict(q=q,ok=ok,z=z,n=n,P=P,e=e,no=no,sun=R('sun'+tag)-no,wh=np.clip(R('white'+tag)-no,0,None),all=R('all'+tag),allnc=R('allnc'+tag))
def compose(p,sky,col,kb,sunk=1.0,con=None,sat=None):
    c=np.array(col,np.float32)*sky; e=p['e']; EE=e[...,6:7]*c+e[...,3:6]*c+e[...,:3]*kb
    lin=np.where(p['ok'][...,None],p['no']+p['sun']*sunk+p['wh']*EE,p['all']); return finish(lin,con=con or p['q']['con'],sat=sat or p['q']['sat'])
def before(p): return finish(p['all'],con=p['q']['con'],sat=p['q']['sat'])
