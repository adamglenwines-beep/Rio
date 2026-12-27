## v1.4xx · Boats come ashore like boats
Boats come ashore like boats (Adam's list of 27 December 2026, N35: "It looks like it runs along on tracks, or is driven like a car"). Picture: `docs/progress/adam-feedback-2026-12-28/n35-ashore.jpg`.
- **They lose their way.** A rowed boat used to keep its speed until 3 m from its place. Now it slows down over the last 15 m, a boat under sail over the last 30 or so. It is there at the same second as before, so no fish and no goods land sooner or later.
  A route boat goes a few per cent faster on the open sea to make up for it; a fishing boat sets out for home up to 8 seconds sooner and fishes that much less.
- **A wide bend, begun early** (`comes_in.gd`, `data/comes_in.json`). The last piece of the way is laid anew, clear of piers, shallow water and the boats at their places. A quarter turn took about 3 seconds; now it takes 6 to 12. The stern slides outwards, the boat goes straight in,
  touches softly and rocks for a few seconds (not at 10x).
- **The oars:** in the bend the inner oar holds water while the other pulls, then one last pull, and the oars are laid in.
- **No boat goes through its neighbour any more** on the way into or out of berths 3 m apart: its course led round the next boat and so right across it.
- **No jump from the mooring:** a boat sent exploring or off to found a town leaves from the place where it lies, and an exploring boat comes home to it. One that lies on a beach still appears where it floats free, 9 m off.
- The trading ship and an outpost's boat swing round while they are under way, not in the moment they are there.
- **Checks:** `comes_in_test`, `tests/qa/ashore.gd` with `tools/run/ashore_plot.py` (writes down and draws how every boat comes in), `tests/qa/ashore_film.gd` (films).
- **Not perfect:** MEETINGS
