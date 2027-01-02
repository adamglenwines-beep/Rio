# Measured facts about Godot: GDScript, ways, crashes and closing

A part of `claude/engine-facts.md`, moved here word for word on 3 January 2027 (ARCH2). That page is the index. A new fact: its section at the end of the file that fits, and a line in the index.

## GDScript numbers (10 Dec 2026, v1.52)
- `PackedFloat32Array` stores 32-bit numbers, ordinary `float` variables are 64-bit. Comparing a
  number with the copy of itself just stored in a `PackedFloat32Array` can fail (the copy is
  rounded). It broke a shortest-path search; use `PackedFloat64Array` where values are compared.

## Shortest-way searches in GDScript (measured 14 Dec 2026, v1.194)
- **Keep distances in `PackedFloat64Array`, not `PackedFloat32Array`.** With 32-bit numbers a sum is rounded when
  stored, the same way is then found "shorter" again and again, and the search never ends (4 million queue
  entries and growing on a 385 by 385 grid). With 64-bit numbers the same search takes 50 ms.
- A whole island's cart-road map (5 m smoothing, slope and class of 148,000 cells) takes about 130 ms in GDScript.

## A handler keeps a copy of a local variable as it was when the handler was made (measured 14 Dec 2026, v1.196)
- In GDScript a `func():` written inside a function copies each local variable it uses at the moment it is
  made. So `var b: Button` followed by `b = _button(..., func(): b.text = "on")` leaves the handler holding
  an empty `b`: the click stops with an error at that line. Tested in Godot 4.7.2 with a five-line script.
- Twelve Test tools switches had this fault and did nothing visible when clicked. Rule: a button that its own
  handler must reach is a member of the script (`var x_btn: Button` at the top), not a local.

## A static var named `changed` cannot be read from another script (found 19 Dec 2026, v1.273)
- `SomeClass.changed`, where `changed` is a static var of that script, reads as the signal `changed` that every script
  file (a Resource) has. A signal is always true, so `if SomeClass.changed:` always runs. Inside the class it reads the var.
  It had the sea rocks built again every frame. Do not name a static var after a signal or property of Resource.

## A nameless function kept to the end crashes Godot as it closes (found 23 Dec 2026, A4)
- **Every game since v1.216 crashed after its last frame**: exit code 134, "Aborted", sometimes "corrupted size vs. prev_size in fastbins".
  In the cloud with and without a window, in both renderers; by the same code most likely on Adam's PC too (not tried there), after the
  window has gone. Everything was saved and written by then, so nothing was lost, but a real crash looked the same.
- The cause: a nameless function (`func(...): ...`) that is still held when the scripts are taken down. Tried in Godot 4.7.2 with
  scripts of five lines, three runs each:
  - kept in a **static variable of another script** than the one it is written in, straight, in a list, or handed to a function that keeps
    it (`SeaLanes.setup(func(x, z): ...)`): crashes every time;
  - connected to a signal of **RenderingServer** (`frame_post_draw.connect(func(): ...)`, as freeze_log.gd did): crashes every time, as
    that part of the engine goes after the scripts. So does a script's object kept with `Engine.set_meta(...)`;
  - safe: a **named** function in all those places (`SeaLanes.setup(PlotField.height, r)`), an object in a static variable, a nameless
    function kept by the script it is written in, and those on the signals of buttons and other nodes, which go first.
- In the whole game a kept one does not always show (the order in which the scripts go decides). So the rule: **what a static variable or
  the drawing engine keeps gets a name.** `tests/closing_test.gd` opens the whole game with a small town, names what is still kept, and
  looks at the exit code.
- **Every run now ends with 0.** 134 (stopped itself) or 139 (memory that was gone) is a fault again.
- How it was found, for the next one: `gdb -batch -ex run -ex bt --args <the Godot file> --headless --path godot --quit-after 30 -- --play`.
  Godot's own functions have no names there, but the memory near the pointers held the script's path and the signal's name in plain letters.
  `valgrind` works too: half a minute for a tiny project.

## Two processors that write into one Dictionary at the same moment close the game (found 26 Dec 2026)
- `PlotField.height()` remembers every spot it is asked for in one Dictionary. `FootWays.steepest()` asked it from `Households._ask_ahead`, which works on all
  processors at once. From v1.394 to v1.430 the game could therefore close by itself, without a message, when lanes, piers or buildings changed. It was rare: once in about 60 long runs.
