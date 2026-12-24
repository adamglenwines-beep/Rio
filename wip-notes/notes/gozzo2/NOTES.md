# H1 second half (branch wt-gozzo2, checkout /home/user/wt/gozzo2)
Done, all committed (not pushed):
- Rules (sums only): godot/scripts/fish_trips.gd, test godot/tests/fish_trips_test.gd. Numbers: godot/data/gozzo.json "trip" (with its about).
- The town's side: godot/scripts/fishing_day.gd. plot_field.gd fishing_day() / boat_hours() / _sail_boats() read it, boat_ways.gd + sea_traffic.gd lay the ways out by the same hours, live_view.gd (_of_the_boat) and movers_view.gd decide who is drawn ashore, live_fish.gd aboard() counts by each boat's own hours.
- FOR H2 (the net): `field.fishing_day().fishing(boat)` -> {"now", "since", "until", "clock"} in seconds of the day; {} = no trip. After "until" the boat swings round for home (7 s, crew state "turn"). GozzoNew.sail(state, ...) gets "fishing" meanwhile.
- mooring.gd: no boat's ground lies in another's way nor in a route boat's.
- --oldgozzo: everything as before.
Commands (S = scratchpad, all headless on the late save):
- gozzo2/day.sh NAME [--oldgozzo|--qapause|--qanight|--qaramp|--qaspeed=fast|--norealcarry|--nolivefish|--qasaveat=165] : a whole day as played, every boat, faults, the catch (75 s, FPS=5; use FPS=10 without Real carrying).
- SAVE=fishmid gozzo2/day.sh NAME --qamid : where the boats are after loading the save made by --qasaveat.
- gozzo2/meet.sh NAME [--oldgozzo --meetwhy] : boats passing through each other in a day (55 s). Before 4, now 3.
- In-play: --play --freshstart --freshdays=30 --ramptest ; --freshdays=20 --f4test (both PASS).
Left: tartane have no crew (as before); see the falls_short list of the hand-over.
- gozzo2/winday.sh : the same day in a window through pc.sh, people read from the MultiMeshes given to the graphics card (0 faults in 2463 looks; 2.5 min).
- Checked by a second helper (24 Dec): see README-section.md; new: tests/qa/fishing_day_changes.gd (changes with boats at sea), tests/qa/gozzo_day.gd (pictures, film, --cost), scripts in gozzo2c/
