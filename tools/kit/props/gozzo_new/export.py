import sys;sys.path.insert(0,'/home/claude/g');sys.path.insert(0,'/home/claude/w')
from view import *;import os
OUT='/home/claude/gd/new/';os.makedirs(OUT,exist_ok=True);bpy.ops.wm.read_factory_settings(use_empty=True)
D=pickle.load(open(G+'gozzo_low.pkl','rb'));C=pickle.load(open(G+'crew.pkl','rb'))
def corners(V,T,uv,sharp):
    m=bpy.data.meshes.new('x');m.from_pydata([tuple(map(float,v)) for v in V],[],np.asarray(T).tolist());m.polygons.foreach_set('use_smooth',[True]*len(m.polygons));m.update()
    if sharp:m.set_sharp_from_angle(angle=sharp)
    n=np.empty(len(m.loops)*3,np.float32);m.corner_normals.foreach_get('vector',n);return np.asarray(V)[np.asarray(T)].reshape(-1,3),n.reshape(-1,3),np.asarray(uv).reshape(-1,2)
def write(name,L):
    P=[];N_=[];U=[];F=[]
    for V,T,uv,fl,sh in L: p,n,u=corners(V,T,uv,sh);P.append(p);N_.append(n);U.append(u);F.append(np.full(len(p),fl,float))
    P,N_,U,F=map(np.concatenate,(P,N_,U,F));g=lambda a:np.stack([a[:,0],a[:,2],-a[:,1]],1);q=np.arange(len(P)).reshape(-1,3)[:,::-1].ravel()    # Godot's front is clockwise
    P,N_,U,F=g(P)[q],g(N_)[q],np.c_[U[:,0],1-U[:,1]][q],F[q]
    with open(OUT+name+'.bin','wb') as f: np.array([len(P)],np.int32).tofile(f);[a.astype(np.float32).tofile(f) for a in(P,N_,U,F)]
    print(name,len(P)//3)
write('boat',[(p['V'],p['T'],p['uv'],p['trim'],.7) for n,p in D.items() if n!='oar'])
o=D['oar'];write('oar_one',[(o['V'],o['T'],o['uv'],0,.7)]);L=[];S_=[]
for st,d,sd in C['oars']:
    x=np.array(d);y=np.cross([0,0,1.],x);y/=np.linalg.norm(y);z=np.cross(x,y);R=np.stack([x,z,-y],1);L.append(((R@o['V'].T).T+st,o['T'],o['uv'],0,.7))
    R=np.stack([[0,1.,0],[-1,0,0],[0,0,1]],1).astype(float);a=math.radians(1.2*sd);R=np.array([[math.cos(a),-math.sin(a),0],[math.sin(a),math.cos(a),0],[0,0,1]])@R;S_.append(((R@o['V'].T).T+np.array([.50*sd,-1.75,.345]),o['T'],o['uv'],0,.7))
write('oars_out',L);write('oars_in',S_)
for k in('man','boy'): write(k,[(g['V'],g['T'],g['uv'],0,None) for g in C[k]])
import cv2
i=lambda n:cv2.imread(n)
cv2.imwrite(OUT+'boat_c.png',i(G+'albedo.png'));cv2.imwrite(OUT+'boat_n.png',i(G+'normal.png'));cv2.imwrite(OUT+'boat_m.png',np.dstack([cv2.GaussianBlur(i(G+'ao.png')[:,:,0],(3,3),0),i(G+'rough.png')[:,:,0],i(G+'mask.png')[:,:,0]]))
for k in('man','boy'):
    W='/home/claude/w/'+k;cv2.imwrite(OUT+k+'_c.png',i(W+'_albedo.png'));cv2.imwrite(OUT+k+'_n.png',i(W+'_normal.png'));r=i(W+'_rough.png')[:,:,1];cv2.imwrite(OUT+k+'_m.png',np.dstack([np.full_like(r,255),r,np.zeros_like(r)]))
