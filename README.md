# Trees and forests: reference notes for Borgo (28 Dec 2026)

**For looking things up only. Nothing here is a job.** What to do about trees is talked over in `claude/next-run-sheet.md` on `godot-v1`, part TREES.
This branch holds only these notes, no game. Never merge it into `godot-v1` or `main`.

Written by Claude from the sources named. The posts and pages belong to their makers, so the notes are in Claude's own words; open the links for the originals.

## In short
1. **A forest that runs well and a tree that looks good are two different problems.** Everything in A and B is about running well.
2. **The shared answer for many trees:** near trees are models, far trees are flat pictures of the tree taken from 144 sides ("octahedral impostors").
3. **For Borgo, better single trees come first.** The impostors are worth building only when there are woods big enough to need them.
4. **If we build them, start from B, not A.** B is free code (MIT) for Godot 4.8 and its shadows follow a moving sun, which Borgo has. Take A's eight strips as a later improvement.

## A. KANA's Japanese hills: 103,453 trees in Godot 4.7
Source: @KanaWorks_AI, 30 Nov 2026, https://x.com/KanaWorks_AI/status/2127178787620307256 (Adam pasted the translated post). The maker wrote it to be handed to AI agents such as Claude Code. Inspired by the far trees of GTA 6.

- **Scene:** ground 8 km a side, 103,453 trees, 1920x1080, "my Mac" (model not said). Trees: Poly Haven, CC0. Firs stand in for cedars; jacaranda leaves were recoloured as cherry blossom.
- **Baking:** the upper half of the sphere in 12 x 12 = 144 views (hemi-octahedral), orthographic camera, 4x supersampling. Three atlases: colour; normal with depth; baked lighting. Each view is a tall narrow strip without empty space at the sides.
- **Drawing:** for each pixel the 3 nearest views, blended by barycentric weights. The depth is marched along the line of sight: a blurred depth map (mip + 4) finds the shell of the crown, then a binary search. Views that differ much from the others fade out (no ghosts,
  no flicker). The card stands at the very front of the tree: in perspective the picture can only shrink, so nothing is cut off.
- **Eight strips:** left and right edge of each row from the alpha of all 144 views, joined for each of 4 elevation bands. Dynamic programming places the cuts so that the area of the eight strips is smallest; the cuts are the same in all bands, the widths differ.
  Transparent pixels a tree: -31% at 30 m, -48% at 100 m; whole forest -49.6% (27.13 to 13.67 million a frame).
- **Shadows:** 8 more views along the sun's direction, one every 45 degrees; trees are turned only in 45 degree steps. One tight card, one texture read. With the full march, shadows alone cost over 1 second a frame.
- **Grouping** (from a reply): the eight strips are one small mesh, so one MultiMesh instance a tree. Tiles of 256 m, culled by tile, a few hundred draw calls in all.
- **Traps:** minimising the window makes the main loop run at fixed intervals and spoils the timing: render to an offscreen SubViewport, and measure once the shaders have compiled. In a MultiMesh, `MODEL_MATRIX` in `fragment()` has no instance transform:
  pass the matrix from `vertex()` in a varying when writing depth or normals.
- **Times (wall clock, whole frame):** one card 51.4 ms (19.5 fps); eight strips 33.7 ms (29.6 fps); the nearest 100 real trees, nothing saved, 292 ms (3.4 fps).
- **No code was found published with it**, only the description.

## B. PelvisBass, Godot-Experiments: free forest code for Godot 4.8
Source: https://github.com/PelvisBass/Godot-Experiments, `docs/vegetation_grass/`, read 28 Dec 2026. Code MIT (keep the notice, add it to the credits if used). Look at `THIRD_PARTY_NOTICES.md` before taking anything else from it. Claude read the guide; it has not been run.

