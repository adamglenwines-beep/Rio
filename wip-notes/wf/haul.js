export const meta = {
  name: 'p2-pull-the-gozzo-up',
  description: 'P2: the man and the child pull the gozzo up the beach in short heaves over rollers, and up a boat ramp with a rope and a hand winch, instead of it gliding up by itself. A builder makes and films it, a fresh judge watches the film moment by moment, up to five tries',
  phases: [
    { title: 'Build', detail: 'the movement, the figures, the boat that moves only while they heave' },
    { title: 'Judge', detail: 'fresh eyes: hands, feet, rope, rocks, nobody vanishing' },
  ],
}
const S = '/tmp/claude-0/s/327723596098/scratchpad'
const WT = '/home/user/wt/haul'
const PLAN = '/home/user/Rio/claude/plots-checks-and-cliffs-plan.md'
const OUT = {
  type: 'object',
  properties: {
    ready: { type: 'boolean' }, commit: { type: 'string' }, what: { type: 'string', description: 'what was built, plainly' },
    points: { type: 'array', items: { type: 'object', properties: { point: { type: 'string' }, state: { type: 'string', enum: ['good', 'nearly', 'no'] }, why: { type: 'string' } }, required: ['point', 'state', 'why'] }, description: 'every point of P2 in the plan' },
    count: { type: 'string', description: 'over a day on the late save: boats moving on land with nobody at them, people in two places, crews vanishing, hulls through rocks; the fish against before' },
    seconds: { type: 'string', description: 'how long each of the four movements takes at normal speed, and what happens at the faster ones' },
    speed: { type: 'string' }, tests: { type: 'string' }, how: { type: 'string', description: 'files, functions, numbers in data, commands for films' },
    films: { type: 'array', items: { type: 'string' } }, falls_short: { type: 'array', items: { type: 'string' } }, picks: { type: 'array', items: { type: 'string' } },
  },
  required: ['ready', 'commit', 'what', 'points', 'count', 'seconds', 'speed', 'tests', 'how', 'films', 'falls_short', 'picks'],
}
const V = {
  type: 'object',
  properties: {
    pass: { type: 'boolean', description: 'true only if every point of P2 is met well enough that Adam would nod' },
    beach_good: { type: 'boolean' }, ramp_good: { type: 'boolean' }, winch_good: { type: 'boolean' },
    percent: { type: 'integer', description: 'how close to the ideal, 0 to 100, honestly' },
    faults: { type: 'array', items: { type: 'object', properties: { fault: { type: 'string' }, when: { type: 'string', description: 'film and second' }, size: { type: 'string', enum: ['big', 'middle', 'small'] }, mend: { type: 'string' } }, required: ['fault', 'when', 'size', 'mend'] } },
    words: { type: 'string', description: 'what the film looks like to somebody who has seen boats pulled up a beach' }, own_count: { type: 'string' },
  },
  required: ['pass', 'beach_good', 'ramp_good', 'winch_good', 'percent', 'faults', 'words', 'own_count'],
}
const KNOWN = `What is there already, and how the lead would go about it (better ideas welcome):
- **The way figures move in this game's boats** (chunks H1 and H2, by earlier helpers): the movement is made beforehand by scripts, tools/kit/props/gozzo_new/ (the boat, the rowing man and child) and tools/kit/props/gozzo_new/net/ (the man who throws the net: cast.py = the choreography, fig.py = the figure with its joints, poses.py, dress.py = clothes, check.py = hands, feet, through bodies, joins; look.py = quick film without the game; moments.py -> a file, tools/bake_net.gd -> net.res). In the game a texture says where every point of the figure is at each moment and the graphics card runs a smooth curve through them (scripts/net_show.gd, shaders/net_man.gdshader); the rules of when are in scripts/net_throw.gd, numbers in data/net.json. Read ${S}/net/NOTES.md and ${S}/gozzo/NOTES.md first; the workshop is ${S}/net (Python in ${S}/net/venv or ${S}/bpyenv). **Use that machinery; do not invent another.** That code is in your branch (if tools/kit/props/gozzo_new/net is missing, it is in /home/user/wt/net, branch wt-net).
- Who does what in a day: scripts/fishing_day.gd (each boat's own hours, so that it is home at the second its own fish lands), GozzoNew.sail / ashore (gozzo_new.gd), _sail_boats, _beach_boat and the "ramp" part with state "slide" in scripts/field/field_harbour.gd, the crew on foot afterwards (P1: they step out beside the boat and walk by the walking map; tests/qa/dry_feet.gd counts wet feet). tests/qa/fishing_day.gd counts a whole day (nobody in two places).
- **One plan that works with slopes:** make the movement on a flat ground beside a boat that moves along a straight line: s(t) for the boat, feet planted at fixed places, hands on the boat. In the game fit a plane to the beach (or the ramp) along the way the boat goes and turn boat, people and rollers together on to it, so that feet stand on it. The heave is a loop (the boat goes forward the same piece each time, say 0.6 to 0.9 m, and stands still between), repeated as often as the place needs; before it "climb out", after it "take the fish out and turn to go", each starting and ending in the loop's first pose. The morning is not the film backwards: they lean the other way and push.
- On the ramp: the winch is a small thing of wood (two posts, a drum, two crank handles) at the top of the ramp, at one side, so that the way stays free; the rope runs from the bow ring to the drum, always tight, and gets shorter as the boat comes; coils grow on the drum.
- The rocks: _beach_boat's way in must keep the whole hull clear of sea rocks (SeaRocks) and other boats, also while it turns. The sea's hole for the hull (hull_key/hull_skin) must go on as long as the boat floats.
- Rollers: three or four round logs, 1.2 m long; the hindmost comes free as the boat goes over it; simplest that looks right: they turn under the keel at the boat's speed, and lie beside the boat afterwards.`
const TASK = `Chunk P2 of a Godot 4.7.2 city builder on a Ligurian island ("Borgo"): **they pull the gozzo up the beach, instead of it gliding up by itself.** Read ${S}/ENV.md first (rules for this machine; the last part is the newest), then Part P in ${PLAN} word for word (P2 is yours, P1 is done or nearly), and look at /home/user/Rio/docs/mockups/boat-to-shore/2-now-glides-up-the-beach.jpg.
Checkout ${WT} (branch wt-haul), save folder export XDG_DATA_HOME=${S}/xdg-haul (slot "late"), scratch and NOTES.md ${S}/haul/.
${KNOWN}`

