extends RefCounted
## LH1 (30 Dec 2026): boats that wait for daylight, in the running late town, with real frames.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/light_house.gd
## (nothing more)   three nights without a lighthouse, one of them saved and loaded in the middle, and one with one: nobody comes in after dark, everybody is home in the morning, nobody lies in anybody's way.
## --count=<days>   the same days counted only: what every route brought and when, and how the towns stand. Works in a version from before LH1 too (give the script's whole path), so old and new can be laid side by side.
## --light          (with --count) with a lighthouse from the first day on.
## --routes=<json>  other routes: [[from, to, boat, good], ..]; without it every town sends a boat to its farthest neighbour by sea.
const QA := preload("res://tests/qa/qa.gd")
var m
var f: PlotField
var bad := 0
var good := 0
var off                                 # lie_off.gd, or null
var _was := {}
static var kept := {}                   # over a load


func run(m_) -> void:
	m = m_
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	off = load("res://scripts/lie_off.gd") if ResourceLoader.exists("res://scripts/lie_off.gd") else null
	m.get_viewport().disable_3d = true
	for i in 6:
		await m.get_tree().process_frame
	if kept.is_empty():
		_routes()
	if QA.arg("count") != "":
		await _count(int(QA.arg("count")))
	elif QA.arg("touches") != "":
		await _touches(int(QA.arg("touches")))
	else:
		await _nights()
	if not kept.has("loading"):
		print("QA light_house: %d right, %d WRONG" % [good, bad])
		m.get_tree().quit(1 if bad else 0)


func ok(yes: bool, what: String) -> void:
	good += 1 if yes else 0
	bad += 0 if yes else 1
	print("QA light_house: %s %s" % ["ok   " if yes else "WRONG", what])


## Long ways by sea, so that some are home late. (The save's own routes stay.)
func _routes() -> void:
	Routes.ready()
	var want: Array = JSON.parse_string(QA.arg("routes")) if QA.arg("routes") != "" else []
	var ids := Towns.ids()
	if want.is_empty():
		for tid in ids:
			var far := -1
			var fd := 0.0
			for o in ids:
				var a = f._dock_of(tid)
				var b = f._dock_of(o)
				if o != tid and a != null and b != null:
					var d := SeaLanes.length(f.sea_path(f.sea_end_of(a, 6.0), f.sea_end_of(b, 6.0)))
					if d > fd:
						fd = d
						far = o
			if far >= 0:
				for boat in ["gozzo", "tartana", "leudo"]:
					want.append([tid, far, boat, "stone"])
	var id := 900
	for w in want:
		id += 1
		Routes.list.append({"id": id, "from": int(w[0]), "to": int(w[1]), "good": str(w[3]), "boat": str(w[2]), "days": 0, "waiting": 0, "last": 0, "sails": true, "every": int(Routes.cfg.boats[str(w[2])].days)})
		if not Towns.book(int(w[0])).stock.has(str(w[3])):
			Towns.book(int(w[0])).stock[str(w[3])] = 0
		Towns.book(int(w[0])).stock[str(w[3])] += 400
	f.moorings().refresh()
	f.plan_routes()
	for r in Routes.list:
		if not Routes.is_land(r):
			print("QA light_house: route %d %s, %d m: %s" % [r.id, r.boat, SeaLanes.length(f._route_course(r)), _day_of(r)])


func _day_of(r: Dictionary) -> String:
	var g: Dictionary = r.get("go", {})
	return "" if g.is_empty() else "out %.3f-%.3f back %.3f-%.3f every %d%s%s%s" % [g.out_from, g.out_to, g.back_from, g.back_to, int(g.get("every", 1)), " LIES " + str((g.lies.at as Vector2).round()) if g.has("lies") else "",
		" IN %.3f-%.3f" % [g["in"]["in"][0], g["in"]["in"][1]] if g.has("in") else "", "" if bool(r.get("sails", true)) else " (stays)"]


