import bpy,numpy as np
class G:
    """tiny node-graph helper"""
    def __init__(s,name):
        s.m=bpy.data.materials.new(name);s.m.use_nodes=True;s.t=s.m.node_tree;s.t.nodes.clear();s.mats=None
    def n(s,ty,**k):
        n=s.t.nodes.new(ty)
        for a,b in k.items(): setattr(n,a,b)
        return n
    def link(s,a,sock):
        if hasattr(a,'is_output') : s.t.links.new(a,sock)
        elif isinstance(a,(tuple,list)): sock.default_value=(*a,1) if len(a)==3 and sock.type=='RGBA' else a
        else: sock.default_value=a
    def attr(s,n,o='Vector'): return s.n('ShaderNodeAttribute',attribute_name=n).outputs[o]
    def math(s,op,*a,clamp=False):
        n=s.n('ShaderNodeMath',operation=op,use_clamp=clamp)
        for i,x in enumerate(a): s.link(x,n.inputs[i])
        return n.outputs[0]
    def add(s,*a):
        r=a[0]
        for b in a[1:]: r=s.math('ADD',r,b)
        return r
    def mul(s,*a):
        r=a[0]
        for b in a[1:]: r=s.math('MULTIPLY',r,b)
        return r
    def sub(s,a,b): return s.math('SUBTRACT',a,b)
    def abs(s,a): return s.math('ABSOLUTE',a)
    def mn(s,a,b): return s.math('MINIMUM',a,b)
    def mx(s,a,b): return s.math('MAXIMUM',a,b)
    def sin(s,a): return s.math('SINE',a)
    def ss(s,x,a,b,lo=0.,hi=1.):
        n=s.n('ShaderNodeMapRange',interpolation_type='SMOOTHSTEP');s.link(x,n.inputs[0])
        for i,v in enumerate((a,b,lo,hi)): n.inputs[i+1].default_value=v
        return n.outputs[0]
    def xyz(s,v):
        n=s.n('ShaderNodeSeparateXYZ');s.link(v,n.inputs[0]);return n.outputs[0],n.outputs[1],n.outputs[2]
    def scale(s,v,k,o=(0,0,0)):
        n=s.n('ShaderNodeMapping');s.link(v,n.inputs[0]);n.inputs['Scale'].default_value=k;n.inputs['Location'].default_value=o;return n.outputs[0]
    def noise(s,v,sc,det=4,rough=.55,dist=0):
        n=s.n('ShaderNodeTexNoise');s.link(v,n.inputs['Vector']);n.inputs['Scale'].default_value=sc;n.inputs['Detail'].default_value=det;n.inputs['Roughness'].default_value=rough;n.inputs['Distortion'].default_value=dist;return n.outputs[0]
    def voro(s,v,sc):
        n=s.n('ShaderNodeTexVoronoi');s.link(v,n.inputs['Vector']);n.inputs['Scale'].default_value=sc;return n.outputs[0]
    def mix(s,f,a,b,mode='MIX'):
        n=s.n('ShaderNodeMix',data_type='RGBA',blend_type=mode);s.link(f,n.inputs[0]);s.link(a,n.inputs[6]);s.link(b,n.inputs[7]);return n.outputs[2]
    def bump(s,h,d,st=1.):
        n=s.n('ShaderNodeBump');n.inputs['Strength'].default_value=st;n.inputs['Distance'].default_value=d;s.link(h,n.inputs['Height']);return n.outputs[0]
    def done(s,col,rough=.85,h=None,d=.001,spec=.3):
        b=s.n('ShaderNodeBsdfPrincipled');s.link(col,b.inputs['Base Color']);s.link(rough,b.inputs['Roughness']);b.inputs['Specular IOR Level'].default_value=spec
        if h is not None: s.link(s.bump(h,d),b.inputs['Normal'])
        o=s.n('ShaderNodeOutputMaterial');s.link(b.outputs[0],o.inputs[0]);s.bs=b;s.out=o;s.col=col;s.rough=rough;s.nor=None
        s.m['ok']=1;return s
