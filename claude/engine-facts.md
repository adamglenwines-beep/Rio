# Borgo: things already measured about Godot (read before building)

> **22 Dec 2026: PC only, no live link (Adam).** Ignore everything below about the browser version, the web export,
> `godot-web/`, its size limit, the Pages deploy and the live link. The rule is in `CLAUDE.md`, "Workflow".

Facts found by testing, so no chat or Code run has to find them again or build around a problem that is not there. Add to this file when something new is measured; say how it was measured.

**This page is the index (since 3 January 2027). Read it, then only the sections your job needs: search the file named for the heading.**

## Runs on GitHub, the cloud, tests and tools: `claude/engine-facts/cloud-and-tests.md`

- Runs on GitHub's machines (measured 25 Dec 2026, chunk C3)
- Sending mouse and key events from a test (measured 14 Dec 2026, v1.192)
- Clicks sent by a test need a real window (measured 14 Dec 2026, v1.198)
- Click tests must run at 1600 x 900 (found 18 Dec 2026)
- Godot's script profiler works without the editor (found 19 Dec 2026, v1.274)
- Pictures in the cloud: a display can go on holding a lock (found 23 Dec 2026)
- What a picture costs in the cloud, which has no graphics card (measured 24 Dec 2026)
- A step of a quarter in the cloud's frame times that is not the thing you are timing (measured 25 Dec 2026, X3)
- Painting models with Blender on GitHub's machines (measured 26 Dec 2026, T4)
- Pictures from the cloud lack what a real card draws at 2 samples (found 25 and 26 Dec 2026, V2 and V5)
- A run in the cloud can hang as the game closes (seen 24 to 26 Dec 2026)
- Two traps when testing (28 Dec 2026, HI1 and TREE1)

## GDScript, ways, crashes and closing: `claude/engine-facts/scripts-and-crashes.md`

- GDScript numbers (10 Dec 2026, v1.52)
- Shortest-way searches in GDScript (measured 14 Dec 2026, v1.194)
- A handler keeps a copy of a local variable as it was when the handler was made (measured 14 Dec 2026, v1.196)
- A static var named `changed` cannot be read from another script (found 19 Dec 2026, v1.273)
- A nameless function kept to the end crashes Godot as it closes (found 23 Dec 2026, A4)
- Two processors that write into one Dictionary at the same moment close the game (found 26 Dec 2026)
- When a graphics driver stops answering: how to read Godot's last lines (26 Dec 2026)
- From Godot 4.7.2 to 4.8 (K6, measured 28 Dec 2026; the whole story: `docs/reports/godot-4.8.md`)
- Closing the game while a job waits in line (29 Dec 2026, v1.553)
- With F5, a game cannot ask Godot to open it again (31 Dec 2026)

## Where the time goes, and what things cost: `claude/engine-facts/speed.md`

- Frame time: where it goes (measured 12 Dec 2026, K6, v1.99 → v1.100)
- Where the time goes in the game (measured 14 Dec 2026, v1.197, plan S1; full report `claude/speed-review.md`)
- What costs on a GTX 1050 Ti at 1920 x 1080 (measured 19 Dec 2026, `docs/progress/smooth/report.md`)
- Pictures packed for the card (BPTC) are slow in the cloud only (found 24 Dec 2026, the solid cliffs)
- One more material can make every frame 30 percent slower, in the cloud only (found 25 Dec 2026, the new big boats)
- How many things may have shader numbers of their own (measured 26 Dec 2026, V11)
- Drawing programs are made ready ahead only if the project's smoothing is the one really used (V2, 25 Dec 2026; read in its source and counted)
- What a picture costs the processor (FPS2, 29 Dec 2026; the whole story: `docs/reports/processor.md`)

## Models, pictures, materials, shaders and movement: `claude/engine-facts/models-and-materials.md`

- Far versions of models: Godot makes them itself (measured 10 Dec 2026, Godot 4.7.2)
- The island ground (measured 11 Dec 2026, v1.65)
- Other measured facts
- World-laid (triplanar) materials need flat faces (measured 10 Dec 2026, v1.42)
- Two grey or colour textures can share one file (v1.47, 10 Dec 2026)
- Sheared MultiMesh pieces; colour multipliers above 1 (v1.48, 10 Dec 2026)
- Repeated pieces: counting them and making them cheap (measured 10 Dec 2026, v1.49)
- Per-object shader numbers and spare texture coordinates (measured 10 Dec 2026, v1.51)
- glTF import and vertex colour (12 Dec 2026, v1.79)
- Several islands in one sea (measured 12 Dec 2026, J1 and J2)
- Trees with leaf cards (measured 16 Dec 2026, v1.230)
- Leaf cards and Godot's own reduced versions, again (17 Dec 2026, T2)
- The browser renderer reads a plain number in a shader differently from a colour (found 20 Dec 2026, v1.294)
- Extra numbers for each corner of a model, without changing the model (found 23 Dec 2026, E2)
- Reduced copies of a mesh made by hand (found 23 Dec 2026, the solid cliffs)
- A picture that is moved along at every repeat shows a dotted line there (found 23 Dec 2026)
- A rock's own fine shape in a picture instead of in triangles (found 24 Dec 2026, the solid cliffs)
- Mipmaps and packed pictures (V1, 24 Dec 2026)
- Boats at sea and a moving figure without a skeleton (24 Dec 2026, H1)
- A long movement played by the graphics card (24 Dec 2026, H2)
- What Godot 4.7 paints, and what it hides (V2, 25 Dec 2026; read in its source and counted with `tools/run/dots/`)
- A person's movement kept as bones instead of finished points (Y9, a test, 26 Dec 2026)
- Leaves: stored once, and without Godot's simpler copies (28 Dec 2026, v1.524)
