extends SceneTree
## A10: the way on to a breakwall that has only just been begun: the pointer still on the first click, or a step from it. BreakwallWay.of is
## asked for it at every length from none to a few metres, from the land, from a quay and from the end of another wall, wherever it starts.
##   godot --headless --path godot -s tests/breakwall_start_test.gd
## The same with the real mouse, in the running game: tests/qa/breakwater.gd (it needs a window).
var n := 0
var bad := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


## Is that a way somebody can walk (or none)?
func whole(w: Dictionary) -> bool:
	if w.is_empty():
		return true
	if (w.pts as Array).size() < 2 or (w.pts as Array).size() != (w.ys_walk as Array).size():
		return false
	return (w.pts as Array).all(func(q): return (q as Vector2).is_finite()) and (w.ys_walk as Array).all(func(y): return is_finite(y) and absf(y) < 20.0)


func _init() -> void:
	Households.ready()
	Towns.ready()
	Levelling.ready()
	LaneStone.ready()
	PlotField.hill = true
	PlotField.land = "hill"                                    # (the test hillside: it falls away to the south)
	var f := PlotField.new()                                   # the field by itself: no town, no picture
	Breakwall.ready()
	var B := f.breakwalls()
	# every few metres down the hill: land above the wall's top, land below it, and (as on a real shore) the place where the two are level
	var tried := 0
	var some := 0
	var broken := {}
	for x in range(-30, 31, 30):
		for z in range(-60, 61, 5):
			var at := Vector2(x, z)
			for long: float in [0.0, 0.01, 0.3, 1.0, 1.1, 1.2, 1.25, 1.3, 2.0, 9.0]:
				for turn: float in [0.0, 2.1]:
					var w := B.of(PackedVector2Array([at, at + Vector2(0, long).rotated(turn)]), [])
					tried += 1
					some += 0 if w.is_empty() else 1
					if not whole(w):
						broken["%.2f m" % long] = broken.get("%.2f m" % long, []) + [at]
					if long == 0.0 and not w.is_empty():
						broken["no length, but a way"] = broken.get("no length, but a way", []) + [at]
	ok(broken.is_empty(), "a wall just begun on the land: %s" % str(broken).left(600))
	ok(some > 30, "some of these walls have a way on to them (%d of %d)" % [some, tried])
	# the wall's top level with the ground where it starts: it has a way at once, however short it is
	for top_at: Array in [["quay", 1.5], ["wall", 1.5], ["quay", 1.25], ["lane", 1.7]]:
		for long: float in [0.0, 1.0, 1.1, 1.2, 1.2001, 1.25, 1.3, 1.6, 2.4, 6.0, 20.0]:
			var pts := PackedVector2Array([Vector2.ZERO, Vector2(long, 0)])
			var w := BreakwallWay.find(pts, 1.0, 2.0, 0.75, float(Breakwall.cfg.above_water), func(_p): return -3.0, func(_p): return [], func(_p): return 50.0, func(_p): return false, top_at)
			if w.is_empty():
				continue
			w["side"] = 1.0
			w["kind"] = "quay"
			B._walked(w, 2.0, 0.75, func(_p): return false)
			ok(whole(w), "from a %s at %.2f m, %.2f m long: %d spots to walk" % [top_at[0], top_at[1], long, (w.pts as Array).size()])
			ok((w.pts[-1] as Vector2).x <= long + 0.01 and (long < 2.0 or absf((w.pts[-1] as Vector2).x - (long - float(BreakwallWay.cfg().stop))) < 0.01), "the last of them stops short of its outer end (%.2f of %.2f m)" % [(w.pts[-1] as Vector2).x, long])
	# two clicks, and the pointer still on the second one
	for long: float in [0.0, 0.01, 1.2, 1.3, 5.0]:
		var w := B.of(PackedVector2Array([Vector2(0, -10), Vector2(0, 12), Vector2(long, 12)]), [])
		ok(whole(w), "a second run of %.2f m" % long)
	for v in f.get_property_list():                              # its own nodes were never put in the scene: free them one by one
		var o = f.get(str(v.name)) if int(v.type) == TYPE_OBJECT else null
		if is_instance_valid(o) and o is Node and o != f and (o as Node).get_parent() == null:
			(o as Node).free()
	f.free()
	print("breakwall_start_test: %d checks, %d failed (%d walls tried on the hillside, %d with a way)" % [n, bad, tried, some])
	quit(1 if bad > 0 else 0)
