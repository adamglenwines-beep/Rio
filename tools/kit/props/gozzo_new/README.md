# The new gozzo, with a man and a child aboard

## In the game (H1, 24 Dec 2026)
The game's files are in `godot/kit/props/gozzo/`: `gozzo.res` (all shapes) and five pictures (the man wears the villager's own, `kit/people/man_*.webp`).
Made again from `data/` in this folder, with no Blender (needs numpy, scipy and Pillow):

    python3 tools/kit/props/gozzo_new/pack.py                               # writes /tmp/gozzo_new/gozzo.bin and the pictures
    godot --headless --path godot --import                                  # only if a picture changed
    godot --headless --path godot -s res://tools/bake_gozzo.gd              # writes kit/props/gozzo/gozzo.res

- **16 moments of the 56:** `pack.py` picks the 16 that keep hands and blades nearest to the full stroke when the game goes in a straight line from
  each to the next (more of them where the blades go in and come out). Greatest error: hands 0.9 cm, oar handles 0.9 cm, blades 2.6 cm; hand and handle
  part by 0.1 mm, as the two oars are part of the man's own shape and go the same way. It prints these numbers.
- **One more moment:** sitting with his fists on his thighs and the oars laid in. It leads to the moment he rests at (upright, blades clear of the water).
- **Light versions for far off:** Godot's own reduction, made by `bake_gozzo.gd`, the same triangles for every moment. `data/gozzo.json` `lighter` says how soon they come.
- **The oars laid in** point their blades to the bow, on the two forward seats, clear of the child's seat (the mock-up had them the other way round).
- Rules `godot/scripts/rowing.gd`, drawing `godot/scripts/gozzo_new.gd`, numbers `godot/data/gozzo.json`, test `godot/tests/gozzo_test.gd`, pictures `godot/tests/qa/gozzo.gd`.
- `new_gozzo.gd.txt`, `game_test.patch`, `export.py` and `export_row.py` are the mock-up's; nothing uses them now.

The rest of this file is the mock-up's own.

# The mock-up (24 Dec 2026)

Adam asked for a better gozzo, people aboard and a fishing animation. He said yes to a mock-up first, then asked for the rower's grip to be put right and a clip of him rowing. Both are done; he has not yet said what he thinks of them.

## State
- **Boat:** same hull, size and waterline as `boat_gozzo.py`; 6,795 triangles and 208 for the two oars (the old boat: 23,707). One painted sheet, 2048.
  The hull and trim colours are multiplied in where the mask says there is paint.
- **Man:** the game's own villager (`tools/kit/people/new`), posed by `people/pose.py`; his clothes are settled with the same cloth solver. 7,732 triangles.
- **Child:** a real child's body from the same source (MakeHuman, CC0), about 1.32 m. 7,721 triangles.
- **Rowing (24 Dec, second round):** one stroke in 56 moments, 24 a second, a little over 2 seconds. Adam asked for the grip to be mended first, with two photos: wrists straight,
  palms down, fingers right round the handle, thumb under it, hands low in front of the waist. `people/pose.py` `grip()` lays every finger against the handle joint by joint.
  The back swings first and the arms bend last; his clothes are simulated through the whole stroke. His seat is 4 cm higher and the oars 20 cm longer (3.8 m), so that the hands come low.
- **Pictures:** `pictures/`, taken in a private copy of v1.342. `gozzo-rowing-clip.mp4` is the clip; `gozzo-mockup-grip.jpg` the grip before and now. The other three are from the first round, with the old grip.
- `data/crew.pkl`: only the child is still used from it. The rower is `data/row.npz`.

## Decided by Adam (24 Dec)
- One man and one child in every fishing gozzo, the night anchovy boats included. The child never fishes; it only carries.
- Fishing boats use the rowing gozzo. Routes, founding trips and outposts use the one with a sail.

## Suggested by Claude, not decided
- Row faster over the same distance (about 35 to 40 s each way), about 60 s of fishing, and each boat home when its own fish lands.
- One hull for both kinds, with the mast, sail and rudder added.

## Still to do
- Oar splashes and ripples (since 24 Dec the blades meet the swell and show through the water; nothing splashes), and the child moving a little. Small gaps can show under a cuff when very close.
- For the game, 56 moments of a 7,799-triangle man are too many to keep in full: the walkers use 16 moments, blended.
- Easier to see from 60 m and more: lighter inside, thicker oars. Adam: leave for now.
- Light versions of the boat, man and child for far off. The fishing movements. (The sailing version: done, below.) Speed on his PC.

