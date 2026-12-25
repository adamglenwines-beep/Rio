# V4 Sun shadows that follow the zoom - notes (checkout /home/user/wt/steps, branch wt-steps from e5d70711)
- Rule: godot/scripts/sun_reach.gd (sums only), numbers data/sun_shadows.json, main.gd _shadow_reach() (every frame, tells sun and moon only on a change). Switch "shadows" in data/stone_run.json, start word --oldshadows.
- Rule test tests/sun_reach_test.gd. Pictures and counts tests/qa/sun_shadows.gd (--at=name,x,z,yaw,tilt,d1/d2 --hours --ways=old,new --zoom=from,to,frames).
- Idea: from above (reach < 3.4 x nearest ground) ONE map (orthogonal, 4096) instead of four rings (2048 each): sharper AND each house drawn once. Else four rings: first ends at the nearest ground, third just behind the looked-at spot.
- Engine facts (read in 4.7.2's source, copies in v4/src): blur of ring n = blur x ring1/ring n; shadow_bias is times the map's length (so x110/reach); normal bias is in dots; pixel cost is the same whatever the reach;
  shadow maps redrawn every frame.
- Runs: see v4/p1.log etc. (GitHub's machines through pl.sh)
