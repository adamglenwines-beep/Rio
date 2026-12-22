from kit2 import *
rng=random.Random(3)
def scene():
    reset();s=bpy.context.scene;s.render.film_transparent=True;s.view_settings.view_transform='Standard'
    b=s.world.node_tree.nodes.get('Background') or s.world.node_tree.nodes.new('ShaderNodeBackground');b.inputs[0].default_value=(1,1,1,1);b.inputs[1].default_value=.62
    if not b.outputs[0].links:o=s.world.node_tree.nodes.new('ShaderNodeOutputWorld');s.world.node_tree.links.new(b.outputs[0],o.inputs[0])
    l=bpy.data.lights.new('s','SUN');l.energy=1.55;l.angle=.6;o=bpy.data.objects.new('s',l);o.rotation_euler=(math.radians(38),math.radians(-28),0);coll().link(o)
def shot(name,w,h,sx,sy,cx=0,cy=0):
    """looks straight down on the x,y plane; sx is the width seen in metres"""
    s=bpy.context.scene;c=bpy.data.cameras.new('c');c.type='ORTHO';c.ortho_scale=max(sx,sy);o=bpy.data.objects.new('c',c);o.location=(cx,cy,5);coll().link(o);s.camera=o
    s.render.resolution_x=w;s.render.resolution_y=h;s.cycles.samples=40;s.cycles.use_denoising=True;s.render.image_settings.color_mode='RGBA';s.render.filepath=os.path.abspath('tex/card_%s.png'%name);bpy.ops.render.render(write_still=True)
def leafmat():
    s=Mt('leaf','lc');u,v,w=s.sep(s.co);isl=s.nd('ShaderNodeObjectInfo').outputs['Random']
    c=s.mix(isl,(.075,.16,.022),(.20,.30,.05));c=s.mix(s.mp(isl,.86,.95),c,(.36,.33,.07));c=s.mix(s.mp(u,.55,1.,0,.45),c,(.27,.33,.09));c=s.mix(s.mp(v,.6,.95,0,.75),c,(.40,.50,.20));return s.done(c,None,rough=.55)
def leaf(m,p,size,yaw,tilt,roll):
    """a five-lobed vine leaf"""
    N=60;vs=[(0,0,0)];lc=[(0,1,0)];R=[]
    for ring in(.5,1.):
        for i in range(N):
            a=2*math.pi*i/N;lobe=0
            for c,l,wd in((0,1.,.50),(1.0,.90,.50),(-1.0,.90,.50),(2.05,.70,.55),(-2.05,.70,.55)):
                d=(a-c+math.pi)%(2*math.pi)-math.pi;lobe=max(lobe,l*math.exp(-(d/wd)**2*.75))
            r=max(.52,lobe)*(1+.06*(((i*2.5)%2)-1)*(ring==1))
            if abs(a-math.pi)<.22:r*=.35
            r*=ring;vein=max(math.exp(-((((a-c+math.pi)%(2*math.pi)-math.pi)*ring)/.045)**2) for c in(0,1.05,-1.05,2.15,-2.15));x=r*math.cos(a);y=r*math.sin(a);vs.append((x,y,-.16*r*r+.05*math.sin(a*5)*ring));lc.append((r,vein,0))
    fs=[(0,1+i,1+(i+1)%N) for i in range(N)]+[(1+i,1+N+i,1+N+(i+1)%N,1+(i+1)%N) for i in range(N)]
    o=mk('l',vs,fs);setattr_(o,'lc',np.array([lc[i] for f in fs for i in f],np.float32));setm(o,m)
    move(o,(0,0,0),(roll,tilt,0),(size,)*3);move(o,p,(0,0,yaw));return o
def stems(m,pts,r):o=mk('st',*sweep(pts,r,6)[:2]);setm(o,m);return o
def brown():s=Mt('br');return s.done(s.mix(s.mp(s.n(40,4),.3,.7),(.10,.05,.02),(.26,.15,.07)),None)
def grapes(p,L,n,ga):
    for k in range(n):
        t=(k/n)**.8;r=.33*L*(1-t)**.7*math.sqrt(rng.random());a=rng.uniform(0,6.28);bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10,radius=L*.105*rng.uniform(.85,1.1),location=(p[0]+r*math.cos(a),p[1]-t*L,p[2]+r*math.sin(a)));o=bpy.context.object;act(o);bpy.ops.object.shade_smooth();setm(o,ga)
