# The crew of the tartana and the leudo (T1, 24 Dec 2026; for T2 and T3)

In the game's folder `godot/kit/props/bigboats/`:
- `crew.res`: one man (the villager of the streets, 7,799 triangles, with lighter versions for far off by Godot) and the place of every point of him at 270 moments, in two textures. 9.9 MB.
- `crew_man.gdshader`: draws him. His shape is a blend of four moments; clothes, cap and skin are picked as in `shaders/crew.gdshader` (`pick`; pictures `kit/people/man_*.webp`).
- `crew_play.gd`: plays him. **Nothing else is needed to use him.** One mesh, one material, one draw a man; the processor works out eight numbers a man a frame.
- `crew_test.gd`: shows every movement without the game (its first lines say how).

## Using it (T2)
```gdscript
const CrewPlay := preload("res://kit/props/bigboats/crew_play.gd")
# the man at the tiller
var helm := CrewPlay.man(clothes)                          # clothes: Vector3, as GozzoNew.clothes(place)
boat_node.add_child(helm)                                  # the boat's own frame: metres, y up, bow +z, water at 0
helm.transform = CrewPlay.station("leudo", "tiller")
CrewPlay.steer(helm, angle, clock)                         # each frame
# the man at the ropes
var hand := CrewPlay.new("leudo", clock_to_begin_with)     # remembers what he is doing
var man := CrewPlay.man(other_clothes)
boat_node.add_child(man); man.transform = CrewPlay.station("leudo", "rope")
hand.goal = "haul"                                         # "rest", "haul", "lower", "gather", and on the tartana "sit"
hand.go(delta); hand.show(man)                             # each frame; delta 0 = pause; a faster game: a larger delta
hand.pulled()                                              # metres of rope run through his hands since this clip began (lower: less than nothing)
hand.hands()                                               # [left, right], the middle of each fist, in the station's frame
```
- **Tiller:** `angle` in degrees, 25 at most, + = the tiller's end goes to PORT (the rudder's blade to starboard, the boat turns to starboard). Turn the tiller's mesh about
  `rudder_axis` by the same angle at the same time: his left hand holds it 0.85 m from the axis at every angle. 9 angles x 3 looks (ahead; breathing in and up at the sail; out to port).
  Turn it no faster than about 25 degrees a second, or he looks jerked. He sits with his hips 0.62 m to starboard of the middle line, 0.43 m above the stern deck.
- **Rope:** draw it as ONE STRAIGHT LINE from `rope_man.rope_from` to `rope_man.rope_to` of the rig block. His closed hands are on that line at every moment, so the rope needs no bending.
  Move the picture on the rope by `pulled()`. His hands work between 1.0 and 1.85 m above the deck, clear of the post's head (0.94 m).
- **From one thing to another** he goes by himself, without a jump: a round that has begun is ended first (2.0 s hauling, 2.7 s gathering), so set `goal` to "rest" a little before the yard is up.

| clip | seconds | moments | what |
|---|---|---|---|
| rest | 6.0, goes round | 8 | stands, right hand on the rope, breathes, looks at the sea and up at the sail |
| to_haul, from_haul | 1.25 | 9, 11 | |
| haul | 2.0, goes round | 16 | hand over hand, two pulls, 1.20 m of rope |
| lower | 2.0 | | haul backwards: pays out hand under hand, eyes on the load (T3) |
| to_gather, from_gather | 1.25 | 9, 10 | |
| gather | 2.67, goes round | 19 (leudo 18) | both hands together, long and low with the back, 0.62 m (leudo 0.52); then up again one after the other. He pulls on the same line: a brail rope, or the bunched sail hanging there |
| sit_down (stand_up backwards) | 2.5 | 15 | tartana: two steps back from the rope to the front edge of the hatch |
| sit | 6.0, goes round | 8 | hands on his thighs, looks about |
| net_rest, to_net, net, from_net | 5.0, 1.5, 2.25, 1.5 | 8, 10, 17, 11 | tartana, T3: hauls a gathered net in over the port rail, hand over hand, 0.72 m a round |

- **A man who only sits (leudo):** its hatch is in front of the mast, out of the rope man's way back, so he has the goal "sit" only on the tartana (on the leudo it is left alone).
  `CrewPlay.new("leudo", clock, "hatch")` with `man.transform = CrewPlay.station("leudo", "hatch")` sits on the hatch's after edge, facing aft.
