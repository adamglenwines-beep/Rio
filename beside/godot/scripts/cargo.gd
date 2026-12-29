class_name Cargo
extends RefCounted
## K4: what a boat shows on its deck. Rules only, no drawing: given a boat's model and its load
## ({good: units}), which props stand where. Numbers in data/cargo.json. For show: nothing in
## the game's rules reads this.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/cargo.json"))


## A boat's hold and its places on deck. T1: the new tartana and leudo have decks of their own (data/big_boats.json: rig.load, and `load_size`
## for how big the goods are drawn on it); how much fills the hold is the same.
static func boat(model: String) -> Dictionary:
	var B: Dictionary = cfg.boats[model]
	if BigBoats.has(model):
		var N: Dictionary = BigBoats.numbers()[model]
		return {"hold": B.hold, "places": N.rig.load, "size": float(N.get("load_size", 1.0))}
	if SailGozzo.has(model):                                  # T4: on the new gozzo's floor
		var G: Dictionary = SailGozzo.numbers()
		return {"hold": B.hold, "places": G.load, "size": float(G.load_size), "turn": G.load_turn}
	return B


## How many of a boat's deck places a load fills: in step with how full the hold is; any load
## at all shows at least one piece; never more than the boat has places.
static func count(model: String, units: int) -> int:
	ready()
	if units <= 0 or not cfg.boats.has(model):
		return 0
	var B := boat(model)
	var n := (B.places as Array).size()
	return clampi(int(ceil(float(n) * float(units) / maxf(1.0, float(B.hold)))), 1, n)


## The pieces to show: [{"good", "prop", "variant", "scale", "at": Vector3, "yaw": degrees}].
## The places are shared between the goods by their part of the load (biggest first, each good
## aboard gets at least one place while places last).
static func pieces(model: String, cargo: Dictionary) -> Array:
	ready()
	var total := 0
	var goods := []
	for g in cargo:
		if int(cargo[g]) > 0:
			total += int(cargo[g])
			goods.append(g)
	var n := count(model, total)
	if n == 0:
		return []
	goods.sort_custom(func(a, b): return int(cargo[a]) > int(cargo[b]) or (int(cargo[a]) == int(cargo[b]) and str(a) < str(b)))
	var share := {}
	var given := 0
	for g in goods:                                           # at least one each, while places last
		share[g] = 1 if given < n else 0
		given += int(share[g])
	while given < n:                                          # the rest by part of the load
		var best := ""
		var most := -1.0
		for g in goods:
			var want := float(cargo[g]) / float(total) * float(n) - float(share[g])
			if want > most:
				most = want
				best = g
		share[best] = int(share[best]) + 1
		given += 1
	var out := []
	var on := boat(model)
	var places: Array = on.places
	var k := 0
	for g in goods:
		var G: Dictionary = cfg.goods.get(g, cfg.default)
		for i in int(share[g]):
			var p: Array = places[k]
			k += 1
			var fit: Array = (on.get("turn", {}) as Dictionary).get(g, (on.get("turn", {}) as Dictionary).get(str(G.prop), [0.0, 1.0]))       # T4: a long thing lies across a small boat
			var big: float = fit[1][k - 1] if fit[1] is Array else fit[1]        # T4, 25 Dec: how big, and turned how far, for each place where one has more room than another
			var turned: float = fit[0][k - 1] if fit[0] is Array else fit[0]
			out.append({"good": g, "prop": str(G.prop), "variant": str(G.get("variant", "")), "scale": float(G.get("scale", 1.0)) * float(on.get("size", 1.0)) * big, "at": Vector3(float(p[0]), float(p[1]), float(p[2])), "yaw": float(p[3]) + turned, "colours": G.get("colours", {})})
	return out


## A short text that changes when what is shown must change (so the drawing rebuilds only then).
static func signature(model: String, cargo: Dictionary) -> String:
	var key := [model, cargo.hash()]                          # FPS2: (each boat with a load is asked in every picture; the same load is the same text)
	if _signs.has(key):
		return _signs[key]
	var t := model
	for p in pieces(model, cargo):
		t += "|" + str(p.good)
	if _signs.size() > 400:
		_signs.clear()
	_signs[key] = t
	return t


static var _signs := {}
