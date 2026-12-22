from o3 import *
R='/home/claude/rio/godot/'
KP=R+'kit/props/'
MATS={ # slot: colour picture, bump picture, tint, metres one picture covers
 'BldRubble':(KP+'dockhouse/dockhouse_DockRubble_c.jpg',KP+'dockhouse/dockhouse_DockRubble_n.jpg',(1,1,1),2.4),
 'BldPlinth':(KP+'dockhouse/dockhouse_DockRubble_c.jpg',KP+'dockhouse/dockhouse_DockRubble_n.jpg',(.74,.72,.70),2.4),
 'BldStone':(KP+'harbour_tex/QuayStone_color.jpg',KP+'harbour_tex/QuayStone_normal.jpg',(.9,.79,.62),2.0),
 'BldPeelOchre':(KP+'buildings/tex/CotPeelOchre_c.jpg',KP+'buildings/tex/CotPeelOchre_n.jpg',(1,1,1),4.2),
 'BldPeelCream':(KP+'buildings/tex/CotPeelCream_c.jpg',KP+'buildings/tex/CotPeelCream_n.jpg',(1,1,1),4.2),
 'BldBrick':(KP+'buildings/tex/CotBrick_c.jpg',KP+'buildings/tex/CotBrick_n.jpg',(1,1,1),1.2),
 'BldTimber':(KP+'dockhouse/dockhouse_DockTimber_c.jpg',KP+'dockhouse/dockhouse_DockTimber_n.jpg',(1,1,1),1.2),
 'BldTimberDark':(KP+'dockhouse/dockhouse_DockTimber_c.jpg',KP+'dockhouse/dockhouse_DockTimber_n.jpg',(.5,.4,.33),1.2),
 'BldIron':(KP+'dockhouse/dockhouse_DockIron_c.jpg',KP+'dockhouse/dockhouse_DockIron_n.jpg',(1,1,1),.8),
 'BldRope':(KP+'dockhouse/dockhouse_DockRope_c.jpg',KP+'dockhouse/dockhouse_DockRope_n.jpg',(1,1,1),.3),
 'BldCoppo':(KP+'buildings/tex/CotCoppo_c.jpg',KP+'buildings/tex/BldCoppo_n.jpg',(1,1,1),1.3),
 'BldCloth':(KP+'dockhouse/dockhouse_DockSack_c.jpg',KP+'dockhouse/dockhouse_DockSack_n.jpg',(.78,.2,.14),1.),
 'BldLinen':(KP+'dockhouse/dockhouse_DockSack_c.jpg',KP+'dockhouse/dockhouse_DockSack_n.jpg',(1,1,1),1.),
 'BldDark':(None,None,(.02,.014,.01),1),'BldBronze':(None,None,(.42,.30,.13),1),
 'CrateStraw':(KP+'resources/crate_Straw_c.jpg',KP+'resources/crate_Straw_n.jpg',(1,1,1),.55),
 'Paving_Flags':(KP+'wells/tex/Paving_Flags_c.jpg',KP+'wells/tex/Paving_Flags_n.jpg',(1,1,1),3.2)}
