# Borgo: coming back

Written 31 December 2026. If something here does not match what you see, trust what you see and ask Claude.

## 1. Get the game and play it

1. Open GitHub Desktop and choose the Rio repository.
2. Choose the branch **godot-v1** (the "Current branch" button at the top).
3. Press **Fetch origin**.
4. Press **Pull origin**, if it appears.
5. Open **Godot 4.8**.
6. In Godot, import or open the folder **godot** inside the Rio folder. It holds the file project.godot.
7. Wait until Godot has finished loading, then press **F5**.

**If GitHub Desktop shows many changed files:** these are mostly .import files that Godot rewrote by itself. Do not commit them. If they stop you pulling, ask Claude before you press anything that discards or deletes.

## 2. Where everything is

1. The job list: `claude/jobs/README.md`, with one file for each job beside it.
2. The archive of finished jobs: `claude/archive/README.md`.
3. The manual: `docs/manual/README.md`. It was to be joined in the last publish of 31 December. When this page was written, it was still only on the branch `claude/manual`.
4. The guide, for going on alone: `docs/guide/README.md`. Its part 1 begins with playing. Copy your saves now and then.

The job list says rain and rough seas are out in v1.606. When this page was written, godot-v1 on GitHub was at v1.605. So check that the last publish of 31 December happened.

## 3. What you wanted next, in your order

From `claude/jobs/README.md`. On the same day you said: start no job unless I ask for it.

1. First: High faster, `claude/jobs/HI1.md` with `claude/jobs/FPS1.md`. Wait until the PC runs cool.
2. First, with it: the small freezes, `claude/jobs/SMOOTH1.md`. Also waits for a cool PC.
3. Then: fair trade between your towns, `claude/jobs/FAIR1.md`.
4. Very low: the piazza, `claude/jobs/SQUARE1.md`.
5. On hold: house colours (`COLOUR1.md`, `PAINT1.md`), light by pictures (`PICK1.md`), plants (`PLANT1.md`), washing (`WASH1.md`), chimneys (`CHIM1.md`).
6. Good enough for now: harbour reflections, `MIRROR1.md`.
7. Happy to delay: the stonemason (`MASON1.md`), `SHAPE1.md`, `SHIP1.md`, and every other job on the list.

The files in points 5 to 7 are also in `claude/jobs/`. Version 2 ideas and open faults are near the top of the job list.

## 4. First message to paste to Claude

```
I am coming back to Borgo. I am not a computer person, so use plain words.
Read only: docs/COME-BACK.md, claude/jobs/README.md, claude/jobs/rules.md, and then
the file of the one job I name. Where they differ, what I say now goes first.
Do not read the old handoffs, run sheets or the archive unless I ask.
Start from the newest origin/godot-v1.
Lean rules: one job at a time, on its own branch. No helpers or subagents.
Run only the tests the job can reach. Run one whole check at the publish.
Start no job until I tell you to. A question from me is not a go.
My job today is:
```

## 5. How a job becomes a version

1. The job is built on its own branch.
2. Only the tests the job can reach are run while building.
3. When it is ready, the whole check is run at the publish.
4. The job is joined into **godot-v1** and given the next version number.
5. GitHub runs its tests on every push to godot-v1 that changes the game or its test tools. A green tick is good. A red cross is a fault to look at. The file is `.github/workflows/tests.yml`.
6. Then you pull godot-v1 (part 1) and play it.

Not known: whether GitHub's own run covers everything meant by "the whole check". Ask Claude at the publish. Also not known: the exact names of the buttons in your copy of GitHub Desktop and Godot.
