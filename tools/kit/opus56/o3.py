from o1 import *
from mathutils import Euler
import json
CARD=json.load(open('tex/cards.json'))
def load_():
    bpy.ops.wm.open_mainfile(filepath=os.path.abspath('furn.blend'))
    for o in list(bpy.data.objects):
        if o.type!='MESH' or o.name=='ground':bpy.data.objects.remove(o)
        else:o.location=(0,0,0)
    g=lambda n:[o for o in bpy.data.objects if o.name==n or o.name.startswith(n+'.')][0]
    wm=g('Table').data.materials[0];wm.name='OsteriaWood'
    for m in bpy.data.materials:
        for x in m.node_tree.nodes if m.node_tree else []:
            if x.type=='TEX_IMAGE' and x.image:   # back to the files on disk, so the finished models share them
                x.image.filepath=os.path.abspath('tex/'+os.path.basename(x.image.filepath.replace('\\','/')))
    m=bpy.data.materials.new('VineCards');m.use_nodes=True;t=m.node_tree;x=t.nodes.new('ShaderNodeTexImage');x.image=img('tex/VineCards.png');q=t.nodes.new('ShaderNodeMath');q.operation='GREATER_THAN';q.inputs[1].default_value=.5;p=t.nodes['Principled BSDF'];p.inputs['Roughness'].default_value=.75;t.links.new(x.outputs[0],p.inputs['Base Color']);t.links.new(x.outputs[1],q.inputs[0]);t.links.new(q.outputs[0],p.inputs['Alpha']);m.use_backface_culling=False
    return g,wm,m
def loose(o,box):
    """one stick out of a finished piece, by where it stands"""
    ks={p.index for p in o.data.polygons if all(box[0][k]<=p.center[k]<=box[1][k] for k in range(3))};return split(o,'stick',ks)
