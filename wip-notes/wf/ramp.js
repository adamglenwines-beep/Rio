export const meta = {
  name: 'r1-steps-into-ramps',
  description: 'R1: a Logistics button in the bottom tool bar; pick it, click a flight of public steps (quay steps, a piazza\'s steps on to a quay, a stepped lane) and it becomes a ramp a cart can use, or the game says why not. One builder, then a fresh doubter with a mouse script of his own and pictures from three sides, up to three rounds',
  phases: [
    { title: 'Build', detail: 'the rule for a ramp\'s place and slope, its stone, the walking, the button' },
    { title: 'Doubt', detail: 'every flight of a late save, by mouse, and looked at close' },
  ],
}
const S = '/tmp/claude-0/s/327723596098/scratchpad'
const WT = '/home/user/wt/ramp'
const PLAN = '/home/user/Rio/claude/plots-checks-and-cliffs-plan.md'
const OUT = {
  type: 'object',
  properties: {
    ready: { type: 'boolean' }, commit: { type: 'string' },
    what: { type: 'string', description: 'what was built, plainly' },
    how_it_plays: { type: 'string', description: 'step by step what the player sees, clicks and reads, with the exact words' },
    rule: { type: 'string', description: 'how the place, length, width and slope of a ramp are chosen, for each kind of flight' },
    counts: { type: 'string', description: 'late save and the test town: how many flights of each kind, how many can be ramps at 1 in 5, at 1 in 4, and how many are refused, with the reasons' },
    speed: { type: 'string' }, tests: { type: 'string' }, how: { type: 'string', description: 'files, functions, numbers in data, commands' },
    falls_short: { type: 'array', items: { type: 'string' } }, picks: { type: 'array', items: { type: 'string' } }, pictures: { type: 'array', items: { type: 'string' } },
  },
  required: ['ready', 'commit', 'what', 'how_it_plays', 'rule', 'counts', 'speed', 'tests', 'how', 'falls_short', 'picks', 'pictures'],
}
const KNOWN = `What the lead read in the code (check it; it saves you the search):
- **Flights on a quay** are ways of kind "steps": scripts/quay_tool.gd _find_ways() -> _on_from() -> _flight() -> _flight_at() (straight out from the land, down on to the paving), kept in ways(s); drawn by scripts/quay_stone.gd (_steps, and the kerbs beside them), walked by steps_y() (tread by tread), and used as a way on by the open-ground walking (ground(s), OpenGround, the grid in households.gd). Bollards and gear keep clear of the ways (things(s)), berths do not know them.
- **A piazza's own stairs** (kind "stairs"): pad_stairs(s) in scripts/plot_field.gd ([foot, foot height, top], along lane_entries), drawn in field_drawing.gd (_draw_...piazza, SurfaceTool "stt") and walked by walk_y; where they come down on a quay, ways(s) has them as "stairs".
- **A stone way with steps** between a quay or boat ramp and a lane near by: scripts/ramp_join.gd, doors(s), kind "way".
- **A stepped lane**: any stretch of a lane steeper than STEP_GRADE 0.2 (field_base.gd) that is not a cart road (line has "cart") is drawn as rows of steps (field_drawing.gd ~3046, LaneStone.lane; the house doors beside it use lane_ys). Heights: lane_ys.
- **Carts**: Carrying.cfg.cart_grade 0.2 in data/carrying.json, used by Movers.route / movers.gd deliveries, haul.gd, trades.gd, field_daily.gd _cart_ways, breakwall_way.gd. The breakwall's way down from its top (scripts/breakwall_way.gd, G5) is the nearest thing to what you build: a slope of stone with side walls that carts can use; look how it tells the walk map its grade.
- The bottom tool bar: data/ui.json "tools" (id, key, icon in res://ui/tools/*.svg, name, tip) and scripts/game_ui.gd; a group with sets: "build_groups". Icons are plain svg in the same hand: draw one for Logistics (a cart on a slope) and one for the ramp tool.
- Another chunk (W1, checkout /home/user/wt/site) is changing how a quay is committed when stone is short, in the same file: leave check() and build() alone as far as you can.
- **Do not change how the goods' arrows look or where they start** (Adam works on that with somebody else).`

