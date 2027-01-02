# Notes for Claude sessions

**Read `DESIGN.md` first**: it is the shared vision for this game, and short since 3 Jan 2027. Its details stand in parts in `docs/design/`: read only
the part your job touches. Keep them up to date when a design decision changes.
**`docs/guide/README.md`** is Adam's own guide (playing, changing numbers, going back, starting a new helper): when a file, number or button it names
changes, change it there in the same commit.

## Which game the work is on (since 8 Dec 2026)
- **All current work is the Godot version in `godot/`**, on branch `godot-v1`. Read
  `godot/README.md` and the newest handoff in `claude/` (see `claude/README.md`).
- The browser game (Three.js, `src/`, `index.html`) is kept for reference only. **Leave it
  untouched** unless Adam asks for it by name. The "Code" section below was written for it;
  its rules about data and about keeping game rules apart from drawing apply to Godot too.

- **The game's map is the island (Capraia) since v1.65** (11 Dec 2026). The current brief is
  `claude/island-run-plan.md`. The island's ground is a fixed file made by
  `tools/island/make_island.py`; the valley is kept as a test ground.

## Workflow

- **When working from a plan file, check it for changes after every chunk** (Adam, 16 Dec 2026). He adds and changes
  chunks while a run is going. After each chunk, fetch the branch the plan is on (`godot-v1` for the Godot game) and read the
  whole plan file again before choosing the next chunk. Take new or changed chunks in the order it now gives. Merge those
  changes in; never overwrite them with an older copy. Check once more before ending the run.
