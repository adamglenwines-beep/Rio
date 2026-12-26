"""dressed_toss.py from to n cam cols scale: pictures of him with his clothes on (bake/toss.npz), and when a point goes quickest"""
from look_toss import *
z=np.load(os.environ.get('OUT','/tmp/claude-0/s/327723596098/scratchpad/t5/bake/')+'toss.npz');X,T=z['X'].astype(float),z['T'];d=np.linalg.norm(np.diff(X,axis=0),axis=2).max(1);print('swiftest, m a frame:',[(round(float(d[i]),2),round(i/FPS,2)) for i in sorted(np.argsort(-d)[:12])])
import pickle,shop
L=sorted(pickle.load(open(shop.S+'w/man_low.pkl','rb'))['L'],key=lambda g:g['name'] in('shirt','neck'));tag=np.concatenate([np.full(len(g['V']),g['part']) for g in L]).astype(int);C=np.array([(60,60,60),(190,200,205),(150,90,60),(60,60,150),(130,160,205)])[np.clip(tag[T[:,0]],0,4)]
a,b,n=float(sys.argv[1]),float(sys.argv[2]),int(sys.argv[3]);S=film.Scene(sys.argv[4],(215,205,190));V,bT,bC=film.boat();fr=[]
for t in np.linspace(a,b,n):
    S.start();S.tris(V,bT,bC);S.tris(X[int(np.clip(round(t*FPS),0,len(X)-1))],T,C);S.text('%.2f'%t);fr.append(S.I.copy())
film.sheet('/tmp/claude-0/s/327723596098/scratchpad/t5/out/dressed.jpg',fr,int(sys.argv[5]),float(sys.argv[6]))
