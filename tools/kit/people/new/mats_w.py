import mats,numpy as np
def wool(I,a,b,name,stripe=None,mud=True):
    g=mats.G(name);rp=g.attr('rp');x,y,z,w=mats.cloth_common(g,rp);uu,vv,_=g.xyz(g.attr('at'));big=g.noise(rp,6,6,.65);mid=g.noise(rp,26,5,.6,.4);fine=g.noise(rp,240,3,.65)
    c=g.mix(g.ss(big,.33,.68),a,b);c=g.mix(g.mul(g.ss(fine,.45,.72),.35),c,tuple(min(1,v*1.9+.012) for v in b));c=g.mix(g.mul(g.ss(mid,.52,.75),.35),c,tuple(v*.5 for v in a))
    if mud: c=g.mix(g.mul(g.ss(vv,.80,1.0),g.ss(g.noise(rp,12,6,.7),.38,.62),.85),c,(.12,.085,.055))
    h=g.add(g.mul(w,1.),g.mul(fine,.5),g.mul(g.noise(g.scale(rp,(1,1,.5)),30,3,.5,1.),2.))
    if stripe:
        for v0,wd,col in stripe:
            m=g.ss(g.abs(g.sub(vv,v0)),wd,wd+.004,1,0);c=g.mix(g.mul(m,.85),c,col)
    if mud:
        hm=g.ss(g.abs(g.sub(vv,.965)),0,.0035,1,0);h=g.add(h,g.mul(hm,-2.));c=g.mix(g.mul(hm,.5),c,tuple(v*.4 for v in a))
    return g.done(c,.95,h,.0009,.12)
def apron(I,base=(.50,.44,.34)):
    g=mats.G('apron');rp=g.attr('rp');x,y,z,w=mats.cloth_common(g,rp);uu,vv,_=g.xyz(g.attr('at'));big=g.noise(rp,7,6,.65);mid=g.noise(rp,24,5,.65,.5);fine=g.noise(rp,170,3)
    c=g.mix(g.ss(big,.35,.68),tuple(v*1.12 for v in base),tuple(v*k for v,k in zip(base,(.74,.67,.57))));c=g.mix(g.mul(g.ss(mid,.5,.68),.5),c,(.25,.175,.10));c=g.mix(g.mul(g.ss(fine,.4,.7),.22),c,(.28,.22,.15))
    stain=g.mul(g.ss(g.noise(rp,13,6,.7),.5,.66),g.ss(vv,.15,.5));c=g.mix(g.mul(stain,.6),c,(.21,.135,.075))
    e=g.add(g.ss(vv,.935,.945),g.ss(g.abs(g.sub(uu,.5)),.462,.468));ed=g.ss(g.abs(g.sub(vv,.94)),0,.004,1,0);ed2=g.ss(g.abs(g.sub(g.abs(g.sub(uu,.5)),.465)),0,.004,1,0);L=g.mx(ed,ed2);c=g.mix(g.mul(L,.4),c,(.13,.095,.06))
    st=g.ss(g.abs(g.sub(vv,.86)),.010,.013,1,0);c=g.mix(g.mul(st,.8),c,(.055,.075,.13))
    return g.done(c,.94,g.add(g.mul(w,1.),g.mul(L,-1.6),g.mul(g.noise(rp,34,3,.5,1.),2.4)),.0009,.12)
def scarf(I,base=(.34,.215,.095)):
    g=mats.G('scarf');rp=g.attr('rp');x,y,z,w=mats.cloth_common(g,rp);uu,vv,_=g.xyz(g.attr('at'));big=g.noise(rp,14,6,.65);mid=g.noise(rp,40,5,.65,.5)
    c=g.mix(g.ss(big,.35,.68),tuple(v*1.12 for v in base),tuple(v*.66 for v in base));c=g.mix(g.mul(g.ss(mid,.5,.72),.4),c,tuple(v*.45 for v in base))
    m=g.add(g.ss(g.abs(g.sub(vv,.070)),.012,.016,1,0),g.ss(g.abs(g.sub(vv,.125)),.005,.009,1,0));c=g.mix(g.mul(m,.85),c,(.42,.35,.24))
    fold=g.noise(g.scale(rp,(1.6,.5,1.6)),42,3,.5,1.)
    return g.done(c,.92,g.add(g.mul(w,.9),g.mul(fold,4.)),.0010,.12)
def add(M,I):
    M.update(linen=mats.linen(I,band=False,base=(.52,.46,.37),grime=.7),linenc=mats.linen(I,True,base=(.52,.46,.37)),skin=mats.skin(I,base=(.52,.275,.17),stub=0,lipc=(.40,.105,.08)),
     skirt=wool(I,(.115,.034,.024),(.175,.060,.040),'skirt'),bodice=wool(I,(.030,.036,.036),(.052,.058,.055),'bodice',mud=False),apron=apron(I),scarf=scarf(I),
     gold=mats.simple('gold',(.5,.3,.08),(.6,.38,.12),.3,40,.6),lacew=mats.simple('lacew',(.35,.28,.18),(.5,.42,.3),.9),
     strap=mats.simple('strap',(.45,.38,.28),(.32,.25,.16),.92))
