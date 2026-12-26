extends SceneTree
## K7: the player's terraces as they are drawn, on the real island: the tile's triangles, height() (where feet and wheels go) and DrawnGround (where plants
## stand) are the same ground; two tiles meet where a wall crosses from one to the other; nothing that stands changes when a wall is built or pulled down.
##   godot --headless --path godot -s tests/terrace_ground_test.gd
var fails := 0
var good := 0
var M: Node
var n := 0
var half := 0.0
var at := Vector2.ZERO
var hf := PackedFloat32Array()
var parts := PackedVector3Array()


func ok(what: String, yes: bool, more := "") -> void:
	if yes:
		good += 1
	else:
		fails += 1
		print("FAIL: %s %s" % [what, more])


func wall(near: Vector2, long: float, stop := Callable(), K := -1) -> Dictionary:
	var mid := Terraces.snap(near, K)
	if mid.is_empty():
		return {}
	var back := Terraces.run(mid, false, long * 0.5)
	var on := Terraces.run(mid, true, long * 0.5)
	var plan := Terraces.Draft.new(back[-1], stop, mid.K).to(on[-1])
	if not plan.ok and stop.is_valid():
		print("  no wall at %s: %s" % [near, Terraces.word(plan.why)])
	return Terraces.add(plan) if plan.ok else {}


## The triangles of the tile at this corner, by the square metre they touch.
func tile(tx: int, tz: int, size: int) -> Dictionary:
	var made: Array = M.island_tile_parts(hf, parts, n, half, at, tx, tz, mini(tx + size, n - 1), mini(tz + size, n - 1), 2.5, PackedByteArray(), {}, Terraces.of_isle(0))
	var by := {}
	if made.is_empty():
		return by
	var tris := []
	for i in range(0, made[4].size(), 3):
		tris.append([made[0][made[4][i]], made[0][made[4][i + 1]], made[0][made[4][i + 2]]])
	for sort in ["tv", "wv"]:
		var v: PackedVector3Array = made[5][sort]
		for i in range(0, v.size(), 3):
			tris.append([v[i], v[i + 1], v[i + 2]])
	for t in tris:
		var r := Rect2(t[0].x, t[0].z, 0, 0).expand(Vector2(t[1].x, t[1].z)).expand(Vector2(t[2].x, t[2].z)).grow(0.001)
		for z in range(floori(r.position.y), floori(r.end.y) + 1):
			for x in range(floori(r.position.x), floori(r.end.x) + 1):
				(by.get_or_add(Vector2i(x, z), []) as Array).append(t)
	return by


## All the heights the drawn triangles have at a spot (beside a wall's foot there can be two).
func drawn(by: Dictionary, p: Vector2) -> Array:
	var out := []
	for t in by.get(Vector2i(floori(p.x), floori(p.y)), []):
		var a := Vector2(t[0].x, t[0].z)
		var b := Vector2(t[1].x, t[1].z)
		var c := Vector2(t[2].x, t[2].z)
		var d := (b - a).cross(c - a)
		if absf(d) < 1e-9:
			continue
		var v := (p - a).cross(c - a) / d
		var w := (b - a).cross(p - a) / d
		if v >= -1e-4 and w >= -1e-4 and v + w <= 1.0001:
			out.append(t[0].y + v * (t[1].y - t[0].y) + w * (t[2].y - t[0].y))
	return out


func _init() -> void:
	PlotField.hill = true
	PlotField.land = "island"
	Island.ready()
	Terraces.ready()
	Terraces.reset()
	M = load("res://scripts/main.gd").new()
	n = Island.n
	half = Island.half
	var s: Dictionary = Island.isles[0]
	at = s.at
	parts = PackedVector3Array()
	hf = PackedFloat32Array()
	for iz in n:
		for ix in n:
			var p := PlotField.valley_parts(ix - half + at.x, iz - half + at.y)
			parts.append(p)
			hf.append(PlotField.bare_height(ix - half + at.x, iz - half + at.y))
	DrawnGround.know(0, hf.duplicate(), PackedByteArray())
	_same_ground()
	_tiles_meet()
	_no_cracks()
	_stands()
	print("Terrace ground tests: %d checks, %d failed" % [good + fails, fails])
	M.free()
	quit(1 if fails else 0)


