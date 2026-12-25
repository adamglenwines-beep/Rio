"""stroll.py (P2, 26 Dec 2026): how the two walk off with the fish, for the same points as the dressed movements: $OUT/<kind>_walk.npz with "carry" (a walk with a crate in the arms, 16 moments and the first again),
"stand" (standing with it), "stroll" / "rest" (nothing in the arms) and, the man, "crank": one turn of the winch at the top of a boat ramp (16 moments; the drum is on his left). No cloth is worked out: the walk of kit/people is made without it too (tools/kit/people/new/frames.py). Then pack.py and tools/bake_haul.gd."""
from moves import *
import see,sys,xp
AN=xp.AN if hasattr(xp,'AN') else AN
OUT=os.environ.get('OUT','/tmp/claude-0/s/327723596098/scratchpad/p2/bake/');NF=16;nw=len(AN['walk_R'])
AT=np.array([.065,-.62,-.565]);POLE=np.array([.35,.55,-1.])                                      # tools/kit/people/new/holds.py "front": the hand from the shoulder, in lengths of the arm
def easy(kind,Q,still):
    for s,sg in(('l',1),('r',-1)):
        for b in BN:
            if b.endswith('_'+s) and any(k in b for k in('index','middle','ring','pinky')): U,_,Vt=np.linalg.svd(Q[b]*.52+Q['hand_'+s]*.48);Q[b]=U@Vt
        A=axr([0,1,0],sg*R(7.))
        for b in BN:
            if b.endswith('_'+s) and any(k in b for k in('upperarm','lowerarm','hand','index','middle','ring','pinky','thumb')): Q[b]=A@Q[b]
        if still:
            for k in('thigh','calf'): Q[f'{k}_{s}']=axr([0,1,0],sg*R(5.))@Q[f'{k}_{s}']
def one(kind,anim,f,load):
    F=Man(kind);B=F.B;got={}
    B.pose(anim,f,lambda Q:(easy(kind,Q,anim=='idle'),got.update({b:Q[b].copy() for b in BN})))
    F.Q=got;F.off=np.zeros(3);F.follow() if False else None;P=F.pos();F.C=F.Q['spine_03'];F.O=(P['upperarm_l']+P['upperarm_r'])/2;F.shr={q:P['upperarm_'+q].copy() for q in 'lr'};hands=[]
    for q,sg in(('l',1),('r',-1)):
        J=F.J;ln=np.linalg.norm(J['lowerarm_'+q]-J['upperarm_'+q])+np.linalg.norm(J['hand_'+q]-J['lowerarm_'+q])
        if load: F.hand(q,F.pos()['upperarm_'+q]+F.C@(AT*[sg,1,1]*ln),F.C@np.array([0,-1,.2]),.6);hands.append(F.held.copy())
        else: hands.append(F.pos()['hand_'+q])
    return F,F.snap(),np.array(hands)
CR=json.load(open(os.environ.get('HAUL','/home/user/wt/haul/')+'godot/data/beach_haul.json'))['winch'];AX=np.array([0.,-CR['before'],CR['axle']]);ARM=CR['arm']
def crank():
    """he stands with his feet apart, one before the other, and turns: over the top away from him, back towards him underneath; his weight goes with it"""
    B=Body()
    for i in range(-8,25):
        a=2*np.pi*i/NF;f,d=np.sin(a),-np.cos(a);B.put(i/NF,hip=(-.02,.13-.075*f,.865-.035*d),yaw=-3,lean=9+6*f+5*d,tilt=13+5*f+5*d,side=0.,sside=0.,tw=-4.,look=(-.5,-6.,.2))
    grip=lambda x:lambda t:AX+[x,-ARM*np.sin(2*np.pi*t),ARM*np.cos(2*np.pi*t)]
    A=Act('man',B,{'l':Step3((.13,-.20,0),6,[]),'r':Step3((-.17,.27,0),-22,[])},{q:[(-9,'w',grip(x),(1.,0.,0.) if q=='r' else (-1.,0.,0.),.0)] for q,x in(('l',.115),('r',-.115))},heel={'r':[(-1,14.),(0.,10.),(.25,26.),(.5,18.),(.75,6.),(1.,10.),(1.25,26.),(2,14.)]});A.t0,A.t1=-.5,1.5;A.settle()
    X=[];HH=[]
    for i in range(NF): (q,off),o=A.pose(i/NF);body=Bare(A.f.B) if i==0 else body;X.append(body(q,off));HH.append([o['hold']['l'][0],o['hold']['r'][0]]);print(i,'hands miss',{k:round(v*100,1) for k,v in o['miss'].items() if v>.01})
    return np.array(X),np.array(HH)
for kind in(sys.argv[1:] or ['man','boy']):
    k=K if kind=='boy' else 1.;out={};stride=0
    for name,anim,load in(('carry','walk',True),('stand','idle',True))+(('stroll','walk',False),('rest','idle',False)):
        n=NF if anim=='walk' else 1;X=[];HH=[];ft=[]
        for i in range(n):
            F,(q,off),h=one(kind,anim,i*nw/NF,load);body=(Bare if kind=='man' else see.Boy)(F.B) if i==0 and name=='carry' else body;X.append(body(q,off));HH.append(h);ft.append(F.pos()['foot_l'][1])
        X=np.array(X);HH=np.array(HH);low=X[:,:,2].min();X[:,:,2]-=low;HH[:,:,2]-=low
        if name=='carry': stride=2*np.ptp(ft)*k
        X=np.concatenate([X,X[:1]])*k;HH=np.concatenate([HH,HH[:1]])*k;out[name]=X.astype(np.float32);out[name+'_h']=HH.astype(np.float32);print(kind,name,X.shape,'lowest %.3f'%low,'tall %.2f'%X[0][:,2].max(),'hands',np.round(HH[0],2).tolist())
    if kind=='man': X,HH=crank();X=np.concatenate([X,X[:1]]);out['crank']=X.astype(np.float32);out['crank_h']=np.concatenate([HH,HH[:1]]).astype(np.float32);print('crank lowest',X[:,:,2].min(),'tall',X[:,:,2].max())
    np.savez(OUT+kind+'_walk.npz',stride=stride,**out);print(kind,'stride %.3f'%stride)
    if kind=='boy' or len(sys.argv)<2 or True:
        import film;film.CAMS['wk']=((2.2,-2.6,1.5),(0,0,.75),36,300,360);S=film.Scene('wk',(215,205,190));fr=[]
        for x in [out['carry'][i] for i in(0,3,6,9,12)]+[out['stand'][0]]+[out['stroll'][2],out['rest'][0]]+([out['crank'][i] for i in range(0,16,2)] if kind=='man' else []): S.start();S.tris(x.astype(float),body.T,body.C);fr.append(S.I.copy())
        film.sheet(f'/tmp/claude-0/s/327723596098/scratchpad/p2/out/walk_{kind}.jpg',fr,8,.5)