phase('Build')
let built = await agent(`${TASK}
Build it.
1. Look at how it is now (one short film of a beach and of a ramp, small pictures), and at the machinery. Write the plan of the four movements in NOTES.md: beach home, beach morning, ramp home, ramp morning; seconds for each part; 10 to 15 real seconds in all at normal speed.
2. Make the movement in the workshop (man and child, boat, rope, winch, rollers), with checks in numbers: hands within 3 cm of what they hold, feet still while planted and on the ground, nobody through the boat or each other, the rope joined at both ends, the boat still between heaves. Look at rows of pictures and be hard on yourself: weight thrown back while pulling, knees bent, arms straight under load, the head up between heaves.
3. Bring it into the game: numbers in data/haul.json with "about" lines, rules in a small script of their own with a rule test, drawing in another. Drawing only: the catch, the hours and the loads stay as they are; if there is no room before the first load leaves, bring the boat to the shore a little sooner. Quicker and simpler at the faster speeds, still while paused, one simple pose far off. Nobody appears or vanishes: the two who rowed pull, and the same two walk off with the fish.
4. Count over a day on the late save: no boat moving on land with nobody at it, nobody in two places, no crew vanishing between boat and store house, no hull through a rock, the same fish as before (tests/qa/fishing_day.gd, dry_feet.gd and a count of your own).
5. Films in the PC renderer, small (640x360 or 960x540, 12 pictures a second), many in one run: beach and ramp, morning and homecoming, from close and from Adam's usual height (~40 to 60 m), rows of pictures of each beside them. In ${S}/haul/out/.
Commit often on wt-haul, never push. If something is missing from the branch because another chunk is not in yet, work on what does not need it. About three hours. Your final text is data for the lead.`, { label: 'P2: pull it up', phase: 'Build', schema: OUT, effort: 'high' })
if (!built) return { built }
log('First: ' + built.what.slice(0, 200))

let v = null
let best = null
for (let t = 1; t <= 5; t++) {
  phase('Judge')
  v = await agent(`You are a fresh judge of a movement in a Godot 4.7.2 city builder: a man and a child pull their rowing boat (a gozzo) up the beach, and up a boat ramp with a rope and a hand winch. Read ${S}/ENV.md (rules for this machine), P2 in ${PLAN} word for word, and look at the owner's picture of how it was (/home/user/Rio/docs/mockups/boat-to-shore/2-now-glides-up-the-beach.jpg). Checkout ${WT}, save folder ${S}/xdg-haul, films in ${S}/haul/out/. You change nothing; scratch ${S}/haul/judge${t}/.
The builder says: ${JSON.stringify(built).slice(0, 6000)}
1. Watch each film as rows of pictures (every 0.25 to 0.5 s; make your own rows from the films, large enough to see hands and feet), and film one moment yourself from an angle that the builder did not choose.
2. Go through every point of P2: climbing out, heaves with the boat still between them, hands on boat, rope or handle, feet planted and on the ground, leaning, rollers, the rope tight and joined at both ends, the winch out of the way, the turn clear of rocks by the whole hull, nobody vanishing or appearing up to the walk to the store house, the morning, the faster speeds, the pause, far off.
3. Count one thing yourself that the builder claims.
Say what a person who has seen this done on a beach would find wrong, worst first, with a mend for each. Pass only if Adam would nod.
${t > 1 ? 'Try ' + t + '. The last judge\'s faults: ' + JSON.stringify(best && best.faults).slice(0, 3000) : ''}
Your final text is data for the lead.`, { label: 'judge P2, try ' + t, phase: 'Judge', schema: V, effort: 'high' })
  if (!v) break
  best = v
  log('Try ' + t + ': ' + v.percent + '%, ' + (v.pass ? 'good' : 'not yet') + ', faults ' + v.faults.length)
  if (v.pass) break
  if (t === 5) break
  phase('Build')
  const m = await agent(`${TASK}
A first go is in; notes: ${S}/haul/NOTES.md. How it stands: ${JSON.stringify(built).slice(0, 4500)}
A fresh judge says (${v.percent}% of the ideal): ${v.words.slice(0, 1200)}
Faults, worst first: ${JSON.stringify(v.faults)}
This is try ${t + 1} of five. Mend the worst first; if the same fault comes back a second time, change the way it is made, not only its numbers.${t >= 3 ? ' If the winch will not come good, let them pull the boat up the ramp by the rope, as the plan allows, and say so.' : ''} Film again, count again, commit. Your final text is data for the lead.`, { label: 'P2, try ' + (t + 1), phase: 'Build', schema: OUT, effort: 'high' })
  if (m) built = m
}
return { built, judge: v }
