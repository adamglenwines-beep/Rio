import sys; sys.path.insert(0,'/home/claude/w')
import mats, bpy
def fr(g,x): return g.math('FRACT',x)
def grain(g,l,ac,k,a=2.2,b=46.,det=6):
    cb=g.n('ShaderNodeCombineXYZ');g.link(g.add(g.mul(l,a),g.mul(k,3.71)),cb.inputs[0]);g.link(g.mul(ac,b),cb.inputs[1]);g.link(g.mul(k,1.37),cb.inputs[2]);gr=g.noise(cb.outputs[0],1.,det,.68,.8)
    c2=g.n('ShaderNodeCombineXYZ');g.link(g.add(g.mul(l,9.),g.mul(k,1.9)),c2.inputs[0]);g.link(g.mul(ac,260.),c2.inputs[1]);g.link(k,c2.inputs[2]);return gr,g.noise(c2.outputs[0],1.,3,.6)
def base(name):
    g=mats.G(name);rp=g.attr('rp');at=g.attr('at');l,ac,k=g.xyz(at);x,y,z=g.xyz(rp);return g,rp,l,ac,k,x,y,z
def timber(g,rp,l,ac,k,a,b,c2,dirt=.5,cr=.8):
    gr,fi=grain(g,l,ac,k);tone=fr(g,g.mul(k,.6180));big=g.noise(rp,5,5,.65)
    c=g.mix(g.ss(gr,.34,.66),a,b);c=g.mix(g.mul(tone,.5),c,c2);c=g.mix(g.mul(g.ss(fi,.50,.34),.5),c,g.mix(.7,c,(.025,.017,.011)))
    crack=g.mul(g.ss(gr,.33,.26),g.ss(fi,.6,.4));c=g.mix(g.mul(crack,cr),c,(.018,.012,.008));c=g.mix(g.mul(g.ss(big,.48,.72),dirt),c,g.mix(.6,c,(.035,.025,.016)))
    return c,g.sub(g.add(g.mul(gr,1.4),g.mul(fi,.8)),g.mul(crack,2.)),gr,fi,big
def finish(g,c,rough,h,d,mask=0.,spec=.25):
    g.done(c,rough,h,d,spec);g.mask=mask;return g
WH=(.80,.80,.80)          # the paint is baked as white; the game multiplies it by the boat's colour
def paint(g,c,h,rp,chip,wear,fine,big):
    """old white paint over wood: chip 0..1 = bare. returns colour, height, mask"""
    p=g.mix(g.ss(big,.35,.70),WH,(.66,.655,.64));p=g.mix(g.mul(g.ss(fine,.50,.72),.35),p,(.52,.50,.47));p=g.mix(g.mul(wear,.45),p,(.50,.47,.42))
    m=g.sub(1.,chip);return g.mix(m,c,p),g.add(g.mul(h,g.add(.25,g.mul(chip,.75))),g.mul(m,1.3)),m
