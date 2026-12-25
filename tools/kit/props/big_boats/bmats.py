"""Wood, paint, canvas and iron of the two big boats (T1). The timber, the worn paint, the rope and the iron are the approved gozzo's own
(../gozzo_new/gmats.py); here are the pieces that a decked boat adds. Every material reads `at` (metres along, across, which piece) and `rp` (where it is)."""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path += [os.path.join(HERE, '../gozzo_new'), os.path.join(HERE, '../../people/new')]
import gmats
from gmats import fr, base, timber, paint, finish, wood, rope, iron

OAK, OAKD, OAKL = (.235, .150, .085), (.110, .066, .038), (.27, .20, .13)


def dirt(g, rp, sc=5.): return g.noise(rp, sc, 5, .65)


def below(g, c, m, rp, z, mid, fine, wl=.045):
    """under the water dull red, weed at the edge, a line of salt just above"""
    v = g.add(z, g.mul(g.sub(mid, .5), .05)); u = g.ss(v, wl+.007, wl-.007); r = g.mix(g.ss(g.noise(rp, 6, 6, .7), .35, .68), (.165, .042, .027), (.090, .030, .022)); r = g.mix(g.mul(g.ss(fine, .5, .7), .5), r, (.22, .115, .08))
    r = g.mix(g.mul(g.ss(z, -.20, .03), g.ss(mid, .36, .60), .8), r, (.055, .066, .028)); c = g.mix(u, c, r); m = g.mul(m, g.sub(1., u))
    sl = g.mul(g.ss(v, wl+.005, wl+.018), g.ss(v, wl+.13, wl+.02), g.ss(fine, .30, .70)); c = g.mix(g.mul(sl, .45), c, (.62, .60, .55)); m = g.mul(m, g.sub(1., g.mul(sl, .45)))
    gn = g.mul(g.ss(v, wl+.005, wl+.012), g.ss(v, wl+.10, wl+.02), g.ss(mid, .42, .6)); c = g.mix(g.mul(gn, .6), c, (.10, .105, .045)); return c, g.mul(m, g.sub(1., g.mul(gn, .6)))


def planking(pw, butt, worn=0.):
    g, rp, l, ac, k, x, y, z = base('hull'); pl = g.mul(ac, 1/pw); n = g.math('FLOOR', pl); f = fr(g, pl); b_ = g.add(g.mul(l, 1/butt), g.mul(n, .37)); kk = g.add(n, g.mul(g.math('FLOOR', b_), 7.)); edge = g.abs(g.sub(f, .5))
    c, h, gr, fi, big = timber(g, rp, l, ac, kk, OAK, OAKD, OAKL); mid = g.noise(rp, 8, 6, .7, .3); fine = g.noise(rp, 45, 4, .65); tiny = g.noise(rp, 150, 3, .6)
    seam = g.ss(edge, .480, .495); bu = g.ss(g.abs(g.sub(fr(g, b_), .5)), .4982, .4994); dmg = g.add(mid, g.mul(g.sub(gr, .5), .55), g.mul(g.sub(tiny, .5), .25)); chip = g.ss(dmg, .650-worn, .685-worn)
    chip = g.mx(chip, g.mul(g.ss(edge, .445, .488), g.ss(g.add(g.noise(rp, 4, 5, .7), g.mul(g.sub(fine, .5), .55)), .585, .645)))
    c, h, m = paint(g, c, h, rp, chip, g.ss(g.noise(g.scale(rp, (1, 1.0, .10)), 7, 5, .65), .52, .75), fine, big)
    pt = fr(g, g.mul(kk, .7548)); c = g.mix(g.mul(m, g.ss(pt, .35, 1.), .30), c, g.mix(1., c, (.80, .78, .74), 'MULTIPLY'))                  # each plank its own shade of the paint
    L = g.mx(seam, bu); c = g.mix(g.mul(L, .72), c, (.05, .04, .03)); h = g.sub(h, g.mul(L, 3.4))
    cs = g.n('ShaderNodeCombineXYZ'); g.link(g.mul(l, 8.), cs.inputs[0]); g.link(g.mul(z, .8), cs.inputs[1]); st = g.mul(g.ss(g.noise(cs.outputs[0], 1., 5, .7), .54, .74), g.ss(z, -.05, .55)); c = g.mix(g.mul(st, .45), c, (.23, .155, .085))
    c, m = below(g, c, m, rp, z, mid, fine); return finish(g, c, g.ss(fine, .3, .7, .50, .74), h, .0024, m, .35)


