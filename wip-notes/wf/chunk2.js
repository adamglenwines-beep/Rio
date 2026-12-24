export const meta = {
  name: 'one-chunk-by-file',
  description: 'One chunk of the plan (its number and title are in args): a builder makes it on a side branch, a fresh judge who has not seen the work checks it against the plan\'s own words with counts and pictures of his own, up to the plan\'s number of tries',
  phases: [
    { title: 'Build', detail: 'look first, measure before, build, measure after, pictures' },
    { title: 'Judge', detail: 'fresh eyes: the plan\'s words, own counts, own pictures' },
  ],
}
// args: { id, title, lane, from, kind: 'look' | 'speed' | 'play', rounds }; the rest of the brief stands in wf/args/<id>.json (known, build, judge, sheet)
const S = '/tmp/claude-0/s/327723596098/scratchpad'
const A = Object.assign({ wt: '/home/user/wt/' + args.lane, branch: 'wt-' + args.lane, xdg: S + '/xdg-' + args.lane, scratch: S + '/' + String(args.id).toLowerCase() }, args)
const FILE = S + '/wf/args/' + A.id + '.json'
const PLAN = '/home/user/Rio/claude/plots-checks-and-cliffs-plan.md'
const OUT = {
  type: 'object',
  properties: {
    ready: { type: 'boolean' }, commit: { type: 'string' },
    what: { type: 'string', description: 'what was built, plainly, for somebody who is not a developer' },
    sees: { type: 'string', description: 'what the player sees, clicks and reads, and where to look for it in the game; the exact words of a button or message' },
    numbers: { type: 'string', description: 'the measured numbers, before and after, with how they were measured' },
    speed: { type: 'string', description: 'old and new taking turns in the cloud (never called his PC\'s): a frame, a whole-town redraw, memory; what more or less work it does' },
    tests: { type: 'string' }, how: { type: 'string', description: 'files, functions, numbers in data, the switch, commands' },
    tries: { type: 'string', description: 'what was tried and thrown away, and why' },
    falls_short: { type: 'array', items: { type: 'string' } }, picks: { type: 'array', items: { type: 'string' }, description: 'choices the plan left open, one line each' },
    pictures: { type: 'array', items: { type: 'string' } }, readme: { type: 'string', description: 'path of the text for godot/README.md, plain words, 5 to 15 lines' },
  },
  required: ['ready', 'commit', 'what', 'sees', 'numbers', 'speed', 'tests', 'how', 'tries', 'falls_short', 'picks', 'pictures', 'readme'],
}
const V = {
  type: 'object',
  properties: {
    pass: { type: 'boolean', description: 'every point of the plan\'s text and its "Done when" is met, and nothing got worse' },
    points: { type: 'array', items: { type: 'object', properties: { point: { type: 'string' }, met: { type: 'boolean' }, seen: { type: 'string' } }, required: ['point', 'met', 'seen'] }, description: 'the plan\'s demands one by one' },
    faults: { type: 'array', items: { type: 'object', properties: { fault: { type: 'string' }, where: { type: 'string' }, size: { type: 'string', enum: ['big', 'middle', 'small'] }, mend: { type: 'string' } }, required: ['fault', 'where', 'size', 'mend'] } },
    tried: { type: 'string', description: 'what you ran and looked at, with numbers' },
    looks: { type: 'string', description: 'old beside new, honestly: better, the same or worse, and from where' },
    pictures: { type: 'array', items: { type: 'string' } },
  },
  required: ['pass', 'points', 'faults', 'tried', 'looks', 'pictures'],
}
const RULES = `**Rules that hold for every chunk** (the plan has the last word):
- Read ${S}/ENV.md first (rules for this machine; the last part is the newest), then chunk ${A.id} in ${PLAN} word for word, with the rules above Part V if it is a V chunk, and the pictures and files it names.
- Checkout ${A.wt} (branch ${A.branch}; this chunk starts from commit ${A.from}, earlier chunks of the same branch lie before it); every command runs from there; save folder: export XDG_DATA_HOME=${A.xdg} (slot "late" = a late game of three towns). Scratch and NOTES.md: ${A.scratch}/ (keep NOTES.md up to date: somebody else may have to go on from it).
- Adam's PC: a GTX 1050 Ti (4 GB) and an i7-3770. Not on now; never wait for it, never call a time from this machine his.
- Drawing and rules stay apart. Every number in a file under godot/data/ with an "about" line in plain words. Every random choice is seeded from the place, so the same town looks the same after a load. Old saves do not matter; saving and loading in the same version must work.
- ${A.kind === 'look' ? 'One switch in Test tools for the look, on by default (data/stone_run.json and the way its neighbours do it), and a start word for the old way, so that old and new can be timed.' : A.kind === 'speed' ? 'What is seen must stay the same unless the plan says otherwise. A switch in Test tools only where the plan or a comparison needs one.' : 'No switch unless the plan asks for one.'}
- An approved or built house never moves, turns or changes shape. Do not change how the goods\' arrows look or where they start.
- Nothing dearer than about 5% of a frame or of a whole-town redraw; make it cheaper first.
- Comments in the code in plain words, naming the chunk (${A.id}) and the date. Commit often on ${A.branch}; never push. No co-author lines.
- Photos and pictures of other people never go into the repo.`

