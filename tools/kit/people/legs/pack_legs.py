"""pack_legs.py: writes down a man of several pieces: his head, arms and hands (the picture they always had) and his clothes (garment.py, shirt.py; a picture of their own), on one set of bones,
each with its own folds. godot/tools/bake_bones.gd makes the .res of it."""
import sys,json,numpy as np
from scipy.spatial.transform import Rotation as Ro
G=np.array([[1,0,0],[0,0,1],[0,-1,0.]]);MOST=4;DIR=.03
def cells(F):
    K,n=F.shape[:2];c=np.full((n,max(K*2,1),4),128,np.uint8)
    for f in range(K): c[:,f*2,:3]=np.round(F[f][:,:3]*127+128).clip(1,255);c[:,f*2+1,:3]=np.round(F[f][:,3:]*127+128).clip(1,255)
    return c
def corners(T,U):
    """triangles and the uv of each corner -> corners without doubles"""
    k=np.c_[T.reshape(-1),np.round(U.reshape(-1,2)*32768)].astype(np.int64);_,first,inv=np.unique(k,axis=0,return_index=True,return_inverse=True);return T.reshape(-1)[first],U.reshape(-1,2)[first],inv.reshape(-1,3)
def write(out,H,get,rows,tf,meshes,R,t):
    """meshes: list of dict(name, index, ci = point of each corner, uv, tag, v, n (a pose, for the lighter copies), rest, rest_n, w, F, am, cloth = points with folds, point = numbers for the test)"""
    B=R.shape[1];W=np.concatenate([m['w'] for m in meshes]);A=np.concatenate([m['rest'] for m in meshes]);mid=(W.T@A)/np.maximum(W.sum(0),1e-9)[:,None]
    q=np.array([Ro.from_matrix(R[:,j]).as_quat() for j in range(B)]).transpose(1,0,2)
    for i in range(1,rows): q[i][(q[i]*q[i-1]).sum(1)<0]*=-1
    p=np.einsum('tjab,jb->tja',R,mid)+t;about=np.round((p.min((0,1))+p.max((0,1)))/2,2);am=[];at=[]
    for m in meshes: a=m['am'];a=np.c_[a.reshape(rows,-1),np.zeros((rows,-a.shape[1]%4))];at.append(sum(x.shape[1] for x in am));am.append(a)
    am=np.concatenate(am,1);tex=np.zeros((rows+1,B*2+am.shape[1]//4,4),np.float32);tex[0,1:B*2:2,:3]=mid;tex[1:,0:B*2:2]=q;tex[1:,1:B*2:2,:3]=p-about;tex[1:,B*2:]=am.reshape(rows,-1,4)
    blob=[];pos=0;head={x:H[x] for x in H if x not in('man','man_n','man_mesh')}
    def add(x,ty):
        nonlocal pos;b=np.ascontiguousarray(x,ty).tobytes();blob.append(b);pos+=len(b);return [pos-len(b),len(b)]
    head['bones']=dict(w=tex.shape[1],h=rows+1,n=B,data=add(tex.astype(np.float16),'<f2'));head['meshes']=[]
    for m,a0 in zip(meshes,at):
        w,ci,K=m['w'],m['ci'],len(m['F']);jj=np.argsort(-w,axis=1)[:,:MOST];ww=np.take_along_axis(w,jj,1);ww/=ww.sum(1,keepdims=True);wi=np.floor(ww*255+.5).astype(int);wi[:,0]+=255-wi.sum(1);c=cells(m['F']) if K else np.full((1,1,4),128,np.uint8);place=np.full(len(w),-1);place[m['cloth']]=np.arange(len(m['cloth']))
        head['meshes'].append(dict(name=m['name'],folds=dict(w=c.shape[1],h=len(c),n=K,data=add(c,'u1')),first=a0,index=add(m['index'],'<i4'),uv=add(m['uv'],'<f4'),v=add(m['v'][ci],'<f4'),n=add(m['n'][ci],'<f4'),pt=add(np.c_[m['tag'][ci],place[ci]],'<f4'),rest=add(m['rest'][ci],'<f4'),rest_n=add(m['rest_n'][ci],'<f4'),who=add(jj[ci],'u1'),share=add(wi[ci],'u1'),point=add(m['point'][ci],'<i4'),parts=m.get('parts',[])))
        print('%s: %d triangles, %d corners, %d folds'%(m['name'],len(m['index'])//3,len(ci),K))
    head.update(rows=rows,times=np.round(tf,4).tolist(),about=about.tolist(),dir=DIR);j=json.dumps(head).encode();open(out,'wb').write(np.array([len(j)],'<i4').tobytes()+j+b''.join(blob));print('%d bones, %d rows, written: %.2f MB'%(B,rows,pos/1e6))
