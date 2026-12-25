extends SceneTree
## G1: people walk down steps and do not drop through them: PlotField.walk_y gives the drawn treads of a piazza's flight, a lane's
## steps and a stone way's, and Movers.where takes somebody down them tread by tread.
##   godot --headless --path godot -s tests/steps_test.gd
var n := 0
var bad := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


func ring(at: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 24:
		out.append(at + Vector2.from_angle(TAU * k / 24.0) * r)
	return out


## Somebody's way from a to b, as MoversView makes it.
func trip(f: PlotField, a: Vector2, b: Vector2) -> Dictionary:
	var p := Movers._fine(PackedVector2Array([a, b]))
	var cum := PackedFloat32Array([0.0])
	for i in range(1, p.size()):
		cum.append(cum[i - 1] + p[i].distance_to(p[i - 1]))
	var t := {"path": p, "cum": cum, "len": cum[-1], "speed": 1.0, "start": 0.0, "stay": 0.0}
	t.merge(f.walk_heights(p, cum))
	return t


func _init() -> void:
	Households.ready()
	Towns.ready()
	Levelling.ready()
	LaneStone.ready()
	PlotField.hill = true
	PlotField.land = "hill"                                    # (the test hillside: it falls away to the south)
	Levelling.on = true
	var C := Levelling.cfg
	var tread := float(C.step_tread)
	var rise := float(C.step_rise)
	var f := PlotField.new()
	var at := Vector2(0, -20)
	var s := {"kind": "fountain", "at": at, "piazza_r": 8.0, "piazza_poly": ring(at, 8.0), "pad_y": PlotField.height_raw(0, -22), "town": 0}
	f.services = [s]
	Towns.set_radii(f.services)
	Levelling.pads = [f.pad_of(at, s.pad_y)]
	Levelling.pads_new()

	# a flight of its own down the steepest side, then two where lanes arrive, one of them not square to the edge
	var south := at + Vector2(0, 8)
	for entries in [[], [[south.x, south.y, 0.0, 1.0]], [[south.x, south.y, sin(0.4), cos(0.4)]]]:
		s["lane_entries"] = entries
		f._walk_frame = -1                                        # (as the next frame would)
		var St := f.pad_stairs(s)
		ok(St.size() == 1, "the piazza has one flight, %d with %s" % [St.size(), str(entries)])
		if St.is_empty():
			continue
		var top: Vector2 = St[0][2]
		var out: Vector2 = St[0][3]
		var many := int(St[0][4])
		ok(many >= 4, "it is a real flight: %d steps" % many)
		var wrong := 0
		for k in many:
			for u: float in [0.05, 0.5, 0.95]:
				for side: float in [-1.0, 0.0, 1.0]:
					var p := top + out * (k + u) * tread + out.orthogonal() * side
					var want := maxf(float(s.pad_y) + 0.05 - (k + 1) * rise, PlotField.height_raw(p.x, p.y))
					if side == 0.0 or not Geometry2D.is_point_in_polygon(p, Levelling.pads[0].poly):
						wrong += 0 if absf(f.walk_y(p) - want) < 0.001 else 1
		ok(wrong == 0, "people stand on its treads: %d places wrong with %s" % [wrong, str(entries)])
		var most := 0.0
		var was := f.walk_y(top - out * 1.0)
		ok(absf(was - float(s.pad_y) - 0.05) < 0.001, "and on the paving before it")
		for k in 300:
			var y := f.walk_y(top - out * 1.0 + out * (many * tread + 2.0) * k / 299.0)
			most = maxf(most, absf(y - was))
			was = y
		ok(most < rise + 0.06, "nowhere more than one step at a time from the paving to the ground: %.2f with %s" % [most, str(entries)])
		var by := top + out * tread * 2.0 + out.orthogonal() * (float(C.step_width) * 0.5 + 0.1)
		ok(absf(f.walk_y(by) - PlotField.height_raw(by.x, by.y)) < 0.001, "beside the flight they are on the ground")
		# somebody on their way, down and back up
		for way in [[top - out * 3.0, top + out * (many * tread + 3.0)], [top + out * (many * tread + 3.0), top - out * 3.0]]:
			var t := trip(f, way[0], way[1])
			ok(not (t.treads as Array).is_empty(), "their way knows its steps")
			var off := 0.0
			var jump := 0.0
			var y0 := INF
			for k in int(float(t.len) / 0.02):
				var w := Movers.where(t, k * 0.02)
				off = maxf(off, absf(float(w.y) - f.walk_y(w.at)))
				jump = maxf(jump, absf(float(w.y) - y0) if is_finite(y0) else 0.0)
				y0 = w.y
			ok(off < 0.15, "nobody is a step (18 cm) off the tread under them: %.2f" % off)
			ok(jump < 0.04, "and they do not jump: %.3f in 2 cm" % jump)

	# a way with no steps in it is as it was: one height for each of its points
	ok((trip(f, at, at + Vector2(3, 0)).treads as Array).is_empty(), "no steps on the paving")

	# a lane with steps in it, from its two neighbouring points, and a gentle one beside it
	f.services = []
	Levelling.pads = []
	Levelling.pads_new()
	f._walk_frame = -1
	f.plots.lines = [{"pts": PackedVector2Array([Vector2(0, 0), Vector2(0.5, 0), Vector2(1, 0), Vector2(1.5, 0)]), "closed": false}]
	f.lane_ys = [PackedFloat32Array([20.0, 20.05, 20.35, 20.4])]
	var sub := ceili(0.3 / float(LaneStone.cfg.stairs.rise) - 0.0001)
	ok(absf(f._on_lane_y(0, 0, Vector2(0.25, 0)) - 20.075) < 0.001 and not f.walk_steps, "on a gentle piece they go up with it")
	for k in sub:
		var y := f._on_lane_y(0, 1, Vector2(0.5 + 0.5 * (k + 0.3) / sub, 0.4))
		ok(absf(y - (20.05 + 0.3 * (k + 0.5) / sub + 0.05)) < 0.001 and f.walk_steps, "in a lane's steps they stand on tread %d: %.3f" % [k, y])
	f.plots.lines[0]["cart"] = true
	ok(absf(f._on_lane_y(0, 1, Vector2(0.75, 0)) - 20.25) < 0.001, "a cart road is never steps")

	# the stone way up from a boat ramp or a quay: level, five steps, level
	var r := {"steps": 5, "steps_from": 1.0, "steps_to": 3.0, "y0": 1.2, "y2": 2.2}
	ok(is_equal_approx(RampJoin.tread_y(r, [0.5, 0.0, 1.2]), 1.2), "before the steps it is the way's own height")
	ok(is_equal_approx(RampJoin.tread_y(r, [1.1, 0.0, 1.25]), 1.3) and is_equal_approx(RampJoin.tread_y(r, [2.9, 0.0, 2.15]), 2.1), "on them the treads'")

	print("Steps: %d checks, %d failed" % [n, bad])
	f.free()
	quit(1 if bad > 0 else 0)
