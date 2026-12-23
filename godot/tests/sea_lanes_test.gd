extends SceneTree
## Tests for the sea lanes (SeaLanes, K2). Run from the repo root:
##   godot --headless --path godot -s tests/sea_lanes_test.gd
## First a made-up sea with a wall of land in it; then the real sea: a dock end off every
## stretch of every island's coast, sailed to every other, and no course may cross land.

const L := preload("res://scripts/sea_lanes.gd")
const I := preload("res://scripts/island.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## The two seas, as named functions: SeaLanes keeps the one it is given to the end, and a nameless one (func(...): ...) then
## crashes Godot as it closes (A4; claude/engine-facts.md).
func _wall_sea(x: float, z: float) -> float:
	return 6.0 if absf(x) < 8.0 and z > -60.0 and z < 40.0 else -5.0


func _real_sea(x: float, z: float) -> float:
	return I.parts(x, z).x


func _init() -> void:
	L.ready()
	# (a) a made-up sea: 5 m deep everywhere, with a wall of land from z = -60 to z = 40 at x = 0
	L.setup(_wall_sea, Rect2(-100, -100, 200, 200))
	var a := Vector2(-60, 0)
	var b := Vector2(60, 0)
	var p := L.path(a, b)
	ok(p.size() > 2, "a course round a wall has corners (%d points)" % p.size())
	ok(p[0] == a and p[-1] == b, "it starts and ends where asked")
	ok(L.crosses_land(p) == null, "it does not cross the wall")
	ok(L.crosses_land(PackedVector2Array([a, b])) != null, "the straight line does (the check itself works)")
	ok(L.length(p) > a.distance_to(b) + 20.0 and L.length(p) < 260.0, "it is longer than the straight line, but not silly (%.0f m against %.0f)" % [L.length(p), a.distance_to(b)])
	var south := false
	for q in p:
		south = south or q.y > 40.0
	ok(south, "it goes round the nearer end of the wall (the south)")
	var open_p := L.path(Vector2(-60, -90), Vector2(60, -90))
	ok(open_p.size() == 2, "across open water the course is one straight run")
	var mid: Dictionary = L.along(p, 0.5)
	ok(L.crosses_land(PackedVector2Array([mid.at, mid.at])) == null, "half way along, the boat is on water")
	ok(is_equal_approx((L.along(p, 0.0).at as Vector2).distance_to(a), 0.0) and is_equal_approx((L.along(p, 1.0).at as Vector2).distance_to(b), 0.0), "along() runs from the start to the end")
	ok(L.path(a, b) == p, "the same course is given again (kept, not worked out twice)")
	var inland := L.path(Vector2(0, 0), b)                    # a start on the land itself: from the nearest water
	ok(inland.size() >= 2 and inland[-1] == b, "a start on land still gets a course, from the nearest water")
	# D3: whether there is a way at all is asked of a map of the waters, not of a course: the same answer, much sooner
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var differ := 0
	var shut := 0
	for round_ in 12:
		var walls := []
		for w in 6 + round_ * 5:                                  # walls and squares strewn about, some of them meeting
			var c := Vector2(rng.randf_range(-130, 130), rng.randf_range(-130, 130))
			var u := Vector2.from_angle(rng.randf() * PI) * rng.randf_range(8, 90)
			var v := u.orthogonal().normalized() * rng.randf_range(3, 9)
			walls.append([c - u - v, c + u - v, c + u + v, c - u + v])
		L.set_blocks(walls)
		for n in 25:
			var q := Vector2(rng.randf_range(-190, 190), rng.randf_range(-190, 190))
			var r := Vector2(rng.randf_range(-190, 190), rng.randf_range(-190, 190))
			var sq := L._snap(q)
			var sr := L._snap(r)
			var by_course: bool = sq.x >= 0 and sr.x >= 0 and not L._astar(sq, sr).is_empty()
			shut += 0 if by_course else 1
			differ += 0 if L.reaches(q, r) == by_course else 1
	ok(differ == 0 and shut > 20, "reaches() says what looking for a course would say (300 pairs, %d of them shut off, %d different)" % [shut, differ])
	L.set_blocks([])
	L.cfg.on = false
	ok(L.path(a, b).size() == 2, "on=false: straight lines, as before")
	L.cfg.on = true

	# (b) the real sea
	I.reset()
	I.only_home = false
	ok(I.ready() and I.isles.size() >= 3, "the sea with its islands is read")
	var r := Rect2()
	for i in I.isles.size():
		var s: Dictionary = I.isles[i]
		var sq := Rect2((s.at as Vector2) - Vector2.ONE * float(s.half), Vector2.ONE * float(s.half) * 2.0)
		r = sq if i == 0 else r.merge(sq)
	L.setup(_real_sea, r)
	var docks := []                                          # a dock's end off the coast, every 30 degrees round each island
	for i in I.isles.size():
		var s: Dictionary = I.isles[i]
		for k in 12:
			var dir := Vector2.from_angle(TAU * k / 12.0)
			var d := float(s.half) * 1.4
			while d > 0.0 and _real_sea(s.at.x + dir.x * d, s.at.y + dir.y * d) < 0.0:
				d -= 1.0                                         # in from the open sea to the first land
			if d > 0.0:
				docks.append([(s.at as Vector2) + dir * (d + 14.0), i])   # a dock reaches about 14 m out
	for named in [Vector2(86, -73) + Vector2(10, -6), Vector2(536, 131) + Vector2(6, 10)]:   # the scripted games' docks
		docks.append([named, I.which(named.x, named.y)])
	ok(docks.size() >= 30, "docks all round every island (%d)" % docks.size())
	var t0 := Time.get_ticks_msec()
	var crossed := 0
	var longest := 0.0
	var worst := 1.0
	var pairs := 0
	var first_bad := ""
	for i in docks.size():
		for j in i:                                           # every two docks once, taking turns which end the boat starts from (A4: both ways took 158 s, nearly half of all the tests' time)
			var da: Vector2 = docks[i if (i + j) % 2 == 0 else j][0]
			var db: Vector2 = docks[j if (i + j) % 2 == 0 else i][0]
			var c := L.path(da, db)
			pairs += 1
			var hit = L.crosses_land(c)
			if hit != null:
				crossed += 1
				if first_bad == "":
					first_bad = "%s to %s crosses land at %s" % [da, db, hit]
			longest = maxf(longest, L.length(c))
			worst = maxf(worst, L.length(c) / maxf(1.0, da.distance_to(db)))
	print("Sea lanes: %d courses between %d docks in %d ms; longest %.0f m; the most roundabout is %.1f times the straight line" % [pairs, docks.size(), Time.get_ticks_msec() - t0, longest, worst])
	ok(crossed == 0, "no course between any two docks crosses land (%d did; %s)" % [crossed, first_bad])
	var straight := 0
	for i in docks.size():
		for j in i:
			if L.crosses_land(PackedVector2Array([docks[i][0], docks[j][0]])) != null:
				straight += 1
	ok(straight > 0, "straight lines would cross land on %d of those courses (so the test means something)" % straight)
	print("Sea lanes: straight lines would have crossed land on %d of %d courses" % [straight, pairs])
	print("Sea lane tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
