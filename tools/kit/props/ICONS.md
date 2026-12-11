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
- The whole `godot/ui/icons/` folder is about 1.25 MB (limit: 1.5 MB).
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
