# Measured facts about Godot: Where the time goes, and what things cost

A part of `claude/engine-facts.md`, moved here word for word on 3 January 2027 (ARCH2). That page is the index. A new fact: its section at the end of the file that fits, and a line in the index.

## Frame time: where it goes (measured 12 Dec 2026, K6, v1.99 → v1.100)
- **The game's own scripts are a small part of a frame.** Timed part by part with `--scripttime` (headless, the
  scripted two-town game with a route boat and six show boats, 26 houses), in ms a call: day tick 0.03, fishing
  boats 0.02, route boats 0.06, trade ships, voyages, outposts and wall courses under 0.01 each, the top bar and
  panels 2.2 but only twice a second (about 0.07 ms a frame averaged). All together under half a millisecond.
- **One part was wasteful: building sites.** Each site, each frame, counted the town's jobless families (a walk
  over every house plus a sort) to set the carrying speed: 1.59 ms a call with a handful of sites. Counted once
  per town and kept for half a second it is 0.23 ms.
- **The headless frame total (6.9 ms) is the engine's own frame pacing, not work**: it did not move when the
  scripts got cheaper. Do not use it as a measure.
- **`Performance.TIME_PROCESS` includes drawing** when a window is open; it cannot separate scripts from drawing.
- **The cloud shell's browser draws in software** (no graphics card): 1.2 to 1.8 seconds a frame at 1280x720 for
  700,000 to 2 million triangles. That says nothing about a real PC except which view is heaviest: the town
  close-up and the boats view draw about 2 million triangles and 2,000 objects, the wide sea view 0.7 million
  and 1,300. Frame time on a real graphics card can only be read on Adam's machine (Test tools shows it).
- `tools/run/web_bench.cjs` runs the exported build in headless Chromium with game flags and reads the game's
  "Frame time" lines; `WEB_ROOT=dir` points it at another build for a before/after.

## Where the time goes in the game (measured 14 Dec 2026, v1.197, plan S1; full report `claude/speed-review.md`)
- Times are from the cloud shell with no window; proportions carry over to a PC, milliseconds do not.
- **One whole redraw (`PlotField.refresh(false)`) costs about 15 ms a house**: 211 ms at 22 houses, 1,164 ms
  at 76 houses in three towns. It grows with houses and towns, not with days played.
- Every caller redraws every town: end of rent day, ship or route news (a second one the same night),
  each arriving family, `approve_all_upgrades`, and a brush stroke when a family is waiting.
- Inside one redraw at three towns: families' day 263 ms, `_uphill` 236 ms (it rebuilds two 4.4 MB maps of
  the whole island), yards 175, buildings 166, town life 158, houses 41.
- `refresh()` with replanning is about 2.4 times a plain redraw (2,810 ms at three towns).
- Every other night job together is under 15 ms. Per frame the rules cost about 3 ms. Do not look there.
- Autosave grows with `records.days` (93% of the save file): 65 ms at day 94, 388 ms at day 400, then level
  because `records.json` `keep_days` is 400.
- A house going up (a "Site") is about 360 nodes and about 61 draw calls. Sites only progress on real
  frames (`_build_sites`), so a scripted game that calls `_play_tick` alone piles them up: node counts from
  such a run are not real.
- Playing 300 more days and then loading the save in a new process gave the same redraw time. The "slower
  the longer you play" build-up was not found in the rules.
- `main.parallax_mats` gains an entry on every paving rebuild and is never cleared (2,236 after 400 days).
- R1, R3 and R6 did not change the plain redraw (within 8%). R1 made replanning 15% slower, R6 20% faster.

- **Picture runs of the scripted game need `--play`** (16 Dec 2026). Without it the run never reaches its pictures.
  This works in a cloud session in about 6 minutes (Godot 4.7.2); keep the slash at the end of the folder:
  `xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 -- --play --freshstart --freshquiet --arrowshots=/tmp/arr/`
  (It ended with exit code 134 at quit until v1.341. That was a real crash, mended 23 Dec 2026: last section of this file.)

## What costs on a GTX 1050 Ti at 1920 x 1080 (measured 19 Dec 2026, `docs/progress/smooth/report.md`)
- The cost follows the number of dots and the work per dot, not the number of things: 2,800 draw calls took 71 ms where
  the sea filled the view, 6,900 took 48 ms close in the town.
- `if` round picture look-ups in a shader does save time on this card: the sea's share fell by more than half.
- SSAO (half size) 7 to 11 ms; MSAA 4x to 2x 3 to 5 ms; FSR at 77% 8 to 12 ms; the sun's shadows 4 to 8 ms; the shadow
  filter's quality, a 2048 shadow map, anisotropic 8x to 2x: under 2 ms, about the noise.

## Pictures packed for the card (BPTC) are slow in the cloud only (found 24 Dec 2026, the solid cliffs)
- A real card unpacks `compress/mode=2` pictures by itself, at no cost, and they take a quarter of the video memory. The cloud has no card: it unpacks
  every dot it reads by program. One frame of the rock alone took 4.1 s of processor time with them and 0.79 s with the same pictures unpacked
  (`compress/mode=1`); the v1.339 rock took 0.77 to 1.15 s.
- So: before comparing speed in the cloud, unpack the BC7 ones (kind `fine_bumps` in `godot/data/pictures.json`). The other packed kinds do no harm (V1, below).

