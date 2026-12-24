"""Quick check of the movement: which limb cannot reach its place, when and by how much; and the fastest and most sudden things he does"""
from cast import *
m=Mover();print(*m.took,sep="\n");M={};P=[];H=[]
for i in range(NF):
    t=i/FPS;_,o=m.pose(t);P.append(m.f.pos());H.append([o['l'][0],o['r'][0]])
    for k,v in o['miss'].items(): M.setdefault(k,np.zeros(NF))[i]=v
for k,v in sorted(M.items()):
    f=np.where(v>.002)[0]
    if len(f):
        for r in np.split(f,np.where(np.diff(f)>1)[0]+1): print(k,'%.2f-%.2f s: %.3f m at %.2f'%(r[0]/FPS,r[-1]/FPS,v[r].max(),r[np.argmax(v[r])]/FPS))
for b in('head','hand_l','hand_r','pelvis','calf_l','calf_r','lowerarm_l','lowerarm_r'):
    X=np.array([p[b] for p in P]);v=np.linalg.norm(np.diff(X,axis=0),axis=1)*FPS;a=np.linalg.norm(np.diff(X,2,axis=0),axis=1)*FPS**2;s=np.argsort(-a);top=[]
    for q in s:
        if all(abs(q-z)>12 for z in top): top.append(q)
        if len(top)==5: break
    print('%-11s fastest %.1f m/s at %.2f; most sudden (m/s2): '%(b,v.max(),v.argmax()/FPS)+', '.join('%.0f at %.2f'%(a[q],q/FPS) for q in top))
