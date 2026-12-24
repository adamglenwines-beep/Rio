export const meta = {
  name: 'bolder-terrace-walls-2',
  description: 'D2: paler, thicker terrace walls that are seen before the vines. A builder makes a try, a fresh judge who only sees pictures compares it with the target, up to three tries, then a doubting check',
  phases: [
    { title: 'Try 1' }, { title: 'Try 2' }, { title: 'Try 3' },
    { title: 'Check', detail: 'speed, nothing else changed, pictures' },
  ],
}

const S = '/tmp/claude-0/s/327723596098/scratchpad'
const WT = '/home/user/wt/walls'
const TARGET = '/home/user/Rio/docs/mockups/stone-and-quay/18-cliffs-terraces-target-MAIN.jpg'

const BUILD = {
  type: 'object',
  properties: {
    done: { type: 'boolean' },
    commit: { type: 'string' },
    what: { type: 'string', description: 'what was changed in this try, plainly, with the numbers old and new' },
    pictures: { type: 'array', items: { type: 'object', properties: { file: { type: 'string' }, shows: { type: 'string' } }, required: ['file', 'shows'] }, description: 'absolute paths of full-size pictures of the NEW walls only' },
    old_pictures: { type: 'array', items: { type: 'string' }, description: 'the same views before' },
    cost: { type: 'string', description: 'draw calls, triangles, frame time old and new, or why not timed yet' },
    falls_short: { type: 'array', items: { type: 'string' } },
    notes: { type: 'string' },
  },
  required: ['done', 'commit', 'what', 'pictures', 'old_pictures', 'falls_short'],
}

const JUDGE = {
  type: 'object',
  properties: {
    first_words: { type: 'string', description: 'in one sentence, before comparing: what you notice first on the terraced hill in the game pictures' },
    walls_first: { type: 'boolean', description: 'do the walls catch the eye before the vines, from the usual height and in the evening too?' },
    pale_enough: { type: 'string', enum: ['too dark', 'right', 'too pale'] },
    thick_enough: { type: 'string', enum: ['too thin', 'right', 'too thick'] },
    top_row: { type: 'string', enum: ['too light', 'right', 'too heavy'] },
    foot_shade: { type: 'string', enum: ['missing', 'too weak', 'right', 'too strong'], description: 'the shade where a wall meets the ground, midday and evening together; say more in faults' },
    like_target: { type: 'integer', description: '0 to 10: how close the terrace walls come to the target picture in the things a game can show' },
    faults: { type: 'array', items: { type: 'object', properties: { what: { type: 'string' }, where: { type: 'string' }, how_much: { type: 'string', enum: ['big', 'middle', 'small'] }, idea: { type: 'string' } }, required: ['what', 'where', 'how_much'] } },
    good: { type: 'array', items: { type: 'string' } },
  },
  required: ['first_words', 'walls_first', 'pale_enough', 'thick_enough', 'top_row', 'foot_shade', 'like_target', 'faults', 'good'],
}