def gmat():s=Mt('g');i=s.nd('ShaderNodeObjectInfo').outputs['Random'];c=s.mix(i,(.045,.012,.055),(.12,.03,.10));c=s.mix(s.mp(s.n(60,3),.45,.75,0,.4),c,(.22,.17,.30));return s.done(c,None,rough=.35)
W=('vineA','vineB','strand','chilli','garlic','onion','herb','grapes')
only=sys.argv[1:] or W
if 'vineA' in only or 'vineB' in only:
    for nm,cnt in(('vineA',96),('vineB',52)):
        scene();lm=leafmat();bm_=brown();S=.98
        for k in range(5):
            a=k*1.25+(nm=='vineB');pts=[Vector((t*.44*math.cos(a+.5*t),t*.44*math.sin(a+.5*t),-.03)) for t in np.linspace(-.7,1,12)];stems(bm_,pts,.006)
        for k in range(cnt):
            r=.40*math.sqrt(rng.random());a=rng.uniform(0,6.28)
            if nm=='vineB':b=rng.randrange(5)*1.25+1;t=rng.random();r=.40*t;a=b+.5*t+rng.gauss(0,.16)
            leaf(lm,(r*math.cos(a),r*math.sin(a),k*.0035),rng.uniform(.062,.098),rng.uniform(0,360),rng.uniform(-30,30),rng.uniform(-30,30))
        shot(nm,512,512,S,S)
if 'strand' in only:
    scene();lm=leafmat();bm_=brown();ga=gmat();f=lambda t:Vector((.05*math.sin(t*7),.47-.94*t,0));stems(bm_,[f(t) for t in np.linspace(0,.96,30)],.005)
    for k in range(34):
        t=(k+.5)/34;p=f(t)+Vector((rng.uniform(-.10,.10)*(1-.45*t),0,k*.003));leaf(lm,p,rng.uniform(.055,.088)*(1-.25*t),-90+rng.uniform(-60,60),rng.uniform(-30,30),rng.uniform(-30,30))
    shot('strand',256,512,.5,1.)
def rope_():s=Mt('ro');return s.done(s.mix(s.mp(s.n(200,2),.3,.7),(.30,.20,.10),(.62,.48,.29)),None)
def string(nm,fill):
    scene();stems(rope_(),[Vector((.004*math.sin(t*9),.49-.98*t*.9,0)) for t in np.linspace(0,1,20)],.006);fill();shot(nm,160,512,.3125,1.)
def chil():
    s=Mt('c');i=s.nd('ShaderNodeObjectInfo').outputs['Random'];c=s.mix(i,(.36,.010,.008),(.68,.045,.018));rm=s.done(c,None,rough=.3);s=Mt('cg');gm=s.done(s.mix(0.,(.12,.20,.03),(0.,0,0)),None)
    for k in range(95):
        t=.06+.88*k/95;y=.45-.92*t;a=rng.uniform(0,6.28);L=rng.uniform(.085,.125)*(1-.25*t);d=Vector((math.cos(a),0,math.sin(a)));p0=Vector((0,y,0))+d*.008
        pts=[p0+d*(.075*q**.8)*(1-.2*t)+Vector((0,-L*q**1.4,0)) for q in np.linspace(0,1,9)];o=mk('ch',*sweep(pts,lambda q:.0115*(1-q**3)*(1-.25*q)+.001,8)[:2]);setm(o,rm);o=mk('cs',*sweep([p0,pts[1]],.005,6)[:2]);setm(o,gm)
def garl():
    s=Mt('ga');i=s.nd('ShaderNodeObjectInfo').outputs['Random'];rib=s.nd('ShaderNodeAttribute',attribute_name='lc').outputs['Fac'];c=s.mix(i,(.80,.74,.63),(.88,.83,.75));c=s.mix(s.mul(rib,.5),c,(.52,.33,.36));gm=s.done(c,None,rough=.5)
    s=Mt('gs');st=s.done(s.mix(s.mp(s.n(90,3),.3,.7),(.45,.36,.20),(.72,.62,.42)),None)
    for k in range(19):
        y=.40-.80*k/19;a=k*2.4;d=Vector((math.cos(a),0,math.sin(a)));c=Vector((0,y,0))+d*.045;R=rng.uniform(.038,.050)
        pr=smooth(dens([(.004,.062),(.007,.050),(.016,.036),(.034,.018),(.044,-.006),(.036,-.030),(.012,-.040),(.001,-.038)],30),2);o=lathe('g',[(r*R/.044,z*R/.044) for r,z in pr],40,lambda r,z,a:(r*(1+.05*np.abs(np.cos(a*4))),z),flip=True);at=o.data.attributes.new('lc','FLOAT','POINT');at.data.foreach_set('value',np.tile(np.exp(-(((np.arange(40)%5)-2)/.8)**2),30).astype(np.float32))
        q=(Vector((0,1,0))-d*.7).normalized().to_track_quat('Z','Y');o.data.transform(Matrix.Translation(c)@q.to_matrix().to_4x4());setm(o,gm)
        for j in range(3):o=mk('t',*sweep([c+Vector((0,.045,0)),Vector((rng.uniform(-.02,.02),y+.07,rng.uniform(0,.02))),Vector((rng.uniform(-.015,.015),y+.12,.02))],.006,5)[:2]);setm(o,st)