func _same_ground() -> void:
	var a := wall(Vector2(84, 20), 40.0)
	var b := wall(Vector2(84, 20), 30.0, Callable(), int(a.get("K", 0)) + 1)
	ok("two walls stand", not a.is_empty() and not b.is_empty())
	if a.is_empty() or b.is_empty():
		return
	var size := int(Island.cfg.ground.tile)
	var tiles := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var box: Rect2i = (a.box as Rect2i).merge(b.box)
	var worst := [0.0, 0.0, 0.0]
	var where := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var asked := 0
	var on := 0
	while asked < 3000:
		var g := Vector2(rng.randf_range(box.position.x, box.end.x), rng.randf_range(box.position.y, box.end.y))
		var p := g - Vector2(half, half) + at
		var k := Vector2i(floori(g.x / size) * size, floori(g.y / size) * size)
		if not tiles.has(k):
			tiles[k] = tile(k.x, k.y, size)
		var ys := drawn(tiles[k], p)
		if ys.is_empty() or parts[int(g.y) * n + int(g.x)].y > 0.0:      # (one of the island's own old terraces)
			continue
		asked += 1
		on += int(Terraces.spot(p).x > 0.0)
		var y := PlotField.height(p.x, p.y)
		var mine := Terraces.of_isle(0).has(int(g.y) * n + int(g.x))        # (beside them height() is evener than the two triangles of a square, as ever)
		ys.sort_custom(func(u, v): return absf(u - y) < absf(v - y))
		var off := [absf(ys[0] - y) if mine else 0.0, absf(DrawnGround.at(p).x - ys[0]), absf(ys[0] - y)]
		for i in 3:
			if off[i] > worst[i]:
				worst[i] = off[i]
				where[i] = p
	print("3000 spots, %d of them on the two terraces: the drawn tile is at most %.4f m from height(), from the plants' ground %.4f m (on the bare hill round them %.4f m from height(), as ever)" % [on, worst[0], worst[1], worst[2]])
	ok("the drawn tile is the ground people walk on", worst[0] < 0.05, "%.3f m at %s" % [worst[0], where[0]])
	ok("plants stand on the drawn ground", worst[1] < 0.05, "%.3f m at %s" % [worst[1], where[1]])
	ok("enough of them were on the terraces", on > 500, str(on))
	Terraces.remove(a.id)
	Terraces.remove(b.id)


func _tiles_meet() -> void:
	var size := int(Island.cfg.ground.tile)
	var crossed := 0
	var worst := 0.0
	var bits := 0
	for near in [Vector2(84, 20), Vector2(93, 27), Vector2(75, 36), Vector2(75, -9), Vector2(66, 27), Vector2(66, 0), Vector2(84, 36), Vector2(66, 45), Vector2(75, 18), Vector2(57, 18)]:
		var w := wall(near, 60.0)
		if w.is_empty():
			continue
		var box: Rect2i = w.box
		for axis in 2:
			for e in range(ceili(float(box.position[axis]) / size) * size, box.end[axis], size):
				var o := 1 - axis
				var l0 := floori(float(box.position[o]) / size) * size
				for l in range(l0, box.end[o], size):
					var lo := Vector2i(e - size, l) if axis == 0 else Vector2i(l, e - size)
					var hi := Vector2i(e, l) if axis == 0 else Vector2i(l, e)
					var A := {}
					var B := {}
					for i in range(maxi(l, box.position[o]) * 4, mini(l + size, box.end[o]) * 4):
						var g := Vector2(e, i / 4.0 + 0.03) if axis == 0 else Vector2(i / 4.0 + 0.03, e)
						var p := g - Vector2(half, half) + at
						if Terraces.spot(p).x <= 0.0:
							continue
						if A.is_empty():
							A = tile(lo.x, lo.y, size)
							B = tile(hi.x, hi.y, size)
							crossed += 1
						var ya := drawn(A, p + (Vector2(-1e-5, 0) if axis == 0 else Vector2(0, -1e-5)))
						var yb := drawn(B, p + (Vector2(1e-5, 0) if axis == 0 else Vector2(0, 1e-5)))
						bits += 1
						if ya.is_empty() or yb.is_empty():
							worst = 99.0
							continue
						var d := 99.0
						for u in ya:
							for v in yb:
								d = minf(d, absf(u - v))
						worst = maxf(worst, d)
		Terraces.remove(w.id)
	print("Walls crossed from one tile to the next %d times: at %d spots along the seam the two are at most %.4f m apart" % [crossed, bits, worst])
	ok("walls were tried across the edge of a tile", crossed >= 2 and bits > 10, "%d, %d" % [crossed, bits])
	ok("no gap where two tiles meet on a terrace", worst < 0.02, "%.3f m" % worst)