const builderPrompt = (n, last, judged) => `You are making the dry-stone terrace walls of a Godot 4.7.2 city builder BOLDER. This is try ${n} of at most 3.
${n === 1 ? `**Try 1 is far along already**: a helper before you was cut off by a usage limit in the middle of it. His edits are in the checkout (look at git status and git diff; the lead has put them into a commit "safety copy"), his notes in ${S}/walls/NOTES.md, his lab pictures in ${S}/walls/lab*/. His last steps: python3 ${S}/lastwords.py /root/.claude/projects/-home-user/74fc8d24-29ac-5a05-b47e-fdfbbfa1253a/subagents/workflows/wf_2b66c9e7-1c7/agent-af1adfcd7d257b3a5.jsonl 60. Go on from there, do not start over: finish the far version, run it in the real game, take the pictures of the fixed views and return; a fresh judge looks at them next.` : ''}

FIRST read ${S}/ENV.md (how to work on this machine: rules you must keep). Your checkout is ${WT} (branch wt-walls, merged with the newest version, v1.353); your scratch folder is ${S}/walls; your save folder is ${S}/xdg-walls (export XDG_DATA_HOME; it holds the late save as slot "late"). Read chunk D2 in ${WT}/claude/plots-checks-and-cliffs-plan.md word for word, and the plan's rules. Look (Read tool) at the target: ${TARGET}. Its terraces, not its houses or cliffs, are what counts: paler, thicker walls that you notice before the vines. ${n > 1 ? `Read ${S}/walls/NOTES.md: what the earlier tries did, measured and learned.` : `Run the import once: (cd ${WT} && timeout 600 godot --headless --path godot --import). Earlier pictures of the same hill: /home/user/Rio/docs/progress/stone-and-quay/C1-beside-target.jpg, C1-terraces-before-after.jpg, C2-beside-target-and-more.jpg.`}

The code: godot/scripts/terrace_walls.gd (lays the pieces, the top row, the shade at the foot, the vines), godot/data/cliff_look.json blocks "wall", "top" and "shade" (and only those: another helper is changing the block "rock" of the same file on another branch, so leave every other line of that file exactly as it is), godot/scripts/terrace_look.gd, the terrace wall material (look for terrace_mat in scripts/main.gd) and the kit pieces twall_* (godot/kit, made by tools/kit/terrace.py). Do not touch cliffs.gd, cliff shaders or bake_cliffs.gd: they belong to that other helper.

What Adam asked for: paler stone, a heavier top row, more depth, and shade at the foot that still shows in the evening. **No change to the vines, the soil, the height of the steps, or which ground is terraced.** The ground, every rule and every place where something can be built stay as they are: this is drawing only. A wall must not stand out so far that it reaches into a lane, a plot, a building or a yard; the pieces hidden where something is built must still be hidden.

Ideas to weigh (yours to choose; you are the expert):
- Colour first: it is cheap. Compare the wall's brightness in a picture with the soil and the vines beside it, in numbers, and with the same three in the target picture. Paler but not white, a warm grey, each piece a little different, and not all alike on the four islands (own_stone).
- Depth: the face may stand further out or lean, the top row may be deeper and higher and jut over the face so that it throws a line of shade; a second row of larger stones at the foot; joints that read from 60 to 150 m, where a thin joint is lost. Vertices are cheap here, extra draw calls less so: everything is in MultiMeshes.
- Shade at the foot that does not depend on the sun's direction (a soft strip on the ground and on the wall, as now, but stronger and wider in evening light and far off). Look why it is lost in the evening: long low light, tone mapping, the strip's own light, or its strength.
- The far view: from Adam's usual height (about 150 m) walls are a few pixels high. What makes them read there is a pale line above a dark line. Check at 150 m, 80 m and 40 m.

${last ? `The last try (${last.commit}) said: ${last.what}\nIts builder saw these faults: ${JSON.stringify(last.falls_short)}\nA fresh judge who only saw the pictures said: "${judged ? judged.first_words : 'no verdict'}"; walls seen before the vines: ${judged ? judged.walls_first : '?'}; paleness: ${judged ? judged.pale_enough : '?'}; thickness: ${judged ? judged.thick_enough : '?'}; top row: ${judged ? judged.top_row : '?'}; shade at the foot: ${judged ? judged.foot_shade : '?'}; likeness ${judged ? judged.like_target : '?'} of 10; what is good: ${JSON.stringify(judged ? judged.good : [])}; faults: ${JSON.stringify(judged ? judged.faults : [])}. Mend the big ones first and keep what is good.` : ''}

Pictures to finish with, in the PC renderer, 1600x900, the SAME views before and after (before = the same checkout with your changes taken out; take those once and keep them in ${S}/walls/old/): a terraced hill with vines near a town, seen much as in the target (choose it on Capraia near Porto Vecchio or Cala del Ceppo, best with the late save loaded so that houses stand below it), from about 150 m and from 60 m, at midday (11.5) and in the evening (17.5 or so); one from 25 m; and one of a terraced hill on another island. Write down the views in ${S}/walls/NOTES.md so that they stay the same. godot/tests/qa/stone.gd takes --view=name,x,z,yaw,pitch,dist, --qasave=<slot>, --hour= and --out=. Heavy runs only through ${S}/pc.sh (see ENV.md; NEED=8500 with the late save, NEED=5000 without). The machine is busy: plan your runs, many views in one run, and small quick pictures first. Look at every picture yourself beside the target before you finish, and write down plainly what still falls short.

Speed: count draw calls and triangles of the terrace walls old and new, and time old and new taking turns in the PC renderer in a view full of terraces (at least four turns each). If the frame gets more than 5% longer, make it cheaper first.

Every number in cliff_look.json with an "about" text in plain words. Commit your work on wt-walls (never push). Append to ${S}/walls/NOTES.md: what you did, numbers, commands, what to try next. If a single idea has not worked after about an hour, take the best state you have, picture it and return. Your final text is data for the lead, not a message to a person.`

