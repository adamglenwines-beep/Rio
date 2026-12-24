export const meta = {
  name: 'big-boats-t2',
  description: 'T2: the new tartana and leudo sail. Sails go up and come down, hold one wind, swing over, the boat leans, a man steers and another handles the ropes; a wake behind them with its own switch. Built, filmed, judged by fresh eyes up to three times, then checked by somebody who doubts it',
  phases: [
    { title: 'Build', detail: 'wind, sail, leaning and crew; and the wake' },
    { title: 'Watch', detail: 'a fresh judge watches the films moment by moment, up to three rounds' },
    { title: 'Check', detail: 'nothing in the rules has moved, speed, films for the repo' },
  ],
}

const S = '/tmp/claude-0/s/327723596098/scratchpad'
const WT = '/home/user/wt/sails'
const PLAN = '/home/user/Rio/claude/plots-checks-and-cliffs-plan.md'

const COMMON = `Chunk T2 of a Godot 4.7.2 city builder on a Ligurian island ("Borgo"): the new tartana and leudo SAIL. T1 (the new boats themselves) is done or in its last mends.
READ FIRST: ${S}/ENV.md (how to work on this machine: rules you must keep), then **Part T in ${PLAN} word for word** (T2 is this chunk; read T3 to leave room for it), then the notes of T1's makers: ${S}/boats/NOTES-rigger.md (the sail's shader and its numbers, the class that draws the boats, the picture script), ${S}/boats/NOTES-shipwright.md, tools/kit/props/big_boats/README.md and crew/README.md (the men and their movements: how to blend, how long each loop is, where hands and feet belong).
THE CHECKOUT is ${WT} (branch wt-sails, made from T1's branch wt-boats; small mends of T1 may still arrive there: \`git merge wt-boats\` before you hand in). Save folder: export XDG_DATA_HOME=${S}/xdg-sails (slot "late" = a late town of three islands with a leudo route). Scratch and notes: ${S}/sails/. Commit at least every half hour, never push. One heavy job at a time; films in the PC renderer through ${S}/pl.sh (a small new town with a dock; \`--fixed-fps\`, 960x540 at 12 pictures a second is enough to judge a movement; one long run that films several views is cheaper than several runs).
How the gozzo's rowing and trips are done is the pattern to follow: scripts/rowing.gd (rules, no drawing) and gozzo_new.gd (drawing), fish_trips.gd and fishing_day.gd, data/gozzo.json, tests/gozzo_test.gd, tests/qa/fishing_day.gd.
Adam is not a developer and is away: never ask, decide, and list what you decided as "picks". Your final text is data for the lead.`

const PART = {
  type: 'object',
  properties: {
    done: { type: 'boolean' }, commit: { type: 'string' },
    what: { type: 'string', description: 'what stands now, plainly, with numbers' },
    how_to_use: { type: 'string', description: 'files, functions, numbers in data, commands for films and pictures' },
    films: { type: 'array', items: { type: 'string' }, description: 'paths of clips and rows of pictures made with this version' },
    checked: { type: 'string' },
    falls_short: { type: 'array', items: { type: 'string' } }, picks: { type: 'array', items: { type: 'string' } },
  },
  required: ['done', 'commit', 'what', 'how_to_use', 'films', 'checked', 'falls_short', 'picks'],
}

