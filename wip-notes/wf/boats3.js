export const meta = {
  name: 'big-boats-t3',
  description: 'T3: the big boats work. The tartana fishes under sail with its net from two poles, the leudo loads and unloads with its own mast, and crews are aboard. Three makers, a fresh judge with films, up to four tries, then a check that the rules and the speed are as they were',
  phases: [
    { title: 'Build', detail: 'the net, the hoist, who is aboard' },
    { title: 'Watch', detail: 'a fresh judge watches the films moment by moment, up to four tries' },
    { title: 'Check', detail: 'the same fish, nobody in two places, speed, clips for the repo' },
  ],
}

const S = '/tmp/claude-0/s/327723596098/scratchpad'
const WT = '/home/user/wt/work'
const PLAN = '/home/user/Rio/claude/plots-checks-and-cliffs-plan.md'

const COMMON = `Chunk T3 of a Godot 4.7.2 city builder on a Ligurian island ("Borgo"): the new tartana and leudo WORK. T1 (the boats) and T2 (they sail) are done or in their last mends; H2 (a man in the small boat throws a round net) too.
READ FIRST: ${S}/ENV.md (how to work on this machine: rules you must keep), then **Part T in ${PLAN} word for word** (T3 is this chunk), then the notes of those who made what you build on: ${S}/sails/NOTES.md and scripts/sailing.gd with its drawing (T2: wind, lean, the two men), ${S}/boats/NOTES-crew.md and tools/kit/props/big_boats/crew/README.md (the men and their movements: how they are made, blended and drawn), ${S}/boats/NOTES-shipwright.md (where everything stands on the boats: data/big_boats.json "rig"), and for fishing, people and carrying: scripts/fish_trips.gd, fishing_day.gd, gozzo_new.gd, scripts/net_throw.gd and net_show.gd (H2), tests/gozzo_test.gd, tests/qa/fishing_day.gd.
THE CHECKOUT is ${WT} (branch wt-work, from T2's branch wt-sails; small mends may still arrive there: \`git merge wt-sails\` before you hand in). Several helpers share it: commit only your own paths (\`git commit -m ... -- <paths>\`), keep to files of your own where you can, and leave wishes for each other in ${S}/work/ASK.md. Save folder: export XDG_DATA_HOME=${S}/xdg-work (slot "late" = a late town of three islands with a leudo route). Scratch and notes: ${S}/work/. Commit at least every half hour, never push. One heavy job at a time; films in the PC renderer through ${S}/pl.sh (a small new town with a dock; \`--fixed-fps\`, 960x540 at 12 pictures a second is enough to judge a movement).
**Drawing only: the catch, the hours, the loads, the coin, the courses and speeds stay exactly as they are.** At faster game speeds nothing moves faster than looks natural: show a shorter piece of it, or none. On pause everything stops. Numbers in data/big_boats.json with "about" texts in plain words. Random choices are seeded from the boat's place.
Adam is not a developer and is away: never ask, decide, and list what you decided as "picks". Your final text is data for the lead.`

const PART = {
  type: 'object',
  properties: {
    done: { type: 'boolean' }, commit: { type: 'string' },
    what: { type: 'string', description: 'what stands now, plainly, with numbers' },
    how_to_use: { type: 'string', description: 'files, functions, numbers in data, commands for films and pictures' },
    films: { type: 'array', items: { type: 'string' } },
    checked: { type: 'string' },
    falls_short: { type: 'array', items: { type: 'string' } }, picks: { type: 'array', items: { type: 'string' } },
  },
  required: ['done', 'commit', 'what', 'how_to_use', 'films', 'checked', 'falls_short', 'picks'],
}