func _light(tid := 0) -> bool:
	var c: Vector2 = Towns.book(tid).at
	for r in range(30, 200, 8):
		for k in 24:
			var q := c + Vector2.from_angle(TAU * k / 24.0) * float(r)
			if PlotField.height(q.x, q.y) > 3.0 and f.place_service("lighthouse", q, false, true) == "":
				Coin.purse = maxi(Coin.purse, 200)
				Towns.book(tid).stock["stone"] = maxi(20, int(Towns.book(tid).stock.get("stone", 0)))
				var why: String = f.place_service("lighthouse", q)
				print("QA light_house: a lighthouse for town %d: %s" % [tid, "placed" if why == "" else why])
				for s in f.services:
					if str(s.kind) == "lighthouse":
						s.erase("site")
				return why == ""
	return false


## ---- old against new, in numbers

## --touches=<days>: how often two hulls touch in whole days with these routes (fishing boats and boats at rest left out).
func _touches(days: int) -> void:
	if QA.has("light"):
		for tid in Towns.ids():
			_light(tid)
	var hulls = load("res://tests/qa/meetings.gd").new()
	hulls.m = m
	hulls.f = f
	Growth.speed = "fastest"
	while f.day_phase() > 0.02:                                 # (from a dawn on)
		await m.get_tree().process_frame
	Growth.speed = "slow"
	Engine.time_scale = 3.0
	var last := {}
	var from := Records.today
	var told := 0
	var n := 0
	while Records.today < from + days:
		await m.get_tree().process_frame
		var now := float(Records.today - from) + f.day_phase()
		if int(now * 10.0) != told:
			told = int(now * 10.0)
			print("  day %.1f" % now)
		var hs: Array = hulls.boats().filter(func(h): return not h.what in ["fishing boat", "boat at rest"])
		for i in hs.size():
			for j in range(i + 1, hs.size()):
				if (hs[i].at as Vector2).distance_to(hs[j].at) > (hs[i].ln + hs[j].ln) * 0.5:
					continue
				var deep: float = hulls.depth(hs[i].poly, hs[j].poly)
				if deep > 0.05:
					var who := "%s and %s" % [hs[i].key, hs[j].key]
					if not last.has(who) or now - last[who].to > 0.0008:
						if last.has(who):
							_touch(who, last[who])
						n += 1
						last[who] = {"from": now, "deep": 0.0, "at": hs[i].at.round()}
					last[who].to = now
					last[who].deep = maxf(last[who].deep, deep)
	for who in last:
		_touch(who, last[who])
	print("TOUCHES %d in %d days" % [n, days])


func _touch(who: String, t: Dictionary) -> void:
	print("TOUCH %s: %.2f m for %.1f s from %.3f, at %s" % [who, t.deep, (t.to - t.from) * 720.0, t.from, t.at])


func _count(days: int) -> void:
	if QA.has("light"):
		for tid in Towns.ids():
			_light(tid)
	Growth.speed = "fastest"
	var day := Records.today
	var from := day
	var home := {}
	var had := {}
	while Records.today < from + days:
		await m.get_tree().process_frame
		for r in Routes.list:
			if Routes.is_land(r):
				continue
			var n = f._route_boats.get(int(r.id))
			var st := ""
			if n != null and is_instance_valid(n):
				var sp: Dictionary = f.moorings().spot("route:%d" % int(r.id))
				st = "home" if not sp.is_empty() and Vector2(n.position.x, n.position.z).distance_to(sp.at) < 2.5 else "away"
			if had.get(r.id, "home") == "away" and st == "home":
				home.get_or_add(r.id, []).append("%.2f" % f.day_phase())
			if st != "":
				had[r.id] = st
		if Records.today != day:
			day = Records.today
			var lines := []
			for tid in Towns.ids():
				var b := Towns.book(tid)
				var st: Dictionary = {}
				for g in b.stock:
					if int(b.stock[g]) != 0:
						st[g] = int(b.stock[g])
				lines.append("%d: purse %d stock %s" % [tid, int(b.purse), str(st)])
			print("COUNT day %d | %s" % [day - from, " | ".join(lines)])
			print("COUNT day %d families %d levels %s" % [day - from, f.households.levels.size(), _levels()])
	for r in Routes.list:
		if not Routes.is_land(r):
			print("COUNT route %d %s %s: %s ; tied up at %s ; %s" % [r.id, r.boat, r.good, str(r.get("sum", r.get("total", ""))), " ".join(home.get(r.id, [])), str(r.keys()) if r == Routes.list[0] else ""])
	for tid in Towns.ids():
		var sums := {}
		for e in Records.days.get(tid, []):
			if int(e.get("day", 0)) > from:
				for g in e.get("goods", {}):
					for side in ["made", "used", "in", "out"]:
						if e.goods[g] is Dictionary and int(e.goods[g].get(side, 0)) != 0:
							sums["%s %s" % [g, side]] = int(sums.get("%s %s" % [g, side], 0)) + int(e.goods[g][side])
		print("COUNT town %d moved %s" % [tid, str(sums)])


