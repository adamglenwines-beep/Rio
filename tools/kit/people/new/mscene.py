from scene import *;import mats_m
def mbuild(P):
    MAT.clear();MAT.update(mats_m.mats_all({}));obs={}
    for n,p in P.items():
        o=mk(n,p['V'],p['F']);o.data.materials.append(MAT[p['mat']].m);setattr3(o,'rp',p['rp'])
        if p.get('at') is not None:setattr3(o,'at',p['at'])
        if 'cm' in p:setattr3(o,'cm',p['cm'])
        if n[:3] in('bag','rol','clo'): md=o.modifiers.new('s','SUBSURF');md.levels=md.render_levels=1
        obs[n]=o
    return obs
