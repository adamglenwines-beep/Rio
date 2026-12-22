import mats,numpy as np
def fur(g,rp,leg,s=1.):
    a=g.noise(g.scale(rp,(260*s,26*s,190*s)),1,3,.62,.25);b=g.noise(g.scale(rp,(260*s,200*s,24*s)),1,3,.62,.25);n=g.add(g.mul(a,g.sub(1.,leg)),g.mul(b,leg))
    a2=g.noise(g.scale(rp,(700*s,60*s,520*s)),1,2,.6);b2=g.noise(g.scale(rp,(700*s,540*s,56*s)),1,2,.6);return n,g.add(g.mul(a2,g.sub(1.,leg)),g.mul(b2,leg))
def coat(I,base=(.088,.050,.033)):
    g=mats.G('coat');rp=g.attr('rp');pale,dark,leg=g.xyz(g.attr('cm'));n,n2=fur(g,rp,leg);big=g.noise(rp,5,5,.6);mid=g.noise(rp,17,5,.6,.3)
    c=g.mix(g.ss(big,.3,.7),tuple(v*1.18 for v in base),tuple(v*k for v,k in zip(base,(.66,.62,.60))));c=g.mix(g.mul(g.ss(mid,.5,.75),.35),c,(.145,.088,.058))
    pe=g.ss(g.add(pale,g.mul(g.sub(n,.5),.7)),.18,.92);c=g.mix(g.mul(pe,.88),c,g.mix(g.ss(mid,.3,.7),(.56,.48,.39),(.40,.32,.25)))
    de=g.ss(g.add(dark,g.mul(g.sub(n,.5),.45)),.25,.80);c=g.mix(g.mul(de,.86),c,(.028,.018,.014))
    c=g.mix(g.mul(g.ss(n,.50,.72),.55),c,g.mix(.5,c,(.27,.185,.125)));c=g.mix(g.mul(g.ss(n,.50,.30),.55),c,g.mix(.7,c,(.02,.011,.007)));c=g.mix(g.mul(g.ss(n2,.52,.36),.35),c,g.mix(.7,c,(.02,.011,.007)))
    x,y,z=g.xyz(rp);c=g.mix(g.mul(g.ss(z,.05,.45,1,0),g.ss(mid,.42,.62),.4),c,(.17,.125,.085))
    return g.done(c,.72,g.add(g.mul(n,2.2),n2),.0014,.22)
def hairy(I,a,b,name,r=.62,sc=300):
    g=mats.G(name);rp=g.attr('rp');n=g.noise(rp,sc,2,.6);m=g.noise(rp,22,3,.6);c=g.mix(g.ss(n,.35,.68),a,b);return g.done(g.mix(g.mul(g.ss(m,.5,.7),.4),c,tuple(v*1.7 for v in b)),r,None,0,.25)
def ear(I):
    g=mats.G('ear');rp=g.attr('rp');u,t,inn=g.xyz(g.attr('at'));au=g.abs(u);n=g.noise(g.scale(rp,(420,420,45)),1,3,.6,.2);b=g.noise(rp,20,4)
    o=g.mix(g.ss(b,.3,.7),(.105,.060,.039),(.065,.036,.024));o=g.mix(g.ss(t,.72,.97),o,(.022,.013,.010));i=g.mix(g.ss(g.add(au,g.mul(g.sub(n,.5),.5)),.25,.80),(.10,.055,.042),(.50,.41,.32));i=g.mix(g.ss(t,.70,.95),i,(.03,.018,.014));c=g.mix(inn,o,i);c=g.mix(g.ss(au,.88,.99),c,(.022,.013,.010))
    c=g.mix(g.mul(g.ss(n,.5,.3),.5),c,g.mix(.7,c,(.02,.011,.007)));return g.done(c,.75,n,.0012,.2)
def hoof(I):
    g=mats.G('hoof');rp=g.attr('rp');u,v,_=g.xyz(g.attr('at'));n=g.noise(g.scale(rp,(60,60,420)),1,3,.6);m=g.noise(g.scale(rp,(420,420,30)),1,3,.6);c=g.mix(g.ss(m,.3,.7),(.085,.066,.050),(.032,.025,.020));c=g.mix(g.mul(g.ss(n,.5,.7),.35),c,(.16,.12,.085));c=g.mix(g.mul(g.ss(v,.35,.0),.6),c,(.17,.125,.085));return g.done(c,.6,g.add(n,g.mul(m,.5)),.0012,.3)