## Round the squares a wall changes the ground goes on without a gap, also where one of the island's own old terraces begins beside it: at (-17, 101) a wall
## on line 16 opened a hole in the hill.
func _no_cracks() -> void:
	var size := int(Island.cfg.ground.tile)
	var worst := 0.0
	var where := Vector2.ZERO
	var bits := 0
	var walls := 0
	for near in [Vector2(-28.27, 96.19), Vector2(-27.1, 103.1), Vector2(84, 20), Vector2(40.3, -128.2), Vector2(29.6, -165.0)]:
		for long in [10.0, 40.0]:
			for side in 2:
				var c := Terraces.snap(near, 16 if near.x < 0.0 else -1)
				var plan: Dictionary = {} if c.is_empty() else Terraces.Draft.new(c.at, Callable(), c.K).along(side, long)
				if not plan.get("ok", false):
					continue
				var w := Terraces.add(plan)
				walls += 1
				var own := {}
				for k in w.squares:
					own[k] = true
				var tiles := {}
				for k in w.squares:
					for e in [[Vector2(0.5, 0), Vector2(0, -1), -n], [Vector2(0.5, 1), Vector2(0, 1), n], [Vector2(0, 0.5), Vector2(-1, 0), -1], [Vector2(1, 0.5), Vector2(1, 0), 1]]:
						if own.has(k + e[2]):
							continue
						for along in [-0.4, 0.0, 0.4]:
							var g: Vector2 = Vector2(k % n, k / n) + e[0] + (e[1] as Vector2).orthogonal() * along
							var ys := []
							for out in [-0.004, 0.004]:
								var o: Vector2 = g + e[1] * out
								var t := Vector2i(floori(o.x / size) * size, floori(o.y / size) * size)
								if not tiles.has(t):
									tiles[t] = tile(t.x, t.y, size)
								ys.append(drawn(tiles[t], o - Vector2(half, half) + at))
							bits += 1
							var d := 99.0
							for u in ys[0]:
								for v in ys[1]:
									d = minf(d, absf(u - v))
							if d > worst:
								worst = d
								where = g - Vector2(half, half) + at
				Terraces.remove(w.id)
	print("Round %d walls, at %d spots along the edge of the ground they change: at most %.3f m apart (%s)" % [walls, bits, worst, where])
	ok("walls were looked at", walls >= 8 and bits > 500, "%d, %d" % [walls, bits])
	ok("no hole beside a wall", worst < 0.06, "%.3f m at %s" % [worst, where])


func _stands() -> void:
	for c in [Households, Towns, Uses, Play, Routes, Boatyard, FootWays, HarbourMaster, Piers]:
		c.ready()
	var f := PlotField.new()
	f.plots.clear()
	var lane: PackedVector2Array = []
	for i in 9:
		lane.append(Vector2(70 + i * 4.0, 34.0 - i * 1.0))
	f.plots.add_path(lane, false)
	f.plots.generate()
	f.sync_pads()
	f._lane_heights()
	for h in f.plots.houses:                                  # (as if the player had approved them all: an empty plot he has not may be built over)
		h["pid"] = str(f.house_id(h))
	var stop := Terraces.town_stop(f, Vector2(84, 20), 80.0)
	var look := func() -> String:
		f._lane_ys_key = 0
		f._lane_heights()
		var out := [f.lane_ys, f.plots.lines.map(func(L): return L.pts)]
		for h in f.plots.houses:
			var y := []
			for c in (h.poly if h.has("poly") else [h.m]):
				y.append(PlotField.height(c.x, c.y))
			out.append([h.m, h.get("key", ""), h.get("floor_y", 0.0), y])
		return var_to_str(out)
	var was: String = look.call()
	var ids := []
	for near in [Vector2(84, 2), Vector2(75, -9), Vector2(75, 5), Vector2(66, 0), Vector2(66, 10), Vector2(80, 10), Vector2(88, 8), Vector2(93, 14), Vector2(60, 25), Vector2(100, 10)]:
		var w := wall(near, 24.0, stop)
		if not w.is_empty():
			ids.append(w.id)
	print("Beside a lane with %d plots: %d walls" % [f.plots.houses.size(), ids.size()])
	ok("there are plots, and walls beside them", f.plots.houses.size() > 3 and ids.size() > 1, "%d, %d" % [f.plots.houses.size(), ids.size()])
	ok("no lane, no house has another place or height beside new walls", look.call() == was)
	for id in ids:
		Terraces.remove(id)
	ok("nor when they are pulled down", look.call() == was)
	f.free()