def rubbed(g, rp, y, gr, tiny, knocks):
    """bare spots where a boat gets them: small ones along the edges, long flakes where something rubs, big ones in a few poor stretches, none between"""
    al = g.scale(rp, (1., .42, 1.)); a = g.noise(al, 16., 5, .7, .3); b = g.noise(al, 5.5, 7, .74, .4); poor = g.ss(g.noise(rp, .85, 3, .55), .54, .68); some = g.ss(g.noise(rp, 2.3, 4, .6), .42, .60); n = g.n('ShaderNodeBevel', samples=8); n.inputs['Radius'].default_value = .030
    geo = g.n('ShaderNodeNewGeometry'); dot = g.n('ShaderNodeVectorMath', operation='DOT_PRODUCT'); g.link(n.outputs[0], dot.inputs[0]); g.link(geo.outputs['Normal'], dot.inputs[1]); edge = g.mul(g.ss(dot.outputs['Value'], .995, .80), some); rub = 0.
    for at, w in knocks: rub = g.mx(rub, g.ss(g.abs(g.sub(y, at)), w, w*.25))
    rag = g.add(g.mul(g.sub(gr, .5), .45), g.mul(g.sub(tiny, .5), .25)); long_ = g.ss(g.add(b, rag, g.mul(rub, .115), g.mul(poor, .085)), .680, .705); small = g.ss(g.add(a, rag, g.mul(edge, .190), g.mul(rub, .060), g.mul(poor, .035)), .700, .730); return g.mx(long_, small)


def painted(name, colour=None, seams=0., wear=.0, z_water=False, across=False, stain=.45, scale=1., knocks=None):
    """painted timber. colour None: white, the game gives it the boat's own; else a colour that stays. seams: boards this wide.
    knocks: a list of (y, half width) where ropes, fenders and hands rub: the paint goes there, at the edges and in a few poor stretches, and stays whole elsewhere"""
    g, rp, l, ac, k, x, y, z = base(name)
    if seams: pl = g.mul(l if across else ac, 1/seams); n = g.math('FLOOR', g.add(pl, .001)); edge = g.abs(g.sub(fr(g, pl), .5)); kk = g.add(k, g.mul(n, 3.)); sm = g.ss(edge, .470, .492)
    else: kk = k; sm = 0.
    c, h, gr, fi, big = timber(g, rp, ac if across else l, l if across else ac, kk, OAK, OAKD, OAKL); mid = g.noise(rp, 10*scale, 6, .7, .3); fine = g.noise(rp, 55, 4, .65); tiny = g.noise(rp, 170, 3, .6)
    c = c if knocks is None else g.mix(.6, c, (.40, .30, .20)); dmg = g.add(mid, g.mul(g.sub(gr, .5), .55), g.mul(g.sub(tiny, .5), .3)); chip = g.ss(dmg, .635-wear, .67-wear) if knocks is None else rubbed(g, rp, y, gr, tiny, knocks); c0, h, m = paint(g, c, h, rp, chip, g.ss(g.noise(rp, 6, 5, .65), .5, .75), fine, big)
    if colour is not None: pc = g.mix(1., c0, tuple(v/.80 for v in colour), 'MULTIPLY'); c = g.mix(m, c, pc); m = 0.
    else: c = c0
    if seams: c = g.mix(g.mul(sm, .7), c, (.03, .022, .016)); h = g.sub(h, g.mul(sm, 2.6)); m = m if colour is not None else g.mul(m, g.sub(1., g.mul(sm, .7)))
    if z_water: c, m = below(g, c, m, rp, z, mid, fine)
    c = g.mix(g.mul(g.ss(dirt(g, rp, 3.), .50, .75), stain), c, g.mix(.7, c, (.07, .052, .036))); return finish(g, c, g.ss(fine, .3, .7, .50, .74), h, .0018, m, .33)


