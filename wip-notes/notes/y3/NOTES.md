# READ FIRST (03:27 UTC, helper 1 hands over: conversation too long)
- Looked at m2 beside b2: lane2: weeds were too big and yellow: now size.paved 0.5 to 1.15, light 1.35 (NOT seen). In the shade on the left plaster the green stain is fainter than before (only_colour in soft_foot.gdshader: its colour without its dark):
  perhaps give it back a little. slope2 good. No drawn line any more at the sunny stone foot.
- o2, n2, n3: the row at 500..537 has a low wall with caps along its lane (the ground lies 16 cm and more lower there), so NO sand edge can show in them. The check script now sets LaneStone.cfg.wall_from = 0.36 with --paint, and **n4 (now) and o4 (before)
  were sent at 03:27 with it: those are the ones that count for the paving's edge** (street, street2, end, bare, low, street40, 11.5, --paint=2). The edge itself has so far been seen only in the small street (L9/his0.png: very good) and never in the real game.
  If n4 still shows no open edge: find lanes whose sides are 1 in _lanes_of (print `sides`), or draw a small new town's lane; the view "bare" (89,21) is a lane without edging stones in the save as it is.
- Under way since 03:21, all of commit 7404e3f3: m3 (lane2, yard2, slope2, back40, town100, shore), ab2 (timing in turns: grep "QA AB" ab2.log), n3. Logs NAME.out, last line "rc=0" when done.
- After that: tune once if needed, a run at 17.5 and 20.5, CHECKS.md, hand in.

# Y3 NOTES (helper 1, 26 Dec, 02:47 to 03:25 UTC). The building is done; what is left is ONE look in the real game, a little tuning, and the sheets
Checkout /home/user/wt/walls (wt-walls, Y3 starts from 916dddb4). The game before = worktree $S/y3/old (detached at 916dddb4; S=/tmp/claude-0/s/327723596098/scratchpad; take it away at the end: cd /home/user/wt/walls; git worktree remove --force $S/y3/old).
## What is built
1. **The paving's edge** (sand between the outer stones): scripts/sand_edge.gd (class SandEdge: shapes and sums only), shaders/paving.gdshader (`sandy`), data/soft_foot.json `edge`; field_drawing.gd: _lanes_of collects a lane's floor and lays it by
   SandEdge.lane, _draw_yards the paving before houses by SandEdge.piece; _lane_floor (own copy of the floor's material), _earth_beside, _lane_ends, _met_edges, _open_edges = where open earth lies. UV of the paving = how near an open edge.
   A strip 0.4 m wide lies outside the edge; where the sand is high the shader draws nothing there, so the ground itself shows between the last stones. Not on piazzas, quays, steps, walls with caps. Lanes of the third look and better keep
   their row of edging stones: behind those there is only a little more sand in the joints (edge.kerbed). In the late save's first town nearly all lanes have edging stones, so there the edge shows little: use --paint=2 (below).
2. **The drawn line where wall meets ground** was no shadow of the game: V10's two strips (wall, ground) ran on behind each other for 1 to 5 cm and both multiplied. Now each stops at the join (soft_foot.gdshader `here`).
3. **Damp**: wall.high/low/along/blotchy; olive and brown, no hard top; the extra dark in the sun (shade.sunny) much lower.
4. Weeds and loose stones: one mesh is now a small group (soft_foot.gd shapes(), _stones), so fewer are placed and more is seen; lanes have leafy weeds too.
5. A fault of V10: every lane counted as the finest one (look + 10 x island), so poor lanes never got their extra dirt: _look_at now takes % 10.
6. Cheaper: step 1.2 -> 1.4 m, half as many small things to place, the paving's corner heights asked for once, what lies beside the lanes kept for the yards (_beside_kept).
## Tools (all in $S/y3)
labs.sh NAME = small street of its own (lab.gd), 20 s on this machine, sheet NAME.jpg, single views NAME/his.png, his0.png, near.png, edge.png, far.png (L9 = the last) . foot.py PICTURE x0,y0 x1,y1 DOTS_PER_M NAME = how dark, how high, how sharp along a wall's foot .
pc.sh NAME args = pictures on GitHub to y3/NAME (tests/qa/paving_edge.gd; views in VIEWS there and those of soft_foot.gd; --paint=2 makes the second island's row at x 480+ painted houses of level 2: lanes without edging stones, sun on the fronts,
open earth beyond: the one place like his street); DIR=$S/y3/old = the game before (copy the QA script there when it changes) . sheet.py OUT WIDTH COLS pics... . tl.sh = lanes, yards, feet old way and new way, 1 min here . ab.gd by turns.sh = CHECKS.md.
## Numbers
- his target: wall 34 25 20 15 7 4 1 % darker (grey) at 2 6 10 16 24 32 44 cm up; ground 38 38 31 20 4 at 2 6 10 16 24; damp up to 15/23/30 cm (lowest tenth, middle, highest tenth); sharpest step 7 % a cm; darkest 49 %.
- v1.417, his own picture now.png: 17 11 8 6 4 4 0; 33 41 38 16 4; 4/12/27 cm; 11 % a cm; 57 %.
- small street now (L8): 29 20 13 9 6 5 4; 37 39 29 6 2; 9/21/44 cm; 10 % a cm; 45 %; on open earth 4 % a cm, 36 %.
- redraw, first version, old commit against new in turns (ab1): 470 -> 490 ms (+4.3 %), too much. Since then cheaper (this machine, tl.sh): paving before houses 80 -> 61, feet 50 -> 42, lanes 43 -> 41 ms. NOT timed in turns since; I expect about +1 % over v1.424.
## Pictures
b1 (level 3, edging stones), b2 (lane2, yard2, slope2, back40, town100, slope, shore, home) = the game before, 11.5, 4 samples. n1 = edge only, old foot. Sent 03:14: o2 (before, --paint=2), n2 (now, --paint=2; street, street2, end, bare, low, street40, street100),
m2 (now; lane2, yard2, slope2, back40, town100, shore). n2 and m2 have the damp and the edge as committed, but the weeds and stones of before point 4 (the first, larger counts).
## Left
1. Look at n2/m2 beside o2/b2 and beside target.jpg; then ONE new run with the committed state (names n3, m3), also at 17.5 and one at night. Look for: sand lighter or darker than the ground (edge.colour), stones that float over the ground from low down, a strip that lies over
   a neighbour's paving, lines in the middle of paving (an edge wrongly taken for open), damp too dark in the shade (his card draws a corner shade: only_colour in the shader), weeds too big (plants.size.paved 0.7 to 1.7) or too bright (light.paved 1.7, was 1.45).
2. CHECKS.md (routine).

# Helper 2 (from 03:27 UTC)
- n4 beside o4 showed the paving's edge in the real game for the first time: BLACK HOLES where the lane stands a hand (up to 36 cm, the check's own cheat) over the ground: one looked through the cut-out sand into the gap. Now the paving's colour (green) says how high it stands; there the sand itself
  is drawn, a small bank down to the ground (edge.gap). ab2 (before that): from nothing 470.2 -> 474.4 ms (+0.9 %), nothing changed equal.
