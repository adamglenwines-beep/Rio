extends "res://tests/qa/doors.gd"
## KA6 and KA7 (27 Dec 2026, Adam's photos 16 to 18): every wide door (the arched store door, and shop fronts) with the ground under its sill, and
## every opening of a house with a wall's stones in it; on a saved game or on made-up streets of the hilly island with a piazza cut into the slope.
##   godot --headless --path godot -- --play --nostages --qa=res://tests/qa/big_doors.gd --qasave=late
##   godot --headless --path godot -- --play --plotdraw --askplots --nostages --qa=res://tests/qa/big_doors.gd --streets=24 [--piazza] [--trades]
## Pictures: --views=name,x,z,turn,pitch,dist;...  --out=<dir>  --hour=21  (the house front nearest to x,z, seen from straight in front, `turn` degrees to its side)
## --piazza: a piazza in the middle of each layout. --trades: every house gets a trade that has a wide door. --each: a line for every one that is wrong.

const HIGH := 0.62                     # a low step reaches this far up (data/door_steps.json low_up_to)
var wide := {"boat": [], "shop": []}   # [how far the lowest corner of the sill hangs, the middle, where]
var bare_trades := 0                   # houses with a workshop's trade and no wide door
var trade_houses := 0
var stones_in := 0                     # stones of walls inside houses
var by_pad := 0
var before_doors := 0                 # doors with stones of a piazza's wall in the way, up to 1 m in front of them
var ends_n := 0                       # walls that end at a house front (PadFronts) right before a door
var hill_in := 0                      # doorways the hill shows in
var deep := {}                         # stones more than 0.4 m inside a house, by whose wall it is
var openings := {}                     # doors and windows with a wall's stones in them
var houses_n := 0
var cuts := [0, 0]


func run(main) -> void:
	m = main
	f = m.field
	StoneWall.keep = true
	DoorStepsView.keep = true
	m.get_viewport().disable_3d = true
	Growth.speed = "slow"
	Play.ready()
	Play.cfg["autosave"] = false
	for i in 10:
		await m.get_tree().process_frame
	f.finish_steps()
	if QA.arg("views") != "":
		await _pictures()
		m.get_tree().quit(0)
		return
	if QA.arg("streets") == "":
		StoneWall.drawn = []
		f._svc_kept = {}
		f.services_changed()
		f.refresh()
		f.finish_steps()
		for i in 5:
			await m.get_tree().process_frame
		_look_at("save")
	else:
		await _streets_too(int(QA.arg("streets")))
	for k in wide:
		var L: Array = wide[k]
		var bins := [0, 0, 0, 0]
		for e in L:
			bins[0 if e[0] < 0.05 else (1 if e[0] <= HIGH else (2 if e[0] <= 1.2 else 3))] += 1
		print("Big doors: %d of kind %s: %d on the ground, %d up to one low step (%.2f m) over it, %d hang up to 1.2 m, %d hang higher" % [L.size(), k, bins[0], bins[1], HIGH, bins[2], bins[3]])
	print("Big doors: %d houses, %d with a workshop's trade, %d of those without a wide door" % [houses_n, trade_houses, bare_trades])
	print("Walls: doorways the hill shows in: %d" % hill_in)
	print("Walls: doors with a piazza's stones up to 1 m before them: %d; walls that end at a house front right before a door: %d" % [before_doors, ends_n])
	print("Walls: more than 0.4 m inside a house: %s" % str(deep))
	print("Walls: %d stones inside houses; openings with stones in them: %d %s, %d of them with a piazza's; cut ground looked at %d, bare %d" % [stones_in, openings.size(), str(_kinds()), by_pad, cuts[0], cuts[1]])
	m.get_tree().quit(0)


func _kinds() -> Dictionary:
	var out := {}
	for k in openings:
		out[openings[k]] = int(out.get(openings[k], 0)) + 1
	return out


