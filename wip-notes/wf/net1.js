export const meta = {
  name: 'net-throwing',
  description: 'H2: the man in the gozzo throws a round net and hauls it in, polished. A builder makes and films a try, a fresh judge watches the film moment by moment against the list of what polished means, up to five tries, then a doubting check',
  phases: [
    { title: 'Try 1' }, { title: 'Try 2' }, { title: 'Try 3' }, { title: 'Try 4' }, { title: 'Try 5' },
    { title: 'Check', detail: 'switch, speed, pause, faster speeds, clip and pictures for the repo' },
  ],
}

const S = '/tmp/claude-0/s/327723596098/scratchpad'
const WT = '/home/user/wt/net'
const POINTS = [
  'hands: his hands really hold the net and the line in every moment they should, and the line runs from his hand to the net the whole time',
  'feet: they stay planted; no sliding, no sinking into the floor',
  'net: real folds and weight; it never goes through him, the child, the boat or the oars',
  'joins: no jumps; each part starts in the pose where the last one ended, also from rowing to standing and back to rowing',
  'boat: it rocks a little with his weight; the child sits low, keeps clear, watches the net and does not fish',
  'throw: hips and shoulders lead, the arms follow, the weight goes from one foot to the other; the net opens into a full circle in the air and lands edge first with a ring of small splashes, sinks, and leaves a ring of ripples',
  'haul: hand over hand, leaning back; the net comes up closed, heavy and dripping; he swings it over the side and shakes the fish into the crate, which is empty on the way out and fuller after each haul',
  'far: from about 150 m the circle of the net opening and the ring on the water can be seen',
  'neighbours: no two boats near each other throw at the same moment',
]

const BUILD = {
  type: 'object',
  properties: {
    done: { type: 'boolean' },
    commit: { type: 'string' },
    what: { type: 'string', description: 'what this try is and what changed since the last one, plainly' },
    films: { type: 'array', items: { type: 'object', properties: { file: { type: 'string' }, shows: { type: 'string' } }, required: ['file', 'shows'] }, description: 'mp4 films from the game: close, 40 m, usual height (about 150 m)' },
    rows: { type: 'array', items: { type: 'object', properties: { file: { type: 'string' }, shows: { type: 'string' } }, required: ['file', 'shows'] }, description: 'sheets of frames in rows with the second written on each: standing up, gathering, turning back and throwing (at least 8 a second there), the net in the air, landing, waiting, hauling, shaking out, sitting down; from two sides close; and the 40 m and 150 m views' },
    measured: { type: 'string', description: 'numbers: greatest distance of a hand from what it holds, of a foot from its place, net points inside a body or the hull, the jump at each join, memory, triangles, draw calls, frame time' },
    worst_fault: { type: 'string' },
    falls_short: { type: 'array', items: { type: 'string' } },
    picks: { type: 'array', items: { type: 'string' } },
  },
  required: ['done', 'commit', 'what', 'films', 'rows', 'measured', 'worst_fault', 'falls_short', 'picks'],
}

const JUDGE = {
  type: 'object',
  properties: {
    first_words: { type: 'string', description: 'in one or two sentences: what the man does in this film, as you see it' },
    points: { type: 'array', items: { type: 'object', properties: { point: { type: 'string', description: 'the word before the colon' }, passes: { type: 'boolean' }, why: { type: 'string', description: 'what you saw, and at which second' } }, required: ['point', 'passes', 'why'] } },
    natural: { type: 'integer', description: '0 to 10: how natural the whole movement looks' },
    faults: { type: 'array', items: { type: 'object', properties: { what: { type: 'string' }, when: { type: 'string', description: 'which seconds, which view' }, how_much: { type: 'string', enum: ['big', 'middle', 'small'] }, idea: { type: 'string' } }, required: ['what', 'when', 'how_much'] } },
    good: { type: 'array', items: { type: 'string' } },
  },
  required: ['first_words', 'points', 'natural', 'faults', 'good'],
}

const api = (args && args.api) || 'read ' + S + '/gozzo/NOTES.md'

