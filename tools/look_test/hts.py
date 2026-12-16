import numpy as np,json
import os;D=os.path.dirname(os.path.abspath(__file__))+'/../../godot/data/islands/';c=json.load(open(D+'capraia.json'));m=385
H=np.frombuffer(open(D+c['file'],'rb').read()[:m*m*4],'<f4').reshape(m,m)
def h(x,z):
    fx,fz=x+192,z+192;i,j=int(fx),int(fz);u,v=fx-i,fz-j
    return float((H[j,i]*(1-u)+H[j,i+1]*u)*(1-v)+(H[j+1,i]*(1-u)+H[j+1,i+1]*u)*v)
REL={'ceppo':[[-6.44,-6.44],[3.09,-10.56],[14.94,-4.64],[-3.73,13.26],[-6.31,7.21],[-7.21,-1.42]],
'port':[[-13.73,-8.4],[2.95,-9.43],[9.75,-4.94],[14.11,6.09],[2.69,6.09],[-5.0,3.91]]}
if __name__=='__main__':
    SPR={'port':[66,-66],'ceppo':[57,60]}
    from scipy.spatial import ConvexHull
    import heapq,math
    for n,s in (('ceppo','Cala'),('port','ort')):
        at=SPR[n]
        y0=h(*at);g=np.array([h(at[0]+3,at[1])-h(at[0]-3,at[1]),h(at[0],at[1]+3)-h(at[0],at[1]-3)]);print('y0',y0,'grad/m',g/6)
        dn=-g/np.hypot(*g);cost={}
        for j in range(-21,22):
            for i in range(-21,22):
                d=math.hypot(i,j)
                if d>20.9:continue
                q=h(at[0]+i,at[1]+j)
                if q<.8 and d>2:continue
                lean=max(0,(i*dn[0]+j*dn[1])/d) if d else 0
                cost[i,j]=abs(q-y0)+d/9.5*1.2-lean*.5
        T={(0,0)};hp=[]
        nb=lambda c:[(c[0]+1,c[1]),(c[0]-1,c[1]),(c[0],c[1]+1),(c[0],c[1]-1)]
        [heapq.heappush(hp,(cost[q],q)) for q in nb((0,0)) if q in cost]
        while len(T)<227:
            _,q=heapq.heappop(hp)
            if q in T:continue
            T.add(q);[heapq.heappush(hp,(cost[r],r)) for r in nb(q) if r in cost and r not in T]
        A=np.array(list(T));hu=ConvexHull(A);print('hull',A[hu.vertices].tolist())
        print('traced',REL[n]);hh=[h(at[0]+i,at[1]+j) for i,j in T];print('mean level',np.mean(hh),'corner heights',[round(h(at[0]+p[0],at[1]+p[1])-np.mean(hh),2) for p in REL[n]])
