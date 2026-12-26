# K5 boat ramp lip (branch wt-k-lip, /home/user/wt/sea)
- scripts/ramp_lip.gd (new), numbers data/boat_ramp.json "lip", called from field_harbour.gd _lay_ramp when _lip_open(). QA: tests/qa/ramp_lip.gd.
- Pictures: $S/k-lip/pics.sh NAME (GitHub) -> $S/k-lip/NAME; old = v1.441, new1 = first try. try.sh = headless try with times.
- try 1 (new1): sharp wedge stones, orange bank of sand. try 2 (new2): stones = BoatRamp.Bits.block, paving comes down to the ground over its last 1.6 m (_ramp_run_new, also in place of a single step).
- DONE: final pictures new4, sheet in docs/progress/adam-answers-2026-12-26/ramp-lip.jpg, full checks passed (full.out). Lip costs about 20 ms more once per ramp when it is laid (lay.gd).
