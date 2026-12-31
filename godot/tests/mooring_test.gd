extends SceneTree
## M1 (stone and quay run): the harbour master. A made-up straight shore with two piers and a town of 25 boats and more.
##   godot --headless --path . -s tests/mooring_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func boat(key: String, kind: String, ln: float, bm: float, need: float, ramp := false) -> Dictionary:
	return {"key": key, "kind": kind, "ln": ln, "bm": bm, "need": need, "town": 0, "from": Vector2(0, -20), "drop": Vector2(0, -10), "reach": INF, "ramp": ramp}


func pier(id: String, x: float, walk: float) -> Dictionary:
	return {"id": id, "town": 0, "line": {"at": Vector2(x, 0), "dir": Vector2(0, 1), "walk": walk, "len": walk + Piers.head()}, "sides": [1.0, -1.0]}


func how(spots: Dictionary) -> Dictionary:
	var n := {}
	for k in spots:
		n[spots[k].how] = int(n.get(spots[k].how, 0)) + 1
	return n


## BUOY1: boats in rows at the buoys, off a straight shore (land at y < 0, 1 m deeper every 8 m).
func in_rows() -> void:
	var W := {"hosts": [], "ramps": [], "solids": [], "depth": func(p: Vector2) -> float: return p.y / 8.0, "beach": func(_t): return []}
	var o := Vector2(5, 30)
	var off := HarbourMaster.off_shore(o, W)
	ok(off.dot(Vector2(0, 1)) > 0.999, "away from the shore is straight out: " + str(off))
	var clear := func(_p, _q): return true
	var seats := HarbourMaster.rows(o, off, off, 7.1, 2.2, 0.95, false, W, clear)
	var lone := [{"at": Vector2(200, 60)}, {"at": Vector2(212, 60)}, {"at": Vector2(224, 60)}]
	W["buoys"] = func(_t, _b): return seats + lone
	var fleet := []
	for i in 20:
		fleet.append(boat("g%d" % i, "gozzo", 7.1, 2.2, 0.35))
	var one := HarbourMaster.allot(fleet.slice(0, 1), W)
	ok(one.g0.how == "buoy" and one.g0.at == o, "one boat lies at the first place")
	var kept := {"g0": one.g0.id}
	var five := HarbourMaster.allot(fleet.slice(0, 5), W, kept)
	ok(five.g0.at == one.g0.at and five.g0.yaw == one.g0.yaw, "it does not move when four more come")
	var xs := []
	var turned := {}
	for k in five:
		ok(absf(five[k].at.y - o.y) < 0.1, "%s lies in the first row" % k)
		ok(absf(angle_difference(five[k].yaw, atan2(off.x, off.y))) <= deg_to_rad(3.01), "%s points nearly as the others" % k)
		turned[snappedf(five[k].yaw, 0.0001)] = true
		xs.append(five[k].at.x)
	xs.sort()
	for i in 4:
		ok(absf(xs[i + 1] - xs[i] - 6.0) < 0.01, "side by side, the same distance apart")
	ok(turned.size() > 1, "but not all exactly the same way")
	var many := HarbourMaster.allot(fleet, W)
	var deep := {}
	for k in many:
		deep[roundi((many[k].at.y - o.y) / 12.5)] = int(deep.get(roundi((many[k].at.y - o.y) / 12.5), 0)) + 1
	ok(deep == {0: 8, 1: 8, 2: 4}, "twenty lie in three rows, each full before the next: " + str(deep))
	for a in [-15.0, 15.0]:                                    # they swing, each its own way
		var swung := {}
		for k in many:
			swung[k] = (many[k] as Dictionary).duplicate()
			var turn: float = many[k].yaw + deg_to_rad(a * (1.0 if roundi(many[k].at.x / 6.0) % 2 == 0 else -1.0))
			swung[k]["poly"] = HarbourMaster.hull(many[k].at, Vector2(sin(turn), cos(turn)), 7.1, 2.2)
		ok(HarbourMaster.clashes(swung).is_empty(), "no two touch when they swing")
	# saved and loaded, and a save of before the rows
	var ids := {}
	var before := {}
	for k in many:
		ids[k] = str_to_var(var_to_str(many[k].id))
		before[k] = {"how": "buoy", "at": lone[0].at}
	var loaded := HarbourMaster.allot(fleet, W, ids)
	ok(fleet.all(func(b): return loaded[b.key].at == many[b.key].at and loaded[b.key].yaw == many[b.key].yaw), "after a load each lies where it lay")
	var old := HarbourMaster.allot(fleet, W, before)
	ok(old.size() == 20 and fleet.all(func(b): return old[b.key].at.x < 100.0), "from an old save they find their places in the rows")
	# no room: a rock where the row would begin, then one beside it
	W["solids"] = [HarbourMaster.solid(HarbourMaster.hull(o, off, 3.0, 3.0))]
	ok(HarbourMaster.rows(o, off, off, 7.1, 2.2, 0.95, false, W, clear).is_empty(), "no row on a rock")
	W["solids"] = [HarbourMaster.solid(HarbourMaster.hull(o + Vector2(12, 0), off, 3.0, 3.0))]
	var short := HarbourMaster.rows(o, off, off, 7.1, 2.2, 0.95, false, W, clear)
	ok(short.all(func(x): return x.at.y > o.y + 5.0 or (x.at.x - o.x) * signf(12.0) < 7.0), "a row ends before a rock")
	W["solids"] = []
	W["buoys"] = func(_t, _b): return lone
	var few := HarbourMaster.allot(fleet.slice(0, 3), W)
	ok(few.size() == 3 and few.values().all(func(x): return absf(angle_difference(x.yaw, atan2(HarbourMaster.swing().x, HarbourMaster.swing().y))) < 0.001), "without room for a row they lie one by one, as before")