def eye(I):
    g=mats.G('eye');rp=g.attr('rp');n=g.noise(rp,120,2);return g.done(g.mix(g.ss(n,.35,.7),(.010,.006,.004),(.030,.014,.007)),.08,None,0,.7)
def canvas(I,base=(.38,.28,.165),name='canvas'):
    g=mats.G(name);rp=g.attr('rp');x,y,z,w=mats.cloth_common(g,rp);big=g.noise(rp,6,6,.65);mid=g.noise(rp,21,6,.65,.5);fine=g.noise(rp,150,3)
    c=g.mix(g.ss(big,.32,.68),tuple(v*1.15 for v in base),tuple(v*k for v,k in zip(base,(.72,.66,.58))));c=g.mix(g.mul(g.ss(mid,.5,.70),.55),c,(.20,.135,.07));c=g.mix(g.mul(g.ss(fine,.42,.7),.25),c,tuple(v*.6 for v in base));c=g.mix(g.mul(g.ss(g.noise(rp,9,6,.72),.57,.68),.5),c,(.12,.082,.045))
    wr=g.noise(g.scale(rp,(1,1,.6)),26,4,.55,1.6);return g.done(c,.92,g.add(g.mul(w,1.),g.mul(wr,6.)),.0013,.15)
def blanket(I):
    g=mats.G('blanket');rp=g.attr('rp');u,v,_=g.xyz(g.attr('at'));w=mats.cloth_common(g,rp)[3];big=g.noise(rp,9,6,.65);c=g.mix(g.ss(big,.35,.68),(.42,.33,.20),(.27,.20,.115))
    e=g.mn(g.mn(u,g.sub(1.,u)),g.mn(v,g.sub(1.,v)));for_=[(.055,.012,(.16,.026,.018)),(.092,.008,(.03,.085,.075)),(.125,.005,(.16,.026,.018))]
    for p,wd,col in for_: c=g.mix(g.mul(g.ss(g.abs(g.sub(e,p)),wd,wd+.004,1,0),.88),c,col)
    c=g.mix(g.ss(e,.018,.024,1,0),c,(.055,.032,.020));return g.done(c,.95,g.add(g.mul(w,2.),g.mul(big,1.)),.0014,.1)
def strapm(I,a,b,name,wear):
    g=mats.G(name);rp=g.attr('rp');l,v,_=g.xyz(g.attr('at'));n=g.noise(rp,38,6,.7);n2=g.noise(rp,190,4,.6);c=g.mix(g.ss(n,.35,.7),a,b);c=g.mix(g.mul(g.ss(n2,.5,.72),.5),c,wear);ed=g.ss(g.abs(g.sub(v,.5)),.40,.47);c=g.mix(g.mul(ed,.45),c,wear)
    st=g.mul(g.ss(g.abs(g.sub(g.abs(g.sub(v,.5)),.33)),0,.04,1,0),g.ss(g.sin(g.mul(l,900.)),-.2,.4));c=g.mix(g.mul(st,.5),c,(.22,.15,.09));return g.done(c,g.ss(n2,.3,.7,.45,.7),g.sub(g.mul(n2,.7),g.mul(st,1.)),.0008,.4)
def rope(I):
    g=mats.G('rope');rp=g.attr('rp');u,v,_=g.xyz(g.attr('at'));s=g.sin(g.add(g.mul(u,18.85),g.mul(v,520.)));n=g.noise(rp,200,2);c=g.mix(g.ss(s,-.6,.6),(.09,.07,.048),(.30,.24,.165));return g.done(g.mix(g.mul(g.ss(n,.4,.7),.3),c,(.05,.04,.03)),.95,s,.0014,.1)
def mats_all(I):
    return dict(coat=coat(I),dark=hairy(I,(.009,.007,.006),(.032,.021,.016),'dark'),pale=hairy(I,(.42,.34,.26),(.62,.53,.43),'pale',.8),ear=ear(I),hoof=hoof(I),eye=eye(I),canvas=canvas(I),canvas2=canvas(I,(.34,.25,.15),'canvas2'),blanket=blanket(I),
     leather=strapm(I,(.030,.021,.016),(.060,.038,.026),'leather',(.15,.10,.065)),leather2=strapm(I,(.070,.030,.017),(.125,.058,.032),'leather2',(.24,.14,.08)),halter=strapm(I,(.014,.032,.026),(.026,.050,.040),'halter',(.12,.16,.13)),iron=mats.simple('iron',(.10,.085,.065),(.22,.19,.15),.42,90,.6),rope=rope(I))
