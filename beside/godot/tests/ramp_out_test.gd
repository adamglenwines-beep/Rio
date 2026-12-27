extends SceneTree
## KA5 (26 Dec 2026): a boat ramp stands out over the water: its flat part ends about at the water's edge, a road behind it stays whole, and what lives by the ramp's top finds it.
##   godot --headless --path . -s tests/ramp_out_test.gd

var checks := 0
var fails := 0
var f: PlotField


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func shore(near: Vector2) -> Dictionary:
	return f.shore_snap(near)


## Metres of the ramp's flat part and way that lie on a road, short of its last bit (which meets the road's edge).
func on_road(r: Dictionary) -> float:
	var n := 0.0
	var side: Vector2 = ((r.line[1] as Vector2) - r.line[0]).normalized().orthogonal() * 1.0
	for i in r.line.size() - 1:
		if f.plots.lane_at(r.line[i]) != 0 and f.plots.lane_at(r.line[i] + side) != 0 and f.plots.lane_at(r.line[i] - side) != 0:
			n += (r.line[i] as Vector2).distance_to(r.line[i + 1])
	return n


func road(at: Vector2, dir: Vector2, back: float) -> void:
	f.plots.clear()
	var t := dir.orthogonal()
	f.plots.add_path([at - dir * back - t * 12.0, at - dir * back, at - dir * back + t * 12.0], false)
	f.plots.generate()
	f._lane_heights()


func _init() -> void:
	Households.ready()
	Growth.ready()
	Towns.ready()
	Quay.ready()
	PlotField.hill = true
	PlotField.land = "island"
	ok(Island.ready(), "the island is there")
	f = PlotField.new()
	f.plots.clear()
	f.services = []
	var O: Dictionary = PlotField.harbour_cfg().slipway.out
	var spots := []
	for q: Vector2 in [Vector2(101.666, -59.973), Vector2(96.681, 31.836), Vector2(67.668, -82.188), Vector2(65.04, -84.78), Vector2(30, -120)]:
		var s := shore(q)
		if s.ok and not spots.any(func(o): return (o.at as Vector2).distance_to(s.at) < 3.0):
			spots.append(s)
	ok(spots.size() >= 3, "places on the shore to try (%d)" % spots.size())
	var joined := 0
	for s in spots:
		f.plots.clear()
		f.plots.generate()
		f.services = []
		var at := f.ramp_spot(s.at, s.dir)
		var out := at.distance_to(s.at)
		ok(out >= float(O.least) - 0.01 and out <= float(O.most) + 0.01, "at %s the top stands out %.2f m" % [s.at, out])
		ok(absf(f.ramp_out(at, s.dir) - out) < 0.6, "and the game sees that (%.2f)" % f.ramp_out(at, s.dir))
		var run := f._ramp_run_new({"at": at, "dir": s.dir, "kind": "slipway"})
		ok(float(run.long) - 0.6 - out <= float(O.land) + 2.3, "the flat part ends at the water's edge or little behind it (%.1f m)" % (float(run.long) - 0.6 - out))
		ok(PlotField.height_raw((at + s.dir * 13.0).x, (at + s.dir * 13.0).y) < -0.5, "a boat floats off its foot")
		var again := shore(at)
		ok(again.ok and f.ramp_spot(again.at, again.dir).distance_to(at) < 1.2, "pressed there again it comes to the same place (%.2f m off)" % f.ramp_spot(again.at, again.dir).distance_to(at))
		for back: float in [3.0, 4.5]:                             # a road along the water
			var mid: Vector2 = s.at - s.dir * back
			if PlotField.height_raw(mid.x, mid.y) > 2.5:
				continue
			road(s.at, s.dir, back)
			var to := f.ramp_spot(s.at, s.dir)
			var way := f.ramp_join_at(to, s.dir)
			if not way.is_empty():
				joined += 1
				ok(float(way.flat) >= float(O.flat), "room for the winch at %s" % s.at)
			else:
				way = f._ramp_run_new({"at": to, "dir": s.dir, "kind": "slipway"})
			ok(on_road(way) < 0.7, "the road %.1f m behind the water at %s stays whole (%.2f m of it covered)" % [back, s.at, on_road(way)])
	ok(joined >= 3, "ramps that join the road (%d)" % joined)
	# a ramp of an older save
	var s: Dictionary = spots[0]
	f.plots.clear()
	f.plots.generate()
	var old := {"kind": "slipway", "at": s.at, "dir": s.dir, "level": 1, "town": 0}
	f.services = [old]
	Towns.book(0)["berths"] = {"fish:x": {"how": "ramp", "ramp": str(s.at)}}
	f.ramps_out()
	ok((old.at as Vector2).distance_to(s.at) >= float(O.least) - 0.01, "an older ramp is moved out")
	ok(str(Towns.book(0).berths["fish:x"].ramp) == str(old.at), "and the boat that lives on it goes with it")
	var was: Vector2 = old.at
	f.ramps_out()
	ok(old.at == was, "once")
	# a pier in the way
	f.services = [{"kind": "slipway", "at": (s.at as Vector2) + s.dir * 4.0, "dir": s.dir, "out": 4.0, "town": 0}]
	ok(f.ramp_spot(s.at, s.dir) == s.at, "where something stands in the water before it, it does not go out")
	# people on the worn end walk on its stones
	f.services = [old]
	var r := f._ramp_run_new(old)
	if bool(r.get("lip", false)):
		var p: Vector2 = r.line[-1]
		ok(absf(f._ramp_way_y(old, p) - RampLip.lies(float(r.ys[-1]) + 0.05, PlotField.height(p.x, p.y), 0.0)) < 0.06, "at the worn end they walk on its stones")
	Towns.book(0).erase("berths")
	f.free()
	print("ramp_out_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
