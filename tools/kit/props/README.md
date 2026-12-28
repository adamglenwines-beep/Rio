# Borgo prop kit (branch `kit-props`)

These are the small things that sit in the streets and the harbour, apart from the
houses: stockpiles, a gozzo (a Ligurian fishing boat), fishing gear and street furniture.
Python scripts build each piece in Blender. The finished pieces are `.glb` files that
Godot can load. **None of them is in the Godot scene yet** (see the Run report below).

## Running the scripts

Blender is installed as a Python module (`pip install --break-system-packages bpy`).

```
python3 tools/kit/props/resources.py                     # group A: build and export every piece
python3 tools/kit/props/boat_gozzo.py                    # group B
python3 tools/kit/props/harbour.py                       # group C
python3 tools/kit/props/street.py                        # group D
python3 tools/kit/props/street.py --only well,trough     # build only some pieces
python3 tools/kit/props/harbour.py --render godot/screenshots/kit-props   # also render contact sheets
python3 tools/kit/props/boat_gozzo.py --render godot/screenshots/kit-props --tag round4
python3 tools/kit/props/check.py street                  # look for flipped faces
KIT_BACKFACE=1 python3 ... --render DIR                  # debug render: back faces show magenta
```

**Since v1.305, do not rebuild `sack`, `fish_crate` or `trough` with these scripts.** Those three were replaced by newer
textured models; re-running would write the old ones back over them (use `--only` to build other pieces).

**Since v1.306 the same goes for** `sack_pile`, `barrel`, `crate`, `lemon_basket`, `amphora`, `bollard_stone`, `net_heap`, `rope_coil`,
`bench_stone` and `display_bread`. The scripts for the new versions are in `textured_goods/`.

| File | What it does |
|---|---|
| `common.py` | Shared helpers: mesh building (boxes, rough stones, lathes, sweeps), material slots, the AO bake, export, the manifest, contact-sheet rendering |
| `resources.py` | Group A: building materials and goods |
| `boat_gozzo.py` | Group B: the gozzo |
| `harbour.py` | Group C: fishing and harbour props |
| `street.py` | Group D: street furniture |
| `check.py` | Finds faces that point the wrong way |

**Where the output goes.** Exported pieces go to `godot/kit/props/<group>/<name>.glb`, and
the manifest is `godot/data/kit_props.json`. For each piece the manifest records the file,
a description, the material slots it uses, its size in metres, its triangle count and its
variants. Contact sheets are saved as JPGs in `godot/screenshots/kit-props/`.

**Render times.** Contact sheets are rendered with Cycles on the CPU, about 40 s per sheet.
A full `--render` run takes roughly 2 to 5 minutes per group.

## Conventions

- **Units:** metres.
- **Pivot:** bottom-centre on the ground. For the boat, the pivot is the hull centre at
  the waterline.
- **Facing:** the front faces −Y in Blender, which is +Z in Godot. `oars_leaning` is the
  exception: it is meant to stand against a wall, which sits at the back of its bounding
  box (−Z in Godot).
- **Steps:** they rise toward the back (+Y in Blender, −Z in Godot). Each step is 0.16 m high
  and 0.33 m deep.
- **Material slots:** each material's name is its slot name, so the game can recolour it
  (for example `HullPaint`, `HullTrim`, `WoodPaint`). The preview colours are only defaults.
  The slots are listed, with notes, under `slots` in `kit_props.json`. Beyond the standard
  kit slots I added these:
  - `Bark`, `Fruit`, `HullBottom`, `Net`, `Cork`, `Water`, `Marble`, `Soil`, `Flower`;
  - `WaterMask` (explained below).
- **Ambient occlusion (AO)** is baked into a vertex colour attribute named `AO`. Godot
  imports it as `COLOR_0`, in linear values, ready to multiply into the albedo. My own
  baker casts rays from each face corner and also counts a ground plane, so things darken
  where they meet the ground. Barrels also carry a per-plank shade in the same `AO` colour
  (each stave and head board a little lighter or darker), so they read as separate pieces
  of wood without needing a texture.