func _init() -> void:
	HarbourMaster.ready()
	Piers.ready()
	in_rows()
	# land at y < 0; the sea bed falls 1 m in 8, so 3.5 m of water lies 28 m out
	var hosts := [pier("near", 0.0, 12.0), pier("far", 60.0, 45.6)]
	var solids := []
	for h in hosts:
		for q in Piers.shapes(h.line, 0.05):
			solids.append(HarbourMaster.solid(q))
	var beach := []
	for i in 6:
		beach.append({"at": Vector2(-60 + i * 3.4, -6), "dir": Vector2(0, 1), "y": 0.95, "launch": 9.0, "slope": 0.15})
	var W := {"hosts": hosts, "ramps": [{"id": "r", "town": 0, "at": Vector2(-20, 0)}], "solids": solids, "depth": func(p: Vector2) -> float: return p.y / 8.0,
		"beach": func(_t: int) -> Array: return beach, "buoys": func(_t: int, big: bool) -> Array:
			var out := []
			var h := HarbourMaster.swing()
			var s := Vector2(-h.y, h.x)
			for j in 9:
				for i in range(-6, 7):
					out.append({"at": Vector2(20, 75) + s * i * (10.0 if big else 6.0) + h * j * (25.0 if big else 12.5)})
			return out}
	var fleet := [boat("leudo", "leudo", 19.2, 5.4, 3.5), boat("t1", "tartana", 13.1, 3.2, 1.44), boat("t2", "tartana", 13.1, 3.2, 1.44)]
	for i in 42:
		fleet.append(boat("g%d" % i, "gozzo", 7.1, 2.2, 0.35, i == 0))
	var spots := HarbourMaster.allot(fleet, W)
	var n := how(spots)
	print("places: ", n)
	ok(spots.size() == 45, "all 45 boats have a place (%d)" % spots.size())
	ok(HarbourMaster.clashes(spots).is_empty(), "no two overlap: " + str(HarbourMaster.clashes(spots)))
	ok(int(n.get("ramp", 0)) == 1 and spots.g0.how == "ramp", "the ramp holds one boat, the first that may live on it")
	ok(spots.leudo.how == "deck" and str(spots.leudo.id.host) == "far", "the leudo lies at the pier that reaches deep water")
	ok(float(W.depth.call(spots.leudo.at)) >= 3.5, "with the water it needs")
	ok(str(spots.g1.id.host) == "near", "gozzi take the pier nearest the drop-off first")
	var used := {}
	for k in spots:
		if spots[k].how == "deck":
			used[spots[k].id.host] = int(used.get(spots[k].id.host, 0)) + 1
	ok(int(used.get("far", 0)) > 3, "and the second pier once the first is full: " + str(used))
	ok(int(n.get("beach", 0)) > 0 and int(n.get("buoy", 0)) > 0, "then the beach, then buoys")
	var last_deck := 0
	var first_beach := 99
	for i in range(1, 42):
		if spots["g%d" % i].how == "deck":
			last_deck = i
		elif spots["g%d" % i].how == "beach":
			first_beach = mini(first_beach, i)
	ok(last_deck < first_beach, "in that order (last at a deck g%d, first on the beach g%d)" % [last_deck, first_beach])
	for k in spots:
		if spots[k].how == "deck" and spots[k].kind == "gozzo":
			var h := Vector2(sin(spots[k].yaw), cos(spots[k].yaw))
			ok(absf(h.dot(Vector2(0, 1))) < 0.09, "%s lies nose in to the deck" % k)
		if spots[k].how == "deck":
			for h2 in hosts:
				for q in Piers.shapes(h2.line):
					ok(not Plots._overlap(spots[k].poly, q), "%s is not under a deck" % k)
			for i in (spots[k].way as Array).size():
				var a: Vector2 = spots[k].at if i == 0 else spots[k].way[i - 1]
				for h2 in hosts:
					for q in Piers.shapes(h2.line):
						ok(not Plots._overlap(HarbourMaster.strip(a, spots[k].way[i], 1.0, 0.0), q), "%s does not leave through a deck" % k)
	for k in spots:
		if spots[k].how == "buoy":
			ok(absf(angle_difference(float(spots[k].yaw), atan2(HarbourMaster.swing().x, HarbourMaster.swing().y))) < 0.001, "all on buoys swing the same way")
	# they keep their places when one boat goes and another comes
	var kept := {}
	for k in spots:
		kept[k] = spots[k].id
	var less := fleet.filter(func(b): return b.key != "g3")
	less.append(boat("new", "gozzo", 7.1, 2.2, 0.35))
	var again := HarbourMaster.allot(less, W, kept)
	var moved := 0
	for k in again:
		if spots.has(k) and (spots[k].at as Vector2).distance_to(again[k].at) > 0.01:
			moved += 1
	ok(moved == 0, "nobody shuffles when a boat goes (%d moved)" % moved)
	ok(HarbourMaster.clashes(again).is_empty() and again.size() == 45, "and the new boat finds room")
	# the beach is built over: those gozzi move on
	W["beach"] = func(_t: int) -> Array: return []
	var gone := HarbourMaster.allot(fleet, W, kept)
	ok(not how(gone).has("beach") and gone.size() == 45 and HarbourMaster.clashes(gone).is_empty(), "with the beach built over its boats lie on buoys: " + str(how(gone)))
	# two piers too close for a boat to back out between them
	var tight := [pier("a", 0.0, 24.0), pier("b", 14.0, 24.0)]
	W["hosts"] = tight
	W["solids"] = []
	for h in tight:
		for q in Piers.shapes(h.line, 0.05):
			W.solids.append(HarbourMaster.solid(q))
	var sp2 := HarbourMaster.allot(fleet.slice(1), W)
	ok(HarbourMaster.clashes(sp2).is_empty(), "close piers: no two overlap")
	for k in sp2:
		if sp2[k].how == "deck" and sp2[k].kind == "gozzo":
			var x: float = sp2[k].at.x
			ok(x < 0.0 or x > 14.0, "%s is not shut in between close piers" % k)
	var room := HarbourMaster.room(hosts[1], {"solids": solids, "depth": W.depth}, fleet[5], fleet[1])
	ok(int(room[0]) >= 16 and int(room[1]) >= 3, "the long pier has room for %s gozzi or tartane" % str(room))
	print("Mooring tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
