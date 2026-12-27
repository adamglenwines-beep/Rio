extends RefCounted
## N11 (28 Dec 2026): a boat ramp going up stone by stone, in the late save.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/ramp_works.gd --check      the rules ("Ramp works: ..." lines, FAULT if one is broken)
##   ... (PC renderer) --qa=res://tests/qa/ramp_works.gd --out=DIR [--at=0.1,0.3] [--place=lane] [--views=sea,side,land] [--hour=11]      pictures at so much of the work; 1 = finished
##   ... --time: how long making it takes, and what a picture's look at it costs.
const QA := preload("res://tests/qa/qa.gd")
const PLACES := {"house": Vector2(101.666, -59.973), "piazza": Vector2(67.668, -82.188), "lane": Vector2(96.681, 31.836)}
const VIEWS := {"sea": [-38.0, 34.0, 15.0, 1.6, 0.4], "side": [-80.0, 16.0, 12.0, 2.0, 0.6], "land": [150.0, 34.0, 13.0, 0.5, 0.6], "far": [-30.0, 40.0, 45.0, 0.0, 1.0]}      # yaw (0 = from the sea), pitch, distance, so far down the ramp, so high
var m
var f: PlotField
var faults := 0
static var loading := {}                                       # what the first half of the check saw, before it saves and loads (the game then starts this script anew)


func run(m_) -> void:
	m = m_
	f = m.field
	for i in 10:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = true
	Growth.speed = "slow"
	for tid in Towns.ids():
		Towns.book(tid).purse = 99999
	if QA.has("check"):
		await _check()
	elif QA.has("time"):
		await _time()
	else:
		await _pictures()
	m.get_tree().quit(1 if faults > 0 else 0)


func _place(k: String) -> Dictionary:
	var why := {}
	for far: float in [0.5, 2.0]:                              # (near the spot, else somewhat further along the shore)
		for i in 60:
			var sp = f.shore_point(PLACES[k] + Vector2.from_angle(i * 2.4) * sqrt(i) * far)
			var no: String = f.place_service("slipway", sp, true) if sp != null else "no shore"
			if no == "":
				print("Ramp works: a ramp at ", k, ": ", f.services[-1].at)
				return f.services[-1]
			why[no] = int(why.get(no, 0)) + 1
	print("Ramp works: FAULT: no room for a ramp at ", k, ": ", why)
	faults += 1
	return {}


## So much of the work is done now.
func _share(s: Dictionary, x: float) -> void:
	if s.has("site"):
		var long := float(s.site.secs)
		var a := HarbourSite.now()
		for i in 2000:                                          # (the masons rest at night: go back until it is as much as asked for)
			s.site["t0"] = a - long * i / 2000.0
			if float(HarbourSite.laid(s)[0]) >= x:
				break


func _root(s: Dictionary) -> Node3D:
	for q: Node in f.services_node.get_children():
		if q.get_meta("svc_at", Vector2.INF) == s.at and not q.is_queued_for_deletion():
			return q
	return null


func _pictures() -> void:
	Coin.clock = float(Coin.cfg.rent.every_seconds) * 0.4
	var s := _place(QA.arg("place", "lane"))
	if s.is_empty():
		return
	QA.prep(m, float(QA.arg("hour", "11")))
	f.boats_node.visible = false
	for x in QA.arg("at", "0.04,0.2,0.34,0.5,0.66,0.76,0.86,1").split(","):
		_share(s, float(x))
		if float(x) >= 1.0 and s.has("site"):
			s.site.t0 = HarbourSite.now() - float(s.site.secs) * 2.0
		f.boats_node.visible = float(x) >= 1.0
		for i in 40:
			await m.get_tree().process_frame
		var d := (s.dir as Vector2).normalized()
		for v in QA.arg("views", "sea,side,land").split(","):
			var V: Array = VIEWS[v]
			var p: Vector2 = (s.at as Vector2) + d * float(V[3])
			QA.look(m, Vector3(p.x, float(V[4]), p.y), rad_to_deg(atan2(d.x, d.y)) + float(V[0]), -float(V[1]), float(V[2]))
			m.get_viewport().disable_3d = false
			await QA.snap(m, "%s/%s-%s-%03d.jpg" % [QA.arg("out", "/tmp"), QA.arg("place", "lane"), v, roundi(float(x) * 100.0)], 5)
			m.get_viewport().disable_3d = true
		print("Ramp works: pictures at ", x)


