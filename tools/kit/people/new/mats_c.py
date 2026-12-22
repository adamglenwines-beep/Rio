import mats,mats_m,numpy as np,bpy
def wood(name,a,b,c2,paint=None,I=None):
    """weathered timber; at = (metres along, metres across, a number for each piece)"""
    g=mats.G(name);rp=g.attr('rp');at=g.attr('at');l,ac,k=g.xyz(at)
    cb=g.n('ShaderNodeCombineXYZ');g.link(g.add(g.mul(l,2.2),g.mul(k,3.71)),cb.inputs[0]);g.link(g.mul(ac,46.),cb.inputs[1]);g.link(g.mul(k,1.37),cb.inputs[2]);v=cb.outputs[0]
    gr=g.noise(v,1.,6,.68,.8);cb2=g.n('ShaderNodeCombineXYZ');g.link(g.add(g.mul(l,9.),g.mul(k,1.9)),cb2.inputs[0]);g.link(g.mul(ac,260.),cb2.inputs[1]);g.link(k,cb2.inputs[2]);fi=g.noise(cb2.outputs[0],1.,3,.6)
    tone=g.math('FRACT',g.mul(k,.6180));big=g.noise(rp,7,5,.65);mid=g.noise(rp,30,5,.65)
    c=g.mix(g.ss(gr,.34,.66),a,b);c=g.mix(g.mul(tone,.45),c,c2);c=g.mix(g.mul(g.ss(fi,.50,.34),.6),c,g.mix(.75,c,(.018,.013,.009)))
    crack=g.mul(g.ss(gr,.33,.26),g.ss(fi,.6,.4));c=g.mix(g.mul(crack,.8),c,(.012,.008,.006));c=g.mix(g.mul(g.ss(big,.5,.72),.5),c,g.mix(.6,c,(.03,.022,.015)))
    h=g.sub(g.add(g.mul(gr,1.6),g.mul(fi,.8)),g.mul(crack,2.))
    if paint:
        p=g.ss(g.add(g.noise(rp,16,6,.7),g.mul(g.sub(gr,.5),.5)),.38,.50);pc=g.mix(g.ss(mid,.35,.7),paint[0],paint[1]);c=g.mix(g.mul(p,.86),c,pc);h=g.add(h,g.mul(p,.9))
    x,y,z=g.xyz(rp);mud=g.mul(g.ss(z,.75,.15),g.ss(mid,.36,.6));c=g.mix(g.mul(mud,.55),c,(.115,.082,.052))
    return g.done(c,g.ss(gr,.3,.7,.74,.92),h,.0016,.2)
def collar(I):
    g=mats.G('collar');rp=g.attr('rp');l,v,_=g.xyz(g.attr('at'));n=g.noise(rp,40,6,.7);n2=g.noise(rp,180,4);c=g.mix(g.ss(n,.35,.7),(.050,.030,.020),(.098,.056,.034));c=g.mix(g.mul(g.ss(n2,.5,.72),.5),c,(.19,.12,.075));s=g.ss(g.abs(g.sub(g.math('FRACT',g.mul(l,9.)),.5)),.03,.09);c=g.mix(g.mul(g.sub(1.,s),.55),c,(.02,.012,.008));return g.done(c,g.ss(n2,.3,.7,.5,.72),g.add(g.mul(n2,.6),g.mul(s,1.2)),.0016,.35)
def pad(I):
    g=mats.G('pad');rp=g.attr('rp');u,v,_=g.xyz(g.attr('at'));n=g.noise(rp,34,6,.7);n2=g.noise(rp,180,4);c=g.mix(g.ss(n,.35,.7),(.040,.025,.017),(.085,.050,.031));c=g.mix(g.mul(g.ss(n2,.5,.72),.5),c,(.17,.11,.07));q=g.mn(g.abs(g.sub(g.math('FRACT',g.mul(u,7.)),.5)),g.abs(g.sub(g.math('FRACT',g.mul(v,3.)),.5)));s=g.ss(q,.02,.10);c=g.mix(g.mul(g.sub(1.,s),.6),c,(.018,.011,.007));return g.done(c,.6,g.add(g.mul(n2,.6),g.mul(s,1.6)),.002,.35)
