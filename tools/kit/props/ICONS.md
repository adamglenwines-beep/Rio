# UI icons (branch `run/U2-icons`, 11 Dec 2026)

Pictures for the game's top bar and build cards, **rendered in Blender from the game's own 3D
models** on one plain plate. **Nothing in the game uses them yet**: no script loads
`godot/data/icons.json`.

## Where things are
| What | Where |
| --- | --- |
| Icons ready for the game | `godot/ui/icons/<name>.png` |
| Masters (see-through background) | `godot/ui/icons/master/<name>.png` |
| List for the game | `godot/data/icons.json` |
| Render script | `tools/kit/props/icons.py` |
| Models made only for icons | `tools/kit/props/icon_models.py` |
| Contact sheets | `godot/screenshots/icons/icons-all.jpg`, `icons-topbar-28px.jpg` |

## Running it
```
python3 tools/kit/props/icons.py                    # everything, about 10 minutes
python3 tools/kit/props/icons.py --only coin,dock   # some icons (plates and sheets are rebuilt too)
python3 tools/kit/props/icons.py --sheets           # only plates, the list and contact sheets
```
Each icon is rendered with Cycles at twice its size and scaled down. The camera is orthographic,
three-quarter view; the object fills 80% of the frame; one soft sun from the upper left; a ground
that only catches the shadow. The view direction for each icon is in the `ICONS` table in
`icons.py`. The plate colours are the `PLATE_*` numbers at the top of that file.

## Sizes and formats
- **Set A (top bar):** master 256 x 256, game file 96 x 96 on the plate. Drawn at about 28 px.
- **Set B (build cards and house-job badges):** master and game file both 256 x 192.
- Set B game files are 256-colour PNGs with dithering (about 18 KB each instead of 60 KB). The
  rounded corners stay soft. Set A files and all masters are full colour.
