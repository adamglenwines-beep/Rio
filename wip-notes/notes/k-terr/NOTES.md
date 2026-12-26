# K7 design: notes
- DESIGN.md is the result. Pictures in pics/. The checkout /home/user/wt/arrows is clean again (v1.441, 07beec4e).
- To put the trial back: git apply trial.patch; copy pt_trial.gd to godot/scripts/. The patch makes the map bare AND takes the crops' areas away.
- trial.gd: rows of walls with pictures and times (--h=1.8 --rows=5 --bare --spot=x,z --cams=...). homes.gd: houses on them (needs --trial=<trial.gd>). many.gd: 400 clicks. thread.gd: tiles on another thread, late save.
- Logs: t1.log, t2.log (times), th.log (threads), bare/ (terraces flattened), nores/ (crops' areas gone too). The per-test logs were deleted, tests.log kept.
- Not done: cliffs baked on the bare map, lines on Adam's card, the memories list proven one by one, other islands' walls, lanes crossing walls, carts, triangle count of many walls.
