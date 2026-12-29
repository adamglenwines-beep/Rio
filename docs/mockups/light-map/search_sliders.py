# the same search, but with the game's own ten sliders and their real limits
from match2 import *
q=pickle.load(open('pC.pkl','rb'))['q']; sc=np.array(fv(q['sunc'])[:3]); ac=np.array(fv(q['ambc'])[:3])
tint=lambda two,v:1+(np.array(two[0] if v>=0 else two[1])-1)*abs(v)
WARM=[[1.12,.98,.7],[.93,1.01,1.18]]; BLUE=[[.8,1.0,1.45],[1.2,.98,.72]]
def comps(a,v,q=q,sc=sc,ac=ac):
    sun,warm,shade,blue,col,con,bri=v
    st=1.7**sun*srgb2lin(np.clip(sc*tint(WARM,warm),0,None))/srgb2lin(sc); at=2.4**(-shade)*srgb2lin(ac*tint(BLUE,blue))/srgb2lin(ac)
    return finish(a['no']+a['sun']*st.astype(np.float32)+a['old']*at.astype(np.float32),con=q['con']*1.12**con,sat=q['sat']*1.7**col,bri=1.3**bri)
if __name__=='__main__':
    p=prep('C'); a={k:s(p[k]) for k in ['no','sun','old']}; k_=s(mk&p['ok']); f=lambda v:dist(comps(a,np.clip(v,-1,1))[k_])
    r=differential_evolution(f,[(-1,1)]*7,x0=[0]*7,maxiter=35,popsize=8,seed=4,polish=False); r=minimize(f,r.x,method='Nelder-Mead',bounds=[(-1,1)]*7,options=dict(maxiter=500))
    print('now %.2f, sliders %.2f'%(f([0]*7),r.fun),dict(zip(['sun','warm','shade','blue','colour','contrast','bright'],(r.x*100).round().astype(int).tolist())))
    save('FC_real.png',comps(p,r.x)); np.save('v.npy',r.x)
    # gentler: how much is lost with the sun at +60
    r2=minimize(lambda v:f(np.r_[.6,v]),r.x[1:],method='Nelder-Mead',bounds=[(-1,1)]*6,options=dict(maxiter=500)); print('sun held at +60: %.2f'%r2.fun,(r2.x*100).round().astype(int).tolist())