def cloth_common(g,rp):
    x,y,z=g.xyz(rp);th1=g.noise(g.scale(rp,(60,60,1400)),1,3,.6);th2=g.noise(g.scale(rp,(1100,1100,50)),1,3,.6)
    return x,y,z,g.add(g.mul(th1,.5),g.mul(th2,.5))
def linen(I,cuff=False,base=(.54,.435,.30),band=True,name='linen',grime=1.):
    g=G(name+('c' if cuff else ''));rp=g.attr('rp');x,y,z,w=cloth_common(g,rp)
    big=g.noise(rp,7,6,.62);mid=g.noise(rp,28,5,.6,.4);fine=g.noise(rp,160,3,.6)
    c=g.mix(g.ss(big,.35,.68),tuple(v*1.12 for v in base),tuple(v*b for v,b in zip(base,(.70,.64,.55))))
    c=g.mix(g.mul(g.ss(mid,.52,.72),.45*grime),c,(.23,.165,.095));c=g.mix(g.mul(g.ss(fine,.35,.7),.25),c,tuple(v*.62 for v in base))
    h=g.add(g.mul(w,1.),g.mul(g.noise(g.scale(rp,(1,1,.55)),34,3,.5,1.2),3.2))
    if not cuff:
        tor=g.attr('tor','Fac');zz=g.add(z,g.mul(g.sub(g.noise(rp,30,2),.5),.004))
        if band:
            zl,zh=I['band'];m=g.mul(g.ss(zz,zl,zl+.0015),g.ss(zz,zh,zh+.0015,1,0),g.ss(tor,.44,.46))
            navy=g.mix(g.ss(g.noise(rp,14,6,.65),.4,.72),(.022,.021,.034),(.075,.066,.066));navy=g.mix(g.mul(g.ss(fine,.5,.75),.3),navy,(.14,.12,.10));c=g.mix(m,c,navy)
            ed=g.add(g.ss(g.abs(g.sub(zz,zl)),0,.003,1,0),g.ss(g.abs(g.sub(zz,zh)),0,.003,1,0));h=g.add(h,g.mul(m,.8))
            c=g.mix(g.mul(ed,.35,g.ss(tor,.44,.46)),c,(.06,.045,.035))
        seam=g.ss(g.abs(g.sub(tor,.45)),.0,.035,1,0);h=g.add(h,g.mul(seam,-2.2));c=g.mix(g.mul(seam,.45),c,(.10,.07,.045))
        c=g.mix(g.mul(g.ss(z,I['WAIST']+.0,I['WAIST']+.16,1,0),.35,g.ss(big,.4,.6)),c,(.20,.145,.085))
    else:
        u,v,_=g.xyz(g.attr('at'));st=g.mul(g.ss(g.abs(g.sub(v,.83)),0,.035,1,0),g.ss(g.sin(g.mul(u,700.)),-.3,.3));c=g.mix(g.mul(st,.55),c,(.12,.085,.055));h=g.add(h,g.mul(st,-1.5))
        c=g.mix(g.mul(g.ss(mid,.4,.65),.4),c,(.21,.15,.09))
    return g.done(c,.93,h,.0009,.15)