## One more material can make every frame 30 percent slower, in the cloud only (found 25 Dec 2026, the new big boats)
- In the late save from 45 m over a harbour, the new boats' yard, sails and ropes cost 300 to 500 ms a frame, all or nothing: the same for one boat as for five, with an empty picture shader, with every corner folded into one point,
  without shadows; nothing with a plain material, nothing from 130 m, nothing in a small town.
- The cloud's software card (llvmpipe) keeps its translated shaders in a store of limited size. Once a view needs more than fit, it translates some of them again **every frame**. Seen with gdb: the driver's thread was in the
  compiler (libLLVM) in 6 of 16 looks with the rigs in view and in none of 14 without, with ten times the page faults, while the four painting threads (`llvmpipe-0` to `-3`) had the same work as before. A real card translates once.
- So when a new material costs the same however little of it is seen, compare the time of the painting threads (`/proc/self/task/*/stat`), not the frame, before making the picture poorer.
- Seen again with the fisherman's net (H2, 25 Dec 2026), late save from 150 m: drawing the splash drops of 7 boats, a few dots, made a frame 345 ms longer, with the same work for the painting threads (1,833 and 1,834 ms).
  With the drops not drawn, another view order still gave 330 to 400 ms more, all or nothing, again with the same painting work. What tips it over there was not found. `tests/qa/net.gd --why` and `--time` print the threads' work.
- In a Godot shader `findLSB()` of a `uint` gives a `uint`: write `int(findLSB(x))`. A shader that does not compile is no error for `--check-only`; only a run that draws shows it.

## How many things may have shader numbers of their own (measured 26 Dec 2026, V11)
- In the PC renderer too, `set_instance_shader_parameter` works for about 4,095 things at once as Godot comes: of 4,300 panes made in a test, 205 were refused ("Too many instances using shader
  instance variables"). Each thing takes 16 places in one store, however few numbers it uses. The late save has 629 window panes for 53 houses, so the end was near at about 340 such houses.
- `rendering/limits/global_shader_variables/buffer_size` in `project.godot` is that store. It is 262144 since V11 (it comes as 65536): room for about 16,000 things, for 3 MB more. The same test
  then made all 4,300 without a word.
- A `vec3` uniform without `source_color` is taken as light, not as paint: `vec3(0.07, 0.08, 0.09)` in a shader is ten times as bright as `Color(0.07, 0.08, 0.09)` in a material.

## Drawing programs are made ready ahead only if the project's smoothing is the one really used (V2, 25 Dec 2026; read in its source and counted)
- Godot makes the drawing programs ("pipelines") of every mesh when it comes into the scene, all kinds that a frame may need, also the plain-depth one that is only used
  while the corner shade is off. But it makes them for the edge smoothing in **`rendering/anti_aliasing/quality/msaa_3d` of the project settings**, not for `viewport.msaa_3d`.
  The project says 4 samples, "Picture: smooth" sets 2: so every program made ahead was for nothing, and each was made a second time in the middle of the first
  picture that needed it, while the picture waited. Late save: 155 of them at the first pictures, 2 more on seeing the next town, 33 when the shade went off for the first time.
- `scripts/quality.gd` now sets the project setting too, for the session (Godot reads it anew every frame): 0 are made in a picture, in all three cases.
- What still happens: from its first use Godot also makes a quicker variant of each, on other processor threads, and draws with the general one until it is there. Nothing waits
  for it. Without a graphics card the same threads paint, so there the first such picture still takes about 700 ms longer.
- To count: `RenderingServer.get_rendering_info(RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)` = made while a picture waited (should stay 0 in play); `..._SPECIALIZATION` = variants
  in the background; `..._MESH`, `..._SURFACE` = made ahead.

## What a picture costs the processor (FPS2, 29 Dec 2026; the whole story: `docs/reports/processor.md`)
- **Fewer things is not always quicker.** The engine already draws equal pieces (same mesh and same material) in one go. Many small wall pieces of houses packed into fewer, bigger things: half as many things, but draw calls went
  up from 3,281 to 4,281 and a far view took 7.3 ms in place of 6.1 (cloud). One mesh of all 12,899 wall pieces would take 300 to 500 MB of the card's memory.
- **Never read a `MultiMesh.buffer` back while the town is running.** Godot stops and waits for the card. Keep your own copy of the numbers.
- **Git on Windows changes the line ends of text files** (LF becomes CR LF). A mark worked out from a file's raw bytes (`FileAccess.get_md5`) is then another one on Adam's PC than in the cloud. Take the "\r" out first, as `kept_ways.gd` does (`words_mark`).
- **More cores do not help work that builds many small arrays and dictionaries in GDScript.** Finding ways on 2, 3, 4 or 6 cores at once went 0.8, 0.6, 0.9 and 0.9 times as fast (cloud, 4 cores). Pure sums over packed arrays do gain from a second core
  (`SeaTraffic._meets_all`).
- **Ask less often before computing faster.** The ways of 271 families asked about 101,603 bits of way, of which 7,185 were different.
- `FreezeLog.now()` reads the kernel's own count on Linux. On some rented machines that goes in steps of 4 ms: set `FreezeLog._linux = false` for finer numbers.