- **Variants and fill levels** are child nodes of the piece's root node. Show one child and
  hide the others:
  - `Fill0` (nearly empty), `Fill1` (half), `Fill2` (full);
  - `Open`/`Closed`, `Empty`/`Full`/`Loaded`, `Plain`/`Roped`, `Plain`/`SideWall`;
  - `Afloat`/`Beached` for the boat.
- **Keeping pieces light:**
  - Repeated parts are linked copies, so each `.glb` stores the mesh only once. This covers
    the barrels in a barrel group, the crate body shared by Open and Closed, and the one boat
    mesh shared by Afloat and Beached.
  - Piles (stones, logs, sacks) are merged into one mesh per fill level, so the AO darkens
    the places where the pieces touch.
  - The gozzo has about 23.9k triangles. Every other piece is under 10k.

## Things the game must know

1. **WaterMask (boat, Afloat variant).** The boat's Afloat variant includes a node named
   `Afloat_watermask`. It is a flat lid at the waterline, inside the hull. Do not draw it
   as visible. Draw it depth-only, or into a stencil or mask, so the sea surface is not
   drawn inside the boat. Without it, the sea plane shows through the boat's floor.
2. **Net texture.** The `Net` slot uses a small mesh texture embedded in the file. It is
   alpha-clipped and double-sided. Keep alpha clipping (not alpha blending) when
   recolouring it, or the net sorts badly against things behind it.
3. **LampGlow.** This slot is meant to be emissive at night. The game decides how bright
   it is.
4. **The Beached boat** sits with z = 0 on the ground. It is heeled 5° on two wooden
   rollers, with a prop under it. The Afloat boat has its waterline at z = 0, so it needs
   to be placed at sea level.

## Pieces

**A: Resources** (`resources/`, 16 pieces): stone_block, stone_stack, rubble_heap, log_pile,
plank_stack, crate (Open/Closed), crate_stack, barrel, barrel_group, sack, sack_pile,
olive_basket, lemon_basket, wine_cask, stock_platform, store_kerb. Stockpiles have
Fill0/1/2.

**B: Boat** (`boat/gozzo.glb`):
- A 6.6 m Ligurian gozzo with a 2.12 m beam.
- The hull is lofted from cross-sections: round in the middle and V-shaped at the ends.
- Details:
  - the planks have seams;
  - the raised stem head is a gozzo's trademark;
  - small decks at the bow and stern;
  - thwarts (seats), ribs and floorboards;
  - thole pins with rope grommets;
  - two oars, a rope coil and a fish crate.
- The proportions are based on published Ligurian gozzi: the 5.20 m gozzo ligure on
  archilovers.com, the Gozzo Ligure 6.70 on yacht4web, and the gozzo 520 on woodenboat.com.

**C: Harbour** (`harbour/`, 10 pieces):
- bollard_stone and mooring_post (each Plain/Roped);
- net_rack (a hung net with cork floats and lead sinkers) and net_heap;
- lobster_pot, eel_trap, fish_crate (Empty/Full), rope_coil, grapnel and oars_leaning.

**D: Street** (`street/`, 15 pieces):
- bench_stone, bench_wood, lamp_post, lamp_post_arm;
- well, fountain_basin (octagonal), trough;
- steps: 3 or 6 steps, 1.2 or 2.4 m wide, each Plain/SideWall;
- gate (Closed/Open), cafe_set, planter (geraniums), handcart (Empty/Loaded), sack_truck (Empty; RopeBox/RopeRound = its rope; `sack_truck.py`, no Blender).

## Run report (overnight run, 8 Dec 2026)

### What was made

| Group | Pieces | Contact sheets (`godot/screenshots/kit-props/`) |
|---|---|---|
| A: Resources and stockpiles | 16 | `resources-1.jpg`, `resources-2.jpg`, `resources-3.jpg` |
| B: Gozzo | 1 (Afloat + Beached) | `gozzo-round1.jpg`, `gozzo-round2.jpg`, `gozzo-round3.jpg` (one per improvement round); close-ups `gozzo-beached-bow34/side/above/inside.jpg`, `gozzo-afloat-bow34/side.jpg` |
| C: Fishing and harbour | 10 | `harbour-1.jpg`, `harbour-2.jpg` |
| D: Street furniture | 15 | `street-1.jpg`, `street-2.jpg`, `street-3.jpg` |