- **Old saved games do not matter and can be broken** (Adam, 16 Dec 2026: "completely insignificant as we're in Pre-Alpha
  stage"). Do not spend work keeping old saves loading, do not hold a change back because of them, and do not list them as a
  risk. This overrides any "old saves must load" line in an older plan file. Saving and loading within the same version
  must still work.
- **Never wait longer than 4½ minutes in one go** (26 Dec 2026; helpers too). Cut a longer wait into pieces with a short look between
  them. After 5 minutes a helper's whole conversation is read again at full price: over half of what two large jobs cost
  (`docs/reports/audit-2026-12-25/`).
- Commit and push after each step, so any step can be rolled back. Each published version
  is its own commit or pair of commits.
- Fetch `godot-v1` and `main` before starting and build on whatever is newest. Never
  force-push and never overwrite someone else's commits; other sessions may be pushing.
- **PC only since 22 Dec 2026 (Adam: "Browser version not needed", "PC only, no live link").** This overrides every older
  plan, handoff or note that says otherwise:
  - Do not build, test, publish or design for the browser version. No web export, no `godot-web/` commit, no web templates.
  - Do not give Adam the old live link. It stays at v1.306 and is no longer updated.
  - Effects may use everything the PC renderer (Forward+) has; no browser fallback is needed.
  - The old size limit on `index.pck` is gone. GitHub still refuses any single file over 100 MiB, and Adam's graphics card
    (GTX 1050 Ti) is now the limit: time looks on it before calling them cheap.
  - The `gl_compatibility` renderer may still be used in the cloud for a quick picture, but only the PC renderer counts.
- **Publishing a Godot build: don't wait for approval:**
  1. Bump the `VERSION` constant in `godot/scripts/main.gd` (e.g. `v1.38 · Plants and
     textured props on display`). It shows in the label at the top of the game.
     `src/version.js` is the old browser game's label; do not use it.
  2. Commit on `godot-v1` and push, then push `godot-v1:main` (fast-forward only; if it is
     not a fast-forward, merge, never force).
  3. Tell Adam the version label he should see. On his PC he pulls `godot-v1` in GitHub Desktop, then opens
     `godot/project.godot` in Godot and presses F5.
- Add a section per version to `godot/README.md`, and the run's notes to `PROGRESS.md`.
- If the user dislikes a round, they can ask to roll `main` back to an earlier version.
- **Old notes are in archives, each with an index in its `README.md` (Adam, 30 Dec 2026): read the index, then only the part you need.** Finished jobs: `claude/archive/`. Versions up to v1.609: `docs/version-notes/`. Earlier runs: `docs/progress-archive/`. A finished job goes to the archive word for word, with a line in the index.
- **The job list is split (Adam, 31 Dec 2026). Read `claude/jobs/README.md`, the short index, then only the file of the job in hand: `claude/jobs/<JOB>.md`.** At the start of a chat that builds, read `claude/jobs/rules.md` once. Never read `claude/plots-checks-and-cliffs-plan.md` again, whatever older notes say: it is the old list, kept as it was, and nothing is ticked or added there. A new job: its own file and a line in the index. A finished job: its words go to `claude/archive/`, with a line in the index there, and its line leaves the job index.
- **Never delete sections from `PROGRESS.md`.** When a run finishes, move its notes to an
  "Earlier runs" section (or to `docs/progress-archive/`); don't overwrite them.
- For visual changes, take before/after screenshots (postcard, aerial, and close-ups
  relevant to the change) and keep comparison images in `docs/progress/`.
- **Pictures older than 17 Dec 2026 were cleared out on 23 Dec 2026 (Adam agreed), and so was `godot-web/`.** Links to them in
  older notes no longer open. They are all still in the history: `git show 6dd4de9:<path>`. Do not put `godot-web/` back.
  `godot/screenshots/` has a `.gdignore`, so Godot skips that folder: keep it, and commit no `.import` files there.
- At the end of a round, report what got worse and what you'd tune next.
- The user is not a professional developer: explain clearly, and ask before acting when
  a request is phrased as a question.

## Claude's own ideas (Adam, 29 Dec 2026)

- **Whenever something comes up that you would like to work on yourself, tell Adam, without being asked.** His words: "whenever an
  item comes up that you want to work on, please let me know ... This is effectively carte blanche to bring it up yourself whenever
  you want to. So that direct communication request or option exists now and into the future and whenever you want."
  Say what it is and why you want it. It is an invitation, not a duty: never make one up to have something to say.
- Telling is free; **building one still waits for his yes**, as with everything else.
- **A passion project he has said yes to is Claude's to shape**: what goes in and what stays out. He keeps his own hopes for it to
  himself on purpose, so that it does not become a job to somebody else's standard. The rules for truth, speed and checks still hold.
- So far: the town's book (BOOK1, BOOK2), one person's day (DAY1), the sound of the place (SOUND1).

## Lessons from other developers (Adam, 18 Dec 2026; details in `claude/lessons-from-other-devs.md`)

- Measure before fixing slowness: time it first, fix, then run the same timing again.
- Compare speed by running old and new versions taking turns on the same save; ignore gaps under the run-to-run noise.
- If the game is too slow, cut visual detail before slowing the simulation.
- Match the checks to the change: small changes get a quick check and one build; full test runs for big changes.
- `tools/run/fresh_start.sh` plays a whole game the way Adam plays, drawing its plots with real clicks (`--old`: the old way, now and then);
  `tools/run/stories.sh` plays all the short stories of the Plots tool. Run both for a change to plots, houses or lanes.
- Before each release, run `tools/run/redraw_check.sh <slot>` on a late save (2 minutes): is every picture up to date, houses included?
- Before each release, play a real late save in real frames (`--playtimes=<slot>`), with houses upgrading by themselves: no building
  works that were not there before the load, and a new house goes up in stages. Old against new cannot show a fault both have.
- Keep this file to standing rules; put details in plan files.

## Code
- Plain ES modules, Three.js from a CDN via the import map in `index.html`. There is no
  build step. All paths must be relative (the site lives under `/Rio/`).
- Every tunable number goes in `src/config.js`.
- **PC first:** develop and test for a desktop browser with mouse and keyboard. Don't
  spend effort on phone/touch layouts or tablet performance for now, and don't test on
  phone-sized viewports or with CPU throttling as a "tablet estimate". Don't deliberately
  break touch either.
- Keep **input handling separate from game logic** (input lives in `ui.js`/`camera.js`
  and calls game APIs; game modules never read pointer or keyboard events), so a tablet
  port later only needs new input code.
- Stay efficient anyway: instanced or merged meshes, no per-object draw calls, and watch
  growth-step and rebuild times on desktop.
- **Keep a future engine port cheap.** The game may later be ported to a game engine
  (decided 8 Dec 2026: Godot; test scene in `godot/`). So:
  - **Content is data, not code.** Buildings, resources, household levels and needs,
    wealth bands and production chains live in plain JSON files (e.g. under `data/`),
    read by the game. Don't hard-code them in JS modules.
  - **Game rules are separate from drawing.** Simulation (households, needs met, wealth,
    production, stock) lives in its own modules with no Three.js imports and no DOM
    access. Rendering reads the simulation state and draws it (e.g. the sim says
    "needs 40% met"; the renderer decides that means peeling plaster).
  - Keep `DESIGN.md` and its parts in `docs/design/` current: it is the blueprint for any rebuild.

## Measured facts about Godot (read `claude/engine-facts.md` before building)
- `claude/engine-facts.md` is the index of things already found by testing; the facts stand in four files in `claude/engine-facts/`. Read the index, then only the sections you need, before building
  around a suspected engine limit, and add to it when you measure something new.
- **Do not build hand-made "far" or low-detail copies of models.** Godot makes reduced
  versions itself when it imports a `.glb` and swaps them in by distance, in the browser
  build too (measured 10 Dec 2026). Details and numbers: `claude/engine-facts/models-and-materials.md`.
