# Measured facts about Godot: Runs on GitHub, the cloud, tests and tools

A part of `claude/engine-facts.md`, moved here word for word on 3 January 2027 (ARCH2). That page is the index. A new fact: its section at the end of the file that fits, and a line in the index.

## Runs on GitHub's machines (measured 25 Dec 2026, chunk C3)
**Use them for every run of the game that takes more than two minutes or needs the PC renderer.** 4 cores and 16 GB each, free (the repo is public), up to 20 at once, no waiting in line. The trial's numbers:
`docs/reports/pictures-on-github.md` (15 pictures of a late town: 7.5 minutes there, 33 here with the queue; the pictures are the same).

- From the root of a checkout, saved in git or not: `python3 tools/ci/pictures.py --minutes 45 --log $S/a.log --scratch $S -- <the command, word for word as it would run here>`. `$S` is a folder of your own outside the
  repo. What the run writes under it, and new files in the checkout, come back to the same places. The command's own exit code comes back too; **98 means GitHub could not be used**, so run it here.
- Pictures: `... -- xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 1600x900 --audio-driver Dummy -- --play --plotdraw --askplots
  --qasave=late --qa=res://tests/qa/terraces.gd --out=$S/pics --view=...`. All rule tests: `LOGS=$S/logs J=4 python3 tools/ci/pictures.py ... -- bash tools/run/tests.sh`.
- Sent along: `godot/` and `tools/`, the scripts and text files under `--scratch` that the command names (and those they name), and the saves in your `XDG_DATA_HOME` that the command names. `--take PATH` for anything more.
- Start several at once in the background; old beside new is two runs at the same time. Let each write into a folder of its own.
- A run needs about a minute to set up, 2.5 when nothing was kept yet. What is kept (Godot, the import) is shared only between runs of the **same branch**, which is why all use `pictures/run2`.
- The repo's default branch is not `main`, so a workflow cannot be started by hand (`workflow_dispatch`); a push starts it. `pictures.py --tidy` deletes the branch when a piece of work is done.
- **Anyone can see the repo and its runs.** No photos of other people, nothing from `Rio-reference`, and look inside a save before it goes there.
- No timing from there is ever Adam's PC's. For old against new, time both in one run.
- **Old against new, times:** `--beside COMMIT` (or `--beside FOLDER` of another checkout) puts that version there as `beside/godot`, imported as well, so one run on one quiet machine can start both in turns. The
  same redraw timed six times differed by 2% there, and by up to 100% in a busy cloud session.
- A picture run of the whole game takes 9.4 GB there as here; the machine has 16, so one such run a machine.

## Sending mouse and key events from a test (measured 14 Dec 2026, v1.192)
- **A test can play the game by input events only**, in a real window (`xvfb-run`, not `--headless`). The
  pattern is `tests/play/play_test.gd` `_in_move`, `_in_click`, `_in_key` (in `main.gd` until v1.358; from a script in
  `tests/qa/` ask for them with `m.play("play_test")._in_click(at)`): a pointer move must go in through
  `get_viewport().push_input(event, true)`; button presses and keys through `Input.parse_input_event`. Wait two
  frames after each. This reaches panel buttons and the ground alike.
- **The Build button is a toggle**: a second click on it puts the tool away. A test must not click it when the
  Build tool is already held.
- **It is slow here**: the real window draws about one frame a second in the cloud shell, so `--b5test` (about
  600 frames after the scripted game) takes 15 minutes. Give such a run a 25 to 30 minute limit.
- **A thing is in the Build menu only if `play.json` `services` names it.** `ui.json` `build_groups` and
  `households.json` alone are not enough (this hid the piazzetta from v1.186 to v1.191).

## Clicks sent by a test need a real window (measured 14 Dec 2026, v1.198)
- A test that sends mouse events (`--b5test`, `--piertest`) does nothing under `--headless`: "the Build button
  did not answer". Run it under xvfb. For quick tries with no window, call the rules directly (`--pierrules`).
- Over the sea the camera's `ground_under` gives the point on the sea bed, not on the water. A tool used over
  water must take the point where the pointer's ray meets the water (y = 0), or deep water puts the click
  metres from where the player sees it (`_ground_under`, the pier tool).
- A placed thing with no `y` stops `services_changed` with an error, and everything after it in the list is
  not drawn. Give every new placed thing a `y`.

## Click tests must run at 1600 x 900 (found 18 Dec 2026)
- The game lays its screen out at 1600 x 900 and scales it to the window. Tests that send clicks (`_in_click`) use the
  controls' laid-out positions, so in a smaller window (1280 x 720) the clicks land elsewhere: `--berthtest` then said
  "the Build button did not answer" (the button sat at y 840 to 880 in a 720-high window). Run every click test with
  `xvfb-run -s "-screen 0 1600x900x24"` and `--resolution 1600x900`. At that size `--berthtest` passes.

## Godot's script profiler works without the editor (found 19 Dec 2026, v1.274)
- `godot -d --profiling --path godot -- --play --speedtest=9 < /dev/null` prints, for each long frame, every function with its
  calls, total time and own time. It makes scripts about twice as slow; trust the ranking, not the times.
- What it found: almost no single slow line, but the same sum repeated thousands of times. Remembering answers gave the
  same results 3 to 5 times sooner.