func _levels() -> String:
	var n := {}
	for k in f.households.levels:
		var l = f.households.levels[k]
		n[str(l)] = int(n.get(str(l), 0)) + 1
	var ks := n.keys()
	ks.sort()
	return str(ks.map(func(k): return "%s x%d" % [k, n[k]]))


## ---- the nights themselves

func _nights() -> void:
	if kept.is_empty():
		print("QA light_house: night 1, no lighthouse")
		await _to(0.9)
		var due := _due()
		ok(due.size() > 0, "%d boats are home after dark: %s" % [due.size(), str(due)])
		await _watch(1.0, true)
		await _watch(0.3, false)
		ok(_late_ones().is_empty(), "by the middle of the morning nobody lies outside any more %s" % str(_late_ones()))
		print("QA light_house: night 2: saved and loaded while they lie there")
		for i in ["gorgona", "giannutri"]:
			if not Chart.seen.has(i):
				Chart.see(i)
		await _to(0.985)
		var at := _where()
		kept = {"loading": true, "at": at, "good": good, "bad": bad}
		f.save_game("qa_light")
		f.load_game("qa_light")
		return
	good = int(kept.good)
	bad = int(kept.bad)
	kept.erase("loading")
	for i in 10:
		await m.get_tree().process_frame
	var now := _where()
	ok(now.size() == (kept.at as Dictionary).size() and not now.is_empty(), "after loading as many lie there as before (%d, %d)" % [now.size(), (kept.at as Dictionary).size()])
	for k in now:
		ok(kept.at.has(k) and (kept.at[k] as Vector2).distance_to(now[k]) < 1.0, "%s lies where it lay" % k)
	await _watch(1.0, true)
	await _watch(0.3, false)
	ok(_late_ones().is_empty(), "and all are in by the middle of the morning %s" % str(_late_ones()))
	print("QA light_house: night 3: a lighthouse is built while they lie there")
	await _to(0.96)
	var lay := _where()
	for tid in Towns.ids():
		_light(tid)
	for s in f.services:
		if str(s.kind) == "lighthouse":
			print("QA light_house: town %d: kept by %s" % [int(s.get("town", 0)), str(s.get("keeper", "nobody"))])
	for i in 6:
		await m.get_tree().process_frame
	await _to(0.97)
	for s in f.services:
		if str(s.kind) == "lighthouse":
			ok(Lighthouse.burns(s) == (Lighthouse.free_homes(f, int(s.get("town", 0))).n > 0) , "town %d: lit: %s, kept by %s, free %d" % [int(s.get("town", 0)), Lighthouse.lit(int(s.get("town", 0))), str(s.get("keeper", "nobody")).left(12), Lighthouse.free_homes(f, int(s.get("town", 0))).n])
	await _to(0.999)
	print("QA light_house: lay outside %d, now %d" % [lay.size(), _where().size()])
	await _watch(0.3, false)
	await _to(0.9)
	print("QA light_house: night 4, with the light")
	await _watch(1.0, false)
	ok(_where().size() == 0 or Towns.ids().any(func(t): return not Lighthouse.lit(t)), "with the light nobody waits (%d)" % _where().size())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://saves/qa_light.save"))


## The boats that would tie up after dusk today.
func _due() -> Array:
	var out := []
	for r in Routes.list:
		if r.has("go") and r.go.has("lies"):
			out.append("%d %s %s" % [r.id, r.boat, _day_of(r)])
	return out


func _late_ones() -> Array:
	return Routes.list.filter(func(r): return r.has("go") and LieOff.lies(r.go, f.day_phase())).map(func(r): return "%d %s" % [r.id, _day_of(r)])


## Which boats lie off a harbour now, and where they are drawn.
func _where() -> Dictionary:
	var out := {}
	for k in f._route_boats:
		var n: Node3D = f._route_boats[k]
		if is_instance_valid(n) and str(n.get_meta(&"lies_off", "")) == "off":
			for r in Routes.list:
				if int(r.id) == int(k) and LieOff.lies(r.go, f.day_phase()):
					out["route %d" % int(k)] = Vector2(n.position.x, n.position.z)
	return out


