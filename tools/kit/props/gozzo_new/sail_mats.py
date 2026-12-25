"""T4: wood, paint and iron of the sailing gozzo's mast, rudder and tiller: the gozzo's own (gmats.py), so that they belong to its hull."""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path += [HERE, os.path.join(HERE, '../../people/new')]
import gmats
from gmats import base, timber, paint, finish, wood, iron, oar


def mast():
    """an oiled round spar: long grain, split a little in the sun, rubbed pale where the yard goes up and down, dark with hands and wet at its foot"""
    g, rp, l, ac, k, x, y, z = base('mast'); c, h, gr, fi, big = timber(g, rp, l, ac, k, (.335, .225, .128), (.205, .128, .070), (.38, .28, .17), .45, .9); mid = g.noise(rp, 9, 6, .7, .3); long_ = g.noise(g.scale(rp, (6., 6., .9)), 1.6, 5, .65)
    c = g.mix(g.mul(g.ss(long_, .50, .72), .5), c, (.44, .35, .235))                                                       # bleached stretches
    rub = g.mul(g.ss(z, 2.45, 2.85), g.ss(z, 3.28, 3.10), g.ss(mid, .30, .62)); c = g.mix(g.mul(rub, .55), c, (.47, .37, .245))
    hand = g.mul(g.ss(z, .35, .60), g.ss(z, 1.35, 1.05)); c = g.mix(g.mul(hand, .38), c, (.135, .086, .050)); wet = g.ss(g.add(z, g.mul(g.sub(mid, .5), .16)), .22, -.05); c = g.mix(g.mul(wet, .60), c, (.055, .038, .024))
    check = g.mul(g.ss(g.abs(g.sub(gmats.fr(g, g.mul(ac, 1/.13)), .5)), .035, .010), g.ss(g.noise(g.scale(rp, (.6, .6, 1.3)), 2.2, 3, .6, .2), .54, .60)); c = g.mix(g.mul(check, .8), c, (.030, .020, .013))   # long splits
    return finish(g, c, g.ss(gr, .3, .7, .52, .76), g.sub(h, g.mul(check, 2.2)), .0013)


def rudder():
    """painted planks as the sternpost is: worn to the wood at the edges and at the head, red below the water, weed and salt at the line"""
    g, rp, l, ac, k, x, y, z = base('rudder'); pl = g.mul(g.add(ac, .10), 1/.128); n = g.math('FLOOR', pl); f = gmats.fr(g, pl); edge = g.abs(g.sub(f, .5))
    c, h, gr, fi, big = timber(g, rp, l, ac, g.add(k, n), (.235, .150, .085), (.110, .066, .038), (.27, .20, .13)); mid = g.noise(rp, 13, 6, .7, .3); fine = g.noise(rp, 60, 4, .65); tiny = g.noise(rp, 190, 3, .6)
    seam = g.ss(edge, .478, .494); dmg = g.add(mid, g.mul(g.sub(gr, .5), .55), g.mul(g.sub(tiny, .5), .25), g.mul(g.ss(z, .86, 1.02), .20), g.mul(g.ss(edge, .44, .49), .06)); chip = g.ss(dmg, .625, .66)
    c, h, m = paint(g, c, h, rp, chip, g.ss(g.noise(rp, 8, 5, .65), .5, .75), fine, big); c = g.mix(g.mul(seam, .60), c, (.05, .04, .03)); h = g.sub(h, g.mul(seam, 2.8))
    wl = g.add(z, g.mul(g.sub(mid, .5), .03)); u = g.ss(wl, .052, .040); r = g.mix(g.ss(g.noise(rp, 8, 6, .7), .35, .68), (.150, .040, .026), (.085, .030, .022)); r = g.mix(g.mul(g.ss(fine, .5, .7), .5), r, (.22, .115, .08)); r = g.mix(g.mul(g.ss(z, -.12, .03), g.ss(mid, .36, .60), .8), r, (.055, .066, .028))
    c = g.mix(u, c, r); m = g.mul(m, g.sub(1., u)); sl = g.mul(g.ss(wl, .050, .062), g.ss(wl, .14, .065), g.ss(fine, .30, .70)); c = g.mix(g.mul(sl, .45), c, (.62, .60, .55)); m = g.mul(m, g.sub(1., g.mul(sl, .45)))
    gn = g.mul(g.ss(wl, .050, .055), g.ss(wl, .115, .06), g.ss(mid, .42, .6)); c = g.mix(g.mul(gn, .6), c, (.10, .105, .045)); m = g.mul(m, g.sub(1., g.mul(gn, .6)))
    return finish(g, c, g.ss(fine, .3, .7, .50, .74), h, .0014, m, .35)


def tiller():
    g, rp, l, ac, k, x, y, z = base('tiller'); c, h, gr, fi, big = timber(g, rp, l, ac, k, (.31, .195, .105), (.18, .108, .056), (.36, .25, .15), .4); mid = g.noise(rp, 14, 6, .7, .3)
    hand = g.ss(y, 2.75, 2.45); c = g.mix(g.mul(hand, .55), c, (.115, .068, .038)); return finish(g, c, g.sub(g.ss(gr, .3, .7, .52, .74), g.mul(hand, .16)), h, .0012)


def all():
    return dict(mast=mast(), rudder=rudder(), tiller=tiller(), oar=oar(), iron=iron(), fitting=wood('fitting', (.285, .180, .100), (.155, .095, .052), (.33, .235, .15), (.50, .72), 'rail', (.44, .335, .215)))
