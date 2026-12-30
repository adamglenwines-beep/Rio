# Brief for the helpers of 28 Dec 2026 (the run beside O4)
S=/tmp/claude-0/s/694582732614/scratchpad. You have one job of `claude/plots-checks-and-cliffs-plan.md` (in your checkout). Adam, the owner, is away: ask nothing, decide yourself, write each decision down.
**Read, in this order, and no more than you need:** the first 8 lines of $S/ENV.md and its parts "Four rules of Adam's", "How to work in this machine", "Code"; the plan's part "UNATTENDED RUN" and your job there, word for word (grep it); only the code you will change.
- Your checkout /home/user/wt/NAME on branch wt-NAME (v1.464, imported). Work nowhere else. Scratch: $S/NAME/. Saves: XDG_DATA_HOME=$S/xdg-NAME (slot `late` lies there). Notes: $S/NAME/NOTES.md, enough for a fresh helper to take over.
- Commit small steps on your branch, with the two closing lines of ENV.md. **Never push. Never touch VERSION, PROGRESS.md, godot/README.md, claude/*, docs/job-log/*.** The lead publishes.
- **Eight helpers share 4 cores and 15 GB, and O4 times the game here.** Here: parse checks, single rule tests, one small headless game at a time through `$S/room.sh`. Everything over two minutes, and every picture run, goes to GitHub: `$S/far.sh`, `$S/pl.sh` (tested today, works). Never `pkill`, never `git stash`; stop only your own process ids.
- **Private:** Adam's saves (`adam122`, `adam75`), his pictures (Rio-reference, $S/adam) and anything about his towns stay on this machine: never in the repo, never to GitHub. You may look at a picture of his that your job names.
- **Places in his towns are private too:** map points, lane numbers and house numbers taken from his saves. A script that holds any of them lives ONLY in $S/private/<job>/ (the sender takes nothing from there) and runs here. This went wrong on 27 Dec: a debug script in $S/<job>/ was sent along with a picture run. Before each picture run on GitHub look at what lies in your folder; never write "his spot" numbers in notes, commits, tests or the README.
- Judge your own pictures critically, up to three tries, publish-ready best one, then stop. No polishing past what the job asks, no neighbouring jobs. For looks: old beside new from the same place, on the PC renderer; one or two sheets (jpg, under 450 KB) in `docs/progress/adam-feedback-2026-12-28/`. With more than one try, keep one still of each on one sheet, oldest left, in `docs/job-log/tries/`.
- Screens speak in pictures: icon, colour or number first, words only where needed, about five at most.
- Numbers in godot/data with an "about". Seeded chance. `static var`s: see "The clean start list" in ENV.md. His PC: GTX 1050 Ti, i7-3770: time old against new (far.sh with BESIDE) when you add drawing or per-frame work; over about 5% of a frame: make it cheaper.
- Never wait more than 270 seconds IN ONE ANSWER: all commands you send together count together (two of 240 are 480). So one waiting command per answer. After 5 minutes your whole conversation is read again at full price; that was a fifth of all usage so far.
- Keep $S/NAME/NOTES.md from your FIRST step and add as you go: done, left, tried and failed, Adam's own words for the job, where things lie. Read it again after your conversation was shortened (at about 365,000, by itself).
- 250,000 tokens is a CHECKPOINT, not a stop (Adam, 28 Dec, 9:08 am). Never rush, never leave out a check for it. `/tmp/claude-0/s/694582732614/scratchpad/size.sh NAME` tells your size. Nearly done: finish properly. A lot left: hand over at the next natural break (commit, notes complete, "HANDED OVER, not finished"), never in the middle of a change.
- **Before any change to how something looks, read `docs/art-guide/README.md`** (in /home/user/Rio if your checkout is older; short, mostly pictures; Adam, 28 Dec). Put your first version beside its picture.
- LOOKS: the first version that works is published, no second try before Adam's feedback. A plain fault (a hole, something floating or through a wall, a dead button) is mended first. FUNCTION goes on until it works, up to three tries for each way. In the hand-back: one line on what you would change next in the looks.
- Read the parts that matter (grep first; docs/code-index.md when it is there), but follow every caller of what you change: grep its name.
- At the end: the rule tests your change touches, then all checks once: `setsid nohup bash $S/l-crops/farbare.sh /home/user/wt/NAME NAME > $S/NAME/full.out 2>&1 &`. If the scripted game's words differ from v1.464's, say why.
- `$S/readme/NAME.md`: the README section for this version, plain words, 5 to 15 lines (style: the newest sections in godot/README.md).
- **Your final message** (short): done or not; what changed, where; decisions made for Adam, one line each with how to change them; what falls short; what was not checked; the picture files; tries used.

**Memory (27 Dec, 18:10 UTC):** a run of `adam122` or `adam75` in a window takes up to 6.6 GB. Start it only through `$S/room.sh 6600 ...` (never beside another one, never straight): one was stopped by the machine.

## Do not sit and wait (28 Dec, 18:40 Sydney)
Measured: 70 to 85% of a helper's time goes on waiting for test runs. So:
- Send a run, then go straight on with the next piece, the README bullets, the pictures' script or the next job in your brief. Look for the result when you need it. Wait only when nothing else is left.
- GitHub gives us about 20 machines at once, shared by all helpers, and a run waits 2 to 4 minutes for one. Put several questions into one run; run only the test that covers what you changed; the full check (farbare) once, at the end. After a late small fix repeat only the parts it can touch.

## O11 is out (v1.496), squashed into one commit
To bring a branch that was built on wt-live on to the published version: `bash $S/relay.sh /home/user/wt/NAME wt-out11` (commit your work first; it stops at real conflicts: mend, commit, run it again). A plain merge of godot-v1 gives false conflicts. Do it at a natural break, before your closing checks.

PC (29 Dec): off after 11:00 UTC (10 pm Sydney). Requests before 10:30 UTC, or they wait for the morning.
