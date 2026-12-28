# Lessons from other developers (Adam, 18 Dec 2026)

> **22 Dec 2026: PC only, no live link (Adam).** Ignore everything below about the browser version, the web export,
> `godot-web/`, its size limit, the Pages deploy and the live link. The rule is in `CLAUDE.md`, "Workflow".

From a hydrographer's post on building the shore game Tide Table in Unity with Claude Code, and a guide on driving
Unity from Claude. Only what fits Borgo is kept. The standing rules are also in CLAUDE.md ("Lessons from other developers").

## Already how we work (keep doing)
- A plan file in the repo before any code, and a short write-up when each job is done.
- Git, with a rollback point before every run.
- Small chunks, and the plan file checked after each chunk.
- A handoff note at the end of each run, so a new session can pick up the work.

## Rules added
1. Measure before fixing slowness. Claude's first guesses about what is slow were usually wrong in his game. Every speed
   fix starts with a timing that shows where the time goes, and ends with the same timing run again.
2. Compare speed fairly. Run the old and new versions taking turns (old, new, old, new) on the same save. Do not trust a
   gap smaller than the normal noise between runs (about 10% in our cloud runs).
3. Drop looks before slowing the game. If the game is too slow, cut visual detail first; the simulation (families,
   carrying, food) keeps its speed.
4. Match the checks to the change. A small change gets a quick check and one build for Adam to try. The full test runs
   are for big changes to rules, saves, water or looks.
5. Keep CLAUDE.md short. His grew to about 32,000 words and he says it is far too big. CLAUDE.md holds standing rules
   only; details go in plan files.
6. Limit open decisions (optional, Adam to choose): his limit was three open decisions at a time, and no new features
   until the next playtest.
7. Adam's part is direction and judgement: he plays the builds and judges whether things look and behave right.
   Claude builds and checks.

## Parked for later
- Claude checks its own work by running the game, reading errors and taking screenshots of the running game. This needs
  Claude Code running somewhere with a real game window and graphics card, like Adam's PC; cloud runs have none. Check
  how runs are set up before planning it.

## Engine notes (checked 18 Dec 2026)
- Manor Lords: Unreal Engine 4, moving to 5. Corsair Cove: Unreal Engine 5.6.1, a team of over 150.
- Unity suited Claude for the shore game because its code and scenes are text. Unreal keeps much of a game in binary
  files Claude cannot edit, so more work would fall on Adam.
- No engine change is decided. Borgo stays in Godot.

## Blockscape (looked at 28 Dec 2026; Adam: "I don't want to forget about these")
github.com/invot/Blockscape, a city builder in Godot. Read in part, not run. **Ideas only, never its code or pictures:** no licence was found for the code, and some road pictures are marked "licence unknown".
**No job yet: build none of this unless the plan file says so.** Where to look in its code is in brackets.
1. Every piece of ground is accounted for: lot, gap, path or shared ground; a check fails when land is missing or pieces overlap (`systems/community/generation/LotTiler.gd`, `check_coverage`). For Borgo: finding odd gaps between houses.
2. Planning in the background: one job at a time, only the newest plan counts, an older one is stopped between two steps (`systems/community/pipeline/PreviewPipeline.gd`). For Borgo: lanes and piazzas, if drawing them still freezes.
3. Blocks that did not change keep their old result (`PlanEvaluator.gd`). For Borgo: plots after a lane is moved.
4. The preview and the real thing come from the same planner, plain numbers in and out, so it can be tested without the game.
5. Files split by subject; the largest has about 3,800 lines (see S2 in the plan).
6. One info card for everything: what is clicked hands over its own rows (`ui/inspector/`).
7. A numbered list of decisions, each with its reason and what follows from it (`docs/04-DECISIONS-AND-RISKS.md`).
