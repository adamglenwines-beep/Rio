"""Wood, paint, canvas and iron of the two big boats (T1). The timber, the worn paint, the rope and the iron are the approved gozzo's own
(../gozzo_new/gmats.py); here are the pieces that a decked boat adds. Every material reads `at` (metres along, across, which piece) and `rp` (where it is)."""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, '../gozzo_new'), os.path.join(HERE, '../../people/new')]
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


def painted(name, colour=None, seams=0., wear=.0, z_water=False, across=False, stain=.45, scale=1.):
    """painted timber. colour None: white, the game gives it the boat's own; else a colour that stays. seams: boards this wide"""
    g, rp, l, ac, k, x, y, z = base(name)
    if seams: pl = g.mul(l if across else ac, 1/seams); n = g.math('FLOOR', g.add(pl, .001)); edge = g.abs(g.sub(fr(g, pl), .5)); kk = g.add(k, g.mul(n, 3.)); sm = g.ss(edge, .470, .492)
    else: kk = k; sm = 0.
    c, h, gr, fi, big = timber(g, rp, ac if across else l, l if across else ac, kk, OAK, OAKD, OAKL); mid = g.noise(rp, 10*scale, 6, .7, .3); fine = g.noise(rp, 55, 4, .65); tiny = g.noise(rp, 170, 3, .6)
    dmg = g.add(mid, g.mul(g.sub(gr, .5), .55), g.mul(g.sub(tiny, .5), .3)); chip = g.ss(dmg, .635-wear, .67-wear); c0, h, m = paint(g, c, h, rp, chip, g.ss(g.noise(rp, 6, 5, .65), .5, .75), fine, big)
    if colour is not None: pc = g.mix(1., c0, tuple(v/.80 for v in colour), 'MULTIPLY'); c = g.mix(m, c, pc); m = 0.
    else: c = c0
    if seams: c = g.mix(g.mul(sm, .7), c, (.03, .022, .016)); h = g.sub(h, g.mul(sm, 2.6)); m = m if colour is not None else g.mul(m, g.sub(1., g.mul(sm, .7)))
    if z_water: c, m = below(g, c, m, rp, z, mid, fine)
    c = g.mix(g.mul(g.ss(dirt(g, rp, 3.), .50, .75), stain), c, g.mix(.7, c, (.07, .052, .036))); return finish(g, c, g.ss(fine, .3, .7, .50, .74), h, .0018, m, .33)


def deck(pw, butt, a, b, c2, pale, path, dark=(.075, .055, .038), bleach=.5):
    """planks fore and aft with tarred seams, trodden pale where the men walk, dark round the wet places"""
    g, rp, l, ac, k, x, y, z = base('deck'); pl = g.mul(ac, 1/pw); n = g.math('FLOOR', pl); edge = g.abs(g.sub(fr(g, pl), .5)); b_ = g.add(g.mul(l, 1/butt), g.mul(n, .41)); kk = g.add(n, g.mul(g.math('FLOOR', b_), 5.))
    c, h, gr, fi, big = timber(g, rp, l, ac, kk, a, b, c2, .45); tone = fr(g, g.mul(kk, .7548)); c = g.mix(g.ss(tone, .55, 1.), c, g.mix(.42, c, pale)); c = g.mix(g.ss(tone, .40, .0), c, g.mix(.34, c, b))
    w = g.noise(g.scale(rp, (2.4, .55, 1.)), 1.6, 5, .65, .4); foot = g.mul(g.ss(g.abs(g.sub(g.abs(x), path[0])), path[1], path[1]*.25), g.ss(w, .30, .60)); c = g.mix(g.mul(g.mx(foot, g.mul(g.ss(g.noise(rp, 1.7, 5, .7), .45, .70), .6)), bleach), c, pale)
    bl = g.mul(g.ss(g.noise(rp, 2.6, 6, .72, .3), .54, .72), .62); c = g.mix(bl, c, dark); rust = g.mul(g.ss(g.noise(rp, 5.5, 5, .7), .62, .72), .4); c = g.mix(rust, c, (.17, .075, .035))
    s = g.mx(g.ss(edge, .460, .482), g.ss(g.abs(g.sub(fr(g, b_), .5)), .4975, .4990)); c = g.mix(g.mul(s, .88), c, (.016, .012, .009)); h = g.sub(h, g.mul(s, 2.6))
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
    g, rp, l, ac, k, x, y, z = base('mast'); c, h, gr, fi, big = timber(g, rp, l, ac, k, (.42, .275, .140), (.255, .155, .075), (.47, .33, .19), .35, .9); w = g.noise(g.scale(rp, (6., 6., .7)), 1., 5, .65); c = g.mix(g.mul(g.ss(w, .45, .7), .55), c, (.55, .43, .29))
    b = g.ss(g.abs(g.sub(fr(g, g.mul(l, 1/2.15)), .5)), .0165, .0145); c = g.mix(b, c, (.060, .048, .040)); h = g.add(h, g.mul(b, 2.)); return finish(g, c, g.ss(gr, .3, .7, .48, .70), h, .0018)


