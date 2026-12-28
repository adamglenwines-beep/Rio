**O11: every good is carried live.** Until now only food was; the rest changed place by a sum at the start of the day. Now a crate is always somewhere: at a maker's door, on the road, in a store house, on a quay, on a stall or at a building site.

**What you see**
- **Building sites are supplied before your eyes.** People, mules and carts bring stone, timber, tiles and lime. What has come lies there in small stacks until it is built in. A house goes on building only when its goods have come.
- **Any good on the map** (stone, timber, clay, lime, flour, salt and so on) shows what lies where at this moment, the quay too, and how much each carrier holds.
- **Boats load at the quay.** A boat takes what has been carried there. A founding boat says "loading" until its stone and timber have come, then it sails. Land routes go by people, mules and carts.
- **Cards, arrows, the graph and the top bar tell the same count.** "Waiting" comes with how many crates and why.

**What you do differently**
- **Carriers matter for building too.** A site far from the store house, or a town short of carriers, builds more slowly.
- **An empty stall may only be waiting for its next load:** its card says so.
- **When you delete the last stall or store house of a kind,** its food, firewood and clothing go to another store house or the dockhouse, and a message says what became of them.

**Rules**
- **The shortest suitable trip:** the store house is chosen by the real way there, and a stall that is nearer than the store house gets what it needs first.
- **Nobody walks through houses** to a store house behind a row, where there is a way round.
- **Food goes first, then firewood and building materials, then the rest.** Whoever keeps a stall fetches for it too, so a town without spare people still eats.
- A cart goes only where there are no steps.
- The morning's message has a line of its own for what goes by land.

**What falls short**
- **More families are cold.** In two scripted games 38% and 40% of all family-days were without firewood; with the balance accepted earlier it was 36% and 37%. The town grows faster (118 to 120 families instead of 111 to 112) with the same few woodcutters. One more woodcutter helps.
- **A few ways still lead through a building** where no way round was found: 4 of 424 in the late test town, 6 of 1,116 in a town of 271 families (there all of them carts).
- **When the last store house goes,** what fits nowhere else is lost (in the test 21 pottery and 14 firewood).
- **Finding all ways afresh takes twice as long as before** (2.2 s against 1.1 s in the late test town, in the cloud). In the game it is spread over many pictures.
- **Placing or removing stairs holds the picture a little longer** than in v1.493: mostly 50 to 75 thousandths of a second instead of 40 to 50 (late test town, in the cloud). The day's plan covers every good now.
- A boat route for fish can sail empty while fish rot in that town. That is an older fault and not mended yet.

**For the next session:** plan `claude/o11-plan.md`; numbers `data/real_carry.json`; rules `live_fish.gd`, `live_day.gd`, `stock_live.gd`, `works_live.gd`, `build_live.gd`, `boats_live.gd`, `who_carries.gd`; stacks at a site `site_piles.gd`; the way round houses `foot_ways.gd`. Checks: `tests/qa/carry_screens.gd`, `shortest.gd`, `through.gd`, `last_gone.gd`.
