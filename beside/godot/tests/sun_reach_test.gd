extends SceneTree
## V4: how far the shadows of sun and moon reach (scripts/sun_reach.gd, data/sun_shadows.json).
## godot --headless --path godot --script tests/sun_reach_test.gd
var n := 0
var bad := 0

func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("FAILED: ", what)


func _init() -> void:
	SunReach.ready()
	var F := deg_to_rad(45.0)
	var old := SunReach.close_plan()
	ok(old.reach == 110.0 and not old.one and is_equal_approx(old.rings[0] * 110.0, 11.0), "the old way: 110 m, first ring 11 m")
	for tilt in [8.0, 20.0, 45.0, 80.0]:                     # close by nothing changes
		for d in [4.0, 10.0, 30.0]:
			ok(SunReach.plan(d, deg_to_rad(tilt), F) == old, "as it was at %.0f m, tilt %.0f" % [d, tilt])
	for tilt in range(8, 89, 4):
		var down := deg_to_rad(tilt)
		for d in [35, 40, 50, 70, 100, 150, 200, 250, 400]:
			var p := SunReach.plan(d, down, F)
			var s := SunReach.seen(d, down, F)
			var where := "%d m, tilt %d" % [d, tilt]
			ok(p.reach >= 1.04 * d, "the middle of the picture has its shadows: " + where)
			ok(p.reach >= minf(110.0, s.y) - 0.01, "never less than the old reach where he can see that far: " + where)
			ok(p.reach <= 960.0, "the reach has an end: " + where)
			if not p.one:
				ok(p.rings[0] < p.rings[1] and p.rings[1] < p.rings[2] and p.rings[2] < 1.0 and p.rings[0] * p.reach >= 10.99, "four rings in order, the first at least 11 m: " + where)
			# how large one dot of the shadow's map is, against the old way, at the middle of the picture (where the old way had a shadow at all)
			if d < 100:
				ok(dot(p, d) <= dot(old, d) * 1.02, "as sharp as before at the middle: %s (%.3f, was %.3f m)" % [where, dot(p, d), dot(old, d)])
			ok(dot(p, d) < d * 0.0019, "a dot of shadow is no more than about two dots of the picture: %s (%.3f m)" % [where, dot(p, d)])
	# a slow zoom: the reach only grows on the way out and only shrinks on the way in, in small steps, and it does not flicker
	for d in [45.0, 60.0, 80.0]:                             # low along the waterfront: the hillside behind the town too (26 Dec 2026)
		ok(SunReach.plan(d, deg_to_rad(10.0), F).reach >= 230.0, "looking along the ground from %.0f m: 230 m and more" % d)
		ok(SunReach.plan(d, deg_to_rad(32.0), F).reach < 250.0, "looking down from %.0f m: no further than the picture" % d)
	for tilt in [8.0, 20.0, 40.0, 60.0]:
		for way in 2:
			var was := {}
			var changes := 0
			var switches := 0
			for i in 800:
				var t: float = i / 799.0
				var d := 10.0 * pow(25.0, t if way == 0 else 1.0 - t)
				var p := SunReach.plan(d, deg_to_rad(tilt), F, 0.0, was)
				if not was.is_empty():
					if p.reach != was.reach or p.one != was.one:
						changes += 1
					if p.one != was.one:
						switches += 1
					elif p.reach != was.reach:
						ok((p.reach > was.reach) == (way == 0), "it goes one way only: %.1f m" % d)
						ok(maxf(p.reach / was.reach, was.reach / p.reach) < 1.13, "small steps: %.1f m, %.0f after %.0f" % [d, p.reach, was.reach])
				was = p
			ok(switches <= 1, "from rings to one map and not back: %d times" % switches)
			ok(changes < 60, "few changes: %d" % changes)
	var p1 := SunReach.plan(120.0, 0.7, F)                    # trembling about one spot: nothing moves
	var same := true
	var last: Dictionary = p1
	for i in 50:
		var q := SunReach.plan(120.0 + (0.4 if i % 2 == 0 else -0.4), 0.7, F, 0.0, last)
		if i > 1:
			same = same and q.reach == last.reach and q.one == last.one
		last = q
	ok(same, "no flicker when he trembles about one height")
	ok(SunReach.plan(120.0, 0.7, F, 60.0).reach > p1.reach, "from a hilltop the shadows reach down to the town by the sea")
	# the sheets that throw a wall's shadow for its parts from high up
	var wall := Node3D.new()
	var made := {}
	for w in [["window", Vector3(2.4, 2.95, 0.4), -0.2], ["balcony", Vector3(2.4, 2.95, 1.2), 0.5], ["trim", Vector3(2.4, 0.3, 0.1), 0.0]]:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		mi.mesh.size = w[1]
		mi.position = Vector3(1.2, 1.5, w[2])
		SunReach.sort_part(mi)
		wall.add_child(mi)
		made[w[0]] = mi
	SunReach.sheet(wall, 7.2, 9.2)
	var sh: MeshInstance3D = wall.get_node("ShadeSheet")
	var box: AABB = sh.transform * sh.mesh.get_aabb()
	ok(is_equal_approx(box.size.x, 7.2) and is_equal_approx(box.size.y, 9.2) and box.position.z < 0.0 and box.position.z > -0.45, "the sheet is as large as the wall and lies inside it")
	ok(sh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "nobody sees the sheet")
	for d in [10.0, 30.0, 40.0, 50.0, 61.0, 100.0, 250.0]:
		var c := SunReach.casters(SunReach.plan(d, 0.6, F))
		var high: bool = d > float(SunReach.cfg.sheet.from)
		ok((c & sh.layers != 0) == high and (c & made.window.layers != 0) == not high, "at %.0f m either the sheet or the wall's parts throw the shadow, never both" % d)
		ok(c & made.balcony.layers != 0, "a balcony throws its own at %.0f m" % d)
		ok((c & made.trim.layers != 0) == (d <= float(SunReach.cfg.thin.from)), "thin parts only close by, %.0f m" % d)
		ok(c & 1 != 0, "all else always does, %.0f m" % d)
	var ch := MeshInstance3D.new()                          # a chimney: shaft 0.6, a pointed cap 0.86 wide and 0.26 high on top
	var cb := BoxMesh.new()
	cb.size = Vector3(0.86, 2.4, 0.86)
	ch.mesh = cb
	SunReach.box(ch, true)
	var bx := (ch.get_child(-1, true) as MeshInstance3D).transform * AABB(Vector3.ONE * -0.5, Vector3.ONE)
	ok(bx.end.y <= 1.2 - 0.26 and is_equal_approx(bx.position.y, -1.2) and bx.size.x < 0.6, "a chimney's box ends under its cap and lies inside its shaft")
	ch.free()
	ok(SunReach.casters(old) & sh.layers == 0 and SunReach.casters(old) & made.window.layers != 0, "the old way knows no sheets")
	wall.free()
	# the twins in one piece of what is in several (26 Dec 2026)
	var yard := Node3D.new()
	for what in [["store_house", "", true], ["market_stall", "", true], ["shrine", "", false], ["tartana", "Afloat", false], ["gozzo", "Afloat", false], ["olive_basket", "", false]]:
		if not PropKit.pieces.has(what[0]) and what[0] == "shrine":
			continue
		var inst := PropKit.add(yard, what[0], Vector3.ZERO, 0.0, what[1])
		var twins := 0
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			if mi.layers != SunReach.SHEET:
				var b := mi.mesh.get_aabb().size * mi.transform.basis.get_scale().abs()
				if mi.visible and maxf(b.x, maxf(b.y, b.z)) < 1.0:
					ok(mi.layers == SunReach.SMALL, "%s: a small part throws none from far out" % what[0])
				ok((mi.layers == SunReach.WALL) == (mi.get_child_count(true) > mi.get_child_count()), "%s: only what has a twin leaves its shadow to it" % what[0])
				continue
			twins += 1
			var of := mi.get_parent() as MeshInstance3D
			ok(mi.mesh.get_surface_count() == 1 and mi.mesh.get_aabb().position.distance_to(of.mesh.get_aabb().position) < 0.02 and mi.mesh.get_aabb().size.distance_to(of.mesh.get_aabb().size) < 0.02, "%s: one piece, the same shape: %s, %s" % [what[0], mi.mesh.get_aabb(), of.mesh.get_aabb()])
			ok(mi.mesh.get_faces().size() >= of.mesh.get_faces().size() * 0.98, "%s: nothing of it is missing" % what[0])
			ok(mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and of.layers == SunReach.WALL, "%s: nobody sees the twin" % what[0])
			ok(not mi in of.get_children(), "%s: and nobody takes it for a part" % what[0])
		ok((twins > 0) == what[2], "%s: %d twins" % [what[0], twins])
	yard.free()
	StoneRun.set_on("shadows", false)
	ok(not SunReach.on(), "the switch")
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)


## How large one dot of the shadow's map is on the ground, in metres, at this depth (as the engine works it out).
func dot(p: Dictionary, depth: float) -> float:
	var a := 0.05
	var b: float = p.reach
	if not p.one:
		for r in p.rings:
			if depth < r * p.reach:
				b = r * p.reach
				break
			a = r * p.reach
	var wide := tan(deg_to_rad(22.5)) * 16.0 / 9.0
	var c := Vector3(tan(deg_to_rad(22.5)), wide, 0.0)
	var mid := (a + b) * 0.5
	var radius := maxf(Vector3(c.x * b, c.y * b, b - mid).length(), Vector3(c.x * a, c.y * a, mid - a).length())
	return 2.0 * radius / (4096.0 if p.one else 2048.0)
