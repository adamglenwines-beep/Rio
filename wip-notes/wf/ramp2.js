export const meta = {
  name: 'r1-steps-into-ramps-checked',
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
let built = {
 "ready": true,
 "commit": "75952bbd",
 "what": "A Logistics button in the bottom tool bar with one tool, 'Steps into a ramp'. The flight under the pointer lights up with the ramp it would become; a click makes it, a click on a ramp turns it back. Three kinds of flight: steps on a quay (way kind 'steps'), a piazza's stairs down to a quay ('stairs'), the stone way with steps between a quay and a lane near by ('way', ramp_join.gd), and a stepped lane. (Written by the lead from the commits and logs: the builder was cut off by a usage limit just before handing in; everything was built, committed and tested.)",
 "how_it_plays": "See godot/data/ramps.json and ui.json for the words. Refusals begin with 'No room for a ramp here' and say more where they can; a stepped lane that is too steep says 'Too steep for a ramp: this lane climbs 1 in x at its steepest, and a cart needs 1 in 4'; a piazza's stairs to open ground say 'These steps lead down to open ground, where no cart goes. A ramp needs a quay at its foot.'",
 "rule": "scripts/ramps.gd (numbers in data/ramps.json): straight out at 1 in 5 if it fits, else turned along the wall either way with a landing at the top, the gentler wins, then the one that leaves more paving; never steeper than 1 in 4; at least 1.2 m of paving left beside it.",
 "counts": "Late save as it stands: 1 piazza's stairs to the land (refused: open ground), 2 stepped lanes (1 becomes a ramp between 1 in 5 and 1 in 4; 1 refused, too steep). On quays tried by a script along the shore: steps on a quay 28: 7 at 1 in 5 or gentler, 1 steeper to 1 in 4, 20 refused (15 for want of length with paving beside it, 3 for the place where goods come ashore, 1 a building, 1 length); piazza's stairs on a quay 6 of 6 at 1 in 5 or gentler; stone ways of a quay 29: 2 at 1 in 5, 27 refused (10 no room at all, 11 length, 2 length with paving, 4 goods' landing place).",
 "speed": "Old and new taking turns on the late save (least of each run, ms of processor time): redraw all old 830, 840, 910, 810; new 930, 900, 950, 770; a frame the same. That is about +4% by the least and +6% by the middle, in noise of about 10%: the builder was still looking for the cause with a profile (scratch cmp.py, logs/prof-old.log, prof-new.log) when cut off. MEASURE THIS AGAIN properly (at least 8 turns each, in room.sh 1700) and find the cause if it is real: with no ramp made a redraw should cost nothing extra.",
 "tests": "100/100 rule tests, ramps_test, 53 checks by hand with real clicks 0 failed, scripted game the same two words (b6e431e5..., 2bde04a4...).",
 "how": "scripts/ramps.gd (rule), scripts/ramp_tool.gd (flights, offers, marks, preview, joining the ways), scripts/ramp_stone.gd (stones), data/ramps.json; ways(s) gets the kind 'slope' (w.was = the steps); ramp_joins records get was/slope/grade; lanes: lane_ramp(li) bytes; the walking graph's lanes get ramp/only_ends. tests/ramps_test.gd, tests/qa/ramps.gd (clicks), tests/qa/ramps_count.gd (count), tests/qa/ramps_shot.gd (pictures).",
 "falls_short": [
  "most stone ways between a quay and a lane (27 of 29 tried) have no room for a ramp",
  "redraw time perhaps 4% up (see speed)"
 ],
 "picks": [
  "a ramp costs nothing and can be turned back by a click",
  "a ramp whose place is changed by a raised piazza is worked out again; if it no longer fits the steps come back and the game says so"
 ],
 "pictures": [
  "docs/progress/plots-checks-cliffs/r1-ramps.jpg"
 ]
}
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
1. Read the diff (git diff 4ace1cb8 wt-ramp) for mistakes: every place that reads a quay's ways, a piazza's stairs, a lane's steps or cart_grade: does each still get the right answer with a ramp there, and with none?
2. A script of your own that makes every flight it can on the late save into a ramp and measures: the slope along each (never over 1 in 4), the paving left beside it, what it overlaps (berths, bollards, gear, doors, other ways, lanes, buildings: nothing), the height people walk at against the drawn stone (within 5 cm), jumps in height along a walk over it (none), whether any mover's way goes through its side; then all of them back again: is everything exactly as before (compare what is drawn and the ways)?
3. By mouse: the button, what it says, a flight that cannot, Esc, another tool picked half-way, save and load, a piazza raised afterwards, the quay taken away.
3b. Speed: old (4ace1cb8, a copy of the old version stands in /tmp/claude-0/s/327723596098/scratchpad/ramp/old, script /tmp/claude-0/s/327723596098/scratchpad/ramp/speedq.sh runs them in turns) and new taking turns, as the builder says under "speed": is a whole-town redraw with no ramp made slower, by how much, and why?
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