- damp in the shade: greener and a little darker (only_colour 0.95 -> 0.86). chips earth 2.8 -> 3.4.
- --find prints "drawn edge" = where lanes' paving really ends in open ground: x 496 to 510 z 101 (third town), 44..70,-85..-57, 87..88,25..35. Views real, real_low, north(2), west(2) with --walls=0.16 (no cheat).
- sent: n7 (cheat views), r7 (real views + lane2, slope2), or7 (before).
- n7/r7: no black holes any more at the cheat's edge, but a thin line where the strip ended just over the ground, and dark gaps at the real places west/west2: the drawn ground (DrawnGround, triangles) lies up to a hand under what the rules know. Now the strip goes by the DRAWN ground and 2 cm into it.
- new_game.gd found _beside_kept left over: cleared in new_game.gd. Sent (04:00): n8 (11.5,17.5,20.5), r8 (real places), ab3 (timing), newgame2.
- 04:15: the sand is now the trodden ground's own formula (paving.gdshader `ground`; g_packed follows the hour, SandEdge.at_hour from main.gd); over = 0. Sent with it: n9, r9, newgame3, rules (all rule tests).
- 04:22: rules 132 of 132 passed; new game PASS; ab3 (before the ditch rule): 379 -> 384 ms (+1.2 %, turn by turn -1.0 to +1.9). n9 (his kind of street, 11.5/17.5/20.5): very good, sheet m1.jpg. r9: at west2 (a real place) still dark gaps: the ground is lowest right at the stones and rises again outside. Now
  _strip measures at the edge and in the middle as well (commit "a ditch"). Sent: r11 (west2, west, north2), n11 (end, street2, low), ab4 (timing). If r11/west2 has no dark gaps between the last stones, the building is DONE; the routine is in CHECKS.md.
- 04:33: r11: the gaps at west2 nearly gone, a few small ones and black dots round the holes left, and a thin line at the hardest place (end). So: gap 0.04 -> 0.015 (hardly any holes; the sand looks like the ground anyway), the strip ends inside the ground (over -0.01, dip 0.08). ab4: 459.4 -> 459.7 ms (+0.1 %). Sent: r12 (west2, west, end) to see it.
