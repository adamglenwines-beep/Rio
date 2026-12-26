"""look_toss.py from to fps cols scale cams: a quick film and rows of pictures of the toss, bare figure, without a game"""
from throw import *
import film
film.CAMS.update(b2=((-4.6,-5.6,2.3),(0,-2.35,.62),22,300,330),t3=((2.6,-4.9,2.3),(0,-2.5,.7),24,300,330),t2=((3.2,-4.6,3.6),(0,-2.45,.5),26,300,330),si=((5.6,-5.6,1.7),(0,-2.2,.55),34,440,360),ba=((-5.2,-5.4,1.9),(0,-2.2,.55),34,440,360),fr=((.9,-7.6,1.6),(0,-2.2,.6),34,360,360),to=((.01,-2.2,9),(0,-2.2,.3),26,300,360),lo=((4.4,-.6,1.5),(0,-1.9,.45),40,440,360))
if __name__=='__main__':
    t0,t1,fps=map(float,sys.argv[1:4]);cols=int(sys.argv[4]);sc=float(sys.argv[5]);A=throw();b=Bare(A.f.B);V,T,C=film.boat();S=[film.Scene(c,(215,205,190)) for c in sys.argv[6].split(',')];fr=[];mi={};H=[]
    for t in np.arange(t0,t1+1e-6,1/fps):
        (q,o),k=A.pose(t);X=b(q,o);row=[];h=k['hold']
        for n,v in k['miss'].items():
            if v>.01: mi.setdefault(n,[]).append((round(float(t),2),round(float(v),3)))
        L=[]
        if M['ready']<t<M['go']: L=[np.array([h['r'][0]+[0,0,0],h['r'][0]+[0,-.02,-.4]])]
        elif M['grip']<=t<M['turn2']: L=[np.array([h['l'][0],LEAD]),np.array([h['r'][0],LEAD]),np.array([LEAD,LEAD+[0,-3,.2]])]
        for c in S:
            c.start();c.tris(V,T,C);c.tris(X,b.T,b.C)
            for l in L: c.lines(l,[[0,1]],(40,70,110),1.4)
            c.text('%.2f'%t);row.append(c.I.copy())
        fr.append(np.hstack(row))
    for k,v in sorted(mi.items()): print('out of reach',k,'worst',max(x[1] for x in v),v[:8],len(v))
    O='/tmp/claude-0/s/327723596098/scratchpad/t5/out/';film.mp4(O+'toss.mp4',fr,fps);film.sheet(O+'toss.jpg',fr,cols,sc)
