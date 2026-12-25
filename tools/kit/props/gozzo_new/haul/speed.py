"""the swiftest feet, hands and hips of every movement: metres in one frame of 1/24 s, and when"""
from moves import *
import sys
for n,f in (('home1',lambda k:home(k,1)),('morn1',lambda k:morn(k,1)),('morn-1',lambda k:morn(k,-1))):
    for k in('man','boy'):
        A=f(k);J={}
        for i in range(int(A.t0*24),int(A.t1*24)):
            A.pose(i/24);p=A.f.pos();[J.setdefault(b,[]).append(p[b]*A.k) for b in('foot_l','foot_r','calf_l','calf_r','pelvis','hand_l','hand_r')]
        print(n,k,{b:[(round(float(d[i]),2),round(A.t0+i/24,2)) for i in np.argsort(-d)[:3]] for b,v in J.items() for d in [np.linalg.norm(np.diff(np.array(v),axis=0),axis=1)] if d.max()>.2},flush=True)
