extends SceneTree
## Plan N2: Gorgona, the fourth island, in the sea (data/sea.json, data/islands/gorgona.json).
##   godot --headless --path . -s tests/gorgona_test.gd
const I := preload("res://scripts/island.gd")
var n := 0
var bad := 0

func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)

func _init() -> void:
	I.reset()
	I.only_home = false
	ok(I.ready(), "the sea is read")
	var gi := I.index_of("gorgona")
	ok(gi == I.isles.size() - 1 and gi == 3, "Gorgona is the last island of the sea (so the others keep their places in old saves): index %d" % gi)
	var g: Dictionary = I.isles[gi]
	var at: Vector2 = g.at
	ok(str(g.cfg.name) == "Gorgona" and float(g.half) == 132.0, "its own file is read (not a stand-in): %s, half %s" % [str(g.cfg.name), str(g.half)])
	for i in gi:
		var o: Dictionary = I.isles[i]
		var gap: float = maxf(absf(o.at.x - at.x), absf(o.at.y - at.y)) - float(o.half) - float(g.half)
		ok(gap > 2.0 * float(I.sea.shore_margin), "%d m of sea between Gorgona's square and %s's (centres %d m apart)" % [int(gap), str(o.name), int((o.at as Vector2).distance_to(at))])
	var sp: Array = I.springs(gi)
	ok(sp.size() == 2, "it has two springs (%s)" % str(sp))
	for s in sp:
		var q: Vector2 = s
		ok(I.which(q.x, q.y) == gi and I.parts(q.x, q.y).x > 1.5 and I.coast(q.x, q.y) > 15.0, "the spring at %s is on Gorgona, %.1f m up, %.0f m from the water" % [str(q), I.parts(q.x, q.y).x, I.coast(q.x, q.y)])
	var kinds := {}
	for r in I.resources("", gi):
		kinds[str(r.kind)] = int(kinds.get(str(r.kind), 0)) + 1
	ok(int(kinds.get("fishing", 0)) == 3 and int(kinds.get("woods", 0)) == 2 and int(kinds.get("stone", 0)) == 2 and int(kinds.get("anchovies", 0)) == 1 and kinds.size() == 4, "level 1 resources only: 3 fishing grounds, 2 woods, 2 quarry rocks, and the anchovy ground F4 added (%s)" % str(kinds))
	Chart.ready()
	Chart.reset("capraia")
	ok(not Chart.known("gorgona") and Chart.known("capraia"), "a new game does not know Gorgona: it shows as an old chart")
	ok(Origins.of_island("gorgona") == "gorgona" and str(Origins.cfg.kinds.gorgona.name) != "", "its stone has its own name: %s" % str(Origins.cfg.kinds.gorgona.name))
	# no way by land between the two plains; a way by land on Capraia as before
	Haul.ready()
	var hf := func(x: float, z: float) -> float: return I.parts(x, z).x
	var a: Vector2 = sp[0]
	var b: Vector2 = sp[1]
	var over := Haul.land_effort(a, b, hf)
	ok(is_inf(over), "there is no way by land between Gorgona's two springs (effort %s)" % str(over))
	ok(Routes.cannot(1, 2, "wood", "gozzo", {}, {"land": true, "land_effort": over}) == "There is no way by land between these towns.", "so a land route between its two towns is refused: '%s'" % Routes.cannot(1, 2, "wood", "gozzo", {}, {"land": true, "land_effort": over}))
	ok(Routes.cannot(1, 2, "fish", "gozzo", {}, {}) == "", "a sea route by gozzo between them is allowed, beach to beach")
	Haul.cfg["cliff_grade"] = 0.0
	var loose := Haul.land_effort(a, b, hf)
	Haul.cfg["cliff_grade"] = 1.2
	ok(not is_inf(loose), "without the cliff rule the search would have found a way over the top (effort %.0f)" % loose)
	var near := Haul.land_effort(a, a + Vector2(-25, 15), hf)
	ok(not is_inf(near) and near < 200.0, "on a plain, ways by land work as ever (25 m across the south-east plain: effort %.0f)" % near)
	var csp: Array = I.springs(0)
	if csp.size() >= 2:
		Haul.cfg["cliff_grade"] = 0.0
		var c0 := Haul.land_effort(csp[0], csp[1], hf)
		Haul.cfg["cliff_grade"] = 1.2
		var c1 := Haul.land_effort(csp[0], csp[1], hf)
		ok(not is_inf(c1) and absf(c1 - c0) < 0.5, "Capraia's two springs are joined by land exactly as before the cliff rule (effort %.0f, was %.0f)" % [c1, c0])
	_mountains(gi, sp[1], sp[0])
	print("Gorgona tests: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)


## Y10 (26 Dec 2026): the mountains are half as high as they were, and still nobody gets over them anywhere. The whole island is looked at, half a metre at a time
## and with slanting steps, in the ground as the game itself reads it. a = the north-west spring, b = the south-east one (metres of the world).
func _mountains(gi: int, a: Vector2, b: Vector2) -> void:
	var g: Dictionary = I.isles[gi]
	var half: float = g.half
	var n := int(half * 4.0) + 1
	var corner: Vector2 = (g.at as Vector2) - Vector2.ONE * half
	var h := PackedFloat32Array()
	h.resize(n * n)
	var top := 0.0
	for r in n:
		for c in n:
			h[r * n + c] = I.parts(corner.x + c * 0.5, corner.y + r * 0.5).x
			top = maxf(top, h[r * n + c])
	ok(top > 44.0 and top < 52.0, "the highest top is about half of what it was (93 m): %.1f m" % top)
	var home := 0.0
	var hh: float = I.isles[0].half
	for z in range(-int(hh), int(hh), 2):
		for x in range(-int(hh), int(hh), 2):
			home = maxf(home, I.parts(I.isles[0].at.x + x, I.isles[0].at.y + z).x)
	ok(top < home, "lower than Capraia's highest (%.0f m)" % home)
	var tops := [Vector2(-21, -8), Vector2(-45, 20), Vector2(45, -20), Vector2(92, -46)].map(func(t: Vector2) -> float:
		var most := 0.0
		for z in range(-9, 10):
			for x in range(-9, 10):
				most = maxf(most, I.parts(g.at.x + t.x + x, g.at.y + t.y + z).x)
		return most)
	tops.sort()
	ok(tops[0] > 25.0 and tops[3] - tops[0] > 8.0, "it has several tops of different heights (%s)" % str(tops.map(func(v): return roundi(v))))
	# how steep the ground is, as plot_field.gd is_cliff() measures it (over 2 m, both ways)
	var steep := PackedFloat32Array()
	steep.resize(n * n)
	for r in range(2, n - 2):
		for c in range(2, n - 2):
			var i := r * n + c
			steep[i] = Vector2(h[i + 2] - h[i - 2], h[i + 2 * n] - h[i - 2 * n]).length() * 0.5
	var L: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/plots.json")).lane
	var most: float = L.round.max_grade
	var least: float = L.cliff.least
	ok(is_equal_approx(most, 1.2) and is_equal_approx(least, 4.0) and is_equal_approx(float(Haul.cfg.cliff_grade), 1.2), "the rules themselves are as before: 1.2 m up per metre, for 4 m")
	var from := _spot(a, corner, n)
	var to := _spot(b, corner, n)
	ok(not _over(h, steep, n, from, to, most, least), "no lane over the mountains anywhere: every way has %.0f m or more of cliff on end" % least)
	ok(not _over(h, steep, n, from, to, most, least + 1.5), "nor if a lane could take 5.5 m of cliff on end")
	ok(_over(h, steep, n, from, to, most, 40.0), "(the same search does find a way when cliffs may be 40 m long)")
	ok(not _over(h, steep, n, from, to, most * 1.4, 0.0), "no walker, carrier or cart: not even if they managed ground two fifths steeper than they do")
	# on foot over open ground (foot_ways.gd over_ground): straight across, slantwise and in zigzags, from nine spots beside each other
	FootWays.ready()
	PlotField.hill = true
	PlotField.land = "island"
	var f := PlotField.new()
	var ft := f.feet()
	var got := 0
	for dz in 3:
		for dx in 3:
			var p := a + Vector2(dx, dz) * 0.5
			got += 0 if ft.over_ground(p, [[b, PlotField.height(b.x, b.y), 0.0]], 900.0, Callable(), 400000).is_empty() else 1
	ok(got == 0, "nobody on foot finds a way over open ground from one spring to the other (%d of 9 did)" % got)
	ok(not ft.over_ground(b, [[b + Vector2(-25, 15), PlotField.height(b.x - 25, b.y + 15), 0.0]], 200.0, Callable(), 40000).is_empty(), "on the plain itself people walk over open ground as ever")
	f.free()


func _spot(p: Vector2, corner: Vector2, n: int) -> int:
	return roundi((p.y - corner.y) * 2.0) * n + roundi((p.x - corner.x) * 2.0)


## Is there a way over dry ground from one spot to the other with no stretch of ground steeper than `most` that is `least` metres long or more?
func _over(h: PackedFloat32Array, steep: PackedFloat32Array, n: int, from: int, to: int, most: float, least: float) -> bool:
	var run := PackedFloat32Array()                              # the metres of cliff just before each spot, the fewest found
	run.resize(n * n)
	run.fill(1e9)
	run[from] = 0.0
	var next := PackedInt32Array([from])
	var k := 0
	while k < next.size():
		var i := next[k]
		k += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var j := i + d.y * n + d.x
			if j < 0 or j >= n * n or h[j] <= 0.0:
				continue
			var v := 0.0
			if steep[j] > most:
				if least <= 0.0:
					continue
				v = 0.0 if steep[i] <= most else run[i] + 0.5 * Vector2(d).length()
				if v >= least:
					continue
			if v < run[j] - 0.001:
				run[j] = v
				next.append(j)
	return run[to] < 1e8