const judgePrompt = (b) => `Look at pictures of a terraced hill from a computer game beside a target picture, and say honestly how the terrace WALLS compare. You do not know how they were made and need not. Do not read code or notes; only look (Read tool) at these files.

The target: ${TARGET}. In it look only at the stone walls of the vine terraces: how pale, thick and solid they are, their uneven top row, the shade under them, and that one sees them before the vines. Leave its houses, cliffs, sky and light aside.
The game's pictures: ${b.pictures.map(p => `\n- ${p.file} (${p.shows})`).join('')}

First, before comparing: in one sentence, what do you notice first on the terraced hill in the game's pictures? Then judge: do the walls catch the eye before the vines do, from the usual height and in the evening too? Is the stone pale enough, the wall thick enough, the top row heavy enough? Is there shade where a wall meets the ground, at midday and in the evening? Does anything look wrong: walls floating or cut off, white or glowing stone, a dark outline that looks drawn, repeated stones, gaps, stones that stick out into a lane or a yard, walls on one island that look like those of another when the ground differs? Name the faults that matter most, biggest first, each with where it is seen and, if you have one, an idea. Be strict: the owner found the walls too weak last time. A game picture will never equal a painted one; do not mark it down for the houses, the sea or the cliffs.`

let last = null, judged = null
let n = 0
const story = []
while (n < 3) {
  n++
  phase('Try ' + n)
  const b = await agent(builderPrompt(n, last, judged), { label: 'terrace walls: build try ' + n, phase: 'Try ' + n, schema: BUILD, effort: 'high' })
  if (!b) { log('Try ' + n + ': the builder did not come back'); story.push({ n, builder: null }); continue }
  log('Try ' + n + ': ' + b.what.slice(0, 160))
  const j = await agent(judgePrompt(b), { label: 'terrace walls: fresh look ' + n, phase: 'Try ' + n, schema: JUDGE, effort: 'high' })
  story.push({ n, built: b, judged: j })
  last = b; judged = j
  if (j) log('Fresh look ' + n + ': "' + j.first_words + '" likeness ' + j.like_target + '/10')
  if (j && j.walls_first && j.pale_enough === 'right' && j.thick_enough === 'right' && j.top_row === 'right' && j.foot_shade === 'right' && !j.faults.some(f => f.how_much === 'big')) break
}

phase('Check')
const check = await agent(`Check and finish chunk D2 (bolder terrace walls) of a Godot 4.7.2 city builder. Read ${S}/ENV.md first (rules for this machine), then chunk D2 in ${WT}/claude/plots-checks-and-cliffs-plan.md, then ${S}/walls/NOTES.md. The work is on branch wt-walls in ${WT}; the version to compare with is the branch godot-v1 at the commit last merged in (git merge-base wt-walls godot-v1; make a second worktree of it under ${S}/walls/before if you need to run it, with git worktree add --detach, and remove it when done). Save folder: ${S}/xdg-walls, slot "late" is a late town of three islands.

You did not build this: check it as somebody who doubts it, and mend what you find (small, safe mends; commit them on wt-walls).
1. Nothing else changed: vines, soil, step heights and which ground is terraced are the same (compare the counts the game prints, "Terrace walls: ...", and read the diff). Only the blocks wall, top and shade of data/cliff_look.json changed in that file.
2. No wall piece, top stone or shade strip lies in a lane, plot, building, yard or piazza (with the late save loaded; place a building beside a terrace wall and look; compare with how it was before: nothing may be worse).
3. Speed: old and new taking turns (at least four turns each, through ${S}/pc.sh), a view full of terraces and the usual town view: frame time, draw calls, triangles. If a frame is more than 5% longer, make it cheaper and measure again.
4. All four islands; the start flag --oldcliffs still brings the old terraces back; no new button.
5. The rule tests that touch terraces, ground and islands (look in godot/tests) and a parse check of every changed script; run the game once in the PC renderer and read the log for shader errors.
6. One before/after picture for the repo: docs/progress/plots-checks-cliffs/d2-terrace-walls.jpg (before beside now, the same views, midday and evening, plain headings, under 600 KB), and the target beside the new hill: docs/progress/plots-checks-cliffs/d2-beside-target.jpg (the target picture is ours, it may be shown).
7. A short text for the version notes (what changed in plain words, numbers, how to turn it up or down, what was checked, what still falls short) in ${S}/walls/README-section.md.
Commit. Return data for the lead: is it ready to publish, the numbers, what you mended, what still falls short.`, { label: 'terrace walls: check and finish', phase: 'Check', effort: 'high', schema: {
  type: 'object',
  properties: { ready: { type: 'boolean' }, commit: { type: 'string' }, speed: { type: 'string' }, nothing_else_changed: { type: 'string' }, mended: { type: 'array', items: { type: 'string' } }, falls_short: { type: 'array', items: { type: 'string' } }, tests: { type: 'string' }, picks: { type: 'array', items: { type: 'string' } }, pictures: { type: 'array', items: { type: 'string' } } },
  required: ['ready', 'commit', 'speed', 'nothing_else_changed', 'mended', 'falls_short', 'tests'],
} })
return { tries: story.map(s => ({ n: s.n, commit: s.built && s.built.commit, what: s.built && s.built.what, falls_short: s.built && s.built.falls_short, judged: s.judged })), check }