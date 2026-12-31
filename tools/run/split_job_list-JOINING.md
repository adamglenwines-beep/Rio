# Joining the split job list (for tonight's last publish, about 7:30 PM Sydney, 31 Dec 2026)

Adam said yes to this split on 31 Dec, 10:05 AM. It changes no game code.

**Run the script, do not apply the patch.** The list changes again tonight (OPEN1 is added, finished jobs are ticked), and the patch (it is not on the side branch) is only what came out for v1.602. The script cuts whatever the list holds at that moment.

Do it last, when every other job of the publish has been ticked in `claude/plots-checks-and-cliffs-plan.md`:

1. Merge the side branch `claude/job-list-split` into the publish clone. It adds only `tools/run/split_job_list.py` and this note.
2. `python3 tools/run/split_job_list.py .` (on Windows: `python`). It needs nothing installed and takes a second.
3. Go on only if the first line says `PROVED: all ... lines`. On `NOT PROVED`, or any other stop, leave the split out of the publish and tell Adam. In that case remove nothing else: the old list is untouched.
4. Commit what it made together with the rest:
   - new: `claude/jobs/README.md` (the index), `claude/jobs/rules.md`, `claude/jobs/<JOB>.md` for each open or parked job, `claude/archive/job-list-2026-12-31.md`, `tools/run/split_job_list.py`
   - one rule added to `CLAUDE.md`, one line for each finished job added to `claude/archive/README.md`; nothing taken out of either.
5. Look once at the index: a job that went out tonight must not be in it.

If tonight's jobs were not ticked in the old list before the split, tick them there first. After the split nothing is ticked in the old list any more.

It stops by itself if `claude/jobs/` is there already, so it cannot write over later work.

## The old list stays

`claude/plots-checks-and-cliffs-plan.md` is only read. It stays as it is until Adam says otherwise. The split works with it in place: the new rule in `CLAUDE.md` tells every session not to read it. Later it could shrink to one line that points to the index; that needs Adam's yes. Older notes (`claude/README.md`, `PROGRESS.md`, the handoff of 30 Dec) still name the old list; the rule says that it goes above them.

## What the proof is

Each piece of the old list stands between two marks with its line numbers. After writing, the script reads the new files back from the disk, lays the pieces in order and compares them with the old list, byte for byte. Tried: a changed letter in one file makes it fail; a list with OPEN1 added and BRUSH1 and SHIP1 ticked works; Windows line ends work. `--check` repeats the proof without writing, as long as nobody has edited the new files.

## Worth knowing

- "Needs first" comes from each job's own first line, plus a few notes by hand from "The order" (`NOTE` and `NEEDS` at the top of the script).
- `rules.md` is about 26,000 bytes: rules that every session read until now, word for word. It is read once at the start of a chat that builds. Some of it is about the run of late December and could be shortened later, with Adam.
- NEIGH1 is ticked in the old list, but its line says that trade and growth are still to do, so it is in the index as begun.
