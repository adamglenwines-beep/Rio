"""Every pose of the movement, 24 a second, to poses.pkl: bones, the hands' holds, the ankles, and the bare figure's points. After the last (sitting) come the
ones of putting the oars out (oars.py), and where the oars are in each of those."""
from cast import *
import oars
m=Mover();b=Bare(m.f.B);Q=[];O=[];X=[];H=[];worst={};OA=[[np.concatenate(oars.oar(OARS,s)[:3]) for s in(1,-1)]]
for i in range(NF+NO):
    t=i/FPS;w=OARS-(i-NF+1)/FPS;(q,off),o=m.pose(t) if i<NF else oars.pose(m.f,max(w,0.));Q.append([q[k] for k in BN]);O.append(off);X.append(b(q,off));P=m.f.pos();H.append({h:(o[h][0],o[h][1],o[h][2],P['hand_'+h].copy(),P['lowerarm_'+h].copy()) for h in 'lr'}|{'f'+h:o['foot_'+h] for h in 'lr'}|dict(C=m.f.C.copy(),O=m.f.O.copy()))
    if i>=NF: OA.append([np.concatenate(oars.oar(max(w,0.),s)[:3]) for s in(1,-1)])
    for k,v in o['miss'].items():
        if v>.004: worst.setdefault(k,[]).append((round(t,2),round(v,3)))
for k,v in worst.items(): print('out of reach',k,'most',max(x[1] for x in v),[x for x in v if x[1]>.02][:24])
pickle.dump(dict(Q=np.array(Q),O=np.array(O),X=np.array(X,np.float32),H=H,T=b.T,C=b.C,oars=np.array(OA)),open(shop.S+'poses.pkl','wb'));print(NF,'poses, haul',HAUL0,'lift',LIFT,'C0',C0,'end',END,'and',NO,'with the oars')