def cover(I):
    """old canvas: seams over the hoops, stains, a few patches"""
    g=mats.G('cover');rp=g.attr('rp');u,v,_=g.xyz(g.attr('at'));x,y,z,w=mats.cloth_common(g,rp);big=g.noise(rp,5,6,.65);mid=g.noise(rp,17,6,.68,.5);fine=g.noise(rp,130,3);base=(.42,.335,.225)
    c=g.mix(g.ss(big,.32,.68),tuple(k*1.12 for k in base),tuple(k*q for k,q in zip(base,(.74,.66,.56))));c=g.mix(g.mul(g.ss(mid,.48,.70),.6),c,(.215,.14,.075));c=g.mix(g.mul(g.ss(fine,.42,.7),.28),c,tuple(k*.55 for k in base))
    e=g.mn(u,g.sub(1.,u));c=g.mix(g.mul(g.ss(e,.16,.0),g.ss(mid,.3,.6),.7),c,(.17,.115,.066));h=g.add(g.mul(w,1.),g.mul(g.noise(g.scale(rp,(.6,1,1)),24,4,.55,1.4),4.))
    s=g.ss(g.abs(g.sub(g.math('FRACT',g.add(g.mul(v,4.),.02)),.02)),.004,.012);c=g.mix(g.mul(g.sub(1.,s),.45),c,(.12,.08,.045));h=g.add(h,g.mul(s,1.6))
    for pu,pv,pw,ph,col in ((.24,.17,.035,.040,(.30,.215,.125)),(.70,.62,.042,.036,(.34,.265,.17)),(.33,.80,.030,.034,(.24,.165,.10)),(.80,.30,.034,.044,(.27,.20,.125))):
        d=g.mx(g.mul(g.abs(g.sub(u,pu)),1/pw),g.mul(g.abs(g.sub(v,pv)),1/ph));m_=g.ss(d,1.0,.97);c=g.mix(g.mul(m_,.8),c,g.mix(g.ss(mid,.35,.65),col,tuple(k*.7 for k in col)));h=g.add(h,g.mul(m_,1.8));st=g.mul(g.ss(g.abs(g.sub(d,.88)),.05,.02),g.ss(g.sin(g.mul(g.add(u,g.mul(v,.8)),900.)),-.2,.3));c=g.mix(g.mul(st,.7),c,(.06,.042,.026))
    return g.done(c,.93,h,.0013,.14)
def tyre(I):
    g=mats.G('tyre');rp=g.attr('rp');n=g.noise(rp,38,6,.7);n2=g.noise(rp,210,4,.6);c=g.mix(g.ss(n,.38,.66),(.070,.062,.056),(.115,.066,.038));c=g.mix(g.mul(g.ss(n2,.5,.7),.5),c,(.19,.165,.14));return g.done(c,g.ss(n2,.3,.7,.42,.72),n2,.0009,.5)
def image(name,files):
    g=mats.G('img_'+name);uv=g.n('ShaderNodeAttribute',attribute_name='src').outputs['Vector'];o=[]
    for f,cs in zip(files,('sRGB','Non-Color')):
        t=g.n('ShaderNodeTexImage');t.image=bpy.data.images.load(f);t.image.colorspace_settings.name=cs;g.link(uv,t.inputs[0]);o.append(t.outputs[0])
    g.done(o[0],.88,None,0,.2);nm=g.n('ShaderNodeNormalMap',uv_map='src');g.link(o[1],nm.inputs['Color']);g.link(nm.outputs[0],g.bs.inputs['Normal']);return g
def mats_all(im):
    M=mats_m.mats_all({});I={}
    M.update(wood=wood('wood',(.172,.153,.126),(.080,.069,.056),(.225,.208,.178)),woodw=wood('woodw',(.160,.132,.100),(.076,.060,.045),(.205,.180,.145)),cover=cover(I),woodp=wood('woodp',(.17,.125,.085),(.085,.058,.038),(.20,.165,.125),paint=((.125,.030,.020),(.19,.058,.036))),tyre=tyre(I),ironw=mats.simple('ironw',(.050,.043,.038),(.125,.078,.050),.5,60,.5),collar=collar(I),pad=pad(I))
    for k,f in im.items(): M['img:'+k]=image(k,f)
    return M