- The whole `godot/ui/icons/` folder was about 1.25 MB at U2 (that brief's limit: 1.5 MB). With the ten
  G9 pictures it is about 1.96 MB: 0.2 MB of game files and 0.49 MB of masters were added. The masters
  do not go into the game.
- **Godot import settings:** `compress/mode=0` (lossless) and `mipmaps/generate=true`. This is
  the brief's exception to the project rule of lossy textures: small UI pictures must stay crisp,
  and mipmaps make the 96 px file look clean when drawn at 28 px.
- `godot/ui/icons/master/` holds a `.gdignore` file, so Godot skips that folder: the masters are
  source art and do not go into the game or the browser build.

## What each icon is rendered from
"Kit" = an existing game model, imported from its `.glb`/`.gltf`. "New" = built by
`icon_models.py` in the kit's style with image textures from `assets/textures/`. New models
exist only inside the render; they are not exported to the game.

### Set A
| Icon | Shows | From |
| --- | --- | --- |
| `coin` | two short stacks of gold coins, one coin leaning | new: `coin_stack()` |
| `families` | a man in a cap, a woman in a headscarf, a child | new: `family()` |
| `water` | a wooden bucket full of water, rope handle | new: `bucket()` |
| `food` | one large fish, head to the left | new: `fish()` |
| `fuel` | a small upright bundle of split firewood tied with cord | new: `firewood_bundle()` |
| `faith` | a stout stone roadside cross on steps | new: `wayside_cross()` |
| `stone` | a stepped stack of cut stone blocks | kit: `resources/stone_stack.glb` (Fill2) |
| `wood` | long logs lying flat between stakes | kit: `resources/log_pile.glb` (Fill1) |

### Set B
| Icon | Shows | From |
| --- | --- | --- |
| `well` | stone well with a windlass and bucket | kit: `street/well.glb` |
| `shrine` | roadside shrine | kit: `godot/kit/shrine.glb` (a wall niche), stood on a stone pillar with a tiled cap built in `icons.py` |
| `fish_stall` | stall with striped canopy, fish on the slab, crates | kit: `market/stall_fish.glb`, `market/stall_canopy.glb`, `harbour/fish_crate.glb` |
| `wood_store` | lean-to with stacked firewood | new: `lean_to()`; kit: `goods/firewood_stack.glb` |
| `chapel` | small white chapel, bell-cote and cross | new: `chapel()` |
| `store_house` | two-storey stone store, wide arched door, hoist | new: `store_house()`; kit barrels, crates and sacks from `resources/` |
| `dock` | wooden dock over water with a moored gozzo | kit: dock pieces built by `dock.py` (abutment, 2.4 m and 4.8 m walkways, rails, lamp, pier head); `boat/gozzo.glb` |
| `slipway` | stone slipway with a boat hauled up | kit: `shore/slipway.gltf`, `shore/quay_wall_2400.gltf`, `boat/gozzo.glb` (Beached) |
| `dockhouse` | dockhouse level 1 | kit: `dockhouse/dockhouse.glb` (Level1) |
| `home` | plain two-storey house, pink plaster, green shutters | new: `house_home()` |
| `fishing` | gozzo pulled up, net heap, crate of fish | kit: `boat/gozzo.glb` (Beached), `harbour/net_heap.glb`, `harbour/fish_crate.glb` |
| `woodcutter` | axe in a chopping block, split logs | new: `chopping_block()` |
| `quarry` | pick leaning on stone blocks | kit: `resources/stone_block.glb`; new: `pickaxe()` |

## Choices I made without asking
- **`families` is three figures, not a house.** A house would look like `home`, `chapel` and
  `store_house`. Figures are the usual sign for "people".
- **`faith` is a cross, not the shrine**, so it does not repeat the `shrine` build card, and a
  cross has the strongest outline at 28 px.
- **`food` is one fish**, not a crate: a crate of fish is a grey smudge at 28 px.
- **Harbour pieces stand on a plain slab of sea.** Without water a dock is a table on long legs.
  Piles and quay walls are cut off just under the slab.
- **`slipway` is mirrored** (rendered, then flipped) so it runs the other way from `dock`.
- **`home` is a new simple model**, not the house kit: the kit's wall pieces get their colours
  from the game at run time and have no ready-made whole house.
- The kit's flat-colour slots were repainted for some icons (stone darker, log ends paler, well
  water bluer). The game repaints these slots too.

## Telling them apart at 28 px (set A)
Checked on `icons-topbar-28px.jpg`. Three rounds.
| Pair | Risk | What separates them now |
| --- | --- | --- |
| `fuel` / `wood` | both brown wood | fuel is a **tall upright** bundle with two cord rings; wood is a **low, wide** pile of long logs seen end-on |
| `stone` / `wood` | both low piles | stone is pale grey, square steps, seen **from the left**; wood is dark, round ends, seen **from the right**. Round 1 had stone as a low wide stack from the right, too like wood: changed to the taller stepped stack and turned the view |
| `faith` / `stone` | both grey stone | faith is a tall thin cross; stone is a low heap. Round 1's cross was white and thin and vanished into the plate: made darker and twice as thick, flower pot removed |
| `food` / `water` | both blue | fish is a thin diagonal with a forked tail; bucket is a round tub. Round 1's fish was too thin: made a third deeper with bigger fins |
| `coin` / anything | none | the only yellow, the only flat round shapes |

## What is weak
- **`stone` and `quarry`**: the kit's stone blocks are plain grey with no texture, so they look
  like putty next to the textured models. `stone` at 28 px is the least clear of set A.
- **`wood`**: dark, and the log ends are small; at 28 px it is a dark bar. It differs from
  `fuel` by shape, but neither is pretty at that size.
- **`faith`**: reads as a cross, but a grey cross on steps can also say "grave".
- **`families`**: peg figures, no arms or faces. Clear, but toy-like.
- **`slipway`**: the least clear build card: a ramp into blue with a small boat. The quay walls
  are two short stubs.
