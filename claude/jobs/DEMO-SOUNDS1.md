# DEMO-SOUNDS1

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** ✅ done, v1.620 (two questions for Adam; not heard in the cloud)
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** S
- **Session:** 2 Screens, order 7
- **Version run:** v1.620

## Adam's words (Details)

Add the sound of seagulls

## What Claude found / how to do it

Gull calls exist already (3 sounds), but only when a fishing boat lands. Add soft, occasional calls near the shore by day.

## Done when

Gulls are heard near the sea without a boat landing, and are not annoying after 10 minutes.

## What was built (2 Jan 2027)

- Gulls now and then over the nearest shore by day, with no boat landing. It uses the 3 gull calls that were already there; no new sound file.
- Clear near the shore and low down. Faint high up (about a sixth as strong at the highest view) or inland (about a sixth, 87 m from the coast on the home island). None at night (from 6.4 in the morning, gone by 18.0, as the gulls that are seen).
- Quiet gaps of 30 to 80 seconds between calls. Each call is a little higher or lower (pitch 0.9 to 1.1) and a little softer (up to 4 db). Softer than the gulls at a landing (-7 db against -2).
- It follows the sound switch and the volume slider, like every sound of the place. Like them, it is silent in a pause and at 5x and 10x.
- Numbers in `godot/data/place_sound.json` under `shore_gulls` (and its loudness under `mix`). Code: `godot/scripts/place_sound.gd`, `godot/scripts/place_player.gd`.

## What was checked

- `place_sound_test` (132 checks) and `gulls_test` pass.
- The test plays 10 minutes by the shore by day: 9 calls came (planned 6 to 20), each at another pitch. None in 2 minutes at night, none in a pause, none at 11 pm, 2 am, 5.30 am or 7.30 pm.

## Not proved

- How it sounds. The cloud has no sound card, so nobody has heard it. Is it annoying after 10 minutes?

## Questions for Adam

- Gulls by the shore in winter too? Now: yes, all year. (The gulls at a landing are silent in winter.)
- Loud enough, and often enough? The numbers are `gap` and `db` in `shore_gulls`.

## Log

- 2 Jan 2027: put in the repo from the sheet. Nothing built yet.
- 2 Jan 2027: built on branch claude/demo-loadgulls (session 2, Screens). Not yet published.
- 2 Jan 2027: published as v1.620.
