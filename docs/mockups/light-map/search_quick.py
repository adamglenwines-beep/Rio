# let a program look for the light that comes nearest to Adam's target picture (colours only: the two pictures do not show the same houses)
import sys,pickle,time; sys.path.insert(0,'/home/claude/light')
from final import *
from scipy.optimize import differential_evolution, minimize
T=cv2.imread('/home/claude/rio-reference/look-target-v4/porto-vecchio-waterfront-TARGET.jpg')[...,::-1]
T=cv2.resize(T,(644,356),interpolation=cv2.INTER_AREA).astype(np.float32)/255
# the town without the bar, the boxes and the sea
m=np.zeros(T.shape[:2],bool); m[20:215,0:500]=True; m[20:78,0:135]=False; m[20:35,480:]=False
tt=T[m]
lab=lambda c:cv2.cvtColor(np.ascontiguousarray(c.reshape(1,-1,3).astype(np.float32)),cv2.COLOR_RGB2LAB)[0]
rng=np.random.default_rng(0); D=rng.normal(size=(20,3)); D[:3]=np.eye(3); D/=np.linalg.norm(D,axis=1,keepdims=True); qs=np.linspace(.01,.99,60)
TL=lab(tt); TQ=np.quantile(TL@D.T,qs,axis=0)
def dist(c): return float(np.abs(np.quantile(lab(c)@D.T,qs,axis=0)-TQ).mean())
p=pickle.load(open('pC.pkl','rb')); pn=pickle.load(open('pA.pkl','rb'))
s=lambda x:x[::9,::9]
mk=np.zeros((H,W),bool); mk[30:600,:]=True; mk&=p['ok']; mk[560:,:560]=False
sm={k:s(p[k]) for k in ['no','sun','wh','e']}; sm['mk']=s(mk)
def comp(q,sky,sr,sb,kb,sun,ur,ub,con,sat,bri):
    c=np.array([sr,1,sb],np.float32)*sky; e=q['e']; EE=e[...,6:7]*c+e[...,3:6]*c+e[...,:3]*kb
    return finish(q['no']+q['sun']*sun*np.array([ur,1,ub],np.float32)+q['wh']*EE,con=con,sat=sat,bri=bri)
B=[(.2,.95),(.9,1.25),(.75,1.15),(.8,1.6),(.7,1.7),(.95,1.15),(.8,1.15),(.95,1.14),(.85,1.45),(.9,1.25)]
names=['sky','sky red','sky blue','bounce','sun','sun red','sun blue','contrast','colour','brightness']
if __name__=='__main__':
    n=[0]
    def f(x): n[0]+=1; return dist(comp(sm,*x)[sm['mk']])
    now=finish(p['all'],con=p['q']['con'],sat=p['q']['sat']); print('distance to the target: now %.2f'%dist(s(now)[sm['mk']]))
    x0=[.36,1,1.03,1.15,1.05,1,1,1.04,1.16,1.0]; print('my hand setting %.2f'%f(x0))
    t=time.time(); r=differential_evolution(f,B,x0=x0,maxiter=30,popsize=6,seed=2,polish=False,tol=1e-7); r=minimize(f,r.x,method='Nelder-Mead',bounds=B,options=dict(maxiter=400))
    print('found %.2f after %d tries in %.0f s'%(r.fun,n[0],time.time()-t)); print(dict(zip(names,r.x.round(2)))); np.save('match.npy',r.x)
    save('FC_match.png',np.where(p['ok'][...,None],comp(p,*r.x),now)); 
    # shade against sun in the target, on the cream house: front and side
    def patch(x,y,w=10): a=cv2.imread('/home/claude/rio-reference/look-target-v4/porto-vecchio-waterfront-TARGET.jpg')[y-w:y+w,x-w:x+w,::-1].reshape(-1,3); return np.median(a,0)
    print('target cream front',patch(445,545),'side',patch(700,590),'side low',patch(660,740))
