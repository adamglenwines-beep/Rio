"""steer_look.py [boat] [name]: the helmsman at nine angles, from four sides, bare"""
import sys;arg=sys.argv[1:];sys.argv=['x']
from moves import *
import film,boats
m=boats.mover('tiller',arg[0] if arg else 'tartana');b=Bare(m.f.B);sc=[film.Scene(c) for c in('tf','ts','tb','tt')];fr=[]
for a in(-25,-12.5,0,12.5,25):
    (q,off),o=m.pose(a);print(a,{k:round(float(v),3) for k,v in o['miss'].items() if v>.002},'wrist',round(float(o['bend']),0));X=b(q,off);col=[]
    for s in sc: s.start();boats.scenery(s,'tiller',m,a);s.tris(X,b.T,b.C);col.append(s.I.copy())
    fr.append(np.vstack(col))
film.sheet(f"{shop.O}{arg[1] if len(arg)>1 else 'st'}.jpg",fr,5,.62)
