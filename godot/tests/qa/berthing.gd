extends RefCounted
## Y2 (26 Dec 2026): how long each fishing boat takes to berth in a saved town, and that no fish comes ashore before. Read from what is really there, frame by frame:
##   godot --headless --fixed-fps 20 --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/berthing.gd [--lay=quay|ramp|quay_here] [--qaspeed=slow|fast|fastest] [--notoss] [--nohaul]
##     For each boat: its kind of place, the second it arrives by the rules, the second it lies still, the second its fish is ashore, the second its crew leaves it. Faults: fish ashore at another second
##     than the rule's (pier 0, quay 9.5, ramp 16, beach 20 after its arrival), before the boat lies at its place, or a load on its way before that; nobody aboard while the crew should tidy up.
##     --lay=quay: a quay is laid for the second town's gozzi; quay_here: the first town's boats at buoys count as lying at a quay (a tartana among them), where they lie; ramp: a boat ramp.
##     Last line: what became of the day's fish: the same at every speed.
##   ... --place=beach|ramp|quay|pier --at=-1,9,19.5 --view=62,-14,11 --out=DIR [--boat=key]   (in a window) pictures, so many seconds after that boat arrives
const QA := preload("res://tests/qa/qa.gd")
var m
var f: PlotField
var n := 0
var lines := []


func run(m_) -> void:
	m = m_
	f = m.field
	for i in 10:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = true
	SailingBoat.all = true
	Growth.speed = "slow"
	var lay := QA.arg("lay")
	if lay == "quay" or lay == "ramp":
		var D = load("res://tests/qa/%s.gd" % ("toss_day" if lay == "quay" else "haul_day")).new()
		D.m = m
		D.f = f
		await D.call("_lay" if lay == "quay" else "_ramp")
	elif lay == "quay_here":
		for k: String in f.moorings().spots:
			var sp: Dictionary = f.moorings().spots[k]
			if k.begins_with("fish:") and sp.how == "buoy":
				sp["how"] = "deck"
				sp["id"] = {"how": "deck", "host": "quay:test"}
				sp["tie"] = []
		f.moorings().version += 1
		LiveFish.towns.clear()
		f._live_sig = ""
		for i in 20:
			await m.get_tree().process_frame
	if QA.arg("place") != "":
		await _pictures()
	else:
		await _day()
	m.get_tree().quit()


func _kind(b: Node3D) -> String:
	var sp: Dictionary = f.moorings().spot(BoatWays.key_of(b))
	return "ramp" if sp.is_empty() and b.has_meta("ramp") else Berthing.kind(sp)


func _boats() -> Array:
	return f.boats_node.get_children().filter(func(b): return not b.is_queued_for_deletion() and b.has_meta("home") and bool(b.get_meta("sails", false)))


func _landing(hid: String) -> Dictionary:
	for tid in LiveFish.towns:
		for L in (LiveFish.towns[tid] as Dictionary).get("plan", {}).get("landings", []):
			if str(L.house) == hid:
				return L
	return {}


func _bad(what: String) -> void:
	n += 1
	if lines.size() < 40:
		lines.append(what)


