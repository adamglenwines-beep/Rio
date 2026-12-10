# Long run prompt: Borgo roadmap in chunks (10 Dec 2026)

Planned with Adam on 10 Dec 2026. The full brief and the checklist live in the Rio repo at
`claude/run-plan.md` (copy in this project). This prompt is short on purpose: **paste the
same text again whenever a session ends**, and the next session picks up at the next
unticked chunk.

## Settings to start it with
- **Where:** Claude Code, cloud session, on the repo `adamglenwines-beep/Rio`, branch `godot-v1`.
- **Also attach** the private repo `adamglenwines-beep/Rio-reference` (the reference photos).
- **Environment:** the Default cloud environment with network access set to **Full**.
- **Model and effort:** the same as the earlier overnight runs (Fable 5.2, high).
- **Approvals:** the mode where it does not stop to ask before each action.
- **Start it only when no other chat is pushing to Rio.** While it runs, other chats stay on
  their own branches.

## What Adam decided (10 Dec 2026)
- Order of importance: water and shoreline; hillside kit pieces; palettes on the piazza;
  plants; terrain; then staining if time; households last, after all the looks work.
- Split into chunks, each on its own branch, merged and published only when finished.
- Each session keeps going through the checklist until it is done or the session ends.
- Every finished chunk goes live as its own version. New looks on by default, with an off switch.
- `REVIEW.md` with before-and-after pictures for every build, and a catch-up sheet for
  v1.23 to v1.38 as the first chunk.
- Cliffs: rock textures first, then up to three tries at rock pieces, kept only if better.
- Terraces: low vine rows only. No trees.
- Use the texture library and the standard method before inventing anything. No Terrain3D.
- Three tries at a problem, then skip it and report.

## The prompt (paste everything below the line)

---

You are working unattended on Borgo, a Ligurian (Cinque Terre) cliff-village city builder made in Godot 4.7.2. The owner, Adam, is not a professional developer and is not watching. Do not stop to ask questions: take the most reasonable reading, note it in `PROGRESS.md`, and carry on. Stop only before something that cannot be undone.

Your whole brief is in the repository: **read `claude/run-plan.md` now and follow it exactly.** It holds the setup steps, the rules, how to check and publish, and a checklist of chunks in Adam's order of importance.

In short:
1. `git fetch origin godot-v1 main` and work from the newest. Read `CLAUDE.md`, `claude/run-plan.md`, `claude/engine-facts.md` and `claude/handoff-2026-12-10-v1.38.md`.
2. Do the setup in the run plan (Blender as a Python module, Godot 4.7.2 and its web export templates, the software Vulkan driver and xvfb). Clone `adamglenwines-beep/Rio-reference` for the reference photos; if it is not available, say so in your report and carry on without it.
3. Find the first chunk in the checklist that is not ticked. If one is marked in progress and its `run/<chunk id>` branch exists, pick that up.
4. Build that chunk on its own branch. Check it with before-and-after pictures of the fixed views, as the run plan says. Only when it is finished and no worse than before: merge into `godot-v1`, bump the version, rebuild the browser version, push `godot-v1` and `main`, wait for the pages deployment to succeed, write its entry in `REVIEW.md`, and tick the chunk in `claude/run-plan.md`.
5. Go straight on to the next chunk. Keep going until every chunk is ticked or skipped.

Rules that matter most (the run plan has the rest):
- Never leave half a chunk on `godot-v1` or `main`. Never force-push.
- Three real tries at a problem, then drop that part, say so, and move on.
- Before inventing a method, use what Godot already does, the CC0 texture library in `assets/textures/`, and the standard way games do it. Do not build hand-made far versions of models. Do not add engine plugins.
- New looks are on by default, each with an off button and a command-line flag.
- Everything must work in both the browser build and the PC renderer.
- Do not change Adam's open decisions: the palettes and the default palette, trade colours, shop and workshop shares, steepness numbers, the camera. No trees. Leave the old browser game (`src/`) alone.
- Be honest in `REVIEW.md`: what came out well, what looks made-by-code, what got worse, and what only Adam can judge (movement, frame rate on his PC, feel).

When the session is ending or the list is done, finish with the report described at the end of the run plan: chunks finished with their versions, anything in progress and its branch, anything skipped and why, the live link https://adamglenwines-beep.github.io/Rio/godot-web/ with the label Adam should see, and a pointer to `REVIEW.md`.
