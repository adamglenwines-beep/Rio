class_name Gather
extends RefCounted
## v1.281: goods that come from where they really are (roadmap 20 Dec 2026, item A2; lemons are the test good).
## Rules only, no drawing. A family whose good is in data/gather.json walks to the nearest ground of its resource,
## picks there, and carries the day's goods home. Looks only for now: the day's sum still says how much is made.
## Movers.day makes the trip (why = "gather"); live_view draws the number; plot_field.track_facts the line.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/gather.json"))


## Is this good picked at its resource?
static func has(good: String) -> bool:
	ready()
	return (cfg.goods as Dictionary).has(good)


## DEMO-LOGI (2 Jan 2027): is this good left at the trees for the carriers when the picking is done, and carried on from there with no stop at home? (gather.json `straight`)
static func straight(good: String) -> bool:
	return has(good) and bool(cfg.goods[good].get("straight", false))


## DEMO-LOGI: the hour (as the clock shows it) at which a picker who leaves at the latest of out_h and walks `metres` to the trees is done picking: from then on a
## straight good lies at the trees. Movers.day makes the picker leave so that the picking is done at that hour, whatever the way turns out to be.
## DEMO-EFFORT3: up = how many metres higher the trees are than his door: a climb is slow, so he leaves earlier for it, from dawn on; only where even that is too late is he done later (gather.json climb).
static func done_hour(good: String, metres: float, up := 0.0) -> float:
	ready()
	Coin.ready()
	var G: Dictionary = cfg.goods[good]
	var D: Dictionary = Coin.cfg.day
	var day_s := float(Coin.cfg.rent.every_seconds) * clampf(float(D.night_from), 0.05, 1.0)
	var an_hour := maxf(1.0, day_s) / (float(D.dusk_hour) - float(D.dawn_hour))
	var walk_h := metres / Movers.speed_of("people") / an_hour
	Households.ready()
	var climb_h := maxf(0.0, up) * float(Households.cfg.effort.climb) / Movers.speed_of("people") / an_hour
	var as_before := float(G.out_h[1]) + walk_h + float(G.pick_h)
	var K: Dictionary = cfg.get("climb", {})
	var from_dawn := float(D.dawn_hour) + (walk_h + climb_h) * float(K.get("winding", 1.0)) + float(G.pick_h)
	return maxf(as_before, minf(from_dawn, float(K.get("done_by", 15.0))))


## Where a house's family picks this good: a spot inside the nearest ground of its resource, on the side nearest the
## house. `resources` = Terraces.grounds(): [{"kind", "at": Vector2, "radius"}]. Returns a Vector2, or null if the
## island has no such ground.
static func spot(home: Vector2, good: String, resources: Array):
	if not has(good):
		return null
	var G: Dictionary = cfg.goods[good]
	var best = null
	var bd := INF
	for r in resources:
		if str(r.kind) != str(G.resource):
			continue
		var c: Vector2 = r.at
		var rad := float(r.radius)
		var d := maxf(0.0, c.distance_to(home) - rad)
		if r.has("soil"):                                      # O13: green ground before yellow
			d = Fertility.rank(str(r.kind), d, r.soil)
		if d < bd:
			bd = d
			var spots: Array = r.get("spots", [])                  # K7: a terrace the player planted says itself where one stands between its trees
			if not spots.is_empty():
				best = spots[absi(hash(home)) % spots.size()]
				continue
			var to_home := (home - c)
			var reach := rad * (1.0 - clampf(float(G.inside), 0.0, 1.0))      # metres from the middle
			var turn := (float(abs(hash(home)) % 101) / 100.0 - 0.5) * float(G.get("fan_deg", 90.0)) * PI / 180.0   # each house its own trees
			best = c + to_home.normalized().rotated(turn) * minf(reach, to_home.length()) if to_home.length() > 0.01 else c
	return best


## How many of the day's `total` the picker has at `now` (seconds since dawn, as Coin.clock), from its trip (Movers):
## none on the walk out, one more at a time while picking, all of them on the walk home, none once home (from then
## on the goods are at the house). `beat` (0 to 1) gives each picker its own moments. (DEMO-LOGI: a picker of a straight good has no walk home: Movers.where.)
static func count(trip: Dictionary, now: float, total: int, beat := 0.0) -> int:
	var go := Movers.go_of(trip)
	var e := now - float(trip.start)
	var stay := float(trip.stay)
	if e <= go or e > go + Movers.home_of(trip) + stay:
		return 0
	if e >= go + stay:
		return total
	var u := (e - go) / maxf(0.01, stay)
	return clampi(int(floor(float(total) * u + clampf(beat, 0.0, 0.99))), 0, total)
