# Trees (v1.230, 16 Dec 2026)

Stone pine, olive, cypress, fig and carob, made in Blender from Adam's reference picture (five side-by-side rounds).
In the game through `godot/scripts/island_trees.gd`; numbers in `godot/data/trees.json`; list in `godot/data/kit_trees.json`.

- Metres, pivot bottom centre. Three meshes in each `.gltf`: `Trunk`, `Leaves`, `LeavesFar` (why: `claude/engine-facts.md`).
- Bark: the CC0 photos Bark001 and Bark002, recoloured. Leaves: painted sprigs on flat cards, two faces per card with the
  same normals, so no card has a dark back. The baked shading is in the vertex colour.
- Build, from the repo root:
  `python3 tools/kit/props/trees_tex.py assets/textures godot/kit/props/trees` then
  `python3 tools/kit/props/trees.py godot/kit/props/trees`
- Weak: the fig's leaves look flat and star-like; cards seen edge-on are thin streaks; the olive's hollows are small.

## The stone pine's needles of 28 Dec 2026 (TREE1)

Trunk, limbs and the places of the 67 clumps are still those of `trees.py`; only the needles are new, cut out of Adam's own sheet of sprigs (the whole sheet is private:
`Rio-reference`, `briefs/stone-pine-2026-12-28/`). Files: `godot/kit/props/trees_pine2/`, `godot/data/pine_crowns.json`, numbers under `pine` in `godot/data/trees.json`.

- Build, from the repo root (no Blender needed; the first one needs the sheet):
  `python3 tools/kit/props/pine_tex.py SHEET.jpg godot/kit/props/trees_pine2` then
  `python3 tools/kit/props/pine.py godot/kit/props/trees_pine2 godot/data/pine_crowns.json`
- **Cutting out:** cover from how magenta a dot is; what is still pink takes the hue of the clean needles beside it. In the broad clumps the needles are thinner than a dot of the
  screen from 15 m, and a card became a smooth leaf ("lettuce"): `strands()` cuts gaps along the needles, so that bundles stay visible.
- **Three crowns, one mesh:** the vertex colour's see-through value is the number of the clump; the shader puts each clump where the crown of this tree has it (`INSTANCE_ID % 3`), with its
  own turn, size and light, or leaves it out (a thin place). So three versions cost no more draw calls than one. Every crown can be changed in `pine_crowns.json` without a new model.
