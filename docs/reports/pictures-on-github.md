# Picture runs on GitHub's free machines: **yes, it is worth it. The same pictures come back in about 8 minutes instead of 33, they look the same, they cost nothing, and several runs can go at once.**

A trial for chunk C3 of `claude/plots-checks-and-cliffs-plan.md`, 25 December 2026. It is used from now on.

## In short
- The whole game in the PC renderer needs about 9 GB of memory, so only one such run fits on the machine Claude works on. Everything else waits for its turn.
- GitHub lends machines with 4 cores and 16 GB, free for a public repo. Claude sends the game's folder and the command there; the pictures hang on the run's page for three days and are fetched back
  into the same folder.
- Nothing there can write into the repo, nothing is published, and no picture gets into the game by itself.

## The numbers
The same 15 pictures of the late town (five places, at 11:30, 17:30 and 21:30, 1600 x 900, PC renderer, v1.392 with the harbour works and the dry feet), asked for at the same minute here and there.

| | here | on GitHub |
|---|---|---|
| from asking to having the pictures | **33 min** | **7.5 min** |
| of that: waiting for a turn | 28 min | 9 s |
| of that: setting up (fetching the game, Godot, the import) | none | 66 s |
| of that: starting the game and drawing | 5.4 min | 5.8 min |
| of that: sending and fetching | none | 4 s, and up to half a minute until Claude notices that it is done |
| most memory used | 9.1 to 9.4 GB of 16 | 9.4 GB by the game, 10.2 GB of 16 in all |

- **Three different picture runs at once** (18 pictures each: v1.339, v1.394, and a try with lighter house corners): 7.4, 7.6 and 7.9 minutes. They do not slow each other down.
- **Six different checks at once** (all 105 rule tests, the 12 stories, the picture check of a late town, a clean start, a late town for five days in real time, and the whole scripted game): all were back
  after 2.7 to 5.3 minutes. For the version before, the same six took about an hour and a half here, with the queue.
- The very first run took longer to set up (2.5 minutes), because Godot and the import were not kept there yet.

## Do they look the same?
Yes ([side by side](../progress/plots-checks-cliffs/c3-here-and-there.jpg)). On views without sea a dot differs by 0.2 to 1.6 of 255 on average, which nobody can see. With sea it is 2 to 11, because the waves,
the glitter and the boats are never at the same point twice; that is so between two runs on one machine too. The colours of a whole picture agree to within 0.3 of 255 by day, and to within 4 where the glitter on the water
changes.

## What it is used for, and what not
- **Used for:** still pictures, old beside new, films, long scripted games, all rule tests at once, the checks before a version goes out.
- **Not for speed.** Those machines have no graphics card. No time from there says anything about your PC.
- **Everybody can see it**, because the repo is public. So never photos of other people, never anything from `Rio-reference`. Your late town was sent there after a look inside: its words are all the game's own, with
  no names, folders or addresses.
- Small tries that take a minute stay here.

## How it works
`tools/ci/pictures.py` puts the game's folder as it stands, with the command, on the branch `pictures/run2`. The push starts `.github/workflows/pictures.yml`. That machine may only read. `tools/ci/pictures_there.sh` runs the
command with a time limit and gathers what it made. How to use it is in `claude/engine-facts.md`, "Runs on GitHub's machines". The branch is deleted at the end of a piece of work (`pictures.py --tidy`).