func _day() -> void:
	var day := FishingDay.day_s()
	if not QA.has("rest"):                                     # (--rest: go on from where the save is, as after a load in the middle of a berthing)
		Coin.clock = day * 0.97
	Growth.speed = QA.arg("qaspeed", "slow")
	var start := Records.today - (1 if QA.has("rest") else 0)
	var by := {}
	var last := Coin.clock
	while Records.today <= start or Records.today == start + 1 and Coin.clock < day * 0.86:
		await m.get_tree().process_frame
		var now := Coin.clock
		var dt := now - last
		last = now
		if Records.today <= start:
			continue
		for b: Node3D in _boats():
			var k := BoatWays.key_of(b)
			var hid := str(b.get_meta("house", "")).get_slice("#", 0)
			var L := _landing(hid)
			if L.is_empty():
				continue
			var kind := _kind(b)
			var nth := FishingDay._nth(b)
			var e: Dictionary = by.get_or_add(k, {"kind": kind, "boat": str(b.get_meta("big_boat", "gozzo")), "arrives": NewTime.real_at(float(L.hour) + float(L.row)) - 9.0 * nth, "lies": -1.0, "ashore": -1.0 if not bool(L.get("landed", false)) or not by.is_empty() and not QA.has("rest") else 0.0, "crew off": -1.0, "alone": 0.0})
			var at := Vector2(b.position.x, b.position.z)
			var D: Dictionary = b.get_meta("trip", {})
			if D.is_empty():
				continue
			var H: BeachHaulShow = b.get_meta("haul") if b.has_meta("haul") else null
			var home: bool = absf(H._d) < 0.01 if H != null else (float(b.get_meta("ramp_u", 0.0)) <= 0.0 if b.has_meta("ramp") else at.distance_to(b.get_meta("home")) < 0.02)
			if now > float(D.there) and home and float(e.lies) < 0.0:
				e.lies = now
			if not home and now > float(D.there):
				e.lies = -1.0
			var crew: GozzoNew = b.get_meta("crew") if b.has_meta("crew") else null
			var aboard: bool = crew != null and (crew.manned() or crew.rowing.aboard) or b.has_meta("sailing") and (b.get_meta("sailing") as SailingBoat).rule.aboard
			var there: bool = aboard or H != null and H._who.has("man") and (H._who.man as Node3D).visible
			if now > float(D.there) and float(e["crew off"]) < 0.0 and not there and home:
				e["crew off"] = now
			var S := f.boat_hours(b, f.fish_hours())                 # (a second boat may be home sooner, out of another's way)
			if home and not there and now > float(D.there) and now < (float(S.back_to) + float(S.rests)) * day - dt - 0.05:
				e.alone += dt
			if nth == 0 and bool(L.get("landed", false)) and float(e.ashore) < 0.0:
				e.ashore = now
				if not home:
					_bad("%s (%s): its fish is ashore at %.1f and the boat is not at its place" % [k, kind, now])
			if absf(NewTime.real_at(LiveFish.lands(L)) - float(D.home)) > 0.05 and nth == 0 and not b.has_meta("night"):
				_bad("%s (%s): home at %.2f, its fish ashore at %.2f" % [k, kind, D.home, NewTime.real_at(LiveFish.lands(L))])
		if n > 400:
			break
	var slack := 2.0 * day / 720.0 * maxf(0.12, 0.05 * {"slow": 1.0, "fast": 5.0, "fastest": 10.0}.get(Growth.speed, 1.0) * 4.0)
	var keys := by.keys()
	keys.sort()
	for k in keys:
		var e: Dictionary = by[k]
		var want := Berthing.seconds(e.kind)
		print("Berthing: %s %s at a %s: arrives %.1f, lies still %+.1f, fish ashore %+.1f, crew off the boat %+.1f, nobody there for %.1f s" % [k, e.boat, e.kind, e.arrives, float(e.lies) - float(e.arrives), float(e.ashore) - float(e.arrives) if e.ashore > 0.0 else NAN, float(e["crew off"]) - float(e.arrives), e.alone])
		if float(e.ashore) > 0.0 and (float(e.ashore) - float(e.arrives) < want - 0.05 or float(e.ashore) - float(e.arrives) > want + 10.0):
			_bad("%s (%s): its fish is ashore %.2f s after it arrives, not %.1f" % [k, e.kind, float(e.ashore) - float(e.arrives), want])
		if float(e.lies) - float(e.arrives) > want + slack and want > 0.0:
			_bad("%s (%s): it lies still only %.2f s after it arrives" % [k, e.kind, float(e.lies) - float(e.arrives)])
		if float(e.alone) > 0.3 + slack and str(e.kind) in ["quay", "ramp", "beach"]:
			_bad("%s (%s): nobody at the boat for %.1f s before the fish is ashore" % [k, e.kind, e.alone])
	for l in lines:
		print("Berthing FAULT: ", l)
	var sum := []
	for tid in LiveFish.towns:
		var T: Dictionary = LiveFish.towns[tid]
		sum.append([tid, T.count, T.places.values().map(func(q): return LiveFish._sum(q)), LiveFish.balance(T).ok])
	print("Berthing: the day's fish: ", sum)
	print("Berthing: %d faults at %s speed" % [n, QA.arg("qaspeed", "slow")])


func _pictures() -> void:
	QA.prep(m, float(QA.arg("hour", "11")))
	m.get_viewport().disable_3d = true
	var place := QA.arg("place")
	var b: Node3D = null
	for c: Node3D in _boats():
		if _kind(c) == place and FishingDay._nth(c) == 0 and (QA.arg("boat") == "" or BoatWays.key_of(c) == QA.arg("boat")) and (b == null or place != "quay" or c.has_meta("toss") and not b.has_meta("toss")):
			b = c
	if b == null:
		print("Berthing: no boat at a ", place)
		return
	var key := BoatWays.key_of(b)
	var D: Dictionary = b.get_meta("trip")
	var arrives := float(D.home) - Berthing.seconds(place)
	print("Berthing: pictures of %s at a %s, arrives %.1f, home %.1f, toss %s" % [key, place, arrives, D.home, b.has_meta("toss")])
	var V := QA.arg("view", "62,-14,11").split(",")
	var i := 0
	for s in QA.arg("at", "-1,8,19").split(","):
		var c := arrives + float(s)
		Growth.speed = "slow"
		if i == 0 or Coin.clock > c - 0.05 or Coin.clock < c - 14.0:
			Coin.clock = c - 12.0
		while Coin.clock < c:
			await m.get_tree().process_frame
		Growth.speed = "paused"
		b = _boats().filter(func(q): return BoatWays.key_of(q) == key)[0]
		var home := Vector2(b.position.x, b.position.z)
		var out := float((b.get_meta("t0") as Transform3D).basis.get_euler().y)
		if b.has_meta("haul"):
			var H: BeachHaulShow = b.get_meta("haul")
			home = H.at + H.dir * float(QA.arg("ahead", "2"))
			out = atan2(H.dir.x, H.dir.y)
		QA.look(m, Vector3(home.x, 1.0, home.y), rad_to_deg(out) + float(V[0]), float(V[1]), float(V[2]))
		await m.get_tree().process_frame
		m.get_viewport().disable_3d = false
		DirAccess.make_dir_recursive_absolute(QA.arg("out", "/tmp"))
		await QA.snap(m, "%s/%s_%d_%s.png" % [QA.arg("out", "/tmp"), place, i, s], 3)
		m.get_viewport().disable_3d = true
		print("Berthing: picture %s %s" % [place, s])
		i += 1