func _ok(good: bool, what: String) -> void:
	print("Ramp works: %s: %s" % ["well" if good else "FAULT", what])
	faults += 0 if good else 1


func _uses(s: Dictionary) -> int:                             # boats that live on it
	return f.boats_node.get_children().filter(func(b): return not b.is_queued_for_deletion() and b.has_meta("ramp") and ((b.get_meta("ramp") as Dictionary).at as Vector2).distance_to(s.at) < 4.0).size()


func _check() -> void:
	var day := float(Coin.cfg.rent.every_seconds)
	if not loading.is_empty():
		await _check_after(day)
		return
	Coin.clock = day * 0.3
	var purse: int = 0
	for tid in Towns.ids():
		purse += int(Towns.book(tid).purse)
	var s := _place("house")
	if s.is_empty():
		return
	var left := 0
	for tid in Towns.ids():
		left += int(Towns.book(tid).purse)
	_ok(purse - left == Coin.cost("slipway"), "it costs what it did: %d coin" % (purse - left))
	_ok(HarbourSite.timed(s) and not HarbourSite.waits(s) and f.site_list().filter(func(o): return o == s).is_empty(), "it is being built, and wants nothing carried to it")
	for i in 20:
		await m.get_tree().process_frame
	_ok(_uses(s) == 0, "no boat lives on it yet")
	_ok(_root(s) != null and _root(s).find_child("Winch", true, false) != null and not (_root(s).find_child("Winch", true, false) as Node3D).visible, "its winch is not there yet")
	_ok(f.site_busy(s.at) != "" and f.site_under("dock", s.at, s.dir, []) != "", "nothing can be built over it: " + f.site_busy(s.at))
	var was := 0.0
	var even := true
	var t0 := float(s.site.t0)
	for i in 101:                                             # a day of it, by the clock alone
		var x := (HarbourSite.light(t0 + day * i / 100.0) - HarbourSite.light(t0)) / (HarbourSite.light(t0 + day) - HarbourSite.light(t0))
		even = even and x >= was - 0.0001 and x <= 1.0001
		was = x
	_ok(even and absf(was - 1.0) < 0.001, "from the first to the last moment of a day it goes from nothing to all, never back")
	_ok(is_equal_approx(HarbourSite.light(day * 5.9), HarbourSite.light(day * 5.99)), "at night the masons rest")
	Coin.clock = day * 0.7
	for i in 5:
		await m.get_tree().process_frame
	var L := HarbourSite.laid(s)
	var want := (HarbourSite.now() - t0) / day / float(Coin.cfg.day.night_from)
	_ok(absf(float(L[0]) - want) < 0.01 and want > 0.4, "0.4 of a day later %.2f of it is laid (%.2f of the daylight is over)" % [float(L[0]), want])
	var mark := _root(s).get_node_or_null("Mark") as Label3D
	_ok(mark != null and mark.text.contains(str(floori(float(L[0]) * 100.0))), "over it stands how far it is: " + (mark.text if mark else "nothing"))
	print("Ramp works: its card: ", HarbourSite.card(s.site, "slipway", "Town").replace("\n", " / "))
	_ok(_turned_well(s), "every stone has its turn between 0 and 1")
	loading = {"n": f.services.size(), "at": s.at, "laid": L[0], "t0": s.site.t0, "faults": faults}
	f.save_game("ramp-works")
	f.load_game("ramp-works")
	await m.get_tree().create_timer(100.0).timeout               # (this scene goes)


