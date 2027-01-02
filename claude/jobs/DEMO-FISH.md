# DEMO-FISH

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** Ready
- **Priority (as stated by Adam):** MAJOR
- **Size (as judged by Claude):** M
- **Session:** 1 Faults, order 1
- **Version run:** v1.610 (done)

## Adam's words (Details)

Seem to have lost fishing animation?!!!

## What Claude found / how to do it

FIRST JOB. The net animation is still in the code (net_show.gd). Find out why it is not seen: compare v1.609 with an older version where it worked. Check all speeds and graphics settings, Low included.

## Done when

A fisher is seen throwing and hauling the net at 1x, in a new town and in EFFORT1.save.

## Log

- 2 Jan 2027: put in the repo from the sheet.
- 2 Jan 2027, **done in v1.610.** Made to happen first: in EFFORT1.save a whole day at 1x (`tests/qa/net_day.gd`) had 0 throws; the two boats fished 13 and 22 seconds, and a throw takes about 35.
  Cause: `FishingDay._nth` read a boat's number in its house as the third part of its name, "fish:zone:12:1:0", so boat 0 of house zone:12:1 counted as boat 12 and came home 12 x 9 s early (`gozzo.json` trip.apart).
  Every town of drawn plots has such names, so every fishing boat there was cut short. The net code itself (net_show.gd) was not the cause and is unchanged.
  Mended: the last part of the name is read. Checked: EFFORT1.save 3 throws a day (1x), its fish lands as its boat comes home (before: 108 s after); a new town from the scripted game (8 days, island) 3 throws of 3 boats (one boat fishes only 37 s, too short);
  the tests net, fish_trips (with a new check of the name), gozzo, boats_live, live_fish, boat_routes pass.
  Graphics: the thrower's distance is not under Graphics (only the sitting rower's is), so Low does not hide him; read in the code, not seen on screen.
  At the fast and fastest speeds: 0 throws, as the rule says (a boat's time at its place is too short, and he never throws faster than 1.14 times). Not seen in a picture or on Adam's PC.