- Shown by a small script: 64 jobs that ask for remembered heights crash 8 times of 8, `height_afresh()` 0 of 8.
- Rule: a function that runs in a `WorkerThreadPool` group task reads only, or takes a `Mutex` for what it writes. Look at what it *calls*, too. `tests/foot_ways_test.gd` watches this one.
- Reading a data file the first time it is needed is writing as well: read it before the threads begin.
- Seen again on 31 Dec 2026 (v1.603): a list that is made when first asked for (`Households._kept.grid`) was first asked for by all processors at once, in a new town. v1.602 crashed in 11 of 11 runs of up to 60 tries each, v1.603 in none
  of 340 tries. Memory that was spoiled this way can also bring the game down a little later, in something harmless. `tests/side_by_side_test.gd` watches this one.

## When a graphics driver stops answering: how to read Godot's last lines (26 Dec 2026)
- Once, on Adam's PC, the screen went black while v1.433 showed an empty island, and Windows wrote that the NVIDIA driver had stopped responding (event 4101, the only one in its list). Short black flashes had been seen there
  before that day, also while the editor prepared pictures. So driver, cable, card or power supply come first; the cause is **not known**.
- `godot.log` then ends with "Last known breadcrumb" lines, **newest first**. Only the panels (UI), the sky's reflection and the last hand-over to the screen (BLIT) leave such a mark in Godot 4.7.2: **the island, the sea and
  the shadows leave none, so the list can neither blame nor clear them.** `--accurate-breadcrumbs` makes the order exact, for a run that is meant to catch it.
- Looked through for it: every loop in our shaders has a fixed end, and every count the game hands to them is held to the length of its list. Keep it so: no `while`, no count from the game without a limit.
- The game's own diary (`user://freeze_logs`) tells whether it slowed down first. Here it did not: 28 ms a picture, steady memory, then nothing.

## From Godot 4.7.2 to 4.8 (K6, measured 28 Dec 2026; the whole story: `docs/reports/godot-4.8.md`)
- No script had to change. The scripted game gives the same word on both, so the rules come out the same to the last number.
- **`.import` files:** the first import by 4.8 adds 1 to 3 lines to those of pictures and models (`compress/high_quality_mode`, `mipmaps/preserve_alpha_test_coverage`, `mipmaps/alpha_test_threshold`,
  `mesh_library/create_categories_from_hierarchy`), all "as before". A new picture or model imported by 4.7.2 lacks them: import once with 4.8 and commit what it adds. No `.uid` file changes.
- `project.godot` is not touched by `--import`. Opening the editor's window writes it anew, in its own order and without our comments; 4.7.2 does that as well. Throw such a change away.
- **The way back works:** 4.7.2 opens a folder that 4.8 has imported, imports nothing again, plays, and loads a town saved by 4.8 (tried without a window).
- Each engine draws the same view twice alike to the last dot (`--fixed-fps 60`, paused). Between the two, at 4 samples, 1 to 4 % of the dots differ by more than 8 of 255 and some 0.01 to 0.02 % by more than 24: the grain
  of ground, rock, quay and roofs.
- The rules take about 7 % less computing (3.34 to 3.09 ms a picture on the late save, five turns in the cloud). A picture drawn without a card takes as long as before.
- **Which engine runs what:** `tools/run/godot_pick.sh` stands in for the command `godot` and looks at `config/features` in `project.godot`: "4.7" gets 4.7.2, all else 4.8. So old beside new needs nothing special.

## Closing the game while a job waits in line (29 Dec 2026, v1.553)
- Closing the game while a low-priority `WorkerThreadPool` job (the default of `add_task`, and of `load_threaded_request`) still waits in line makes Godot 4.8 wait for ever. `exit_languages_threads` wakes
  each worker once; a worker counts as idle only if both lines are empty at that moment, and only about a third of the workers may take low-priority jobs, so the others go back to sleep uncounted.
- Before closing, add one last empty job and wait for it (`main.gd`). `tools/run/quit_check.sh late town270` closes the game in every way at six moments: v1.552 hung 9 times in 60, since then 0.
- **A camera with its middle set to one side (`set_frustum`): the sun's shadows seem to be laid out as if it looked straight ahead** (29 Dec 2026, WINDOW1, Forward+). A picture taken in strips had a dark triangle in the outer ones. Mended by making each strip's view as wide as the whole picture's diagonal.
- **Two games in the PC renderer without a graphics card do not fit in 16 GB** (29 Dec 2026): about 7 GB each with a late town. One after the other.

## With F5, a game cannot ask Godot to open it again (31 Dec 2026)
- `OS.set_restart_on_exit` does nothing when the game was started from Godot's own window (its documentation says so). Why: Godot opens the new game at the very end of closing, and its window stops the old one as soon as that no longer
  talks to it. Read in Godot's source (`main.cpp`, `editor_run.cpp`), and seen with a stand-in for that window.
- A process that the game starts itself while it still runs (`OS.create_process` in `_exit_tree`) lives on. `EngineDebugger.is_active()` says whether the game was started that way.
