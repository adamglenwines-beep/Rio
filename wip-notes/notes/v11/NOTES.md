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
