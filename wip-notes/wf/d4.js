export const meta = {
  name: 'd4-floating-and-hatch',
  description: 'D4, two faults Adam found beside the new cliffs in v1.368: plants and small stones that hang in the air, and a fine cross-hatch on the steep bank by a lane. One builder, then a fresh judge with his own count and pictures at four times of the day, up to three rounds',
  phases: [
    { title: 'Mend', detail: 'everything stands on the ground as it is drawn; the lowered ground gets its true slope' },
    { title: 'Judge', detail: 'a fresh count over four islands, pictures from places like his' },
  ],
}
const S = '/tmp/claude-0/s/327723596098/scratchpad'
const WT = '/home/user/wt/d4'
const PLAN = '/home/user/Rio/claude/plots-checks-and-cliffs-plan.md'
const OUT = {
  type: 'object',
  properties: {
    ready: { type: 'boolean' }, commit: { type: 'string' },
    what: { type: 'string', description: 'what was changed, plainly' },
    counts: { type: 'string', description: 'things more than 5 cm off the drawn ground, by kind and island: before and now' },
    hatch: { type: 'string', description: 'what was proved about its cause, and what it looks like now at the four times of day' },
    speed: { type: 'string', description: 'planting after a redraw, laying a square of grass, a frame: old and new taking turns' },
    tests: { type: 'string' }, how: { type: 'string', description: 'commands for the count, the pictures and the places' },
    falls_short: { type: 'array', items: { type: 'string' } }, picks: { type: 'array', items: { type: 'string' } }, pictures: { type: 'array', items: { type: 'string' } },
  },
  required: ['ready', 'commit', 'what', 'counts', 'hatch', 'speed', 'tests', 'how', 'falls_short', 'picks', 'pictures'],
}
const KNOWN = `What the lead already read in the code (check it, it saves you the search):
- The island's ground is a grid of 1 m cells (main.gd _island_tile; other islands _other_island; far copies _island_coarse): corner height hf[k] = PlotField.terraced(...), split along the diagonal from (ix,iz) to (ix+1,iz+1) into [v, v+1, v+w+1] and [v, v+w+1, v+w]. Vertex colour: blue = 1 - cover, alpha = 1 - give/255 from Cliffs.rock_map (n x n cover, then n x n "how far the ground gives way", 255 = 24 m). shaders/field.gdshader vertex(): VERTEX.y -= gives * 24 * (1 - COLOR.a) * (1 - cliff_gone(wp)), only on the open-ground surface (COLOR.g > 0.5), not on terraced cells. cliff_gone (shaders/cliff_gone.gdshaderinc) looks at the wear map, the cut map and the works map, each at five spots 0.7 m apart, with linear filtering: 1 where people have trodden or built.
- So the drawn height at a spot is the mean over ITS TRIANGLE's three corners of (hf - 24 * give * (1 - gone)), not PlotField.height, which is smoother. Small things show already a few centimetres off.
- ground_cover.gd: _candidates (tufts, weeds, scrub), _bushes, _stones make lists with y = PlotField.height; _plant_isle sets them down later, when the trodden ground is known (cnd[1] - down). Islands whose key is unchanged keep their plants (v1.274): whatever the drawn ground depends on must be in that key (the works map too), and the works map (Cliffs.keep_clear, main.gd near line 3115) must be made before the planting, or the planting done again when it changes.
- hill_grass.gd: _lay (blades, heights at the metre corners hs[], laid square by square while the camera moves: it must stay fast) and _path_stones.
- island_trees.gd asks Cliffs.hangs(p) (gives way more than 2.5 m: no tree) and otherwise stands at PlotField.height: so a tree may hang up to 2.5 m in the air as well.
- The hatch: Godot moves the point that looks up its shadow along the INTERPOLATED VERTEX NORMAL (normal bias). The bank's points are lowered but keep the old ground's normal. The true slope of the lowered ground is grad(h) - (1 - gone) * 24 * grad(give): give the ground's corners the slope of "give" (central differences; a small custom channel or a look-up in the vertex shader), add it to NORMAL where the ground is lowered, and wn with it (the pictures of earth and rock are looked up by the way the ground faces, so this may also stop the stretched picture on the bank). Not the shadow bias of the whole game.
- Adam likes the cliffs: **shape, stone, colours, bushes on the brow and the dark broken slabs (cliffs.gd _grow) stay exactly as they are.** No new switch in Test tools: a mended fault gets none.`

