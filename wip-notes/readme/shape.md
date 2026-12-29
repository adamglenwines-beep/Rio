You can now choose the shape of stairs.

- Pick Stairs in Logistics and click an edge. Green stairs stay there, with small pictures beside them.
- Seven ways to go: straight, left, right, a landing and then left or right, or along the wall, a landing and back.
- Three widths: narrow, normal, grand. Three kinds of sides: open, a low wall, an iron rail.
- Click the hammer to build, or click the green stairs again. Esc drops the plan.
- What you picked stays for the next stairs. Where it has no room, the game shows a shape that fits.
- A picture that is grey has no room there. Point at it and it says why.
- Click stairs that stand and the same pictures open. Pick another shape and press the hammer: the new stairs are built while people go on using the old ones.
- The bin beside them takes them away. A single click no longer does.
- Wider stairs cost more stone, narrow ones less. Walls and rails cost nothing extra. A change costs only the difference.
- Stairs with a landing cannot be made into a ramp. Straight ones and those that turn at once can, where a ramp has room.
- People walk on every shape and find the shortest way over it. Nobody goes through a low wall or an iron rail, and nobody climbs the bank beside stairs that come down from a road. Carts never use them.
- Trees and bushes give way where stairs are built. Before, one could stand in the middle of the steps.
- Under the road beside such steps the low wall stays. Before, there was a dark gap.
- Stairs on a terrace go up and down with it when you change its height. Where a shape no longer reaches the ground, the stairs turn another way that fits, as wide and with the same sides. The terrace's plan tells you beforehand. When the height goes back, so does their shape.
- Only one plan is open at a time: picking the terrace tool drops the green stairs, and the other way round.
- Numbers: `data/stairs.json`, `shape`. Code: `scripts/stair_shape.gd`, `scripts/shaped_stone.gd`, `scripts/stair_plan.gd`, `scripts/stair_buttons.gd`. Checks: `tests/stair_shape_test.gd`, `tests/qa/stair_shapes.gd`, `tests/qa/stairs_terrace.gd` (with a terrace whose height changes).
- Pictures: `docs/progress/adam-feedback-2026-12-28/st2-1-shapes.jpg`, `st2-2-usual-height.jpg` and `st2-3-with-a-terrace.jpg` (2.4 m, half way to 3.2 m, 3.2 m, 1.6 m).