- **Two men at the net (T3, tartana):** station "net" is half way between them, facing port. Each has `CrewPlay.new("tartana", clock, "net")`, goals "rest" and "net". Put them half a metre fore and aft of it:
  `man.transform = CrewPlay.station("tartana", "net") * Transform3D(Basis.IDENTITY, Vector3(+-0.5, 0, 0))`; give the second his goal half a round (1.125 s) later. The gathered net is one straight line for each man, from the
  rail (`crew().boats.tartana.net.line[0]`) to `line[1]`, 5 to 6 cm thick, falling between his feet from there. Take the lying net and the poles out of the boat meanwhile (the hull's `moves`: z and w = 1): the after man stands where the net lies.
  Do not let the rope man haul at the same time: 0.8 m from the forward one.
- **Lowering cargo (T3, leudo):** goal "lower" at the rope: hand under hand, his eyes on the rope above him.

## How the places follow from the rig block
Stations (`crew().boats[boat]`), all from `rig` in `godot/data/big_boats.json`, worked out by `boats.py` when crew.res is made:
- **tiller** = straight below `tiller.pivot`, on `tiller.deck`. The hand is at `tiller.hand` (0.85 m from the axis, 0.80 m over the deck), and goes round `rudder_axis`; the seat is `helmsman.seat`.
- **rope** = straight below `rope_to`, on `rope_man.deck`. The line his hands keep to is `rope_from` to `rope_to`. The way the rope leans is in the poses: tartana and leudo have each their own.
- **hatch**: tartana: the front edge of `hatch`, 0.26 m to port of the middle; leudo: its after edge, 0.50 m to starboard.
- **net**: at the port rail, half way along at z = -1.55 (`boats.py` NET_Z; not in the block).

## How it is made again
Workshop: `BIGCREW` (else `/tmp/big_boats_crew`) = a folder of your own, outside the repo, with `w/` (tools/kit/people/new with gozzo_new/people over it, `xpbd.so`, `man.pkl`, `man_low.pkl`), `out/`, `rast.so` (`gcc -O3 -march=native -ffast-math -shared -fPIC rast.c`), and a Python with bpy, cv2 and scipy.
1. `moves.py`: what he does, as curves in time; `boats.py`: the numbers of each boat, read from `rig` in `godot/data/big_boats.json`. `quick.py rope tartana 11 14 l,f 6 name` = a quick film and rows, without clothes; `steer_look.py`.
2. `dress.py rope tartana`, `rope leudo`, `net tartana`, `tiller tartana`: his clothes through each take, 5 to 15 minutes each (`bare`: seconds, no cloth, to try out the rest). `look.py`: as quick.py, dressed.
3. `moments.py` -> `out/crew.bin`; `check.py` = the numbers below; `godot --headless --path godot -s res://tools/bake_big_crew.gd -- --from=<out>/crew.bin`.

If the rig block's `rope_man`, `tiller`, `helmsman` or `hatch` changes: run 2 and 3 again. If only the station moves (same heights over the deck, same lean), 3 is enough.

## Checked (check.py, 30 looks a second, as the game plays it)
Worst of all movements and both boats:
- a closed hand is 0.84 cm from where it should be (leudo, gathering); the hand on the tiller 0.14 cm at any angle;
- a standing foot slides 0.55 cm (stepping back to the hatch), else 0.02; nothing goes into the deck; elbows and knees all bend the right way;
- from one movement to the next no jump at all (`crew_test.gd -- --check`: ten minutes of sudden changes of mind, no point moves more than 4.4 cm in a 60th of a second, and that is a hand swinging up);
- rope and tiller do not go through him; against the real hulls no part of him is inside post, mast, hatch, bench or deck (only the tiller in his fist);
- what is left: the loose shirt lies over his forearms where he bends (the check counts a few points, 3 to 5 cm; at the net up to 20 of 4,439), fingertips up to 2 cm in the trousers as he sits down.
- `check.py` takes some minutes a boat. Run `crew_test.gd -- --check` again when a hull changes.

The villagers' picture `kit/people/man_c.webp` has a curled scrap of the shirt's dark band under each arm, seen when an arm goes up; moments.py lets those 101 triangles read clean cloth, for this man only.

## The man who guides a load (T3-hoist, 26 Dec 2026)
`hoist.py` (its first lines say what he does and where he stands), in a file of his own, `hoist_man.res`: `dress.py guide leudo`, `moments.py guide` (-> `out/crew_hoist.bin`), then
`bake_big_crew.gd -- --from=<out>/crew_hoist.bin --to=hoist_man`. His clips are in `boats.hand.clips`, with `run`: metres of hand line drawn in (`pull`), metres the ring has come down (`steer`).