- Cards are stored once and drawn from both sides (as the lemon's). `generate_lods` is off in `pine2.glb.import` and `lod_bias` stays 128: Godot's own versions would strip the needles.
- **Measured:** `lod_bias` 128 does not keep the leaves of the other trees whole. Godot's first reduced versions of the old pine are "wrong by" only 0.001 m, so from a distance it still drew
  half its needles or fewer (bare crowns at 380 m). `generate_lods=false` is the only sure way. The olive, cypress, fig and carob had this fault until LEAF1 (below).
- Weak: at about 60 m the sprigs can look like broad leaves.
- Leaves 2,546 triangles (old 5,772), LeavesFar 1,056 (old 1,924), trunk as before.

## Leaves kept from far off (LEAF1, 28 Dec 2026)

- **Who had the fault:** carob, cypress, fig, olive, oleander from about 300 m at High, 150 m at As now and 60 m at Low; the palm only at Low. Not: the new stone pine, the lemon (its cards are joined, Godot's
  first copy is far off), the bushes (`hill_plants.gd`, `cliff_bush.gd`) and the flowers in pots, which have copies of their own.
- **The cure:** the front and the back of each leaf card were two cards in the same place. Now each is stored once and `trees/leaf_cards.gdshader` draws both sides: half the triangles, the same picture. For that price the
  leaves can stay whole. `IslandTrees._cards()` leaves Godot's copies behind and gives the far leaves one of our own: every other card, 1.41 times as large (`thin` in `godot/data/trees.json`; not the palm, its fronds would come off the trunk).
- After `trees.py` or `trees_new.py`, from the repo root:
  `python3 tools/kit/props/leaf_once.py godot/kit/props/trees/{carob,cypress,fig,olive}.gltf godot/kit/props/trees_new/{oleander,palm}.gltf`
  half its needles or fewer (bare crowns at 380 m). `generate_lods=false` is the only sure way. The olive, cypress, fig and carob still have this fault.
- Weak: at about 60 m the sprigs can look like broad leaves (that is what round 2, below, is for).
- Leaves 2,546 triangles (old 5,772), LeavesFar 1,056 (old 1,924), trunk as before.

### Round 2 (TREE1b): a trial, NOT the game's pine

**Not clearly better from 60 m, so round 1 stays on.** The broad leaves are gone and the grain is fine, but the crown is darker and flatter: few dark hollows, no light tops, and it reads as a dense oak.
Close by (24 m) its flat umbrella is good. A next try: keep these small tufts, but let them radiate from the middle of each clump as the oldest pine's sprigs do, with more light on top and deeper gaps between clumps.

In round 1 a card was one sprig: 17 dots wide from 60 m, so a broad leaf. Now a card is a whole **bough** of some 50 to 90 small tufts (0.19 to 0.31 m), put together from the same pieces of Adam's sheet.
Files: `godot/kit/props/trees_pine3/`, numbers under `pine_boughs` in `godot/data/trees.json`. Trunk, shader, clump places and the three crowns (`pine_crowns.json`) are those of round 1.

- Build: `python3 tools/kit/props/pine_tex2.py SHEET.jpg godot/kit/props/trees_pine3` then `python3 tools/kit/props/pine2.py godot/kit/props/trees_pine3` (it takes its functions from `pine.py` and `pine_tex.py`).
- A clump: four slightly bulging boughs lying on it, eleven standing up and leaning outward. Light at its top, dark at its foot.
- Time on the cloud's renderer: 0 to 1% slower than round 1 from 60 m, the same from 150 m and 380 m.
- **What did not work:** closed round boughs (green balls), smooth light over a whole clump (mushroom caps), light from dark to bright within one card (every card gets a bright rim and reads as a leaf again).
  What works: small tufts, each with its own light, gaps between those at the rim, notches between bundles of needles.
- Leaves 2,106 triangles (round 1 2,546), LeavesFar 1,100 (1,056).
- `IslandTrees.pine_look`: 0 old, 1 round 1, 2 round 2.

## The lemon tree of 22 Dec 2026 (v1.332)

Adam approved a new lemon on 22 Dec 2026: `docs/mockups/lemon-tree/lemon-before-after.jpg`. It is in `godot/kit/props/trees_lemon2/` (Trunk 724
triangles, Leaves 2,454, LeavesFar 512; 5.4 m tall, 5.5 x 5.0 m wide). It is finished: do not remake or recolour it. Its leaf cards are stored
once and `lemon_leaves.gdshader` draws both sides, so it needs that shader (`scripts/island_trees.gd`, `meshes()`). The old lemon was deleted and
taken out of `trees_new.py` and `trees_new_tex.py`, so a rebuild does not bring it back. What is said of the lemon below is about the old one.

## Three new trees: lemon, date palm, oleander (chunk T1, 16 Dec 2026; not in the game yet)

From Adam's picture `docs/reference/trees-lemon-palm-oleander.png`. Files: `godot/kit/props/trees_new/`, listed in
`godot/data/kit_trees_new.json`. Nothing in the game loads them (that is chunk T2). Pictures: `docs/progress/trees-new/`
(`contact-sheet.jpg` has the three beside the five at the same scale, in both views).

- Build, from the repo root (the five above are not touched; `trees_new.py` only borrows the `Tree` class from `trees.py`):
  `python3 tools/kit/props/trees_new_tex.py assets/textures godot/kit/props/trees_new` then
  `python3 tools/kit/props/trees_new.py godot/kit/props/trees_new`
- Same layout as the five: `Trunk`, `Leaves`, `LeavesFar`, metres, pivot bottom centre, shading baked in vertex colour.
- The picture's triangle counts are Trunk + Leaves (its 10,127 for the pine is exactly 4,355 + 5,772), so the same is given here:

  | tree | Trunk | Leaves | Trunk + Leaves (picture) | LeavesFar | size (tall × wide) |
  |---|---|---|---|---|---|
  | lemon | 1,050 | 2,144 | **3,194** (4,180) | 716 | 5.9 × 5.6 m |
  | date palm (`palm`) | 602 | 3,968 | **4,570** (5,840) | 992 | 9.8 × 10.3 m |
  | oleander | 1,428 | 2,208 | **3,636** (5,210) | 736 | 5.0 × 5.5 m |

- **Sizes:** taken from the real trees (an old garden lemon, a Riviera *Phoenix canariensis* with a 5–6 m trunk about 1 m thick,
  a big old oleander). The picture draws the lemon and oleander about as big as the olive; here they are smaller than it,
  as in life. Easy to scale up when planting.
- **Lemon:** a short trunk, four limbs, 56 clumps of oval-leaf cards in a round crown. The lemons are painted into three
  of the four leaf cells (2–4 per card) and drawn over the leaves.
- **Date palm:** 62 fronds in a spiral, young ones up, old ones down, each a bent strip with a V across (the leaflets rise
  from the midrib), the lowest few yellower. Trunk bark is drawn (not a photo): a lattice of diamond leaf bases, with the
  Bark001 photo laid over it for grain. Its far copy is all 62 fronds again, flat and in 4 pieces (one in three made bigger,
  as for the other trees, would make the fronds stick out).
- **Oleander:** 12 thin stems from one root opening like a vase, 46 clumps of narrow-leaf cards, pink clusters on the upper
  half (painted into three of the four cells).
- Bark for lemon and oleander: the Bark002 photo, recoloured (warm grey-brown, smooth grey).
- **Weak, plainly:**
  - Lemon: the leaf cards' outlines show as jagged "oak leaf" shapes at the crown edge; the green is brighter and more
    yellow than the picture's; the lemons sit in pairs and threes on a card, so they look a little patterned close up;
    the crown is closed at the bottom, so you see less of the limbs than in the picture.
  - Date palm: from the side, fronds edge-on are thin; the crown middle can show a little of the brown trunk top; the
    diamond bark is very regular (no rough patches or old frond stubs); the far copy looks more solid and brighter than the
    near fronds, so the swap may show.
  - Oleander: cards pointing down carry flowers too, so a few pink streaks hang under the crown; flower clusters seen
    edge-on read as pink dashes; pink is less dense than in the picture.
  - All three: like the five, cards seen edge-on are thin streaks; they have not been seen in the game's own light yet
    (only in a plain test scene with the game's leaf settings).
- **Bytes added:** 4.6 MB of source files (27 files incl. `.import`) in the repo; the imported versions that go into the
  web export are about 1.8 MB (the palm's leaf sheet is the biggest, 0.45 MB).