func _streets_too(n: int) -> void:
	f.new_game()
	f.finish_steps()
	f.after_refresh = Callable()
	if QA.has("trades"):
		Uses.cfg.uses["home"]["ground"] = "workshop"
	var rng := RandomNumberGenerator.new()
	for i in n:
		StoneWall.drawn = []
		var lay := _layout(KINDS[i % KINDS.size()], rng, i)
		if QA.has("piazza"):
			_piazza(lay)
		_stand_all(lay)
		await _frames(2)                                          # (what is no longer wanted is gone)
		_look_at("%d %s" % [i, KINDS[i % KINDS.size()]])


func _look_at(where: String) -> void:
	houses_n += f.plots.houses.size()
	var stones := []
	var pads := {}                                             # the stones of piazzas' own walls
	if QA.has("each"):
		print("  %s: %d works of stone" % [where, StoneWall.drawn.size()])
	for e in StoneWall.drawn:
		if instance_from_id(e[0]) != null and (instance_from_id(e[0]) as Node).is_inside_tree():
			stones.append_array(e[1])
			if f.services_node.is_ancestor_of(instance_from_id(e[0])):
				for t: Transform3D in e[1]:
					pads[t.origin] = true
			var of := "piazzas" if f.services_node.is_ancestor_of(instance_from_id(e[0])) else "yards and lanes"
			for h in f.plots.houses:
				var small: Array = Geometry2D.offset_polygon(PackedVector2Array(h.poly), -0.4)
				for t: Transform3D in e[1]:
					if absf(t.origin.x - h.c.x) < 9.0 and absf(t.origin.z - h.c.y) < 9.0 and t.origin.y > float(h.floor_y) + 0.15 and not small.is_empty() and Geometry2D.is_point_in_polygon(Vector2(t.origin.x, t.origin.z), small[0]):
						deep[of] = int(deep.get(of, 0)) + 1
	var grid := {}
	for t: Transform3D in stones:
		var c := Vector2i(floori(t.origin.x / 4.0), floori(t.origin.z / 4.0))
		if not grid.has(c):
			grid[c] = []
		grid[c].append(t.origin)
	for h in f.plots.houses:
		if not f.house_nodes.has(h.key) or not (f.house_nodes[h.key] as Node).has_meta("info"):
			continue
		var poly := PackedVector2Array(h.poly)
		var small: Array = Geometry2D.offset_polygon(poly, -0.12)
		var c0 := Vector2i(floori(h.c.x / 4.0), floori(h.c.y / 4.0))
		var near := []
		for x in range(-4, 5):
			for z in range(-4, 5):
				near.append_array(grid.get(c0 + Vector2i(x, z), []))
		var inside := 0
		for o: Vector3 in near:
			if not small.is_empty() and o.y > float(h.floor_y) + 0.15 and Geometry2D.is_point_in_polygon(Vector2(o.x, o.z), small[0]):
				inside += 1
		stones_in += inside
		if inside > 0 and QA.has("each"):
			print("  %s: %d stones inside the house at %.1f,%.1f (%s)" % [where, inside, h.m.x, h.m.y, h.use])
		var info: Dictionary = f.house_nodes[h.key].get_meta("info")
		var has_wide := false
		for i in mini((info.walls as Array).size(), (h.local as Array).size()):
			var w: Dictionary = f._wall(h, i)
			for bay in info.walls[i].bays:
				var g := str(bay.ground)
				if not g in ["door", "archdoor", "boat", "shop", "window"]:
					continue
				var at: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * float(bay.u)
				var half := DoorStepsView.half_of(bay)
				if g in ["boat", "shop"]:
					has_wide = has_wide or g == "boat"
					var most := -9.0
					var mid := 0.0
					for u: float in [-1.0, 0.0, 1.0]:
						var d: float = float(h.floor_y) - _ground(at + (w.dir as Vector2) * u * half + (w.out as Vector2) * 0.6)
						most = maxf(most, d)
						if u == 0.0:
							mid = d
					wide[g].append([most, mid, at])
					if QA.has("each") and most >= 0.05:
						print("  %s: a %s of the %s house at %.1f,%.1f hangs %.2f m at its low end, %.2f in the middle (floor %.2f, lane %d)" % [where, g, h.use, at.x, at.y, most, mid, h.floor_y, int(h.get("path", -1))])
				if g != "window":                                      # does the hill show in the doorway?
					var worst := 0.0
					for u: float in [-0.8, 0.0, 0.8]:
						for d: float in [-0.1, -0.25, -0.4]:
							var q: Vector2 = at + (w.dir as Vector2) * u * half + (w.out as Vector2) * d
							if not _is_cut(q):
								worst = maxf(worst, PlotField.height_raw(q.x, q.y) - float(h.floor_y))
					var low: float = f.door_ground(at + (w.out as Vector2) * 0.6)
					var way := 0                                        # (the judge of 26 Dec: a stub of wall stood on the way to a door)
					for o: Vector3 in near:
						var r := Vector2(o.x, o.z) - at
						if pads.has(o) and absf(r.dot(w.dir)) < half and r.dot(w.out) > 0.05 and r.dot(w.out) < 1.0 and o.y > low + 0.05 and o.y < low + 1.6:
							way += 1
					if way > 0:
						before_doors += 1
						if QA.has("each"):
							print("  %s: %d stones of a piazza's wall before a %s of the %s house at %.1f,%.1f (floor %.2f, ground %.2f)" % [where, way, g, h.use, at.x, at.y, h.floor_y, low])
					for sv in f.services:
						if not sv.has("pad_y"):
							continue
						for fr in f.pad_fronts(sv):
							for e in [[fr.a0, 1.0, float(fr.get("run0", 0.0)) > 0.0], [fr.a1, -1.0, float(fr.get("run1", 0.0)) > 0.0]]:
								var p0: Vector2 = PadFronts.into(sv.at, fr, e[0], e[1])
								var p1: Vector2 = sv.at + Vector2.from_angle(e[0]) * (Towns.rim(sv.at, e[0]) + float(Levelling.cfg.margin))
								if e[2] or p0.distance_to(at) > 9.0 or PlotField.height_raw(p1.x, p1.y) - float(sv.pad_y) < 0.1:
									continue
								for k in 11:
									var r := p0.lerp(p1, k / 10.0) - at
									if absf(r.dot(w.dir)) < half and r.dot(w.out) > -0.4 and r.dot(w.out) < 1.2:
										ends_n += 1
										if QA.has("each"):
											print("  %s: the wall's end at a house front runs before a %s at %.1f,%.1f" % [where, g, at.x, at.y])
										break
					if worst > 0.1:
						hill_in += 1
						if QA.has("each"):
							print("  %s: the hill shows %.2f m high in a %s of the %s house at %.1f,%.1f" % [where, worst, g, h.use, at.x, at.y])
				var hits := 0
				var of_pad := 0
				for o: Vector3 in near:
					var r := Vector2(o.x, o.z) - at
					if absf(r.dot(w.dir)) < half + 0.1 and r.dot(w.out) < 0.25 and r.dot(w.out) > -0.6 and o.y > float(h.floor_y) + (0.95 if g == "window" else 0.12) and o.y < float(h.floor_y) + 2.5:
						hits += 1
						of_pad += int(pads.has(o))
				by_pad += int(of_pad > 0)
				if of_pad > 0 and QA.has("each"):
					for sv in f.services:
						if sv.has("pad_y") and (sv.at as Vector2).distance_to(at) < 25.0:
							var R: float = Towns.rim(sv.at, (at - sv.at).angle()) + 1.0
							print("    the piazza at %.2f, its edge %.2f m off, this opening %.2f m; the hill behind the edge %.2f" % [sv.pad_y, R, at.distance_to(sv.at), PlotField.height_raw(sv.at.x + (at - sv.at).normalized().x * (R + 0.3), sv.at.y + (at - sv.at).normalized().y * (R + 0.3))])
				if hits > 0:
					openings["%s %d %d %d" % [where, int(h.seed), i, int(bay.i)]] = g
					if QA.has("each"):
						print("  %s: %d stones (%d of a piazza) in a %s of the %s house at %.1f,%.1f (floor %.2f)" % [where, hits, of_pad, g, h.use, at.x, at.y, h.floor_y])
		if str(Uses.cfg.uses[h.use].ground) == "workshop" and str(h.get("kind", "")) != "annex":
			trade_houses += 1
			if not has_wide:
				bare_trades += 1
	var c: Array = f.cut_check()
	cuts[0] += int(c[0])
	cuts[1] += int(c[1])
	if QA.has("each") and int(c[1]) > 0:
		print("  %s: bare cut ground at %s" % [where, str(c[2])])


