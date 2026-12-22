from scene import *;import mats_c
def cbuild(P,im):
    MAT.clear();MAT.update(mats_c.mats_all(im));obs={}
    for n,p in P.items():
        o=mk(n,p['V'],p['F'],smooth=p['mat'] not in('ironw',));o.data.materials.append(MAT[p['mat']].m);setattr3(o,'rp',p['rp'])
        if p.get('at') is not None:setattr3(o,'at',p['at'])
        if 'cm' in p:setattr3(o,'cm',p['cm'])
        if 'uv' in p: l=o.data.uv_layers.new(name='src');l.data.foreach_set('uv',np.asarray(p['uv'],np.float32).ravel())
        if p['mat'] in('wood','woodp','tyre'): o.data.set_sharp_from_angle(angle=.6)
        obs[n]=o
    return obs
