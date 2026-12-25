# The new tartana and the new leudo: the hulls (T1, 24 Dec 2026)

Two light boats of the same family as the approved gozzo (`../gozzo_new/`): painted planks with worn paint, wood grain, a stained waterline, rope and iron,
all from one painted sheet for each boat. The hull with everything that is fixed to it is here; yard, sails and ropes are in `rig/`, the people in `crew/`.

| | length over all | hull | beam | draught | triangles | sheet |
|---|---|---|---|---|---|---|
| tartana | 13.1 m | 9.72 m | 3.10 m | 1.05 m | 6,468 (was 31,108 with its rig) | 2048 |
| leudo | 19.2 m | 15.1 m | 5.30 m | 1.60 m | 6,457 (was 31,220 with its rig) | 2048 |
| tartana, half built | 9.8 m | | | | 2,544 | 1024 |

Far off Godot draws lighter versions, made when the resource is baked: first the small gear goes (ropes, corks, cleats: everything `SMALL_GONE` or thinner), then the rest is thinned.
The tartana has 6,448 triangles from 1 cm (only the two poles change, below), 5,698 from 3.5 cm, 4,288 from 7 cm a dot of the screen and 2,144 from 11 cm; the leudo 6,125 from 3.5 cm, 4,261 from 7 cm and 2,119 from 22 cm. Versions under a third of the boat are thrown away: the mast and the deck were gone in them.
The pictures are about 3.5 MB a boat (the half-built one 0.9 MB), the mesh 0.2 MB.

**Import settings** of all nine sheets as the gozzo's (`compress/mode=2`, `mipmaps/generate=true`, `_n` with `compress/normal_map=1`): without the smaller copies plank seams, hatches and net
broke into rows of dark dots from 20 m on. A big boat's three sheets now take 14 MB on the card (packed). A new sheet must get the same settings before it is committed.

## Told apart from above
- **Tartana:** slim, a pointed bow, a low flat deck of grey old wood, bare wooden rail, white (trim colour) hatch lids, a heap of tanned nets with corks aft, two long straight poles along the port rail (lashed at both ends, on two crutches amidships where the rail bulges out), an upright mast.
- **Leudo:** broad and full at both ends, a strongly arched deck (0.73 m on the boat of 1924) of pale scrubbed pine, painted rail, red inside, a big hatch under dark tarred canvas, a tall stem that bends forward, a mast that leans 13 degrees forward.
- **The big hatch is in front of the mast**, right under the masthead: that is what the lean was for, and a rope from the mast goes straight down into the hold (T3).

## Files
- `hull.py`: every number (hull lines, where each thing stands). Run it with the path of `godot/data/big_boats.json` and it writes the block `rig` of each boat, nothing else.
- `timber.py`: grids, boxes and tubes, from the gozzo's own script. `boats.py`: the shapes. `bmats.py`: wood, paint, canvas, nets. `python3 boats.py` counts the triangles.
- `bake.py`: the painted sheet (Blender as a Python module, about 15 minutes a boat at 2048). `pack.py`: the pictures and the mesh for the game. `data/*.npz`: the finished meshes with their places on the sheet.
- `view.py`, `group.py`: pictures for judging.
- `check_places.py`: are the load places, the rope man's and the helmsman's really on the deck and free? Run it after moving anything.

## Making the game's files again
**What is needed:** Python with Blender as a module (`pip install bpy`, 5.x), numpy, scipy, OpenCV and Pillow; Godot 4.7. `bmats.py` and the crew also use the scripts in `../gozzo_new/` and `../../people/new/`, which are in this repo.
Nothing here needs a folder that is not in the repo. Working files go to two folders of your own choice, and may be thrown away afterwards:
- `BB_WORK` (else `/tmp/big_boats`): the big pictures and `<boat>_low.pkl` that `bake.py` writes. They are **not** in the repo: without them `pack.py --mesh` makes the mesh from `data/<boat>.npz`, the same as now; to move a shape or change a
  picture, run `bake.py` once first.
