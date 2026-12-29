# teach the quick model from the pictures the real game just gave, then search with it
from slid import *
import glob
km=np.zeros((H,W),bool); km[30:600,:]=True; km[560:,:560]=False; km[0:130,0:60]=False; km=cv2.resize(km.astype(np.uint8),(320,180),interpolation=cv2.INTER_NEAREST)>0
p=prep('C'); sz=lambda x:cv2.resize(x.astype(np.float32),(320,180),interpolation=cv2.INTER_AREA); L3={x:sz(p[x]) for x in ['no','sun','old']}; ok=sz(p['ok'].astype(np.float32))>.9; K=km&ok
A={x:L3[x][K] [:,None,:] for x in L3}
nm=['sun','warm','shade','blue','colour','contrast','bright']
def mod(v,c,A=A):
    sun,warm,shade,blue,col,con,bri=np.clip(v,-1,1)
    st=1.7**sun*srgb2lin(np.clip(sc*tint(WARM,warm),0,None))/srgb2lin(sc); at=2.4**(-shade)*srgb2lin(ac*tint(BLUE,blue))/srgb2lin(ac)
    lin=(A['no']+A['sun']*c[0]*st.astype(np.float32)+A['old']*c[1]*at.astype(np.float32))*1.3**bri; lin=lin+c[2]*lin.mean()
    return finish(lin,con=q['con']*1.12**con,sat=q['sat']*1.7**col)
runs=[]
for f_ in sorted(glob.glob('loop/a*.png'),key=lambda x:int(re.findall(r'a(\d+)',x)[0])):
    n=re.findall(r'a(\d+)',f_)[0]; o=json.load(open('loop/q%s.json'%n)); v=np.array([o[k]/100 for k in nm]); im=cv2.imread(f_)[...,::-1].astype(np.float32)/255; runs.append((v,lab(im[K]),dist(im[km])))
Q=np.linspace(.03,.97,30)
def err(c): return np.mean([np.abs(np.quantile(lab(mod(v,c)),Q,axis=0)-np.quantile(l,Q,axis=0)).mean() for v,l,_ in runs[::2]])
if __name__=='__main__':
    r=minimize(err,[2.0,2.0,.02],method='Nelder-Mead',options=dict(maxiter=120)); c=r.x; print('model: sun x%.2f shade x%.2f haze of light %.3f, off by %.2f (Lab)'%(*c,r.fun))
    print('check, model against the real game:',[(round(dist(mod(v,c)),2),round(d,2)) for v,_,d in runs])
    out={}
    for name,lo in [('colours -25',-.25),('colours 0',0.0),('free',None)]:
        g=(lambda x:dist(mod(np.r_[x[:4],lo,x[4:]],c))) if lo is not None else (lambda x:dist(mod(x,c)))
        k=6 if lo is not None else 7; r=differential_evolution(g,[(-1,1)]*k,maxiter=22,popsize=7,seed=1,polish=False); r=minimize(g,r.x,method='Nelder-Mead',bounds=[(-1,1)]*k,options=dict(maxiter=400))
        v=np.r_[r.x[:4],lo,r.x[4:]] if lo is not None else r.x; out[name]=v.tolist(); print(name,'%.2f'%r.fun,dict(zip(nm,(v*100).round().astype(int).tolist())))
    json.dump(dict(c=c.tolist(),out=out),open('cal2.json','w'))