- A headless run that meets a parse error does not stop by itself. Watch its output and end it.

## Pictures in the cloud: a display can go on holding a lock (found 23 Dec 2026)
- `xvfb-run` can leave its Xvfb running when the game ends with an error on closing. Started as `flock <file> xvfb-run ...`, that Xvfb goes on
  holding the lock (once for 14 minutes). Start it as `flock -o <file> ...`: then only flock itself holds it.

## What a picture costs in the cloud, which has no graphics card (measured 24 Dec 2026)
- **A still picture is finished after one whole frame**: with `Engine.time_scale = 0`, fourteen frames were alike bit for bit. A whole frame of a small town at
  1600x900 takes 1.5 to 2 seconds there. Only two things need more frames: what is made a few a frame once the camera has moved (near roofs, grass), and the sky's
  light after a change of hour (about ten frames). `QA.snap()` in `godot/tests/qa/qa.gd` lets the first go by with the 3D view switched off (`disable_3d`), takes
  the second at a quarter of the size, and then two whole frames: about 5 to 15 seconds a picture instead of 30 or more.
- So a test that waits for frames before it looks should switch the 3D view off while it waits (`get_viewport().disable_3d = true`).
- The packed rock pictures (BPTC) make every frame there about a quarter slower. `tools/run/unpack_here.gd` writes the imported copies in `.godot/` again without
  the packing; nothing in the repo changes and the picture is the same to the last level.

## A step of a quarter in the cloud's frame times that is not the thing you are timing (measured 25 Dec 2026, X3)
- In the cloud (the PC renderer drawn by the processor, llvmpipe) a frame of the late save from 120 m takes about 1.4 s in some places and about 1.9 s in others, and one more
  shader in view can tip a place from the first to the second. The hill plants seemed 20 to 30% dearer in 3 of 8 places and no dearer in the other 5; one card of 30 cm with their
  shader beside the old plants cost the same 0.4 s, and half of the plants, or the shader without its picture tricks, cost no less. In two places the old plants were in the slow
  group already. The likely reason (not proven) is that the software renderer keeps only so many made-up shaders and makes them again every frame once there are more.
- Later the same day a second look found most of the step in the leaf-shaped **shadows** of a few bushes nearer than 80 m (without them 1,873 ms, with them 2,331, no plants 1,948). Bushes further than 45 m
  from the camera cast none since v1.403. At one of four places the step stays with no plant shadow at all: that one is the software renderer's.
- So before mending something that is dearer in one view only: time it in several views, and time one tiny thing with the same shader. `godot/tests/qa/hill_plants.gd --time=N`
  takes as many `--view=` as you like.

## Painting models with Blender on GitHub's machines (measured 26 Dec 2026, T4)
**Blender on GitHub's machines works, and is worth it** (T4, 26 Dec 2026; measured). The runner has no Blender, but `uv pip install bpy==5.3.1` (with
`--extra-index-url https://download.blender.org/pypi/`, Python 3.13 made by `uv venv`) is there **7 seconds** after the start of the step. The same painting of a sheet of 1024 dots
(mast, rudder, tiller and oars of the sailing gozzo; Cycles on the processor) took **64 s there** with 4 threads and **241 s in our own cloud machine** with 3 threads while other runs were going; from asking to having
the pictures back: 2 minutes. The result is the same picture. How: `tools/ci/pictures.py` with a script that installs Blender when there is none and then runs the painting script, such as `tools/kit/props/gozzo_new/sail_bake.py`. The scripts must find everything from the repo (no paths of one machine), and nothing private may go along: the repo and its runs are public.

## Pictures from the cloud lack what a real card draws at 2 samples (found 25 and 26 Dec 2026, V2 and V5)
The project smooths edges with 2 samples; the cloud's drawing program knows 1 or 4. At 2 it leaves out the corner shade (SSAO) and reads the picture of depths as empty,
so everything that is laid over the finished picture by its depth (cloud shadows) falls in the wrong place or not at all. **For such pictures start with `--samples=4`**; they take longer, so ask for a few views only.
A real card has 2 samples and does both. What rests on the depth picture has to be looked at once on Adam's PC.
**Since Godot 4.8 (v1.533) the depths are read rightly here at 2 samples too**, so the cloud shadows lie where they should (measured 28 Dec 2026: the place each dot was taken for, painted in
colours, was flat sea with 4.7.2 and the true island with 4.8). **Pictures of a 4.7.2 version beside a 4.8 one: take both at 4 samples**, or 10 to 30 % of the dots differ for this reason alone.

## A run in the cloud can hang as the game closes (seen 24 to 26 Dec 2026)
With the software card (llvmpipe) a game that has made all its pictures sometimes does not end, or ends with an abort (rc 134; v1.339 always). The pictures are good. Give every run a time limit and judge it by its pictures and
its own last line, not by the way it ended. Stop the `godot` process itself: its wrapper alone leaves it running.

## Two traps when testing (28 Dec 2026, HI1 and TREE1)
- The sea's paint IS its `material_override` (`scripts/sea.gd`): a test that paints things grey must put back the material that was there, not `null`. Tests 010, 012 and 015 on Adam's PC did not, and timed a blank sea from halfway on.
- `lod_bias` 128 does not protect leaf cards from Godot's simplifying; only `generate_lods=false` in the model's `.import` file does.
