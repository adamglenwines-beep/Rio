import types
src=open('cards.py').read().split("W=('vineA'")[0];C=types.ModuleType('C');exec(src,C.__dict__)
from kit2 import *
import json
rng=random.Random(5);C.scene()
s=Mt('gl','lc');u,v,w=s.sep(s.co);isl=s.nd('ShaderNodeObjectInfo').outputs['Random'];c=s.mix(isl,(.05,.12,.018),(.15,.25,.05));c=s.mix(s.mp(s.f('ABSOLUTE',s.sub(u,.62)),.13,.05,0,.55),c,(.035,.075,.012));lm=s.done(c,None,rough=.6)
s=Mt('fl');i=s.nd('ShaderNodeObjectInfo').outputs['Random'];fm=s.done(s.mix(i,(.62,.018,.012),(.85,.09,.05)),None,rough=.6);st=C.brown()
def disc(p,sz,m,yaw,tilt,wav,n=22):
    vs=[(0,0,0)];lc=[(0,0,0)]
    for r in(.6,1.):
        for k in range(n):
            a=2*math.pi*k/n;q=r*(1+wav*math.cos(a*5)*(r==1));vs.append((q*math.cos(a),q*math.sin(a),-.18*q*q+.07*math.cos(a*5)*r));lc.append((r,0,0))
    fs=[(0,1+k,1+(k+1)%n) for k in range(n)]+[(1+k,1+n+k,1+n+(k+1)%n,1+(k+1)%n) for k in range(n)];o=mk('d',vs,fs);setattr_(o,'lc',np.array([lc[k] for f in fs for k in f],np.float32));setm(o,m);move(o,(0,0,0),(tilt[0],tilt[1],yaw),(sz,)*3);move(o,p);return o
for k in range(70):x=rng.uniform(-.38,.38);y=rng.uniform(-.40,.12)*(1-.5*abs(x));disc((x,y,k*.003),rng.uniform(.065,.10),lm,rng.uniform(0,360),(rng.uniform(-35,35),rng.uniform(-35,35)),.10)
for k in range(17):
    x=rng.uniform(-.38,.38);y=rng.uniform(-.22,.34)*(1-.35*abs(x));
    for j in range(16):a=rng.uniform(0,6.28);r=.062*math.sqrt(rng.random());disc((x+r*math.cos(a),y+r*math.sin(a),.26+k*.004+j*.002-r*.4),rng.uniform(.020,.030),fm,rng.uniform(0,360),(rng.uniform(-30,30),rng.uniform(-30,30)),.22,12)
C.shot('geran',128,128,1.,1.)
A=cv2.imread('tex/VineCards.png',-1);im=cv2.imread('tex/card_geran.png',-1);a=(im[...,3:]>127);b=im[...,:3].astype(np.float32);w=a.astype(np.float32);bl=cv2.GaussianBlur(b*w,(0,0),6)/np.maximum(cv2.GaussianBlur(w,(0,0),6)[...,None],1e-3);im[...,:3]=np.where(a,b,bl).clip(0,255)
A[768:896,896:1024]=im;cv2.imwrite('tex/VineCards.png',A);R=json.load(open('tex/cards.json'));R['geran']=(896/1024,1-896/1024,1,1-768/1024);json.dump(R,open('tex/cards.json','w'))