phase('Build')
const [sail, wake] = await parallel([
  () => agent(`${COMMON}

YOU MAKE THE SAILING: wind, sail, leaning, rudder and the two men.
1. **Rules apart from drawing**: a file without any drawing (say scripts/sailing.gd) that, from a boat's own way (where it is, which way it heads, how fast it goes and turns, tied up / leaving / at sea / coming in, seconds since) and the one wind, says a few numbers: how far the yard is up, how far the sail is set, which side it lies on, how far the sheet is out, how full it is, how much it flutters, how far the boat leans, where the tiller stands, what each man does and how far he is in it. Numbers in data/big_boats.json with "about" texts in plain words. A rule test. It changes nothing and is asked by nothing but the drawing.
2. **One wind for the whole game**, in data, blowing the way the big waves run (T1's rigger wrote down where data/water.json has that), so that sea and sails agree.
3. **Leaving**: the sail is rolled up while the boat backs off its berth; then the long yard is hoisted and the sail opens. **Arriving**: it is gathered in before the berth. About 10 seconds each at normal speed, never in one jump. **Tied up means rolled up**: fishing tartane, route boats, founding boats, outposts, moored visitors AND the trading ship. A fishing tartana going out and home has its sail set like the others (T3 will add the fishing itself).
4. **At sea**: the sail lies on the side away from the wind, fills, breathes slowly, flutters along its free edge. When a turn takes the boat through the wind it goes slack, flaps and fills on the other side in about 4 seconds. Heading close to the wind it is pulled in tight and flutters; straight into the wind (the course does not care about the wind) it hangs slack or shakes. **It never fills backwards.** The jib does the same.
5. **The boat leans** a few degrees away from the wind, more when the sail is full, on top of riding the waves (Sea lifts and tips it already); never at a berth. The hole in the sea and the ropes stay right when it leans.
6. **The man at the tiller** sits by it; man, tiller and rudder turn together with the boat's own turns (the rudder's corners carry a tag for it). **The second man** hauls while the yard goes up and gathers the sail as it comes down, rests in between; his hands hold the rope, the rope's lower end is where his hands are. On which boats: every tartana and leudo at sea has these two aboard for now (who they are, and more men, is T3). Nobody aboard a boat that lies tied up with nothing going on (as the gozzo's rule).
7. At the faster game speeds nothing moves faster than looks natural: shorten it (skip part of the hoisting), do not speed it up; on pause everything stops. Turning the camera away and back, saving and loading at sea: the sail is as it must be at that moment, without a jump in sight.
8. Bent on the graphics card, not the processor: only a few numbers for each boat and frame. Boats far off or out of the picture cost next to nothing; the men are not drawn beyond some distance (data).
9. Written so that the sailing gozzo (gozzo_vela) can use the same sail later, but leave that boat as it is. With --oldbigboats everything is as it was before T1.
10. A QA script tests/qa/sailing.gd: films of each boat leaving, turning through the wind and arriving, close (8 to 12 m) and from Adam's usual height (about 150 m), at normal speed; --list: a whole day of the late save without a window: at every moment each boat's numbers, and faults (a boat tied up with its sail set, a jump of any number bigger than looks natural, a sail filled backwards, somebody aboard twice, leaning at a berth).
Watch your own films in rows of pictures and mend what looks wrong before you hand in. Rule tests you touch, the scripted game (his way it must end with \`b6e431e5e8c3fbc2e639d7dad8855342\`, houses \`2bde04a47f37ef44a3f0027436722583\`), a parse check, a PC-renderer run without shader errors.`, { label: 'the sailing', phase: 'Build', schema: PART, effort: 'high' }),

  () => agent(`${COMMON}

YOU MAKE THE WAKE, and only that, in files of your own (another helper works on the sails in the same checkout: commit only your own paths, \`git commit -m ... -- <paths>\`; ask for one line to be put in a shared file by leaving it in ${S}/sails/ASK.md if you cannot add it yourself with a small careful edit).
**A wake: one flat strip of foam behind a moving tartana or leudo, short and soft, riding the waves and fading as it slows.** With its own switch in Test tools ("Wakes", start flag \`--nowakes\`) and its numbers in data/big_boats.json, block "wake", with an "about". On by default only if it looks right.
Look first how the sea draws its foam and how things ride the swell (shaders/water.gdshader, scripts/sea.gd, ramp_wash.gdshader, data/water.json, the new gozzo's oars in the water), how high the waves are and how the hole for a hull is cut, so that the wake lies ON the water at every moment, neither under it nor hovering, begins at the boat's sides and stern, bends with its course, is widest and faintest at its end (some 15 to 25 m), brighter by day than by night, and dies away in a few seconds when the boat stops. A little white at the bow when it goes fast is welcome if it comes for free. It must also be right through the clear shallow water and beside a pier, and not cross land. Cheap: one draw for each boat near the camera, none beyond some distance, nothing on the processor but a handful of points a boat.
Try it with a tartana and a leudo moving at the speeds the game gives them (field_harbour.gd _sail_route_boats and the fishing tartane), films close and from about 150 m, at midday and at dusk. If it does not look right after two real tries, leave it switched off and say what is missing; a larger piece of work on the sea may replace it later.`, { label: 'the wake', phase: 'Build', schema: PART, effort: 'high' }),
])
if (!sail) return { sail, wake }
log('Sailing: ' + sail.what.slice(0, 180))

