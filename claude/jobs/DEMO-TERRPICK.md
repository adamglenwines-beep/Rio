# DEMO-TERRPICK

From Adam's answer to DEMO-LOGI's questions (2 Jan 2027, 9:30 PM), word for word: "Terrace food should be picked at the terrace. For now, search for free animations online that w can use. You may even have one already in the github".

- **Status:** ✅ done, v1.626: picking at the terrace, with a stand-in movement. Movements for Adam to film listed below. Two questions for Adam.
- **What it is for:** vines and olives (wine and oil appear at the maker's house today; nobody is seen picking at those terraces), and lemons.
- **Version run:** v1.626

## What the game has already (checked 2 Jan 2027)

- The people (`godot/kit/people/people.res`) are on the skeleton of Quaternius' Universal Animation Library 1 (UAL1, CC0): 65 bones, Unreal mannequin names (`pelvis`, `spine_01`, `hand_r` ...). See `tools/kit/people/villager_ual.py` and `tools/kit/people/new/README.md`.
- `godot/kit/people/test/villager.glb` holds seven UAL1 clips: Walk_Loop, Walk_Formal_Loop, Idle_Loop, Idle_Talking_Loop, Sitting_Idle_Loop, **PickUp_Table**, Push_Loop. Only the walk, idle and talk are used by the game now (`src_anim.py`).
- **No picking movement exists.** The people have only the walk, the standing and the talking; the lemon picker has no movement of its own at the trees (the badge with the lemon and the number shows what is picked).
- **PickUp_Table** (a short reach forward to waist height, under 1 second): could be looped as a rough "pick from a vine" at waist height. It would not do for reaching up into a lemon or olive tree.
- **evening.py poses** (`tools/kit/people/new/evening.py`, FEAST2): still postures, among them `down` and `stoop` (bent down). These are still pictures, not movements, but a stoop could serve for picking fallen olives off nets.
- **The rope man's bones** (`tools/kit/people/bones/pack_bones.py`, `tools/bake_bones.gd`, `shaders/bones.gdshaderinc`, Y9): the way the game plays a movement kept as bones in a shader. This is the route a picking clip would take into the game; it is not itself a picking movement.
- Baskets already made: `kit/props/goods/grape_basket.glb`, `kit/props/resources/olive_basket.glb`, `kit/props/resources/lemon_basket.glb`; hands round a load: `holds.py` and `data/hand_loads.json`.

## Free animations found online (2 Jan 2027)

Only ones whose licence allows use in a game and sharing in a public repo are listed.

1. **Quaternius, Universal Animation Library 2 (UAL2)**: https://quaternius.com/packs/universalanimationlibrary2.html (also https://quaternius.itch.io/universal-animation-library-2). Licence: **CC0** (public domain, free for commercial use, no credit needed; fine in a public repo). Clips named in its list: **Farm_Harvest** (about 2.5 s, picking from a plant at low height), **Farm_PickingTree** (picking from a tree), Farm_Watering, Farm_PlantSeed, **Walk_Carry_Loop** (walking with a load held in front), Idle_Carry. **Skeleton: the same rig as UAL1**, so it fits the game's people with no retargeting. The download is "name your own price"; the free Standard file can be had for $0. Another project's list of the free clips includes Farm_Harvest, Farm_Watering and Walk_Carry_Loop, but **not Farm_PickingTree**, so the tree-picking clip may only be in the paid Source version ($14.99). Not checked by downloading.
2. **Quaternius, Universal Animation Library 1 (UAL1)**: https://quaternius.com/packs/universalanimationlibrary.html. Licence: **CC0**. Adam already has its zips (villager_ual.py was made from them). Useful clips beyond PickUp_Table: **Fixing_Kneeling** (about 5 s, working with the hands while kneeling: could be picking low vines or gathering olives from the ground), **Crouch_Idle_Loop**, Interact. Skeleton: the game's own.
3. **KayKit Character Animations**: https://opengameart.org/content/kaykit-character-animations. Licence: **CC0**. Has "Pick up" and "Interact", nothing for harvesting. Skeleton: KayKit's own rig, **not** the game's; would need retargeting. Not recommended.

Left out:
- **Mixamo** (Adobe): free to use in a game, but whether its animation files may be shared in a public GitHub repo is unclear (Adobe's own forum could not say), and it needs an Adobe account.
- **Kevin Iglesias, Human Villager Animations FREE** (https://kevdev.itch.io/human-villager-animations-free): has "gathering berries from bushes", but the page gives no licence, so it can't go in a public repo.
- **Kenney** Animated Characters (CC0): no picking or harvesting clips listed.
- **Sketchfab**: no suitable free picking animation found.

## Pick (Claude's suggestion, for Adam to decide)

UAL2's free Standard file: **Farm_Harvest** for vines, **Walk_Carry_Loop** for carrying the basket home, and, for olives and lemons, **Farm_PickingTree** if it is in the free file (checked on download), otherwise UAL1's Fixing_Kneeling or a looped PickUp_Table. All CC0 and on the game's own skeleton, so nothing needs retargeting.

**Question for Adam:** should the next run download UAL2 Standard (free) and use these clips? Or is buying the Source version for Farm_PickingTree worth it to you? (Nothing is bought or downloaded until you say.)

## Adam's later words (3 Jan 2027)

"Any animations that you need but can't get online for free as a rule for the game i will film myself doing those actions". UAL2 could not be had: it is not in Rio or in Rio-reference, and quaternius.com is refused by the network here. So nothing was downloaded, and the build uses what the repo has.

## What was built (3 Jan 2027)

1. **Grapes and olives are picked at the terrace too** (data/gather.json): winemakers walk out to their vines and olive growers to their olives (terrace or flat field, whichever is nearest and greenest, as for lemons), pick there for 2.5 hours, and walk home with the day's goods. Lemons were already picked at the trees (DEMO-LOGI) and still go straight on from there. Claude's pick: grapes and olives go home first (the cellar and the press are at the house), so what is made, when and where, is exactly as before: looks only. No crate is added or lost (checked: the picker has the day's 7, and then they are at the house, as before).
2. **Who picks moves while picking** (new scripts/picker_view.gd, numbers in data/gather.json picking). Within 30 m of the camera, somebody who stands picking at a terrace or field is drawn as the test villager (kit/people/test/villager.glb, UAL1, CC0) playing a looped reach, out and back (PickUp_Table, played slowly back and forth). At most 24 at once; further off, or more than that, they stand still as before. The walk out and home is the game's own figure as before.
   - Why the villager: the game's own man and woman are baked moments of a walk (kit/people/people.res), so they cannot play a new movement without making them again in Blender (needs bpy, numpy and scipy, which are not here and may not be downloaded). The rope man's bones (Y9) need the same tools. The villager has the UAL1 skeleton and its clips inside, so Godot can play them directly. First try, it played (checked in the game).
   - Tree picking uses the same reach, a little slower: the best there is (UAL1 has no reach up).

## Stand-ins, for Adam to film himself

Each of these is drawn with a movement that is not the right one. A short clip of each, filmed from the side, about 3 to 5 seconds, looped start to end:

1. **Picking from a tree (lemons, olives)**: stand facing the tree, reach up to head height or a little above with one hand, twist a fruit off, bring it down to a basket held against the hip or hung from the other arm, and reach up again. Now: the waist-height reach (PickUp_Table).
2. **Reaching up** (high branches): both arms up above the head, pulling a branch down a little with one hand and picking with the other. Now: the waist-height reach.
3. **Picking grapes from a low vine**: bend at the knees and the waist, hold the bunch with one hand, cut it with a small knife or shears with the other, put it in a basket on the ground, step along the row. Now: PickUp_Table, a reach forward to waist height.
4. **Gathering olives from nets on the ground** (later, if wanted): crouch, gather olives off a net into a basket. Now: not shown (the olive picker uses the tree reach).
5. **The figure itself**: while picking, the picker is the test villager (red cap, white shirt), not the game's own man or woman, so the figure changes when it stops to pick. The real fix is the movements above made on the game's own man and woman.

## What was checked, and how

- tests/gather_test.gd (26 checks, all pass; 8 new): winemakers pick at the vines and olive growers at the olives; both go home first, lemons still go straight; the spot is the one the terrace or field gives; none lost and none more (the day's 7 in hand, then at the house); he stands at the vines while picking; which reach each good's picker makes; the model has every movement asked for.
- tests/hand_loads_test.gd passes.
- The game itself (tests/qa/terrace_pick.gd, with a save made in v1.620): a flat field of lemons and a lemon grower family beside it; at the middle of the picking the camera goes there: the picker stands at the field, reaching, playing PickUp_Table, with 2 lemons in hand so far.
- Pictures (the cloud's simple renderer, not Forward+): docs/progress/demo-terrpick/picker-side-a.png and picker-side-b.png: the picker stands beside the lemon tree, on the ground, at a person's size, reaching towards it. A first picture showed him standing in the trunk: the flat field now gives picking spots half a row off the trees (scripts/flat_fields.gd spots; checked in tests/flat_fields_test.gd).

## What is not proved

- How it looks on Adam's PC (Forward+), and on a walled terrace (only a flat field was pictured).
- The speed on his PC with many pickers near the camera (each is a figure with its own skeleton; at most 24).
- Grapes and olives are carried home as "wine" and "oil" in the hands (the hand loads the game has), not as baskets of grapes and olives.

## Questions for Adam

1. Should grapes go straight from the vines to a press house or cellar, and olives to the olive press, as lemons go straight to the stall? (Now both go home first, as before.)
2. Is the villager all right as a stand-in until you have filmed the movements, or would you rather the pickers just stand still until then? (One switch: data/gather.json, picking, most = 0.)

## To test next week

1. Open a town with a lemon, vine or olive terrace (or sow a flat field: Terraces, key I, choose Lemons, click once on flat green ground) and make a house near it a grower family (Functions).
2. Play to the morning, about 8 to 10 o'clock: the grower walks out to the terrace. Zoom in close (within about 30 m): while picking, the figure reaches out and back, over and over.
3. Say whether the villager figure and the reach look acceptable as a stand-in, and which of the movements above you will film.
4. A winemaker or olive grower walks home again after picking; a lemon grower leaves the lemons at the trees for the carriers, as before.

## Log

- 2 Jan 2027: made from Adam's answer. Nothing searched or built yet.
- 2 Jan 2027: searched the repo and online (list above). Nothing downloaded or built.
- 3 Jan 2027: built on branch claude/demo-terr3 with what the repo has (villager.glb, PickUp_Table); grapes and olives picked at the terrace too. Nothing downloaded. Not yet published.

## Quaternius, tried again (3 Jan 2027, session 2b lead)

Adam allowed quaternius.com and *.quaternius.com. Its UAL2 page (read 3 Jan 2027) says CC0 and "A portion of the kit is completely free", but its free download is served from quaternius.itch.io, which this machine's network still refuses. So nothing was downloaded, and the stand-in above stays. To get the free clips (Farm_Harvest, Walk_Carry_Loop, perhaps Farm_PickingTree): allow quaternius.itch.io and itch.io's download host, or download the free Standard file on the PC and put it in Rio-reference. Rio-reference and Rio hold no UAL2 files (checked 3 Jan 2027).
