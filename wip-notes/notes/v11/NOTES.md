# V11 notes
Plan: one shared ShaderMaterial on mats["kit_glass"] (shaders/window_rooms.gdshader), per-window facts as instance uniforms (hours, room, curtain).
Rules: scripts/window_lights.gd + data/window_lights.json; drawing: scripts/window_rooms.gd; pictures: tools/windows/make_rooms.py -> godot/textures/windows/rooms.webp (2D array, 6 layers).
Each kit pane is local to its piece: x=0 middle, y=0 floor, so the shader knows the room from VERTEX.
Tries: 1 (t1): works; close too bright (the game's exposure is stronger than my small street), far too red and dim, too few lit. 2 (t2): strength 0.55, far colours gold, more lit.
Late save: 53 houses, 629 panes, no osteria in it (use sc.sh to see osteria fronts). bash v11/pics.sh NAME ... = pictures on GitHub; out/t2 new, out/t2o old + times.
Not done: soft glow on sills (left to bloom and U3's lamps, a pick). Kept: far.sh takes about 10 min.
Try 3 (t3 night, t3d day + times): candle tint, further = brighter with distance, far_strength 1.45.
Places used for all tries: --view=6m,523.7,4.7,100.3,-30,-6,6 --view=15m,525.4,8.0,100.3,-30,-12,15 --view=40m,92.7,13.9,-21.2,103,-28,40 --view=120m,92.7,13.9,-21.2,103,-36,120 --view=low,86.2,9,-28.1,103,-5,45
State: done after 3 tries, final look = t3. Left: the routine in CHECKS.md. README text: v11/README.txt
Routine done (Sonnet): tests/stories/scripted game/redraw/playtimes pass; clean start FAILS (3 left over: window_lights cfg, window_rooms mat and _glass; base e5d70711 passes); timing within noise; save-load same; sheets v11-rooms, v11-town-at-night, v11-evening + V11-night.mp4 committed; readme.md written.
--- second round (after the first judge), 25 Dec evening
Done: glass colour as paint (data "glass"); one small OmniLight without shadow in front of each window that is ever lit and not shut (window_rooms.gd _hang/_glow/_shine, data "glow"), bucketed by quarter hour; ground range less near door lamps;
buffer_size 262144 in project.godot; KEPT list + WindowRooms.forget() in new_game.gd; main window = one that is not shut; parlour's left wall; counts leave shut windows out; engine-facts.
Measured here: all houses built again 750 ms, their windows told 28 ms of it (lights 8, plans 10, looking for panes 0.7 since kit.gd notes them on the wall (meta panes)). r1 = night pictures new; time in r1.log within 1 %.
All 116 rule tests and the clean start pass on 9ab43f48 (25 Dec, 18:55). All runs back and good: day2 (panes as dark as base), r1 r2 (night), r2t (time within 1 %). newgame, redrawall and tests of the last commit: see logs/ng.out, logs/ra.out, logs/te.out. Sheets to look at: round2-day-and-night.jpg, round2-night-close.jpg. r2 stopped by silence before 40m-2-new only.
Routine after try 2 done (Sonnet, 25 Dec 19:30): all checks pass (v11/t2.out), sheets + clip committed, readme.md rewritten. Run saveload.sh only with XDG_DATA_HOME=xdg-arrows exported (without it it hangs).
