export const meta = {
  name: 'solid-rock-cliffs-2',
  description: 'D1: cliffs of solid rock. A builder makes a try, a fresh judge who only sees pictures says what they look like, up to four tries',
  phases: [
    { title: 'Try 1' }, { title: 'Try 2' }, { title: 'Try 3' }, { title: 'Try 4' },
    { title: 'Check', detail: 'speed, rules, where stones lie, all four islands' },
  ],
}

const S = '/tmp/claude-0/s/327723596098/scratchpad'
const WT = '/home/user/wt/cliffs'

const BUILD = {
  type: 'object',
  properties: {
    done: { type: 'boolean', description: 'true when this try is finished, committed and pictured' },
    commit: { type: 'string' },
    what: { type: 'string', description: 'what was built or changed in this try, plainly' },
    pictures: { type: 'array', items: { type: 'object', properties: { file: { type: 'string' }, shows: { type: 'string' } }, required: ['file', 'shows'] }, description: 'absolute paths of full-size pictures of the NEW cliffs only (no old ones, no photo), from the fixed views' },
    old_pictures: { type: 'array', items: { type: 'string' }, description: 'the same views on v1.339' },
    triangles: { type: 'string', description: 'cliff triangles old and new, file sizes old and new' },
    timing: { type: 'string', description: 'old and new taking turns, close and wide, or why not timed yet' },
    falls_short: { type: 'array', items: { type: 'string' }, description: 'what still falls short beside photo 1, written down plainly' },
    notes: { type: 'string' },
  },
  required: ['done', 'commit', 'what', 'pictures', 'falls_short'],
}

const JUDGE = {
  type: 'object',
  properties: {
    first_words: { type: 'string', description: 'in one sentence, before anything else: what the cliffs in the game pictures look like they are made of' },
    pile_of_boulders: { type: 'boolean', description: 'would a plain viewer say pile of boulders, clumps, heap of blocks, bubbles or lumps?' },
    organ_pipes: { type: 'boolean', description: 'does any sheer face look like organ pipes, curtains or stretched stripes of points?' },
    triangles_seen: { type: 'boolean', description: 'do single flat triangles show?' },
    like_photo: { type: 'integer', description: '0 to 10: how close the rock comes to photo 1 in the things a game can show' },
    faults: { type: 'array', items: { type: 'object', properties: { what: { type: 'string' }, where: { type: 'string' }, how_much: { type: 'string', enum: ['big', 'middle', 'small'] }, idea: { type: 'string' } }, required: ['what', 'where', 'how_much'] } },
    good: { type: 'array', items: { type: 'string' } },
  },
  required: ['first_words', 'pile_of_boulders', 'organ_pipes', 'triangles_seen', 'like_photo', 'faults', 'good'],
}

