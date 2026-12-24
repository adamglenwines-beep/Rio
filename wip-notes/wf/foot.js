export const meta = {
  name: 'p1-dry-feet',
  description: 'P1: crews step out on to the pier, dock, quay or ramp their boat is tied up beside, and nobody on any trip walks through the sea. One builder, then a fresh doubter with a count of his own and a clip from Porto Vecchio, up to three rounds',
  phases: [
    { title: 'Build', detail: 'piers and docks in the walking map, no way through deep water' },
    { title: 'Doubt', detail: 'an own count over a day on four islands, the clip, odd harbours' },
  ],
}
const S = '/tmp/claude-0/s/327723596098/scratchpad'
const WT = '/home/user/wt/foot'
const PLAN = '/home/user/Rio/claude/plots-checks-and-cliffs-plan.md'
const OUT = {
  type: 'object',
  properties: {
    ready: { type: 'boolean' }, commit: { type: 'string' },
    what: { type: 'string', description: 'what was changed, plainly' },
    places: { type: 'array', items: { type: 'object', properties: { place: { type: 'string' }, steps_out: { type: 'string', description: 'where the crew steps out and gets back in, and which way it goes' } }, required: ['place', 'steps_out'] }, description: 'every kind of place where a boat can stop (goes into the handoff)' },
    counts: { type: 'string', description: 'people in water deeper than the limit, through a rail, through the dockhouse, over a whole day of the late save on each island: before and now' },
    not_dry: { type: 'array', items: { type: 'string' }, description: 'places that have no dry way at all and were kept working' },
    hours: { type: 'string', description: 'what changed in walking and landing times, and in the scripted game day by day, with why' },
    speed: { type: 'string' }, tests: { type: 'string' }, how: { type: 'string', description: 'files, functions, numbers in data, commands for the count, the pictures and the clip' },
    falls_short: { type: 'array', items: { type: 'string' } }, picks: { type: 'array', items: { type: 'string' } }, pictures: { type: 'array', items: { type: 'string' } },
  },
  required: ['ready', 'commit', 'what', 'places', 'counts', 'not_dry', 'hours', 'speed', 'tests', 'how', 'falls_short', 'picks', 'pictures'],
}
const KNOWN = `What the lead read in the code (check it, it saves you the search):
- F1's one walking map: PlotField.walk_facts() / walk_map(), made of _hh_lanes() (plot_field.gd: lanes, ramps' ways from ramp_joins(), quays' ways quays().ways(q), breakwalls().lanes()), piazzas as open ground, and _walk_marks() = the one list of what makes it out of date (services are in it). Piers and docks are not in it. Everything that walks asks this map: Movers.route, track_way (field_daily.gd; its fallback is a straight line [a, b]), land_way_at (Haul.land_way), Households' reach and needs, gather, porters.
- Households._hooks_work(at, y): every lane point within cfg.effort.max_off_lane (30 m) is a candidate, straight to it; nothing asks what lies between. It is called thousands of times, side by side in threads (it may write nothing): so look for water cheaply (a kept map of depth, or only for the winner and then the next best, and only near the shore).
- Piers.line_of(s, ...), Piers.berth_spots, Piers.dist, harbours() (groups of docks and piers that hang together), a pier's "from": "shore" or another pier; a dockhouse service has "on": "pier" | "quay"; breakwalls and quays may carry berths too: go through what HarbourMaster (scripts/mooring.gd or near it) and moorings() can give: spot(key) = {how: deck | buoy | ramp | beach ..., land, foot, along, at}.
- _live_park (field_harbour.gd): a berth's trip = sp.along + eff(foot, drop); a buoy: from the house itself. The drawn walk and the counted walk must be the same way.
- PlotField.walk_y(p) gives the height under somebody's feet (lanes, stairs, quays, ramps, breakwalls): a deck's planks belong in it if they are not.
- Low walls of lanes leave gaps for ramps and quays: _lanes_open(), RampJoin, breakwalls' "land".
- H1's rule for who is aboard and who carries: fishing_day.gd, fish_trips.gd, gozzo_new.gd (ashore), tests/qa/fishing_day.gd (counts over a day; nobody in two places). tests/qa/one_map.gd and layer checks for the map.
- **Do not change how the goods' arrows look or where they start.**`