- **`well`**: a stand-in; replace when the final wells exist (change `b_well` in `icons.py`).
- **`shrine`**: the pillar under the kit niche is my own addition and is plain.
- **`fishing`**: the net heap is small and brown and can be missed; the boat carries the icon.
- **Roof tiles and stone walls** on the new buildings are flat pictures on flat faces (no
  modelled tiles); fine at this size, not for anything larger.
- **Shadows** fall to the lower right and are cut by the plate edge on wide objects.
- The plate is light. Pale objects (chapel, fish belly) have less contrast than dark ones.
- Kit models are flat colour and new ones textured, so the two families do not match exactly.
- Nobody has seen these in the game: the 28 px check is a scaled-down picture, not the real bar.

## Added in T2 (14 Dec 2026, v1.202): the top bar's eight missing pictures
Set A (96 x 96 on the plate, drawn at 24 points on the bar). Render only these:
```
python3 tools/kit/props/icons.py --no-sheets --only porters,mules,tartana,leudo,approval,lime,tiles,stuck
```
**Careful:** every run of `icons.py` rewrites `godot/data/icons.json` from its own table and drops entries
made by other tools (pier, piazzetta, trade post). After a run, restore that file with git and add the new
entries by hand. And `icons.py --help` is not a help flag: it renders everything.

| Icon | Shows | Rendered from |
| --- | --- | --- |
| `porters` | a man bent under a big sack, with a staff | new: `porter()` |
| `mules` | a pack mule from the side, long ears, two panniers | new: `mule()` |
| `tartana` | a tartana under sail on a slab of sea | kit: `boats/tartana.glb` (Sailing) |
| `leudo` | a leudo hauled out, sail furled, mast cut off at 8.2 m | kit: `boats/leudo.glb` (Beached) |
| `approval` | a laurel wreath, open at the top, red ribbon | new: `laurel_wreath()` |
| `lime` | a wooden bin heaped with white lime | kit: `goods/lime_bin.glb` (Fill2) |
| `tiles` | a stack of curved clay roof tiles | kit: `goods/roof_tile_stack.glb` (Fill2) |
| `stuck` | an orange three-cornered sign with a black mark | new: `warning_sign()` |

Blender is the `bpy` module (5.3.1 here). The Godot `.import` of each new file has `compress/mode=0` and
`mipmaps/generate=true`, like the others.

## Added in G9 (12 Dec 2026, branch `run/G9-assets`): stalls, osteria, church, five house jobs
Ten more set B pictures (256 x 192), made with the same script, plate, light and sizes. Until now
every stall borrowed the fish stall's card, the osteria the store house's, the churches the
chapel's and the new house jobs the plain home's. **The game does not use the new names yet**:
`godot/data/ui.json` still has to be pointed at them.

Render only these (about 20 seconds each on a free machine):
```
python3 tools/kit/props/icons.py --no-sheets --only shellfish_stall,lemon_stall,clothing_stall,osteria,church,shellfish,lemon_grower,winemaker,fibre_gatherer,clothing_workshop
```
`--no-sheets` is new: it leaves the contact sheets in `godot/screenshots/icons/` alone (they were
not rebuilt in G9, so they still show only the first 21 pictures).

| Icon | Shows | Seen from | Rendered from |
| --- | --- | --- | --- |
| `shellfish_stall` | stall with trays of mussels and scallops, two domed lobster pots in front | the left | kit: `market/stall_canopy.glb`, `buildings/display_shellfish.glb`, `harbour/lobster_pot.glb` |
| `lemon_stall` | stall with baskets of fruit, three baskets of lemons in a row in front | straight on | kit: `market/stall_canopy.glb`, `market/display_fruit.glb` (Fill2), `resources/lemon_basket.glb` |
| `clothing_stall` | stall with white and blue bolts of cloth, white and red bolts stacked in front | its right end | kit: `market/stall_canopy.glb`, `goods/linen_bolts.glb` |
| `osteria` | ochre house, open arched door, sign, vine pergola with a table | the left | kit: `buildings/osteria.glb` |
| `church` | rustic stone church: gable front with wheel window, long nave, bell tower | the left | kit: `buildings/church_rustic.glb` |
| `shellfish` | lobster pot with a tray of mussels and scallops in front | the left | kit: `harbour/lobster_pot.glb`, `buildings/display_shellfish.glb` |
| `lemon_grower` | two baskets heaped with lemons | the right | kit: `resources/lemon_basket.glb` |
| `winemaker` | big wine cask on its cradle, basket of grapes | the left | kit: `resources/wine_cask.glb`, `goods/grape_basket.glb` |
| `fibre_gatherer` | a tied sheaf of stalks standing, another lying | the right | new: `icon_models.sheaf()` |
| `clothing_workshop` | three stacks of bolts of cloth: white, blue, red | the left | kit: `goods/linen_bolts.glb` (Fill2, Fill1, Fill0) |

