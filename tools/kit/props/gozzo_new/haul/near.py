"""how near the two come to each other (hips), and what is out of reach, in the four movements"""
from moves import *
for n,f in(('home',home),('morn',morn)):
    for side in(1,-1):
        A,B=f('man',side),f('boy',side);lo=[];mi={}
        for t in np.arange(max(A.t0,B.t0),min(A.t1,B.t1),1/12):
            P=[]
            for a,w in((A,'m'),(B,'b')):
                _,o=a.pose(t);h=a.f.pos();P.append((h['thigh_l']+h['thigh_r'])/2*a.k)
                for k,v in o['miss'].items(): mi[w+k]=max(mi.get(w+k,(0,0)),(round(float(v),3),round(float(t),2)))
            lo.append((round(float(np.linalg.norm((P[0]-P[1])[:2])),2),round(float(t),2)))
        print(n,side,'nearest',sorted(lo)[:6],{k:v for k,v in mi.items() if v[0]>.03})