phase('Build')
let built = await agent(`You build chunk P1 of a Godot 4.7.2 city builder on a Ligurian island ("Borgo"): crews step out on to what they are tied up beside, and nobody walks through the sea. The owner, Adam, saw a crew leave the pier by its side and wade across the bay. Read ${S}/ENV.md first (rules for this machine; the last part is the newest), then Part P in ${PLAN} word for word, and look at /home/user/Rio/docs/mockups/boat-to-shore/1-now-red-wanted-green-MAIN.jpg (red = now, green = wanted).
Your checkout: ${WT} (branch wt-foot = v1.373 with all the old switches of S1 taken out; being imported now, log ${S}/foot/import.log: wait for "import 0"). Save folder: export XDG_DATA_HOME=${S}/xdg-foot (slot "late" = a late town of three islands; Porto Vecchio is on the home island). Scratch and NOTES.md: ${S}/foot/.
${KNOWN}
Do, in this order:
1. A headless count first, before you change anything: tests/qa/dry_feet.gd: on the late save, through a whole day in small steps, everybody on foot (every kind of walker, mules too) on all four islands: how deep is the water under the feet (over a deck or quay: dry), does the step go through a pier's rail, the dockhouse or the goods beside it; the worst places and who it was. That is the "before".
2. The ways over piers and docks in the walking map: along the deck from every berth to the foot on the shore, round the dockhouse and its goods, over branches and bends; the foot joins the nearest lane, piazza or quay by the beach. Its own small file, numbers in data with an "about".
3. The same rule for every place where a boat can stop: pier, dock, dockhouse, quay, breakwall if a boat may lie there, boat ramp, boatyard slip, beach, mooring buoy or anchor. They step out beside their own boat and get back in there.
4. No way through deep water, for anybody, on any trip: not in the hop to a lane, not in a fallback, not over open ground. Up to 0.4 m at a beach is fine (a number in data). Nothing may be cut off from a drop-off, a well or a shop that it reaches today: where there is no dry way at all it goes on working as now and is written to a list.
5. A gap in a lane's low wall where the way from a pier's foot crosses it.
6. Counted walk = drawn walk (_live_park, porters, water carriers). The same fish must reach the same places; hours may move by minutes. Say what changed.
7. A rule test for each kind of place. Then the count again: nobody deeper than the limit, nobody through a rail or the dockhouse.
8. Speed: old and new taking turns: making the walking map, a whole-town redraw, a day's step. Nothing longer by more than 5%.
9. Pictures and a short clip (PC renderer; ${S}/pc.sh; many views in one run) from Porto Vecchio: a pier crew and a ramp crew from boat to store house and back. For the repo in docs/progress/plots-checks-cliffs/: p1-from-the-boat.jpg (before | now, plain headings, under 700 KB) and p1-from-the-boat.mp4 (under 4 MB, 960x540). The way drawn as a thin line on one map-like picture from above, before and now, says most.
At the end once: all rule tests, the scripted game (it may end with other words now: explain), a parse check of each changed script.
Commit often on wt-foot, never push. About two and a half hours. Your final text is data for the lead.`, { label: 'P1: dry feet', phase: 'Build', schema: OUT, effort: 'high' })
if (!built) return { built }
log('Built: ' + built.counts.slice(0, 200))

phase('Doubt')
const V = {
  type: 'object',
  properties: {
    pass: { type: 'boolean' }, count: { type: 'string', description: 'your own count, by island and kind of walker' },
    faults: { type: 'array', items: { type: 'object', properties: { fault: { type: 'string' }, where: { type: 'string' }, size: { type: 'string', enum: ['big', 'middle', 'small'] }, mend: { type: 'string' } }, required: ['fault', 'where', 'size', 'mend'] } },
    looked_at: { type: 'string' }, pictures: { type: 'array', items: { type: 'string' } },
  },
  required: ['pass', 'count', 'faults', 'looked_at', 'pictures'],
}
let v = null
for (let t = 1; t <= 3; t++) {
  v = await agent(`You check chunk P1 of a Godot 4.7.2 city builder as somebody who doubts it: crews step out on to the pier, dock, quay or ramp beside their boat, and nobody walks through the sea. Read ${S}/ENV.md (rules for this machine; the last part is the newest), Part P (P1) in ${PLAN} word for word, and the picture in /home/user/Rio/docs/mockups/boat-to-shore/. Checkout ${WT} (branch wt-foot); save folder ${S}/xdg-foot, slot "late". You change nothing in the game; scratch: ${S}/foot/doubt${t}/.
The builder says: ${JSON.stringify(built).slice(0, 7000)}
1. Read the diff (git diff s1-rest wt-foot) for mistakes: a pier, dock or dockhouse built, moved or binned while somebody is on his way; two piers joined; a pier with no lane near; a dock without a dockhouse; a new town after an old one; saving and loading in the middle of a walk; the map made again and again (speed); threads that write.
2. **Count for yourself, your own way**, over a whole day of the late save on all four islands, and in a small harbour that you build for it with one of each: pier with a branch, pier with a bend, dock with dockhouse and goods, curved quay, breakwall, ramp, boatyard, beach, buoy. Everybody on foot: depth, rails, dockhouse; the drawn walk against the counted one; the same fish at the same places as in s1-rest.
3. Follow one crew of each kind from boat to drop-off and back, as rows of points on a picture from above, and look at the clip: is it what the green line of the owner's picture asks for? Do they leave beside their own boat? Do they turn natural corners, not zigzag? Do their feet stand on the planks?
4. Houses, wells, shops and drop-offs: does anything reach less than before? What did the scripted game change, and is the explanation right?
${t > 1 ? 'Round ' + t + '. Last round\'s faults: ' + JSON.stringify(v && v.faults).slice(0, 3500) : ''}
Your final text is data for the lead.`, { label: 'doubt P1, round ' + t, phase: 'Doubt', schema: V, effort: 'high' })
  if (!v) break
  log('Doubt ' + t + ': ' + (v.pass ? 'good' : 'not yet') + ', faults ' + v.faults.length)
  const todo = v.faults.filter(f => f.size !== 'small')
  if (v.pass && !todo.length) break
  if (t === 3) break
  const m = await agent(`Mend what a doubting look found in chunk P1 of a Godot 4.7.2 city builder. Read ${S}/ENV.md, Part P in ${PLAN}, ${S}/foot/NOTES.md. Checkout ${WT} (branch wt-foot), save folder ${S}/xdg-foot.
${KNOWN}
How it stands: ${JSON.stringify(built).slice(0, 5000)}
Found, worst first: ${JSON.stringify(v.faults)}
Mend them, count again with tests/qa/dry_feet.gd, run the rule tests that concern it, renew the pictures and the clip if they changed, commit. Your final text is data for the lead.`, { label: 'mend P1, round ' + t, phase: 'Build', schema: OUT, effort: 'high' })
  if (m) built = m
}
return { built, doubt: v }
