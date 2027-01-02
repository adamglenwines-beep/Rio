# DEMO-MUSIC2

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** Stuck, left out: no music added. The cloud machine cannot reach archive.org, Wikimedia Commons or Musopen (its network settings refuse them, 2 Jan 2027). Needs Adam's answer (see Questions)
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** M
- **Session:** 2 Screens, order 6
- **Version run:** not yet

## Adam's words (Details)

Find more music, including some longer pieces (eg 10 minutes). Focus should be relaxing, Italian classical

## Notes to self / Adam to do

Listen and say yes or no to each piece.

Adam's newest word (2 Jan 2027): "Add the music straight away instead". So the pieces go into the game at once, without waiting for him to listen first.

## What Claude found / how to do it

The game repo is public: only music free to share (public domain or open licence), with the licence noted in the credits. Offer pieces for listening first.

## Done when

Adam has approved each piece. Licences are in the credits.

## Log

- 2 Jan 2027: put in the repo from the sheet. Nothing built yet.
- 2 Jan 2027: tried to build (session 2 helper). Stuck at the download: the cloud machine's network refuses archive.org and commons.wikimedia.org (HTTP 403 from its proxy), the two places the ten pieces came from. Nothing was added to the game. What is ready:

## Ready for when a download works

- `tools/sound/add_music.py`: one command a piece. It takes the downloaded file and a few lines about it (title, composer, players, licence, the file's page), makes the mp3 (160 kbit/s, as the others), adds a short fade only where a recording starts or ends loud, measures the loudness and sets `gain_db` so it plays as loud as the others (-27.5 LUFS), writes the `.licence.txt`, and adds the piece to `godot/data/music.json` (with title, composer and minutes for MUSIC1's name) and to `godot/data/credits.json`. Tried on a copy with an existing piece: the numbers came out as the ones already measured. Then `godot --headless --path godot --import` once, commit only the new files, and run `tools/run/tests.sh music`.
- `godot/tests/music_test.gd` now allows files up to 20 MB (it was 5), so a 10-minute piece passes.

## Pieces found so far (licence read on each page, 2 Jan 2027; not downloaded, not measured)

| Title | Composer | Minutes | Source | Licence |
|---|---|---|---|---|
| The Four Seasons, Spring: Largo (John Harrison, violin; Wichita State University Chamber Players) | Antonio Vivaldi | 2:52 | Wikimedia Commons, File:Vivaldi_-_Four_Seasons_1_Spring_mvt_2_Largo_-_John_Harrison_violin.oga | CC BY-SA (1.0 to 4.0) |
| Oboe concerto in C: Andante (Advent Chamber Orchestra) | Antonio Vivaldi | not shown | archive.org, Selections_from_the_2005-2006_Season-12519, track 08 | CC BY-SA 3.0 US |

Not yet found: pieces of 8 to 12 minutes with a free recording. Most free old records (78s) are under 5 minutes a side, so the long ones must be newer recordings under an open licence (Musopen, the Free Music Archive, Commons). This needs a search where those sites can be reached.

## Questions for Adam

1. The cloud machine cannot reach archive.org or Wikimedia Commons. Can these two be allowed in its network settings? If not, the pieces would have to be downloaded on your PC.
- 2 Jan 2027: left out of session 2 (stuck: the cloud machine's network settings refuse archive.org, commons.wikimedia.org, upload.wikimedia.org and musopen.org). The helper `tools/sound/add_music.py` is ready for when pieces can be downloaded.
