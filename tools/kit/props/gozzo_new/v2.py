import sys;sys.path.insert(0,'/home/claude/g')
from view import *
from gozzo import build,oar,parts
def people(S=None):
    C=pickle.load(open(G+'crew.pkl','rb'));W='/home/claude/w/';O=[]
    for k in('man','boy'):
        f=[W+k+'_'+x+'.png' for x in('albedo','rough','normal')];M=mat(k,*f)
        for g in C[k]: O.append(mesh(k+'_'+g['name'],g['V'],g['T'],g['uv'],M,None))
    return C,O
def oars(C,M,D):
    from mathutils import Matrix
    for st,d,sd in C['oars']:
        p=D['oar'];x=np.array(d);y=np.cross([0,0,1.],x);y/=np.linalg.norm(y);z=np.cross(x,y);R=np.stack([x,z,-y],1);o=mesh('oar%d'%sd,(R@p['V'].T).T+st,p['T'],p['uv'],M[0])
if __name__=='__main__':
    sm=int(sys.argv[2]) if len(sys.argv)>2 else 10;start(760,560,sm)
    if sys.argv[1]=='clay':
        build();oar();from gozzo import parts as PP;m=bpy.data.materials.new('c');m.use_nodes=True;m.node_tree.nodes['Principled BSDF'].inputs[0].default_value=(.35,.28,.2,1);D={}
        for p in PP:
            me=bpy.data.meshes.new(p.name);me.from_pydata([tuple(v) for v in p.V],[],p.F)
            if p.name=='oar': D['oar']=dict(V=np.array(p.V),T=np.array([[f[0],f[i],f[i+1]] for f in p.F for i in range(1,len(f)-1)]));D['oar']['uv']=np.zeros((len(D['oar']['T']),3,2));continue
            o=bpy.data.objects.new(p.name,me);bpy.context.scene.collection.objects.link(o);me.materials.append(m)
        M=[m]
    else: e,O,M,D=boat(sys.argv[3] if len(sys.argv)>3 else 'blue')
    sea();C,_=people();oars(C,M,D)
    sheet([shot('/tmp/p0.png',(5.2,6.0,3.0),(0,.4,.5),52),shot('/tmp/p1.png',(2.3,3.1,1.75),(0,.35,.75),42),shot('/tmp/p2.png',(-2.0,-1.0,1.6),(0,.9,.65),36),shot('/tmp/p3.png',(3.2,.4,1.0),(0,.6,.7),48)],'/tmp/p.jpg')