def deck(pw, butt, a, b, c2, pale, path, dark=(.075, .055, .038), bleach=.5, king=False):
    """planks fore and aft with tarred seams, trodden pale where the men walk, dark round the wet places"""
    g, rp, l, ac, k, x, y, z = base('deck'); pl = g.mul(ac, 1/pw); n = g.math('FLOOR', pl); edge = g.abs(g.sub(fr(g, pl), .5)); b_ = g.add(g.mul(l, 1/butt), g.mul(n, .41)); kk = g.add(n, g.mul(g.math('FLOOR', b_), 5.))
    c, h, gr, fi, big = timber(g, rp, l, ac, kk, a, b, c2, .45); tone = fr(g, g.mul(kk, .7548)); c = g.mix(g.ss(tone, .55, 1.), c, g.mix(.42, c, pale)); c = g.mix(g.ss(tone, .40, .0), c, g.mix(.34, c, b))
    w = g.noise(g.scale(rp, (2.4, .55, 1.)), 1.6, 5, .65, .4); foot = g.mul(g.ss(g.abs(g.sub(g.abs(x), path[0])), path[1], path[1]*.25), g.ss(w, .30, .60)); c = g.mix(g.mul(g.mx(foot, g.mul(g.ss(g.noise(rp, 1.7, 5, .7), .45, .70), .6)), bleach), c, pale)
    bl = g.mul(g.ss(g.noise(rp, 2.6, 6, .72, .3), .54, .72), .62); c = g.mix(bl, c, dark); rust = g.mul(g.ss(g.noise(rp, 5.5, 5, .7), .62, .72), .4); c = g.mix(rust, c, (.17, .075, .035))
    sm = g.ss(edge, .460, .482); sm = g.mul(sm, g.ss(ac, pw*.2, pw*.4)) if king else sm             # one broad plank down the middle: a seam there lies on the edge of the sheet and would dot from far off
    s = g.mx(sm, g.ss(g.abs(g.sub(fr(g, b_), .5)), .4975, .4990)); c = g.mix(g.mul(s, .88), c, (.016, .012, .009)); h = g.sub(h, g.mul(s, 2.6))
    f = fr(g, g.mul(l, 1/.62)); nl = g.mul(g.ss(g.abs(g.sub(f, .5)), .016, .008), g.ss(g.abs(g.sub(edge, .27)), .07, .04)); c = g.mix(g.mul(nl, .8), c, (.050, .028, .018)); return finish(g, c, g.ss(gr, .3, .7, .60, .84), h, .0020)


def tarp():
    """tarred canvas: cloths sewn side by side, patched, bleached on the folds"""
    g, rp, l, ac, k, x, y, z = base('tarp'); n = g.noise(rp, 3, 6, .68, .4); f = g.noise(rp, 40, 4, .65); c = g.mix(g.ss(n, .32, .70), (.060, .066, .060), (.135, .138, .118)); c = g.mix(g.mul(g.ss(f, .45, .7), .35), c, (.20, .20, .17))
    se = g.ss(g.abs(g.sub(fr(g, g.mul(l, 1/.61)), .5)), .470, .490); c = g.mix(g.mul(se, .55), c, (.035, .036, .032)); st = g.ss(g.sin(g.mul(ac, 330.)), .2, .9); c = g.mix(g.mul(g.ss(g.abs(g.sub(fr(g, g.mul(l, 1/.61)), .5)), .445, .455), g.ss(g.abs(g.sub(fr(g, g.mul(l, 1/.61)), .5)), .475, .465), st, .6), c, (.36, .33, .26))
    wr = g.noise(g.scale(rp, (1., 3.2, 1.)), 4., 4, .6, 1.2); c = g.mix(g.mul(g.ss(wr, .56, .72), .55), c, (.27, .26, .21)); salt = g.mul(g.ss(g.noise(rp, 1.6, 5, .7), .52, .72), .35); c = g.mix(salt, c, (.33, .32, .28)); return finish(g, c, g.ss(f, .3, .7, .62, .82), g.add(g.mul(wr, 6.), g.mul(se, 1.2), g.mul(f, .3)), .004)