const NET = `YOU MAKE THE TARTANA'S FISHING, start to end about 60 seconds at normal speed, at its fishing place under sail:
the boat lies side-on to the wind; two poles go out, one over the bow, one over the stern; the net goes over the side and sinks, its lines run from the poles' ends into the water and stand tight, a curve of cork floats shows where it is; the wind on the sail pushes the boat slowly sideways, a few metres in all (clear of other boats, piers and the shore: ask the same room rules as H2's net_room and shorten or leave out the drift where there is none). Then the poles' lines come in, two men stand at the rail and haul the net in, hand over hand, water running off it, its heap growing on the deck; the bag comes over the rail, fish and now and then a tuna spill on the deck and jump, and the crates fill as the catch number does (the live catch says how much; an empty catch shows an empty net). Poles in, sail set for home.
The net is a real net: meshes one can see through, wet and dark, never a grey sheet, never through the hull. The fish may be H2's (net.res, live fish). The men's hands hold the net at every moment. It begins only if it can be ended before the boat turns for home (fishing_day().fishing(boat) gives the seconds), as H2 does.`
const HOIST = `YOU MAKE THE LEUDO'S CARGO HOIST: at a berth (pier, quay, dock; not on a beach: there the load is carried as now), while the boat loads or unloads: a rope from the leaning mast's head goes down through the big hatch, lifts a barrel, or a sling of sacks, stone or timber (whatever the load really is), swings it out over the pier or quay with a little sway, sets it down on the paving, comes back empty. One man at the rope hauls and lets go, one guides the load with his hands and steers it down. Loading is the same the other way round. The load on deck (_show_cargo) goes down or up as it does, and what stands on the pier too, without anything popping up in the air. A few lifts are enough (3 to 5), then the two rest. The rope is a rope (seen from 40 m, faded far off), it is always tight while something hangs on it, and it starts where the mast's block is. Nobody is hit by the load, nobody stands in the hatch. It also works for the trading ship if it is a leudo at its berth. Loads and hours stay those of the rules: when the rules say the boat is empty, the last lift is over (shorten the show rather than hold the boat).`
const CREW = `YOU MAKE WHO IS ABOARD, and the films' stage. 1. **The fishing tartana has two families aboard: two men and two children, and the ones who carry its catch ashore are the ones who were aboard** (Adam's rule for the gozzo, H1: read how fish_trips.gd and fishing_day.gd pair a boat with its house, its man and its child, and do the same for a tartana with its two houses; where a tartana has only one family or none, as many as there are). The children do not fish: they sit where they are not in the way (the ends of the hatch, the stern), look on, one may hold the tiller line while the men haul. Nobody is in two places, nobody walks through water or through the hull getting aboard, and they step off where the gozzo's crew does its way. The man at the tiller and the man at the ropes of T2 ARE these two men: while the net is worked the two of them haul and nobody steers.
2. **On routes, founding trips and outposts: two men on a tartana, three on a leudo and on the trading ship.** Only drawn, they belong to no family and take no work from the town. At a berth they do something quiet (sit on the hatch, lean on the rail, coil a rope) or are the men of the hoist; not all in the same pose, seeded from the boat. By night they are not on deck unless the boat sails.
3. Widen tests/qa/fishing_day.gd (or one beside it) so that it counts over whole days of the late save, with tartane in the town: every person of the town in one place only, the same fish at the same second as without drawing, who carries = who was aboard, no boat with a man too many or none under sail. A rule test of its own.
4. The stage for films: tests/qa/working.gd: a town with a fishing tartana and a leudo at a pier with each kind of load, films of the whole of each work, close (8 to 12 m) and from Adam's usual height (about 150 m), at normal speed; the net maker and the hoist maker use it too, so give them a first version quickly.`

phase('Build')
const made = await parallel([
  () => agent(`${COMMON}\n\n${NET}\n\nTwo others work beside you: one on the leudo's hoist, one on who is aboard (his file says which man is where; the bodies and their movements are drawn as T1's crew maker laid out). Watch your own films in rows of pictures and mend what looks wrong before you hand in. Rule tests you touch, a parse check, a PC-renderer run without shader errors.`, { label: "the tartana's net", phase: 'Build', schema: PART, effort: 'high' }),
  () => agent(`${COMMON}\n\n${HOIST}\n\nTwo others work beside you: one on the tartana's net, one on who is aboard (his file says which man is where; the bodies and their movements are drawn as T1's crew maker laid out). Watch your own films in rows of pictures and mend what looks wrong before you hand in. Rule tests you touch, a parse check, a PC-renderer run without shader errors.`, { label: "the leudo's hoist", phase: 'Build', schema: PART, effort: 'high' }),
  () => agent(`${COMMON}\n\n${CREW}\n\nTwo others work beside you: one on the tartana's net, one on the leudo's hoist; they need to know early which man is where and how to ask for him: settle that first, in a small file of its own, and tell them in ${S}/work/ASK.md. Rule tests you touch, the scripted game (his way it must end with \`b6e431e5e8c3fbc2e639d7dad8855342\`, houses \`2bde04a47f37ef44a3f0027436722583\`), a parse check, a PC-renderer run without shader errors.`, { label: 'who is aboard', phase: 'Build', schema: PART, effort: 'high' }),
])
const names = ["the tartana's net", "the leudo's hoist", 'who is aboard']
log(made.map((m, i) => names[i] + ': ' + (m ? (m.done ? 'in' : 'part done') : 'nothing')).join('; '))