- Near trees are models. Between 28 and 40 m they dissolve into impostors, one quad each, 144 views of 192 x 192 pixels, from straight above to 10 degrees below the horizon.
- Baking takes 432 frames a tree and makes one file of 12 to 15 MB, to be kept in the game. Empty space is filled with the nearest tree colour, so the edges do not go pale or dark from far off.
- The three nearest views are blended; past 185 m only one. Depth gives parallax inside the crown.
- **Shadows: a second quad that faces the sun and writes the baked depth. It works with a moving sun** (its demo has one).
- Model and impostor share normals, light and a matching dither, so the change is hard to see.
- **Limits it names:** smeared closer than about 15 m; branches do not move by themselves in the wind; from low below the horizon the lowest view is used; trees are fixed once added.
- Times at 1920x1080 on an RTX 5070 with a Ryzen 5 9600X, 12,000 trees with grass: 3.0 to 4.7 ms. Video memory 411 MB for the scene.
- Needs Forward+ and compute shaders, so not the Compatibility renderer that some cloud checks use. Set up for Direct3D 12 on Windows, tested only on Linux with Vulkan.
- Each tree scene must hold **one** mesh. Ours hold three (`Trunk`, `Leaves`, `LeavesFar`), so they would need joining first.

## C. Other things worth knowing
- **Talk:** Karl Bittner, "Plants, Polygons and Pixels", GodotFest 2025, 45 min, CC BY 4.0: https://media.ccc.de/v/godotfest2025-plants-polygons-and-pixels-large-scale-vegetation-rendering-in-godot. Realistic trees and grass with EZ-Tree and Blender, plants from photographs. Only its page was read.
- **Budget by distance** (FoliMesh, who also sell trees: https://dev.to/eviston/how-to-build-a-forest-in-godot-4-that-doesnt-kill-your-fps-multimesh-lod-and-visibility-ranges-1oi6): about 14,500 triangles to 30 m, 4,000 to 70 m, 1,150 to 150 m, then 2.
  Alpha scissor for leaves, not blending. Groups of 24 to 32 m. Godot's own reduced models thin out crowns: Borgo found the same (`claude/engine-facts.md`, "Trees with leaf cards").
- **EZ-Tree:** free tree maker in the browser, MIT, gives GLB: https://github.com/dgreenheck/ez-tree
- **Poly Haven trees (CC0):** 13, among them firs, pines, jacaranda and "island" trees; none is named as olive, stone pine or cypress; 150,000 to 17 million triangles: https://polyhaven.com/models/nature/trees
- **mint.gg (CC0):** stone pine, olive, cypress, fig, each about 19,000 triangles: https://mint.gg/free-3d-models/style/realistic/trees. Looks not judged.
- **Manor Lords:** Megascans and own photogrammetry: https://insiders.intel.com/projects/manor-lords

## D. What this means for Borgo
- **Our trees** (`godot/kit/props/trees*`, `scripts/island_trees.gd`, `data/trees.json`): 3,000 to 12,000 triangles, far leaves of 640 to 2,120 from 85 m (45 m for the three newer ones). They are light. A's "100 real trees in 292 ms" was with models of hundreds of thousands to millions of triangles and does not hold for ours.
- **Why they look artificial:** leaf pictures drawn by a script; one model for each kind; an even crown. None of A or B changes that. An impostor is a picture of the tree it is given: a plain tree gives a plain forest.
- **His PC** (GTX 1050 Ti, i7-3770) needed about 64 ms an ordinary picture in his big town at v1.470. Far trees must cost next to nothing. Neither A nor B was measured on a card like his.
- **The sun moves in Borgo.** A's shadow views are tied to the sun's direction; B's follow it.
- **The camera looks down from above.** Both cover that: their views go up to straight overhead.
- **Order, if it is ever a go:** 1. one good stone pine; 2. three versions of it; 3. Godot 4.8 (K6); 4. B with our tree in a small test scene, timed on his PC; 5. A's strips only if the empty pixels prove to be the cost.
