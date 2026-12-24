export const meta = {
  name: 'old-switches-out',
  description: 'S1, prepared on side branches: takes out the 127 old switches of groups A to K, one commit a group. First the checks that prove nothing changed, two builders, then a doubting look at every group',
  phases: [
    { title: 'Tools', detail: 'picture words, a scene list, the Test tools check, a search for names that went' },
    { title: 'Take out', detail: 'two builders, one commit a group' },
    { title: 'Doubt', detail: 'a fresh look at every group, mends' },
  ],
}

const S = '/tmp/claude-0/s/327723596098/scratchpad'
const T = S + '/s1'

const COMMON = `The game is a Godot 4.7.2 city builder ("Borgo") in godot/ of the repo Rio. FIRST read ${S}/ENV.md (how to work on this machine: rules you must keep; the sections further down win over the ones above). Then in the checkout: "Part S" (chunk S1) in claude/plots-checks-and-cliffs-plan.md word for word, with "Rules for the run"; and docs/reports/old-switches.md: "How to read the lists", the tables of your groups, "What I decided", and the last section "For the session that takes them out".

What S1 is: the owner, Adam, said yes to taking out every switch of the report's groups A to K (126 are left: "Pots by rule" went earlier). **The new way stays exactly as it is now. Only the switch, the old way behind it, its button, its start flag, its line in the data, its help text and its words in TUNING.md and CLAUDE.md go.** Groups L to Q ("In doubt") and "Should stay" are left alone, and so is every switch that came after v1.346 (--oldrows and plots.json "tidy", --blockcliffs, --oldcliffs, --freshold, --oldgozzo, --nonet, --oldways and whatever else a table of groups A to K does not name).
S1 is published only after another chunk (F3) has moved plot_field.gd into five files, by a script. You work on the code as it is now (v1.364), on side branches; the lead puts your commits on the finished code later, so: one commit a group, small and clean, no moving or renaming or tidying of anything else, no reformatting. Other helpers are changing the small fishing boats (_sail_boats, gozzo, net), the cliffs and the terrace walls at the same time: touch those places only where a switch of your groups sits in them.
You run on v1.364: checkouts ${'`'}/home/user/wt/s1a${'`'} (branch wt-s1a), ${'`'}/home/user/wt/s1b${'`'} (branch wt-s1b), and two copies for checks, ${'`'}/home/user/wt/s1a-chk${'`'} and ${'`'}/home/user/wt/s1b-chk${'`'} (no branch; put a commit there with git checkout --detach <commit>, import, and run the long checks there while you go on editing). All four are imported and ready.`

const TOOLS = {
  type: 'object',
  properties: {
    ready: { type: 'boolean' },
    what: { type: 'string' },
    commands: { type: 'string', description: 'the exact commands, as in TOOLS.md' },
    stable: { type: 'string', description: 'what is the same from run to run and what had to be left out, and why' },
    test_tools_commit: { type: 'string', description: 'the commit on wt-s1a that puts the Test tools check into godot/tests/qa' },
    falls_short: { type: 'array', items: { type: 'string' } },
  },
  required: ['ready', 'what', 'commands', 'stable', 'test_tools_commit', 'falls_short'],
}

const GROUPS = {
  type: 'object',
  properties: {
    groups: { type: 'array', items: { type: 'object', properties: {
      group: { type: 'string', description: 'its letter in the report' },
      commit: { type: 'string' },
      out: { type: 'integer', description: 'how many switches went' },
      left_in: { type: 'array', items: { type: 'object', properties: { name: { type: 'string' }, why: { type: 'string' } }, required: ['name', 'why'] } },
      lines: { type: 'string', description: 'lines taken out and put in, from git show --shortstat' },
      tests_changed: { type: 'string' },
      checks: { type: 'string', description: 'what was run on exactly this commit and what it said; what was only read' },
      looks: { type: 'string', description: 'for groups that touch what is seen: how you know the pictures are the same' },
      risk: { type: 'string', description: 'the place you are least sure of' },
    }, required: ['group', 'commit', 'out', 'left_in', 'lines', 'tests_changed', 'checks', 'looks', 'risk'] } },
    notes: { type: 'string', description: 'what the lead must know when he puts these commits on newer code: likely clashes and how to join them' },
    falls_short: { type: 'array', items: { type: 'string' } },
  },
  required: ['groups', 'notes', 'falls_short'],
}