## A piazza in the middle of the layout, cut into the slope.
func _piazza(lay: Dictionary) -> void:
	f.services.clear()
	var c := Vector2.ZERO
	for q: Vector2 in lay.shape:
		c += q / (lay.shape as Array).size()
	f.services.append({"kind": "second_well", "at": c, "town": 0, "y": PlotField.height_raw(c.x, c.y), "pad_y": Levelling.default_y(f.level_heights(c))})
	f.sync_pads()


func _pictures() -> void:
	if QA.arg("street") != "":
		var i := int(QA.arg("street"))
		f.new_game()
		f.finish_steps()
		f.after_refresh = Callable()
		if QA.has("trades"):
			Uses.cfg.uses["home"]["ground"] = "workshop"
		var lay := _layout(KINDS[i % KINDS.size()], RandomNumberGenerator.new(), i)
		if QA.has("piazza"):
			_piazza(lay)
		_stand_all(lay)
	m.get_viewport().disable_3d = false
	QA.prep(m, float(QA.arg("hour", "11.5")))
	for v in QA.arg("views").split(";", false):
		var b := v.split(",")
		var at := Vector2(float(b[1]), float(b[2]))
		var best := {}
		var how := INF
		for h in f.plots.houses:
			var w: Dictionary = f._wall(h, 0)
			var d := at.distance_to(((w.p as Vector2) + w.q) * 0.5)
			if d < how:
				how = d
				best = {"at": ((w.p as Vector2) + w.q) * 0.5, "out": w.out, "y": float(h.floor_y)}
		QA.look(m, Vector3(best.at.x, float(best.y) + 1.4, best.at.y), rad_to_deg(atan2(best.out.x, best.out.y)) + float(b[3]), float(b[4]), float(b[5]))
		await QA.snap(m, "%s/%s.jpg" % [QA.arg("out", "/tmp/big_doors"), b[0]], 5)


## The ground in front of a door: the piazza's where it stands at one, else as for every door. (The same sum as door_ground(), so that an older version can be counted too.)
func _ground(p: Vector2) -> float:
	for P in Levelling.pads:
		if not P.has("cut") and (P.at as Vector2).distance_squared_to(p) <= float(P.r) * float(P.r) and PlotField.height(p.x, p.y) == float(P.y):
			var ns: Array = f.plots.nearest_sample(p)
			return maxf(float(P.y), f.lane_ys[ns[0]][ns[1]]) if ns[0] >= 0 and ns[2] < f.plots.half_w + 0.2 else float(P.y)
	return f._pave_y(p)


## Is the ground cut away at this spot (for yards, or a piazza)?
func _is_cut(p: Vector2) -> bool:
	var mr: Rect2 = f.maps_rect()
	var q: Vector2 = f.map_spot(p)
	if is_inf(q.x) or not mr.has_point(q) or f.cut.is_empty():
		return false
	return f.cut[int((q.y - mr.position.y) / f.CUT_CELL) * int(mr.size.x / f.CUT_CELL) + int((q.x - mr.position.x) / f.CUT_CELL)] > 0
