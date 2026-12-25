"""T3-net: what happens when on the tartana, and the net worked out for it (net.c). TARNET = the workshop (scratch folder, tarnet.so in it).
tarsim.py -> TARNET/tarnet.npz (P [moments, NU, NV, 3], T, tips, h) and TARNET/tarnet.jpg, rows of pictures from three sides.
The clock, in seconds: 0 the men stand at the rail with the heap between them; PAY they pay it out, the bag first (the clip "net" backwards, PAYS times as fast);
OUT each hauls a thin rope that runs his pole out along the rail (clip "net"), which spreads the wings; DRIFT the lines stand tight; IN the poles come back and bring the
wings' ends; HAUL they haul, half a round apart, the bag stays at the rail; END they take it by its neck, heave it over, empty it on the deck and
throw it on the net."""
import numpy as np,ctypes,os,json
O=os.environ['TARNET']+'/';RIG=json.load(open(os.path.dirname(__file__)+'/../../../../../godot/data/big_boats.json'))['tartana']['rig']
NU,NV=73,13;NROUND,NPULL=2.25,.36;LEN=6.48;PAYS=1.7;FPS=12
def nrun(t):
    p=np.maximum(t,0)/(NROUND/2);n=np.floor(p);u=p-n;return NPULL*(n+u-.55*np.sin(2*np.pi*u)/(2*np.pi))
sm=lambda x,a,b:(lambda u:u*u*(3-2*u))(np.clip((x-a)/(b-a),0,1))
ROUNDS=10                                                    # rounds of paying out: 7.20 m, all of a wing (6.48) and the bag (0.72)
HAULS=9                                                      # rounds of hauling: a wing; then they take the bag by its neck and heave it over (try 2, 26 Dec; data/tar_net.json "bag")
BAG=json.load(open(os.path.dirname(__file__)+'/../../../../../godot/data/tar_net.json'))['bag']
PAY=0.;OUT=PAY+ROUNDS*NROUND/PAYS+.6;OUTS=3*NROUND;DRIFT=OUT+OUTS;IN=DRIFT+5.5;HAUL=IN+OUTS+.6;END=HAUL+HAULS*NROUND;LAST=END+BAG['lets_go']+.5
HANDZ=(-2.05,-1.05);LATE=(NROUND/2,0.)                         # the after man half a round behind
def out(k,t):
    """metres of the after (0) or fore (1) half that are over the rail at t: exactly what runs through that man's hands (scripts/tar_net.gd man())"""
    u=t-LATE[k];a=ROUNDS*NPULL*2;o=a-nrun(ROUNDS*NROUND-np.clip((u-PAY)*PAYS,0,ROUNDS*NROUND))-.72
    return o-nrun(np.clip(u-HAUL,0,HAULS*NROUND))-2.1*sm(u,END,END+.9)
def let(t): return sm(t,OUT+.1,OUT+.8)*(1-sm(t,HAUL-5,HAUL-.1))        # the men have let go of the wings' ends
def slid(k,t): t=t-LATE[k];return sm(t,OUT+.1,DRIFT-.1)*(1-sm(t,IN+.1,IN+OUTS-.1))          # how far the poles are out
R=RIG['poles'];FORE,AFT=np.array(R['fore']),np.array(R['aft'])
def pole(k,t):
    """(butt, end) of a pole: it slides along the rail through a ring near its end and turns a little outward and up as it goes"""
    e=FORE if k else AFT;d=(FORE-AFT)/np.linalg.norm(FORE-AFT)*(1 if k else -1);u=slid(k,t);ring=e-d*.35;g=np.array([.26,.17,1.]) if k else np.array([.24,.13,-1.]);g/=np.linalg.norm(g)
    q=d*(1-u)+g*u;q/=np.linalg.norm(q);tip=ring+q*(.35+3.75*u);return tip-q*R['length'],tip
