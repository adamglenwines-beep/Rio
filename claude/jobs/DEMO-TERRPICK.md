# DEMO-TERRPICK

From Adam's answer to DEMO-LOGI's questions (2 Jan 2027, 9:30 PM), word for word: "Terrace food should be picked at the terrace. For now, search for free animations online that w can use. You may even have one already in the github".

- **Status:** Search done (2 Jan 2027). Waiting for Adam to pick which animation to use. Nothing downloaded or built.
- **What it is for:** vines and olives (wine and oil appear at the maker's house today; nobody is seen picking at those terraces), and lemons.
- **Version run:** not yet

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

## Log

- 2 Jan 2027: made from Adam's answer. Nothing searched or built yet.
- 2 Jan 2027: searched the repo and online (list above). Nothing downloaded or built.
