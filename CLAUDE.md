# Notes for Claude sessions

**Read `DESIGN.md` first**: it is the shared vision for this game. Keep it up to date
when a design decision changes.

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
- Commit and push after each step, so any step can be rolled back. Each published version
  is its own commit or pair of commits.
- Fetch `godot-v1` and `main` before starting and build on whatever is newest. Never
  force-push and never overwrite someone else's commits; other sessions may be pushing.
- **Publishing a Godot build — don't wait for approval:**
  1. Bump the `VERSION` constant in `godot/scripts/main.gd` (e.g. `v1.38 · Plants and
     textured props on display`). It shows in the label at the top of the game.
     `src/version.js` is the old browser game's label; do not use it.
  2. Rebuild the browser version: `godot --headless --path godot --export-release Web`
     (writes `godot-web/`).
  3. Commit on `godot-v1` and push, then push `godot-v1:main` (fast-forward only; if it is
     not a fast-forward, merge, never force).
  4. Wait for the "Publish website" run (`.github/workflows/pages.yml`) for that commit
     to finish successfully (`gh run list`). It publishes only `godot-web/` and the old
     browser game, not the whole repo (the repo is over Pages' 1 GB site limit; since 11
     Dec 2026). The live site cannot be opened from a cloud shell.
  - **Size limit:** `godot-web/index.pck` must stay under GitHub's 100 MiB per-file limit
     (104,857,600 bytes). Check `ls -l godot-web/index.pck` before committing. At v1.64 it
     is 49.2 MiB (51.6 MB): textures are stored lossy since v1.64. Every new texture needs
     `compress/mode=1` and `compress/lossy_quality=0.85` in its `.import` file.
  5. Give the user the live link https://adamglenwines-beep.github.io/Rio/godot-web/ and
     the version label they should see (a hard refresh may be needed).
- Add a section per version to `godot/README.md`, and the run's notes to `PROGRESS.md`.
- If the user dislikes a round, they can ask to roll `main` back to an earlier version.
- **Never delete sections from `PROGRESS.md`.** When a run finishes, move its notes to an
  "Earlier runs" section (or to `docs/progress-archive/`); don't overwrite them.
- For visual changes, take before/after screenshots (postcard, aerial, and close-ups
  relevant to the change) and keep comparison images in `docs/progress/`.
- At the end of a round, report what got worse and what you'd tune next.
- The user is not a professional developer: explain clearly, and ask before acting when
  a request is phrased as a question.

## Lessons from other developers (Adam, 18 Dec 2026; details in `claude/lessons-from-other-devs.md`)

- Measure before fixing slowness: time it first, fix, then run the same timing again.
- Compare speed by running old and new versions taking turns on the same save; ignore gaps under the run-to-run noise.
- If the game is too slow, cut visual detail before slowing the simulation.
- Match the checks to the change: small changes get a quick check and one build; full test runs for big changes.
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
  - Keep `DESIGN.md` current: it is the blueprint for any rebuild.

## Measured facts about Godot (read `claude/engine-facts.md` before building)
- `claude/engine-facts.md` lists things already found by testing. Read it before building
  around a suspected engine limit, and add to it when you measure something new.
- **Do not build hand-made "far" or low-detail copies of models.** Godot makes reduced
  versions itself when it imports a `.glb` and swaps them in by distance, in the browser
  build too (measured 10 Dec 2026). Details and numbers are in that file.
