"""Quick films of the movement, without a game: a few thousand triangles painted flat. See Cam and film()."""
import shop,numpy as np,ctypes,subprocess,cv2,pickle
S=shop.S;_r=ctypes.CDLL(S+'rast.so');fp=np.ctypeslib.ndpointer(np.float32,flags='C');ip=np.ctypeslib.ndpointer(np.int32,flags='C');up=np.ctypeslib.ndpointer(np.uint8,flags='C');ci=ctypes.c_int
_r.tris.argtypes=[ci,ci,fp,up,ci,ip,fp,fp];_r.lines.argtypes=[ci,ci,fp,up,ci,ip,fp,fp,ctypes.c_float]
class Cam:
    def __init__(s,eye,at,fov=40,W=480,H=400):
        s.W,s.H=W,H;e=np.array(eye,float);f=np.array(at,float)-e;f/=np.linalg.norm(f);r=np.cross(f,[0,0,1.]);r/=np.linalg.norm(r);s.M=np.stack([r,np.cross(f,r),f]);s.e=e;s.k=.5*H/np.tan(np.radians(fov/2))
    def __call__(s,V):
        p=(np.asarray(V)-s.e)@s.M.T;z=np.maximum(p[:,2],1e-3);o=np.stack([p[:,0]/z*s.k+s.W/2,p[:,1]/z*s.k+s.H/2,p[:,2]],1);return np.ascontiguousarray(o,np.float32)
CAMS=dict(st=((2.6,1.6,1.9),(.35,.1,.35),30,480,400),fl=((2.6,9.5,1.9),(2.6,.3,.95),36,620,330),lean=((2.6,5.2,1.5),(.35,.45,.75),24,380,420),oa=((-4.2,6.5,3.6),(.1,-.3,.4),42,620,420),ob=((5.5,3.4,2.6),(.6,-.2,.4),44,620,420),sea=((3.5,9.5,4.2),(2.4,.4,.5),36,560,420),nw=((-4.5,-2.5,3.2),(1.6,.4,.6),44,520,420),fs=((3.6,3.4,2.4),(.35,.5,.6),32,400,420),fa=((4.2,3.4,2.2),(.15,.5,.72),23,380,420),fb=((-3.6,-2.6,2.0),(.1,.45,.72),25,380,420),fc=((.3,-5,1.9),(.15,.5,.72),21,380,420),thr=((3.4,3.4,2.1),(.75,.4,.6),44),thb=((-3.2,-2.2,2.),(.5,.4,.6),44),side=((2.2,3.6,2.0),(.1,.35,.55),42),back=((-3.6,-.9,1.9),(.2,.5,.5),42),front=((3.6,.1,1.7),(.1,.45,.5),42),wide=((6.5,9.5,5.5),(2.3,.5,.4),42),top=((.2,.6,6.),(.2,.5,0),34),near=((1.6,2.4,1.5),(.1,.45,.75),36))
def boat():
    g=pickle.load(open(S+'g/data/gozzo_low.pkl','rb'));V=[];T=[];C=[];o=0;col=dict(hull=(150,160,165),strake=(90,110,190),inside=(150,170,175),seats=(95,130,165),crate=(140,110,60),floor=(85,115,145),oar=(80,110,140),fish=(200,200,190),net=(60,80,120))
    for k,p in g.items():
        if k in('oar','net','fish'): continue
        v=np.array(p['V'],float);t=np.array(p['T'])
        if k=='crate': v=v*[-1,1,1];t=t[:,::-1]
        V.append(v);T.append(t+o);o+=len(v);C.append(np.tile(col.get(k,(90,120,150)),(len(t),1)))
    return np.concatenate(V),np.concatenate(T),np.concatenate(C).astype(float)
class Scene:
    """things with fixed triangles; each frame gives their points"""
    def __init__(s,cam,bg=(150,120,70)): s.c=Cam(*CAMS[cam]) if isinstance(cam,str) else cam;s.bg=bg
    def start(s): s.Z=np.full(s.c.W*s.c.H,1e9,np.float32);s.I=np.empty((s.c.H,s.c.W,3),np.uint8);s.I[:]=s.bg;s.I=np.ascontiguousarray(s.I)
    def tris(s,V,T,C,al=1.):
        V=np.asarray(V,float);T=np.asarray(T);n=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]);n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-12;m=V[T].mean(1);v=s.c.e-m;v/=np.linalg.norm(v,axis=1,keepdims=True);n*=np.sign((n*v).sum(1,keepdims=True));l=np.clip(n@np.array([.35,.25,.9]),0,1)*.75+.35
        C=np.broadcast_to(np.asarray(C,float),(len(T),3))*l[:,None];C=np.c_[np.clip(C,0,255),np.full(len(T),al)];_r.tris(s.c.W,s.c.H,s.Z,s.I.reshape(-1),len(T),np.ascontiguousarray(T,np.int32),s.c(V),np.ascontiguousarray(C,np.float32))
    def lines(s,V,L,C,r=1.): L=np.ascontiguousarray(L,np.int32).reshape(-1,2);_r.lines(s.c.W,s.c.H,s.Z,s.I.reshape(-1),len(L),L,s.c(V),np.ascontiguousarray(np.broadcast_to(np.asarray(C,float),(len(L),3)),np.float32),r)
    def text(s,t): cv2.putText(s.I,t,(6,18),0,.55,(255,255,255),1,cv2.LINE_AA)
def mp4(path,frames,fps):
    h,w=frames[0].shape[:2];w-=w%2;h-=h%2;p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','bgr24','-s',f'{w}x{h}','-r',str(fps),'-i','-','-pix_fmt','yuv420p','-crf','23',path],stdin=subprocess.PIPE)
    for f in frames: p.stdin.write(np.ascontiguousarray(f[:h,:w]).tobytes())
    p.stdin.close();p.wait()
def sheet(path,frames,cols,scale=1.,crop=None):
    if crop is not None: frames=[f[crop[1]:crop[3],crop[0]:crop[2]] for f in frames]
    fr=[cv2.resize(f,None,fx=scale,fy=scale,interpolation=cv2.INTER_AREA) for f in frames]
    while len(fr)%cols: fr.append(np.zeros_like(fr[0]))
    cv2.imwrite(path,np.vstack([np.hstack(fr[i:i+cols]) for i in range(0,len(fr),cols)]),[1,85])