def line(t): return 2.9-1.75*sm(t,IN+.4,HAUL-1.6)                            # the lines from the poles' ends to the wings; taken in with the poles
def flow(t): return .10+.30*sm(t,2,OUT)-.12*sm(t,DRIFT,IN)-.20*sm(t,IN-1,IN+2)
def neck(t):
    """[after man's fists, fore man's] on the bag's neck, and how much the net's middle follows them (0 to 1)"""
    K=np.array(BAG['neck']);e=np.clip(t-END,0,K[-1,0]);from scipy.interpolate import PchipInterpolator as I;f=neck.f=getattr(neck,'f',None) or I(K[:,0],K[:,1:]);m=f(e);a=np.array([0,0,BAG['apart']])
    off=1-sm(t,END+BAG['lets_go']-.05,END+BAG['lets_go']+.42);return np.array([m-a,m+a]),np.array([sm(t-LATE[k],END-.6,END+.1)*off for k in(0,1)])
def half(y,z): q=1-(abs(z)/5.3)**2.6;h=1.6*max(q,0)**.62;return h*(1-.45*np.clip(y*y/1.1,0,1)) if y<0 else h
def pouch(P,T):
    """where the middle of the bag full of fish is: a weight on a string from the middle between the two necks, with water, hull, rail and deck in its way -> [moments, 3 (after neck, fore neck, bag), 3]"""
    c=(NU-1)//2;M=P[:,c].mean(1);e=np.array([0,0,BAG["apart"]]);w=np.array([neck(t)[1].max() for t in T])[:,None];A,B=[(P[:,c+j].mean(1)*.5+(M+e*j/abs(j))*.5)*(1-w)+P[:,c+j].mean(1)*w for j in(-2,2)];M=(A+B)/2;S=40;dt=1/FPS/S;x=M[0]+[0,-.1,0];v=np.zeros(3);o=[];L,R=.46,.21
    for f in range(len(T)):
        o.append([A[f],B[f],x.copy()]);g=min(f+1,len(T)-1);full=T[f]<END+BAG['opens']+.5
        for s in range(S):
            m=M[f]+(M[g]-M[f])*(s+1)/S;p=x.copy()
            if x[1]<0: v+=(np.array([0,-.5,0])-v)*(1-np.exp(-4*dt))
            else: v[1]-=9.8*dt;v*=np.exp(-1.6*dt)
            x=x+v*dt
            for _ in range(3):
                d=x-m;l=np.linalg.norm(d)
                if l>L: x=m+d*L/l
                w=half(x[1],x[2])-.05;y=min(x[1],.86);q=np.array([x[0]-w,x[1]-y]);l=np.linalg.norm(q);r=(R if full else .10)+.05
                if x[1]>-1 and l<r: x[:2]=[w+q[0]/l*r,y+q[1]/l*r]
                if x[0]<w: x[1]=max(x[1],.42+(R if full else .06))
            v=np.clip((x-p)/dt,-4,4)
    return np.array(o)
