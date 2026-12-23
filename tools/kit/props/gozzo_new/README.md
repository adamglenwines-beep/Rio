# The new gozzo, with a man and a child aboard (mock-up, 24 Dec 2026)

**Not in the game. Branch `gozzo-new` only.** Nothing outside this folder is changed, so a run on `godot-v1` is not affected.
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
- Oar splashes and ripples, and the child moving a little. Small gaps can show under a cuff when very close.
- For the game, 56 moments of a 7,799-triangle man are too many to keep in full: the walkers use 16 moments, blended.
- Easier to see from 60 m and more: lighter inside, thicker oars. Adam: leave for now.
- Light versions of the boat, man and child for far off. The fishing movements. The sailing version. Speed on his PC.

## How it is made
The paths in the scripts are those of the cloud workspace. `people/*.py` replace or join the files in `tools/kit/people/new` (work in `/home/claude/w`).
`gozzo.py` (shape), `gmats.py` (wood and paint), `bake.py 2048` (the sheet), `crew.py` (the child's pose), `row.py` (the stroke), `export_row.py`, `hands.py` (a close look at the grip), `export.py` (files for the test), `new_gozzo.gd.txt` and
`game_test.patch` (what the private copy of the game was given, for pictures: `--play --newgozzo --hullshow=DIR --dayphase=0.30`, and `--fixed-fps 24 ... --rowclip` for the clip).
In the game the sea is kept out of a boat by its material names (`sea.gd hull_shape`: HullPaint, HullBottom), and `_hull_half` measures the whole model:
the new boat needs its hull named, and the oars left out of that measure.
