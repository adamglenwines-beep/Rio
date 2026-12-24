export const meta = {
  name: 'harbour-and-piazza-2',
  description: 'Goes on where the first one was cut off: finishes the curved quays (D3 with G6), then G1 steps, G2 pots, G3 well, G4 and G5 breakwater, each its own commit, then a doubting check',
  phases: [
    { title: 'Quay' }, { title: 'Steps' }, { title: 'Pots and well' }, { title: 'Breakwater' }, { title: 'Check' },
  ],
}

const S = '/tmp/claude-0/s/327723596098/scratchpad'
const WT = '/home/user/wt/quay'
const LOG1 = '/root/.claude/projects/-home-user/74fc8d24-29ac-5a05-b47e-fdfbbfa1253a/subagents/workflows/wf_441d4cb8-872/agent-a5c728ada4879de7c.jsonl'

const OUT = {
  type: 'object',
  properties: {
    chunks: { type: 'array', items: { type: 'object', properties: {
      id: { type: 'string' },
      state: { type: 'string', enum: ['done', 'part', 'skipped'] },
      why: { type: 'string', description: 'for part or skipped: why' },
      last_commit: { type: 'string', description: 'sha of the commit after which this chunk is whole; nothing of the next chunk is in it' },
      title: { type: 'string', description: 'version title in a few plain words' },
      readme: { type: 'string', description: 'the text for this version in godot/README.md: 4 to 9 bullet lines in the style already there: what changed, numbers and files, how to switch off or tune, what was checked, what falls short' },
      picks: { type: 'array', items: { type: 'string' }, description: "every choice made where the plan is silent (Claude's picks)" },
      pictures: { type: 'array', items: { type: 'string' } },
      tests: { type: 'string' },
      speed: { type: 'string' },
      falls_short: { type: 'array', items: { type: 'string' } },
      tell_adam: { type: 'string', description: 'what Adam must know to use it, in plain words' },
    }, required: ['id', 'state', 'last_commit', 'title', 'readme', 'picks', 'pictures', 'tests', 'falls_short'] } },
  },
  required: ['chunks'],
}

const base = `You are one of a few helpers finishing a long run on "Borgo", a Godot 4.7.2 city builder set on Mediterranean islands. FIRST read ${S}/ENV.md to its end (rules for this machine that you must keep: your own checkout only, never push, never ask, time limits, the shared lock for heavy runs, commit every half hour, spare with words). Your checkout is ${WT} (branch wt-quay); your scratch folder is ${S}/quay; your save folder is ${S}/xdg-quay (export XDG_DATA_HOME; it holds the late save "late": three towns, about day 105). Before pictures and timings of v1.339 come from /home/user/Rio-base.
The brief is /home/user/Rio/claude/plots-checks-and-cliffs-plan.md (read it THERE): "Rules for the run", "What Adam decided", "Not in this run", and your chunk word for word. Read ${S}/quay/NOTES.md (what helpers before you on this branch did, with commands and traps) and add yours at the end. Look into CLAUDE.md, claude/engine-facts.md and claude/handoff-2026-12-23-stone-and-quay-run.md where you need them.
Each chunk becomes a published version of its own, so commit each chunk apart (one or a few commits, whole and working at the last of them, message starting with the chunk's id) and give the sha. Up to three real tries a chunk; then keep the part that works and say why the rest is missing. Match the checks to the change. Rule tests in godot/tests grow with it. **Test it as Adam would, in the running game with the real mouse and keys** (helpers for that: _in_look, _in_at, _in_click, _in_key, _in_press, _in_build, _wl_tool in godot/scripts/main.gd; examples: godot/tests/qa/stories.gd, godot/tests/qa/quays.gd). Every chunk needs a picture before and one after from the same place, in the PC renderer, put side by side as one jpg in docs/progress/plots-checks-cliffs/ (plain heading, under 500 KB; ${S}/pair.py makes such sheets), looked at by you with the Read tool before you finish: say honestly what still falls short.
Adam is not a developer: words in the game and in the notes are plain and short. Your final text is data for the lead.
`