const VERDICT = {
  type: 'object',
  properties: {
    pass: { type: 'boolean', description: 'true only if every point is good enough that Adam would say yes' },
    score: { type: 'number' },
    points: { type: 'array', items: { type: 'object', properties: { point: { type: 'string' }, ok: { type: 'boolean' }, seen: { type: 'string' } }, required: ['point', 'ok', 'seen'] } },
    wake: { type: 'object', properties: { good: { type: 'boolean' }, seen: { type: 'string' } }, required: ['good', 'seen'] },
    faults: { type: 'array', items: { type: 'object', properties: { fault: { type: 'string' }, where: { type: 'string', description: 'film and second' }, size: { type: 'string', enum: ['big', 'middle', 'small'] }, mend: { type: 'string' } }, required: ['fault', 'where', 'size', 'mend'] } },
    films: { type: 'array', items: { type: 'string' } },
  },
  required: ['pass', 'score', 'points', 'wake', 'faults', 'films'],
}

phase('Watch')
let last = null
let mended = sail
for (let t = 1; t <= 3; t++) {
  last = await agent(`You are a fresh, strict pair of eyes for chunk T2 of a city builder: a tartana and a leudo that sail. You did not make it. Read ${S}/ENV.md (rules for this machine) and chunk T2 in ${PLAN} word for word. Checkout ${WT} (branch wt-sails); you change nothing in the game; scratch: ${S}/sails/watch${t}/.
How to film: ${JSON.stringify(mended.how_to_use).slice(0, 3000)}
Make your own films in the PC renderer (${S}/pl.sh): each boat leaving a berth, turning through the wind, arriving, close and from Adam's usual height (about 150 m), at normal speed; a minute at the fastest speed; pause in the middle of hoisting; the trading ship and an outpost boat tied up. Lay them in rows of pictures (a picture every quarter second) and go through them moment by moment, full size where hands, ropes and cloth meet.
Judge one by one: the yard goes up and the sail opens like cloth, about 10 seconds, no jump; it is gathered before the berth; nobody tied up with a set sail; sea and sail agree about the wind; the sail lies away from the wind, fills, breathes, flutters at its free edge, swings over in about 4 seconds, never fills backwards, never cuts through the mast, the yard, the men or the rail in a way one sees from 10 m; pulled in and fluttering close to the wind; the boat leans the right way, more when full, never at a berth, no water inside the hull and no gap round it when it leans; helmsman, tiller and rudder turn together and the right way for the turn; the second man's hands hold the rope and his work fits what the yard and the sail do; nobody slides, floats or stands in the deck; faster speeds and pause; from the usual height one still sees that it is a sailing boat under way. And the wake (${JSON.stringify(wake && { what: wake.what, falls_short: wake.falls_short }).slice(0, 1200)}): on the water, soft, right length, bends with the course, fades.
${t > 1 ? 'Round ' + t + '. The last round found: ' + JSON.stringify(last && last.faults).slice(0, 3500) + '. Mended: ' + JSON.stringify(mended.what).slice(0, 1500) : ''}
Your final text is data for the lead.`, { label: 'watch T2, round ' + t, phase: 'Watch', schema: VERDICT, effort: 'high' })
  if (!last) break
  log('Watch ' + t + ': ' + (last.pass ? 'good' : 'not yet') + ', ' + last.score + '; faults ' + last.faults.length + '; wake ' + (last.wake.good ? 'good' : 'not yet'))
  const todo = last.faults.filter(f => f.size !== 'small')
  if (last.pass && !todo.length) break
  if (t === 3) break
  const m = await agent(`${COMMON}

You mend what a strict pair of eyes found in the films of T2, worst first: ${JSON.stringify(last.faults)}. The films: ${JSON.stringify(last.films).slice(0, 1200)}. Look at them yourself first.
How it is made: ${JSON.stringify(mended.how_to_use).slice(0, 3500)}${wake ? ' The wake: ' + JSON.stringify(wake.how_to_use).slice(0, 1200) : ''}
Mend all of them, the big ones for certain${t === 2 ? '. The wake: this is its second and last try; if it is still not right, leave it switched off' : ''}. Film the same moments again and look at them before you hand in; run the rule tests you touch and tests/qa/sailing.gd --list on the late save. Keep the notes in ${S}/sails/NOTES.md. About an hour and a half.`, { label: 'mend T2, round ' + t, phase: 'Watch', schema: PART, effort: 'high' })
  if (m) mended = m
}

