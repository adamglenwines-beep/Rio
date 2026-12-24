export const meta = {
  name: 'w1-harbour-build-when-short',
  description: 'W1: a quay, pier or breakwall can be committed when the town is short of stone or wood; it stays as a marked-out site, materials are carried to it as they turn up, it goes up bit by bit and works once complete. One builder, then a fresh doubter who starts each of the three with too little, up to three rounds',
  phases: [
    { title: 'Build', detail: 'the rule, the daily carrying, the half-built look, the card' },
    { title: 'Doubt', detail: 'each of the three, with too little, over the days, by mouse' },
  ],
}
const S = '/tmp/claude-0/s/327723596098/scratchpad'
const WT = '/home/user/wt/site'
const PLAN = '/home/user/Rio/claude/plots-checks-and-cliffs-plan.md'
const OUT = {
  type: 'object',
  properties: {
    ready: { type: 'boolean' }, commit: { type: 'string' },
    what: { type: 'string', description: 'what was built, plainly' },
    how_it_plays: { type: 'string', description: 'step by step what the player sees and reads, with the exact words' },
    rules: { type: 'string', description: 'who gets materials first, how much a day, what taking away gives back, what happens with a dock or lane that was to start from it' },
    days: { type: 'string', description: 'the three tried: price, in store at the start, day by day until it works' },
    speed: { type: 'string' }, tests: { type: 'string' }, how: { type: 'string', description: 'files, functions, numbers in data, commands' },
    falls_short: { type: 'array', items: { type: 'string' } }, picks: { type: 'array', items: { type: 'string' } }, pictures: { type: 'array', items: { type: 'string' } },
  },
  required: ['ready', 'commit', 'what', 'how_it_plays', 'rules', 'days', 'speed', 'tests', 'how', 'falls_short', 'picks', 'pictures'],
}
const KNOWN = `What the lead read in the code (check it, it saves you the search):
- Quay: scripts/quay_tool.gd check() (price tested last), build() (spends stone and coin at once, "paid"), words in data/quay.json. Pier: scripts/field/field_harbour.gd pier plan (the block "if Play.on:" at its end: wood, then stone, then coin) and place_pier(). Breakwall: wall_check() (stone), wall_finish(). Records.note, Origins.spend (a stone keeps the island it came from), "paid" is what "Take it away" gives a share of back.
- A town being founded is a service with "site": {...}: sites_day() in scripts/field/field_daily.gd, scripts/founding.gd (wants, deliver), its drawing in field_drawing.gd (stakes, rope, stone, coin chest), its card in field_screens.gd ("if s.has(\\"site\\")"). Nearly every rule about docks, piers, quays and breakwalls already leaves out a service that has "site" (boats, calm water, walking ways, berths, blocks for the boats' courses). But "site" itself means a founding everywhere it is not left out: sites_day, Voyages.unload, the overlap tests (which must NOT leave out a half-built quay: nothing may be placed on top of it). Decide which is safer, the same key with a mark of its own or a key of its own, after a full search; say why.
- Building works of houses: BuildingWorks and "works_spot", F.hauls with "kind": "site" (field_screens.gd ~700), Carrying (tally per day, food first, then building), what a house upgrade needs and when it takes its stone in the day.
- Another helper is putting piers and docks into the walking map at this moment (chunk P1, checkout /home/user/wt/foot): do not touch how people walk; a site is simply not walked on until it is complete.
- **Do not change how the goods' arrows look or where they start** (Adam works on that with somebody else).`