That is 42 `.glb` files in total, all listed in `godot/data/kit_props.json`. Each contact
sheet shows a 1.8 m grey box beside the pieces to give a sense of scale.

**Checks done:**
- I loaded every file in Godot 4.7.2 in headless mode, using a copy outside the repo. All
  42 import with no errors, have the expected child nodes, and carry the AO vertex colour.
- `check.py` found no flipped faces, apart from harmless reports where parts touch.

### What came out well

- **The gozzo** is the best piece. Its sheer (the curve of the gunwale), its raised stem
  and its mix of white hull, blue trim and red bottom paint read as the boats you see in
  Vernazza or Riomaggiore harbour.
- **The harbour gear** reads clearly at game distance: the net rack with cork floats, the
  lobster pot, the fish crates, the bollards with rope.
- **Steps, well, lamps and the gate** look solid and in period.
- **Stockpile fill levels** grow in a believable way, so the game can show a store
  filling up.
- **Baked AO** grounds everything: piles darken where pieces touch and where they meet
  the ground.

### What looks made by code

- **Stone blocks and rubble** are too regular. Each stone is a jittered box, so the
  pieces look similar to one another.
- **Sacks** look a bit like pillows.
- **Planter leaves** are simple flat blobs.
- **Rope ends** look tidy and tube-like, with none of the fraying of real rope.
- **Colours are flat.** Each material is one even colour, and the net is the only piece
  with a texture. The pieces will look plain up close until they get textures or a trim
  sheet, or until the game adds colour variation per instance.

### What I could not do

- **Nothing was tested in the real scene.** The brief says I may not edit `main.gd` or
  any other existing file, so I could not place the pieces in the village. Lighting, scale
  next to the houses, and the WaterMask trick still need checking in the game itself.
- **Vertex AO is coarse.** On big flat faces with few vertices it is soft, and it cannot
  show small dark creases. A texture bake would fix this but would add an image to each
  piece.
- **The reference photos stayed private.** I did not copy anything from the private
  reference repo into this repo. The proportions came from the boat sources named above.

### Honest read on the gozzo

- **What works:** it reads as a gozzo, not a generic rowing boat. The raised stem head and
  the planked hull do most of that work.
- **Things to fix:**
  - the cap-rail (the wooden rail along the top edge) ends a little abruptly near the
    stem;
  - inside, the boat is plausible but simpler than a real one. There are no knees, no
    engine box and no fittings beyond the thole pins.
- **Close up:** the plank seams are grooves in the shape, not texture, so they look a little
  regular.
- **Rounds:**
  - round 1 fixed the overall shape;
  - round 2 added the inside, the trim and the bottom paint;
  - round 3 refined the stem, the details and the Afloat water mask.
- **Next round:** I would soften the rail ends, add knees and a small engine box, and vary
  the paint colours, because each family's boat is painted differently.

### What happens next (nothing is in the Godot scene yet)

- **Where the pieces are now:**
  - all the pieces, the scripts and the manifest are only on branch **`kit-props`**;
  - nothing was pushed to `godot-v1` or `main`, and nothing was published;
  - no existing file was changed.
- **To use them:**
  1. Merge `kit-props` into `godot-v1`. This should be clean, because every file is new.
  2. Open the project in Godot once, so it imports the new `.glb` files.
  3. Write the code that places them: stockpiles at stores, boats in the harbour, benches
     and lamps along streets. That code goes in `main.gd` or a new script, reads
     `kit_props.json`, and picks the Fill or variant child to show.
  4. Draw the boat's `WaterMask` depth-only (see "Things the game must know" above).

### What I would improve next

1. **Textures:** a shared trim sheet for wood grain, stone and plaster, so pieces stop
   looking flat. This is the biggest visual win.
2. **More variety:** several stone and sack shapes, varied boat paint, and random rotation
   and scale when placing pieces.
3. **LODs:** simpler versions of the gozzo and the busier piles for the aerial view.
4. **Wall dressing:** the next pass, once this is merged. It covers pots on sills, washing
   lines, shrines and wall lamps, which were outside this brief.
5. **A placement test:** check every piece next to the houses in the real scene and fix
   any scale surprises.