## The turns of all stones drawn: is each from 0 to 1, and is something laid in each twentieth of the work?
func _turned_well(s: Dictionary) -> bool:
	var got := PackedFloat32Array()
	for q: Node in _root(s).find_children("*", "", true, false):
		if q is MultiMeshInstance3D and str(q.name).begins_with("Stones") and DisplayServer.get_name() != "headless":
			for i in (q as MultiMeshInstance3D).multimesh.instance_count:
				got.append((q as MultiMeshInstance3D).multimesh.get_instance_custom_data(i).a)
		elif q is MeshInstance3D and str(q.name) in ["BoatRamp", "Paving", "StoneBed"]:
			for k in (q as MeshInstance3D).mesh.get_surface_count():
				for u: Vector2 in (q as MeshInstance3D).mesh.surface_get_arrays(k)[Mesh.ARRAY_TEX_UV2]:
					got.append(u.x)
		elif q is Node3D and q.has_meta("turn"):
			got.append(float(q.get_meta("turn")))
	got.sort()
	var parts := []
	for k in 20:
		parts.append(got.bsearch((k + 1) * 0.05) - got.bsearch(k * 0.05))
	print("Ramp works: corners laid in each twentieth of the work: ", parts)
	return got.size() > 1000 and got[0] > 0.0 and got[-1] < 0.985 and parts.slice(0, 19).min() > 0      # (without a window the stones of the walls cannot be read back: --check with one for those)


func _check_after(day: float) -> void:
	var was := loading
	loading = {}
	faults = int(was.faults)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path("ramp-works")))
	for i in 40:
		await m.get_tree().process_frame
	var again: Array = f.services.filter(func(o): return str(o.kind) == "slipway" and (o.at as Vector2).distance_to(was.at) < 0.01)
	var on := float(HarbourSite.laid(again[0])[0]) if again.size() == 1 else -1.0
	_ok(f.services.size() == int(was.n) and again.size() == 1 and HarbourSite.timed(again[0]) and on >= float(was.laid) - 0.001 and on < float(was.laid) + 0.1, "after a save and a load it goes on from where it was (%.2f, then %.2f)" % [was.laid, on])
	var s: Dictionary = again[0]
	var purse := 0
	Records.today += 1
	Coin.clock = fposmod(float(was.t0), day) - day * 0.05
	for i in 3:
		await m.get_tree().process_frame
	_ok(s.has("site") and _uses(s) == 0, "a moment before the day is over still no boat")
	Coin.clock = fposmod(float(was.t0), day) + 1.0
	for i in 200:
		await m.get_tree().process_frame
	_ok(not s.has("site"), "a day after it was begun it is finished: " + str(f.note))
	_ok(_uses(s) == 1, "and a fishing boat lives on it (%d)" % _uses(s))
	_ok(_root(s).find_child("Mark", true, false) == null and (_root(s).find_child("Winch", true, false) as Node3D).visible, "its winch stands there, the stakes and the mark are gone")
	var q := _place("lane")
	purse = int(Towns.book(int(q.town)).purse)
	_ok(f.remove_service(q.at, q) and int(Towns.book(int(q.town)).purse) - purse == floori(Coin.cost("slipway") * float(Coin.cfg.refund_share)), "given up half way: %s" % f.note)
	for i in 10:
		await m.get_tree().process_frame
	_ok(f.harbour_sites()._work.is_empty(), "nothing of it is left")


func _time() -> void:
	for on in [0.0, 1.0]:
		BoatRamp.ready()
		BoatRamp.cfg.build.days = on
		var ms := []
		for k in 5:
			var t := Time.get_ticks_usec()
			var s := _place("lane")
			f.finish_steps()
			ms.append((Time.get_ticks_usec() - t) / 1000.0)
			if on > 0.0 and k == 4:
				var w: Array = f.harbour_sites()._work[-1]
				t = Time.get_ticks_usec()
				for i in 1000:
					s.site.t0 = float(s.site.t0) - 0.3
					f.harbour_sites()._show(w)
				print("Ramp time: a picture's look at one: %.3f ms" % ((Time.get_ticks_usec() - t) / 1000000.0))
			f.remove_service(s.at, s)
			BoatRamp._laid.clear()
			await m.get_tree().process_frame
		ms.sort()
		print("Ramp time: placed, %s: %.1f ms" % ["stone by stone" if on > 0.0 else "at once", ms[2]])