phase('Build')
let built = await agent(`You build chunk W1 of a Godot 4.7.2 city builder on a Ligurian island ("Borgo"). Read ${S}/ENV.md first (rules for this machine; the last part is the newest), then Part W in ${PLAN} word for word ("just like manor lords does castles, but in this case teh quay").
Your checkout: ${WT} (branch wt-site = v1.373 with all the old switches of S1 taken out; its import may still be running, log ${S}/site/import.log: wait until it has ended). Save folder: export XDG_DATA_HOME=${S}/xdg-site (slot "late" = a late town). Scratch and NOTES.md: ${S}/site/.
${KNOWN}
What it should be:
- While drawing, when only stone or wood is short, the tool no longer says no: the words say what it costs, what there is, and that it can be started now and will be finished as materials come ("Needs 120 stone, Porto Vecchio has 45. You can start it: the rest is carried here as the town gets it."). The outline then has a colour of its own for "may be started" (between the white of "may" and the red of "may not"; a number in data). Everything else that says no today still says no. Coin is paid on committing, as now, and may not be short. With enough in store it is built at once, exactly as now: the same game to the last number.
- On committing, what is in store is taken as far as the houses do not need it (houses and upgrades first, the site takes what is left; a kept-back amount only if the game has such a thing today), the rest is wanted. Every day after the houses and upgrades have had theirs, up to so much a day (a number in data; pick one that makes a quay of 100 stone take some days, not weeks), materials are carried there like other goods: within the town's carrying, and people are seen carrying to it if the game shows that for building works (use what is there, do not invent a new kind of walker).
- **It goes up bit by bit.** A site looks like a marked-out place: stakes with a rope along its outline (use the founding site's stakes and rope), a heap of the stone or timber that waits, and the part that is paid for already standing: a quay from its land end outwards, a pier pile by pile and plank by plank from the shore, a breakwall from the shore outwards. Real shapes of the finished thing, cut at a share of its length: no new models. It changes in steps (for example every tenth), not every day a full rebuild.
- Clicking it: its card says what it is, how far it is, what it still wants of what, what came yesterday, and why nothing comes when nothing comes (no stone in the town; houses first; no carrying left). "Take it away" gives back the usual share of what was actually put in.
- Until it is complete it does not work: no boats, no lanes over it, no calm water, nothing starts from it; but nothing else can be placed in its place, and boats do not sail through what stands. When complete it works at once, as if it had been built that day, and the player is told by a short note.
- Several at once: first begun, first served. Another town's: from that town's own store.
- Saving and loading in the middle keeps it.
Tests: rule tests for the sharing out (houses first, order, several sites, two materials, taking away, save and load), and a QA script tests/qa/harbour_sites.gd that begins each of the three by mouse in a new town with too little, plays the days, and checks: nothing works before, all works after, the sum of materials put in = the price, cards and words. The scripted game must end with the same two words as today (it never builds when short; if not, explain).
Speed: a site must not make a day or a picture slower than 5%.
Pictures (PC renderer, ${S}/pl.sh, one run): each of the three as a site at about a third and two thirds and done, with the card. For the repo in docs/progress/plots-checks-cliffs/: w1-started-short.jpg (one sheet, plain headings, under 800 KB).
At the end once: all rule tests, the stories that place harbour things, a parse check of each changed script.
Commit often on wt-site, never push. About two hours. Your final text is data for the lead.`, { label: 'W1: start when short', phase: 'Build', schema: OUT, effort: 'high' })
if (!built) return { built }
log('Built: ' + built.days.slice(0, 200))

phase('Doubt')
const V = {
  type: 'object',
  properties: {
    pass: { type: 'boolean' },
    faults: { type: 'array', items: { type: 'object', properties: { fault: { type: 'string' }, where: { type: 'string' }, size: { type: 'string', enum: ['big', 'middle', 'small'] }, mend: { type: 'string' } }, required: ['fault', 'where', 'size', 'mend'] } },
    tried: { type: 'string', description: 'what you tried, with numbers' }, looks: { type: 'string', description: 'what the half-built things look like, honestly' }, pictures: { type: 'array', items: { type: 'string' } },
  },
  required: ['pass', 'faults', 'tried', 'looks', 'pictures'],
}
let v = null
for (let t = 1; t <= 3; t++) {
  v = await agent(`You check chunk W1 of a Godot 4.7.2 city builder as somebody who doubts it: a quay, pier or breakwall can be committed when the town is short of stone or wood, stays as a marked-out site, fills up as materials turn up, and then works. Read ${S}/ENV.md (rules for this machine; the last part is the newest) and Part W in ${PLAN} word for word. Checkout ${WT} (branch wt-site); save folder ${S}/xdg-site. You change nothing in the game; scratch: ${S}/site/doubt${t}/.
The builder says: ${JSON.stringify(built).slice(0, 7000)}
1. Read the diff (git diff s1-rest wt-site) for mistakes, above all every place where a harbour thing is looked for (has("site"), kind == "quay" / "pier" / "breakwall"): is a half-built one left out everywhere it must be, and counted everywhere it must be (nothing placed on it, boats not through it, "Take it away", the town's list, saving)?
2. Play it yourself by mouse (a script of your own in your scratch): each of the three with too little; then with nothing at all in store; two sites at once; a house upgrade that wants the same stone; take one away half-way; save, load, go on; a second town; a dock or pier drawn from a half-built quay; Undo. Add up the materials: none may vanish or appear.
3. Look at the pictures and at your own: would a player understand at one look that it is being built and what it waits for? Does anything float, stick through the ground, or stand in the wrong place?
4. With enough in store: is everything exactly as before?
${t > 1 ? 'Round ' + t + '. Last round\'s faults: ' + JSON.stringify(v && v.faults).slice(0, 3500) : ''}
Your final text is data for the lead.`, { label: 'doubt W1, round ' + t, phase: 'Doubt', schema: V, effort: 'high' })
  if (!v) break
  log('Doubt ' + t + ': ' + (v.pass ? 'good' : 'not yet') + ', faults ' + v.faults.length)
  const todo = v.faults.filter(f => f.size !== 'small')
  if (v.pass && !todo.length) break
  if (t === 3) break
  const m = await agent(`Mend what a doubting look found in chunk W1 of a Godot 4.7.2 city builder. Read ${S}/ENV.md, Part W in ${PLAN}, ${S}/site/NOTES.md. Checkout ${WT} (branch wt-site), save folder ${S}/xdg-site.
${KNOWN}
How it stands: ${JSON.stringify(built).slice(0, 5000)}
Found, worst first: ${JSON.stringify(v.faults)}
Mend them, run the rule tests and the QA script that concern it, renew the sheet if it changed, commit. Your final text is data for the lead.`, { label: 'mend W1, round ' + t, phase: 'Build', schema: OUT, effort: 'high' })
  if (m) built = m
}
return { built, doubt: v }