- `BIGCREW` (else `/tmp/big_boats_crew`): the crew's workshop, see `crew/README.md`.

    python bake.py tartana 2048          # and leudo; tartana_half 1024.  Needs bpy and OpenCV; BB_WORK = a folder for the big pictures
    python pack.py tartana leudo         # pictures into godot/kit/props/bigboats, the mesh into data/ and <BB_WORK>/<boat>.bin   (--mesh: leaves the pictures)
    godot --headless --path godot -s res://tools/bake_big_boats.gd -- --from=<BB_WORK>
    godot --headless --path godot --import
    python rig/canvas.py                 # the canvas, rope and yard's wood (sail_c, sail_n), one picture for both boats; then --import again
The rig's mesh is not a file: `godot/scripts/big_rig.gd` makes it when the first boat is drawn, from the numbers in `godot/data/big_boats.json`. `rig/preview/preview.py` draws it without the game (its first lines say how).
The little pictures in the game's buttons: `rig/icon_boat.py` (its first lines say how). Do not run `write_manifest` of `icons.py`: it drops four hand-made entries of `icons.json`.

A small move of a shape needs no new sheet: `pack.py --mesh` takes the new corners and keeps their places on the picture, as long as nothing is added or taken away. After a bigger move paint the shade alone again: `bake.py tartana 2048 ao` keeps every piece where it is on the sheet.

What keeps the sheets clean from far off (24 Dec):
- `pack.py` fills the empty ground of a sheet with the colours round about (`filled`), so that the smaller copies do not mix a strange colour into the edges.
- **No slits or grooves thinner than a dot:** the tartana's hatch boards lie flush, board against board (the seams are on the picture), its two battens are low, and the two poles touch all along.
  Through slits of a centimetre the dark behind showed as rows of dots from 30 m on, and the smaller copies of a picture cannot cure what is shape. The game draws at 0.77 of the size and sharpens (Quality), which makes
  such dots harder: judge them in the PC renderer only.
- **Finest cords go first** (`FINE` in `pack.py`, `FINE_GONE` in `bake_big_boats.gd`): net corks and their line, lashings, the ropes over the leudo's hatch, from 3.5 cm a dot (about 40 m off).
- **The two poles are one flat bar from somewhere between 15 and 20 m on** (`BAR_GONE` 1 cm a dot in `bake_big_boats.gd`): the groove between them broke up into dark beads. The bar is the piece `polebar`, which only
  `boats.build(name, True)` makes; `bake.py` never sees it, `pack.py` gives it the first pole's paint (`bar`) and sorts it out of the near mesh (`CLASS`: 3 near only, 4 far only).
- The tartana's hatch battens are low with sloping sides, and `lifted` in `pack.py` keeps the shade between the hatch boards and between the poles from going black: both bled into rows of dots.
- `_m` (where there is paint) is as large as the colours and saved without loss; at half the size a pale ring stood round every chip.
- The leudo has one broad plank down the middle of the deck (`deck(king=True)`): a tarred seam there lay on the edge of the sheet and showed as a dashed line. The tartana's deck keeps its middle seam.
- The leudo's green paint is worn by `bmats.rubbed()`: at the edges, by the fenders, shrouds, sheets and the after cleats, and in a few poor stretches; whole elsewhere. The places are in `all()` (`rb`): move them when hull.py moves those things.

- **The leudo's thin stripes run together from about 40 to 60 m on** (25 Dec): the green lower wale and the white plank over it broke up into a row of teeth. `paint` in `pack.py` marks them (UV2.x .25 and .75), and
  `big_hull.gdshader` (`stripe`, `stripe_dots`) mixes the two colours once a stripe is fewer than about three dots high on the screen. The broad green band stays.

## What the mesh says to the game
- `res.get_meta("hull")` one mesh, one surface; `res.get_meta("skin")` the planking, for the hole in the sea (also the mesh's meta `hull_skin`).
- `UV2.x`: 0 = the hull's colour, 1 = the trim's (.25 and .75 the same in the leudo's thin stripes, so ask for over or under a half). `UV2.y`: 0 fixed, 1 turns with the rudder about `rudder_axis`, 2 the hatch's cover (hide it: there is a dark hold under it), 3 the nets, 4 the two poles (the crutches stay on board).
- `<boat>_c.webp` colour, its alpha the roughness; `_n` bumps; `_m` red = how much paint, green = how much light gets there.
- **On the beach:** the same mesh, lifted 1.21 m (tartana) or 1.82 m (leudo) over the ground and tipped 3.5 degrees, on rollers of 0.16 and 0.22 m, as the old ones lay.
- The half-built tartana stands with y = 0 on the ground, bow at +Z.
