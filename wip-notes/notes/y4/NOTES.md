# Y4 notes (first helper, 26 Dec, from 02:48 UTC)
## Built (wt-light, all committed)
- Shader water.gdshader, blocks #ifndef OLD_DEPTH (uniforms y4_*; at_least(); slant/way/blur/clear; two nets in patches; low look). Word in sea_mend.gd; SeaBeds.deep(), numbers() in sea_beds.gd; switch sea_depth, --flatfloor.
- data/sea_beds.json: `depth` (settings of the shader), `cala_deep` (over `cala`, for tools/sea/cala_beds.py --deep -> kit/sea/cala_deep_c/_h/_s.png, 40 s). Same seed, same boulders, same lane and ways.
- tests/sea_beds_test.gd holds both floors to the same rules, and the sums of depth. sea_repairs.gd: takes "flat..." = before Y4; --hard = end at once (the game hangs 15 minutes on closing on GitHub's machines).
- V14's files and OLD_SHORE blocks untouched.
## What real water has in his pictures and ours had not (looked at first)
1. The same stone gets dimmer, bluer and softer outwards until it is only a shape; ours stayed equally sharp and dark from 1.5 to 9 m (beds_soft was 5 % a metre of one screen dot: nothing).
2. The net of light is bright in places and missing in others, with the eye led by it to the shallows; ours lay over everything at one size.
3. Beds have sand and single stones in them; ours were two filled shapes with one outline.
## Tried and thrown away
- y4_veil 0.16 from 1.5 m: beds at 3 m nearly gone; 0.085: the west bed (5-7 m) gone at 66 m. Now 0.055 from 2.2 m, and the water over a bed stays dark longer than the stones can be told apart (y4_deep_dark).
- y4_sky third number 1.5 (ripples break the mirrored sky up strongly at a low look): hard dark blotches towards the horizon. Now 0.3.
- pockets of sand [7 m, from 0.35, takes 4.5]: beds fell to 26 % of the floor, too few; now from 0.7.
## Lookups at Cala's floor, at most
before: 14 steps + colour + light + 2 (net, everywhere, also in the deep) = 18. now: shallows 14 + 2 + 5 = 21; where the blur is over 0.2 m (about 5.5 m of water) 7 + 2 + net 3 to 5; below 8 m, far off, low, or without sun: 7 + 2 + 0 = 9.
## Measured (whole game, noon, measure.py; out/w4a) bed against sand: before -> now
cala100: 1.5-3 m 0.53 -> 0.60; 3-5 m 0.61 -> 0.69; 5-8 m 0.80 -> 0.85 (sand as light as before: 119/111/98 -> 120/113/98). cala66: 3-5 m 0.62 -> 0.73, 5-8 m 0.72 -> 0.81.
Speed (time_1.log, old 5076ad96 against the first build, 3 rounds, GitHub's machine, ms; middle of 3): cala66 1153 -> 1155, cala100 1116 -> 1117, open 611 -> 611, opc 570 -> 564, beach40 973 -> 998 (+2.6 %), gian40 930 -> 933, porto40 1698 -> 1698, portolow 2003 -> 2024 (+1 %); video 1040 MB both.
(first run of old, cold, was far slower: that is the machine). After that only one pow and one softer edge were added.
## Later changes in the same version
- a bed that has gone soft came out too light (blurred stones and sand run together): y4_shadow. - other islands: sand cut stones in fish-scale shapes with hard edges: y4_isle_edge, and y4_isle_open 0.35 -> 0.2. - low look: y4_low 0.8 -> 0.5, y4_sky second 0.5 -> 0.25 (the bay's turquoise at Giannutri was going).
## Not touched / open
- Foam at rocks, quays and piers: looked at in w4 and w1b: V14's is ragged and differs from place to place, no even halo left; nothing changed here.
- More sun at a low look: not done (Y5 has the glints); only more sky.
- Low at Cala by noon the bay lies in the shade side and stays an even blue.

## routine helper (Sonnet), 26 Dec 03:37 UTC: started t1 (farfull y4t1), time2 (time_2.log), film k2
- sheet y4-sea-floor.jpg made by y4/mk_sheet.py (w4 pictures), looked at. Left: film clip + moments sheet, readme speed line, commit, hand-in
- t1 ALL DONE: 132/0 tests, stories 12/12, fresh PASS c7ca../74c2.., redraw 0 faults, clean start PASS; sheets committed; clip y4/Y4-floor.mp4 made. Waiting time_2.log
- time_2.log (3 rounds): beach40 +6.5 % middle, cala66 +5.4 %; running time.sh 5 3 to confirm (time_3.log)
- time_3.log (5 rounds, steady machine): all within +2.4 % (beach40). readme.md updated. ONLY hand-in left.
