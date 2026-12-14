import numpy as np, json, heapq, sys
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import ListedColormap
from matplotlib.lines import Line2D
from matplotlib.patches import Patch
W="./"   # folder holding <island>.bin and <island>.json (godot/data/islands) and households.json (godot/data)
ISL=sys.argv[1]
cfg=json.load(open(W+ISL+".json")); half=int(cfg["half"]); m=2*half+1
b=np.fromfile(W+ISL+".bin",dtype="<f4"); h=b[:m*m].reshape(m,m); sd=b[2*m*m:3*m*m].reshape(m,m)
springs=cfg.get("springs") or json.load(open(W+"households.json"))["springs"]["island"]
GRADE=0.20; CROSS=0.35
land=h>0.3
# small smoothing: 5 m box
k=5; pad=np.pad(h,k//2,mode="edge"); hs=sum(pad[i:i+m,j:j+m] for i in range(k) for j in range(k))/(k*k)
gz,gx=np.gradient(hs); slope=np.hypot(gx,gz)
cls=np.zeros((m,m),int)  # 0 sea 1 green 2 amber 3 red
cls[land&(slope<=GRADE)]=1; cls[land&(slope>GRADE)&(slope<=CROSS)]=2; cls[land&(slope>CROSS)]=3
n=land.sum(); 
print("land m2",n, "green %.1f amber %.1f red %.1f"%tuple(100*(cls==i).sum()/n for i in(1,2,3)))
print("raw (unsmoothed) check:",end=" "); g2=np.hypot(*np.gradient(h)); print("green %.1f amber %.1f"%(100*(land&(g2<=GRADE)).sum()/n,100*(land&(g2>GRADE)&(g2<=CROSS)).sum()/n))
print("max height %.1f"%h.max())
def cell(p): return int(round(p[1]+half)),int(round(p[0]+half))  # row=z, col=x
def snap(p,ok):
    r,c=cell(p); best=None
    for rr in range(max(0,r-25),min(m,r+26)):
        for cc in range(max(0,c-25),min(m,c+26)):
            if ok[rr,cc]:
                d=(rr-r)**2+(cc-c)**2
                if best is None or d<best[0]: best=(d,rr,cc)
    return (best[1],best[2]) if best else None
N=[(dr,dc) for dr in(-2,-1,0,1,2) for dc in(-2,-1,0,1,2) if (dr,dc)!=(0,0) and not(abs(dr)==2 and abs(dc)==2) and not(dr%2==0 and dc%2==0 and max(abs(dr),abs(dc))==2)]
def dijk(src,penalty=None,dst=None):
    dist=np.full((m,m),np.inf); prev={} ; dist[src]=0; pq=[(0,src)]
    while pq:
        d,(r,c)=heapq.heappop(pq)
        if d>dist[r,c]: continue
        if dst and (r,c)==dst: break
        for dr,dc in N:
            rr,cc=r+dr,c+dc
            if not(0<=rr<m and 0<=cc<m) or not land[rr,cc]: continue
            L=np.hypot(dr,dc); bad=abs(hs[rr,cc]-hs[r,c])/L>GRADE or slope[rr,cc]>CROSS
            if bad:
                if penalty is None: continue
                w=L*penalty
            else: w=L
            if d+w<dist[rr,cc]: dist[rr,cc]=d+w; prev[(rr,cc)]=(r,c); heapq.heappush(pq,(d+w,(rr,cc)))
    return dist,prev
ok=land&(slope<=CROSS)
K=list(cfg["sites"]); PV=snap(cfg["sites"][K[0]]["at"],ok); CC=snap(cfg["sites"][K[1]]["at"],ok); print("towns",K, "straight line %.0f"%np.hypot(*(np.array(cfg["sites"][K[0]]["at"])-np.array(cfg["sites"][K[1]]["at"]))))
dPV,pPV=dijk(PV); dCC,pCC=dijk(CC)
print("PV cell",PV,"h %.1f"%h[PV],"CC cell",CC,"h %.1f"%h[CC])
print("town to town by legal cart road: ", dPV[CC])
print("joined", bool(np.isfinite(dPV[CC])), "union reach %.1f%%"%(100*(np.isfinite(dPV)|np.isfinite(dCC)).sum()/n)); print("reach PV m2",np.isfinite(dPV).sum(),"%.1f%% of land"%(100*np.isfinite(dPV).sum()/n)," reach CC m2",np.isfinite(dCC).sum(),"%.1f%%"%(100*np.isfinite(dCC).sum()/n))
def path(prev,src,dst):
    p=[dst]
    while p[-1]!=src: p.append(prev[p[-1]])
    return p[::-1]
route=None;bad_len=0
if np.isfinite(dPV[CC]): route=path(pPV,PV,CC); tot=dPV[CC]
else:
    d2,p2=dijk(PV,penalty=40,dst=CC); route=path(p2,PV,CC)
segs=[]
tot=0
for a,b2 in zip(route,route[1:]):
    L=np.hypot(b2[0]-a[0],b2[1]-a[1]); bad=abs(hs[b2]-hs[a])/L>GRADE or slope[b2]>CROSS
    segs.append((a,b2,bad)); tot+=L; bad_len+=L*bad
print("route length %.0f m, over-limit %.0f m, top height %.1f"%(tot,bad_len,max(hs[p] for p in route)))
# places
for r in cfg["resources"]:
    if r["kind"]=="fishing": continue
    t=snap(r["at"],land); 
    # nearest reachable cell within radius
    rr0,cc0=cell(r["at"]); R=int(r["radius"]); best=(np.inf,np.inf)
    for rr in range(max(0,rr0-R),min(m,rr0+R+1)):
        for cc in range(max(0,cc0-R),min(m,cc0+R+1)):
            if (rr-rr0)**2+(cc-cc0)**2<=R*R: best=(min(best[0],dPV[rr,cc]),min(best[1],dCC[rr,cc]))
    print("%-28s at %-10s  cart road from A: %s   from B: %s"%(r["name"],str(r["at"]),"%.0f m"%best[0] if np.isfinite(best[0]) else "no","%.0f m"%best[1] if np.isfinite(best[1]) else "no"))
# picture
fig,ax=plt.subplots(figsize=(11,11),dpi=130)
cm=ListedColormap(["#9cc7dd","#5fb463","#f0b63c","#cf4a3c"])
ext=[-half-.5,half+.5,half+.5,-half-.5]
ax.imshow(cls,cmap=cm,vmin=0,vmax=3,extent=ext,interpolation="nearest")
xs=np.arange(m)-half
ax.contour(xs,xs,np.where(land,hs,np.nan),levels=np.arange(10,200,10),colors="k",linewidths=.3,alpha=.35)
ax.contour(xs,xs,land.astype(float),levels=[.5],colors="#27485a",linewidths=1)
for mask,col in((np.isfinite(dPV)|np.isfinite(dCC),"#1b3fa8"),):
    ax.contour(xs,xs,mask.astype(float),levels=[.5],colors=col,linewidths=1.6,linestyles="--")
for a,b2,bad in segs:
    ax.plot([a[1]-half,b2[1]-half],[a[0]-half,b2[0]-half],color="#b00020" if bad else "white",lw=3.2,solid_capstyle="round",zorder=5)
    ax.plot([a[1]-half,b2[1]-half],[a[0]-half,b2[0]-half],color="#b00020" if bad else "#111111",lw=1.4,zorder=6)
mk={"stone":("s","#555555","Quarry rock"),"woods":("^","#1d5a2a","Woods"),"clay":("D","#a2452c","Clay"),"vines":("v","#6a2c91","Vines"),"lemons":("o","#f5e23a","Lemons"),"olives":("o","#6b7a2a","Olives"),"shellfish":("p","#ffffff","Shellfish"),"fibre":("X","#c9b27a","Fibre")}
for r in cfg["resources"]:
    if r["kind"] in mk:
        s,c,_=mk[r["kind"]]; ax.plot(*r["at"],s,color=c,ms=9,mec="k",mew=.8,zorder=7)
for s in springs: ax.plot(s[0],s[1],"o",color="#2aa7ff",ms=7,mec="k",mew=.8,zorder=7)
for key,col in((K[0],"#1b3fa8"),(K[1],"#7a1fa2")):
    p=cfg["sites"][key]; ax.plot(*p["at"],"*",color=col,ms=24,mec="white",mew=1.3,zorder=8)
    ax.annotate(p["town_name"],p["at"],xytext=(14,-4),textcoords="offset points",fontsize=12,fontweight="bold",color="k",bbox=dict(fc="white",ec="none",alpha=.8,pad=1.5),zorder=9)
x0,x1=np.where(land.any(0))[0][[0,-1]]-half; z0,z1=np.where(land.any(1))[0][[0,-1]]-half
ax.set_xlim(x0-25,x1+25); ax.set_ylim(z1+20,z0-20)
ax.plot([x0,x0+50],[z1+14,z1+14],"k",lw=3); ax.text(x0+25,z1+11,"50 m",ha="center",fontsize=10)
ax.annotate("N",(x0-10,z0+18),xytext=(x0-10,z0+40),ha="center",fontsize=13,fontweight="bold",arrowprops=dict(arrowstyle="->",lw=2))
leg=[Patch(fc="#5fb463",label="Green: cart road can run any way"),Patch(fc="#f0b63c",label="Amber: only across the slope"),Patch(fc="#cf4a3c",label="Red: too steep for a cart road"),
 Line2D([],[],color="#111",lw=2.5,label="Best road between the towns"),Line2D([],[],color="#b00020",lw=2.5,label="...where it breaks the limit"),
 Line2D([],[],color="#1b3fa8",ls="--",lw=1.6,label="Edge of where carts from either town can get"),
 Line2D([],[],marker="o",color="#2aa7ff",mec="k",ls="",label="Spring")]+[Line2D([],[],marker=s,color=c,mec="k",ls="",label=l) for s,c,l in mk.values()]
ax.legend(handles=leg,loc="center left",bbox_to_anchor=(1.01,0.5),fontsize=10,framealpha=.95)
ax.set_title(cfg["name"]+": where a cart road could run\n(limit: 1 m up per 5 m along; thin lines are 10 m height steps)",fontsize=13)
ax.set_xticks([]);ax.set_yticks([])
fig.savefig(W+cfg["name"].split(" (")[0]+" cart road map.png",bbox_inches="tight")