## How it is made
The paths in the scripts are those of the cloud workspace. `people/*.py` replace or join the files in `tools/kit/people/new` (work in `/home/claude/w`).
`gozzo.py` (shape), `gmats.py` (wood and paint), `bake.py 2048` (the sheet), `crew.py` (the child's pose), `row.py` (the stroke), `export_row.py`, `hands.py` (a close look at the grip), `export.py` (files for the test), `new_gozzo.gd.txt` and
`game_test.patch` (what the private copy of the game was given, for pictures: `--play --newgozzo --hullshow=DIR --dayphase=0.30`, and `--fixed-fps 24 ... --rowclip` for the clip).
In the game the sea is kept out of a boat by its material names (`sea.gd hull_shape`: HullPaint, HullBottom), and `_hull_half` measures the whole model:
the new boat needs its hull named, and the oars left out of that measure.

## The sailing gozzo (T4, 26 Dec 2026)
The same hull with a mast, rudder, tiller, cleats and two oars laid along the sides; its yard, sail and ropes are made in the game (`godot/scripts/big_rig.gd`, numbers in `godot/data/sail_gozzo.json`).
`sail.py` (shape; writes the block "rig" of that file), `gozzo_oar.py`, `sail_mats.py` (wood, paint, iron), `sail_view.py stern,mast,whole,top,side 16` (a look in Blender),
`SG_WORK=/tmp/sg sail_bake.py 1024` (the sheet: 1 minute on GitHub's machines, 4 in the cloud), `SG_WORK=/tmp/sg sail_pack.py` (pictures and corners; `--mesh` after a corner only moved), then
`godot --headless --path godot -s res://tools/bake_sail_gozzo.gd -- --from=/tmp/sg` makes `kit/props/gozzo/sail_gozzo.res` (hull without nets and fish crate, fittings, lighter versions for far off).
The sail's shape is the old boat's, fitted (11 cm off on average). Pictures: `godot/tests/qa/sail_gozzo.gd`; rule test: `godot/tests/sail_gozzo_test.gd`.

**The rope man's clothes** (26 Dec 2026, `../../people/legs/build.py`): his trousers, boots and shirt. They are laid out in even squares round his real body
(`garment.py`, `shirt.py`), let settle on it at every moment (`drape.c`), painted (`cloth.py`: `godot/kit/people/legs_c.webp`, `legs_n.webp`) and kept as bones and 32 folds. It takes the same two files as
`../../people/bones/pack_bones.py` (the movement and its skeleton) and then `godot/tools/bake_bones.gd`. To dress another movement: write its skeleton down as `toss/skel_toss.py` does, run `build.py`, bake, and
draw it with `bones_man.gdshader`, one material for each of the two surfaces (`TossShow.way`). `drape.so` is made from `drape.c` first (the line is at the top of `build.py`).

**The same clothes for his rowing, his net and the beach** (O3, 28 Dec 2026, `../../people/legs/more.py`). The movements are still made here (`pack.py`, `net/`, `haul/`); what he wears comes after, in four steps:
1. `raw.gd` writes the man as those movements draw him (finished points) into a folder RAW. In the game's own `gozzo.res`, `net.res` and `haul.res` he is no longer there (`godot/tools/strip_man.gd` took him out);
   as he was: `git worktree add OLD 2f80d6e5`, or bake the movement anew. 2. `skel_more.py row|net|haul|walk SK` works out his bones from the workshop's scenes.
3. `more.py row|net|haul RAW SK OUT.bin PICTURES` dresses him (1 to 5 minutes each on GitHub's machines; WORK = a folder of its own for each, side by side, with `drape.so` in it). The cloth hangs alike where one movement
   goes over into another: run row, net and row again. 4. `godot --headless --path godot -s res://tools/bake_bones.gd -- --from=OUT.bin --to=res://kit/props/gozzo/row_bones.res --meta=row` (net, haul likewise), and
   `strip_man.gd` if one of the three was baked anew.
In the game: `godot/scripts/rope_man.gd`, `bones_rower.gdshader` (rowing, net), `bones_haul.gdshader` (beach, winch). Checks: `godot/tests/rope_man_test.gd`, limits in `godot/data/toss.json` `bones.others`.
Never set `OPENBLAS_NUM_THREADS` above 1 for `skel_more.py`: it crawls. The child keeps his own clothes.
