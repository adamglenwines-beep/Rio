# Part N, terraces: N20, N19 (terrace half), N17. Checkout /home/user/wt/light, branch wt-n-terraces, from v1.459
h.sh NAME DO [args] = without a window here (20 s); p.sh NAME DO [args] = PC renderer on GitHub, pictures in n-terraces/NAME. DO: see godot/tests/qa/terrace_build.gd.
## N20 (done, committed)
CartRoads.map(i) now keeps the ground as shown ("h") and works out again only round walls and platforms that came or went (keyed by what they are). Walls: not smoothed across (cart_roads.json `wall`).
Shading: scripts/cart_shade.gd, pieces of 64 cells. "A terrace under a cart road cannot be pulled down" held already (Terraces.holds sees every lane); checked by clicks.
## N19 (code done, committed): own walls run right up to what lies on them (terrace_walls.gd _left_of), the ground's flat face is laid in the wall's stone (shaders/terrace_face.gdshader).
## N17 (code written, works headless): terraces.gd begin/grow/finish, terrace_work.gd (how far), terrace_laying.gd (stones by shader), terrace_tool.gd build/go_on, field_daily.gd site_list. QA: h.sh NAME laid,short ; rule test tests/terrace_work_test.gd.
N17 committed. farbare.sh nterr running, out in full.out; then hand over.
ALL DONE 27 Dec: N20, N19, N17 committed and checked (farbare nterr all passed). Handed over.
## Mended after the judge, 27 Dec (nterr2: all passed)
N20 mend: terrace_tool.gd ground_new() (keep_out + refresh, once) at begin, finish, take back, pull down; finished in the day's work: ground_due, done in the next picture (terrace_view.gd). _zd_key knows works. Played check: h.sh NAME free --spot=84,20 (fails without it).
N19 mend: terrace_walls.gd _left_of: a lane counts by its real width (bare earth beside it counted before); a lane on the top edge only: stones go on behind its wall; steps in front, lower than the wall: stones stay. Face shader: level rows, darker joints. cliff_look.json under_lane. Pictures: p.sh NAME stones; his save: ad/ap.sh NAME pic (this machine only; copy adam67 to xdg-adam-n3j first).
Left: at the head of steps that cross the wall a small piece of flat face still shows. plot_rows.gd:828 edge_of(-1): script error when houses are planned in a town with a well and no lane (was there before; not mended).
Scripted game's word is 8ed3622c... since N17 (lemons a day later: the terrace has to be built first), houses the same.