class Bld:
    def __init__(s,seed):
        reset();s.r=random.Random(seed);s.F={};s.extra=[];s.lib={}
    def face(s,m,pts,uv,tint=(1,1,1),smooth=False):
        q=s.F.setdefault((m,smooth),([],[],[],[]));n=len(q[0]);q[0].extend(tuple(p) for p in pts);q[1].append(tuple(range(n,n+len(pts))));q[2].extend(uv);q[3].extend([tint]*len(pts) if not isinstance(tint,list) else tint)
    def grime(s,p,foot=.55,ztop=None):
        """damp and dirt at the foot, soot and runs under the eaves"""
        z=p[2];n=noise.noise(Vector((p[0]*1.3,p[1]*1.3,z*.9)));t=1-.38*max(0,1-z/foot)**1.5*(1+.6*n)+.09*n
        if ztop:t-=.16*max(0,1-(ztop-z)/.6)
        return max(.4,min(1.,t))
    def wall(s,a,b,z0,z1,m,holes=(),gable=0,out=0,cell=.62,warm=0,uo=0,foot=.55,ztop=None):
        a,b=Vector((*a,0)),Vector((*b,0));L=(b-a).length;d=(b-a)/L;nr=Vector((d.y,-d.x,0));a=a+nr*out;S=MATS[m][3];k=uo or s.r.random()*3
        def cut(lo,hi,ex):
            c=sorted({lo,hi,*[e for e in ex if lo<e<hi]});o=[]
            for x,y in zip(c,c[1:]):n=max(1,round((y-x)/cell));o+=[x+(y-x)*i/n for i in range(n)]
            return o+[hi]
        U=cut(0,L,[h[0] for h in holes]+[h[1] for h in holes]+([L/2] if gable else []));V=cut(z0,z1,[h[2] for h in holes]+[h[3] for h in holes])
        P=lambda u,z:a+d*u+Vector((0,0,z))
        def col(p):
            g=s.grime(p,foot,ztop or z1);w=noise.noise(p*.55+Vector((7,3,1)))*.5+.5 if warm else 0
            return(g,g*(1-.20*warm*w),g*(1-.16*warm*w))
        def quad(q):
            ps=[P(u,z) for u,z in q];s.face(m,ps,[(k+u/S,z/S) for u,z in q],[col(p) for p in ps])
        for u0,u1 in zip(U,U[1:]):
            for v0,v1 in zip(V,V[1:]):
                um,vm=(u0+u1)/2,(v0+v1)/2
                if any(h[0]<um<h[1] and h[2]<vm<h[3] for h in holes):continue
                quad([(u0,v0),(u1,v0),(u1,v1),(u0,v1)])
        if gable:
            g=lambda u:z1+gable*(1-abs(2*u/L-1))
            for u0,u1 in zip(U,U[1:]):
                q=[(u0,z1),(u1,z1),(u1,g(u1)),(u0,g(u0))];q=[x for i,x in enumerate(q) if not(i>1 and x[1]-z1<1e-4)];quad(q)
        return lambda u,z,o=0:P(u,z)+nr*o,d,nr
    def reveal(s,W,h,dep,m='BldStone'):
        P,d,nr=W;u0,u1,v0,v1=h;S=MATS[m][3]
        for q in([(u0,v0),(u0,v1)],[(u1,v1),(u1,v0)],[(u0,v1),(u1,v1)],[(u1,v0),(u0,v0)]):
            (a,b),(c,e)=q;l=math.hypot(c-a,e-b);s.face(m,[P(a,b),P(a,b,-dep),P(c,e,-dep),P(c,e)][::-1],[(0,0),(dep/S,0),(dep/S,l/S),(0,l/S)][::-1],(.62,.60,.57))
    def box(s,c,size,ax=(X,Y,Z),m='BldTimber',tint=None,jit=0,skip=()):
        """size runs along ax; the picture's grain follows the first axis"""
        c=Vector(c);A=[Vector(q).normalized() for q in ax];l,w,h=size;S=MATS[m][3];o=(s.r.random()*3,s.r.random()*3);t=tint or s.r.uniform(.80,1.)
        t=t if isinstance(t,tuple) else (t,t,t)
        J=[Vector((s.r.uniform(-jit,jit),s.r.uniform(-jit,jit),s.r.uniform(-jit,jit))) for _ in range(8)]
        def P(i,j,k):return c+A[0]*(i*l/2)+A[1]*(j*w/2)+A[2]*(k*h/2)+J[(i>0)*4+(j>0)*2+(k>0)]
        flip=A[0].cross(A[1]).dot(A[2])<0
        for n,(f,u,v,a_,b_) in enumerate((([(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)],l,w,0,1),([(-1,1,-1),(1,1,-1),(1,-1,-1),(-1,-1,-1)],l,w,0,1),([(-1,-1,-1),(1,-1,-1),(1,-1,1),(-1,-1,1)],l,h,0,2),([(1,1,-1),(-1,1,-1),(-1,1,1),(1,1,1)],l,h,0,2),([(1,-1,-1),(1,1,-1),(1,1,1),(1,-1,1)],w,h,1,2),([(-1,1,-1),(-1,-1,-1),(-1,-1,1),(-1,1,1)],w,h,1,2))):
            if n in skip:continue
            sz=(l,w,h);uv=[(o[0]+q[a_]*sz[a_]/2/S,o[1]+n*.37+q[b_]*sz[b_]/2/S) for q in f];ps=[P(*q) for q in f]
            if flip:ps=ps[::-1];uv=uv[::-1]
            s.face(m,ps,uv,t)
    def beam(s,p,q,w,h=None,m='BldTimberDark',up=(0,0,1)):
        p,q=Vector(p),Vector(q);d=(q-p).normalized();sd=d.cross(Vector(up)).normalized();s.box((p+q)/2,((q-p).length,w,h or w),(d,sd,sd.cross(d)),m)
    def quoins(s,x,y,sx,sy,z0,z1,h=.40,long=.56,short=.32,pr=.035):
        z=z0;i=0
        while z<z1-.12:
            hh=min(h*s.r.uniform(.88,1.12),z1-z);a,b=(long,short) if i%2 else (short,long);a*=s.r.uniform(.92,1.06);b*=s.r.uniform(.92,1.06)
            s.box((x-sx*(a/2-pr),y-sy*(b/2-pr),z+hh/2),(a,b,hh-.012),m='BldStone',tint=(lambda t:(t,t*.98,t*.95))(s.r.uniform(.72,1.)*(.8 if z<.4 else 1)),jit=.007,skip=(1,));z+=hh;i+=1
    def tile_proto(s):
        n=4
        def til(ln):
            P=[];Ro=.088
            for q in(0,1):
                y=(-.5+q)*ln;Rr=Ro-.014*q;P.append([(Rr*math.cos(a),y,Rr*.74*math.sin(a)) for a in np.linspace(0,math.pi,n+1)])
            return P
        return til
    def tiles(s,e0,e1,t0,t1,pitch=.200,step=.36,lift=.045,vary=1.):
        """half-round clay tiles, one by one, on the slope between eave e0-e1 and top t0-t1 (a hip is just a shorter top)"""
        e0,e1,t0,t1=map(Vector,(e0,e1,t0,t1));u=(e1-e0).normalized();W=(e1-e0).length;f=t0-e0;d=(f-u*f.dot(u));L=d.length;d/=L;nr=u.cross(d);nr=nr if nr.z>0 else -nr;il,ir_=f.dot(u),(t1-e0).dot(u)
        und=[e0,e1,t1,t0] if (t0-t1).length>.05 else [e0,e1,t0];uv=[((p-e0).dot(u)/1.3,(p-e0).dot(d)/1.3) for p in und];q=[p+nr*.012 for p in und]
        if (q[1]-q[0]).cross(q[2]-q[0]).z<0:q=q[::-1];uv=uv[::-1]
        s.face('BldCoppo',q,uv,(.34,.27,.24))
        q=[p-nr*.045 for p in und][::-1]
        if (q[1]-q[0]).cross(q[2]-q[0]).z>0:q=q[::-1]
        s.face('BldTimber',q,[((p-e0).dot(u)/1.2,(p-e0).dot(d)/1.2) for p in q],(.55,.5,.46))
        rows=max(1,round(L/step));st=L/rows;cols=max(1,round(W/pitch));pt=W/cols;n=4;Ln=st*1.22
        for i in range(rows):
            c=(i+.5)*st;lo=il*c/L;hi=W+(ir_-W)*c/L
            for j in range(cols):
                x=(j+.5)*pt
                if x<lo-.02 or x>hi+.02:continue
                g=s.r.random();t=s.r.uniform(.84,1.);k=(t,t*s.r.uniform(.88,1.),t*s.r.uniform(.82,1.)) if g<.86 else ((.62,.56,.46) if g<.94 else (.66,.52,.45))
                rot=s.r.gauss(0,.022)*vary;ct=e0+u*(x+s.r.uniform(-.006,.006))+d*(c-st*.5+Ln*.5-.055*(i==0)+s.r.uniform(-.012,.012))+nr*(.012+s.r.uniform(0,.008));dd=(d+u*rot-nr*.030).normalized();uu=(u-d*rot).normalized();uo=(s.r.random(),s.r.random())
                ring=[]
                for q in(0,1):
                    Rr=(.108-.016*q)*pt/.2;ring.append([ct+dd*((q-.5)*Ln)+uu*(Rr*math.cos(a))+nr*(Rr*.72*math.sin(a)+lift*.2) for a in np.linspace(0,math.pi,n+1)])
                right=uu.cross(dd).dot(nr)>0
                for a in range(n):
                    f_=[ring[0][a],ring[1][a],ring[1][a+1],ring[0][a+1]];w=[(uo[0]+a*.06,uo[1]),(uo[0]+a*.06,uo[1]+Ln/1.3),(uo[0]+a*.06+.06,uo[1]+Ln/1.3),(uo[0]+a*.06+.06,uo[1])]
                    kd=(k[0]*.80,k[1]*.76,k[2]*.74);cc=[k,kd,kd,k]
                    nn=(f_[1]-f_[0]).cross(f_[2]-f_[0])
                    if nn.dot((f_[0]+f_[2])/2-(ct-nr*.05))<0:f_=f_[::-1];w=w[::-1];cc=cc[::-1]
                    s.face('BldCoppo',f_,w,cc,True)
                # the thick front edge
                f_=ring[0]+[ring[0][b_]-(ring[0][b_]-(ct-dd*Ln*.5)).normalized()*.020 for b_ in range(n,-1,-1)]
                if i==0:
                    for a in range(n):
                        q=[f_[a],f_[a+1],f_[2*n+1-a-1],f_[2*n+1-a]]
                        if (q[1]-q[0]).cross(q[2]-q[0]).dot(dd)>0:q=q[::-1]
                        s.face('BldCoppo',q,[(0,0),(.05,0),(.05,.02),(0,.02)],(k[0]*.7,k[1]*.66,k[2]*.62))
    def ridge(s,a,b,step=.36,R=.125):
        a,b=Vector(a),Vector(b);d=(b-a);L=d.length;d/=L;u=d.cross(Vector((0,0,1))).normalized();nr=u.cross(d);n=max(1,round(L/step));st=L/n;m=5
        for i in range(n):
            t=s.r.uniform(.78,1.);k=(t,t*s.r.uniform(.86,1.),t*s.r.uniform(.8,1.));o=s.r.random();c=a+d*(st*i)+nr*(.02+s.r.uniform(0,.01));ring=[[c+d*(q*st*1.12)+u*((R-.012*q)*math.cos(g))+nr*((R-.012*q)*.8*math.sin(g)) for g in np.linspace(0,math.pi,m+1)] for q in(0,1)]
            for j in range(m):
                f_=[ring[0][j],ring[1][j],ring[1][j+1],ring[0][j+1]];w=[(o+j*.06,o),(o+j*.06,o+.3),(o+j*.06+.06,o+.3),(o+j*.06+.06,o)]
                if (f_[1]-f_[0]).cross(f_[2]-f_[0]).dot((f_[0]+f_[2])/2-c)<0:f_=f_[::-1];w=w[::-1]
                s.face('BldCoppo',f_,w,k,True)
            e=ring[0]
            if (e[1]-e[0]).cross(e[2]-e[0]).dot(d)>0:e=e[::-1]
            if i==0:s.face('BldCoppo',e,[(0,0)]*len(e),(.45,.38,.34))
    def use(s,path,node=None,keep=1.):
        """a finished piece to stand by the building"""
        if (path,node) not in s.lib:
            old=set(bpy.data.objects)
            if path.endswith('.blend'):
                with bpy.data.libraries.load(os.path.abspath(path)) as (a,b):b.objects=[n for n in a.objects if n==node or n.startswith(node+'.')][:1]
                o=[q for q in b.objects if q][0];coll().link(o);o.location=(0,0,0);bpy.context.view_layer.update()
            else:
                bpy.ops.import_scene.gltf(filepath=os.path.abspath(path));N=[q for q in bpy.data.objects if q not in old]
                if node:N=[q for q in N if q.name==node or (q.parent and q.parent.name.split('.')[0]==node)]
                M=[q for q in N if q.type=='MESH'];
                for q in M:w=q.matrix_world.copy();q.parent=None;q.matrix_world=Matrix();q.data=q.data.copy();q.data.transform(w)
                o=join(M,'lib') if len(M)>1 else M[0]
            for q in list(bpy.data.objects):
                if q not in old and q!=o:bpy.data.objects.remove(q)
            for m in o.data.materials:
                base=m.name.split('.')[0];ex=bpy.data.materials.get(base)
                if ex and ex!=m:
                    for i in range(len(o.data.materials)):
                        if o.data.materials[i]==m:o.data.materials[i]=ex
                else:m.name=base
            if keep<1:
                act(o);d=o.modifiers.new('d','DECIMATE');d.ratio=keep;bpy.ops.object.modifier_apply(modifier='d')
            o.hide_render=True;s.lib[path,node]=o
        return s.lib[path,node]
    def put(s,lib,loc,rot=0,sc=1.,tint=1.,m=None):
        o=dup(lib);o.hide_render=False;k=sc if isinstance(sc,tuple) else(sc,)*3;o.data.transform((m if m is not None else Matrix.Translation(loc)@Matrix.Rotation(math.radians(rot),4,'Z'))@Matrix.Diagonal((*k,1)))
        if k[0]*k[1]*k[2]<0:o.data.flip_normals()
        if 'Col' in o.data.color_attributes:
            ca=o.data.color_attributes['Col']
        else:ca=o.data.color_attributes.new('Col','FLOAT_COLOR','CORNER');ca.data.foreach_set('color',np.tile([tint,tint,tint,1],len(ca.data)).astype(np.float32))
        if o.data.uv_layers:o.data.uv_layers[0].name='UVMap'
        s.extra.append(o);return o
    def part(s,n,W,u,z,o=0,sx=1.,sz=1.,flip=False,swing=0):
        """a shutter, window or door from the shared sheet, set on a wall"""
        P,d,nr=W;l=s.use('parts.blend',n);p=P(u,z,o);M=Matrix(((d.x,-nr.x,0,p.x),(d.y,-nr.y,0,p.y),(0,0,1,p.z),(0,0,0,1)))
        if swing:
            h=(l.dimensions.x/2)*sx*(1 if swing>0 else -1);M=M@Matrix.Translation((h,0,0))@Matrix.Rotation(math.radians(swing),4,'Z')@Matrix.Translation((-h,0,0))
        q=s.put(l,None,m=M,sc=(-sx if flip else sx,1.,sz));return q
    def window(s,W,u,z,w=.92,h=1.22,shut=(1,1),sill=True,ajar=(0,0),dep=.13,lint=True):
        P,d,nr=W;s.reveal(W,(u-w/2,u+w/2,z,z+h),dep);s.part('Window',W,u,z,-dep+.02,w,h/1.3)
        if sill:c=P(u,z-.045,.045);s.box(c,(w+.26,.17,.085),(d,nr,Z),'BldStone',jit=.004)
        if lint:c=P(u,z+h+.085,.012);s.box(c,(w+.20,.05,.17),(d,nr,Z),'BldStone',jit=.004)
        for q,on,a in((-1,shut[0],ajar[0]),(1,shut[1],ajar[1])):
            if on:
                sw=w/2+.03;s.part('Shutter',W,u+q*(w/2+sw/2+.012),z-.02,.012,sw/.5,(h+.04)/1.3,flip=q>0,swing=0 if not a else q*-a)
    def done(s,name,ao=.9,lo=.36):
        for o in s.lib.values():o.hide_render=True
        O=[]
        for (m,sm),(v,f,uv,c) in s.F.items():
            o=mk('part_'+m,v,f,uv,sm);cp,np_,tn,S=MATS[m];mt=bpy.data.materials.get(m)
            if not mt:
                if cp:
                    mt=imat(m,cp,normal=np_,rv=.55 if m=='BldIron' else .9)
                    if tn!=(1,1,1):
                        t=mt.node_tree;p=t.nodes['Principled BSDF'];src=p.inputs['Base Color'].links[0].from_socket;x=t.nodes.new('ShaderNodeMix');x.data_type='RGBA';x.blend_type='MULTIPLY';x.inputs[0].default_value=1;t.links.new(src,x.inputs[6]);x.inputs[7].default_value=(*[q**1. for q in tn],1);t.links.new(x.outputs[2],p.inputs['Base Color'])
                else:mt=bpy.data.materials.new(m);mt.use_nodes=True;p=mt.node_tree.nodes['Principled BSDF'];p.inputs['Base Color'].default_value=(*tn,1);p.inputs['Roughness'].default_value=.9 if m=='BldDark' else .4
            setm(o,mt)
            if sm:
                act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.remove_doubles(threshold=.0005);bpy.ops.object.mode_set(mode='OBJECT')
            ca=o.data.color_attributes.new('Col','FLOAT_COLOR','CORNER');ca.data.foreach_set('color',np.c_[np.array(c,np.float32),np.ones(len(c))].astype(np.float32).ravel() if len(c)==len(ca.data) else np.ones(len(ca.data)*4,np.float32));O.append(o)
        L=[o for o in s.extra if any(m.name=='VineCards' for m in o.data.materials)];E=[o for o in s.extra if o not in L]
        W=join(O+E,name);W['tinted']=True
        for o in L:o.hide_render=True
        vao([W],ao,lo,40)
        ca=W.data.color_attributes['Col'];n=len(ca.data);c=np.empty(n*4,np.float32);ca.data.foreach_get('color',c);c=c.reshape(-1,4);mi=np.empty(len(W.data.polygons),np.int32);W.data.polygons.foreach_get('material_index',mi);lt=np.empty(len(W.data.polygons),np.int32);W.data.polygons.foreach_get('loop_total',lt)
        soft=np.array([m.name.split('.')[0] not in MATS for m in W.data.materials])[np.repeat(mi,lt)];c[soft,:3]=.62+.38*c[soft,:3]   # these pieces carry their own shading in the picture
        ca.data.foreach_set('color',c.ravel())
        for o in L:o.hide_render=False
        if L:W=join([W]+L,name)
        W.name=name;W.data.name=name
        for o in list(bpy.data.objects):
            if o!=W:bpy.data.objects.remove(o)
        print('BUILT',name,tris(W),[(round(min(v.co[k] for v in W.data.vertices),2),round(max(v.co[k] for v in W.data.vertices),2)) for k in range(3)],{m.name:sum(1 for p in W.data.polygons if p.material_index==i) for i,m in enumerate(W.data.materials)});return W
    def base(s,x0,x1,y0,y1,z=0.,m='BldPlinth'):
        for a,b in(((x0,y0),(x1,y0)),((x1,y0),(x1,y1)),((x1,y1),(x0,y1)),((x0,y1),(x0,y0))):s.wall(a,b,-1.2,z,m,out=.02,cell=1.6)
    def footing(s,a,b,holes=(),top=.62,out=.028):
        """bare stone showing where the plaster has gone, with a broken top edge"""
        a,b=Vector((*a,0)),Vector((*b,0));L=(b-a).length;d=(b-a)/L;nr=Vector((d.y,-d.x,0));n=int(L/.22);hs=[top*(1+.55*noise.noise(Vector((i*.45,a.x*3+a.y,2)))+.12*s.r.uniform(-1,1)) for i in range(n+1)];S=2.4;k=s.r.random()
        for i in range(n):
            u0,u1=L*i/n,L*(i+1)/n
            if any(h[0]-.02<(u0+u1)/2<h[1]+.02 for h in holes):continue
            q=[(u0,0),(u1,0),(u1,hs[i+1]),(u0,hs[i])];ps=[a+d*u+nr*out+Vector((0,0,z)) for u,z in q];s.face('BldRubble',ps,[(k+u/S,z/S) for u,z in q],[(g:=s.grime(p),)*3 for p in ps]);t=[ps[3],ps[2],ps[2]-nr*(out+.01),ps[3]-nr*(out+.01)];s.face('BldRubble',t,[(k+u/S,.3) for u in(u0,u1,u1,u0)],(.7,.68,.64))
    def chimney(s,x,y,z0,z1,w=.55,d=.45,m='BldBrick'):
        for a,b in(((x-w/2,y-d/2),(x+w/2,y-d/2)),((x+w/2,y-d/2),(x+w/2,y+d/2)),((x+w/2,y+d/2),(x-w/2,y+d/2)),((x-w/2,y+d/2),(x-w/2,y-d/2))):s.wall(a,b,z0,z1,m,foot=.01,cell=.8)
        s.box((x,y,z1+.03),(w+.14,d+.14,.07),m='BldStone')
        for i in(-1,1):
            for j in(-1,1):s.box((x+i*(w/2-.07),y+j*(d/2-.07),z1+.19),(.25,.11,.11),(Z,X,Y),m=m)
        s.box((x,y,z1+.335),(w+.12,d+.12,.045),m='BldStone');e=z1+.355
        s.tiles((x-w/2-.10,y-d/2-.10,e),(x+w/2+.10,y-d/2-.10,e),(x-w/2-.10,y,e+.17),(x+w/2+.10,y,e+.17),pitch=.16,step=.33);s.tiles((x+w/2+.10,y+d/2+.10,e),(x-w/2-.10,y+d/2+.10,e),(x+w/2+.10,y,e+.17),(x-w/2-.10,y,e+.17),pitch=.16,step=.33)
