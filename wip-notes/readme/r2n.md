(Chunk R2 of `claude/plots-checks-and-cliffs-plan.md`, mended after its second judge.)

- **Deleting a lane that ends at a ramp is safe now.** In v1.405 and v1.408 it could give script errors (played from Godot with F5, the game stops at one), and now and then the ramp vanished with a false reason. Now the ramp simply stays, and the piazza's wall beside it stays with it. Played at fourteen places, with saving and loading: right every time.
- **People use the ramp.** From a lane led to a ramp's foot they walk up the ramp instead of stepping over the piazza's wall beside it.
- No mound of earth comes up through a ramp's paving any more. A place where that would happen refuses a ramp and says why.
- What falls short: at one almost level place of 42 people still step 0.29 m off the piazza's edge beside the ramp. The ramp stands out from the wall as a solid block, more so on a high piazza.
- Test: `tests/qa/ramps_lanes_away.gd`.