class Kit:
    def __init__(s,rng):
        s.g,s.wm,s.cm=load_();s.r=rng;sh=s.g('Shed');s.shed=sh
        st=[]
        for sx in(-1,1):
            q=loose(sh,((sx*.86-.06,-.56,-.01),(sx*.86+.06,-.44,1.63)));act(q);bm=bmesh.new();bm.from_mesh(q.data);vs=sorted({v for v in bm.verts},key=lambda v:v.index);
            # keep only the post itself
            isl=[];seen=set()
            for v in bm.verts:
                if v in seen:continue
                st_=[v];c=set()
                while st_:
                    w=st_.pop()
                    if w in c:continue
                    c.add(w);st_+=[e.other_vert(w) for e in w.link_edges]
                seen|=c;isl.append(c)
            best=max(isl,key=lambda c:max(v.co.z for v in c)-min(v.co.z for v in c));bmesh.ops.delete(bm,geom=[v for v in bm.verts if v not in best],context='VERTS');bm.to_mesh(q.data);bm.free()
            z=[v.co.z for v in q.data.vertices];cx=sum(v.co.x for v in q.data.vertices)/len(q.data.vertices);cy=sum(v.co.y for v in q.data.vertices)/len(q.data.vertices);q.data.transform(Matrix.Diagonal((1/.095,1/.095,1/(max(z)-min(z)),1))@Matrix.Translation((-cx,-cy,-min(z))));st.append(q)
        s.st=st;s.logs=[s.g('Log%d'%i) for i in range(3)];s.tl=[s.g('Tile%d'%i) for i in range(2)];s.out=[]
        for l in s.logs:l.data.transform(Matrix.Translation((0,-.42,-.5)));   # along -y, length .8
        for l in s.tl:l.data.transform(Matrix.Translation((0,0,-.5)))
    def tint(s,o,t):
        ca=o.data.color_attributes.new('Col','FLOAT_COLOR','CORNER');ca.data.foreach_set('color',np.tile([*t,1],len(ca.data)).astype(np.float32));s.out.append(o);return o
    def stick(s,p,q,w,h=None,turn=0):
        p,q=Vector(p),Vector(q);d=q-p;o=dup(s.r.choice(s.st));o.data.transform(Matrix.Translation(p)@d.to_track_quat('Z','Y').to_matrix().to_4x4()@Matrix.Rotation(turn+s.r.randrange(2)*math.pi,4,'Z')@Matrix.Diagonal((w,h or w,d.length,1)));t=s.r.uniform(.82,1.);return s.tint(o,(t,t*.98,t*.95))
    def piece(s,o,m,t=1.):
        q=dup(o);q.data.transform(m);return s.tint(q,(t,t,t))
    def card(s,nm,c,right,down,w,h,sag=0,n=2,tint=1.):
        """a leaf picture: c = middle of its top edge, hanging along `down`"""
        r=CARD[nm];c,right,down=Vector(c),Vector(right).normalized(),Vector(down).normalized();nr=right.cross(down);vs=[];uv=[];fs=[]
        for i in range(n+1):
            for j in range(3):vs.append(c+right*((j/2-.5)*w)+down*(h*i/n)+nr*(sag*(1-(j-1)**2)*.6+sag*math.sin(i/n*math.pi)*.7))
        for i in range(n):
            for j in range(2):
                a=i*3+j;f=(a,a+1,a+4,a+3);fs.append(f)
                for k in f:u=(k%3)/2;v=(k//3)/n;uv.append((r[0]+(r[2]-r[0])*(.01+.98*u),r[3]-(r[3]-r[1])*(.008+.984*v)))
        o=mk('card',vs,fs,uv);setm(o,s.cm);t=tint*s.r.uniform(.82,1.05);return s.tint(o,(min(1,t*s.r.uniform(.93,1.05)),min(1,t),min(1,t*.95)))
    def cross(s,nm,c,w,h,rot=0,n=1):
        for a in(rot,rot+math.pi/2):s.card(nm,c,(math.cos(a),math.sin(a),0),(0,0,-1),w,h,0,n)
    def done(s,name,dist=.35,lo=.34):
        for o in s.out:o.data.uv_layers[0].name='UVMap'
        cards=[o for o in s.out if o.data.materials[0]==s.cm];wood_=[o for o in s.out if o.data.materials[0]!=s.cm]
        W=join(wood_,name);W['tinted']=True
        for o in cards:o.hide_render=True
        vao([W],dist,lo)
        if cards:
            C=join(cards,name+'_leaves');C.hide_render=False;W=join([W,C],name)
        W.name=name;W.data.name=name;s.out=[];return W
def tiles(K,x0,x1,p0,p1,pitch=.185,step=.335):
    """overlapping half-round tiles between an eave line (p0: y,z) and a top line (p1)"""
    a,b=Vector((0,*p0)),Vector((0,*p1));L=(b-a).length;d=(b-a)/L;rows=max(1,round((L-.08)/step));step=(L-.08)/rows;cols=max(1,round((x1-x0)/pitch));pitch=(x1-x0)/cols;nr=Vector((1,0,0)).cross(d)
    if nr.z<0:nr=-nr
    base=Matrix(((1,0,0,0),(0,d.y,nr.y,0),(0,d.z,nr.z,0),(0,0,0,1)))
    r=K.r
    for i in range(rows):
        for j in range(cols):
            c=a+d*(step*(i+.5)+.06)+Vector((x0+pitch*(j+.5),0,0))+nr*(.030+r.uniform(-.004,.006))
            t=r.uniform(.70,1.0);k=(t,t*r.uniform(.88,1.),t*r.uniform(.80,1.))
            q=dup(r.choice(K.tl));q.data.transform(Matrix.Translation(c)@base@Matrix.Rotation(math.radians(r.gauss(0,1.6)),4,'Z')@Matrix.Rotation(math.radians(3.2),4,'X')@Matrix.Diagonal((pitch/.196,1,1,1)));K.tint(q,k)
def shed():
    reset();K=Kit(random.Random(5));r=K.r
    K.tint(dup(K.shed),(1,1,1))
    # logs, laid ends out
    y=-.38;z=.10;row=0
    while z<1.30:
        x=-.74+(.06 if row%2 else 0)
        while x<.76:
            i=r.randrange(3);R=(.062,.050,.070)[i];top=1.42-.12*abs(x)
            if z<top-r.uniform(0,.12):K.piece(K.logs[i],Matrix.Translation((x,y+r.uniform(-.05,.04),z+r.uniform(-.008,.008)))@Matrix.Rotation(r.uniform(0,6),4,'Y')@Matrix.Rotation(r.gauss(0,.02),4,'Z')@Matrix.Diagonal((1,-.95,1,1)),r.uniform(.72,1.));K.out[-1].data.flip_normals()
            x+=.121
        z+=.108;row+=1
    o=K.out[-1]
    under=K.stick((0,-.64,1.735),(0,.58,2.125),1.96,.018);
    tiles(K,-1.02,1.02,(-.72,1.715),(.62,2.215))
    W=K.done('Woodshed',.12,.45);fixlogs(W);return W
def fixlogs(o):pass
def pergola(W=3.2,D=2.2,name='Pergola'):
    reset();K=Kit(random.Random(11));r=K.r;H=2.42
    yb,yf=-.22,-D
    P={}
    for sx in(-1,1):
        for y in(yb,yf):
            b=Vector((sx*W/2+r.uniform(-.01,.01),y,0));t=Vector((sx*W/2+r.uniform(-.02,.02),y+r.uniform(-.015,.015),H));K.stick(b,t,.115);P[sx,y]=(b,t)
    for y in(yb,yf):
        K.stick((-W/2-.32,y,H+.05),(W/2+.32,y,H+.05),.10,.13,math.pi/2*0)
        for sx in(-1,1):K.stick((sx*W/2,y,H-.52),(sx*(W/2-.48),y,H),.07)
    n=7
    for i in range(n):x=-W/2-.12+(W+.24)*i/(n-1);K.stick((x+r.uniform(-.02,.02),yb+.12,H+.155),(x+r.uniform(-.02,.02),yf-.36,H+.150),.065,.085)
    for sx in(-1,1):K.stick((sx*W/2,yf,H-.50),(sx*W/2,yf+.46,H),.065)
    # the vine itself: twisting stems up two posts and along the top
    def stem(pts,R):
        pts=[Vector(p) for p in pts]
        for i,(p,q) in enumerate(zip(pts,pts[1:])):
            d=q-p;R_=R*(1-.55*i/len(pts));o=dup(K.logs[1]);o.data.transform(Matrix.Translation(p-d*.06)@d.to_track_quat('Y','Z').to_matrix().to_4x4()@Matrix.Diagonal((R_/.05,-d.length*1.12/.8,R_/.05,1)));o.data.flip_normals();K.tint(o,(.72,.66,.60))
    for sx,y in((-1,yf),(1,yf),(1,yb)):
        b=P[sx,y][0];stem([b+Vector((.10*math.cos(a*1.0+sx),.10*math.sin(a*1.0+sx),z)) for a,z in zip(np.linspace(0,8.5,11),np.linspace(0,H+.12,11))]+[(sx*W/2*(1-.35*k),y+.12*math.sin(k*2)+(.25*k if y<-1 else -.25*k),H+.23) for k in(1,2,3)],.032)
    # leaves: a full roof, thinner in the middle so light comes through
    nx=int(W/.50)+1;ny=5
    for i in range(nx):
        for j in range(ny):
            x=-W/2-.10+(W+.2)*i/(nx-1)+r.uniform(-.12,.12);y=yb-.02+(yf-.30-yb)*j/(ny-1)+r.uniform(-.1,.1);z=H+.25+r.uniform(-.02,.09);a=r.uniform(0,6.28)
            e=Euler((r.gauss(0,.17),r.gauss(0,.17),a));R_=e.to_matrix();s=r.uniform(.86,1.08);rt=R_@Vector((1,0,0));dn=R_@Vector((0,-1,0));K.card('vineA' if r.random()<.72 else 'vineB',Vector((x,y,z))-dn*s/2,rt,dn,s,s,.10,2)
    # hanging edges and climbing leaves
    for i in range(int(W/.36)):
        x=-W/2-.15+(W+.3)*(i+.5)/int(W/.36)+r.uniform(-.08,.08);h=r.uniform(.42,.80)*(1.15 if abs(x)>W/2-.35 else .72);K.card('strand',(x,yf-.30+r.uniform(-.06,.06),H+.27),(1,r.uniform(-.5,.5),0),(r.uniform(-.08,.08),-.10,-1),h*.56,h,.05,2)
    for sx in(-1,1):
        for k in range(4):y=yb-.15+(yf-yb)*(k+.4)/4;h=r.uniform(.35,.6);K.card('strand',(sx*(W/2+.20),y,H+.26),(r.uniform(-.4,.4),1,0),(sx*.12,0,-1),h*.56,h,.05,2)
    for sx,y in((-1,yf),(1,yf),(1,yb)):
        for k in range(4):
            a=r.uniform(0,6.28);z=H-.05-k*.50;K.card('strand',(sx*W/2+.085*math.cos(a),y+.085*math.sin(a),z),(-math.sin(a),math.cos(a),0),(math.cos(a)*.12,math.sin(a)*.12,-1),.36,.66,.06,2)
    for i in range(9):K.cross('grapes',(r.uniform(-W/2+.2,W/2-.2),r.uniform(yf+.1,yb-.3),H+.10),.15,.30,r.uniform(0,3))
    for x,nm in((-W/2+.42,'herb'),(-W/2+.66,'chilli'),(W/2-.66,'garlic'),(W/2-.42,'chilli')):K.cross(nm,(x,yf,H-.01),.24,.77,.4)
    return K.done(name,.5,.42)
def strings():
    reset();K=Kit(random.Random(3));K.stick((-.52,-.13,2.24),(.52,-.13,2.24),.030)
    for sx in(-1,1):K.stick((sx*.44,0,2.24),(sx*.44,-.15,2.24),.032)
    for x,n in((-.36,'chilli'),(-.12,'onion'),(.12,'garlic'),(.36,'herb')):K.cross(n,(x,-.13,2.25),.25,.80,.55)
    return K.done('Strings',.2,.5)
def exp1(o,path,name=None):
    for q in list(bpy.data.objects):
        if q!=o:bpy.data.objects.remove(q)
    if name:o.name=name
    finish([o],path)
def rest():
    """the furniture, out of the shared bake"""
    reset();g,wm,cm=load_();rng=random.Random(9)
    for m in bpy.data.materials:
        if m.name.startswith('BarrelOak'):bo=m
    S={'Table':g('Table'),'BarrelTable':g('BarrelTable')}
    for n,f in(('Table','osteria_table'),('BarrelTable','osteria_barrel')):q=dup(S[n]);q.name=f;q.data.name=f;finish([q],OUT+f+'.glb');bpy.data.objects.remove(q)
    bs=[o for o in bpy.data.objects if len(o.data.materials) and o.data.materials[0].name.startswith('BarrelOak') and o.name.startswith('Barrel') and not o.name.startswith('BarrelTable')];print('bars',[(b.name,tris(b)) for b in bs])
    sh=g('Shed');bl=split(sh,'cr',{p.index for p in sh.data.polygons if p.center.z<.092 and -.40<p.center.y<.38 and abs(p.center.x)<.83});act(bl);bl.data.transform(Matrix.Translation((-.17,.52,-.002))@Matrix.Diagonal((.70,.72,.80,1)));bl.data.transform(Matrix.Translation((0,-.36,0)))
    zmin=min(v.co.z for b in bs for v in b.data.vertices)
    B=join(bs+[bl],'Barrels_mesh')
    c=B.data.vertices;ys=[v.co.y for v in c];print('barrels y',min(ys),max(ys))
    lamp=g('Lamp');gl=bpy.data.materials.new('BldLampGlass');gl.use_nodes=True;p=gl.node_tree.nodes['Principled BSDF'];p.inputs['Base Color'].default_value=(.95,.72,.36,1);p.inputs['Emission Color'].default_value=(1,.62,.25,1);p.inputs['Emission Strength'].default_value=1.2;p.inputs['Roughness'].default_value=.3
    q=mk('gl',[(x*.043,-.325+y*.043,2.288) for x,y in((-1,-1),(1,-1),(1,1),(-1,1))]+[(x*.062,-.325+y*.062,2.452) for x,y in((-1,-1),(1,-1),(1,1),(-1,1))],[(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],[(0,0)]*16,smooth=False);setm(q,gl);lamp=join([lamp,q],'Lamp_mesh')
    R=[]
    for n,o in(('Barrels',B),('Chalkboard',g('Chalkboard')),('Crate',g('Crate')),('Demijohns',g('Demijohns')),('Lamp',lamp)):
        o.name=n+'_mesh';o.data.name=n+'_mesh';R.append(empty(n,[o]))
    for q in list(bpy.data.objects):
        if q.type=='MESH' and q.parent is None:bpy.data.objects.remove(q)
    finish(R,OUT+'osteria_extras.glb')
if __name__=='__main__':
    for w in sys.argv[1:] or('rest','shed','pergola','strings'):
        print('##',w)
        if w=='rest':rest()
        elif w=='shed':exp1(shed(),OUT+'osteria_woodshed.glb','osteria_woodshed')
        elif w=='pergola':exp1(pergola(),OUT+'osteria_pergola.glb','osteria_pergola')
        elif w=='strings':exp1(strings(),OUT+'osteria_strings.glb','osteria_strings')
