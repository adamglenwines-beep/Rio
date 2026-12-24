export const meta = {
  name: 'new-gozzo-trips',
  description: 'H1, second half: the crew is aboard only on trips and never ashore at the same time, the boat rows at walking pace and comes home when its own fish lands. A builder, then a doubting check with speed and pictures',
  phases: [
    { title: 'Trips', detail: 'timing of the trips, crew ashore or aboard' },
    { title: 'Check', detail: 'a whole day watched, speed, pictures, tests' },
  ],
}

const S = '/tmp/claude-0/s/327723596098/scratchpad'
const WT = '/home/user/wt/gozzo2'

const BUILD = {
  type: 'object',
  properties: {
    done: { type: 'boolean' },
    commit: { type: 'string' },
    what: { type: 'string', description: 'what stands now, plainly, with the numbers (speeds, seconds, hours each boat leaves and comes home)' },
    measured_day: { type: 'string', description: 'over a whole day of the late save, every boat: when it leaves, how fast it rows, how long it fishes, when it is home, when its fish lands, when its crew steps ashore; how often anyone is in two places' },
    crossings: { type: 'string', description: 'moments a day in which two boats pass through each other: before and now' },
    tests: { type: 'string' },
    falls_short: { type: 'array', items: { type: 'string' } },
    picks: { type: 'array', items: { type: 'string' } },
  },
  required: ['done', 'commit', 'what', 'measured_day', 'crossings', 'tests', 'falls_short', 'picks'],
}

const api = (args && args.api) || ('read ' + S + '/gozzo/NOTES.md')

phase('Trips')
const built = await agent(`You are finishing chunk H1 of a Godot 4.7.2 city builder: the new fishing boat (a "gozzo") with a man and a child aboard. The boat, the crew and the rowing stroke are in; what is left is the SECOND HALF: when the boats sail and who is where.

FIRST read ${S}/ENV.md (how to work on this machine: rules you must keep). Your checkout is ${WT} (branch wt-gozzo2, which holds the newest version, the boat models and the chunk E3, "boats pass through each other less"); your scratch folder is ${S}/gozzo2; your save folder is ${S}/xdg-gozzo2 (export XDG_DATA_HOME; it holds a late town as slot "late"). Read chunks H1, H2 and E3 in ${WT}/claude/plots-checks-and-cliffs-plan.md word for word, and the plan's rules. How the boat's maker did it and what to call: ${api}

What to build:
1. **The crew is aboard only on a trip.** A boat at rest is empty with its oars laid inside. When it lands, the man and the child who carry the fish ashore are the ones who were aboard: never two of each, not for one frame. Look at live_fish.gd (_boat_leg: the fisher "p" and the child "c" of a house, or mules), live_view.gd (who is drawn carrying what), movers.gd and movers_view.gd (other trips of the same family: water, shopping, work), plot_field.gd _sail_boats. Where a house's fish is carried by its mules, or its people are seen on another errand at the time the boat is out, find the most sensible answer (the boat's crew counts as that house's man and child: they are not drawn ashore while their boat is out) and write it down as a pick. The clothes and size of the two who unload should match the two aboard as far as the present people allow.
2. **The boat rows at a walking pace**: about 1.4 m a second (in data) over the same distance as now, so 35 to 40 seconds each way at normal game speed, longer where its course has bends; it gathers way and slows down, it does not jump to full speed. Then about 60 seconds of fishing.
3. **Each boat comes home at the moment its own fish lands.** The rules land the fish house by house (live_fish.gd landings, "hour"; new_time landing from/to in data): read that hour for each boat and work backwards: home at that hour, starts home so many seconds earlier, fishes about 60 seconds before that, leaves so many seconds before that. If the morning is too short for a boat that lands early, it leaves at dawn and fishes less, never faster than the pace allows without looking odd (say what the limit is). **No change to the catch, the landing hours, who gets fish, or any other rule**: LiveFish.fishing_hours and aboard() (the number over a boat that goes up while it fishes) must agree with what is seen: each boat's own hours now. Real carrying on and off, live fish on and off, new time on and off: each must still work.
4. Night anchovy boats (F4: out from dusk to dawn with the lamp) row at the same pace, their crew aboard only while out; their timing otherwise as it is.
5. Boats on a ramp or drawn up on the beach: the slide down and the haul up stay; the crew steps aboard when it is afloat and is out when it is hauled.
6. Keep what E3 gained: count the moments a day in which two boats pass through each other, in the same way as E3's own check does (its test or QA script), before and after, late save; no more than before. Boats of one landing do not all leave or come in step.
7. Faster game speeds and pause: at the higher speeds the boat simply covers its way faster (the clock decides), and the stroke is held to a natural pace as the first half does it.
8. With --oldgozzo everything is as before this chunk: old boat, no crew, old timing.
9. All numbers in data with an "about" text in plain words; rules apart from drawing (the sums in a rules file with a test, the drawing reads them).
10. A rule test: over a whole day, minute by minute, no crew member is ashore while its boat is at sea, no boat is without its crew at sea, every boat is home when its fish lands (within a few seconds), none rows faster than the limit, and the catch of the day is the same to the last fish as without the change. Also the day played in the running game on the late save (headless QA script under godot/tests/qa/): the same, read from what is really drawn.

The drawing of nets and throwing (H2) is being made by another helper from the same boat models: leave room for it (one function that says for a boat: is it fishing, since when, until when), and do not start on it.

Heavy runs (late save, PC renderer) through ${S}/pc.sh; most of this can be measured headless. Commit often on wt-gozzo2 (never push). Keep ${S}/gozzo2/NOTES.md up to date: done, half done, next, commands. Your final text is data for the lead, not a message to a person.`, { label: 'gozzo: trips and crew', phase: 'Trips', schema: BUILD, effort: 'high' })

