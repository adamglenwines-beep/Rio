class_name WaterBuild
extends RefCounted
## X4: building out over the water, limited by depth. Rules only; numbers and the account in
## data/water_build.json. The caller measures the ground under a building's footprint (lowest
## and highest corner, metres above the sea; under the sea they are negative) and asks here.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/water_build.json"))


static var on: bool:
	get:
		ready()
		return bool(cfg.on)
	set(v):
		ready()
		cfg.on = v


## Can this kind of building stand out over the water at all?
static func allows(kind: String) -> bool:
	ready()
	return on and (cfg.kinds as Array).has(kind)


## A building of `kind` whose footprint's ground runs from `lo` to `hi` (metres above the sea),
## where dry ground wants at least `min_y`: {"over": false} when it stands on dry ground as
## usual; else {"over": true, "why": "" or the reason it cannot, "depth": metres of water under
## the deepest corner, "floor": the floor's height, "stone": the footing's stone}.
static func check(kind: String, lo: float, hi: float, min_y: float) -> Dictionary:
	ready()
	if lo >= min_y or not allows(kind):
		return {"over": false}
	var depth := maxf(0.0, -lo)
	var out := {"over": true, "why": "", "depth": depth}
	if hi < float(cfg.land_least):
		out.why = "A building over the water must reach back to the shore: put one side of it on dry land."
		return out
	if depth > float(cfg.max_depth):
		out.why = "The water is too deep there to build over (%.1f m; at most %.1f m)." % [depth, float(cfg.max_depth)]
		return out
	out["floor"] = maxf(float(cfg.floor_least), hi)
	out["stone"] = stone(lo, float(out.floor))
	return out


## The footing's stone, from the sea bed (or ground) at `lo` to the floor.
static func stone(lo: float, floor_y: float) -> int:
	ready()
	return maxi(1, int(ceil((floor_y - lo) * float(cfg.stone_per_m) - 0.0001)))