### Choices made without asking (G9)
- **Import settings differ from the first 21.** The G9 brief asked for the project rule
  (`compress/mode=1`, `compress/lossy_quality=0.85`) on the new `.import` files; the first 21 keep
  lossless (`compress/mode=0`). The new `.import` files were written by hand from
  `fish_stall.png.import` (new uid, path hash = md5 of the `res://` path) and **have not been through
  a Godot import run**; Godot rewrites them if it disagrees.
- **All four stalls have the same red and white canopy**, because the game draws them all with the
  kit's plain canopy. They are told apart by the view (fish: from the right; shellfish: from the
  left; lemon: straight on; clothing: end-on) and by what stands in front (fish crates, two domed
  pots, three yellow baskets, stacks of cloth). The things in front are 1.5 times life size.
- **Some cloth is dyed blue and red for the picture** (`dye()` in `icons.py`). The kit's linen is
  all off-white, and a stack of white rolls reads as pipes or peeled logs. The game shows white.
- **`winemaker` is the cask, not the `cellar_door` model**: the cellar door is another green arched
  door, like `store_house` and `osteria`. A cask on its side is a shape no other card has.
- **`shellfish` uses the lobster pot** because that is the prop the game puts by a shellfish
  family's door (`trades.json`), with the mussel tray to say "shellfish" rather than "basket".
- **`church` is the rustic church for both churches.** No second picture was made.
- **`fibre_gatherer` is deliberately plain** (the good is a placeholder): one new model, a sheaf.

### Telling them apart small (G9, checked at 64 x 48 beside the old ones)
| Pair | Risk | What separates them |
| --- | --- | --- |
| `fish_stall` / `shellfish_stall` | same canopy, grey-blue goods | mirrored view; round wicker pots in front instead of flat crates. **The weakest pair.** |
| `lemon_stall` / other stalls | same canopy | the only one seen straight on (canopy is a flat band); a row of yellow |
| `clothing_stall` / other stalls | same canopy | narrow end-on stall, the picture's lower left is cloth in white, blue, red |
| `osteria` / `home` / `store_house` | houses | ochre, seen from the left, pergola and greenery at the right foot; home is pink, store is grey stone |
| `church` / `chapel` | both churches | church is grey stone, long and low with a square tower, seen from the left; chapel is white with a red roof, seen from the right |
| `clothing_workshop` / `clothing_stall` | same cloth | no canopy: low and wide |
| `fibre_gatherer` / `woodcutter` | brown sticks | sheaf is pale straw, tall and thin with a tie; no axe, no block |
| `lemon_grower` / `lemon_stall` | lemons | two big baskets, no canopy |

### What is weak (G9)
- **`shellfish_stall`** is too like `fish_stall` if both are shown tiny: only the facing and the pots differ.
- **`clothing_stall`**: the stall itself is small in the frame, because end-on it is narrow.
- **`fibre_gatherer`**: reads as "bundle of sticks or straw", nothing more (as intended), and the lying sheaf is untidy.
- **`church`**: the stone and slate are grey on a grey-ochre plate: lower contrast than the chapel.
- **`winemaker`**: the grapes are a dark blob at small size; the cask carries it.
- **`shellfish`**: the mussels are near black; the scallops and the pot carry it.