const builderPrompt = (n, last, judged) => `You are making a fisherman throw a round net from his small boat and haul it in, for a Godot 4.7.2 city builder. This is try ${n} of at most 5. **The owner wants a polished version, not a first go: take the time it needs.**

FIRST read ${S}/ENV.md (how to work on this machine: rules you must keep). Your checkout is ${WT} (branch wt-net); your scratch folder is ${S}/net; your save folder is ${S}/xdg-net (export XDG_DATA_HOME; it holds a late town as slot "late"). Read chunks H1 and H2 in ${WT}/claude/plots-checks-and-cliffs-plan.md word for word, and the plan's rules. ${n > 1 ? `Then ${S}/net/NOTES.md: what the earlier tries made, measured and learned, and the commands.` : `The boat, the man, the child and the rowing stroke are in the checkout (chunk H1); how to use them: ${api}
Notes of their maker: ${S}/gozzo/NOTES.md and ${WT}/tools/kit/props/gozzo_new/README.md.`}

The tools for the figure: tools/kit/props/gozzo_new/ (people/pose.py poses the man and closes his hands round a handle; row.py is the stroke; gozzo.py the boat's shape, seats and floor) and tools/kit/people/new/ (README.md: how the man was made; body.py, man_build.py, xpbd.c, a small cloth solver, xp.py). Their paths are those of another workspace (/home/claude/w, /home/claude/g): set up the same under ${S}/net/. Python packages come through pip (anny 0.6.2 for the body, bpy 5.3.1 for Blender, scipy, opencv-python-headless; see /root/.ccr/README.md if pip fails); gcc is here. Put them in a virtual environment under ${S}/net/.

What has to happen is in H2, points 1 to 8, about 30 seconds at normal speed; what polished means is this list. Check EVERY one on EVERY try, in numbers where numbers can say it:
${POINTS.map(p => '- ' + p).join('\n')}

How (a suggestion, yours to better): make the movement beforehand and let the graphics card play it, not the processor (the owner's processor is an old i7-3770, his card a GTX 1050 Ti with 4 GB). Pose the man in key moments, move between them with weight and timing, simulate the net as cloth with lead weights round its edge (and his clothes, as for the stroke), and store the result as moments that a shader blends (as people.gdshader does for the walkers) or as pictures of positions; more moments for the throw than for the wait. Splashes, ripples and drips can be made in the shader or with a few quads. Only boats near the camera play it in full; far off, a light version (the net as a disc of cord that opens, the ring on the water). Count the memory it takes.

Time: about 60 seconds of fishing gives two throws at normal speed. At faster game speeds he never moves faster than still looks natural: fewer throws, ended cleanly; a boat never leaves with its net in the water. On pause everything stops, the net in the air too. Neighbours do not throw at the same moment (seeded from the boat's place). The night anchovy boats do the same by their lamp. **Drawing only**: the catch, the trips and every rule stay as they are. All numbers in data with an "about" text in plain words. The switch: Test tools "Net throwing", start flags --net and --nonet.

${last ? `The last try (${last.commit}): ${last.what}
Its builder's own worst fault: ${last.worst_fault}; falls short: ${JSON.stringify(last.falls_short)}; measured: ${last.measured}
A fresh judge who only saw the film said: "${judged ? judged.first_words : 'no verdict'}"; natural ${judged ? judged.natural : '?'} of 10; points: ${JSON.stringify(judged ? judged.points : [])}; good: ${JSON.stringify(judged ? judged.good : [])}; faults: ${JSON.stringify(judged ? judged.faults : [])}. Mend the worst first and keep what is good.` : 'Begin with the body: get the whole movement right on a bare figure with a simple net, filmed quickly at low size, before you spend time on cloth, water and polish. Then the net. Then the water, the crate, the boat rocking and the child. Then the game.'}

**Look at it as a film, not as single pictures.** For each try film it in the game (PC renderer, a small new town through ${S}/pl.sh is enough; --fixed-fps with one picture a frame; 960x540 is enough for the judge) from close, from 40 m and from the owner's usual height (about 150 m); make mp4 files with ffmpeg; lay the movement out moment by moment in rows with the second written on each frame; look at them yourself, write down the worst fault, mend that first, and film again before you hand the try over.

Commit often on wt-net (never push). Keep ${S}/net/NOTES.md up to date: what is done, half done, next, commands. Your final text is data for the lead, not a message to a person.`

const judgePrompt = (b) => `Watch a short film from a computer game and say honestly how natural it looks: a man in a small rowing boat, with a child aboard, throws a round fishing net and hauls it in. You do not know how it was made and need not; do not read code or notes. You can only see still pictures, so work through the rows of frames, and cut more frames out of the films yourself where you need them (ffmpeg -ss ... -vf fps=12,scale=...,tile=...; write into ${S}/net/look/).

The films: ${b.films.map(p => `\n- ${p.file} (${p.shows})`).join('')}
Rows of frames: ${b.rows.map(p => `\n- ${p.file} (${p.shows})`).join('')}

For each of these points say whether it passes, and why, with the second at which you saw it. A point passes only if you would show it to the game's owner without excuse:
${POINTS.map(p => '- ' + p).join('\n')}

Then name the faults that matter most, biggest first, each with the seconds and the view, and an idea if you have one. Look for: hands beside the net or the line instead of on it, a line that ends in the air, feet that slide, a stiff body, arms that move before the hips, a net that looks like a flat disc, a plate or a rag, a net that jumps in size, passes through him or the boat, pops in or out; splashes at the wrong moment; a jump where one part ends and the next begins. Be strict but fair: it is a game figure about 40 pixels high most of the time, but the owner will look at it close up.`