def coat():
    g, rp, l, ac, k, x, y, z = base('coat'); n = g.noise(rp, 9, 5, .65); return finish(g, g.mix(g.ss(n, .35, .68), (.20, .17, .125), (.085, .070, .052)), .82, g.add(g.sin(g.mul(ac, 40.)), n), .004)


def mast():
    """a pine pole, oiled, worn pale where the yard's hoop runs, iron bands, tar at the head"""
    g, rp, l, ac, k, x, y, z = base('mast'); c, h, gr, fi, big = timber(g, rp, l, ac, k, (.36, .235, .128), (.215, .134, .070), (.41, .29, .175), .4, .9); w = g.noise(g.scale(rp, (6., 6., .7)), 1., 5, .65); c = g.mix(g.mul(g.ss(w, .45, .7), .55), c, (.55, .43, .29))
    b = g.ss(g.abs(g.sub(l, 1.55)), .040, .036); c = g.mix(b, c, (.060, .048, .040)); h = g.add(h, g.mul(b, 2.)); return finish(g, c, g.ss(gr, .3, .7, .48, .70), h, .0018)


def cask():
    g, rp, l, ac, k, x, y, z = base('cask'); n = g.math('FLOOR', g.mul(ac, 1/.105)); e = g.abs(g.sub(fr(g, g.mul(ac, 1/.105)), .5)); c, h, gr, fi, big = timber(g, rp, l, ac, g.add(n, k), (.25, .155, .085), (.13, .076, .042), (.30, .21, .13)); s = g.ss(e, .455, .485); return finish(g, g.mix(g.mul(s, .8), c, (.02, .014, .01)), .7, g.sub(h, g.mul(s, 2.)), .002)


def net():
    """tanned net gathered in long folds: cords of the mesh light on the folds' backs, dark between them"""
    g, rp, l, ac, k, x, y, z = base('net'); big = g.noise(rp, 1.5, 4, .6, .5); w = g.noise(rp, 4., 4, .6); w2 = g.noise(rp, 26., 4, .65); ph = g.add(g.mul(ac, 21.), g.mul(l, 17.), g.mul(big, 34.), g.mul(w, 5.)); s = g.abs(g.sin(ph)); s2 = g.abs(g.sin(g.add(g.mul(ph, 2.7), g.mul(w, 9.)))); fold = g.add(g.mul(s, .72), g.mul(s2, .28))
    f = 74.; u = g.add(l, g.mul(w, .13)); v = g.add(ac, g.mul(big, .13)); a = g.abs(g.sin(g.mul(g.add(u, v), f))); b = g.abs(g.sin(g.mul(g.sub(u, v), f))); cord = g.ss(g.mn(a, b), .34, .10)
    c = g.mix(g.ss(big, .35, .66), (.33, .150, .075), (.225, .105, .058)); c = g.mix(g.mul(g.ss(w, .52, .70), .5), c, (.38, .225, .125)); c = g.mix(g.mul(cord, .55), c, (.55, .34, .20)); c = g.mix(g.mul(g.sub(1., cord), g.ss(w2, .35, .65), .55), c, (.055, .028, .018)); c = g.mix(g.mul(g.ss(fold, .46, .10), .90), c, (.022, .013, .010))
    return finish(g, c, .93, g.add(g.mul(fold, 9.), g.mul(cord, 1.0), g.mul(w2, .5)), .0065, 0., .12)


