# Y5 NOTES (26 Dec 2026). Checkout /home/user/wt/sea, branch wt-sea, saves $S/xdg-sea. S=/tmp/claude-0/s/327723596098/scratchpad. Start 5076ad96.
## State: BUILT, rule tests green; one round of whole-game pictures out/w1 (+ out/cam) and the timing time_1.log sent at 03:05 to 03:08 UTC
## Camera (no switch)
scripts/orbit_camera.gd: `water` (Callable: still water, highest crest), top_h (what the view turns round: ground, or the still water at sea; until now the sea's floor 24 m down), clear_h (what it stays 1.6 m over: the highest crest
that can come), top_under (what the wheel zooms towards), and _place keeps it up on the way. sea.gd highest_at(). main.gd sets cam.water. ground_under stays as it was (the plot tools use it). Preset views are never moved. There is no follow camera in the game.
Test tests/sea_camera_test.gd (a wild flight of 6000 moves). Pictures: tests/qa/sea_camera.gd, `bash y5/campic.sh cam`.
## Open sea (switch "sea_open", button "Sea: wind on the open water", --oldopen, word OLD_OPEN; needs V13's switch on)
shaders/open_sea.gdshaderinc (numbers + functions), blocks `#ifndef OLD_OPEN` in water.gdshader, numbers water.json -> open, picture textures/wind_waves_n.png by tools/sea/wind_waves.py.
1 blow = wind patches (2 noise reads, drift with Wind.way()), 2 chop = wind waves 1 to 12 m (2 reads of the new picture), 3 swell's light: narrower tops, edges broken by chop, 0.7 of V13's (0.45 of that from very far), 4 white caps: more in the wind, fewer in the calm, drawn out
along the crest, 1.8 times smaller, 5 glints = streaks on the tops of chop (light(): open_lie), 6 calm patches 16 % darker.
Picture reads: gone broad_n 1, gust 1, broad swell 3, the 24 m ripples 1, the 10 m ripples beyond px 0.3; new 2 + 2. So 2 fewer near, 3 fewer far. The glints' grid with its sums is gone too.
## Tried and thrown away
- glints where the slope is just right for the sun: a blinding white field on the sun's side, nothing elsewhere. Now: tops of small waves, fewer away from the sun.
- sides of the wind's waves shaded by the eye's full direction: seen from the side the joints between crests lay on the water like vertical threads.
- waves all from one side (narrow 5+6): ploughed rows. Now 3.2+4.5 and the second copy turned 25 degrees.
- glint_light 8 and 5: halos round the streaks at 40 m. Now 3.6.
## Tools here
loop.sh NAME views "takes" = the sea alone on this machine, 1 minute for 6 pictures, sheet a.jpg (a take "before:" = v1.424's open sea). pic.sh NAME --only.. --takes.. $(cat views.txt) = whole game on GitHub, 4 to 6 min. flick.py NAME = flicker from z0..z2, y0..y2. comp.gd = does the shader compile.
## Seen at 03:17 UTC
w1 (whole game) looked at: good from 40 to 600 m, by day, at 17:30, low and at Porto Vecchio. Camera: before 22 m under water on the stones of the floor, now 2.62 m over still water (highest crest 0.99 m). Motion (bench/m1, 8 pictures at 6 a second): waves and streaks run with the wind, the streaks stay on their waves.
Weak: from under 5 m the wind's waves are soft (one dot of the picture = 9 cm); at 100 m in the wind the sea looks fresher than V13's "calm" (open.face, open.glint); the calm patches at 150 m are plain.
## Routine done (Sonnet helper, 26 Dec 03:45 UTC)
farfull t1 all green (t1.out); timing time_2.log (4 rounds); pictures out/f1, cam2, cam3 (--oldopen), film; sheets y5-open-sea/camera/moments.jpg + Y5-sea.mp4 committed ce53bed4; readme.md written.