def cask():
    g, rp, l, ac, k, x, y, z = base('cask'); n = g.math('FLOOR', g.mul(ac, 1/.105)); e = g.abs(g.sub(fr(g, g.mul(ac, 1/.105)), .5)); c, h, gr, fi, big = timber(g, rp, l, ac, g.add(n, k), (.25, .155, .085), (.13, .076, .042), (.30, .21, .13)); s = g.ss(e, .455, .485); return finish(g, g.mix(g.mul(s, .8), c, (.02, .014, .01)), .7, g.sub(h, g.mul(s, 2.)), .002)


def net():
    """tanned net in folds: brown-red cords, dark between them"""
    g, rp, l, ac, k, x, y, z = base('net'); big = g.noise(rp, 2.2, 5, .65, .6); w = g.noise(rp, 5., 4, .6); fold = g.sin(g.add(g.mul(ac, 38.), g.mul(l, 11.), g.mul(w, 26.))); u = g.add(g.mul(l, 1.), g.mul(w, .10)); v = g.add(ac, g.mul(big, .12)); f = 200.
    a = g.abs(g.sin(g.mul(g.add(u, v), f))); b = g.abs(g.sin(g.mul(g.sub(u, v), f))); mesh = g.ss(g.mn(a, b), .42, .12); c = g.mix(g.ss(big, .35, .66), (.255, .105, .052), (.155, .068, .040)); c = g.mix(g.mul(g.ss(w, .50, .70), .5), c, (.32, .175, .095)); c = g.mix(g.mul(g.ss(fold, -.1, -.95), .78), c, (.030, .016, .011)); c = g.mix(g.mul(g.sub(1., mesh), .50), c, (.040, .020, .013))
    return finish(g, c, .92, g.add(g.mul(fold, 4.), g.mul(mesh, 1.2)), .0050, 0., .12)


def cork(): g, rp, l, ac, k, x, y, z = base('cork'); n = g.noise(rp, 30, 5, .7); return finish(g, g.mix(g.ss(n, .35, .65), (.60, .42, .24), (.36, .22, .11)), .85, n, .002)


def flat(name, c, r): g, rp, l, ac, k, x, y, z = base(name); n = g.noise(rp, 6, 4, .6); return finish(g, g.mix(n, c, tuple(v*.45 for v in c)), r, n, .0005)


def all(name):
    big = name == 'leudo'; red = (.33, .070, .040)
    return dict(hull=planking(.165 if big else .135, 3.4 if big else 2.6), strake=painted('strake', stain=.25, wear=.01), stem=painted('stem', z_water=True), rudder=painted('rudder', z_water=True, seams=.30 if big else .22),
        bulwark=painted('bulwark', red if big else None, seams=.24 if big else .21, wear=.03), post=painted('post', red if big else None, wear=.05), waterway=painted('waterway', wear=.07),
        rail=painted('rail', wear=.045) if big else wood('rail', (.34, .215, .120), (.185, .112, .060), (.38, .27, .17), (.45, .68), 'rail', (.50, .38, .25)),
        deck=deck(.150, 4.2, (.40, .275, .155), (.250, .160, .085), (.47, .345, .205), (.62, .49, .325), (1.25, .60), bleach=.62) if big else deck(.115, 3.0, (.235, .185, .135), (.140, .105, .073), (.30, .25, .19), (.40, .355, .285), (.98, .42)),
        coaming=painted('coaming', red if big else None, wear=.03), lid=painted('lid', wear=.02), tarp=tarp(), hold=flat('hold', (.012, .009, .007), .95), hole=flat('hole', (.016, .012, .010), .9), coat=coat(), mast=mast(),
        spar=wood('spar', (.31, .200, .112), (.170, .102, .055), (.37, .26, .16), (.5, .74), 'rail', (.47, .355, .23)), cask=cask(), net=net(), cork=cork(), rope=rope(), iron=iron())