def outside(strake=False):
    """painted planking; at = (metres along, metres round the girth, 0)"""
    g,rp,l,ac,k,x,y,z=base('strake' if strake else 'hull')
    pw=.1475;pl=g.mul(ac,1/pw);n=g.math('FLOOR',pl);f=fr(g,pl);kk=g.add(n,g.mul(g.math('FLOOR',g.add(g.mul(l,1/2.6),g.mul(n,.37))),7.));edge=g.abs(g.sub(f,.5))
    c,h,gr,fi,big=timber(g,rp,l,ac,kk,(.235,.150,.085),(.110,.066,.038),(.27,.20,.13));mid=g.noise(rp,11,6,.7,.3);fine=g.noise(rp,60,4,.65);tiny=g.noise(rp,190,3,.6)
    seam=g.ss(edge,.484,.497) if not strake else 0.
    butt=g.ss(g.abs(g.sub(fr(g,g.add(g.mul(l,1/2.6),g.mul(n,.37))),.5)),.4985,.4995) if not strake else 0.
    hi=g.ss(z,.30,.62)                                         # knocks near the top, scrapes by the water
    dmg=g.add(mid,g.mul(g.sub(gr,.5),.55),g.mul(g.sub(tiny,.5),.25));lim=.655 if not strake else .625
    chip=g.ss(dmg,lim,lim+.035)
    if not strake: chip=g.mx(chip,g.mul(g.ss(edge,.455,.490),g.ss(g.add(g.noise(rp,5,5,.7),g.mul(g.sub(fine,.5),.55)),.60,.66)))
    c,h,m=paint(g,c,h,rp,chip,g.ss(g.noise(g.scale(rp,(1,1.2,.12)),9,5,.65),.52,.75),fine,big)
    if not strake:
        L=g.mx(seam,butt);c=g.mix(g.mul(L,.62),c,(.05,.04,.03));h=g.sub(h,g.mul(L,3.2))
        # streaks run down from the rubbing strip
        cs=g.n('ShaderNodeCombineXYZ');g.link(g.mul(l,13.),cs.inputs[0]);g.link(g.mul(z,1.1),cs.inputs[1]);st=g.mul(g.ss(g.noise(cs.outputs[0],1.,5,.7),.54,.74),g.ss(z,-.02,.40));c=g.mix(g.mul(st,.38),c,(.23,.155,.085))
        # below the water: dull red anti-fouling, weed at the edge, salt just above
        wl=g.add(z,g.mul(g.sub(mid,.5),.030));u=g.ss(wl,.052,.040);r=g.mix(g.ss(g.noise(rp,8,6,.7),.35,.68),(.150,.040,.026),(.085,.030,.022));r=g.mix(g.mul(g.ss(fine,.5,.7),.5),r,(.22,.115,.08));r=g.mix(g.mul(g.ss(z,-.12,.03),g.ss(mid,.36,.60),.8),r,(.055,.066,.028))
        c=g.mix(u,c,r);m=g.mul(m,g.sub(1.,u));sl=g.mul(g.ss(wl,.050,.062),g.ss(wl,.14,.065),g.ss(fine,.30,.70));c=g.mix(g.mul(sl,.45),c,(.62,.60,.55));m=g.mul(m,g.sub(1.,g.mul(sl,.45)));gn=g.mul(g.ss(wl,.050,.055),g.ss(wl,.115,.06),g.ss(mid,.42,.6));c=g.mix(g.mul(gn,.6),c,(.10,.105,.045));m=g.mul(m,g.sub(1.,g.mul(gn,.6)))
    return finish(g,c,g.ss(fine,.3,.7,.50,.74),h,.0016,m,.35)
def inside(name='inside'):
    """oiled planks below, old paint above the seats; darker and wet at the bottom"""
    g,rp,l,ac,k,x,y,z=base(name);ver=name=='inside2'
    pw=.1475 if not ver else .135;pl=g.mul(l if ver else ac,1/pw);n=g.math('FLOOR',pl);f=fr(g,pl);edge=g.abs(g.sub(f,.5))
    c,h,gr,fi,big=timber(g,rp,ac if ver else l,l if ver else ac,g.add(n,g.mul(g.math('FLOOR',g.mul(l,1/2.1)),0. if ver else 5.)),(.205,.128,.072),(.105,.062,.035),(.24,.165,.10),.6);mid=g.noise(rp,12,6,.7,.3);fine=g.noise(rp,70,4,.65);tiny=g.noise(rp,190,3,.6)
    lo=.20;pb=g.add(z,g.mul(g.sub(mid,.5),.02));top=g.ss(pb,lo-.004,lo+.004) if not ver else 1.;dmg=g.add(mid,g.mul(g.sub(gr,.5),.55),g.mul(g.sub(tiny,.5),.3));chip=g.mx(g.ss(dmg,.60,.64),g.sub(1.,top))
    if ver: chip=g.mx(chip,g.ss(g.add(z,g.mul(g.sub(mid,.5),.25)),.06,-.02))
    c,h,m=paint(g,c,h,rp,chip,g.ss(g.noise(rp,6,5,.65),.45,.7),fine,big)
    s=g.ss(edge,.478,.495);c=g.mix(g.mul(s,.75),c,(.022,.015,.010));h=g.sub(h,g.mul(s,2.6))
    w=g.ss(g.add(z,g.mul(g.sub(mid,.5),.12)),.02,-.20);c=g.mix(g.mul(w,.72),c,(.040,.028,.018))
    return finish(g,c,g.ss(fine,.3,.7,.55,.8),h,.0016,m,.3)