def onio():
    s=Mt('on');i=s.nd('ShaderNodeObjectInfo').outputs['Random'];c=s.mix(i,(.50,.17,.045),(.66,.33,.10));c=s.mix(s.mp(s.n(30,3),.5,.7,0,.4),c,(.74,.50,.24));gm=s.done(c,None,rough=.28);st=rope_()
    for k in range(17):
        y=.38-.78*k/17;a=k*2.4+.7;d=Vector((math.cos(a),0,math.sin(a)));c=Vector((0,y,0))+d*.048;R=rng.uniform(.040,.054);pr=smooth(dens([(.005,1.55),(.12,1.15),(.45,.85),(.93,.35),(1.,-.1),(.72,-.72),(.15,-.95),(.01,-.95)],30),2)
        o=lathe('o',[(r*R,z*R) for r,z in pr],28,flip=True);q=(Vector((0,1,0))-d*.6).normalized().to_track_quat('Z','Y');o.data.transform(Matrix.Translation(c)@q.to_matrix().to_4x4());setm(o,gm)
        for j in range(2):o=mk('t',*sweep([c+Vector((0,R*1.2,0)),Vector((rng.uniform(-.02,.02),y+.10,.01))],.007,5)[:2]);setm(o,st)
def herb():
    s=Mt('he');i=s.nd('ShaderNodeObjectInfo').outputs['Random'];gm=s.done(s.mix(i,(.09,.13,.05),(.26,.31,.14)),None)
    st=brown()
    for k in range(60):
        a=rng.uniform(0,6.28);sp=rng.uniform(.02,.115);L=rng.uniform(.5,.86);pts=[Vector((math.cos(a)*sp*q**1.3,.40-L*q,math.sin(a)*sp*q**1.3)) for q in np.linspace(0,1,8)];stems(st,pts,.0022)
        vs=[];fs=[]
        for j in range(30):
            q=.22+.78*j/30;i0=min(6,int(q*7));p=pts[i0].lerp(pts[i0+1],q*7-i0);b=rng.uniform(0,6.28);d=Vector((math.cos(b),-.9,math.sin(b))).normalized();e=d.cross(Vector((0,0,1))).normalized()*.0036;l=rng.uniform(.016,.026);n=len(vs);vs+=[p-e*.4,p+d*l*.5-e,p+d*l,p+d*l*.5+e];fs.append((n,n+1,n+2,n+3))
        o=mk('hl',vs,fs);setm(o,gm)
if 'chilli' in only:string('chilli',chil)
if 'garlic' in only:string('garlic',garl)
if 'onion' in only:string('onion',onio)
if 'herb' in only:string('herb',herb)
if 'grapes' in only:
    scene();stems(brown(),[(0,.24,0),(0,.16,0)],.004);grapes((0,.16,0),.34,75,gmat());shot('grapes',128,256,.25,.5)
# ---- one sheet
A=np.zeros((1024,1024,4),np.uint8);R={}
def put(nm,x,y):
    im=cv2.imread('tex/card_%s.png'%nm,-1);h,w=im.shape[:2];A[y:y+h,x:x+w]=im;R[nm]=(x/1024,1-(y+h)/1024,(x+w)/1024,1-y/1024)
put('vineA',0,0);put('vineB',512,0);put('strand',0,512)
for i,n in enumerate(('chilli','garlic','onion','herb')):put(n,256+i*160,512)
put('grapes',896,512)
a=A[...,3].astype(np.float32)/255;bgr=A[...,:3].astype(np.float32)
# carry leaf colour out under the clear parts, so no pale rims show
col=bgr*(a[...,None]>.5);w_=(a>.5).astype(np.float32);out=col.copy();acc=w_.copy()
for s_ in(2,5,12,30):
    b=cv2.GaussianBlur(col,(0,0),s_);bw=cv2.GaussianBlur(w_,(0,0),s_);m=(acc<.5)&(bw>.004);out[m]=(b/np.maximum(bw,1e-4)[...,None])[m];acc[m]=1
A[...,:3]=np.where((a>.5)[...,None],bgr,out).clip(0,255);cv2.imwrite('tex/VineCards.png',A)
import json;json.dump(R,open('tex/cards.json','w'))
bg=np.full((1024,1024,3),190,np.uint8);cv2.imwrite('cards_look.jpg',(A[...,:3]*a[...,None]+bg*(1-a[...,None])).astype(np.uint8))
