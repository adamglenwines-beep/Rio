"""skel_more.py row|net|haul|walk OUTDIR: how every bone of the rope man lies in his other movements (O3, 28 Dec 2026), for more.py: OUTDIR/row.npz, net.npz, home1.npz .., walk.npz. As ../../props/gozzo_new/toss/skel_toss.py.
Needs the workshop (NETSHOP, see gozzo_new/net/shop.py) and HAUL = the checkout. Set OPENBLAS_NUM_THREADS=1: many small sums. The net takes some ten minutes."""
import sys,os;HERE=os.path.dirname(os.path.abspath(__file__));P_=HERE+'/../../props/gozzo_new/';os.environ.setdefault('HAUL',os.path.abspath(HERE+'/../../../..')+'/');what,OUT=sys.argv[1],sys.argv[2]+'/'
sys.path[:0]=[P_+('haul' if what=='walk' else what),P_+'net']
import shop,numpy as np
def turns(PO,B): m=[B.mats(q,B.J,o) for q,o in PO];return np.array([x[0] for x in m],np.float32),np.array([x[1] for x in m],np.float32)
def keep(n,PO,B,fps,**k): Rb,tb=turns(PO,B);np.savez(OUT+n,R=Rb,t=tb,fps=fps,**k);print(n,len(Rb),flush=True)
if what=='row':
    import row;from pose import *
    ps=Poser('man');P=[]
    for f in range(56): row.rower(ps,f/56);P.append(({b:ps.Q[b].copy() for b in BN},ps.off.copy()))
    keep('row.npz',P,ps.B,56/row.PERIOD)
if what=='net':
    from cast import *;import oars
    m=Mover();P=[]
    for i in range(NF+NO): w=OARS-(i-NF+1)/FPS;P.append(m.pose(i/FPS)[0] if i<NF else oars.pose(m.f,max(w,0.))[0])
    keep('net.npz',P,m.f.B,FPS)
if what=='haul':
    from moves import *
    for n,f,s in(('home1',home,1),('home-1',home,-1),('morn1',morn,1),('morn-1',morn,-1)): A=f('man',s);i0,i1=int(np.ceil(A.t0*FPS-1e-6)),int(A.t1*FPS+1e-6);keep(n+'.npz',[A.pose(i/FPS)[0] for i in range(i0,i1+1)],A.f.B,FPS,i0=i0)
if what=='walk':                                                             # haul/stroll.py: the walks with and without the fish, and the crank
    OW=OUT;src=open(P_+'haul/stroll.py').read();exec(src[:src.index("for kind in(sys.argv")]);o={};B=None
    for name,anim,load in(('carry','walk',True),('stand','idle',True),('stroll','walk',False),('rest','idle',False)):
        n=NF if anim=='walk' else 1;P=[]
        for i in range(n): F,p,h=one('man',anim,i*nw/NF,load);P.append(p)
        Rb,tb=turns(P,F.B);body=Bare(F.B);low=min(body(*p)[:,2].min() for p in P);tb[:,:,2]-=low;o[name+'_R'],o[name+'_t']=Rb,tb;print(name,'%.3f'%low)
    P=[];pose_=Act.pose;Act.pose=lambda s,t:(lambda r:(P.append((r[0][0],r[0][1])),r)[1])(pose_(s,t));n0=[0];settle=Act.settle
    def st(s): r=settle(s);P.clear();return r
    Act.settle=st;crank();P=P[-NF:];Rb,tb=turns(P,F.B);o['crank_R'],o['crank_t']=Rb,tb;np.savez(OW+'walk.npz',**o);print('walk.npz')
