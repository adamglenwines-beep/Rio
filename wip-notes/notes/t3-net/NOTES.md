# T3-net notes (tartana's net). Read this first, then the brief. Checkout /home/user/wt/sails.
## The plan (25 Dec, first helper)
Everything is a function of ONE clock T (0 to ~60 s) so pause / save / speeds are easy. Men: the clips "net" (forwards = haul, backwards = pay out) and "net_rest" that
kit/props/bigboats/crew.res already has; no new hauling clip needed. Station "net" of crew_play.gd (port rail, men at z -1.05 and -2.05, facing port).
- wind on the PORT beam: the sail lies to starboard, boat drifts to starboard, the net stands off to PORT where the men haul.
- poles: they lie along the port rail (rig.poles). Each man hauls a thin rope (clip "net") that runs his pole out along the rail (an outhaul, as with studdingsail booms), one over the bow, one over the stern.
- timeline: 0 poles out (6 s) / men pay the net out, clip backwards x1.5 (15 s, 7.2 m each) / drift with tight lines ~8 s (this part stretches or shrinks) / poles in FIRST, they bring the net's two ends to the men (5 s) /
  haul (20 s) / bag over the rail, fish spill (4 s).
- net: grid worked out thread by thread by a small C program of its own, then places baked into a texture (as net.res). Inside the rail the net follows the hands' line (kinematic), then a heap.
- men come from tiller and rope to the net place: there is no walking clip; new takes in tools/kit/props/big_boats/crew/moves.py (steps), or see below.
- children: the gozzo's sitting child (kit/props/gozzo) on hatch / stern.