phase('Build')
let built = await agent(`You build chunk ${A.id} ("${A.title}") of a Godot 4.7.2 city builder on a Ligurian island ("Borgo"). Adam, who plays it, is not a developer and is away; nobody answers questions. Where the plan is silent take the most sensible reading and note it as a pick.
${RULES}
**What the lead knows already** (check it; places may have moved): read all of it first: python3 -c "import json;d=json.load(open('${FILE}'));print(d['known']);print();print('HOW TO GO ABOUT IT');print(d['build']);print();print('SHEETS');print(d['sheet'])" (the paths of checkout, saves and scratch in that file do not count: those in the rules above do).
**The work**
1. Look and measure first: how it is now, with pictures and numbers from the places the plan names. Write them down.
2. Build it${A.kind === 'look' ? ', look at it with a hard eye from his usual height (100 to 150 m), from 40 m and low along the waterfront, by day and at night where it matters, and make it better until you would show it with pride' : ''}.
   And do what "HOW TO GO ABOUT IT" in the brief says.
3. Measure and photograph again from the very same places. Old and new take turns when you time (three rounds at least; say how far apart the rounds lay).
4. Tests: a rule test for every rule or sum you add (tests/*_test.gd, prints "N checks, M failed"), the ones it touches, and once at the end all of them (bash tools/run/tests.sh through ${S}/room.sh, J=2) and a parse check of each changed script.${A.kind === 'look' ? '' : ' If rules or the order of work changed: the scripted game his way must end with the same two words as before.'}
5. For the repo, in docs/progress/plots-checks-cliffs/: the sheets named under "SHEETS" in the brief (plain headings, old beside new, under 900 KB each). Look at them yourself before you hand in. The text for godot/README.md: ${A.scratch}/readme.md, plain words, what he sees first, how to switch it off, what falls short.
Your final text is data for the lead.`, { label: 'build ' + A.id, phase: 'Build', schema: OUT, effort: 'high' })
if (!built) return { built }
log(A.id + ' built: ' + String(built.what).slice(0, 220))

phase('Judge')
let v = null
const N = A.rounds || 3
for (let t = 1; t <= N; t++) {
  v = await agent(`You judge chunk ${A.id} ("${A.title}") of a Godot 4.7.2 city builder as somebody who has not seen the work and doubts it. You change nothing in the game.
${RULES}
Your scratch: ${A.scratch}/judge${t}/.
**First, before you read what the builder says**: read the plan's text, take pictures or counts of your own${A.kind === 'look' ? ' (old and new from the same places: 100 to 150 m, 40 m, low along the waterfront; the hours the plan names), and write down what you see' : ', with a script of your own'}.
What to look for besides: python3 -c "import json;print(json.load(open('${FILE}'))['judge'])" (do not read the other parts of that file before you have your own pictures or counts).
Then the diff (git diff ${A.from} ${A.branch}): mistakes, things that make other things wrong, numbers in code that belong in data, a cost nobody mentioned.
Only then the builder's words, and check each claim you can: ${JSON.stringify(built).slice(0, 7000)}
Go through the plan's demands one by one, its "Done when" last. Be strict where Adam will look, and fair about what the plan itself calls out of reach.
${t > 1 ? 'Round ' + t + '. Last round\'s faults: ' + JSON.stringify(v && v.faults).slice(0, 3500) : ''}
Your final text is data for the lead.`, { label: 'judge ' + A.id + ', round ' + t, phase: 'Judge', schema: V, effort: 'high' })
  if (!v) break
  log(A.id + ', judge ' + t + ': ' + (v.pass ? 'good' : 'not yet') + ', faults ' + v.faults.length + '; ' + String(v.looks).slice(0, 160))
  const todo = v.faults.filter(f => f.size !== 'small')
  if (v.pass && !todo.length) break
  if (t === N) break
  const m = await agent(`Go on with chunk ${A.id} ("${A.title}") of a Godot 4.7.2 city builder: a fresh judge looked, this is try ${t + 1} of ${N}.
${RULES}
**What the lead knows:** python3 -c "import json;d=json.load(open('${FILE}'));print(d['known']);print(d['build']);print(d['sheet'])"
How it stands: ${JSON.stringify(built).slice(0, 5000)} (and ${A.scratch}/NOTES.md)
What the judge saw: ${String(v.looks).slice(0, 1500)}
Points not met: ${JSON.stringify(v.points.filter(p => !p.met)).slice(0, 3000)}
Faults, worst first: ${JSON.stringify(v.faults).slice(0, 5000)}
Mend them (not by hiding them), look with your own eyes, run the tests it touches and at the end all rule tests, renew the sheets and the README text, commit. If something cannot be reached, say so plainly and keep the best working version. Your final text is data for the lead.`, { label: 'try ' + (t + 1) + ' of ' + A.id, phase: 'Build', schema: OUT, effort: 'high' })
  if (m) built = m
}
return { built, judge: v }