def denim(I,cuff=False,pale=.5):
    g=G('denim%s%d'%(('c' if cuff else ''),pale*10));rp=g.attr('rp');x,y,z,w=cloth_common(g,rp);big=g.noise(rp,6,6,.65,.3);mid=g.noise(rp,24,6,.65,.5);fine=g.noise(g.scale(rp,(1,1,.25)),180,3,.6)
    tw=g.sin(g.mul(g.add(x,y,g.mul(z,1.)),2300.))
    c=g.mix(g.ss(big,.33,.68),(.022,.036,.075),(.070,.095,.145));c=g.mix(g.mul(g.ss(mid,.5,.78),.6),c,(.16,.18,.205));c=g.mix(g.mul(g.ss(fine,.42,.72),.45),c,(.17,.19,.22))
    h=g.add(g.mul(w,.9),g.mul(g.noise(g.scale(rp,(.6,.6,1.3)),30,3,.5,1.),2.6))
    if not cuff:
        kz=I['J']['calf_l'][2];ax=g.abs(x)
        knee=g.mul(g.ss(g.abs(g.sub(z,kz+.02)),.02,.13,1,0),g.ss(y,-.045,-.085,0,1));thigh=g.mul(g.ss(g.abs(g.sub(z,I['hip']-.13)),.03,.2,1,0),g.ss(y,-.03,-.10,0,1))
        c=g.mix(g.mul(g.add(g.mul(knee,.8),g.mul(thigh,.45)),g.ss(mid,.3,.65)),c,(.19,.215,.25))
        c=g.mix(g.mul(g.ss(z,I['CUFF']+.02,kz+.1,1,0),g.ss(g.noise(rp,11,6,.7),.44,.62),.75),c,(.115,.082,.05));c=g.mix(g.mul(knee,g.ss(g.noise(rp,19,5,.7),.5,.62),.7),c,(.15,.105,.06))
        W=I['WAIST'];lines=[]
        fr=g.ss(y,-.02,-.05,0,1)
        lines.append(g.mul(g.ss(g.abs(g.sub(x,.004)),.0,.0022,1,0),fr,g.ss(z,W-.20,W-.19)))
        lines.append(g.mul(g.ss(g.abs(g.sub(x,.034)),.0,.0016,1,0),fr,g.ss(z,W-.125,W-.12)))
        p=g.sub(ax,g.add(.092,g.mul(g.sub(W-.035,z),.42)));lines.append(g.mul(g.ss(g.abs(p),.0,.0024,1,0),fr,g.ss(z,W-.165,W-.16)))
        s1=g.attr('seam','Fac');lines.append(g.ss(g.abs(s1),.0,.0028,1,0))
        L=lines[0]
        for l in lines[1:]: L=g.mx(L,l)
        h=g.add(h,g.mul(L,-3.));c=g.mix(g.mul(L,.75),c,(.010,.014,.026));hl=g.mul(g.ss(g.abs(p),.003,.006,1,0),fr,g.ss(z,W-.165,W-.16),.4);c=g.mix(hl,c,(.17,.19,.22))
    else:
        u,v,_=g.xyz(g.attr('at'));c=g.mix(pale,c,(.13,.15,.18));c=g.mix(g.mul(g.ss(mid,.42,.66),pale),c,(.10,.075,.05))
        st=g.mul(g.ss(g.abs(g.sub(v,.86)),0,.03,1,0),g.ss(g.sin(g.mul(u,800.)),-.3,.3));c=g.mix(g.mul(st,.6),c,(.02,.025,.04));h=g.add(h,g.mul(st,-1.2))
    return g.done(c,.9,g.add(h,g.mul(tw,.18)),.0009,.2)
def skin(I,base=(.47,.235,.135),stub=1.,name='skin',lipc=(.33,.105,.075)):
    g=G(name);rp=g.attr('rp');x,y,z=g.xyz(rp);lip,lid,nail=g.xyz(g.attr('m1'));st,red,dk=g.xyz(g.attr('fm'))
    n1=g.noise(rp,22,5,.6);n2=g.noise(rp,120,4,.6);n3=g.noise(rp,520,2,.6);po=g.voro(rp,900)
    c=g.mix(g.ss(n1,.32,.68),tuple(v*1.12 for v in base),tuple(v*k for v,k in zip(base,(.84,.72,.66))));c=g.mix(g.mul(g.ss(n2,.45,.75),.3),c,tuple(v*k for v,k in zip(base,(.72,.52,.45))))
    c=g.mix(g.mul(red,.62),c,(.47,.135,.075));c=g.mix(g.mul(dk,.62),c,(.17,.075,.045))
    c=g.mix(g.mul(g.ss(lip,.3,.8),.68),c,lipc);c=g.mix(g.mul(g.ss(nail,.4,.8),.5),c,(.55,.33,.25))
    dots=g.voro(rp,950);d=g.mul(g.ss(dots,.2,.5,1,0),st);h=g.add(g.mul(n3,.5),g.mul(g.ss(po,.0,.35),.35),g.mul(n2,.7))
    if stub: c=g.mix(g.mul(st,.42*stub),c,(.085,.055,.042));c=g.mix(g.mul(d,.75*stub),c,(.028,.018,.013));h=g.add(h,g.mul(d,.5))
    wr=g.attr('wr','Fac');h=g.sub(h,g.mul(wr,3.2));c=g.mix(g.mul(wr,.55),c,(.16,.062,.036))
    return g.done(c,g.ss(n1,.2,.8,.42,.6),h,.0008,.4)
