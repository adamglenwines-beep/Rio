# FPS1: What costs frames in a late town, and how to get them back

One job from the old list, word for word. State on the day of the split: begun, a part is out (v1.520). Needs first: nothing.

## The job

<!-- old list 250-256 -->
- [ ] v1.520 so far **FPS1 · go, start tonight beside the others (Adam, 28 Dec, 10:08 pm: "I agree you start this tonight") · What costs frames in a late town, and how to get them back.** His words, 10:03 pm: "look at how to increase frame rate per second on late run? Look at what's costing it. Base this on what it learnt from my PC."
  - **His PC is off tonight. He may turn it on in the morning of 29 Dec.** So do the reading, the cloud work and the test versions first, and have one PC test ready and waiting by about 7 am Sydney. Write in the handover, near the top, exactly what he has to open or press for it to run, in the order he does it, and how long it takes.
  - **Start from what is known, do not measure it again:** `docs/reports/big-towns.md` and his PC's tests 011 to 014. At High in the late town the graphics card sets the pace; in the made towns at As now it is the processor.
  - **Test on his PC, at High and at 1x, in his late town and in town270:** the savings of test 012 **all together** (simpler shapes sooner, dark corners off, shadow edges, shadows, small things and people), because so far they are only added up; then v1.505 and v1.506 or newer in the big towns.
  - **Things hidden behind other things** (his question, 10:08 pm: "If we don't draw things on screen that the player isn't looking at, would that have an effect?"). Godot leaves out what is outside the picture by itself. What stands inside the picture but behind a house or a hill is a different thing: no occlusion culling setting was found in `project.godot`, and none in `main.gd`, `look.gd` or `orbit_camera.gd` (the other scripts were not searched). Check, then try it with houses and hills as simple blockers. It costs the processor something, so time both, from his usual height and from low down. From high up little may be hidden.
  - **Tilt-shift blur** (his question, the same message): it costs the card time and saves none by itself. Do not build it. If it is cheap to do beside the rest, time a simple one, so that he has a number.
  - **What comes out:** a short report, best first: what each step brings, what he would see change, how sure. Steps that change how High looks: pictures side by side, and he chooses. **This job looks and tests; it puts no change of looks out by itself.**
<!-- end -->

## What stands above it in the old list (a copy; it may speak of other jobs too)

Frame rate: the target (Adam, 28 Dec 2026, 12:12 pm: "whatever is industry standard is a good target to aim for")

<!-- copy 244-244 -->
- **60 frames a second on an ordinary gaming PC of today**, in a full-grown town. Not testable on his PC or in the cloud: it needs someone with such a PC.
<!-- end -->
<!-- copy 245-245 -->
- **On his own old PC (i7-3770, GTX 1050 Ti): never under 30 in a late, full-grown town, and 40 is better** (Adam, 28 Dec, 1:27 pm: "sounds good. 40 is even better - and this comes from late game more so than early game"). No standing still. Measured at 1x speed with the clock running, in one of his late towns; an early town proves little.
<!-- end -->
<!-- copy 246-246 -->
- **He plays with the graphics at High** (Adam, 28 Dec, about 6:40 pm: "on my PC, play with graphics set to high, please, or the maximum graphics, because that's my preferred playstyle"). So his PC's tests run at High (v1.494 on), and the target above is judged at High, with "As now" beside it.
<!-- end -->
<!-- copy 247-247 -->
- **He updated his graphics driver on 28 Dec at about 1:27 pm.** Speed tests on his PC from before and after that do not compare fairly: run the old and the new version again on the new driver before saying one is faster.
<!-- end -->
<!-- copy 248-248 -->
- This is a goal for speed jobs and for O15's report, not a new job. O15 says how far off each of the two is.
<!-- end -->

## What the old list says about it elsewhere (a copy)

<!-- copy 273-273 -->
- **When:** tonight, beside the others when it is safe, with TREE1. SH1 with UI4 and FPS1 have the first claim. Before S2.
<!-- end -->
<!-- copy 623-623 -->
- **FPS1 (see "Frame rate: the target") starts tonight, 28 Dec, beside the jobs in hand** (Adam, 10:08 pm), so that its test is ready when his PC is on in the morning.
<!-- end -->

It is also named in: `HI1.md`.
