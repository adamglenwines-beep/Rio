# DEMO-MUSIC2

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** Built on branch claude/demo-music2, not yet published (3 Jan 2027). Nine pieces added, three of them long (7.5 to 10 minutes)
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** M
- **Session:** 2 Screens, order 6
- **Version run:** not yet (built on v1.620)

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

- 3 Jan 2027: built (session 2b helper): 9 pieces from archive.org added; see Built below.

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

## Built (3 Jan 2027, session 2b helper)

Adam allowed archive.org and Wikimedia Commons in the cloud machine's network. Commons answered every request with "too many requests" (HTTP 429) all session, so every piece below is from archive.org. Musopen was not used.

Each licence was read on the file's own archive.org page. Only recordings that are public domain (US records of 1915 to 1923, from the Library of Congress National Jukebox or a 78 rpm transfer) or under CC BY / CC BY-SA, given by the players or their publisher, were taken. Pages that mark modern commercial records as "public domain" (for example Baby Einstein, "Les génies du classique", a Via Nova Quintet LP) were left out: their licence is not believable.

| # | Title | Composer | Performers | Minutes | Source page | Licence |
|---|---|---|---|---|---|---|
| 1 | The Four Seasons, Spring: Largo | Antonio Vivaldi | John Harrison with the Wichita State University Chamber Players | 2.86 | https://archive.org/details/The_Four_Seasons_Vivaldi-10361 (track 2) | CC BY-SA 3.0 |
| 2 | The Four Seasons, Autumn: Adagio molto | Antonio Vivaldi | John Harrison with the Wichita State University Chamber Players | 2.55 | same page (track 8) | CC BY-SA 3.0 |
| 3 | Oboe concerto in C: Andante | Antonio Vivaldi | Advent Chamber Orchestra; Edino Biaggi, oboe; Roxanna Pavel Goldstein | 3.39 | https://archive.org/details/Selections_from_the_2005-2006_Season-12519 (track 8) | CC BY-SA 3.0 US |
| 4 | Stabat Mater, extract, for solo violin (set by J. H. Roman) | G. B. Pergolesi | Tania-Lio Faucon-Cohen, violin; CNSMD Paris, dir. Pascal Duc (Open Book Publishers, 2016) | 3.29 | https://archive.org/details/PERGOLESIStabatMaterExtract | CC BY 4.0 |
| 5 | Cavalleria rusticana: Intermezzo (arr. T. M. Tobani) | Pietro Mascagni | Victor Herbert's Orchestra, 2 May 1919 | 2.96 | https://archive.org/details/loc-jukebox-131907-cavalleria-rusticana-intermezzo | Public Domain Mark |
| 6 | Minuet | Luigi Boccherini | Florentine Quartet (Barone, flute; Rattay, violin; Bourdon, cello; Lapitino, harp), 27 Jan 1915 | 3.06 | https://archive.org/details/loc-jukebox-133978-minuet | Public Domain Mark |
| 7 | Sonata in G minor (long) | Giuseppe Tartini | Renée Chemet, violin, Victor 6349, 1923 (both sides, joined by the uploader) | 8.86 | https://archive.org/details/1923-sonata-in-g-minor-tartini-renee-chemet-vic-6349-a-b | Public Domain Mark |
| 8 | Motet for soprano and orchestra: Larghetto (long) | Antonio Vivaldi | Advent Chamber Orchestra; Cristina Piccardi, soprano; Roxanna Pavel Goldstein, Dec 2006 | 7.45 | https://archive.org/details/Selections_from_the_December_2006_Concert-12520 (track 8) | CC BY-SA 3.0 US |
| 9 | Concerto grosso in G minor, whole (long) | Arcangelo Corelli | Advent Chamber Orchestra; Roxanna Pavel Goldstein, Dec 2006 | 10.22 | same page (tracks 1 and 2, joined) | CC BY-SA 3.0 US |

Added to the repo: 50 MB of mp3 (9 files), with a licence file and a new .import file each. The music now has 19 pieces, 76.6 minutes in all.

### What changed
- `godot/music/`: the 9 mp3 files, their `.licence.txt` (work, players, licence, the page it was read on and the date, the track's own page, what was changed, SHA-1 of the original and of the copy, the loudness measured) and their `.mp3.import`.
- `godot/data/music.json`: the 9 pieces (title, composer, minutes, kind, gain_db), and the whole list put in a new order so that no two of a kind stand side by side and the long pieces are spread out (places 5, 11 and 15).
- `godot/data/credits.json`: one credit for each (what, who, page, licence). Where two pieces come from one archive.org page, the credit names the track's own page.
- `godot/tests/music_test.gd`: "one credit for each piece" now takes the credit that names the piece's page most exactly (the longest address found in its licence file), since several pieces now share one album page.

### Numbers and reasons
- Made by `tools/sound/add_music.py`, as planned: mp3 at 160 kbit/s (128 for the mono 1923 record), loudness set to the others' -27.5 LUFS through gain_db (from -8.1 to +11.5 dB; the Autumn Adagio is a very quiet recording: its peak is -19.2 dBFS, so +11.5 still leaves it 7.7 dB under full), a 2 s fade in or 4 s fade out only where a recording begins or ends loud (Mascagni, Boccherini, Tartini).
- Corelli: the page splits the concerto into two tracks of one concert. Claude's pick: join them, with the 2.9 s of silence at the end of track 1 made 1.5 s, so that it plays as one 10-minute piece. Written in its licence file.
- Claude's pick: the "kind" of the Tartini is "violin, 1923 record", because its page does not say who plays with Renée Chemet.

### Checked, and how
- Every download went into its own empty folder and was checked with ffprobe: all real audio (mp3 or flac), lengths as the pages say.
- `godot --headless --path godot --import` once; `J=1 tools/run/tests.sh music`: 214 checks, 0 failed (each file loads, does not loop, under 20 MB, its minutes right, a licence file and one credit each, as many credits as pieces, no two of a kind in a row).
- Checked by script: each piece's chosen credit is a different one (19 pieces, 19 credits).

### Not proved
- No one has listened to the pieces. Whether each is "relaxing" is judged from the title and tempo marking only. The Tartini (a 1923 acoustic record, with surface noise) and the Boccherini Minuet (a dance) are the least sure. Whether the live Advent tracks have applause at the ends is not known (the levels at their ends fall away quietly).
- Which Vivaldi motet it is, and which of Corelli's G minor concertos, is not stated on the page, so the titles say only what the page says.
- Not run in the game window; only the headless test.

### Questions for Adam
1. Listen when you can, and say Remove for any you don't like (the Remove button on the song's name, or untick it in the Menu's music list). Tell me which, and I'll take the file out of the repo.
2. Wikimedia Commons refused this machine all session ("too many requests"). More pieces from there would need another try another day. Shall I try again later?

### To test next week
1. Start a game (F5). Wait for the music. When a piece begins, its name shows at the bottom left for a few seconds.
2. Menu, then the music list: you should see 19 pieces, with the new ones among the old (Spring Largo, Autumn Adagio, Oboe concerto Andante, Stabat Mater, Cavalleria Intermezzo, Minuet, Tartini Sonata, Motet Larghetto, Concerto grosso in G minor).
3. In that list, press Play on "Concerto grosso in G minor" (10 minutes), "Sonata in G minor" (9) and "Motet for soprano: Larghetto" (7.5): each should play to its end at about the same loudness as the rest.
4. Press Skip on the name to hear the next piece; press Remove on any piece you don't like.
5. Menu, Credits: each new piece is listed with its players, page and licence.