const done = []
const run = async (phase_, label, prompt) => {
  phase(phase_)
  const r = await agent(base + prompt + (done.length ? `\nAlready done on this branch by helpers before you: ${JSON.stringify(done.map(c => ({ id: c.id, state: c.state, title: c.title, last_commit: c.last_commit })))}` : ''), { label, phase: phase_, schema: OUT, effort: 'high' })
  if (r) { done.push(...r.chunks); log(label + ': ' + r.chunks.map(c => c.id + ' ' + c.state).join(', ')) } else log(label + ': did not come back')
  return r
}

await run('Quay', 'curved quays (D3 with G6), finishing', `
YOUR CHUNK: **finish D3 and G6 together, as one version: quays drawn straight or curved, and a little out into the water.** A helper before you built it nearly to the end and was cut off by a usage limit. What is there: the commits 8fbe5aab to b076dd01 on this branch, and edits in the checkout that are NOT committed yet (git diff): flights of steps from a quay down to the land outside, the ground cut a little wider behind back walls, the drop of 0.34 m on the steps from a lane to a quay mended (nearest bit of lane, not the first; the walking height on steps), ramp_join.gd made faster with the same answers in 60,000 made-up cases, new checks in tests/qa/quays.gd and tests/ramp_join_test.gd. His very last step was "the rule tests and the real-click checks again". His log, only if you need it: python3 ${S}/lastwords.py ${LOG1} 80.
Do not start over and do not widen the chunk. In this order:
1. Read the notes and the diff, run the quay's rule tests and the real-click checks, mend what fails, commit.
2. Merge the published game into this branch: git merge godot-v1 (v1.340 to v1.350 and later: plots, new game list, houses in rows, half-drawn things), then git merge wt-map (F1: one walking map, which the lead publishes next: PlotField.walk_facts(), walk_map(), _walk_marks(); a quay's ways and flights reach everybody through it). Mind: drop_half_done() in plot_field.gd is the one list of what is half drawn (the quay's own points belong there; tests/half_drawn_test.gd finds variables ending in _pts by itself); new_game.gd is the one list of what a new game clears (tests/qa/new_game.gd checks it); QuayTool.ways() keys on the number of planned houses: with F1 the houses that STAND count (f._standing_no). Then godot --headless --import, all rule tests, all stories, and tests/qa/quays.gd and tests/qa/half_drawn.gd again. Commit the merge.
3. Finish what the plan's "done when" asks and the notes do not show as done: a curved quay at Porto Vecchio with boats, a pier and a dockhouse on it, surviving a save and a load, drawn by real clicks, pictured beside docs/mockups/stone-and-quay/6-wide-target-quay-ramp-MAIN.jpg; a before/after picture; a whole-town redraw and a frame not more than 5% slower than v1.339 (old and new taking turns).
Report it as one chunk with id "D3+G6" (last_commit = after the merge). In tell_adam write exactly how to draw a curve and how to go out over the water, in three or four short sentences.`)

await run('Steps', 'people on piazza steps (G1)', `
YOUR CHUNK: **G1: people walk down a piazza's steps instead of dropping.** See the plan's G1 for what Adam saw and the likely cause (movers.gd _fine, movers_view.gd, PlotField.walk_y in plot_field.gd, pad_stairs(s), pad_y; the quay's flights, kind "stairs" in the ways of quay_tool.gd, which has a steps_y() of its own). Prove the cause first: print the height of a person's way along such a flight every 0.3 m beside the height of the drawn treads, before and after. walk_y must give the stair's own height along every piazza flight (from pad_y at the top to the foot's height at the foot, within the flight's width, tread by tread as the drawn steps are), up and down, for people, mules and the follow camera. Check the flights between a piazza and a quay, a quay and a lane, and lanes' own steps the same way, and the late save's three towns: list every flight and the worst difference between walk_y and the drawn tread, before and after. walk_y is called for every mover every frame or so: keep it cheap (measure it). A rule test for it. Before/after picture: somebody half way down the flight from the levelled piazza to the shore. Report as id "G1".`)