def ribs():
    g,rp,l,ac,k,x,y,z=base('ribs');c,h,gr,fi,big=timber(g,rp,l,ac,k,(.225,.140,.080),(.120,.072,.040),(.27,.19,.12),.5);mid=g.noise(rp,14,6,.7,.3);w=g.ss(z,.0,-.22);c=g.mix(g.mul(w,.6),c,(.045,.031,.02));return finish(g,c,g.ss(gr,.3,.7,.6,.8),h,.0014)
def wood(name,a,b,c2,rough=(.58,.80),wear=None,wearc=(.42,.32,.21),dirt=.5):
    g,rp,l,ac,k,x,y,z=base(name);c,h,gr,fi,big=timber(g,rp,l,ac,k,a,b,c2,dirt);cw=g.n('ShaderNodeCombineXYZ');g.link(g.add(g.mul(l,3.2),k),cw.inputs[0]);g.link(g.mul(ac,17.),cw.inputs[1]);g.link(k,cw.inputs[2]);mid=g.noise(cw.outputs[0],1.,5,.62,.4)
    if wear=='seat': m=g.mul(g.ss(g.abs(x),.62,.12),g.ss(mid,.30,.62));c=g.mix(g.mul(m,.65),c,wearc)
    if wear=='rail': m=g.ss(mid,.40,.72);c=g.mix(g.mul(m,.42),c,wearc)
    if wear=='floor':
        m=g.mul(g.ss(g.abs(x),.42,.10),g.ss(mid,.32,.60));c=g.mix(g.mul(m,.6),c,wearc);b_=g.mul(g.ss(g.noise(rp,4,5,.7),.50,.68),.55);c=g.mix(b_,c,(.060,.043,.028))
        f=fr(g,g.mul(l,1/.93));e=g.mul(g.ss(g.abs(g.sub(f,.5)),.013,.006),g.ss(g.abs(g.sub(fr(g,g.mul(ac,1/.055)),.5)),.13,.07));c=g.mix(g.mul(e,.85),c,(.055,.030,.018))
    if wear=='deck':
        f=fr(g,g.mul(ac,1/.115));s=g.ss(g.abs(g.sub(f,.5)),.470,.490);c=g.mix(g.mul(s,.85),c,(.018,.013,.009));h=g.sub(h,g.mul(s,2.5));c=g.mix(g.mul(g.ss(mid,.40,.62),.5),c,wearc)
    return finish(g,c,g.ss(gr,.3,.7,*rough),h,.0015)
def stem():
    g,rp,l,ac,k,x,y,z=base('stem');c,h,gr,fi,big=timber(g,rp,l,ac,k,(.235,.150,.085),(.110,.066,.038),(.27,.20,.13));mid=g.noise(rp,13,6,.7,.3);fine=g.noise(rp,60,4,.65);tiny=g.noise(rp,190,3,.6)
    rope=g.mul(g.ss(g.abs(g.sub(z,1.12)),.07,.03),.6);chip=g.ss(g.add(mid,g.mul(g.sub(gr,.5),.5),g.mul(g.sub(tiny,.5),.25),g.mul(rope,.35),g.mul(g.ss(z,1.20,1.30),.22)),.62,.66);c,h,m=paint(g,c,h,rp,chip,g.ss(g.noise(rp,8,5,.65),.5,.75),fine,big)
    u=g.ss(g.add(z,g.mul(g.sub(mid,.5),.03)),.052,.040);r=g.mix(g.ss(g.noise(rp,8,6,.7),.35,.68),(.135,.038,.025),(.075,.030,.022));r=g.mix(g.mul(g.ss(z,-.12,.03),g.ss(mid,.36,.60),.8),r,(.055,.066,.028));c=g.mix(u,c,r);m=g.mul(m,g.sub(1.,u));return finish(g,c,g.ss(fine,.3,.7,.5,.74),h,.0014,m,.35)
