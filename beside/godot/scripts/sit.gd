class_name Sit
extends RefCounted
## K5: where a model with a deep stone base of its own stands on a slope. Rules only (no
## drawing): given its place, its floor's half sizes and the ground's height, the height to
## set its floor at and the way to turn it. The floor goes at the HIGHEST ground under it (so
## the base, not a gap, shows on the downhill side), but never more than `most_drop` above the
## lowest (then the uphill side is cut into the hill instead). It faces downhill.


## cfg = {"half": [x, z], "most_drop": metres}; height = func(x, z) -> float.
## Returns {"y": floor height, "yaw": radians (its +Z front turned downhill), "drop": metres
## of fall under the floor, "gap": metres of base showing at the lowest corner}.
static func place(at: Vector2, cfg: Dictionary, height: Callable) -> Dictionary:
	var hx := float(cfg.half[0])
	var hz := float(cfg.half[1])
	var e := maxf(hx, hz)
	var gx := float(height.call(at.x + e, at.y)) - float(height.call(at.x - e, at.y))
	var gz := float(height.call(at.x, at.y + e)) - float(height.call(at.x, at.y - e))
	var down := Vector2(-gx, -gz)
	var yaw := 0.0
	if down.length() > 0.05:                                  # on flat ground it keeps its plain facing
		down = down.normalized()
		yaw = atan2(down.x, down.y)
	else:
		down = Vector2(0, 1)
	var right := Vector2(down.y, -down.x)
	var lo := float(height.call(at.x, at.y))
	var hi := lo
	for sx in [-1.0, 0.0, 1.0]:
		for sz in [-1.0, 0.0, 1.0]:
			var c: Vector2 = at + right * (hx * sx) + down * (hz * sz)
			var h := float(height.call(c.x, c.y))
			lo = minf(lo, h)
			hi = maxf(hi, h)
	var y := minf(hi, lo + float(cfg.get("most_drop", 1.5)))
	return {"y": y, "yaw": yaw, "drop": hi - lo, "gap": y - lo}


## The best place for it near `at`: the spot within cfg.search metres (tried every cfg.step)
## with the least fall under its floor; a little nearer the click wins between equals. `ok` =
## func(Vector2) -> bool says whether a spot may be used at all. Returns `at` if nothing is better.
static func best(at: Vector2, cfg: Dictionary, height: Callable, ok: Callable) -> Vector2:
	var reach := float(cfg.get("search", 0.0))
	var step := maxf(0.5, float(cfg.get("step", 2.0)))
	if reach <= 0.0:
		return at
	var best_at := at
	var best_cost := float(place(at, cfg, height).drop)
	var n := int(reach / step)
	for ix in range(-n, n + 1):
		for iz in range(-n, n + 1):
			var p := at + Vector2(ix, iz) * step
			if p.distance_to(at) > reach or (ix == 0 and iz == 0) or not bool(ok.call(p)):
				continue
			var cost := float(place(p, cfg, height).drop) + float(cfg.get("near_weight", 0.02)) * p.distance_to(at)
			if cost < best_cost - 0.001:
				best_cost = cost
				best_at = p
	return best_at


## K5: a stall on sloping paving. Its table stays level at the HIGHEST ground under its feet
## and each other foot gets a longer leg. feet = [[x, z], ...] from the stall's middle.
## Returns {"y": the level to stand it at, "gaps": [metres from each foot down to the ground]}.
static func legs(at: Vector2, feet: Array, height: Callable) -> Dictionary:
	var hs := []
	var top := -1e9
	for f in feet:
		var h := float(height.call(at.x + float(f[0]), at.y + float(f[1])))
		hs.append(h)
		top = maxf(top, h)
	var gaps := []
	for h in hs:
		gaps.append(top - float(h))
	return {"y": top, "gaps": gaps}
