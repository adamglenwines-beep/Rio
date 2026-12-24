# C1 finish (third helper, 23 Dec ~22:00)
- There was never a check of C1: the journal's 2nd result is F4's. I check it myself.
- Now: merge godot-v1 (v1.350), import, then wt-map. Then runs.
- merged godot-v1 (v350) + wt-map; runs: his2.out (his twice), old.out (b350 = godot-v1's own old way, o350 = with my branch, omap = checkout)
- broken copy remade on merged code: breaks.sh hammer tick plan button click move:35 hammer40:60
- DONE 22:20: his twice PASS same b6e431e5 (m1,m2), breaks hammer/tick/plan/button/click/move all FAIL, 91 rule tests ok, story 12 ok. LEFT: omap compare, stories all, redraw_check, --drawtest
- merged v1.351 + wt-map again; running his3.sh (his3.out: twice, then redraw check), old2.out
- v1.352 old way: FAIL (salted fish not shipped: hold full of tiles/stone); mended with coin.days_more 14 in fresh_start.json+gd (uncommitted until run o352 passes: old3.out)
- committed ship_less; merged v1.353; now final: his once (f1), old once (of), redraw c1late (final.out)
- ALL DONE, reported