let last = null, judged = null, passed = false
let n = 0
const story = []
while (n < 5 && !passed) {
  n++
  phase('Try ' + n)
  const b = await agent(builderPrompt(n, last, judged), { label: 'net: build try ' + n, phase: 'Try ' + n, schema: BUILD, effort: 'high' })
  if (!b) { log('Try ' + n + ': the builder did not come back'); story.push({ n, builder: null }); continue }
  log('Try ' + n + ': ' + b.what.slice(0, 160))
  const j = await agent(judgePrompt(b), { label: 'net: fresh look ' + n, phase: 'Try ' + n, schema: JUDGE, effort: 'high' })
  story.push({ n, built: b, judged: j })
  last = b; judged = j
  if (j) log('Fresh look ' + n + ': ' + j.points.filter(p => p.passes).length + ' of ' + j.points.length + ' points pass, natural ' + j.natural + '/10')
  passed = !!(j && j.points.length >= POINTS.length && j.points.every(p => p.passes) && !j.faults.some(f => f.how_much === 'big'))
}

phase('Check')
const check = await agent(`Check and finish chunk H2 (throwing the net) of a Godot 4.7.2 city builder. Read ${S}/ENV.md first (rules for this machine), chunks H1 and H2 in ${WT}/claude/plots-checks-and-cliffs-plan.md, then ${S}/net/NOTES.md. The work is on branch wt-net in ${WT}. Save folder ${S}/xdg-net, slot "late" is a late town of three islands.
${passed ? 'A fresh judge passed every point: the switch "Net throwing" is ON by default.' : 'After its tries the fresh judge still found faults (' + JSON.stringify(judged ? judged.points.filter(p => !p.passes) : []) + '): so, as the plan says, the boats rest their oars as in H1 by default and the net is behind the switch Test tools "Net throwing", OFF; --net turns it on.'}

You did not build this: check it as somebody who doubts it, and mend what you find (small, safe mends; commit them on wt-net).
1. The switch and both flags; with it off the game is exactly as in H1.
2. Pause at several moments (standing, throwing, net in the air, hauling): everything stops, and goes on without a jump. Faster game speeds: natural pace, fewer throws, no boat leaves with its net in the water, no jump when a boat has to leave. Saving and loading in the middle of a throw. A new town after an old one (tests/qa/new_game.gd). A boat taken away while it fishes.
3. Drawing only: the scripted game (tools/run/fresh_start.sh) gives the same words with the net on and off.
4. Speed on the late save with its boats out fishing, in the PC renderer, on and off taking turns (at least four turns each, through ${S}/pc.sh): frame time, draw calls, triangles, memory. If a frame is more than 5% longer, make it cheaper and measure again.
5. All rule tests (J=2), a parse check of every changed script, the log of a PC-renderer run without shader errors, and a small rule test of its own (parts join, hands hold, neighbours apart, never a net in the water when a boat leaves).
6. For the repo: the clip docs/progress/plots-checks-cliffs/H2-net.mp4 (close, then 40 m, then the usual height; under 8 MB) and docs/progress/plots-checks-cliffs/h2-net-moments.jpg (the throw moment by moment in rows, plain headings, under 900 KB).
7. A short text for the version notes in ${S}/net/README-section.md: what it does, the switch, numbers, what was checked, what still falls short, in plain words.
Commit. Return data for the lead.`, { label: 'net: check and finish', phase: 'Check', effort: 'high', schema: {
  type: 'object',
  properties: { ready: { type: 'boolean' }, on_by_default: { type: 'boolean' }, commit: { type: 'string' }, speed: { type: 'string' }, mended: { type: 'array', items: { type: 'string' } }, falls_short: { type: 'array', items: { type: 'string' } }, tests: { type: 'string' }, picks: { type: 'array', items: { type: 'string' } }, pictures: { type: 'array', items: { type: 'string' } } },
  required: ['ready', 'on_by_default', 'commit', 'speed', 'mended', 'falls_short', 'tests'],
} })
return { passed, tries: story.map(s => ({ n: s.n, commit: s.built && s.built.commit, what: s.built && s.built.what, worst: s.built && s.built.worst_fault, judged: s.judged })), check }