def knit(I,base=(.56,.45,.315),n=56,name='knit'):
    g=G(name);rp=g.attr('rp');u,v,_=g.xyz(g.attr('at'));a=g.mul(u,n*2*np.pi);row=g.mul(v,75*2*np.pi)
    vv=g.sin(g.add(row,g.mul(g.abs(g.sin(g.mul(a,.5))),2.6)));sp=g.noise(rp,420,2,.7);b=g.noise(rp,16,5,.6);col=g.abs(g.math('COSINE',g.mul(a,.5)))
    c=g.mix(g.ss(b,.35,.7),tuple(k*1.08 for k in base),tuple(k*f for k,f in zip(base,(.74,.68,.58))));c=g.mix(g.mul(g.ss(sp,.52,.68),.65),c,(.20,.145,.085));c=g.mix(g.mul(g.ss(sp,.40,.28),.5),c,(.72,.62,.46))
    c=g.mix(g.mul(g.ss(col,.0,.5,1,0),.62),c,(.10,.072,.043));c=g.mix(g.mul(g.ss(vv,.0,-1.),.32),c,(.13,.095,.058))
    return g.done(c,.95,g.add(g.mul(vv,.5),g.mul(sp,.7)),.0011,.1)
def leather(I):
    g=G('leather');rp=g.attr('rp');th,k,yy=g.xyz(g.attr('at'));n=g.noise(rp,30,6,.7);n2=g.noise(rp,140,5,.65);x,y,z=g.xyz(rp)
    c=g.mix(g.ss(n,.35,.7),(.021,.015,.0115),(.046,.030,.020));toe=g.ss(yy,.74,.97);c=g.mix(g.mul(toe,g.ss(n2,.38,.62),.8),c,(.135,.080,.045));c=g.mix(g.mul(g.ss(z,.02,.05,1,0),g.ss(n,.4,.62),.75),c,(.15,.105,.065))
    seam=g.mul(g.ss(g.abs(g.sub(k,.515)),0,.012,1,0),1.);cap=g.ss(g.abs(g.sub(yy,g.sub(.80,0))),0,.006,1,0);L=g.mx(seam,g.mul(cap,.8));c=g.mix(g.mul(L,.7),c,(.007,.005,.004))
    return g.done(c,g.ss(n2,.3,.7,.42,.68),g.sub(g.mul(n2,.8),g.mul(L,2.)),.0009,.45)
def simple(name,a,b,r=.8,sc=40,spec=.3):
    g=G(name);rp=g.attr('rp');n=g.noise(rp,sc,5,.6);return g.done(g.mix(g.ss(n,.35,.7),a,b),r,n,.0005,spec)
def hair(I,a=(.026,.016,.010),b=(.085,.055,.035),name='hair'):
    g=G(name);rp=g.attr('rp');n=g.noise(rp,260,2,.6);return g.done(g.mix(g.ss(n,.35,.68),a,b),.55,None,0,.35)
def eye(I,iris=(.085,.036,.014)):
    g=G('eye');d=g.attr('ea','Fac');rp=g.attr('rp');n=g.noise(rp,900,3)
    c=g.mix(g.ss(d,.50,.56),iris,(.56,.50,.45));c=g.mix(g.ss(d,.38,.52),c,g.mix(g.ss(d,.50,.56),(.02,.01,.006),(.56,.50,.45)));c=g.mix(g.ss(d,.20,.25),(.002,.002,.002),c);return g.done(c,.12,None,0,.6)