func _to(phase: float) -> void:
	Growth.speed = "fastest"
	var said := Time.get_ticks_msec()
	while f.day_phase() > phase:
		await m.get_tree().process_frame
		if Time.get_ticks_msec() - said > 60000:
			said = Time.get_ticks_msec()
			print("  %.2f of the day" % f.day_phase())
	var told := Time.get_ticks_msec()
	while f.day_phase() < phase:
		var was := f.day_phase()
		await m.get_tree().process_frame
		if Time.get_ticks_msec() - told > 60000:               # (a run that says nothing for long is taken for a stuck one)
			told = Time.get_ticks_msec()
			print("  %.2f of the day" % f.day_phase())
		if f.day_phase() < was:
			break
	Growth.speed = "paused"
	for i in 3:
		await m.get_tree().process_frame


## Until that part of the day (1 = dawn), frame by frame: no two boats within each other, no jump, and (dark) nobody ties up.
func _watch(until: float, dark_: bool) -> void:
	Growth.speed = "slow"
	var told := Time.get_ticks_msec()
	var worst := 0.0
	var hits := {}
	var hulls = load("res://tests/qa/meetings.gd").new()
	hulls.m = m
	hulls.f = f
	var ties := []
	var state := {}
	var was_p := f.day_phase()
	if was_p > until:
		was_p = -1.0
	_was = {}
	while true:
		await m.get_tree().process_frame
		if Time.get_ticks_msec() - told > 60000:
			told = Time.get_ticks_msec()
			print("  %.2f of the day" % f.day_phase())
		var p := f.day_phase()
		if p < was_p and was_p > 0.0 or p >= until:
			break
		was_p = p
		var bs := []
		for d: Dictionary in [f._route_boats, f._voyage_boats, f._trade_ships]:
			for k in d:
				var n: Node3D = d[k]
				if is_instance_valid(n) and n.visible:
					bs.append(["%s%s" % ["r" if is_same(d, f._route_boats) else "v" if is_same(d, f._voyage_boats) else "s", str(k)], Vector2(n.position.x, n.position.z), n, str(n.get_meta(&"lies_off", ""))])
		for b in bs:
			if _was.has(b[0]):
				var step: float = (_was[b[0]] as Vector2).distance_to(b[1])
				if step > worst:
					worst = step
			_was[b[0]] = b[1]
			if dark_ and state.get(b[0], "") == "off" and b[3] == "in":
				ties.append(b[0])
			state[b[0]] = b[3]
		var hs: Array = hulls.boats().filter(func(h): return not h.what in ["fishing boat", "boat at rest"])
		for i in hs.size():                                    # (hull against hull, as meetings.gd measures it)
			for j in range(i + 1, hs.size()):
				if (hs[i].at as Vector2).distance_to(hs[j].at) > (hs[i].ln + hs[j].ln) * 0.5:
					continue
				var deep: float = hulls.depth(hs[i].poly, hs[j].poly)
				if deep > 0.05:
					var who := "%s and %s" % [hs[i].key, hs[j].key]
					if not hits.has(who):
						hits[who] = []
					if hits[who].is_empty() or p - float(hits[who][-1].to) > 0.0005:      # (a new moment)
						hits[who].append({"deep": 0.0, "from": p, "at": hs[i].at.round(), "and": hs[j].at.round()})
					var h: Dictionary = hits[who][-1]
					h.deep = snappedf(maxf(h.deep, deep), 0.01)
					h.to = p
	Growth.speed = "paused"
	ok(worst < 6.0, "no boat jumps (%.2f m at most from frame to frame)" % worst)
	for who in hits:
		for h in hits[who]:
			print("  %s: %.2f m into each other for %.1f s from %.4f of the day, at %s and %s" % [who, h.deep, (h.to - h.from) * 720.0, h.from, h.at, h.and])
	for r in Routes.list:
		if not hits.is_empty() and r.has("go"):
			print("    route %d: %s" % [r.id, _day_of(r)])
	ok(hits.is_empty(), "nobody is run into %s" % str(hits))
	if dark_:
		ok(ties.is_empty(), "nobody comes in before first light %s" % str(ties))