phase('Tools')
const toolsPrompt = `You build the checks for a big job in a game's code: taking out old switches so that **nothing at all changes** in the game. ${COMMON}

Your part: the checks, not the switches. Work in /home/user/wt/s1a-chk and /home/user/wt/s1b-chk for running (another helper is editing in /home/user/wt/s1a: do not change files there; hand your one commit for the repo over as described below). Scratch folder: ${T} (exists). Save folder: ${S}/xdg-s1tools (copy the late save there as ENV.md says). Make these, small and sturdy:

1. **${T}/words.gd + ${T}/words.sh DIR LOG [flags]: the pictures' words.** The plan asks for "the A5 picture check, with the same pictures as before the group". godot/tests/qa/redraw.gd makes 25 changes to a late town and, after each, compares what is drawn with a full redraw (PlotField._f2_outputs() gives one md5 for each step). Make a script of the same 25 changes (extend res://tests/qa/redraw.gd; --qa= takes an absolute path to a script outside the project) that also prints, after each change, one word for each step and one for all together, and at the end one word for the whole run, so that two versions of the game can be held against each other. It must also still say "0 faults" as the original does. Run it through ${S}/room.sh 3600 as ${S}/f3check.sh does for the picture check.
2. **The scene list**: the words above do not see materials, colours, light or water. So, on the late save, with time standing still (game paused, --fixed-fps, a fixed number of frames), write one plain line for each thing that is given to the graphics card: every visible MeshInstance3D, MultiMeshInstance3D, light, decal, WorldEnvironment (all of its values) and camera attribute: its place in the scene (names can change from run to run: use class and place), mesh (file, or a hash of its points as _f2_mesh does), counts, and for each material: class, shader file or a hash of its code, every parameter (numbers and colours rounded; pictures by file, or a hash of their pixels when made in code, each picture worked out once), the global shader parameters, and the size and shaders of the compositor effects if there are any. Sorted, into a text file. The same for the open Test tools panel and the main screen's words (every visible Label and Button with its text and tooltip), in a second file. ${T}/scene.sh DIR OUT [flags] runs it; ${T}/scenecmp.py A B names what differs, in few words. An old switch that is off today and goes for good must leave this list exactly as it was (but for the buttons that went).
3. **godot/tests/qa/test_tools.gd (goes into the repo): "Test tools opens and every button left in it works".** On a small town or the late save, in a window with 3D switched off: it opens the panel as a player does, lists every button in it (words, on or off), presses each one (as many times as it has states, so that it ends where it began), waits a moment, and checks: no script error (it counts them by its own log or leaves that to the runner), the button is still there, its words came back to what they were, and the game still answers. Buttons that leave the scene, end the game, open a file window or start a very long job are named in a short list at the top with the reason and are only looked at, not pressed. It prints one line a button and at the end "Test tools: N buttons, M pressed, F faults: PASS/FAIL". Under four minutes. ${T}/testtools.sh DIR LOG runs it. Commit this one file (and its .uid) alone, with a comment that says what it is for and the command, in s1a-chk on a new local branch s1-tools (git switch -c s1-tools there, commit, then leave that checkout on it); the builder of wt-s1a takes it over with git cherry-pick.
4. **${T}/names.py DIR [GROUPS]: do the names that went still stand anywhere?** Reads the report's tables: each start flag, button text and data line of a group (a switch can have several), plus whatever ${T}/names/<GROUP>.txt holds (one name a line; the builders write the code names there: variables, functions, data keys). Searches the whole checkout except old notes: PROGRESS.md, REVIEW.md, godot/README.md, docs/progress*, docs/progress-archive, docs/reports/old-switches.md, docs/mockups, claude/*.md, claude/*.patch, and the browser game (src/, index.html, data/ at the top). Whole words only (--gather is not --nogather). For data lines it opens the JSON and says whether the key is still there. It prints file:line for each one found, and "none left" for a clean group.
5. **${T}/fresh.sh DIR NAME**: the scripted game his way (tools/run/fresh_start.sh through ${S}/room.sh 2300) and whether its two words are still b6e431e5e8c3fbc2e639d7dad8855342 and 2bde04a47f37ef44a3f0027436722583 (see ${S}/f3check.sh, which does it already); **${T}/tests.sh DIR NAME [names]** = ${S}/tests_in.sh.

Prove your tools: run words, scene and Test tools twice on v1.364 (once in each -chk copy) and show that the two runs say the same; where something differs from run to run, find out what (a clock, a random number, the sea's movement, a name) and hold it still or leave it out, and write down which. Then prove that they **do** notice a change: once with a start flag such as --plainwalls, once with --nopaleroofs, once with --nofill. Keep the "before" record of v1.364 in ${T}/before/ (words, scene list, list of the buttons).
Write ${T}/TOOLS.md: for each tool the command, how long it takes, what it needs, what it does not see. Tell others early: write TOOLS.md as soon as the first tool works and add to it. Run at most one window at a time. Aim to have words.sh, names.py and testtools.sh ready within an hour. Your final text is data for the lead.`

