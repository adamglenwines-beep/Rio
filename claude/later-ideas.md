# Borgo — ideas to come back to later

A running list of approaches Adam asked to be reminded of. Nothing here is scheduled. Raise the relevant item when its trigger comes up.

## From Crimson Desert (noted 8 Dec 2026)

| Idea | What it is | Raise it when | State |
|---|---|---|---|
| Screen-space displacement | Goes beyond parallax: changes the outline of a wall or paving edge, not only its surface. Reported as the technique behind Crimson Desert's look, with parallax as its low-quality fallback. | Straight edges and silhouettes become the thing holding the look back, or rounded hand-shaped forms come up again | Not checked whether it is feasible in Godot. Much bigger job than the v1.7 parallax. |
| Rule-based scattering | Fill areas with props by rules (density, scale, slope, exclusion zones) instead of placing each by hand. | The town generator comes back, or pots, plants and terraces need placing across a whole town | Not started. Fits Adam's love of lots of colourful pots. |
| Distance bands | Treat near, middle and far distances differently (Crimson Desert uses roughly 1 km, 3 km, 10 km), with cheap stand-ins far away. | Far hills, the coastline or villages across the bay are added; the empty horizon in the test scene is tackled | Partly: v1.9 paints distant hills into the sky. No real far geometry yet. |
| Tree impostors and detail levels | Distant trees drawn as flat stand-ins, with several detail levels in between. | Vegetation comes back on the list (Adam has parked trees for now) | Not started. |
| Bounced light with colour bleeding | Light picks up colour from surfaces it bounces off. | — | Done in v1.6 (SDFGI on the PC build). |

Sources: 80.lv interview on POM silhouettes inspired by Crimson Desert; Inven Global piece on the BlackSpace Engine; mfagerlund/parallax-mapping-demo on GitHub; G-CON 2026 coverage of tree rendering.

## Links Adam asked to have researched (8 Dec 2026)

| Thing | What it is | Use to Borgo | Raise it when |
|---|---|---|---|
| binbun3d Smoke VFX (itch.io) | Godot 4 pack, 24 smoke presets (smooth and toon), CC0, about US$4.50–6 | Yes, small: chimney smoke, with the toon variants suiting the style. Paid, so Adam buys and uploads it. | Chimneys, cooking fires, lime kiln or olive press get life added |
| 2Retr0/GodotGrass | Ghost of Tsushima-style grass blades via MultiMesh, MIT. README warns LOD swaps are visible and shadows are expensive | Low for a stone town. Its ideas (rounded normals, clumping, scrolling-noise wind) are worth borrowing for terraces and hillside | Hillside, terraces or vegetation return |
| 2Retr0/GodotOceanWaves | FFT open-ocean simulation with foam and spray, MIT, uses compute shaders | **Adam definitely wants open sea and storms later (said 8 Dec).** Overkill for the sheltered harbour and will not run in the browser build, so PC only | After the harbour water pass; when sea beyond the breakwater or weather is tackled |
| Sea of Thieves technical art talk (SIGGRAPH 2018) | How a stylised game dressed up its water, clouds and ropes | High for ideas: water colour that glows at wave peaks, foam where objects meet the water, blurred soft clouds without raymarching, ropes as curves in the shader. Adam is keen on using it | The water pass (item 5 of the Luca list) |
| Canvas of Kings town generation (Reddit) | Poisson-disc points, Delaunay triangulation, Voronoi cells, recursive bisection of plots, objects placed along segments | High for the generator: a proven recipe for lanes and plots; Godot's Geometry2D can do the triangulation | The 2D top-down generator test bed Adam wants |
| DLSS 5 | NVIDIA neural rendering that adds lighting and material detail as a final stage, RTX 50 series, integrated through NVIDIA's Streamline SDK | Not available to us now: found no Godot integration. Watch only | A Godot plugin appears |
| Reddit forest environment post | Could not be read (site blocked) | Unknown | Adam pastes the text |

## Windows and weathering (9 Dec 2026)
Adam shared a paper and a weathering article and left it to Claude what to keep. This is what is worth keeping.

**Paper:** Thaller, Zmugg, Krispel, Posch, Havemann, Fellner (TU Graz, 2013), "Creating procedural window building blocks using the generative fact labeling method". 150 ornate windows from 1860–1890 buildings in Graz, reduced to 14 questions and a library of resizable parts. The PDF itself is in the chat of 9 Dec, not in the repo.

| Idea | What it is | Raise it when | State |
|---|---|---|---|
| Windows as independent slots | Instead of each kit window bay being one whole piece, build it from separate choices: sill (plain / with decoration or brackets below), surround (none / frame / frame with keystone), what sits above (nothing / cornice / pediment / both), opening shape (rectangular / round arch / segmental arch), side pieces (none / pilasters / brackets). | Windows start to look repetitive across a whole town, or wealth levels need more visible steps | Not started. Today the kit has a few fixed window pieces, varied mainly by wealth. |
| The paper's 14 questions as a checklist | count, side, sill, above, frieze, layout, opening shape, frame, pediment shape and its two variations, cornice, brackets below the cornice, what is below the sill | Planning a window-variety pass | Reference only |
| Mouldings separate from parts | One profile swept along any edge dresses any sill, cornice or frame | — | Already how the kit tools make cornices, plinths and string courses (`tools/kit/parts.py` profiles) |
| Keep slots few and independent | The paper's own warning: the method stops scaling where parts interact (a pilaster crossing an architrave; a ledge along the façade doubling as a sill) | Designing the slots | Rule to follow |
| Painted-on Ligurian decoration | In Liguria much window decoration is paint on flat plaster (surrounds, pediments, panels, as in Adam's Portofino photo). The Graz style in the paper is far more ornate in stone than a Ligurian village. So painted decoration, done in the wall paint, is probably the bigger win for Borgo. | The staining run, or any pass that makes the wall paint aware of where windows are | Not started. Depends on the same groundwork as staining. |

**Weathering article** (ShapeShift Technologies facade encyclopedia, "Weathering") and Adam's notes on where stains form. The rules to build on:
- Dirt lands evenly and rain removes it unevenly. Sheltered surfaces (soffits, reveals, under bands and balconies) go darker; washed surfaces go paler.
- Streaks come from concentrated run-off at an edge: sill ends, copings, joint ends.
- A stain starts at a horizontal edge or a fixing and fans downward.
- Rust trails below iron (rails, hinges, brackets); green below copper; algae and mildew on shaded damp walls; damp and salts at the foot.
- A matte, textured, mid-tone surface hides uneven soiling; pale smooth walls show it most.
- Tie the amount to wealth: rich near the clean Portofino look, poor near the patchy Vernazza wall; derelict photos are the far end, not the norm.

The staining item itself, and the check to do before it, are in `claude/roadmap-2026-12-09.md` under "Raised but not scheduled".

## Luca reference (8 Dec 2026)
Adam's target frame is from Pixar's Luca (Portorosso harbour). Top five gaps in order: 1 build a place not a display (hillside, density, backdrop); 2 design the light (done in part, v1.9); 3 break the straight lines; 4 paint the walls and roofs; 5 water and air (air done in v1.9, water not). Adam asked whether 3, 4 and 5 can be done; awaiting his go-ahead.
