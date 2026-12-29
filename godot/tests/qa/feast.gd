extends RefCounted
## FEAST1: the evening of lights on the water in a real town, in real frames, from the saved game on: who stands where, what is drawn, a load and a new game in the middle of it, and the morning after.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/feast.gd
## (Save `late` stands at dawn of such a day; with another save every evening is made one.)
##   --way=rules: only plays the day and night at a fixed picture time and prints what the game's rules made of it, one word a part: run it once like this and once with --nofeast, both with
##                 --fixed-fps 10 before the "--": the words have to be the same.
##   --way=close --at=537.2: closed by the window's cross at that second of the day (then the ways are being worked out; 606 = the lights are on the water). It says when it closes and when it is gone.
const QA := preload("res://tests/qa/qa.gd")
const SLOT := "feasttest"
static var stage := 0
static var was := {}
static var fails := 0
static var checks := 0
var m
var f


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("Feast: FAIL: ", what)


func _frames(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame


func _until(clock: float) -> void:
	Growth.speed = "fastest"
	while Coin.clock < clock:
		await _frames(1)


func run(main) -> void:
	m = main
	f = m.field
	m.get_viewport().disable_3d = true
	Play.cfg["autosave"] = false
	if QA.arg("way") == "rules":
		await _rules()
		return
	Feast.ready()
	if QA.arg("way") == "close":
		await _until(float(QA.arg("at", "606")))
		print("Feast: closing at %.1f, %d jobs left, %d people out" % [Coin.clock, f.feast.jobs.size(), f.feast._folk.filter(func(e): return e[4]).size()])
		(Engine.get_main_loop() as SceneTree).root.close_requested.emit()
		return
	if stage == 0:
		await _evening()
	elif stage == 1:
		await _loaded()
	else:
		await _new_game()


## How a plan reads, to hold two of them against each other.
func _words() -> Dictionary:
	var out := {}
	for tid in Feast.plans:
		var P: Dictionary = Feast.plans[tid]
		out[tid] = [P.groups.map(func(G): return [G.hid, G.fam, snappedf(G.t0, 0.01), snappedf(G.t1, 0.01), G.folk.map(func(F): return (F.at as Vector2).snappedf(0.01))]),
			P.lights.map(func(q): return [snappedf(q.t, 0.01), (q.from as Vector2).snappedf(0.01), snappedf(q.far, 0.01)]), P.lines.map(func(q): return (q.at as Vector3).snappedf(0.01))]
	return out


func _evening() -> void:
	await _frames(5)
	if not Feast.is_day(Records.today):
		Feast.cfg.every_evening = true
		f.feast._seen = -1
	await _until(200.0)
	var lines := 0
	for tid in Feast.plans:
		lines += (Feast.plans[tid].lines as Array).size()
	ok(lines > 0, "by noon the lanterns hang")
	ok(f.feast._folk.is_empty() and f.feast._halo != null and f.feast._halo.multimesh.visible_instance_count == 0, "nobody is down there and none is lit")
	await _until(Feast.bell() + 60.0)
	Growth.speed = "paused"
	await _frames(40)
	ok(f.feast.jobs.is_empty(), "all is worked out")
	var folk := 0
	var here := 0
	for tid in Feast.plans:
		folk += _look_at(tid, Feast.plans[tid])
	ok(folk >= 10, "people come: %d" % folk)
	for e in f.feast._folk:
		here += int(e[4])
	ok(here >= folk * 0.8, "and a minute after the bell most are on their way or there: %d of %d" % [here, folk])
	_drawn()
	was = {"words": _words(), "clock": Coin.clock}
	SaveGame.save(f, SLOT)
	stage = 1
	f.load_game(SLOT)


func _look_at(tid: int, P: Dictionary) -> int:
	var at := []
	var n := 0
	var things := Feast._things(f, P.front.mid, 60.0) if P.front.mid != Vector2.INF else []
	var boats := Feast._boats(f, P.front.mid, 60.0) if P.front.mid != Vector2.INF else []
	for G in P.groups:
		ok(Play.homes.has(G.hid) and int(G.fam) < int(Play.homes[G.hid]), "a family that lives here")
		for F in G.folk:
			n += 1
			var p: Vector2 = F.at
			ok(at.all(func(q): return (q as Vector2).distance_to(p) > 0.5), "nobody stands in anybody: %s" % p)
			at.append(p)
			ok(not Feast._in_a_boat(p, boats), "nobody stands in a boat: %s" % p)
			ok(not FootWays._in_walls(p, things, 0.2), "nobody stands in a wall: %s" % p)
			ok(not f.quays().at(p, 0.0).is_empty() if F.quay else f.height(p.x, p.y) > 0.05, "nobody stands in the water: %s %.2f" % [p, f.height(p.x, p.y)])
			OnQuay.ready()
			var q: Dictionary = f.quays().at(p, 0.0)
			if not q.is_empty():
				ok(not (OnQuay.keeps(f, q).blocks as Array).any(func(B): return str(B[3]) != "water" and Geometry2D.is_point_in_polygon(p, B[0])), "nor on what a quay keeps free: %s" % p)
	for q in P.lights:
		for t: float in [0.0, 5.0, 20.0, 60.0, 100.0]:
			var p: Vector2 = Feast.light_at(q, float(q.t) + t)[0]
			ok(f.height(p.x, p.y) < -0.1 and f.feet().deck_at(p) < -100.0, "a light is on the water: %s %.2f" % [p, f.height(p.x, p.y)])
	if Feast.pieces(f, tid).any(func(s): return str(s.kind) == "quay"):
		ok(P.front.spots.any(func(s): return s.quay), "there is room to stand on the quay")
	ok(P.front.mid == Vector2.INF or P.lines.any(func(q): return q.low) or Feast.pieces(f, tid).is_empty(), "lanterns along the quay, the dock or the pier")
	ok(P.lines.all(func(q): return q.has("up") and q.has("t")), "every lantern knows when it is hung up and when it is lit")
	if n > 0:
		ok(not P.lights.is_empty(), "somebody sets a light on the water")
		ok(Feast.bell_hour(tid) > 19.0, "and the bell rings once more")
	print("Feast: town %d: %d people of %d families, %d lights on the water, %d lanterns" % [tid, n, P.groups.size(), P.lights.size(), P.lines.size()])
	return n


## What it costs in things to draw: one of each kind for all towns, one rope mesh a town, at most three real lights, no shadow from any.
func _drawn() -> void:
	var lamps: Array = f.feast.find_children("*", "OmniLight3D", true, false)
	var many: Array = f.feast.find_children("*", "MultiMeshInstance3D", true, false)
	var ropes: Array = f.feast.find_children("*", "MeshInstance3D", true, false)
	ok(many.size() == 3 and ropes.size() <= Feast.plans.size(), "three kinds of picture and the ropes: %d, %d" % [many.size(), ropes.size()])
	ok(lamps.size() <= 3 and not lamps.any(func(l): return l.shadow_enabled), "at most three real lights, without shadow: %d" % lamps.size())
	ok((many + ropes).all(func(g): return g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF), "nothing of it throws a shadow")


func _loaded() -> void:
	if QA.arg("set") != "" or not Feast.is_week(Records.today):
		Feast.cfg.every_evening = true
	f.feast._seen = -1
	Growth.speed = "slow"
	var t0 := Time.get_ticks_msec()
	while (Feast.plans.is_empty() or not f.feast.jobs.is_empty()) and Time.get_ticks_msec() - t0 < 60000:
		await _frames(1)
	print("Feast: after a load it stands again %.1f s of the game later" % (Coin.clock - float(was.clock)))
	var now := _words()
	ok(not now.is_empty(), "loaded in the middle of it: it goes on")
	for tid in now:
		for i in 3:
			ok(str(now[tid][i]) == str(was.words[tid][i]), "after a load everybody and every light is where they were: town %d %s: %s and before %s" % [tid, ["people", "lights", "lanterns"][i], str(now[tid][i]).left(300), str(was.words[tid][i]).left(300)])
	if stage == 1:
		stage = 2
		await _until(Feast.bell() + 90.0)
		var day := Records.today
		Growth.speed = "fastest"
		while Records.today == day:
			await _frames(1)
			if Coin.clock > 716.0 and f.feast._folk.any(func(e): return e[4]):
				ok(false, "at dawn somebody is still out")
				break
		await _frames(5)
		Feast.cfg.every_evening = false
		f.feast._seen = -1
		await _frames(30)
		ok(f.feast.get_child_count() == 0 and not f.movers.more.is_valid() and Feast.plans.is_empty() and f.feast.jobs.is_empty(), "the next day nothing of it is left")
		if Feast.is_week(day):
			var said := []
			for tid in TownBook.books:
				said.append_array(TownBook.entries(tid).filter(func(e): return str(e.kind) == "feast"))
			ok(said.size() == 1, "the town's book has its line: %s" % [said])
		f.load_game(SLOT)


func _new_game() -> void:
	if not Feast.is_week(Records.today):
		Feast.cfg.every_evening = true
	f.feast._seen = -1
	Growth.speed = "slow"
	var t0 := Time.get_ticks_msec()
	while (Feast.plans.is_empty() or not f.feast.jobs.is_empty()) and Time.get_ticks_msec() - t0 < 60000:
		await _frames(1)
	await _frames(10)
	ok(not f.feast._folk.is_empty(), "it is on again")
	f.new_game()
	await _frames(20)
	ok(f.feast.get_child_count() == 0 and f.feast._folk.is_empty() and Feast.plans.is_empty(), "a new game in the middle of it: nothing of it stays")
	_drop_save()
	print("Feast: %d checks, %d failed: %s" % [checks, fails, "PASS" if fails == 0 else "FAIL"])
	m.get_tree().quit(1 if fails > 0 else 0)


func _drop_save() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(SLOT)))


func _rules() -> void:
	await _frames(5)
	var day := Records.today
	Growth.speed = "fast"
	while Records.today == day or Coin.clock < 60.0:
		await _frames(1)
	Growth.speed = "paused"
	var D := SaveGame.collect(f, true)
	for k in D:
		if not str(k) in ["when", "camera", "book", "town_book"]:
			print("Rules: %s %s" % [k, str(D[k]).md5_text().left(10)])
	for k in D.get("ways", {}):
		print("Rules: ways/%s %s" % [k, str(D.ways[k]).md5_text().left(10)])
	for k in D.get("ways", {}).get("land", {}):               # (the kept ways: in the order in which they were asked for, and that is another one in every run; so once more, sorted)
		var V = D.ways.land[k]
		if V is Dictionary:
			var L := (V as Dictionary).keys().map(func(q): return "%s = %s" % [q, V[q]])
			L.sort()
			print("Rules: sorted ways/land/%s: %d %s" % [k, L.size(), str(L).md5_text().left(10)])
	print("Rules: played from week %d to %d" % [day, Records.today])
	m.get_tree().quit()