const VERDICT = {
  type: 'object',
  properties: {
    net: { type: 'object', properties: { pass: { type: 'boolean' }, score: { type: 'number' }, seen: { type: 'string' } }, required: ['pass', 'score', 'seen'] },
    hoist: { type: 'object', properties: { pass: { type: 'boolean' }, score: { type: 'number' }, seen: { type: 'string' } }, required: ['pass', 'score', 'seen'] },
    crews: { type: 'object', properties: { pass: { type: 'boolean' }, score: { type: 'number' }, seen: { type: 'string' } }, required: ['pass', 'score', 'seen'] },
    faults: { type: 'array', items: { type: 'object', properties: { of: { type: 'string', enum: ['net', 'hoist', 'crews'] }, fault: { type: 'string' }, where: { type: 'string', description: 'film and second' }, size: { type: 'string', enum: ['big', 'middle', 'small'] }, mend: { type: 'string' } }, required: ['of', 'fault', 'where', 'size', 'mend'] } },
    films: { type: 'array', items: { type: 'string' } },
  },
  required: ['net', 'hoist', 'crews', 'faults', 'films'],
}

phase('Watch')
let last = null
let notes = made.map((m, i) => ({ part: names[i], how: m ? String(m.how_to_use).slice(0, 1800) : 'nothing handed in', short: m ? m.falls_short : [] }))
for (let t = 1; t <= 4; t++) {
  last = await agent(`You are a fresh, strict pair of eyes for chunk T3 of a city builder: a tartana that fishes under sail with a net from two poles, a leudo that unloads with its own mast, and the crews aboard. You did not make them. Read ${S}/ENV.md (rules for this machine) and chunk T3 in ${PLAN} word for word. Checkout ${WT} (branch wt-work); you change nothing in the game; scratch: ${S}/work/watch${t}/.
How to film: ${JSON.stringify(notes).slice(0, 6000)}
Make your own films in the PC renderer (${S}/pl.sh): the whole of the net and the whole of the unloading and loading (barrels, sacks or stone, timber), close and from Adam's usual height (about 150 m), at normal speed; half a minute at the fastest speed; pause in the middle. Lay them in rows of pictures (a picture every quarter second) and go through them moment by moment, full size where hands, ropes, net and cloth meet.
Judge each part by itself as Adam would, who said yes to the gozzo's rowing and to nothing that slides, floats, pops up, bends like rubber or passes through something else. The net: does one understand what they are doing, from close and from far? Does the net look like a wet net? Do the hands hold it? Does the bag come over the rail with weight? Do fish and crates agree with the number? The hoist: weight, sway, tight rope, hands, the load set down and not dropped into the paving, the deck load going down as it does. The crews: right number, right clothes, right places, quiet and not all alike, no children fishing, nobody standing in a sail, a hatch or the sea.
${t > 1 ? 'Try ' + t + ' of 4. The last look found: ' + JSON.stringify(last && last.faults).slice(0, 3500) : ''}
Your final text is data for the lead.`, { label: 'watch T3, try ' + t, phase: 'Watch', schema: VERDICT, effort: 'high' })
  if (!last) break
  log('Watch ' + t + ': net ' + last.net.score + (last.net.pass ? ' good' : '') + ', hoist ' + last.hoist.score + (last.hoist.pass ? ' good' : '') + ', crews ' + last.crews.score + (last.crews.pass ? ' good' : '') + '; faults ' + last.faults.length)
  const todo = last.faults.filter(f => f.size !== 'small')
  if (last.net.pass && last.hoist.pass && last.crews.pass && !todo.length) break
  if (t === 4) break
  const jobs = [['net', NET], ['hoist', HOIST], ['crews', CREW]].filter(j => last.faults.some(f => f.of === j[0] && (f.size !== 'small' || !last[j[0]].pass)))
  const m = await parallel(jobs.map(j => () => agent(`${COMMON}\n\nYour part: ${j[0]}. What it should be:\n${j[1]}\n\nIt stands, and a strict pair of eyes found in its films, worst first: ${JSON.stringify(last.faults.filter(f => f.of === j[0]))}. The films: ${JSON.stringify(last.films).slice(0, 1000)}. Look at them yourself first. How it is made: ${JSON.stringify(notes).slice(0, 4000)}
Mend all of them, the big ones for certain (try ${t + 1} of 4). Film the same moments again and look at them before you hand in; run the rule tests you touch. About an hour.`, { label: 'mend ' + j[0] + ', try ' + (t + 1), phase: 'Watch', schema: PART, effort: 'high' })))
  m.forEach((x, i) => { if (x) { const k = { net: 0, hoist: 1, crews: 2 }[jobs[i][0]]; notes[k] = { part: names[k], how: String(x.how_to_use).slice(0, 1800), short: x.falls_short } } })
}

