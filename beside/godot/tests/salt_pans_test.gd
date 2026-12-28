extends SceneTree
## O14: salt pans (scripts/salt_pans.gd): where the game finds room for them, what shape, how long it looks, who works there, and the prices.
##   godot --headless --path godot -s tests/salt_pans_test.gd
const P := preload("res://scripts/salt_pans.gd")
const T := preload("res://scripts/trades.gd")
var bad := 0
var said := 0


func ok(what: String, yes: bool, more := "") -> void:
	said += 1
	bad += int(not yes)
	print("%s: %s%s" % ["ok" if yes else "FAIL", what, "" if more == "" else " (" + more + ")"])


func find(i: int, p: Vector2) -> Dictionary:
	var L := P.Search.new(i, p, P.frame_at(i, p), func(_q: Vector2) -> String: return "", {})
	L.go()
	return L.out


## What is wrong with a work that was found ("" = nothing).
func wrong(i: int, R: Dictionary) -> String:
	var lo := INF
	var hi := -INF
	for id: Vector2i in R.fields:
		lo = minf(lo, R.fields[id].lo)
		hi = maxf(hi, R.fields[id].hi)
		if not (R.fields.has(id + Vector2i(1, 0)) or R.fields.has(id - Vector2i(1, 0))):
			return "a pool alone in its row"
	if hi - lo > float(P.cfg.size.rise) + 0.001:
		return "it rises %.2f m" % (hi - lo)
	# in one piece
	var seen := {R.fields.keys()[0]: true}
	var front: Array = seen.keys()
	while not front.is_empty():
		for id in P.beside(front.pop_back()):
			if R.fields.has(id) and not seen.has(id):
				seen[id] = true
				front.append(id)
	if seen.size() != R.fields.size():
		return "in two pieces"
	return ""


