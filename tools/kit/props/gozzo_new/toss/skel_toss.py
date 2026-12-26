"""skel_toss.py OUT.npz: how every bone of the man lies while he tosses his rope, for tools/kit/people/bones/pack_bones.py (Y9). Another movement needs the same few lines with its own A."""
from throw import *
import pickle,shop
def write(A,n,out,fps=FPS):
    R=[];t=[]
    for i in range(n): (q,off),_=A.pose(i/fps);m=A.f.B.mats(q,A.f.B.J,off);R.append(m[0]);t.append(m[1])
    L=sorted(pickle.load(open(shop.S+'w/man_low.pkl','rb'))['L'],key=lambda g:g['name'] in('shirt','neck'));cat=lambda f:np.concatenate([f(g) for g in L]);top=('shirt','neck','scuff0','scuff1');legs=('trousers','waist','tcuff0','tcuff1')
    np.savez(out,R=np.array(R,np.float32),t=np.array(t,np.float32),V=cat(lambda g:g['V']),W=cat(lambda g:g['W']/g['W'].sum(1,keepdims=True)),soft=cat(lambda g:np.full(len(g['V']),1 if g['name'] in top else 2 if g['name'] in legs else 0)),BN=np.array(BN),fps=fps)
if __name__=='__main__': write(throw(),int(M['end']*FPS+1e-6)+1,sys.argv[1])