const builderPrompt = (who, wt, chk, br, groups, extra) => `You take old switches out of a game's code. ${COMMON}

Your checkout is ${wt} (branch ${br}); for long checks use ${chk}. Your groups, in this order: **${groups}**. Your save folder is ${S}/xdg-s1${who} (copy the late save there as ENV.md says); scratch folder ${T}/${who}. ${extra}

For each group, one after the other:
1. Look at every switch of the group again before it goes: find every place that reads or writes it (the variable, not only the flag): godot/scripts, godot/tests (rule tests, tests/play, tests/qa), godot/data, godot/shaders, tools/, TUNING.md, CLAUDE.md, saves (a switch kept in the save file goes from saving and loading too). The report was read at v1.346: if something added since then needs the switch or the old way, leave that switch in and say why.
2. Take it out: put the new way in place of the question ("if new: A else: B" becomes A, not indented more than it needs), take the old way's functions, variables, constants, pictures and numbers away when nothing else uses them (search each name; a function that a test, the valley test ground or the first test town still uses stays), the button and its entry in ui.json test_groups, the start flag, the "on" line and the old way's own numbers in the data, and the words about switching in the "about" and help texts, so that each text still reads well and still explains the numbers that stay. **Keep the new way's numbers.** A default in code that a missing data line falls back on must be the new way. Watch for: a switch that is on in the data but off in the code's default; two switches in one condition; a value that is also a tuning number; "static var" kept over a new game (tests/qa/new_game.gd has a list of names); a flag that is a part of another flag's name.
3. Tests: where a test compares old with new, keep the half that tests the new way, and keep it a real test (it must be able to fail). A test that only tested the old way goes. Say in the commit which.
4. Write the code names that went (variables, functions, data keys) into ${T}/names/<GROUP>.txt, one a line, for the search.
5. Check, cheapest first: parse check of every changed script; the import (after deleted files or pictures); ${T}/names.py; the rule tests that touch it. Commit ("S1 <letter>: ..." in plain words, with the two lines ENV.md asks for). Then in ${chk} at that commit: all rule tests, the scripted game with the same two words, the pictures' words, and for groups that touch what is seen the scene list, against ${T}/before (the tools' maker writes ${T}/TOOLS.md, where the commands are; it may take an hour until all are there; until then ${S}/f3check.sh DIR NAME does tests, scripted game and picture check). To spare the machine you may run these long checks once for two or three groups together and look at each group alone only when something differs. Go on with the next group while they run.
6. If a group does not give the same game after two tries, put that group (or the one switch that causes it) back, write down why, and go on.

Commit after each group; never leave more than half an hour uncommitted. If a mend to an earlier group turns up later, commit it as "fixup! S1 <letter>: ..." (the same first line as that group's commit), so that the lead can fold it in. Write short notes in ${T}/${who}/NOTES.md (done, half done, commands). Also write ${T}/readme/<GROUP>.md: three to eight short lines in plain words for the version notes: what can no longer be switched back, how many lines went, what was checked (and what not), which switches stayed and why; no jargon. Your final text is data for the lead.`