phase('Build')
let built = await agent(`You build chunk R1 of a Godot 4.7.2 city builder on a Ligurian island ("Borgo"). Read ${S}/ENV.md first (rules for this machine; the last part is the newest), then chunk R1 in ${PLAN} word for word, with its picture /home/user/Rio/docs/mockups/ramp-button/1-steps-he-means.png.
Your checkout: ${WT} (branch wt-ramp = v1.375 with the chunks D6, D7, D8 and G7 in it; its import may still be running, log ${S}/ramp/import.log: wait until it has ended). Save folder: export XDG_DATA_HOME=${S}/xdg-ramp (slot "late" = a late town of three). Scratch and NOTES.md: ${S}/ramp/.
${KNOWN}
What it should be, in short (the plan has the last word):
- A **Logistics** button in the bottom bar; in it one tool for now, "Steps into a ramp". With it picked, the flight under the pointer lights up together with the ramp it would become (where it would run, in the same clear way the other tools show what may be built), or in the colour of "no" with the reason. A click makes it. A click on a ramp turns it back into the very same steps. No cost. Esc ends it. Never a house's doorstep or its own stairs.
- **The rule**, apart from drawing, in a small file of its own (for example scripts/ramps.gd, numbers in data/ramps.json with plain words): given a flight, the paving, what stands on it and what comes near, it finds the ramp: 1 in 5 where there is room; else as long as fits, never steeper than 1 in 4; else "No room for a ramp here." (say more when you can: "a mooring is in the way"). On a quay: straight out if that fits; else turned: a level landing at the top as deep as the ramp is wide, then down along the back wall, whichever way has room (both ways tried, the gentler one wins, then the one that leaves more paving). At least 1.2 m of paving beside it all along; it may be as narrow as a cart needs (find the cart's width in the data; a number of yours) and no narrower. It covers no berth's stepping-off place, bollard, door, other flight, lane mouth, building, crane or gear (gear and bollards that the game places itself may move out of its way, as they do for steps).
- A stepped lane: the whole stepped stretch under the pointer keeps its line and slope and becomes a ramp only if nowhere steeper than 1 in 4; the doors beside it still meet the ground.
- **Carts take it**: the exception to cart_grade is only for ramps made with this tool (a mark on the way, not a higher limit for everybody). Everything that asks "can a cart get there" gets the same answer.
- **It looks built**: the same stone as the quay or lane it belongs to, a wall under the open side with its courses right side up, a low kerb along the open edge, clean joints at the landing and at the foot (no step, no gap, no flicker), cross-ribs of stone every metre or so as such ramps have. People and carts walk on its surface, up and down, never through its side, never off its edge.
- Kept in the save; survives a redraw, a neighbour quay, a piazza raised or lowered afterwards (then it is worked out again; if it no longer fits, the steps come back and the game says so).
Tests: a rule test with 1 in 5, 1 in 4, turned to each side, refused, back again, a stepped lane that may and one that may not; a QA script with real clicks (tests/qa/ramps.gd: the button, the hint, the click, a cart that could not get down before and can now, back again, save and load). The scripted game must end with the same two words as today.
Count over the late save and the test town how many flights of each kind there are, how many become ramps at 1 in 5, how many between 1 in 5 and 1 in 4, how many are refused and why (a small script, kept in tests/qa).
Speed: a whole-town redraw and a frame no slower than before by more than 2% when no ramp is made.
Pictures (PC renderer, ${S}/pl.sh, one run, by day): two flights from a piazza down to a quay as in his picture and one on a stepped lane, before and after: from above, from the water, and close from the side. For the repo, in docs/progress/plots-checks-cliffs/: r1-ramps.jpg (one sheet, plain headings, under 900 KB). Look at them yourself with a mason's eye before you hand in.
At the end once: all rule tests, a parse check of each changed script.
Commit often on wt-ramp, never push. Your final text is data for the lead.`, { label: 'R1: steps into ramps', phase: 'Build', schema: OUT, effort: 'high' })
if (!built) return { built }
log('Built: ' + built.counts.slice(0, 200))