if (!built) return { built: null }
log('Trips: ' + built.what.slice(0, 180))

phase('Check')
const check = await agent(`Check and finish chunk H1 (the new fishing boat with its crew) of a Godot 4.7.2 city builder. Read ${S}/ENV.md first (rules for this machine), chunk H1 in ${WT}/claude/plots-checks-and-cliffs-plan.md word for word, then ${S}/gozzo2/NOTES.md and ${S}/gozzo/NOTES.md. The work is on branch wt-gozzo2 in ${WT}. Save folder ${S}/xdg-gozzo2, slot "late" is a late town of three islands.
The builder said: ${built.what}
A day as he measured it: ${built.measured_day}. Crossings: ${built.crossings}. Falls short: ${JSON.stringify(built.falls_short)}.

You did not build this: check it as somebody who doubts it, and mend what you find (small, safe mends; commit them on wt-gozzo2).
1. Read the diff against godot-v1 (git diff $(git merge-base wt-gozzo2 godot-v1) wt-gozzo2) for mistakes: a boat taken away while it is out, a house binned or upgraded while its man is at sea, a save made while boats are out and loaded again, a new town after an old one (tests/qa/new_game.gd), a boat whose house has no children, two boats of one house, live fish / real carrying / new time switched off in the middle of a day, the island view or the follow camera on a man who goes aboard.
2. Watch a whole day in the running game on the late save (headless is enough for the counting): nobody in two places, every boat home when its own fish lands.
3. The catch and every rule are the same: the scripted game (tools/run/fresh_start.sh) ends with the same words as before (his way: \`b6e431e5e8c3fbc2e639d7dad8855342\`, houses \`2bde04a47f37ef44a3f0027436722583\`, 104 days; its printed sums must be the same with and without --oldgozzo).
4. Speed on the late save with all its boats out, PC renderer, new against --oldgozzo taking turns, at least four turns each (${S}/pc.sh): frame time, draw calls, triangles, memory. If a frame is more than 5% longer, make it cheaper and measure again.
5. All rule tests (J=2), a parse check of every changed script, the log of a PC-renderer run without shader or script errors.
6. Pictures for the repo, before (--oldgozzo) and after from the same place and time, PC renderer, 1600x900: rowing close, from 40 m and from the owner's usual height (about 150 m), fishing, landing with the crew carrying the fish and the boat empty, moored, on the beach, a night boat. Two sheets in docs/progress/plots-checks-cliffs/: h1-new-gozzo.jpg (before | now, plain headings, under 900 KB) and, if it shows something the first does not, h1-landing.jpg. A clip h1-rowing.mp4 of a boat rowing out as filmed in the game (10 to 15 seconds, 960x540, under 3 MB) beside them.
7. A short text for the version notes in ${S}/gozzo2/README-section.md: what he sees, the switch, the numbers, the picks, what was checked, what still falls short, in plain words for somebody who is not a programmer.
Commit. Return data for the lead.`, { label: 'gozzo: check and finish', phase: 'Check', effort: 'high', schema: {
  type: 'object',
  properties: { ready: { type: 'boolean' }, commit: { type: 'string' }, speed: { type: 'string' }, mended: { type: 'array', items: { type: 'string' } }, falls_short: { type: 'array', items: { type: 'string' } }, tests: { type: 'string' }, picks: { type: 'array', items: { type: 'string' } }, pictures: { type: 'array', items: { type: 'string' } } },
  required: ['ready', 'commit', 'speed', 'mended', 'falls_short', 'tests', 'pictures'],
} })
return { built, check }