def rope():
    g,rp,l,ac,k,x,y,z=base('rope');t=g.sin(g.add(g.mul(l,520.),g.mul(ac,150.)));n=g.noise(rp,40,5,.7);c=g.mix(g.ss(n,.35,.7),(.40,.31,.19),(.24,.175,.10));c=g.mix(g.mul(g.ss(t,.1,-.8),.75),c,(.09,.062,.036));return finish(g,c,.92,t,.0022)
def clay():
    g,rp,l,ac,k,x,y,z=base('clay');n=g.noise(rp,14,6,.7);n2=g.noise(rp,120,4,.6);c=g.mix(g.ss(n,.35,.68),(.42,.185,.095),(.29,.120,.062));c=g.mix(g.mul(g.ss(n2,.52,.72),.45),c,(.55,.40,.29));r=g.sin(g.mul(l,260.));return finish(g,c,.85,g.add(g.mul(n2,.6),g.mul(r,.35)),.0012)
def iron():
    g,rp,l,ac,k,x,y,z=base('iron');n=g.noise(rp,60,6,.7);return finish(g,g.mix(g.ss(n,.38,.66),(.055,.048,.043),(.15,.075,.040)),.62,n,.0008)
def oar():
    g,rp,l,ac,k,x,y,z=base('oar');c,h,gr,fi,big=timber(g,rp,l,ac,k,(.36,.25,.145),(.235,.150,.082),(.40,.30,.19),.35,.5);mid=g.noise(rp,15,6,.7,.3)
    th=g.mul(g.ss(l,.84,.845),g.ss(l,1.165,1.16));le=g.mix(g.ss(mid,.35,.65),(.085,.050,.030),(.15,.090,.052));c=g.mix(th,c,le);h=g.add(h,g.mul(th,1.));sw=g.mul(g.ss(l,.14,.02),.6);c=g.mix(sw,c,(.13,.082,.048))
    d=g.add(mid,g.mul(g.sub(gr,.5),.5));p=g.mul(g.ss(l,3.29,3.295),g.ss(d,.62,.58));c=g.mix(p,c,(.72,.71,.68));w=g.ss(l,2.7,3.45);c=g.mix(g.mul(w,.30,g.sub(1.,p)),c,(.12,.10,.07));return finish(g,c,g.ss(gr,.3,.7,.5,.74),h,.0012,p)
def image(name,files):
    g=mats.G('img_'+name);uv=g.n('ShaderNodeUVMap',uv_map='src').outputs[0];o=[]
    for f,cs in zip(files,('sRGB','Non-Color')):
        t=g.n('ShaderNodeTexImage');t.image=bpy.data.images.load(f);t.image.colorspace_settings.name=cs;g.link(uv,t.inputs[0]);o.append(t.outputs[0])
    g.done(o[0],.88,None,0,.2);nm=g.n('ShaderNodeNormalMap',uv_map='src');g.link(o[1],nm.inputs['Color']);g.link(nm.outputs[0],g.bs.inputs['Normal']);g.mask=0.;return g
def all():
    return dict(hull=outside(),strake=outside(True),inside=inside(),inside2=inside('inside2'),ribs=ribs(),rail=wood('rail',(.30,.185,.100),(.165,.098,.052),(.34,.24,.15),(.45,.68),'rail',(.46,.345,.22)),
        seat=wood('seat',(.30,.205,.125),(.175,.115,.068),(.36,.27,.18),(.5,.72),'seat',(.52,.42,.29)),floor=wood('floor',(.255,.195,.135),(.150,.110,.075),(.31,.25,.18),(.68,.86),'floor',(.42,.345,.25),.4),
        deck=wood('deck',(.30,.215,.135),(.185,.125,.077),(.36,.27,.18),(.55,.75),'deck',(.46,.37,.25)),stem=stem(),rope=rope(),clay=clay(),iron=iron(),oar=oar())