const doubtPrompt = (who, wt, br, built) => `Somebody took old switches out of a game's code; you doubt that nothing changed. ${COMMON}

You did not write this. Branch ${br} in ${wt}; its builder reports: ${JSON.stringify(built).slice(0, 9000)}
For every group, read the whole diff (git show <commit>) slowly, next to the report's table, and look for:
- the new way changed: a condition folded the wrong way, a default that was the old way, a number of the new way lost or changed, an order of calls that mattered, something the old way did that the new way needed too (setting a variable, making a node, freeing a picture);
- something still asks for what went: a script, a test, a shader parameter, a tool under tools/, a data key read with a default (get("x", ...)) that now silently gives the default;
- a switch of the group that was forgotten, or one taken out that is not in groups A to K;
- a test that can no longer fail, or a check that was cut too far;
- texts ("about", help, TUNING.md) that no longer make sense.
Try the riskiest places in the game or with a small script. Run ${T}/names.py for each group, and the checks of ${T}/TOOLS.md that nobody has run yet on the last commit (all rule tests, scripted game, pictures' words, scene list, Test tools). Mend what you find in ${wt}, small and safe, each as "fixup! S1 <letter>: ..." with the same first line as that group's commit. Bring ${T}/readme/<GROUP>.md up to date where it no longer holds. Return for each group what you found, what you mended and whether it may be published; your final text is data for the lead.`

const VERDICT = {
  type: 'object',
  properties: {
    groups: { type: 'array', items: { type: 'object', properties: {
      group: { type: 'string' }, may_go: { type: 'boolean' }, found: { type: 'array', items: { type: 'string' } }, mended: { type: 'array', items: { type: 'string' } }, open: { type: 'array', items: { type: 'string' } },
    }, required: ['group', 'may_go', 'found', 'mended', 'open'] } },
    last_commit: { type: 'string' },
    checks: { type: 'string' },
  },
  required: ['groups', 'last_commit', 'checks'],
}

const A = { who: 'a', wt: '/home/user/wt/s1a', chk: '/home/user/wt/s1a-chk', br: 'wt-s1a', groups: 'K, J, I, E, B, D', extra: 'Begin with K; the tools helper runs in s1a-chk during the first hour, so do your long checks there only after TOOLS.md says that it is done, and take over its commit (branch s1-tools) with git cherry-pick as soon as it is there.' }
const B = { who: 'b', wt: '/home/user/wt/s1b', chk: '/home/user/wt/s1b-chk', br: 'wt-s1b', groups: 'G, C, F, A, H', extra: 'Group H comes last, and only when chunk D2 (the terrace walls) is on the local branch godot-v1 (look in its log for "D2"; the lead publishes it within a few hours): then merge godot-v1 into your branch first. If D2 is not there when you reach H, hand in without H and say so.' }

const toolsRun = agent(toolsPrompt, { label: 'S1: the checks', phase: 'Tools', schema: TOOLS, effort: 'high' })
const side = async (x, first) => {
  if (first) await first
  const built = await agent(builderPrompt(x.who, x.wt, x.chk, x.br, x.groups, x.extra), { label: 'S1: take out ' + x.groups, phase: 'Take out', schema: GROUPS, effort: 'high' })
  if (!built) return { side: x.who, built: null }
  log('Side ' + x.who + ': ' + built.groups.map(g => g.group + ' ' + g.out).join(', '))
  const doubt = await agent(doubtPrompt(x.who, x.wt, x.br, built), { label: 'S1: doubt ' + x.groups, phase: 'Doubt', schema: VERDICT, effort: 'high' })
  return { side: x.who, built, doubt }
}
const [tools, a, b] = await parallel([() => toolsRun, () => side(A, null), () => side(B, toolsRun.catch(() => null))])
return { tools, a, b }
