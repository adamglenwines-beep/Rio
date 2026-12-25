"""What the net throwing needs from the boat and the rowing, made with pack.py's own ways (extras.py: not parts.py, the people's workshop has one): sit.npy (the sitting man of the rowing, so that the movement
begins and ends in exactly that shape) and parts.bin (as gozzo.bin): the boat without the heap of net and the fish, its crate on the other side; the
fish of the crate, each with its place in the order of filling; the child on the other side, with how far each corner goes along when he turns his head."""
import shop,os,sys,json,numpy as np
p=os.path.join(os.path.dirname(os.path.realpath(__file__)),'..','pack.py');s=open(p).read();s=s[:s.index("SO=np.concatenate(laid)")];s=s.replace("os.path.dirname(os.path.abspath(__file__))",repr(os.path.dirname(os.path.realpath(p)))).replace("TMP='/tmp/gozzo_new/'","TMP='"+shop.S+"tmp/'")
s=s.replace("F.append(np.full(len(T)*3,tag,float))","F.append(np.full(len(T)*3,tag,float) if np.ndim(tag)==0 else np.asarray(tag,float)[T].ravel())")
s=s.replace("(np.c_[np.round(P*1e5),np.round(N*200),np.round(U*16384),F]","(np.c_[np.round(P*1e5),np.round(N*200),np.round(U*16384),np.round(F*1000)]");assert "F*1000" in s
exec(compile(s,'pack','exec'));np.save(shop.S+'sit.npy',S);print(S.shape)
blob.clear();head.clear();size=0
def other(V,T,uv): return np.asarray(V,float)*[-1,1,1],np.asarray(T)[:,::-1],np.asarray(uv,float).reshape(-1,3,2)[:,::-1]     # the other side of the boat
q=[]
for k,g in gz.items():
    if k in('net','fish'): continue
    V,T,uv=(g['V'],g['T'],g['uv']) if k!='crate' else other(g['V'],g['T'],g['uv']);q.append((V,T,uv,g['trim'],.7))
static('boat',q);static('oar',[(OV,OT,OU,0,.7)])
g=gz['fish'];V,T,uv=other(g['V'],g['T'],g['uv']);par=np.arange(len(V))
def find(i):
    while par[i]!=i: i=par[i]
    return i
for t in T:
    for a in(1,2): par[find(t[0])]=find(t[a])
r=np.array([find(i) for i in range(len(V))]);us=np.unique(T);big=[k for k in np.unique(r[us]) if (r[us]==k).sum()>=18];mid=np.array([V[r==k].mean(0) for k in big]);own=np.array([np.argmin(np.linalg.norm(mid-v,axis=1)) for v in V])
for t in T: own[t]=own[t[0]]
rk=np.argsort(np.argsort(mid[:,2]*3+np.random.default_rng(4).random(len(big))*.12));static('fish',[(V,T,uv,(rk[own]+.5)/len(big),.7)]);print(len(big),'fish in the crate')
import sleeves;KID,far_=sleeves.child();print('the child, sleeve ends drawn in by',far_)
NECK=np.array([-.21,1.52,.765])+shop.BOY;sm=lambda u:np.clip(u,0,1)**2*(3-2*np.clip(u,0,1));q=[]
for g in L_('crew.pkl')['boy']:
    V,T,uv=other(KID[g['name']],g['T'],g['uv']);V=V+shop.BOY;n=g['name'];w=np.ones(len(V)) if n in('eyel','eyer','cap','brim','hair') else sm((V[:,2]-.745)/.085) if n in('head','neck') else np.zeros(len(V));q.append((V,T,uv,bp[n]+.9*w,None))
static('child',q);head['neck_at']=(G@NECK).tolist()
h=json.dumps(head).encode();open(shop.S+'parts.bin','wb').write(np.array([len(h)],'<i4').tobytes()+h+b''.join(blob));print('parts.bin %.1f MB'%(size/1e6))
