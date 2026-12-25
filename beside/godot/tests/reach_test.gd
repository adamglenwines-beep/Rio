extends SceneTree
## R5 (v1.177): chapel reach 300, church reach 400, and the two houses in Adam's Porto Vecchio (v1.170, 20
## families) that said "too far": a plain home at the east end of the row above the lane, next to the chapel,
## too far from the markets on the piazza; and a house on the piazza's west edge, beside the stalls, too far
## from the chapel. The test town is laid out like that, on the level and on a climb.
## Run:  godot --headless --path godot -s tests/reach_test.gd

const H := preload("res://scripts/households.gd")
var fails := 0
var checks := 0
const R := 9.5


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func line(a: Vector2, b: Vector2, ya: float, yb: float) -> Dictionary:
	var pts := []
	var ys := []
	var n := int(ceil(a.distance_to(b)))
	for i in n + 1:
		pts.append(a.lerp(b, float(i) / n))
		ys.append(lerpf(ya, yb, float(i) / n))
	return {"pts": pts, "ys": ys}


func town(rise: float) -> Dictionary:
	# the lane leaves the piazza's east edge and climbs `rise` metres in 50 m; the chapel is 30 m along it
	var well := {"kind": "fountain", "at": Vector2.ZERO, "y": 0.0, "town": 0, "edge_r": R}
	var y_at := func(x: float) -> float: return rise * clampf((x - R) / 50.0, 0.0, 1.0)
	return {"lanes": [line(Vector2(-45, 0), Vector2(-R, 0), 0.0, 0.0), line(Vector2(R, 0), Vector2(R + 50, 0), 0.0, rise)],
		"houses": [
			{"id": "east", "at": Vector2(36, -4.5), "y": y_at.call(36.0), "home_floors": 1, "town": 0},   # east end of the row above the lane, by the chapel
			{"id": "west", "at": Vector2(-R - 1.5, 3), "y": 0.0, "home_floors": 1, "town": 0}],           # on the piazza's west edge, beside the stalls
		"services": [well,
			{"kind": "fish_stall", "at": Vector2(-6, -3), "y": 0.0, "town": 0},
			{"kind": "market_stall", "at": Vector2(-6, 3), "y": 0.0, "town": 0},
			{"kind": "chapel", "at": Vector2(40, 7), "y": y_at.call(40.0), "town": 0}]}


func show(v: float) -> String:
	return "cut off" if is_inf(v) else "%.0f" % v


func _init() -> void:
	H.ready()
	ok(int(H.cfg.needs.chapel.reach) == 300, "the chapel's reach is 300 (%d)" % int(H.cfg.needs.chapel.reach))
	ok(int(H.cfg.needs.church.reach) == 400, "the church's reach is 400 (%d)" % int(H.cfg.needs.church.reach))
	ok(int(H.cfg.needs.faith.reach) == 180, "the shrine's stays 180")
	var market := float(H.cfg.needs.market.reach)
	var food := float(H.cfg.needs.food.reach)
	for rise in [0.0, 6.0, 12.0]:
		var got := {}
		for mode in ["before R3", "after R3"]:
			H.open_piazzas = mode == "after R3"
			H.many_hooks = mode == "after R3"
			var e: Dictionary = H.new().house_efforts(town(rise))
			got[mode] = e
			print("Reach test: lane climbing %d m, %s: the east home to the stalls %s (food reach %d, market reach %d); the west house to the chapel %s (reach was 260, now 300)" % [
				int(rise), mode, show(e.food.east), int(food), int(market), show(e.chapel.west)])
		H.open_piazzas = true
		H.many_hooks = true
		ok(is_inf(got["before R3"].food.east) and is_inf(got["before R3"].chapel.west), "climb %d m: before R3 both houses were cut off (the stalls joined the west lane only, the chapel the east lane only)" % int(rise))
		ok(float(got["after R3"].food.east) <= food and float(got["after R3"].market.east) <= market, "climb %d m: the east home reaches the stalls (%s)" % [int(rise), show(got["after R3"].food.east)])
		ok(float(got["after R3"].chapel.west) <= 300.0, "climb %d m: the west house reaches the chapel (%s)" % [int(rise), show(got["after R3"].chapel.west)])
	print("Reach tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
