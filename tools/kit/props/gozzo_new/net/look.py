"""look.py from to cam,cam [fps] [name] [cols] [scale]: a quick film and rows of him, the net and the line (poses.pkl, net.npz)"""
import sys;arg=sys.argv[1:]
import film,shop,numpy as np,pickle,os
t0,t1=float(arg[0]),float(arg[1]);cams=arg[2].split(',');fps=float(arg[3]);name=arg[4];cols=int(arg[5]) if len(arg)>5 else 5;scale=float(arg[6]) if len(arg)>6 else .5
P=pickle.load(open(shop.S+'poses.pkl','rb'));Z=np.load(shop.S+'net.npz');NX=Z['X'];NR,NS,NL=int(Z['NR']),int(Z['NS']),int(Z['NL']);N=NR*NS;M=P['X'];T,C=P['T'],P['C']
if os.path.exists(shop.S+'dressed.npz') and 'bare' not in arg: d=np.load(shop.S+'dressed.npz');M=d['X'];T=d['T'];C=d['C']
bV,bT,bC=film.boat();
import oars
_g=pickle.load(open(shop.S+'g/data/gozzo_low.pkl','rb'))['oar'];_L=oars.LAID
for s_ in(1,-1):
    x_=_L['d']*[s_,1,1];y_=np.cross([0,0,1.],x_);y_/=np.linalg.norm(y_);v_=np.asarray(_g['V'],float)@np.stack([x_,y_,np.cross(x_,y_)],1).T+_L['H']*[s_,1,1];bT=np.concatenate([bT,np.asarray(_g['T'])+len(bV)]);bV=np.concatenate([bV,v_]);bC=np.concatenate([bC,np.tile((60,120,200.),(len(_g['T']),1))])
boy=pickle.load(open(shop.S+'g/data/crew.pkl','rb'))['boy'];nd=lambda i,j:i*NS+j%NS
nT=np.array([t for i in range(NR-1) for j in range(NS) for t in((nd(i,j),nd(i+1,j),nd(i+1,j+1)),(nd(i,j),nd(i+1,j+1),nd(i,j+1)))]);rim=np.array([(nd(NR-1,j),nd(NR-1,j+1)) for j in range(NS)]);thr=np.array([(nd(i,j),nd(i+1,j)) for i in range(NR-1) for j in range(NS)]+[(nd(i,j),nd(i,j+1)) for i in range(NR) for j in range(NS)]);ln=np.array([(N+k,N+k+1) for k in range(NL-1)])
sc=[film.Scene(c) for c in cams];fr=[]
sea=np.array([[x,y,0] for x in np.linspace(1.12,9,2) for y in(-4,6.)],float);sT=np.array([[0,1,2],[1,3,2]])
for t in np.arange(t0,t1+1e-6,1/fps):
    f=min(len(M)-1,int(round(t*24)));row=[]
    for s in sc:
        s.start();s.tris(bV,bT,bC)
        for g in boy: s.tris(shop.boy(g['V']),np.array(g['T'])[:,::-1],(150,170,190))
        s.tris(M[f],T,C);X=NX[f];V=X[:N];ar=np.linalg.norm(np.cross(V[nT[:,1]]-V[nT[:,0]],V[nT[:,2]]-V[nT[:,0]]),axis=1);op=ar.mean()>.006
        if not op: s.tris(V,nT,(120,175,205))
        s.lines(X,thr,(105,155,185),1);s.lines(X,rim,(70,80,90),2);s.lines(X,ln,(150,215,235),1);s.tris(sea,sT,(190,150,90),.75)
        s.text('%.2f'%t);row.append(s.I.copy())
    hh=max(q.shape[0] for q in row);fr.append(np.hstack([np.pad(q,((0,hh-q.shape[0]),(0,0),(0,0))) for q in row]))
film.mp4(f'{shop.S}{name}.mp4',fr,fps);film.sheet(f'{shop.S}{name}.jpg',fr,cols,scale)
