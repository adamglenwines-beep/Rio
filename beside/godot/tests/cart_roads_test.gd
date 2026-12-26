extends SceneTree
## Tests for the carts plan D1 (v1.194): where a cart road may run. The numbers to match are those of
## tools/island/cart_road_map.py, which made Adam's maps.
##   godot --headless --path godot -s tests/cart_roads_test.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)
	elif OS.get_cmdline_user_args().has("--say"):
		print("ok: ", what)


func _init() -> void:
	Island.ready("capraia")
	CartRoads.ready()
	var want := {"capraia": [10.0, 14.0, 76.0], "giannutri": [34.0, 14.0, 53.0], "palmaria": [29.0, 19.0, 53.0]}
	var joined := {"capraia": 152.0, "giannutri": 78.0, "palmaria": INF}
	for name in want:
		var i := Island.index_of(name)
		ok(i >= 0, "%s is in the sea" % name)
		if i < 0:
			continue
		var t0 := Time.get_ticks_msec()
		var sh: Array = CartRoads.shares(i)
		var ms := Time.get_ticks_msec() - t0
		var near := true
		for k in 3:
			near = near and absf(float(sh[k]) - float(want[name][k])) <= 4.0
		ok(near, "%s: green / amber / red %.1f / %.1f / %.1f per cent of the land (the map script: %d / %d / %d); worked out in %d ms" % [name, sh[0], sh[1], sh[2], int(want[name][0]), int(want[name][1]), int(want[name][2]), ms])
		var S: Dictionary = Island.isles[i].cfg.sites
		var keys: Array = S.keys()
		var at: Vector2 = Island.isles[i].get("at", Vector2.ZERO)
		var a := Vector2(S[keys[0]].at[0], S[keys[0]].at[1]) + at
		var b := Vector2(S[keys[1]].at[0], S[keys[1]].at[1]) + at
		t0 = Time.get_ticks_msec()
		var rs: Dictionary = CartRoads.route(i, a, b, true)
		var rt: Dictionary = CartRoads.route(i, a, b)
		ms = Time.get_ticks_msec() - t0
		if is_inf(float(joined[name])):
			ok((rs.pts as Array).is_empty() and (rt.pts as Array).is_empty(), "%s: no cart road joins %s and %s, by the script's rule or the tool's" % [name, keys[0], keys[1]])
			continue
		ok(absf(float(rs.length) - float(joined[name])) <= float(joined[name]) * 0.08, "%s: by the script's rule a cart road joins %s and %s in %.0f m, top %.1f m (the script: about %d m)" % [name, keys[0], keys[1], float(rs.length), float(rs.top), int(joined[name])])
		ok(not (rt.pts as Array).is_empty() and float(rt.length) <= float(joined[name]) * 1.2, "%s: by the tool's own rule it is %.0f m, top %.1f m (%d ms for both)" % [name, float(rt.length), float(rt.top), ms])
		var whole: Dictionary = CartRoads.check_line(rt.pts)
		ok(bool(whole.ok), "%s: every stretch of that road passes the tool's check (steepest climb %.3f, steepest hillside %.3f)" % [name, float(whole.climb), float(whole.slope)])
		var few: Array = CartRoads.thin(rt.pts)
		ok(bool(CartRoads.check_line(few).ok) and few.size() < (rt.pts as Array).size() / 3, "%s: it can be drawn with %d clicks instead of %d" % [name, few.size(), (rt.pts as Array).size()])
		if name == "capraia":
			ok(float(rs.top) <= 7.0, "capraia: the road keeps to the shore (never above %.1f m)" % float(rs.top))
			# straight up the hill behind Porto Vecchio
			var up := a
			var best := 0.0
			for k in 16:
				var q := a + Vector2.from_angle(TAU * k / 16.0) * 40.0
				var g := CartRoads.ground(q)
				if not is_inf(g.x) and g.x > best:
					best = g.x
					up = q
			var c: Dictionary = CartRoads.check(rt.pts[0], up)
			ok(not bool(c.ok) and not (c.bad as Array).is_empty() and CartRoads.words(c) != "", "capraia: a road straight up the hill behind Porto Vecchio (40 m along, to %.0f m up) is refused: %s" % [best, CartRoads.words(c)])
	# the classes
	var i0 := Island.index_of("capraia")
	var M: Dictionary = CartRoads.map(i0)
	var seen := [0, 0, 0, 0]
	var agree := true
	for k in range(0, int(M.n) * int(M.n), 37):
		var kind := int(M.cls[k])
		seen[kind] += 1
		var p := CartRoads.spot(i0, k / int(M.n), k % int(M.n))
		agree = agree and CartRoads.klass(p) == kind
		if kind == 3:
			agree = agree and float(M.slope[k]) > float(CartRoads.cfg.cross)
		if kind == 1:
			agree = agree and float(M.slope[k]) <= float(CartRoads.cfg.grade)
	ok(agree and seen[1] > 0 and seen[2] > 0 and seen[3] > 0 and seen[0] > 0, "a spot's class is read back the same, and green, amber and red keep to their limits")
	ok(CartRoads.klass(Vector2(5000, 5000)) == 0 and not bool(CartRoads.check(Vector2(5000, 5000), Vector2(5010, 5000)).ok), "the open sea is no place for a cart road")
	print("Cart road tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