def cork(): g, rp, l, ac, k, x, y, z = base('cork'); n = g.noise(rp, 30, 5, .7); return finish(g, g.mix(g.ss(n, .35, .65), (.60, .42, .24), (.36, .22, .11)), .85, n, .002)


def flat(name, c, r): g, rp, l, ac, k, x, y, z = base(name); n = g.noise(rp, 6, 4, .6); return finish(g, g.mix(n, c, tuple(v*.45 for v in c)), r, n, .0005)


def all(name):
    if name == 'tartana_half':                               # new wood, not yet painted or trodden
        new = ((.52, .350, .185), (.36, .225, .110), (.60, .43, .25)); f = wood('fresh', *new, (.55, .78), None, dirt=.18); g, rp, l, ac, k, x, y, z = base('freshplank'); n = g.math('FLOOR', g.mul(ac, 1/.135)); e = g.abs(g.sub(fr(g, g.mul(ac, 1/.135)), .5)); kk = g.add(n, g.mul(g.math('FLOOR', g.add(g.mul(l, 1/2.6), g.mul(n, .37))), 7.))
        c, h, gr, fi, big = timber(g, rp, l, ac, kk, *new, .2); s = g.ss(e, .478, .494); s = g.mx(s, g.ss(g.abs(g.sub(fr(g, g.add(g.mul(l, 1/2.6), g.mul(n, .37))), .5)), .4980, .4992)); return dict(fresh=f, freshplank=finish(g, g.mix(g.mul(s, .85), c, (.03, .02, .012)), g.ss(gr, .3, .7, .55, .78), g.sub(h, g.mul(s, 3.)), .002), spar=wood('spar', (.31, .200, .112), (.170, .102, .055), (.37, .26, .16), (.5, .74)))
    big = name == 'leudo'; red = (.33, .070, .040)
    rb = [(-z, w) for z, w in ((2.6, .30), (-2.7, .30), (.15, .16), (-.55, .16), (-1.25, .16), (-5.2, .26), (-5.75, .30))] if big else None          # fenders, shrouds, sheet and the aft cleat (hull.py)
    return dict(hull=planking(.165 if big else .135, 3.4 if big else 2.6), strake=painted('strake', stain=.25, wear=.01, knocks=rb), stem=painted('stem', z_water=True), rudder=painted('rudder', z_water=True, seams=.30 if big else .22),
        bulwark=painted('bulwark', red if big else None, seams=.24 if big else .21, wear=.03), post=painted('post', red if big else None, wear=.05), waterway=painted('waterway', wear=.07),
        rail=painted('rail', knocks=rb) if big else wood('rail', (.34, .215, .120), (.185, .112, .060), (.38, .27, .17), (.45, .68), 'rail', (.50, .38, .25)),
        deck=deck(.150, 4.2, (.40, .275, .155), (.250, .160, .085), (.47, .345, .205), (.62, .49, .325), (1.25, .60), bleach=.62, king=True) if big else deck(.115, 3.0, (.235, .185, .135), (.140, .105, .073), (.30, .25, .19), (.40, .355, .285), (.98, .42)),
        coaming=painted('coaming', red if big else None, wear=.03), lid=painted('lid', wear=.02, knocks=[] if big else None), tarp=tarp(), hold=flat('hold', (.012, .009, .007), .95), hole=flat('hole', (.016, .012, .010), .9), coat=coat(), mast=mast(),
        spar=wood('spar', (.31, .200, .112), (.170, .102, .055), (.37, .26, .16), (.5, .74), 'rail', (.47, .355, .23)), cask=cask(), net=net(), cork=cork(), rope=rope(), iron=iron())
