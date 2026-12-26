# l-harbour: KA4 (gaps beside quays), KA5 (ramp further out). Checkout /home/user/wt/sea, branch wt-l-harbour (from v1.450)
Adam's save: XDG_DATA_HOME=$S/xdg-adam only on this machine. map.gd here draws a plan of his town (headless).
KA4: committed (Quay.gaps_filled, QuayTool._walls/mend, tests/quay_gaps_test.gd). Pictures before/, ka4a/ (his town). Times: preview +2 to 4 ms at most (throttled to 90 ms); mend at load ~150 ms for his 8 quays, 0.16 ms when nothing changed.
KA5: ramp_spot/ramp_out/ramps_out/_ramp_room in field_harbour.gd; harbour.json slipway.out; RampJoin flat; lip walking height in _ramp_way_y. scan.gd = many shores. Pictures ka5a/.
26 Dec later: both jobs committed on wt-l-harbour (KA4 two commits, KA5 one). All checks PASS once (full.out). Ramp stands 3.25 m out in his town, wall whole (ka5b/). Running: film haulA (his town, here), br (GitHub, boat_ramp.gd pictures). Left: film check, sheets into docs/progress/adam-answers-2026-12-26/, hand over.
