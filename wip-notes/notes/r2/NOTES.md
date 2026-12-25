# R2 notes (ramps that end on open ground). Checkout /home/user/wt/ramp, branch wt-ramp, starts from a1b73bab
- r.sh NAME SAVE SCRIPT = a run without a window; survey.gd = flights and the ground round them.
- Found: late, fresh, quays, auto each have ONE flight to open ground, at (68.1,-76.4) on Capraia, 1.77 m down, sea 7 m in front, the beach rising to the side: that is very likely Adam's own place.
- Lanes: one that heads at a piazza within 6 m is drawn on to its corner and makes a flight THERE (PiazzaShape.entries): a lane drawn to a ramp's foot would move the steps. So a ramp's mark pins its flight, and lane ends at its foot are no entries.
- Design: mark {"of":"pad","at","in","foot","turn","slant","clear"}; Ramps.find_ground (rules), RampTool.on_ground() (those that stand, cached), drawn with the piazza (_draw_pad), heights in _walk_look, a short lane in _hh_lanes with only_ends + "ground"; lane points under the ramp are cut out of the walking map ("cut").