await run('Pots and well', 'pots off piazzas, the well on a raised piazza (G2, G3)', `
YOUR CHUNKS, two versions:
**G2: no pot plants on piazzas.** The three rules in godot/scripts/dressing.gd (and their data) go: "piazza pots", "step pots", "well pots". Take the rules out rather than switching them off, with any data and test lines that only served them. The switch "Pots by rule" (dressing.json) is said to have almost nothing left to do then: look, and if that is so take it out as well; if it still does something for house walls, leave it. Leave the pots against house walls and on balconies (facade.gd) alone, and everything else dressing.gd does (barrels, nets and so on).
**G3: does the well get buried, or vanish, when a piazza's level is raised?** Adam thinks he saw it but is not sure. In the running game raise a piazza that has a well, in steps (the way a player does it: find the tool or button for a piazza's level; nudge_piazza in plot_field.gd is behind it), with every kind of well and piazza there is (first well, second well, drawn-shape piazza, one made bigger), also lower it, also after a save and a load, and look at pictures. Report what you find either way, with the numbers (the well's height against the piazza's). If the well stays at the old height, is buried or hidden, make it stand on the new level and keep its place walkable; look at what else stands on a piazza too (stalls, benches, trees, the statue or cross if there is one). If nothing is wrong, change nothing, and say so with the pictures that show it (state "done", title "The well stands on its piazza", last_commit = your last commit).
Report ids "G2" and "G3".`)

await run('Breakwater', 'breakwater head and land end (G4, G5)', `
YOUR CHUNKS, two versions:
**G4: the breakwater's rocks close round the sea end.** The rock armour leaves a hole at one corner of the head, where the dressed wall and the water show through. Find the breakwater's drawing code (it is also called breakwall in places). The rocks should wrap the whole head without a break, for walls drawn at any angle, with corners, either side out.
**G5: the breakwater's land end comes down to the ground.** Where it meets the shore it stands as a square step up from the ground, so nothing can get on to it. It should come down gradually to ground level, or to the quay's level where it joins a quay, so that people, mules and carts can walk and drive along it. Its walking height (PlotField.walk_y, see what G1 did) and the lane network (ways for people, mules, carts: since F1 there is one walking map, PlotField._hh_lanes() is where the ways of ramps and quays are added to it) need to know that slope, and carts need a gentle enough grade (the game's own rule for a cart road: find the number). Ground of any height at the land end: lower than the wall, higher than the wall, a quay, a lane that ends there. If the land end is too high or steep for a ramp, say in plain words why, or shorten the walkable part. What the wall does for the sea (calm water, sea ways, price) stays as it is.
Test with real clicks: draw a breakwater at Porto Vecchio from the shore and one from a quay, build it, and show that a person and a cart can get to its end and that their height follows the slope.
Report ids "G4" and "G5".`)

phase('Check')
const check = await agent(base + `
YOUR TASK: doubt and check what the helpers before you did on this branch, mend what is wrong (small, safe mends, each in its own commit that names the chunk), and say what is ready. What they report: ${JSON.stringify(done)}
For each chunk: read its diff with a critical eye (rules apart from drawing, numbers in data with an "about", nothing left behind, comments in plain words, no new Test tools switch, save and load in this version, new game clears it); run it in the game with real clicks in a way they did not (another place, another town of the late save, odd shapes: a very short quay, a curve that turns back on itself, a quay with a pier and a ramp on the bend, a breakwater from a curved quay; undo, take away, save and load); look at their pictures and at new ones of your own (Read tool). Run every rule test, the stories and the scripted game (bash tools/run/fresh_start.sh LOG; if it plays the new way by default by now, also --old) and see that it passes. Time a whole-town redraw and a frame on the late save, old and new taking turns.
Return: for each chunk ready or not and why; what you mended (shas); what still falls short; the final sha of the branch.`, { label: 'harbour: doubting check', phase: 'Check', effort: 'high', schema: {
  type: 'object',
  properties: {
    chunks: { type: 'array', items: { type: 'object', properties: { id: { type: 'string' }, ready: { type: 'boolean' }, why: { type: 'string' }, falls_short: { type: 'array', items: { type: 'string' } } }, required: ['id', 'ready', 'why'] } },
    mended: { type: 'array', items: { type: 'string' } }, tests: { type: 'string' }, scripted_game: { type: 'string' }, speed: { type: 'string' }, last_commit: { type: 'string' },
  },
  required: ['chunks', 'mended', 'tests', 'scripted_game', 'speed', 'last_commit'],
} })
return { done, check }
