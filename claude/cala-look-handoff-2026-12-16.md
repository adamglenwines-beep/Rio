# Handoff: piazza model and graphics, Cala del Ceppo (16 Dec 2026, late)

For the next chat with Adam, and for Claude Code (chunks M1 and M2 in `claude/plot-drawing-plan.md`).

## Where things are
- **Adam's game has not changed.** It is still v1.230. Everything below is a test, kept on its own branches in the Rio repo:
  - `test/cala-town`: the new piazza model with a full town round it, in the game's current look.
  - `test/cala-look`: the same town with the look changes.
  - `tools/look_test/README.md` on both says how to start them and what each patch does. Never merge them.
- Pictures: `docs/progress/cala-look/before-after.jpg` and `stages.jpg` on those branches.
- Targets: `docs/reference/cala-target-look.jpg` and `cala-harbour-places-idea.jpg` on those branches.
- `CLAUDE.md` now says old saves may be broken (Adam: pre-alpha, "completely insignificant").

## First job in the new chat
Adam started the new chat in the Claude app on his PC so that a folder can be linked. The old chat could not be linked.
1. Check the link works and what it allows: files only, or running programs too.
2. Put `test/cala-look` in his empty test folder (not his real Rio folder). About 150 MB without the import cache.
3. He opens it with `tools/look_test/play-test-town.bat`. The file has not been tried on Windows.
4. Ask whether `test/cala-look` feels slower than `test/cala-town`. Find out his graphics card, which isn't recorded anywhere.
The app chat he tried said it can copy files to his PC but can't run commands there, so Adam opens Godot himself. He was also sent
"Borgo Cala test town.zip" (new look only), to unzip and open with `START.bat`, which saves copying files across.
A fresh copy of `test/cala-look` was opened in the cloud and the town built correctly. The import took about 4 minutes there.
If Godot can be run on his PC through the link, take pictures there. Here they took 2 to 4 minutes each on a machine with no graphics card.

## What Adam has decided
- Making piazzas as 3D models is "a good plan forward": look test first (done at Cala), then lock the outline, height and
  entrances and test roads, houses, stalls and saving, then finished art. Then the other 11 springs.
- The enlarge, raise and lower buttons can go for main piazzas.
- No pots on the piazza: they floated.
- **The look changes: "1000000% yes to these changes!"** (16 Dec, 11:33 pm, about `before-after.jpg`: ground, light, roofs, plants, rocks, sea, floor).
  He hasn't yet said to build them into the real game. Ask him; it is the natural next step, and his PC's speed matters first.
- He wants mockups to be **real pictures from a copy of the game**, not renders made outside it.
- He asked for the mockup and report to go on the Code roadmap.
- He asked for a dark band under the roof edges. It is chunk E1 of the plan, for the real game, before M1.

## Ideas, not yet decided
- **Fixed harbour places (Adam's idea).** The slipway, dock and steps can go only where the piazza model allows, so they blend in as if
  planned all along, and the look changes once built. Claude's view: yes, as one piazza with a few fixed places, each with an "empty" and
  a "built" piece, not many copies of the piazza. Three places make eight harbours from six pieces. Away from the wall, piers stay
  freely drawn (his 14 Dec decision). Danger: every Cala looks alike, so offer a choice of two places for the slipway.
- **Raising Cala.** The test piazza stands at 2.3 m, about 1 m higher than the game's. The back is then nearly level with the hill
  and the sea wall shows. He suggested raising the front, and hasn't given a verdict on this height.
- **Stairs.** Claude's view: piazza stairs are part of the model; lane stairs stay drawn by the game. Carts can't use stairs, so each piazza needs
  one level way in.

## What the tests showed
- The game placed 31 houses round the model by itself, with no gaps at the piazza, and the lanes reached it. The harbour pieces were placed by the game's own rules.
- Two of nine stalls were refused for being too close to the well (shellfish, salted fish).
- **Biggest finding:** the ground was nearly twice as bright as the target (0.81 against 0.42) with a third of the contrast. The
  colours in `field.gdshader` are plain numbers, which the shader reads as linear light, so they show much paler than they look on paper.
- Removing the haze helped more than longer shadows. The outside review's grey goes nearly black late in the day; (0.68, 0.67, 0.68) at 0.5 is better.
- Claude's guess is that the test is a bit over half way to the target. The last part is painted detail that a moving game won't match.
- Still missing: doors and arches onto the piazza (cause not looked into), better bushes, climbing plants, barrels, a softer edge between
  shallow and deep sea. Weeds also grow on the lanes by mistake.

## The two outside reviews, checked against the code
- Already in the game: Filmic tone, SSAO, colour grading, 4096 soft shadows. SSIL only in "Full" lighting, which looked paler and hazier in a test.
- Contact shadows don't exist on the sun in Godot 4.7.
- SSAO hardly shows because it only darkens shade (`ssao_light_affect` is 0).
- The review is right about stone: every level 1 stone house uses one flat picture with no bumps and one roughness, and gets none of
  plaster's dirt. The matching bump picture is already in the files, unused. **Adam had parked stone changes** to talk about later, so this is mockup only.
- A ready-made asset pack isn't needed for piazzas or rocks. It may be worth it for bushes and climbing plants.

## Not tested
People walking, carts, saving and loading, speed on a real graphics card, the Windows start file, any piazza other than Cala.

## How Adam likes to work
- A question is a question: answer it, don't start work. Drafting a plan or prompt counts as work.
- Plain everyday words, short full sentences, short lists. Honest about limits. Show a picture early.
- The other chat's plot drawing work is separate. Houses wrapping round piazza corners is on hold until the piazza is decided.
