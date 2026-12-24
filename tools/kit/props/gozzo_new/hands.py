import sys;sys.path.insert(0,'/home/claude/g')
from view import *
import row;from row import *
import gozzo
start(620,520,10);W='/home/claude/w/'
Ms=mat('man',*[W+'man_'+x+'.png' for x in('albedo','rough','normal')]);wood=bpy.data.materials.new('w');wood.use_nodes=True;wood.node_tree.nodes['Principled BSDF'].inputs[0].default_value=(.32,.21,.12,1)
D=pickle.load(open(W+'man_low.pkl','rb'))['L'];gozzo.parts.clear();oar=gozzo.oar(LEN);ov=np.array(oar.V);ot=[[f[0],f[i],f[i+1]] for f in oar.F for i in range(1,len(f)-1)]
ps=Poser('man');ph=[float(x) for x in sys.argv[1].split(',')];P_=[]
for q,t in enumerate(ph):
    for o in list(bpy.data.objects):
        if o.type=='MESH': bpy.data.objects.remove(o)
    L=rower(ps,t);full=ps.full();hp=ps.pos();print(t,'bend %.0f twist %.0f'%ps.last)
    for g in D:
        w=g['W']/g['W'].sum(1,keepdims=True);X=ps.B.skin(full,g['V'],w);X=(TURN@X.T).T+SEAT;T=[];U=[];k=0
        for f in g['F']:
            for i in range(1,len(f)-1): T.append([f[0],f[i],f[i+1]]);U.append([g['uv'][k],g['uv'][k+i],g['uv'][k+i+1]])
            k+=len(f)
        mesh(g['name'],X,T,U,Ms,None)
    for st,d,sd in L:
        x=d;y=unit(np.cross([0,0,1.],x));z=np.cross(x,y);R=np.stack([x,z,-y],1);mesh('oar',(R@ov.T).T+st,ot,np.zeros((len(ot),3,2)),wood)
    c=TURN@hp['hand_l']+SEAT;c=c+np.array([0,.07,-.02])
    if len(sys.argv)>2 and sys.argv[2]=='body': P_+=[shot(f'/tmp/h{q}a.png',(1.5,2.0,1.35),(0,.3,.75),50),shot(f'/tmp/h{q}b.png',(-2.2,.45,.95),(0,.35,.72),50)]
    else: P_+=[shot(f'/tmp/h{q}a.png',c+[-.10,.62,.26],c,60),shot(f'/tmp/h{q}b.png',c+[.55,.12,.16],c,60),shot(f'/tmp/h{q}c.png',c+[-.12,.38,-.42],c,60),shot(f'/tmp/h{q}d.png',c+[.05,-.15,.62],c,60)]
sheet(P_,'/tmp/h.jpg',2)