phase('Doubt')
const V = {
  type: 'object',
  properties: {
    pass: { type: 'boolean' },
    faults: { type: 'array', items: { type: 'object', properties: { fault: { type: 'string' }, where: { type: 'string' }, size: { type: 'string', enum: ['big', 'middle', 'small'] }, mend: { type: 'string' } }, required: ['fault', 'where', 'size', 'mend'] } },
    tried: { type: 'string', description: 'what you tried, with numbers' }, looks: { type: 'string', description: 'what the ramps look like, honestly' }, pictures: { type: 'array', items: { type: 'string' } },
  },
  required: ['pass', 'faults', 'tried', 'looks', 'pictures'],
}
let v = null
for (let t = 1; t <= 3; t++) {
  v = await agent(`You check chunk R1 of a Godot 4.7.2 city builder as somebody who doubts it: a Logistics button, and flights of public steps that become ramps a cart can use. Read ${S}/ENV.md (rules for this machine; the last part is the newest) and R1 in ${PLAN} word for word (its condition above all: nothing "stupid with the graphics or the functionality"). Checkout ${WT} (branch wt-ramp); save folder ${S}/xdg-ramp. You change nothing in the game; scratch: ${S}/ramp/doubt${t}/.
The builder says: ${JSON.stringify(built).slice(0, 7000)}
1. Read the diff (git diff wt-g7 wt-ramp) for mistakes: every place that reads a quay's ways, a piazza's stairs, a lane's steps or cart_grade: does each still get the right answer with a ramp there, and with none?
2. A script of your own that makes every flight it can on the late save into a ramp and measures: the slope along each (never over 1 in 4), the paving left beside it, what it overlaps (berths, bollards, gear, doors, other ways, lanes, buildings: nothing), the height people walk at against the drawn stone (within 5 cm), jumps in height along a walk over it (none), whether any mover's way goes through its side; then all of them back again: is everything exactly as before (compare what is drawn and the ways)?
3. By mouse: the button, what it says, a flight that cannot, Esc, another tool picked half-way, save and load, a piazza raised afterwards, the quay taken away.
4. Pictures of your own (PC renderer, ${S}/pl.sh, one run): three ramps close, from the side, from above and from the water, by day and one at night. Does it look built, or like a wedge put there? Gaps, flicker, stones lying wrong, a kerb across the way?
${t > 1 ? 'Round ' + t + '. Last round\'s faults: ' + JSON.stringify(v && v.faults).slice(0, 3500) : ''}
Your final text is data for the lead.`, { label: 'doubt R1, round ' + t, phase: 'Doubt', schema: V, effort: 'high' })
  if (!v) break
  log('Doubt ' + t + ': ' + (v.pass ? 'good' : 'not yet') + ', faults ' + v.faults.length)
  const todo = v.faults.filter(f => f.size !== 'small')
  if (v.pass && !todo.length) break
  if (t === 3) break
  const m = await agent(`Mend what a doubting look found in chunk R1 of a Godot 4.7.2 city builder. Read ${S}/ENV.md, R1 in ${PLAN}, ${S}/ramp/NOTES.md. Checkout ${WT} (branch wt-ramp), save folder ${S}/xdg-ramp.
${KNOWN}
How it stands: ${JSON.stringify(built).slice(0, 5000)}
Found, worst first: ${JSON.stringify(v.faults)}
Mend them, run the rule tests and the QA script that concern it, renew the sheet if it changed, commit. Your final text is data for the lead.`, { label: 'mend R1, round ' + t, phase: 'Build', schema: OUT, effort: 'high' })
  if (m) built = m
}
return { built, doubt: v }
