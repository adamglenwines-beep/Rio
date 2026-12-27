extends SceneTree
## Tests for the sea with several islands (Island, J1). Run from the repo root:
##   godot --headless --path godot -s tests/islands_test.gd

const I := preload("res://scripts/island.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	# the home island alone, as before J1
	I.reset()
	I.only_home = true
	ok(I.ready(), "the home island's file is read")
	ok(I.isles.size() == 1, "--oneisland: one island")
	var port := Vector2(74, -78)
	var h_port: float = I.parts(60, -60).x
	var h_peak: float = I.parts(0, 0).x
	var c_port: float = I.coast(60, -60)
	var res_one := I.resources().size()
	ok(I.to_map(Vector2(900, 900)) == Vector2(900, 900), "one island: every spot is its own place in the maps")
	ok(I.pack(0).size == Vector2(384, 384) and I.pack(0).lo == Vector2(-192, -192), "one island: the maps cover its square")
	# the whole sea
	I.reset()
	I.only_home = false
	ok(I.ready(), "the sea is read")
	var S: Dictionary = I.sea
	ok(I.isles.size() == (S.islands as Array).size() and I.isles.size() >= 3, "every island of sea.json is in the sea (%d)" % I.isles.size())
	ok(str(I.isles[0].name) == "capraia" and I.isles[0].at == Vector2.ZERO, "the home island is first, at 0, 0")
	ok(I.parts(60, -60).x == h_port and I.parts(0, 0).x == h_peak and I.coast(60, -60) == c_port, "the home island's heights and coast are what they were alone")
	ok(I.which(port.x, port.y) == 0, "the port cove is on the home island")
	for i in range(1, I.isles.size()):
		var s: Dictionary = I.isles[i]
		var nm := str(s.name)
		ok(I.index_of(nm) == i, "%s is found by name" % nm)
		ok(I.which(s.at.x, s.at.y) == i, "%s: its middle is on it" % nm)
		ok(I.which(s.at.x + s.half - 1.0, s.at.y - s.half + 1.0) == i, "%s: the corner of its square is its own" % nm)
		ok(I.which(s.at.x + s.half + 1.0, s.at.y) != i, "%s: just outside its square is not" % nm)
		# no two squares overlap, and there is open sea between them
		for j in range(0, i):
			var o: Dictionary = I.isles[j]
			var gap: float = maxf(absf(s.at.x - o.at.x), absf(s.at.y - o.at.y)) - s.half - o.half
			ok(gap >= 100.0, "%s and %s have sea between them (%d m between their squares)" % [nm, str(o.name), int(gap)])
		# heights across the offset: the grid's own middle value comes back at the island's middle
		var m: int = s.n
		var mid: float = s.h[(m / 2) * m + m / 2]
		ok(absf(I.parts(s.at.x, s.at.y).x - mid) < 0.001, "%s: the height at its middle is its file's middle value" % nm)
		var land := 0
		var highest := -100.0
		for k in 400:
			var p: Vector2 = s.at + Vector2(((k * 37) % 200) / 200.0 - 0.5, ((k * 91) % 200) / 200.0 - 0.5) * 2.0 * s.half * 0.98
			var y: float = I.parts(p.x, p.y).x
			highest = maxf(highest, y)
			if y > 0.0:
				land += 1
				ok(I.coast(p.x, p.y) > -3.0, "%s: land at %s is inside its coast" % [nm, p]) if k % 40 == 0 else null
		ok(land > 20 and land < 380 and highest > 2.0, "%s has land and sea in its square (%d of 400 spots are land, highest %.1f m)" % [nm, land, highest])
		ok(I.coast(s.at.x - s.half + 2.0, s.at.y - s.half + 2.0) < 0.0, "%s: the corner of its square is sea" % nm)
		var sv: Array = I.start_view(i)
		ok(I.which(sv[0], sv[2]) == i, "%s: its opening view looks at it" % nm)
		for r in I.resources("", i):
			ok(I.which(r.at.x, r.at.y) == i and int(r.isle) == i, "%s: its %s is on it" % [nm, str(r.kind)])
		for q in I.springs(i):
			ok(I.which(q.x, q.y) == i and I.parts(q.x, q.y).x > 0.5 and I.coast(q.x, q.y) > 0.0, "%s: its spring at %s is on dry land" % [nm, q])
		for st in I.sites(i):
			ok(I.which(st.at.x, st.at.y) == i and absf(I.coast(st.at.x, st.at.y)) < 8.0, "%s: its place %s is on its shore" % [nm, str(st.label)])
	# open sea between the islands
	var a: Dictionary = I.isles[1]
	var between: Vector2 = a.at * 0.5
	ok(I.which(between.x, between.y) == -1, "half way to the next island is open sea")
	ok(I.parts(between.x, between.y).x == -float(I.cfg.sea_depth) and I.coast(between.x, between.y) < -100.0, "and the sea is at its full depth there")
	ok(I.resources().size() >= res_one and I.resources("", 0).size() == res_one, "the home island's resources are still its own (%d)" % res_one)
	ok(I.sites(0).size() == (I.cfg.sites as Dictionary).size(), "and its named places")
	# the packed maps: each island's square has its own room, and a spot comes back from it
	for which_map in 2:
		var pk := I.pack(which_map)
		var rect := Rect2(pk.lo, pk.size)
		ok(I.to_map(port, which_map) == port, "map %d: the home island keeps its place" % which_map)
		ok(is_inf(I.to_map(between, which_map).x), "map %d: the open sea has no place" % which_map)
		var rooms := []
		for i in I.isles.size():
			var s: Dictionary = I.isles[i]
			var mg := float(S.shore_margin) if which_map == 1 else 0.0
			var c := I.to_map(s.at, which_map)
			var room := Rect2(c - Vector2(s.half + mg, s.half + mg), Vector2(s.half + mg, s.half + mg) * 2.0)
			ok(rect.encloses(room), "map %d: %s's square is inside the map" % [which_map, str(s.name)])
			for r in rooms:
				ok(not room.intersects(r), "map %d: %s's square overlaps no other" % [which_map, str(s.name)])
			rooms.append(room)
			var p: Vector2 = s.at + Vector2(s.half * 0.7, -s.half * 0.4)
			ok(I.from_map(I.to_map(p, which_map), which_map).distance_to(p) < 0.001, "map %d: a spot on %s comes back from the map" % [which_map, str(s.name)])
			ok(I.to_map(p, which_map) - p == (I.to_map(s.at, which_map) - s.at) and (I.to_map(p, which_map) - p) == (I.to_map(p, which_map) - p).round(), "map %d: %s is moved whole, by whole metres" % [which_map, str(s.name)])
		var sea_rect := Rect2(I.isles[0].at, Vector2.ZERO)             # N2: the sea the islands really cover (it grew with the fourth island)
		for s2 in I.isles:
			sea_rect = sea_rect.expand(s2.at - Vector2(s2.half, s2.half)).expand(s2.at + Vector2(s2.half, s2.half))
		ok(pk.size.x * pk.size.y < 0.9 * sea_rect.size.x * sea_rect.size.y, "map %d is smaller than the sea it stands for (%d by %d m against %d by %d)" % [which_map, int(pk.size.x), int(pk.size.y), int(sea_rect.size.x), int(sea_rect.size.y)])
	# J2: the scripted first steps on each island stand on that island (data/play.json -> test_islands)
	var TI: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/play.json")).get("test_islands", {})
	var HH: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/households.json"))
	for nm in TI:
		if not (TI[nm] is Dictionary):
			continue
		var i := I.index_of(str(TI[nm].get("island", nm)))        # N2: an entry may name its island
		ok(i > 0, "%s has a script and is in the sea" % nm)
		if i <= 0:
			continue
		var s: Dictionary = I.isles[i]
		ok(not bool(s.stand_in), "%s is read from its own ground file" % nm)
		var well: Vector2 = Vector2(TI[nm].well[0], TI[nm].well[1]) + s.at
		var nearest := INF
		for q in I.springs(i):
			nearest = minf(nearest, (q as Vector2).distance_to(well))
		ok(nearest <= float(HH.springs.snap), "%s: the script's well is on one of its springs" % nm)
		for q in TI[nm].lane:
			var p: Vector2 = Vector2(q[0], q[1]) + s.at
			ok(I.which(p.x, p.y) == i and I.parts(p.x, p.y).x > 0.5, "%s: the script's lane point %s is on its dry land" % [nm, q])
		ok(I.springs(i).size() >= 1 and I.sites(i).size() >= 1 and I.resources("", i).size() >= 3, "%s has springs, a named cove and resources" % nm)
	ok(I.resources("shellfish", I.index_of("giannutri")).size() >= 1 and I.resources("fishing", I.index_of("giannutri")).size() >= 2, "Giannutri has fishing grounds and shellfish beds")
	ok(I.resources("stone", I.index_of("palmaria")).size() >= 2, "Palmaria has stone")
	ok("stand-in" in str(I.isles[I.index_of("palmaria")].cfg.name).to_lower(), "Palmaria is named as a stand-in")
	ok(I.springs(0).is_empty(), "the home island's springs stay in households.json")
	# J2: lanes on two islands far apart: each has its own window in the plots' raster, so the
	# raster does not cover the sea between, and the plan on each is what it would be alone
	var PL = load("res://scripts/plots.gd")
	var g: Dictionary = I.isles[I.index_of("giannutri")]
	var lane_a := [Vector2(72, -58), Vector2(86, -58), Vector2(93, -46)]
	var lane_b := [Vector2(-28, -66) + g.at, Vector2(-10, -68) + g.at, Vector2(10, -68) + g.at]
	var count := func(lanes: Array, isle_of: Callable) -> Array:
		PL.isle_of = isle_of
		var pl = PL.new()
		for i in lanes.size():
			pl.paths.append({"id": i + 1, "pts": lanes[i], "closed": false})
		pl.generate()
		var on_a := 0
		var on_b := 0
		for hh in pl.houses:
			if I.which(hh.m.x, hh.m.y) == 0:
				on_a += 1
			else:
				on_b += 1
		return [on_a, on_b, pl._nx * pl._nz, pl]
	var alone_a: Array = count.call([lane_a], Callable())
	var alone_b: Array = count.call([lane_b], Callable())
	var both: Array = count.call([lane_a, lane_b], I.which_at)
	var plain: Array = count.call([lane_a, lane_b], Callable())
	ok(int(alone_a[0]) > 0 and int(alone_b[1]) > 0, "a lane on each island gives plots (%d and %d)" % [int(alone_a[0]), int(alone_b[1])])
	ok(int(both[0]) == int(alone_a[0]) and int(both[1]) == int(alone_b[1]), "together each island has the plots it has alone (%d and %d)" % [int(both[0]), int(both[1])])
	ok(int(both[2]) < 2 * (int(alone_a[2]) + int(alone_b[2])) and int(both[2]) * 4 < int(plain[2]), "and the raster is the two towns' size, not the sea's (%d squares, not %d)" % [int(both[2]), int(plain[2])])
	var plb = both[3]
	PL.isle_of = I.which_at
	ok(plb.lane_at(lane_a[1]) != 0 and plb.lane_at(lane_b[1]) != 0 and plb.lane_at(g.at * 0.5) == 0, "a lane is found on each island and none in the sea between")
	ok(plb.ws(plb.rs(lane_b[1])).distance_to(lane_b[1]) < 0.001 and plb.rs(lane_a[1]) == lane_a[1], "a spot comes back from the raster; the home island's lanes are not moved")
	PL.isle_of = Callable()
	var sh := I.shader_isles(0)
	ok(int(sh.n) == I.isles.size() - 1 and (sh.box as Array).size() == int(sh.n) and int(sh.n) <= 4, "the shader is told about the other islands (at most 4)")
	print("Island tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
