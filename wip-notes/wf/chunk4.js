export const meta = {
  name: 'one-chunk-handover',
  description: 'One chunk of the plan (its number and title are in args): a builder makes it on a side branch, a fresh judge who has not seen the work checks it against the plan\'s own words with counts and pictures of his own, up to the plan\'s number of tries',
  phases: [
    { title: 'Build', detail: 'look first, measure before, build, measure after, pictures' },
    { title: 'Check', detail: 'tests, timing, pictures, sheets, README text (Sonnet)' },
    { title: 'Judge', detail: 'fresh eyes: the plan\'s words, own counts, own pictures' },
  ],
}
// until: 'shown' = stop after the first try and its checks, so that Adam can be shown the sheet; then call again with resumeFromRunId, without until, and with adam: 'his words' if he answered
// args: { id, title, lane, from, kind: 'look' | 'speed' | 'play', rounds }; the rest of the brief stands in wf/args/<id>.json (known, build, judge, sheet)
const S = '/tmp/claude-0/s/327723596098/scratchpad'
const A = Object.assign({ wt: '/home/user/wt/' + args.lane, branch: 'wt-' + args.lane, xdg: S + '/xdg-' + args.lane, scratch: S + '/' + String(args.id).toLowerCase() }, args)
const FILE = S + '/wf/args/' + A.id + '.json'
const PLAN = '/home/user/Rio/claude/plots-checks-and-cliffs-plan.md'
const OUT = {
  type: 'object',
  properties: {
    ready: { type: 'boolean' }, handover: { type: 'boolean', description: 'true only if you stop because your conversation has grown past about 230,000 tokens: the work is not finished, NOTES.md says how to go on' }, commit: { type: 'string' },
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
- **Never wait longer than 270 seconds in one command. At about 230,000 tokens of conversation (python3 ${S}/size.py ${A.id}) write NOTES.md so that a fresh helper can go on, commit, and hand in with handover: true** (last part of ENV.md).
- Comments in the code in plain words, naming the chunk (${A.id}) and the date. Commit often on ${A.branch}; never push. No co-author lines.
- Photos and pictures of other people never go into the repo.`

async function work(text, o) {
  let r = null
  for (let k = 0; k < 4; k++) {
    r = await agent(text + (k ? `\n**You take over from a helper whose conversation had grown too long.** What he handed in: ${JSON.stringify(r).slice(0, 5000)}\nRead the end of ${A.scratch}/NOTES.md and go on from there; do not do again what is done.` : ''), Object.assign({}, o, { label: o.label + (k ? ', relief ' + k : '') }))
    if (!r || !r.handover) return r
  }
  return r
}
const FIRST = A.first || 1
phase('Build')
let built = await work(`You build chunk ${A.id} ("${A.title}") of a Godot 4.7.2 city builder on a Ligurian island ("Borgo"). Adam, who plays it, is not a developer; do not wait for answers from anybody. Where the plan is silent take the most sensible reading and note it as a pick.
${RULES}
**What the lead knows already** (check it; places may have moved): read all of it first: python3 -c "import json;d=json.load(open('${FILE}'));print(d['known']);print();print('HOW TO GO ABOUT IT');print(d['build']);print();print('SHEETS');print(d['sheet'])" (the paths of checkout, saves and scratch in that file do not count: those in the rules above do).
${A.now ? '**This is try ' + FIRST + ' of ' + (A.rounds || 3) + ', on top of the earlier one, which stands in the checkout. What is wanted now comes first:** ' + A.now : ''}
**The work**
1. Look and measure first: how it is now, with pictures and numbers from the places the plan names. Write them down.
2. Build it${A.kind === 'look' ? ', look at it with a hard eye from his usual height (100 to 150 m), from 40 m and low along the waterfront, by day and at night where it matters, and make it better until you would show it with pride' : ''}.
   And do what "HOW TO GO ABOUT IT" in the brief says.
3. Look at it again from the very same places, and run the rule tests it touches, with a rule test for every rule or sum you add (tests/*_test.gd, prints "N checks, M failed"), and a parse check of each changed script.
4. **Leave the routine to the helper who comes after you**: all rule tests at once, the timing of old and new in turns, the full set of pictures, the sheets and the README text. Write for them in ${A.scratch}/CHECKS.md the exact commands: places and hours for the pictures, the word that gives the old way, the script for the timing, what each sheet should show, and what a good outcome looks like. In your answer give the numbers you have yourself, and say plainly what is not right yet.
Your final text is data for the lead.`, { label: 'build ' + A.id + (FIRST > 1 ? ', try ' + FIRST : ''), phase: 'Build', schema: OUT, effort: 'high' })
if (!built) return { built }
const C = {
  type: 'object',
  properties: {
    tests: { type: 'string', description: 'every check run, with its own summary line copied word for word; failures with their text' },
    speed: { type: 'string', description: 'old and new in turns in the cloud: each round, not only the average' },
    pictures: { type: 'array', items: { type: 'string' }, description: 'absolute paths of the sheets, the best one to show first' },
    seen: { type: 'string', description: 'what looks wrong or poor in the pictures, plainly' },
    trouble: { type: 'string', description: 'anything that failed, did not run, or surprised you' }, readme: { type: 'string' }, commit: { type: 'string' },
  },
  required: ['tests', 'speed', 'pictures', 'seen', 'trouble', 'readme', 'commit'],
}
const checks = (t, b) => agent(`You do the routine for chunk ${A.id} ("${A.title}") of a Godot 4.7.2 city builder, after try ${t}: checks, timing, pictures, sheets, README text. You do not change the game's code, data or shaders, and you do not judge whether it is good enough.
${RULES}
Read ${A.scratch}/CHECKS.md (what the builder left for you) and what is asked for the sheets: python3 -c "import json;print(json.load(open('${FILE}'))['sheet'])"
How it stands: ${JSON.stringify(b).slice(0, 3500)}
1. All checks at once on GitHub's machines (5 to 10 minutes): bash ${S}/farfull.sh ${A.wt} ${String(A.id).toLowerCase()}t${t} > ${A.scratch}/t${t}.out 2>&1 (ends with ALL DONE). Copy its lines as they are.
2. Timing, old and new in turns on one machine, as CHECKS.md and ENV.md say, three rounds at least.
3. The pictures of CHECKS.md, old and new from the same places (commands with vulkan through ${S}/pl.sh go to GitHub's machines by themselves, several at once).
4. The sheets, in docs/progress/plots-checks-cliffs/: plain headings, old beside new, his usual height (100 to 150 m) and close; a movement as a row of moments and a short clip; under 500 KB for a picture. Open each one yourself before you hand in.
5. ${A.scratch}/readme.md for godot/README.md: 5 to 15 lines, plain words, what he sees first, how to switch it off, what falls short.
Commit the sheets on ${A.branch}. Report faithfully: a check that failed, failed; a number you did not measure, say so. Your final text is data for the lead.`, { label: 'check ' + A.id + ', try ' + t, phase: 'Check', schema: C, model: 'sonnet' })
let ck = await checks(FIRST, built)
if (A.until === 'shown') return { built, ck }
const HIS = A.adam ? '\n**Adam has seen the pictures and says: "' + A.adam + '". His word counts above a judge\'s: what he calls good stays as it is, what he wants changed is changed.**' : ''
log(A.id + ' built: ' + String(built.what).slice(0, 220))

phase('Judge')
let v = null
const N = A.rounds || 3
for (let t = FIRST; t <= N; t++) {
  v = await agent(`You judge chunk ${A.id} ("${A.title}") of a Godot 4.7.2 city builder as somebody who has not seen the work and doubts it. You change nothing in the game.
${RULES}
Your scratch: ${A.scratch}/judge${t}/.
**First, before you read what the builder says**: read the plan's text, take pictures or counts of your own${A.kind === 'look' ? ' (old and new from the same places: 100 to 150 m, 40 m, low along the waterfront; the hours the plan names), and write down what you see' : ', with a script of your own'}.
What to look for besides: python3 -c "import json;print(json.load(open('${FILE}'))['judge'])" (do not read the other parts of that file before you have your own pictures or counts).
Then the diff (git diff ${A.from} ${A.branch}): mistakes, things that make other things wrong, numbers in code that belong in data, a cost nobody mentioned.
Only then the builder's words and the checks, and look into each claim you can: ${JSON.stringify(built).slice(0, 6000)} CHECKS: ${JSON.stringify(ck).slice(0, 3000)}${HIS}
Go through the plan's demands one by one, its "Done when" last. Be strict where Adam will look, and fair about what the plan itself calls out of reach.
${t > 1 ? 'Round ' + t + '. Last round\'s faults: ' + JSON.stringify(v && v.faults).slice(0, 3500) : ''}
Your final text is data for the lead.`, { label: 'judge ' + A.id + ', round ' + t, phase: 'Judge', schema: V, effort: 'high' })
  if (!v) break
  log(A.id + ', judge ' + t + ': ' + (v.pass ? 'good' : 'not yet') + ', faults ' + v.faults.length + '; ' + String(v.looks).slice(0, 160))
  const todo = v.faults.filter(f => f.size !== 'small')
  if (v.pass && !todo.length) break
  if (t === N) break
  const m = await work(`Go on with chunk ${A.id} ("${A.title}") of a Godot 4.7.2 city builder: a fresh judge looked, this is try ${t + 1} of ${N}.
${RULES}
**What the lead knows:** python3 -c "import json;d=json.load(open('${FILE}'));print(d['known']);print(d['build']);print(d['sheet'])"
How it stands: ${JSON.stringify(built).slice(0, 5000)} (and ${A.scratch}/NOTES.md)
What the judge saw: ${String(v.looks).slice(0, 1500)}
Points not met: ${JSON.stringify(v.points.filter(p => !p.met)).slice(0, 3000)}
Faults, worst first: ${JSON.stringify(v.faults).slice(0, 5000)}${HIS}
Mend them (not by hiding them), look with your own eyes, run the tests it touches, bring ${A.scratch}/CHECKS.md up to date for the helper who does the routine after you (all tests, timing, pictures, sheets, README text), commit. If something cannot be reached, say so plainly and keep the best working version. Your final text is data for the lead.`, { label: 'try ' + (t + 1) + ' of ' + A.id, phase: 'Build', schema: OUT, effort: 'high' })
  if (m) { built = m; ck = await checks(t + 1, built) }
}
return { built, ck, judge: v }
