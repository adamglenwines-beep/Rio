"""ways_look.py [dressed] [fps]: the four ways as rows of pictures, seen from port and from above, with hatch, tiller and rail (T3-net)"""
import sys;arg=sys.argv[1:];sys.argv=['x']
from moves import *
import film,boats
WHICH=[a for a in arg if '_' in a];ROW=[];n=int(next((a for a in arg if a.isdigit()),12));dr='dressed' in arg
for w in (WHICH or boats.WAYS):
    m=boats.mover(w,'tartana');b=Bare(m.f.B);X=np.load(shop.O+f'{w}_tartana.npz') if dr else None;o=m.o;mi={};row=[]
    c=(.2,2.9,1.2) if 'tiller' in w else (.7,.6,1.2)
    cams=[film.Cam((c[0]+3.6,c[1]-2.2,2.6),c,34 if 'tiller' in w else 28,300,300),film.Cam((c[0]+.01,c[1]+.3,7.5),c,24,300,300)];S=[film.Scene(k) for k in cams]
    for t in np.arange(0,m.END+1e-6,1/24 if not WHICH else .5):
        (q,off),x=m.pose(t)
        for k,v in x['miss'].items():
            if v>.004: mi.setdefault(k,[]).append((round(float(t),2),round(float(v),3)))
    print(w,'%.2f s, %d frames, out of reach:'%(m.END,m.NF),{k:(max(z[1] for z in v),v[0][0],v[-1][0]) for k,v in mi.items()})
    for t in np.linspace(0,m.END,n):
        (q,off),x=m.pose(t);V=(X['X'][int(round(t*FPS))] if dr else b(q,off))+o;im=[]
        for s in S:
            s.start();s.tris(*boats.box((-1.45,-.9,.3),(1.45,5.2,.40)),(110,140,160));s.tris(*boats.box((-.55,.45,.40),(.55,1.65,.816)),(100,150,190));s.tris(*boats.stick((0,4.997,1.386),(0,3.80,1.40),.03),boats.WOOD);s.tris(*boats.box((-1.0,3.6,.95),(-.45,4.6,1.016)),boats.WOOD)
            s.tris(*boats.stick((.46,-.45,1.287),(.1,-.87,7.3),.014),(170,200,215));s.tris(*boats.box((1.47,.0,.4),(1.52,4.,.87)),boats.WOOD) if s is S[1] else 0
            if dr:
                vc=np.zeros((len(b.V),3))
                for T_,C_ in zip(b.T,b.C): vc[T_]=C_
                s.tris(V,X['T'],vc[X['T'][:,0]])
            else: s.tris(V,b.T,b.C)
            s.text('%.2f'%t);im.append(s.I.copy())
        row.append(np.vstack(im))
    ROW+=row
film.sheet(shop.O+'ways.jpg',ROW,n,.45)
