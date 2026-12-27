# n-sailing (N34, N36, N37), checkout /home/user/wt/sail, branch wt-n-sailing, from v1.459
- Source env.sh first. QA by clicks: godot/tests/qa/sea_trips.gd (--parts=N34,N37). smoke.gd: speeds of every boat over two days on late.save.
- One table data/sea_speeds.json + scripts/sea_speed.gd. Voyages/Chart count seconds (`gone`) by the rules' steps (sea_step in field_daily.gd).
  Routes: r.go = hours of the day, worked out each dawn (plan_routes in field_harbour.gd); r.aboard = load at sea; Routes.land() when there.
  Camps: Outposts.hours(boat, metres); stock comes at 0.92 (camps_home).
- Exploring boats were never drawn before; now they are ("voyage:x<id>").
- The scripted player bought fishing boats only because a gozzo was away exploring for days; now it adds a fishing family when the salting house
  lacks fish (fresh_start.gd _reflex). Without that: salted fish NOT REACHED.
- Meetings (late, 2 days): old 7 a day, 22 s; new 9 a day, 48 s. The two long ones are route 2 and 4, berths 3 m apart: same as before, only slower.
- Fresh games: n4a (no reflex, FAIL), n4b (PASS, eee96ec4...). Compare with $S/logs/lc9-fresh.log.
- Commits: 4d1f4915 + 40908713 (N34/N36), then N37. Rule tests new: sea_speed_test, site_goods_test. Clicks: sea_trips.gd N34 and N37 passed.
- N37: town_sites(), can_beach(), site_wants() in field_harbour.gd; Routes.cannot opts site/no_beach; Routes.land(r, books, site). Mooring.visited().
- Every spring of all four islands has a beach with a way up today, so the refusal is seen only by rule test.
- Left: before/after pictures (pics.sh, pics.gd -> pics/new, pics/old), full checks farbare.sh nsail.
- All done; last commit adds 'there about' on the route page and the two pictures. Old fault seen, not mine: half the new site's piazza shows the sea (v1.459 too).

## Mending after the judge (27 Dec, morning)
- Night: SeaTraffic takes boats with only `back`; place() puts one more boat on a finished plan (today + tomorrow). BoatWays._trip/_keep: each trip
  keeps [side, way] for out and back; _alone = trips that meet nobody do not cause a new plan. cast_off_at() (field_harbour, numbers in boatyard.json
  cast_off): own free start place, not the trading ship's berth; _open_way() goes round moored boats.
- Site: opts.nobody in Routes.day; end_route() + Chart.call_home() (a trip with "home") for boats at sea when a route ends.
- Checks: meetings.gd --explore, sea_trips.gd NIGHT and GONE, meet2.sh, judge/meetx.gd (0 meetings; Adam's save too, here only: judge-adam/mend).
- Then: two sent at the same moment (pairs.gd): own start places clear of each other's bow (cast_off "ahead"), and SeaTraffic.place() takes a list of
  later moments (sea_traffic.json ready, up to 20 s; drawing only: it is there at its hour). Adam's save needed a wider search (side 20, out 18).
- Final words of the scripted game: 562adc58... / faaefb46... (twice alike). Commits: faf7a113 (N34 mend), dcba45cc (N37 mend), then a second N34 mend.
- Full checks: farbare nmend7 (full7.out).
- farbare nmend7 all passed (156 rule tests, 13 stories, picture check 0 faults, clean start, late save 0 script errors). Clicks: a first run after that
  failed in N37 (people unloading on the deck took the clicks) and GONE failed after N37 (same spring): both test only, mended, then twice passed.
- Commits: see git log ea1f54ff..HEAD (four mends). Not pushed.
