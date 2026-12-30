**Harbour works take long.** A quay, a pier and a breakwall no longer stand the moment they are paid for.

- **The masons lay a fixed length a sunrise.** A short pier takes 1 sunrise, a quay of 40 m takes 4, a breakwall of 100 m takes 16. The tools say so while you draw ("4 sunrises of work"), and a work's card says how many are left.
- **A breakwall takes three times the stone:** 6 for every 2.4 m, it was 2.
- **They work by daylight, stone by stone, from the land outward.** Without stone they wait, and the card says so.
- **A finished stretch works at once:** the calm water grows with the wall. Boats tie up at a quay or pier when all of it is done.
- **The roped yard:** pegs and a rope on open ground beside the work. It appears by itself. Carriers and carts bring the stone and wood there, a boat that lands some close by puts it straight in, and the masons fetch it from there. It goes when the work is done.
- **Boats keep off the whole wall from the first day,** so none is caught by it half way.
- **Taken away half built:** half of what was laid comes back, and all of what was not laid yet.
- **The boat ramp and the dock are as quick as before,** so a new town can still be reached.
- Numbers: `data/harbour_site.json` (`masons`: metres a sunrise; `yard`: its sizes), `data/breakwall.json` (`stone_per`). `"on": false` in `masons` gives the old way back.
- Check: `tests/qa/harbour_works.gd` builds all three, saves and loads half way, and takes one away.
- Picture: `docs/progress/adam-feedback-2026-12-28/harb1-harbour-works.jpg`.
- The scripted game builds its pier on day 65 a little later now, because the masons need their time; where its houses stand is the same.