phase('Mend')
let built = await agent(`You mend chunk D4 of a Godot 4.7.2 city builder on a Ligurian island: two faults beside the new cliffs that the owner, Adam, found today while playing. He waits for this one. Read ${S}/ENV.md first (rules for this machine), then D4 in ${PLAN} word for word and D1 above it, and look at his seven pictures in /home/user/Rio/docs/mockups/cliff-faults/. Your checkout is ${WT} (branch wt-d4 = v1.371, imported); save folder: export XDG_DATA_HOME=${S}/xdg-d4 (slot "late" = a late town of three islands); scratch and NOTES.md: ${S}/d4/.
${KNOWN}
Do:
1. One function that says the height of the ground AS IT IS DRAWN at a spot, exact to the triangle (Cliffs or a small class of its own; drawing only, no rule may use it), and how steep it is there; the processor's own version of cliff_gone, read from the same maps in the same way. A rule test that holds it against the mesh the game really builds (its corners, colours and triangles) at some thousands of random spots on all four islands, with a town's trodden ground.
2. Everything ground_cover.gd and hill_grass.gd lay out (weeds, tufts, agaves, scrub, bushes, half-buried stones, path stones, grass blades), and the trees too, stands on that ground, or is not there: not where the drawn ground is too steep for it (the same limits as each has now, asked of the drawn ground), not under the rock where nobody sees it. Where the town makes the ground stand again, plants may stand again. Every other plant, stone and tree stays where it was (same random numbers in the same order), so that nobody sees the hills change.
3. Look for anything else that is set down at PlotField.height near the cliffs and hangs now: go through all MultiMeshes and props of the late save by a script. Mend what is as simple as the above; list the rest.
4. A headless script godot/tests/qa/on_the_ground.gd: over the late save on all four islands, each kind of thing: how many, how many more than 5 cm off the drawn ground, the ten worst with their places. Before (v1.371) and now.
5. The hatch: find the bank in the late save (a lane or houses close under or over a cliff: search the maps for corners that give way far while their neighbour stands, seen in the open, not under the rock); picture it in the PC renderer in the sun until you see the hatch as Adam does; prove the cause (the sun's shadow off, then the true slope); mend it. Shadows at the feet of houses must stay where they are.
6. Speed, old and new taking turns: a whole-town redraw's planting, laying one square of grass, a frame. Nothing longer by more than 5%.
7. Rule tests (all, J=2), a parse check of each changed script, a PC-renderer run without shader errors; the scripted game must end with the same words (drawing only: his way \`b6e431e5e8c3fbc2e639d7dad8855342\`, houses \`2bde04a47f37ef44a3f0027436722583\`).
Pictures for the repo (PC renderer, 1600x900, before | now, plain headings, under 700 KB each) in docs/progress/plots-checks-cliffs/: d4-floating.jpg and d4-hatch.jpg, from places like his. Late-save pictures go through ${S}/pc.sh; gather many views in one run (tests/qa/cliff_views.gd shows how).
Commit often on wt-d4, never push. About an hour and a half. Your final text is data for the lead.`, { label: 'D4: on the ground, no hatch', phase: 'Mend', schema: OUT, effort: 'high' })
if (!built) return { built }
log('Built: ' + built.counts.slice(0, 200))

phase('Judge')
const V = {
  type: 'object',
  properties: {
    pass: { type: 'boolean' }, count: { type: 'string', description: 'your own count, by kind and island' },
    faults: { type: 'array', items: { type: 'object', properties: { fault: { type: 'string' }, where: { type: 'string' }, size: { type: 'string', enum: ['big', 'middle', 'small'] }, mend: { type: 'string' } }, required: ['fault', 'where', 'size', 'mend'] } },
    pictures: { type: 'array', items: { type: 'string' } }, tests: { type: 'string' },
  },
  required: ['pass', 'count', 'faults', 'pictures', 'tests'],
}
let v = null
for (let t = 1; t <= 3; t++) {
  v = await agent(`You check chunk D4 of a Godot 4.7.2 city builder as somebody who doubts it: plants and stones that hung in the air beside the cliffs, and a cross-hatch on the steep bank by a lane. Read ${S}/ENV.md (rules for this machine), D4 in ${PLAN} word for word, look at the owner's seven pictures in /home/user/Rio/docs/mockups/cliff-faults/. Checkout ${WT} (branch wt-d4); save folder ${S}/xdg-d4, slot "late". You change nothing in the game; scratch: ${S}/d4/judge${t}/.
The builder says: ${JSON.stringify(built).slice(0, 5000)}
1. Read the diff (git diff godot-v1 wt-d4) for mistakes: plants kept from before when the works or the trodden ground change; a new town after an old one; the switch "New cliffs and terraces" off (the ground does not give way then) and --blockcliffs; islands not yet found; the far copies of the ground.
2. **Count for yourself, in your own way** (not with the builder's function: from the ground meshes the game built, their corners and colours, and the maps): on all four islands of the late save, every plant, stone, blade, path stone and tree: how far from the drawn ground. More than 5 cm off: fault. Also a town in which something is built beside a cliff and binned again, in play.
3. Pictures in the PC renderer (${S}/pc.sh, many views in one run) from places like the owner's (between a lane and a cliff, over the brow with the sea behind), at about 7:30, 12, 17:30 and by moonlight, before (/home/user/Rio-base is v1.339, too old: use git worktree of godot-v1 at /home/user/Rio, read only) and now. No floating thing, no hatch, no new acne or gap in any shadow, no hole where the ground turned; the feet of houses keep their shadows; the cliffs' stone, colours, brow bushes and dark slabs unchanged; the hills as green as before.
4. The rule tests that concern it, and the speed claims looked at for sense.
${t > 1 ? 'Round ' + t + '. Last round you or somebody like you found: ' + JSON.stringify(v && v.faults).slice(0, 3000) : ''}
Your final text is data for the lead.`, { label: 'judge D4, round ' + t, phase: 'Judge', schema: V, effort: 'high' })
  if (!v) break
  log('Judge ' + t + ': ' + (v.pass ? 'good' : 'not yet') + ', faults ' + v.faults.length)
  const todo = v.faults.filter(f => f.size !== 'small')
  if (v.pass && !todo.length) break
  if (t === 3) break
  const m = await agent(`Mend what a doubting look found in chunk D4 of a Godot 4.7.2 city builder. Read ${S}/ENV.md, D4 in ${PLAN}, ${S}/d4/NOTES.md. Checkout ${WT} (branch wt-d4), save folder ${S}/xdg-d4.
${KNOWN}
How it stands: ${JSON.stringify(built).slice(0, 4000)}
Found, worst first: ${JSON.stringify(v.faults)}; pictures: ${JSON.stringify(v.pictures).slice(0, 800)}
Mend them, check with the counting script and the same views, run the rule tests that concern it, renew the pictures for the repo if they changed, commit. Your final text is data for the lead.`, { label: 'mend D4, round ' + t, phase: 'Mend', schema: OUT, effort: 'high' })
  if (m) built = m
}
return { built, judge: v }
