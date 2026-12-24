export const meta = {
  name: 'finish-c1-e2-e3',
  description: 'Finishes the two tool jobs that were cut off (C1 scripted game his way, E2 carriers hold goods), one after the other, then E3 (boats pass through each other less)',
  phases: [{ title: 'C1' }, { title: 'E2' }, { title: 'E3' }],
}
const S = '/tmp/claude-0/s/327723596098/scratchpad'
const L = '/root/.claude/projects/-home-user/74fc8d24-29ac-5a05-b47e-fdfbbfa1253a/subagents/workflows'
const OUT = {
  type: 'object',
  properties: {
    id: { type: 'string' },
    state: { type: 'string', enum: ['done', 'part', 'skipped'] },
    why: { type: 'string', description: 'for part or skipped: why' },
    last_commit: { type: 'string' },
    title: { type: 'string', description: 'version title in a few plain words' },
    readme: { type: 'string', description: 'the text for godot/README.md: 4 to 9 bullet lines in the style already there: what changed, numbers and files, how to switch off or tune, what was checked, what falls short' },
    progress: { type: 'string', description: 'two or three plain sentences for PROGRESS.md' },
    picks: { type: 'array', items: { type: 'string' }, description: "every choice made where the plan is silent (Claude's picks)" },
    pictures: { type: 'array', items: { type: 'string' } },
    tests: { type: 'string', description: 'what was run, with the numbers it printed' },
    speed: { type: 'string' },
    falls_short: { type: 'array', items: { type: 'string' } },
    for_the_lead: { type: 'string', description: 'commands, flags, files: what the lead must know to merge and use it' },
  },
  required: ['id', 'state', 'last_commit', 'title', 'readme', 'progress', 'picks', 'pictures', 'tests', 'falls_short', 'for_the_lead'],
}
const base = `You are one of a few helpers finishing a long run on "Borgo", a Godot 4.7.2 city builder. FIRST read ${S}/ENV.md to its end (rules for this machine that you must keep: your own checkout only, never push, never ask, time limits, the shared lock for heavy runs, commit every half hour, spare with words). The brief is /home/user/Rio/claude/plots-checks-and-cliffs-plan.md (read it THERE): "Rules for the run", "What Adam decided", "Not in this run", and your chunk word for word. Never edit VERSION, PROGRESS.md, godot/README.md or the plan file. Adam, the owner, is away and not a developer: never ask, decide, note each decision as a pick. Your final text is data for the lead.
`
const one = async (ph, label, prompt) => {
  phase(ph)
  const r = await agent(base + prompt, { label, phase: ph, schema: OUT, effort: 'high' })
  log(label + ': ' + (r ? r.id + ' ' + r.state : 'did not come back'))
  return r
}
const c1 = await one('C1', 'C1: scripted game his way, finishing', `
YOUR CHUNK: **finish C1 ("The scripted game draws its own plots", tools only)** in the checkout /home/user/wt/script (branch wt-script). Scratch folder ${S}/script, save folder: export XDG_DATA_HOME=${S}/xdg-script (look which one the scripts in the scratch folder use).
It was built by one helper, checked by another who doubted it, and a third was mending what the check found when a usage limit cut him off. What he was told to mend and what the check proved: the last lines of ${L}/wf_8f89ea01-de9/journal.jsonl (a line of JSON for each result: the second "result" about C1 is the check). His last steps: python3 ${S}/lastwords.py ${L}/wf_8f89ea01-de9/agent-a5b80ad627c838ead.jsonl 90. Commits of the branch: git log --oneline 6a06bbdd..HEAD; and an edit in godot/tests/qa/stories.gd that is not committed (one more story: a pause before the next family).
Do, in this order: (1) go through the check's list and see for each fault whether it is mended, with proof; mend what is left. (2) Finish or drop the uncommitted story (it must pass, and be quick). (3) Merge the published game: git merge godot-v1 (v1.350 or later: new planner for rows of houses in scripts/plot_rows.gd; mind that later versions change plots.json -> rows again), import, and then git merge wt-map (F1, one walking map; the lead publishes it next). (4) Play his way twice, one after the other: PASS both times and the same numbers to the last one; the old way behind --freshold: PASS, and the numbers of v1.339 except where a chunk of this run says why not (find out which, by running the same old way on godot-v1 without your branch if they differ); breaking the approve button on purpose in a scratch copy: FAIL, soon and clearly. (5) tools/run/stories.sh all, tools/run/redraw_check.sh, --drawtest, and all rule tests. (6) TUNING.md, tools/run/*.md or CLAUDE.md lines that name the flags are right.
Report id "C1", last_commit = the last commit of the branch.`)
const e2 = await one('E2', 'E2: carriers hold goods, finishing and doubting', `
YOUR CHUNK: **check and finish E2 ("People who carry have something in their hands")** in the checkout /home/user/wt/tools (branch wt-tools, five commits "E2: ..." on top of 024ea78a or so). Scratch folder ${S}/tools, save folder: export XDG_DATA_HOME=${S}/xdg-tools.
It was built by another helper who was cut off by a usage limit in his last checks. Read ${S}/tools/NOTES.md, part E2 (where things are, tools, what was learned). His last steps: python3 ${S}/lastwords.py ${L}/wf_3ca08bb5-556/agent-a6f65d7ef723edce2.jsonl 60. Not committed: docs/progress/plots-checks-cliffs/e2-walk.jpg.
You did not build it: doubt it. Read the diff (rules apart from drawing, numbers in data with an "about", nothing left behind, comments in plain words, no new Test tools switch). Merge the published game (git merge godot-v1), import, run tests/hand_loads_test.gd, all rule tests, the stories; a day of the late save played without pictures with a save and a load in the middle: what the hands show is what the rules say is carried, and empty hands where nothing is (his script for that is in the scratch folder). Pictures in the PC renderer: from Adam's usual height and close by, from two sides, walking (look at what is there first; make only what is missing); one before/after sheet in docs/progress/plots-checks-cliffs/ (v1.339 beside now). Time a frame with many people on the late save, old (the commit before E2) and new taking turns: not more than 5% longer. **The people themselves were not to be remade or recoloured**: prove that somebody with empty hands is drawn exactly as before (same picture).
Report id "E2", last_commit = the last commit of the branch.`)
const e3 = await one('E3', 'E3: boats pass through each other less', `
YOUR CHUNK: **E3: boats pass through each other less** in the checkout /home/user/wt/tools (branch wt-tools, on top of E2). Scratch folder ${S}/tools/e3, save folder: export XDG_DATA_HOME=${S}/xdg-tools. About ten moments a day over all boats now. First measure it (is there a check already? grep godot/tests and godot/tests/qa for boats crossing; else write one: over some whole days of the late save, without pictures, count the moments when two hulls overlap, by kind of boat and place, with how long and how deep). Try leaving and arriving times and slightly different ways first (keep right, a side step where two ways meet, waiting before a berth). **No change to the catch or to trip rules.** The same day must give the same picture (seeded from place and day, no plain random). Two tries at most, then keep the part that works. Say the number before and after over the same days, and the longest overlap. A picture or a small map before/after in docs/progress/plots-checks-cliffs/. Rule tests that touch boats, sea ways, moorings. Time it: a frame and a whole-town redraw not more than 5% longer.
Report id "E3", last_commit = the last commit of the branch; nothing of E3 may be in a commit before E2's last one.`)
return { c1, e2, e3 }