def main():
    L=ctypes.CDLL(O+'tarnet.so');d=ctypes.c_double;A=lambda x:np.ascontiguousarray(x,float).ctypes.data_as(ctypes.POINTER(d))
    L.setup(d(LEN),A([1.47,.85,HANDZ[0]]),d(.41),d(HANDZ[0]),d(HANDZ[1]));T=np.arange(0,LAST,1/FPS);S=20;dt=1/FPS/S;P=[];b=np.zeros((NU,NV,3));H=[];Q=[]
    for t in T:
        L.get(A(b)) if 0 else L.get(b.ctypes.data_as(ctypes.POINTER(d)));P.append(b.copy());H.append((out(0,t),out(1,t)));Q.append((pole(0,t),pole(1,t)))
        for s in range(S):
            q=t+s*dt;L.step(d(dt),d(q),A([out(0,q),out(1,q)]),A(np.array([pole(0,q)[1],pole(1,q)[1]])),d(line(q)),d(flow(q)),d(float(sm(q,DRIFT,HAUL))),d(float(let(q))),*(A(k) for k in neck(q)))
    P=np.array(P);Q=np.array(Q);Z=pouch(P,T);np.savez_compressed(O+'tarnet.npz',P=P.astype('f4'),T=T,H=np.array(H),Q=Q,Z=Z);i=T>END-4;print('the bag (second, neck, middle):',*('%.1f %s %s;'%(T[f]-END,Z[f,:2].mean(0).round(2),Z[f,2].round(2)) for f in np.nonzero(i)[0][::6]));print('bag fastest %.1f'%(np.linalg.norm(np.diff(Z[i][:,2],axis=0),axis=1).max()*FPS));v=np.linalg.norm(np.diff(P,axis=0),axis=-1)*FPS
    print('clock',dict(OUT=OUT,DRIFT=DRIFT,IN=IN,HAUL=HAUL,END=END,LAST=LAST));print('fastest knot m/s %.1f at %.1f s'%(v.max(),T[np.unravel_index(v.argmax(),v.shape)[0]]),'knot',np.unravel_index(v.argmax(),v.shape)[1:],'| faster than 4:',int((v>4).any((1,2)).sum()),'moments; 99.9%% %.2f'%np.percentile(v,99.9))
    du=np.linalg.norm(np.diff(P,axis=1),axis=-1)/(2*LEN/(NU-1));print('most stretched %.2f'%du.max(),'99.9%% %.2f'%np.percentile(du,99.9));m=(T>DRIFT+3)&(T<IN);fr=np.minimum(P[:,:-1,0,0],P[:,1:,0,0])>1.9;e=np.linalg.norm(np.diff(P[:,[0,-1]],axis=0),axis=-1)*FPS;print('wings\' ends fastest %.1f at %.1f'%(e.max(),T[e.max((1,2)).argmax()]));print('most stretched outside %.2f'%du[:,:,0][fr].max());print('ends at the men when they begin to haul',np.linalg.norm(P[np.argmin(abs(T-HAUL))][[0,-1]].mean(1)-[[1.5,.6,z] for z in HANDZ],axis=-1).round(2));print('drift: ends to pole ends',np.linalg.norm(P[m][:,[0,-1],0]-Q[m][:,:,1],axis=-1).mean(0).round(2),'farthest cork x %.1f'%P[m][:,:,0,0].max(),'deepest %.1f'%P[m][...,1].min())
    sheet(P,Q,T,[1,5,12,OUT+2,OUT+4,DRIFT+1,IN-.5,IN+3,HAUL-.2,HAUL+3,HAUL+9,HAUL+15,END-2,END,END+.6,END+1.8,END+2.8,END+4,END+5.9,LAST-.1])
def sheet(P,Q,T,when):
    import cv2;rows=[]
    for name,ax,ay,c,z in(('above','z','x',(-.5,5),22),('stern','x','y',(4,-.5),30),('port','z','y',(-1.3,0),24)):
        r=[]
        for w in when:
            f=int(np.argmin(abs(T-w)));I=np.full((230,330,3),(70,60,45),np.uint8);k='xyz'.index;pr=lambda p:np.stack([165+(p[...,k(ax)]-c[0])*z*(-1 if ax=='x' and 0 else 1),(115-(p[...,k(ay)]-c[1])*z)],-1)
            if ay=='y': cv2.line(I,(0,int(115+c[1]*z)),(330,int(115+c[1]*z)),(150,120,60),1)
            zz=np.linspace(-4.9,4.9,40);hx=1.6*np.maximum(0,1-(abs(zz)/5.3)**2.6)**.62;H=[np.stack([hx,zz*0+.8,zz],-1),np.stack([-hx,zz*0+.8,zz],-1)]
            for h in H: cv2.polylines(I,[pr(h).astype(int)],False,(150,190,210),1,cv2.LINE_AA)
            g=pr(P[f]).astype(int);cv2.polylines(I,list(g[::2]),False,(110,170,200),1);cv2.polylines(I,[g[:,j] for j in range(1,NV,3)],False,(110,170,200),1)
            for q in g[::3,0]: cv2.circle(I,tuple(int(v) for v in q),2,(60,120,250),-1)
            for j in(0,1):
                a=pr(Q[f][j]).astype(int);cv2.line(I,tuple(int(v) for v in a[0]),tuple(int(v) for v in a[1]),(255,255,255),2);e=g[-1 if j else 0,0];cv2.line(I,tuple(int(v) for v in a[1]),tuple(int(v) for v in e),(200,255,200),1)
            cv2.putText(I,f'{name} {T[f]:.0f}',(4,14),0,.42,(255,255,255),1);r.append(I)
        rows.append(np.hstack(r))
    B=np.vstack(rows);n=len(when);W=330;B=np.vstack([B[:,W*a:W*(a+5)] for a in range(0,n,5)]);cv2.imwrite(O+'tarnet.jpg',cv2.resize(B,None,fx=.72,fy=.72,interpolation=cv2.INTER_AREA),[1,85])
if __name__=='__main__': main()