const builderPrompt = (n, last, judged) => `You are rebuilding the sea cliffs of a Godot 4.7.2 city builder so that they read as SOLID ROCK, not as a pile of boulders. This is try ${n} of at most 4.
${n === 1 ? `**Try 1 is nearly finished already**: a helper before you built it (7 commits on this branch, the last one 92f75d82, and edits that are not committed yet: git diff) and was cut off by a usage limit while he waited for his eight pictures. Read ${S}/cliffs/NOTES.md FIRST: it holds what was built, the numbers, the commands, the fixed views and what to try next. His last steps: python3 ${S}/lastwords.py /root/.claude/projects/-home-user/74fc8d24-29ac-5a05-b47e-fdfbbfa1253a/subagents/workflows/wf_5bd3b5b1-643/agent-a4b6f80b09e770864.jsonl 40. Your job in this try: look at the state he left (run the quick view), commit it if it stands, bake all four islands once if his last change of data asks for it, take the ten pictures of the fixed views (old ones are in ${S}/cliffs/old/), mend only what is plainly broken, and return. A fresh judge looks at them next; do not go on polishing before he has.` : ''}

FIRST read ${S}/ENV.md (how to work on this machine: rules you must keep). Your checkout is ${WT} (branch wt-cliffs); your scratch folder is ${S}/cliffs; your save folder is ${S}/xdg-cliffs (export XDG_DATA_HOME). Read chunk D1 in ${WT}/claude/plots-checks-and-cliffs-plan.md word for word, and the plan's rules. Look (Read tool) at photo 1, the target: /home/user/Rio-reference/cliffs/1-MAIN-grey-slanted-rock-under-stacked-houses.jpg, then photos 2 to 5 beside it and their README.md, and /home/user/Rio-reference/art-target-v2/cliff-strata-notes.md. ${n > 1 ? `Read ${S}/cliffs/NOTES.md: what the earlier tries did, measured and learned.` : ''}

The code: godot/tools/bake_cliffs.gd (makes the skin; its head comment says how to run it), godot/scripts/cliffs.gd (builds, scatters stones and shrubs, look, follow), godot/shaders/cliff_skin.gdshader and cliff_rock.gdshaderinc, godot/data/cliff_look.json, files godot/kit/cliffs/{capraia,gorgona,palmaria,giannutri}.res, scripts/terrace_look.gd (the switch --oldcliffs). Also read claude/engine-facts.md. A picture of today's cliffs from above: ${S}/shots/cliff-test/above-south.jpg.

What to aim for: a viewer sees the WHOLE FACE first and the cracks second. Big shapes are slow hollows, ribs and leaning faces. Long cracks, slanted and roughly side by side, some nearly the full height of the cliff, in a direction that holds over a whole cliff and drifts slowly. Large fairly smooth areas with rougher ones between. Colour runs DOWN the face in streaks: warm grey, cream, a little rust. Bushes in the cracks and hanging over the top edge. Low, rough, broken rock at the foot by the water. The rock ends in grass, soil and a few stones where it meets terraces, not in a plain grey strip.

Ideas to weigh (yours to choose; you are the expert):
- Take the cell blocks out. The points now stand on a flat half-metre grid seen from above, so a sheer face gets few of them and they stretch into "organ pipes": check this, then give steep faces points spread evenly over the face itself. A strong way: treat the ground as a solid (height field), add the displacement as a 3D field, and mesh it with surface nets or marching cubes at an even spacing (0.5 to 0.7 m) only where the ground is steep; or remesh the height-field skin by splitting long edges, then push it out along a SMOOTHED normal. Smooth normals (from the field, not the facets) and fine roughness in the shader or a texture, so that no single triangle shows from 20 m.
- Slanted steep beds: one plane family whose direction drifts slowly with place (low-frequency noise), its layers of uneven thickness standing out or back by a little; long cracks as a second, sparser family crossing the face; both sampled in 3D so that they run on round corners. Keep displacement small beside the size of the face, or it turns to lumps again.
- Colour baked per point or worked out in the shader: streaks from a noise stretched along the fall line, cream below ledges, rust in few places, darker wet band at the water. Warm grey, never blue.
- numpy and scipy are installed; a Python step that writes data the Godot bake script turns into the .res is fine, if it is kept in godot/tools or tools/ with a short note on how to run it.
- Work on ONE stretch first (the west cliff of Capraia and the coast north of Porto Vecchio, where photo-like faces are), look often with quick small pictures, and bake all four islands only when it is good.

Limits: drawing only (the height map and every rule stay as they are; rock still sinks away where something is built, as today). True caves and deep overhangs are not wanted. Loose boulders only at the foot, none in a lane, plot, building, landing place, on a boat's way in, or where a quay or pier can stand. The old blocks stay behind a start flag --blockcliffs with NO new button (keep their data files under another name, or keep them loadable; mind the repo's size: say what was added). Speed: no slower than v1.339 close and wide; count triangles and draw calls first (they must not go up), aim to win some back. Every number in cliff_look.json with an "about" text in plain words.

${last ? `The last try (${last.commit}) said: ${last.what}\nIts builder saw these faults: ${JSON.stringify(last.falls_short)}\nA fresh judge who only saw the pictures said: "${judged ? judged.first_words : 'no verdict'}"; pile of boulders: ${judged ? judged.pile_of_boulders : '?'}; organ pipes: ${judged ? judged.organ_pipes : '?'}; triangles seen: ${judged ? judged.triangles_seen : '?'}; likeness ${judged ? judged.like_photo : '?'} of 10; what is good: ${JSON.stringify(judged ? judged.good : [])}; faults: ${JSON.stringify(judged ? judged.faults : [])}. Mend the big ones first and keep what is good.` : ''}

Pictures to finish with, in the PC renderer, 1600x900, the SAME views on the new and on v1.339 (/home/user/Rio-base; take the old ones once and keep them in ${S}/cliffs/old/): two places (the west cliff of Capraia at its sheerest, and a coast cliff near Porto Vecchio or Cala that Adam sees while he plays) from about 150 m and from 40 m, at midday (11.5) and in the evening (17.5 or so): eight pictures, plus one from 20 m, and one where rock meets terraces. Write a small script godot/tests/qa/cliff_views.gd (or use stone.gd with --view=) so that the views are fixed; note them in NOTES.md. Look at every picture yourself beside photo 1 before you finish, and write down plainly what still falls short.

Commit your work on wt-cliffs (never push). Append to ${S}/cliffs/NOTES.md: what you did, numbers, commands to bake and to picture, what to try next. Take the time you need, but if a single idea has not worked after about two hours, take the best state you have, picture it and return. Your final text is data for the lead, not a message to a person.`