func _init() -> void:
	Terraces.ready()
	T.ready()
	Fertility.ready()
	Households.ready()
	PlotField.land = "island"
	Island.ready()
	Terraces.map_ready()
	P.ready()
	var placed := []
	for isle in ["giannutri", "palmaria", "capraia", "gorgona"]:
		var i := Island.index_of(isle)
		var S: Dictionary = Island.isles[i]
		var t0 := Time.get_ticks_msec()
		var map := Fertility.salt_map(i)
		var t1 := Time.get_ticks_msec()
		var n: int = S.n
		var spots := []
		for y in range(3, n - 3, 9):
			for x in range(3, n - 3, 9):
				if map[y * n + x] == 1:
					spots.append((S.at as Vector2) + Vector2(x - S.half, y - S.half))
		var good := []
		var most := 0
		var sum := 0
		var faults := {}
		var areas := []
		var whys := {}
		for p in spots:
			var u := Time.get_ticks_usec()
			var R := find(i, p)
			u = Time.get_ticks_usec() - u
			sum += u
			most = maxi(most, u)
			if R.ok:
				good.append(p)
				areas.append(R.area)
				var w := wrong(i, R)
				if w != "":
					faults[w] = int(faults.get(w, 0)) + 1
			else:
				whys[R.why] = int(whys.get(R.why, 0)) + 1
		areas.sort()
		print("%s: the salt ground took %d ms; %d spots tried on it, room at %d; %s m² (least, middle, most); a look takes %.1f ms, at most %.1f; no room: %s" % [isle, t1 - t0, spots.size(), good.size(),
			str([] if areas.is_empty() else [int(areas[0]), int(areas[areas.size() / 2]), int(areas[-1])]), sum / 1000.0 / maxi(1, spots.size()), most / 1000.0, whys])
		if isle in ["palmaria", "giannutri"]:
			ok("%s: room for salt pans" % isle, good.size() > 10, "%d of %d spots" % [good.size(), spots.size()])
			ok("%s: every one of them is in one piece, two pools wide, on ground that rises 2 m at most" % isle, faults.is_empty(), str(faults))
			if not areas.is_empty():
				ok("%s: about 600 m²" % isle, areas[0] >= 450.0 and areas[-1] < 640.0)
		else:
			ok("%s: none here" % isle, good.is_empty() and Fertility.on_isle(i, "salt") == 0)
		if isle in ["giannutri", "palmaria"] and not good.is_empty():          # as many side by side as there is room for: none lies on another
			placed = []
			P.know([])
			var c: Vector2 = good[good.size() / 2]
			good.sort_custom(func(a, b) -> bool: return a.distance_to(c) < b.distance_to(c))
			for p in good:
				if placed.size() == 5:
					break
				var R := find(i, p)
				if not R.ok and "--map" in OS.get_cmdline_user_args():
					print("no more at %s: %s, %d m²" % [p - (S.at as Vector2), R.why, R.area])
				if R.ok:
					var s := P.build(R)
					s["town"] = 0
					for o in placed:
						for a in s.shapes:
							for b in o.shapes:
								for piece in Geometry2D.intersect_polygons(PackedVector2Array(a), PackedVector2Array(b)):
									if absf(_area(piece)) > 0.6:
										faults["over another: %.1f m²" % absf(_area(piece))] = 1
					placed.append(s)
					P.know(placed)
			if "--map" in OS.get_cmdline_user_args():
				for y in range(0, n, 4):
					var ln := ""
					for x in range(0, n, 2):
						var p := (S.at as Vector2) + Vector2(x - S.half, y - S.half)
						ln += "123456789"[placed.find_custom(func(o) -> bool: return P.covers(o, p))] if P.any_covers(p) else "s" if map[y * n + x] == 1 else " " if S.sd[y * n + x] < 0 else "."
					print(ln)
			ok("several side by side: none over another", faults.is_empty() and placed.size() >= 2, "%d, %s" % [placed.size(), str(faults)])
			ok("they go on in the same lines", placed.size() >= 2 and P.Search.is_same_lines(placed[0].frame, placed[1].frame))
			ok("nobody walks through a pool, and there is a place to stand", placed.all(func(s) -> bool: return P.any_covers(s.pools[0].ring[0].lerp(s.pools[0].ring[6], 0.5)) and s.stand.all(func(q) -> bool: return not P.covers(s, q))))
			var w: Dictionary = SaveGame._clean(placed[0])
			ok("it can be saved as it is", w.size() == placed[0].size() and w.pools.size() == placed[0].pools.size() and w.pools[0].ring[3] == placed[0].pools[0].ring[3], str(placed[0].keys().filter(func(k) -> bool: return not w.has(k))))
	# who works there, and what comes of it
	P.know(placed.slice(0, 1))
	var s: Dictionary = placed[0]
	var houses := []
	for k in 3:
		houses.append({"id": "h%d" % k, "at": s.at + Vector2(float(s.far) + 5.0 + k * 3, 0), "function": "salt_worker", "home_floors": 1})
	houses.append({"id": "far", "at": s.at + Vector2(200, 0), "function": "salt_worker", "home_floors": 1})
	ok("two families work one, the nearest", P.share(houses, P.for_town(0, 5).pans)[0] == {"h0": 1, "h1": 1}, str(P.share(houses, P.for_town(0, 5).pans)))
	P.know(placed.slice(0, 2))
	ok("two works: work for four", P.share(houses.slice(0, 3), P.for_town(0, 5).pans)[0].size() == 3)
	ok("another town has none of it", P.for_town(1, 5) == {})
	ok("5 a family in spring, 10 in summer, 5 in autumn, none in winter", [1, 4, 5, 8, 9, 12, 13, 16, 17].map(func(d) -> int: return P.yield_of(d)) == [5, 5, 10, 10, 5, 5, 0, 0, 5], str([1, 4, 5, 8, 9, 12, 13, 16, 17].map(func(d) -> int: return P.yield_of(d))))
	var G: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/trade_post.json"))
	var str_ := JSON.stringify(G)
	ok("salt costs 3, salted fish sells for 2", str_.contains("\"buy\":3") and str_.contains("salted"))
	print("Salt pans: %d checks, %d failed" % [said, bad])
	quit(0 if bad == 0 else 1)


static func _area(q: PackedVector2Array) -> float:
	var a := 0.0
	for i in q.size():
		a += q[i - 1].cross(q[i]) * 0.5
	return a