phase('Check')
const check = await agent(`Check and finish chunk T3 (the big boats work) of a Godot 4.7.2 city builder. Read ${S}/ENV.md first (rules for this machine), Part T in ${PLAN} word for word, then ${S}/work/NOTES*.md. Checkout ${WT} (branch wt-work); merge wt-sails and the local godot-v1 into it first if they have moved (import and parse again). Save folder ${S}/xdg-work, slot "late". You did not build this: check it as somebody who doubts it, and mend with small, safe commits.
The last look at the films said: ${JSON.stringify(last && { net: last.net, hoist: last.hoist, crews: last.crews, faults: last.faults }).slice(0, 6000)}
**What is not good after four tries is switched off by default and left behind its own switch (Test tools and a start flag: "Tartana's net" --notartananet, "Leudo's hoist" --nohoist), so that Adam can look at it; the crews stay if they are good.** Give the net, the hoist and the crews such a switch each in any case.
1. Read the diff (git diff wt-sails wt-work) for mistakes: a boat or its dock binned in the middle of the work; saved and loaded in the middle; a new town after an old one (tests/qa/new_game.gd); island view; follow camera; --oldbigboats; live fish, real carrying and new time on and off; a tartana with one family.
2. **Nothing in the rules has moved**: all rule tests (J=2), the scripted game his way with the same two words, the picture check on the late save (${S}/room.sh 3600 bash tools/run/redraw_check.sh late), the day check with tartane in the town (nobody in two places, the same fish).
3. Speed, PC renderer, against wt-sails and against --oldbigboats, taking turns, at least four turns: the late save (${S}/pc.sh) and a small town with a tartana fishing and a leudo unloading near the camera (${S}/pl.sh): frame time, the script's share, draw calls. More than 5% longer: make it cheaper and measure again.
4. For the repo in docs/progress/plots-checks-cliffs/: clips t3-tartana-net.mp4 and t3-leudo-hoist.mp4 (the whole work, close, then from the usual height; 960x540, under 6 MB each) and two sheets t3-tartana-net.jpg, t3-leudo-hoist.jpg with rows of pictures (under 900 KB each, plain headings).
5. A short text for the version notes in ${S}/work/README-T3.md: what he sees, the switches, the numbers, the picks, what was checked, what still falls short, in plain words for somebody who is not a programmer.
Commit. Return data for the lead.`, { label: 'check T3', phase: 'Check', effort: 'high', schema: {
  type: 'object',
  properties: { ready: { type: 'boolean' }, net_on: { type: 'boolean' }, hoist_on: { type: 'boolean' }, crews_on: { type: 'boolean' }, commit: { type: 'string' }, speed: { type: 'string' }, tests: { type: 'string' }, mended: { type: 'array', items: { type: 'string' } }, falls_short: { type: 'array', items: { type: 'string' } }, picks: { type: 'array', items: { type: 'string' } }, pictures: { type: 'array', items: { type: 'string' } } },
  required: ['ready', 'net_on', 'hoist_on', 'crews_on', 'commit', 'speed', 'tests', 'mended', 'falls_short', 'picks', 'pictures'],
} })
return { made, watch: last, notes, check }
