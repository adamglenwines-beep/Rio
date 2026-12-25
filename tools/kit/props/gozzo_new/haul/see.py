"""see.py film from to fps cols scale cam,cam : a quick film and rows of pictures of a haul (home, homeL, morn), bare figures, without a game"""
import sys
from moves import *
import moves,film,cv2
film.CAMS.update(si=((9.5,-3.2,1.9),(0,-3.0,.35),34,560,330),fr=((5.2,-10.5,2.6),(0,-2.9,.3),32,480,330),lo=((-5.5,-8.6,1.6),(-.3,-3.2,.2),34,480,330),hi=((14,-22,22),(0,-2,0),14,400,330),mb=((3.2,-6.3,1.5),(0,-4.9,.45),40,420,330),ch=((-4.6,-1.4,1.3),(-1.1,-2.1,.35),36,420,330),ac=((-6.5,-1.,1.8),(-.6,-1.6,.2),44,560,330),ma=((7.5,-7.,2.6),(0,-.9,.1),34,520,330),mc=((-7.0,-6.,2.4),(0,-.9,.1),34,520,330),so=((6.4,1.6,2.2),(0,-1.4,.3),40,520,330),sb=((-6.4,1.6,2.2),(0,-1.4,.3),40,520,330))
class Boy(Bare):
    def __init__(s,B):
        r=pickle.load;L=None;import builtins
        o=builtins.open
        def op(p,*a): return o(str(p).replace('man_low','boy_low'),*a)
        moves.fig_open=op;import fig;fig.open=op;Bare.__init__(s,B);fig.open=o
        s.C[(s.C==(150,90,60)).all(1)]=(70,110,120)
def acts(name):
    if name=='astern': return [astern(),astern()]
    if name=='leaves': return [leaves('boy',1),leaves('boy',-1)]
    if name=='home': return [home('man',1),home('boy',1)]
    if name=='homeL': return [home('man',-1),home('boy',-1)]
    return [morn('man',-1 if name[-1]=='L' else 1),morn('boy',-1 if name[-1]=='L' else 1)]
def boat_at(name,t):
    if name in('astern','leaves'): return heaved(t,4 if name[0]=='a' else 1)
    if name.startswith('home'): return None if t<OVER-.4 else heaved(t-OVER,2)
    return morn_boat(t)
if __name__=='__main__':
    n,t0,t1,fps=sys.argv[1],float(sys.argv[2]),float(sys.argv[3]),float(sys.argv[4]);cols=int(sys.argv[5]);sc=float(sys.argv[6]);cams=sys.argv[7].split(',')
    A=acts(n);b=[(Bare if n[:2] not in('as','le') else Boy)(A[0].f.B),Boy(A[1].f.B)];bV,bT,bC=film.boat();S=[film.Scene(c,(215,205,190)) for c in cams];fr=[];mi={}
    gx,gy=np.meshgrid(np.arange(-7,7.1,.5),np.arange(-14,8.1,.5));G=np.stack([gx,gy,ground(gy)],-1).reshape(-1,3);w=gx.shape[1];q=np.array([[i*w+j,i*w+j+1,i*w+w+j+1,i*w+w+j] for i in range(gx.shape[0]-1) for j in range(w-1)]);gT=np.concatenate([q[:,[0,1,2]],q[:,[0,2,3]]]);ch=((q[:,0]//w+q[:,0]%w)%2);gC=np.tile(np.where(ch[:,None],(150,170,180),(160,180,190)),(2,1))
    gC[(G[gT].mean(1)[:,2]<0)]=gC[(G[gT].mean(1)[:,2]<0)]*.55+np.array([150,130,70])*.45
    for t in np.arange(t0,t1+1e-6,1/fps):
        s=boat_at(n,t);af=[0,2*L*CA,-2*L*SA] if n=='morn' or n=='mornL' else [0,0,0];tf=(lambda V:V+af) if s is None else (lambda V:np.stack([V[:,0],CA*V[:,1]+SA*(V[:,2]+KEEL)-s*CA,-SA*V[:,1]+CA*(V[:,2]+KEEL)+ground(0)+s*SA],1))
        P=[a.pose(t) for a in A];X=[bb(q,o)*a.k for (( q,o),_),a,bb in zip(P,A,b)];row=[]
        for i,(_,o) in enumerate(P):
            for k,v in o['miss'].items():
                if v>.004: mi.setdefault('mb'[i]+'.'+k,[]).append((round(float(t),2),round(float(v),3)))
        for c in S:
            c.start();c.tris(G,gT,gC);c.tris(tf(bV),bT,bC)
            for x,bb in zip(X,b): c.tris(x,bb.T,bb.C)
            if n[:4]=='home' and t>=OVER-.5 and t<OVER+2*T1+.1: r=tf(np.array([RING],float))[0];h=P[0][1]['hold'];c.lines(np.array([r,h['l'][0],h['r'][0],h['r'][0]-[0,0,.5]]),[[0,1],[1,2],[2,3]],(40,70,110),1.4)
            c.text('%.2f'%t);row.append(c.I.copy())
        fr.append(np.hstack(row))
    for k,v in sorted(mi.items()): print('out of reach',k,'worst',max(x[1] for x in v),[x for x in v if x[1]>.015][:10],len(v))
    O='/tmp/claude-0/s/327723596098/scratchpad/p2/out/';film.mp4(O+n+'.mp4',fr,fps);film.sheet(O+n+'.jpg',fr,cols,sc)
