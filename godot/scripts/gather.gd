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
## on the goods are at the house). `beat` (0 to 1) gives each picker its own moments.
static func count(trip: Dictionary, now: float, total: int, beat := 0.0) -> int:
	var go := maxf(0.01, float(trip.len) / maxf(0.1, float(trip.speed)))
	var e := now - float(trip.start)
	var stay := float(trip.stay)
	if e <= go or e > go * 2.0 + stay:
		return 0
	if e >= go + stay:
		return total
	var u := (e - go) / maxf(0.01, stay)
	return clampi(int(floor(float(total) * u + clampf(beat, 0.0, 0.99))), 0, total)
