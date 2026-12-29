import sys,os,time,json; sys.path.insert(0,'/home/claude/light')
from match import *
D='/home/claude/light/loop/'; nm=['sun','warm','shade','blue','colour','contrast','bright']; cnt=[0]; best=[9,None]; T0=time.time(); LIM=float(sys.argv[1])
km=np.zeros((H,W),bool); km[30:600,:]=True; km[560:,:560]=False; km[0:130,0:60]=False; km=cv2.resize(km.astype(np.uint8),(320,180),interpolation=cv2.INTER_NEAREST)>0
class Out(Exception): pass
def play(v):
    if time.time()-T0>LIM: raise Out()
    n=cnt[0]; cnt[0]+=1; v=np.clip(v,-1,1)
    json.dump({k:float(x*100) for k,x in zip(nm,v)},open(D+'q%d.json'%n,'w')); open(D+'q%d.json.ok'%n,'w').close()
    while not os.path.exists(D+'a%d.ok'%n): time.sleep(.02)
    c=cv2.imread(D+'a%d.png'%n)[...,::-1].astype(np.float32)/255; d=dist(c[km]); 
    if d<best[0]: best[0]=d; best[1]=v.copy()
    return d
z=play(np.zeros(7)); a=play([.99,.41,.02,-.64,-.25,.25,-.72]); print('in the real game: now %.2f, the numbers from my shortcut %.2f'%(z,a),'time a try',round((time.time()-T0)/2,2))
try:
    col=-.25; g=lambda x:play(np.r_[x[:4],np.clip(col,-1,1),x[4:]])
    for x0 in ([.3,.2,0,-.5,.2,-.5],[0,.2,.3,-.4,.3,-.6]):
        sim=np.array([x0]+[np.array(x0)+np.eye(6)[i]*(.35 if x0[i]<=0 else -.35) for i in range(6)]); minimize(g,x0,method='Nelder-Mead',bounds=[(-1,1)]*6,options=dict(initial_simplex=np.clip(sim,-1,1),maxfev=200,xatol=.02,fatol=.005))
        print('after',cnt[0],'tries: %.2f'%best[0],dict(zip(nm,(best[1]*100).round().astype(int).tolist())),round(time.time()-T0),'s',flush=True)
except Out: pass
print('best %.2f after %d tries in %.0f s'%(best[0],cnt[0],time.time()-T0),dict(zip(nm,(best[1]*100).round().astype(int).tolist()))); json.dump(dict(v=best[1].tolist(),d=best[0],now=z,n=cnt[0]),open('/home/claude/light/found.json','w'))
