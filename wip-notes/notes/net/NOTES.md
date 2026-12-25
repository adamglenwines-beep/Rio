# FROM THE LEAD, 24 Dec 05:20 UTC: before you begin a new try (or the last check), merge the finished trips into this branch
The second half of H1 is done on branch **wt-gozzo2** (commit 047d31ef or later; it holds v1.360 to v1.362 too). `git merge wt-gozzo2` in this checkout, first thing.
- Clashes: `claude/engine-facts.md` (keep both sides) and `_sail_boats` in `godot/scripts/plot_field.gd` (keep the trips' new lines: `own`, `spot`, `course`, "turning"; put your lines round them).
- Each boat now has its own hours. `field.fishing_day().fishing(boat)` gives {now, since, until, clock} in seconds of the day ({} = no trip): from when until when it fishes. Use that
  instead of counting towards `S.back_from`: about 60 s at normal speed (48 to 65 in the late save, sometimes only 20 to 30), swinging round for home in the last 7 s.
- The boat has to be home at the second its fish lands, so it can **not** wait for the net: begin a throw only when it can be ended before `until` minus those 7 s; in a short time one
  throw, or none. `behind()` (a boat that waits for its net) should then never be needed at normal speed; keep it only as a last resort at the faster speeds.
- After the merge: import, `tests.sh net fish_trips gozzo sea_traffic mooring ramp`, and `--qa=res://tests/qa/fishing_day.gd --qasave=late` (headless; how: gozzo2/NOTES.md) must still say 0 faults.
- Please commit every half hour: a lost machine would lose the rest.

# H2, throwing the net: notes (branch wt-net, checkout /home/user/wt/net)

Workshop: venv/, w/, g/ as the lead made them (24 Dec 01:02); n/ -> tools/kit/props/gozzo_new/net (my scripts). Run: `./run.sh ../n/<script>.py`.
Steps: solid.py (boat as distances, once) -> poses.py (cast.py = the choreography, fig.py = the figure) 1 min -> netsim.py (net.c -> net.so) 35 s -> dress.py (clothes) ~10 min, in the background
-> look.py from to cams fps name cols scale (quick film + rows, bare or dressed). rast.so from rast.c.
Layout chosen: child and crate mirrored (child at -x, crate at +x), net heap on the floor just forward of the middle seat, he throws over +X, line heap at x -.45 y .56.
Three parts on one clock: UP 0-5, CAST 5-30.4 (loops on itself), DOWN 30.4-35.
Plan for the game: positions of each moment in textures (VAT), one mesh for him, one for net; clip time from a rules script; splashes/ripples/drips in shaders.

24 Dec, later: the game side is in. moments.py -> net.bin; bake_net.gd -> godot/kit/props/gozzo/net.res; check.py = the numbers (hands, feet, through bodies, joins).
Rules scripts/net_throw.gd, drawing scripts/net_show.gd, data/net.json, tests/net_test.gd. Films: ./shoot.sh name fps --view=close,man2 --from= --to= (goes on by itself when killed for memory; ON=1 keeps what is there);
sheet.py dir out.jpg from fps t0 t1 step cols width. Must be named extras.py, never parts.py.

## Last round before handing over (24 Dec, ~11:40)
- Merged v1.367 and v1.368 (H1 as published: through a made-up commit with wt-gozzo2 as 2nd parent, so nothing was lost). `git diff godot-v1` = H2 only.
- Found in a film by the game's own clock (`--real --view=trip`): oars laid in, put out, laid in again at arrival, for boats from a ramp
  (their own day runs faster on the way out). Mended: GozzoNew.time_left takes the plain day too; NetThrow.comes(left, stay) only lays them in if a throw fits.
  net_day.gd counts "oars laid in for nothing": 0 everywhere (slow, night + ramp, fast).
- Net clears the night boat's lamp by 2.03 m (net_test). 97 rule tests pass after the merges. Day check: 0 faults, 12 throws, same landed fish.
- Films in out/: net-close, net-side, net-40m, net-150m (.mp4), rows-*.jpg.
- 24 Dec ~17:15: final commit dd972ed6 on wt-net, on top of v1.379. Timing: pictures 727/787/944 ms with nets, 775/778/977 without (near, 40 m, usual; software renderer);
  script +0.46 ms a frame with nine boats all throwing. Mended last: a gap in the landing disc on a bent swell (net_under.gdshader, `spread`).
- Not done: the night film with the lamp lit (queue); command: LIMIT=3500 ./shoot.sh N_lit 12 --view=side --night --from=9.5 --to=15.5

## 24 Dec 22:50 UTC, from the lead: IF YOU START NOW, READ THIS
The helper that mended the first judge's faults (second try) was cut off by a usage limit at about 17:48 and the machine was restarted. What it had done so far is commit 37845322 on wt-net
(`git show --stat 37845322`): changed net_show.gd, the net's shaders, water.gdshader, bake_net.gd, cast.py, moments.py, net.c, netsim.py. Read that diff first, look whether it runs, keep what is good and go on from there; do not start from nothing.

## Try 2, second helper (from 24 Dec 22:50)
- net.so must be built with ./cc.sh (n/ is a symlink: `cc -o ../net.so` lands in the repo). New check: ./run.sh ../n/cross.py (threads through the seat, his legs in it).
- Seat: threads now collide too (net.c), 0 threads clean through (before 407 and 126). His port leg never was in the seat (nearest point is behind its edge, y > .20): only the view made it look so.
- Haul: HEAVY sink, more air drag on a wet net, third lift slower. Order: poses.py -> netsim.py -> cross.py -> dress.py (10 min) -> moments.py -> check.py -> bake (godot/tools/bake_net.gd) -> shoot.sh.
- Quick look without the queue: ./stage.sh name --view=close,side,man,man2,crate --from= --to= --step= (OpenGL, tests/qa/net_stage.gd; no swell, no rings).
- ./run.sh ../n/full.py: hands and net on the full movement (all frames); check.py = as the game plays it. The net now collides with his CLOTHES (dressed.npz) and bare forearms, so dress.py before netsim.py if the poses change.
- The ring on the water was gone in one bake: `first` in moments.py had been overwritten. Now `touched`. If the ring is missing, print parts.first (must be about 0..6.28, 0).
- moments.py LIM: net .085 and line .14: net.bin 35.5 MB (was 44.7), the hands' numbers unchanged.
- Several films in one PC run: put lines of arguments in f/<name>.list, e.g. `--name=pair --rate=24 --fps=12 --real --view=pair,pair_near --from=-4 --draw=16 --to=40`; --rate = the --fixed-fps of the run (fps*views given to shoot.sh).
- net_throw.gd: `early` (gets up 6 s before his last chance), gathers a little faster too, `least` 1.2 s between neighbours' throws or no throw. All seven boats in the bay of the new town now throw (before: one or two sat idle).

## 25 Dec 01:40 UTC, from the lead: films cost everybody's time
Films A, B, C and T of try 2 held the one big place of this machine for two hours. From now on: work on the net's shape, its fall, the haul and his body in a **small scene of your own** (ENV.md, last part:
~1.5 GB, starts in seconds, runs beside the others; the gozzo, its crew and the net made by the game's scripts, on the sea of `tests/qa/wakes_bench.gd` or `sailing_sea.gd` in /home/user/wt/sails, which has the
game's own water colours), 640x360 at 12 pictures a second, only the seconds in question. Then ONE film in the whole game per try, at most ten minutes: one throw close by with the camera low, the same throw
from 40 m, and four seconds of two neighbours. The judge: look at the films that are there (out/, f/) before asking for one of your own, and film only what they do not show.
- 25 Dec ~03:00: films and rows for the handover in out2/ (made with f/A.list, B.list, C.list; frames f/B, f/C). mk.sh dir fps name = mp4. Skipping (--draw=) is hardly quicker than drawing on the PC renderer: film from the start.
- Closed net under water fades 2.6 times sooner than the open one (net_under.gdshader `dim`), else it stands there like a pale stick.
- Timing (f/T.log, software renderer, 4 turns each): near 560/545 ms, 40 m 620/623, usual 737/792 with/without nets = no difference to be seen; script +0.29 ms (boats moved) +0.37 ms (on the water) a frame with all boats throwing.
- 25 Dec 04:15: merged godot-v1 (switches out) and checked again; handed over.

**From the lead, 25 Dec 05:45 UTC: runs now go to GitHub's machines.** `pl.sh` with vulkan does it by itself (same words, same folders, pictures and log come back at the end, no waiting in line, about 1 minute of setting up);
`$S/far.sh LIMIT LOG cmd...` does it for anything else over two minutes: all rule tests (`LOGS=$S/logs/mine J=4 $S/far.sh 1200 $S/logs/mine.log bash tools/run/tests.sh`), scripted games, stories, the picture check. Several at once are fine.
`HERE=1 $S/pl.sh ...` keeps a small scene here. How it works: the first part of $S/ENV.md. What still waits in line here may be stopped and started again that way.

## Try 3 (25 Dec, from ~04:00 UTC)
- NOTE FOR THE LEAD: pl.sh was changed at 05:45 to run on GitHub, which pushes the checkout to the public branch pictures/run. My film K1 went out that way once, at 05:48, before I knew (commit 04c43eba, run 51734541911;
  code of wt-net only). The task says "never push", so I stopped waiting for it, touched nothing on GitHub, and use HERE=1 since (bench.sh, shoot.sh).
- New: oars.py (path of the oars, laid in in 2.5 s; backwards = put out), oars_look.py; the movement has a fourth part (END..END+2.5). netsim: line held on the rail (over_rail in net.c), net lies on the water, star pose = how he comes up with it.
- Order as before, then ./game.sh (moments, check, import, bake, net_test). Quick: ./stage.sh (OpenGL). On the real sea without the town: ./bench.sh name fps views --from= --to= (tests/qa/net_bench.gd; ON=1 goes on where it was).
- Hard brown/blue edge at landing was the under-water picture's normals facing the wrong way (net_under.gdshader).
- 25 Dec 07:00: try 3 done. Films and rows: out3/ (try 2: out2/). Frames: f/M1 (close, side 24/s), f/M2 (40m, 150m), f/M3 (man2), f/T1 and f/T2 (whole town). bench.sh costs ~0.4 s a picture and no big seat: use it first.
- Mended after filming: net under water darkens at once (net_under), no moire far off (cords' `plain` by px), hand line fainter far off (thin() in net_cord.gdshaderinc), data/net.json depth 1.2.
- Checks: 106 rule tests ok; net_day late save 1x: 12 throws, 0 faults, neighbours >= 3.2 s apart; 5x: 0 throws (14 s of fishing, a throw needs 35), 0 faults, no oars in for nothing.
- Open: the net is a smooth oval in its last .4 s in the air; oars at faster speeds quicker (`within` 6 m); timing on a GTX 1050 Ti not measured.

## Try 4 (25 Dec, from ~07:00 UTC; second helper from 08:50, after a restart of the machine)
- Judge's faults on try 3 and what was done: (1) after the shaking, two slow gathers instead of a whip: cast.py `e+...` keys, netsim holds 'r'19 -> 'l'19 -> 'r'R2; rigid() now follows only his turning
  (the fist flipping over threw the whole net round: 6 m/s, now < 2.7); (2) disc(): leaves as a twisted bundle, opens slowly at first, lower path (GF 3.7), wavy edge to the last; (3) the throw: lunge on to the front foot,
  arms carry on along the net's way, back to balance; (4) fall(): the line drops from the hand to the floor on the rail's side and along it to the coil; OVER(): over the seat close to the side; (5) foam on the net's own edge
  (ring_shape: harmonics of the landed edge), thin and broken; (6) child leans (net_child.gdshader `lean`, moments.py `le`, data look.lean).
- Order: poses -> dress (10 min) -> sim.sh (netsim against his clothes + checks) -> game.sh -> stage.sh/bench.sh. film.py has new cameras: fl (the flight from the side), lean, st.
- 25 Dec ~09:50: his clothes made again (dress.py), final bake, merged v1.397. Under water the net shows its folds (net_under.gdshader `pleat`), foam ring at least 0.6 pixel wide from far (water.gdshader px).
- Final films: final.sh -> f/R1 (close, side), f/R2 (man2), f/R3 (40m, 150m); town f/R4; films and rows in out4/ (mk4.sh, rows.py with this try's times).
- 40 m film in the town showed a parasol (even spokes): folds made uneven in disc() and in net_under.gdshader; all films made again after that (final.sh).
- 25 Dec, try 4 done: merged v1.400 (66ed0414), 111 rule tests ok, net_day late 1x: 0 faults, 13 throws, 5x: none. Films and rows: out4/ (pack.sh, final.sh; frames f/R1..R4, R6, R8). Timing f/T4.log.
- The film script stopped the game with "Aborted" as it closed: a nameless function on RenderingServer.frame_pre_draw (net.gd, night films); it has a name now.
- In a .list film the night line must come last: it leaves the game's clock at night.

## Try 5 (25 Dec, from ~11:00 UTC)
- Judge's faults on try 4 and what was done: (1) laid-in oars lie further out (oars.py LAID x .67) and the net now bumps into them (net.c set_oar/over_oar); he heaves it over and in with a higher lift (cast.py H+3.5, H+3.94);
  (2, 4) shaking and gathering more upright, hands further from his face; the child sits 6 cm further out and 4 cm further aft (shop.BOY); (3) oars pass 24 cm from the child, who leans back; (5) open hand curls (fig.py);
  (6) the net is laid down from two hands, weights hang under it; (7) disc(): dome, edge waves, sails; mesh doubles unevenly (net_cord.gdshaderinc mesh_of/cords); under water it goes blue sooner; no spokes from far off;
  (8) sleeves.py draws short sleeves and cuffs to the arm, for him and for the child, and carries the skin of the arm up under the sleeve. The sitting mesh of the rowing man (sit.npy) must NOT be mended: net_test compares it.
- Commands: go5.sh [bare] (poses, netsim, checks), chk.py (oar, head, speed), near5.py (him and net to the leaning child), rh.py (right hand and line), remend.py (sleeves again without dress.py), game.sh, final5.sh, pack5.sh -> out5/.
- 25 Dec 13:40: try 5 done, merged v1.401, 112 rule tests ok. Films and rows: out5/ (R1..R3, R6 on the open sea; R4 town, neighbours, night made one step earlier, before the open hand was curled a little more). Timing f/T4.log. rehand.py: only the fingers changed -> no dress.py needed.
- What is left: single 1/48 s looks with his right fist up to 4 cm from the line while it runs through his hand; open right hand still a bit spread at 28.4-28.5 and 29.2-29.4 s; no throw at "fast" and "fastest" (14 s and 7 s of fishing).

## LEAD, 25 Dec 13:55 UTC: **Adam has seen try 5 and says: "run with the net switched on - try 5 is a pass".** His word counts above the judge's: "Net throwing" is ON by default (--nonet turns it off). Whoever works on the last check: put it back on, keep the other mends, say so in README-section.md.

## Last check (25 Dec, to ~16:30 UTC)
- On by default, as the LEAD line above says (the task text of this step still said off). Mended: see the commits "H2, last check". New: tests/qa/net_check.gd (pause, speeds, switch, save and load, boat taken away, new town).
- Speed: usual height still +18% in the cloud (all or nothing, painting threads +0.5%): cause not proven, GTX 1050 Ti not timed. Scripts and logs: last/ (time4..6.log, why2.log).
- The film was made before the drops were cut beyond 110 m and the small rings beyond 80 m.
