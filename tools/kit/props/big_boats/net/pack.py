"""T3-net: TARNET/tarnet.npz -> TARNET/tarnet.bin for godot/tools/bake_tar_net.gd: 8 moments a second, every knot as three half numbers; and TARNET/tarnet.json, the clock."""
import numpy as np,json
import tarsim as S
d=np.load(S.O+'tarnet.npz');P,T=d['P'],d['T'];FPS=8;M=np.arange(0,S.LAST-.05,1/FPS);i=np.clip(np.searchsorted(T,M,side='right')-1,0,len(T)-2);u=((M-T[i])/(T[i+1]-T[i]))[:,None,None,None]
A=(P[i]*(1-u)+P[i+1]*u).reshape(len(M),-1,3);A.astype('<f2').tofile(S.O+'tarnet.bin')
Z=d['Z'];Z=(Z[i]*(1-u[:,:,:,0])+Z[i+1]*u[:,:,:,0]).reshape(-1,3).round(4).tolist()
json.dump(dict(bag=Z,nu=S.NU,nv=S.NV,moments=len(M),fps=FPS,length=S.LEN,clock=dict(pays=S.PAYS,rounds=S.ROUNDS,hauls=S.HAULS,round=S.NROUND,out=S.OUT,outs=S.OUTS,drift=S.DRIFT,back=S.IN,haul=S.HAUL,end=S.END,last=S.LAST,late=S.LATE[0]),men=S.HANDZ),open(S.O+'tarnet.json','w'));print(A.shape,A.nbytes*0+A.size*2/1e6,'MB')