const judgePrompt = (b) => `Look at pictures of sea cliffs from a computer game and say honestly what they look like. You do not know how they were made and need not. Do not read code or notes; only look (Read tool) at these files.

A real photo to compare with (the target): /home/user/Rio-reference/cliffs/1-MAIN-grey-slanted-rock-under-stacked-houses.jpg
The game's pictures: ${b.pictures.map(p => `\n- ${p.file} (${p.shows})`).join('')}

First, before comparing: in one sentence, what do the cliffs look like they are made of? Use the first plain words that come to you, as a player would. Then judge: would a plain viewer say "pile of boulders", clumps, a heap of blocks, bubbles or lumps? Does any sheer face look like organ pipes, curtains or stretched stripes? Do single flat triangles show? Then compare with the photo: one solid mass seen before its cracks; long slanted cracks roughly side by side, some nearly the full height; large smooth areas beside rough ones; hollows, ribs and leaning faces as the big shapes; colour in streaks down the face, warm grey; bushes in cracks and over the top edge; low broken rock at the foot. Name the faults that most give the game away, biggest first, each with where it is seen and, if you have one, an idea. Be strict: the owner of the game rejected the last cliffs because they "look like clumps of boulders". A game picture will never equal a photo; do not mark it down for the houses, the sea or the missing town.`

let last = null, judged = null
let n = 0
const story = []
while (n < 4) {
  n++
  phase('Try ' + n)
  const b = await agent(builderPrompt(n, last, judged), { label: 'cliffs: build try ' + n, phase: 'Try ' + n, schema: BUILD, effort: 'high' })
  if (!b) { log('Try ' + n + ': the builder did not come back'); story.push({ n, builder: null }); continue }
  log('Try ' + n + ': ' + b.what.slice(0, 160))
  const j = await agent(judgePrompt(b), { label: 'cliffs: fresh look ' + n, phase: 'Try ' + n, schema: JUDGE, effort: 'high' })
  story.push({ n, built: b, judged: j })
  last = b; judged = j
  if (j) log('Fresh look ' + n + ': "' + j.first_words + '" likeness ' + j.like_photo + '/10')
  if (j && !j.pile_of_boulders && !j.organ_pipes && !j.triangles_seen && j.like_photo >= 7 && !j.faults.some(f => f.how_much === 'big')) break
}

phase('Check')
const check = await agent(`Check and finish chunk D1 (sea cliffs of solid rock) of a Godot 4.7.2 city builder. Read ${S}/ENV.md first (rules for this machine), then chunk D1 in ${WT}/claude/plots-checks-and-cliffs-plan.md, then ${S}/cliffs/NOTES.md. The work is on branch wt-cliffs in ${WT}; v1.339 is in /home/user/Rio-base. Save folder: ${S}/xdg-cliffs, slot "late" is a late town of three islands.

You did not build this: check it as somebody who doubts it, and mend what you find (small, safe mends; commit them on wt-cliffs).
1. Speed, old and new taking turns (at least four turns each, through the shared lock), close and wide on a view full of cliffs AND the usual town view, with frame time, draw calls and triangles. It must be no slower than v1.339. If it is, make it cheaper and measure again.
2. Every place rule: with the late save loaded, no loose stone or shrub of the cliffs in a lane, plot, building, landing place, on a boat's way, or on shore where a quay or pier can stand; the rock sinks away where something is built (place something on a cliff's edge and look). Compare with how v1.339 did it: nothing may be worse.
3. All four islands stand and show the new rock; --blockcliffs brings the old blocks back and --oldcliffs still works; no new button in Test tools.
4. Loading time of the game and memory of the cliff files, old and new.
5. The rule tests that touch cliffs, terraces, islands and sea (look in godot/tests), and a parse check of every changed script and shader (run the game once in the PC renderer and read the log for shader errors).
6. The height map and data/islands files are unchanged (git diff against c10fce6).
7. Merge the published game into the branch (git merge godot-v1: v1.350 or later), import, and run all rule tests and the stories again (tools/run/tests.sh, tools/run/stories.sh). The Test tools button "Cliff rocks", pressed twice, showed old rocks on the new cliffs according to a report: look, and mend it (ask Cliffs.on()).
8. One before/after picture for the public repo in docs/progress/plots-checks-cliffs/ (v1.339 beside new, same views, plain heading, under 600 KB; NO photo in it). And one sheet with photo 1 beside the new cliffs for the private repo: save it as ${S}/cliffs/beside-photo.jpg only (never inside ${WT}).
9. A short text for the version notes (what changed in plain words, numbers, how to switch off, what was checked, what still falls short) in ${S}/cliffs/README-section.md.
Commit. Return data for the lead: is it ready to publish, the numbers, what you mended, what still falls short.`, { label: 'cliffs: check and finish', phase: 'Check', effort: 'high', schema: {
  type: 'object',
  properties: { ready: { type: 'boolean' }, commit: { type: 'string' }, speed: { type: 'string' }, places: { type: 'string' }, mended: { type: 'array', items: { type: 'string' } }, falls_short: { type: 'array', items: { type: 'string' } }, tests: { type: 'string' }, files_added_mb: { type: 'string' }, pictures: { type: 'array', items: { type: 'string' } } },
  required: ['ready', 'commit', 'speed', 'places', 'mended', 'falls_short', 'tests'],
} })
return { tries: story.map(s => ({ n: s.n, commit: s.built && s.built.commit, what: s.built && s.built.what, falls_short: s.built && s.built.falls_short, judged: s.judged })), check }