phase('Check')
const check = await agent(`Check and finish chunk T2 (the new tartana and leudo sail) of a Godot 4.7.2 city builder. Read ${S}/ENV.md first (rules for this machine), Part T in ${PLAN} word for word, then ${S}/sails/NOTES.md. Checkout ${WT} (branch wt-sails); merge wt-boats and the local godot-v1 into it first if they have moved (import and parse again). Save folder ${S}/xdg-sails, slot "late". You did not build this: check it as somebody who doubts it, and mend with small, safe commits.
The last look at the films said: ${JSON.stringify(last && { pass: last.pass, score: last.score, points: last.points, faults: last.faults, wake: last.wake }).slice(0, 5000)}
1. Read the diff (git diff wt-boats wt-sails) for mistakes: a boat taken away or its dock binned in the middle of hoisting; saved and loaded at sea; a new town after an old one (tests/qa/new_game.gd); island view; follow camera; --oldbigboats; live fish, real carrying and new time on and off; a founding boat that lands.
2. **Nothing in the rules has moved**: all rule tests (J=2), the scripted game his way with the same two words, the picture check on the late save (${S}/room.sh 3600 bash tools/run/redraw_check.sh late), tests/qa/sailing.gd --list over a whole day of the late save: 0 faults; tests/qa/fishing_day.gd as before.
3. Speed, PC renderer, against wt-boats' own state (T1) and against --oldbigboats, taking turns, at least four turns: the late save (${S}/pc.sh) and a small town with a tartana and a leudo at sea near the camera (${S}/pl.sh): frame time, the script's share, draw calls. More than 5% longer: make it cheaper and measure again.
4. For the repo in docs/progress/plots-checks-cliffs/: clips t2-tartana.mp4 and t2-leudo.mp4 (leaving, turning through the wind, arriving; close and from the usual height one after the other; 20 to 40 seconds, 960x540, under 5 MB each) and one sheet t2-sailing.jpg with rows of pictures (under 900 KB, plain headings).
5. A short text for the version notes in ${S}/sails/README-T2.md: what he sees, the switches, the numbers, the picks, what was checked, what still falls short, in plain words for somebody who is not a programmer. The wake is on by default only if the films say it is good.
Commit. Return data for the lead.`, { label: 'check T2', phase: 'Check', effort: 'high', schema: {
  type: 'object',
  properties: { ready: { type: 'boolean' }, wake_on: { type: 'boolean' }, commit: { type: 'string' }, speed: { type: 'string' }, tests: { type: 'string' }, mended: { type: 'array', items: { type: 'string' } }, falls_short: { type: 'array', items: { type: 'string' } }, picks: { type: 'array', items: { type: 'string' } }, pictures: { type: 'array', items: { type: 'string' } } },
  required: ['ready', 'wake_on', 'commit', 'speed', 'tests', 'mended', 'falls_short', 'picks', 'pictures'],
} })
return { sail, wake, watch: last, mended, check }
