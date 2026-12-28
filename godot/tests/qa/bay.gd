extends RefCounted
## BW1 (28 Dec 2026): a curved breakwall in a saved town, with a pier from its harbour side, one from its sea side and one from its end. Can people and loads get to each of them along the wall, do the
## boats find their way round the wall to each of them, are boats tied up there and unloaded, does everything stand as it did after a save and a load, and what can be deleted when?
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/bay.gd
## Prints what failed, then "Bay: N checks, M failed". --out=<dir>: pictures of it too (needs a window). --onego: everything worked out in the click.
const QA := preload("res://tests/qa/qa.gd")
const SLOT := "drawn-bay"
static var loading := {}
var m
var f
var checks := 0
var bad := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		bad += 1
		print("Bay FAILED: %s (the game says: %s)" % [what, str(f.note).replace("\n", " / ").left(200)])


func quiet(most := 90.0) -> void:
	var n := 0
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < most * 1000.0:
		await m.get_tree().process_frame
		n = n + 1 if f._steps.is_empty() and not f.town_behind() and f._live_sig == f._live_key() and f._plans_left.is_empty() and f._day_parts.is_empty() else 0      # (who walks about is worked out later still: nothing here hangs on it)
		if n > 12:
			return
	print("Bay: NOT QUIET: steps %d, behind %s, plan %s, left %d, day %d" % [f._steps.size(), str(f.town_behind()), str(f._live_sig == f._live_key()), f._plans_left.size(), f._day_parts.size()])


static func cpu() -> float:
	var file := FileAccess.open("/proc/self/schedstat", FileAccess.READ)
	return float(file.get_line().get_slice(" ", 0)) / 1000000.0 if file != null else Time.get_ticks_usec() / 1000.0


func run(main) -> void:
	m = main
	f = m.field
	m.get_viewport().disable_3d = true
	PlotField.spread = not QA.has("onego")
	MoversView.on = true
	Play.ready()
	Play.cfg["autosave"] = false
	Engine.max_fps = 60
	Growth.speed = "slow"
	Breakwall.ready()
	Piers.ready()
	var was := loading
	loading = {}
	await quiet()
	if was.is_empty():
		for t in Towns.books:
			Towns.book(int(t)).purse = 50000
			for k in ["stone", "wood"]:
				Towns.book(int(t)).stock[k] = 900
		if not QA.has("nobuoys"):
			await _over_boats()
		if not await _build():
			print("Bay: NO PLACE FOUND")
			m.get_tree().quit(1)
			return
		if QA.has("unload"):                                     # only what a boat brings; --dock: with the town's own landings left as they are, to compare
			await _unload()
			print("Bay: %d checks, %d failed" % [checks, bad])
			m.get_tree().quit()
			return
		await _look_round("")
		if QA.has("once"):
			m.get_tree().quit()
			return
		if QA.arg("out") != "":
			await _pictures()
			return
		loading = {"checks": checks, "bad": bad, "stands": _stands(), "berths": _berths()}
		f.save_game(SLOT)
		f.load_game(SLOT)
		return
	checks = int(was.checks)
	bad = int(was.bad)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(SLOT)))
	check(_stands() == was.stands, "wall and piers are the same after a save and a load:\n  %s\n  %s" % [was.stands, _stands()])
	f.moorings().refresh()
	check(_berths() == was.berths, "and so are the boats' berths there: %s, %s" % [str(was.berths), str(_berths())])
	await _look_round(" (loaded)")
	await _short()
	await _second()
	await _unload()
	await _away()
	print("Bay: %d checks, %d failed" % [checks, bad])
	m.get_tree().quit(1 if bad > 0 else 0)


func _wall() -> Dictionary:
	var ws: Array = f.services.filter(func(s): return str(s.kind) == "breakwall")
	return ws[-1] if not ws.is_empty() else {}


func _piers() -> Array:
	return f.services.filter(func(s): return str(s.kind) == "pier" and str(s.get("from", "")) == "wall")


func _stands() -> String:
	return str([_wall().pts, _wall().side, _piers().map(func(p): return [p.at, p.dir, p.n, p.lip])])


func _berths() -> Dictionary:                                 # pier -> how many boats have their place there
	var out := {}
	for p in _piers():
		var L := Piers.line_of(p, 0.0)
		var n := 0
		for k in f.moorings().spots:
			var b: Dictionary = f.moorings().spots[k]
			if str(b.get("how", "")) == "deck" and Piers.dist(L, b.at) < 6.0:
				n += 1
		out[str((p.at as Vector2).round())] = n
	return out


func _draw(clicks: Array, bends: Array) -> String:
	f.set_tool("place")
	f.place_kind = "breakwall"
	f.wall_pts = clicks.duplicate()
	f.wall_bent = bends.duplicate()
	var t := cpu()
	var ok: bool = f.wall_finish() and f.wall_pts.is_empty()
	print("Bay: the click that builds the wall: %.0f ms" % (cpu() - t))
	f.set_tool("select")
	return "" if ok else str(f.note)


## Where one goes out from the shore near the town's harbour, with room for piers on all sides.
func _places() -> Array:
	var out := []
	for tid in Towns.ids():
		var c: Vector2 = Towns.book(tid).at
		for s in f.services:
			if str(s.kind) in ["dock", "pier", "quay"] and int(s.get("town", 0)) == int(tid):
				c = s.at
				break
		for r in range(8, 220, 4):
			for k in 90:
				var q := c + Vector2.from_angle(TAU * k / 90.0) * r
				if PlotField.height(q.x, q.y) > 0.4 or PlotField.height(q.x, q.y) < -0.6:
					continue
				var g := Vector2(PlotField.height(q.x - 6, q.y) - PlotField.height(q.x + 6, q.y), PlotField.height(q.x, q.y - 6) - PlotField.height(q.x, q.y + 6))
				if g.length() > 0.3:
					out.append([q, g.normalized()])
	return out


func _build() -> bool:
	var tried := 0
	var lanes := 0
	var no_ := {}
	var all := []
	for by: float in [1.0, 0.8, 0.65]:
		for P in _places():
			all.append([P[0], P[1], by])
	for P in all:
		for hand: float in [1.0, -1.0]:
			var d: Vector2 = P[1]
			var s: Vector2 = d.orthogonal() * hand
			var clicks := [P[0], P[0] + d * 14.0 * P[2], P[0] + d * 23.0 * P[2] + s * 9.0 * P[2], P[0] + d * 25.0 * P[2] + s * 24.0 * P[2]]
			var line := Breakwall.line(clicks, [true, true, true])
			var gw := "a click on land" if clicks.slice(1).any(func(q): return PlotField.height(q.x, q.y) > -1.0) else Breakwall.why(line, func(q): return PlotField.height(q.x, q.y), [], true, clicks)
			if gw != "":
				no_[gw] = int(no_.get(gw, 0)) + 1
				continue
			tried += 1
			if tried > 900 or f.wall_start(P[0]) == null:
				no_["start"] = int(no_.get("start", 0)) + 1
				continue
			var way: Dictionary = f.breakwalls().of(PackedVector2Array(line), f.breakwalls().all())
			var why := "no way on to it" if way.is_empty() else str(f.wall_check(line, clicks))
			if why == "" and not way.to:                              # (a lane to its land end first, as the player would draw it)
				var ns: Array = f.plots.nearest_sample(way.line[0])
				if float(ns[2]) > 45.0 or lanes > 6:
					why = "no lane near"
				else:
					lanes += 1
					var to: Vector2 = f.plots.lines[ns[0]].pts[ns[1]]
					f.plots.add_path([to, (to + way.line[0]) * 0.5, way.line[0] - d * 1.5], false)
					f.refresh()
					await quiet()
					way = f.breakwalls().of(PackedVector2Array(line), f.breakwalls().all())
					why = "not even with a lane" if way.is_empty() or not way.to else str(f.wall_check(line, clicks))
			if why == str(Breakwall.cfg.words.crosses):
				for o in f.services:
					var sh: Array = Quay.parts(o.poly) if o.has("poly") else (Piers.shapes(Piers.line_of(o, PlotField.dock_length() - Piers.head()), 0.5) if str(o.kind) in ["dock", "pier"] else [PlotField.service_shape(o, 0.5)])
					if Breakwall.shapes(line).any(func(a): return sh.any(func(b): return Plots._overlap(a, b))):
						why = "crosses " + str(o.kind)
						break
			if why != "":
				no_[why] = int(no_.get(why, 0)) + 1
				continue
			var half: float = Breakwall.length(line) * 0.62
			var p := BreakwallWay.at(PackedVector2Array(line), half)
			var t := (BreakwallWay.at(PackedVector2Array(line), half + 0.5) - p).normalized()
			var right := Vector2(t.y, -t.x) * float(way.side)
			var fits := true
			for k in 5:
				for to: Vector2 in [right, -right]:
					var q: Vector2 = p + to * (4.0 + k * 2.4)
					fits = fits and PlotField.height(q.x, q.y) < -1.0
			if not fits:
				no_["too shallow for piers"] = int(no_.get("too shallow for piers", 0)) + 1
				continue
			var t0 := cpu()
			f.wall_check(line, clicks)
			var t1 := cpu()
			f.wall_check(clicks, clicks)
			print("Bay: what each corner's click looks at: curved %.0f ms, straight %.0f ms" % [t1 - t0, cpu() - t1])
			var no := _draw(clicks, [true, true, true])
			check(no == "", "a curved wall is built: " + no)
			if no != "":
				return false
			check(f.services[-1].get("site") == null and f.town_behind() == PlotField.spread, "it stands, and the town follows after the click")
			check(f.services_node.get_children().any(func(c): return c.get_meta("svc_at", Vector2.INF) == line[0] and not c.is_queued_for_deletion()), "it is drawn at once")
			var end: Vector2 = line[-1]
			if fits and [p + right * 12.5, p - right * 14.0].any(func(q):
				var pl: Dictionary = f.pier_plan(p, q)
				return str(pl.why) != "" or pl.has("say")) or str(f.pier_plan(end, end + (end - (line[-2] as Vector2)).normalized() * 14.0).why) != "":
				no_["something in the way of a pier"] = int(no_.get("something in the way of a pier", 0)) + 1
				await quiet()
				check(f.remove_service(f.services[-1].at, f.services[-1]), "it can go again")
				await quiet()
				continue
			var w := (end - (line[-2] as Vector2)).normalized()
			var shut_in := false
			for e: Array in [["in", p, p + right * 12.5], ["out", p, p - right * 14.0], ["end", end, end + w * 14.0]]:
				var plan: Dictionary = f.pier_plan(e[1], e[2])
				if str(plan.why) == str(Piers.cfg.words.course):      # (it would shut the inner one in: rightly refused, and no good place for this check)
					shut_in = true
					break
				check(str(plan.why) == "" and str(plan.from) == "wall" and str(plan.get("how")) == e[0], "a pier from it, %s: %s" % [e[0], str(plan)])
				var c := cpu()
				no = f.place_pier(plan)
				print("Bay: the click that builds the pier (%s): %.0f ms" % [e[0], cpu() - c])
				check(no == "", "is built: " + no)
				if e[0] == "in":
					await quiet()
			await quiet()
			if shut_in:
				no_["the next pier would shut the inner one in"] = int(no_.get("the next pier would shut the inner one in", 0)) + 1
				for q in _piers() + [_wall()]:
					check(f.remove_service(q.at, q), "it can go again")
				await quiet()
				continue
			print("Bay: a wall of %.0f m in %d points from %s, %d places looked at; its way: %s" % [Breakwall.length(line), line.size(), str((line[0] as Vector2).round()), tried, str(way.kind)])
			return true
	print("Bay: %s" % str(no_))
	return false


## People, loads and boats.
func _look_round(when: String) -> void:
	f.moorings().refresh()
	await quiet()
	var W := _wall()
	var w: Dictionary = {}
	for e in f.breakwalls().all():
		if is_same(e[0], W):
			w = e[1]
	check(not w.is_empty() and w.to, "people get on to the wall" + when)
	check(_piers().size() == 3, "three piers stand on it%s: %d" % [when, _piers().size()])
	var tid := int(W.town)
	var home: Vector2 = Towns.book(tid).at
	for p in _piers():
		var L := Piers.line_of(p, 0.0)
		var end: Vector2 = L.at + L.dir * (float(L.len) - 1.0)
		var name := str((p.at as Vector2).round()) + when
		for grade: float in [-1.0, float(Carrying.cfg.cart_grade)]:
			var way: PackedVector2Array = Movers.route(f.walk_map(), home, end, grade)
			var there := way.size() > 1 and way[-1].distance_to(end) < 1.5
			if grade > 0.0 and not w.cart:
				continue
			check(there, "%s gets from the well to the end of the pier at %s" % ["somebody" if grade < 0.0 else "a cart", name])
			if not there:
				continue
			var fine := Movers._fine(way)
			var ys: PackedFloat32Array = f.walk_heights(fine, _cum(fine)).get("ys", PackedFloat32Array())
			var wet := 0
			var jump := 0.0
			var was := NAN
			var long := 0.0
			for i in range(1, fine.size()):
				var n := maxi(1, ceili(fine[i].distance_to(fine[i - 1]) / 0.1))
				for k in n:
					var q := fine[i - 1].lerp(fine[i], float(k) / n)
					var y: float = maxf(f.walk_y(q), f.feet().deck_at(q))
					var on := is_finite(maxf(f.breakwalls().y_at(q), f.feet().deck_at(q)))
					if PlotField.height(q.x, q.y) < -0.3 and not on and f.quays().at(q, 0.3).is_empty():
						wet += 1
					if on and not is_nan(was):
						jump = maxf(jump, absf(y - was))
					was = y if on else NAN
				long += fine[i].distance_to(fine[i - 1])
			check(wet == 0, "dry feet all the way there (%s): %d spots over the water" % [name, wet])
			check(jump < 0.08, "no step on the way over the wall and down to the planks of %s: %.2f m" % [name, jump])
		var ld: PackedVector2Array = f.track_way(end, home)
		var worst := 0
		for i in range(1, ld.size()):
			for k in 8:
				var q := ld[i - 1].lerp(ld[i], k / 8.0)
				if PlotField.height(q.x, q.y) < -0.3 and not is_finite(maxf(f.breakwalls().y_at(q), f.feet().deck_at(q))) and f.quays().at(q, 0.3).is_empty():
					worst += 1
		check(ld.size() > 2 and worst == 0, "a load goes from the pier at %s along the wall into town (%d spots, %d over the water)" % [name, ld.size(), worst])
	# boats
	f._sync_pier_blocks()
	var solid := Breakwall.shapes(W.pts, 0.2).map(func(q): return PackedVector2Array(q))
	var there := _berths()
	print("Bay: boats with their place at each pier%s: %s; %s" % [when, str(there), ", ".join(_piers().map(func(p): return f.moorings().room_words({"id": "%s@%s" % [p.kind, str(p.at)], "town": tid, "line": Piers.line_of(p, 0.0), "sides": [1.0, -1.0]})))])
	var hosts: Array = f.moorings().hosts().filter(func(h): return h.line.has("lip"))
	check(hosts.size() == 3, "the harbour master knows the three piers")
	for p in _piers():
		var L := Piers.line_of(p, 0.0)
		check(f.is_landing(p), "boats call at it")
		check(f.boats_get_in(f.pier_berth(p), p.dir), "the game says that boats get in to it")
		var off: Vector2 = f.pier_berth(p)
		var open: Vector2 = Vector2.INF
		for k in 36:                                               # the open sea: out of sight of the wall
			var q: Vector2 = Vector2(W.pts[0]) + Vector2.from_angle(TAU * k / 36.0) * 170.0
			if PlotField.height(q.x, q.y) < -8.0 and SeaLanes.reaches(q, off):
				open = q
				break
		if open == Vector2.INF:
			_map(W, off)
		check(open != Vector2.INF, "a boat gets from the open sea to the pier at %s%s" % [str((p.at as Vector2).round()), when])
		for k in 36:
			var q: Vector2 = Vector2(W.pts[0]) + Vector2.from_angle(TAU * k / 36.0) * 170.0
			if PlotField.height(q.x, q.y) > -8.0:
				continue
			var way: PackedVector2Array = SeaLanes.path(q, off)
			if way.size() < 2:
				continue
			var cut := 0
			for i in range(1, way.size()):
				for s in solid:
					if not Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([way[i - 1], way[i]]), s).is_empty():
						cut += 1
			check(cut == 0, "its course from %s goes round the wall (%d pieces through it)" % [str(q.round()), cut])
	# the boats that lie there: none in the wall, and every course that is sailed goes round it
	var lie := 0
	for t in Towns.ids():
		for k in Towns.book(t).get("berths", {}):
			var b: Dictionary = Towns.book(t).berths[k]
			if b.has("at"):
				lie += 1
				check(Breakwall.dist(W.pts, b.at) > float(Breakwall.cfg.width) * 0.5, "no boat lies in the wall: %s" % str(b.at))
	var ends := 0
	for e in f.boat_ends():
		var way: PackedVector2Array = SeaLanes.path(e[0], e[1])
		ends += 1
		for i in range(1, way.size()):
			for s in solid:
				if not Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([way[i - 1], way[i]]), s).is_empty() and i > 1 and i < way.size() - 1:
					check(false, "a course of today through the wall: %s" % str(way))
	print("Bay: %d boats have a berth, %d courses are sailed%s" % [lie, ends, when])


## The boats' map round the wall in letters: . sailable, # shut (a wall, pier or rock), space: land or too shallow, o: where the boat is wanted, W: the wall.
func _map(W: Dictionary, off: Vector2) -> void:
	var c := float(SeaLanes.cfg.cell)
	for j in range(-12, 13):
		var line := ""
		for i in range(-16, 17):
			var q: Vector2 = off + Vector2(i, j) * c
			var g := SeaLanes._cell(q)
			var k := g.y * SeaLanes._nx + g.x
			line += "o" if i == 0 and j == 0 else "W" if Breakwall.dist(W.pts, SeaLanes._mid(g.x, g.y)) < c * 0.5 else " " if SeaLanes._ok[k] == 0 else "#" if SeaLanes._blocked.has(k) else "."
		print("Bay map: |%s|" % line)
	SeaRocks.ignore = true
	f._pier_sig = "-"
	f._sync_pier_blocks()
	print("Bay map: without rocks: %s" % str(range(36).any(func(k): return PlotField.height(W.pts[0].x + cos(TAU * k / 36.0) * 170.0, W.pts[0].y + sin(TAU * k / 36.0) * 170.0) < -8.0 and SeaLanes.reaches(Vector2(W.pts[0]) + Vector2.from_angle(TAU * k / 36.0) * 170.0, off))))
	SeaRocks.ignore = false
	f._pier_sig = "-"
	f._sync_pier_blocks()


static func _cum(p: PackedVector2Array) -> PackedFloat32Array:
	var c := PackedFloat32Array([0.0])
	for i in range(1, p.size()):
		c.append(c[i - 1] + p[i].distance_to(p[i - 1]))
	return c


## A wall drawn over the place of a boat that lies in the harbour, or over its buoy: the boat gets another place, and the old one is not kept.
func _over_boats() -> void:
	f.moorings().refresh()
	await quiet()
	var spots := []
	for tid in Towns.ids():
		for k in Towns.book(tid).get("berths", {}):
			var b: Dictionary = Towns.book(tid).berths[k]
			if b.has("at"):
				spots.append([tid, k, b.at, str(b.get("how", ""))])
	print("Bay: %d boats have their places: %s" % [spots.size(), str(spots.reduce(func(a, s): a[s[3]] = int(a.get(s[3], 0)) + 1; return a, {}))])
	var done := 0
	for S in spots:
		for k in 24:
			var a: Vector2 = Vector2.INF
			var d := Vector2.from_angle(TAU * k / 24.0)
			for r in range(4, 60, 2):
				var q: Vector2 = S[2] - d * r
				if PlotField.height(q.x, q.y) > -0.3:
					a = q
					break
			if a == Vector2.INF or f.wall_start(a) == null:
				continue
			var clicks := [f.wall_start(a), S[2] + d * 6.0]
			if f.wall_check(clicks, clicks) != "":
				continue
			var no := _draw(clicks, [true])
			check(no == "", "a wall over the place of a boat (%s): %s" % [S[3], no])
			await quiet()
			f.moorings().refresh()
			await quiet()
			var W := _wall()
			for tid in Towns.ids():
				for k2 in Towns.book(tid).get("berths", {}):
					var b: Dictionary = Towns.book(tid).berths[k2]
					if b.has("at"):
						check(Breakwall.dist(W.pts, b.at) > float(Breakwall.cfg.width) * 0.5 + 0.3, "no boat keeps its place in the wall: %s %s %s" % [k2, str(b.at), str(b.get("how", ""))])
			var ok: bool = f.remove_service(W.at, W)
			check(ok, "and it can be deleted again")
			await quiet()
			done += 1
			break
		if done >= 2:
			break
	print("Bay: walls drawn over boats' places: %d" % done)


## With too little wood in store a pier on the wall is begun, its loads are carried out along the wall, and it is a pier once they are there.
func _short() -> void:
	var P: Dictionary = _piers()[0]
	var a: Vector2 = P.at
	var b: Vector2 = a + P.dir * float(int(P.n) * Piers.unit())
	check(f.remove_service(P.at, P), "a pier can go")
	await quiet()
	var B := Towns.book(int(_wall().town))
	var had: Dictionary = B.stock.duplicate()
	B.stock["wood"] = 2
	var plan: Dictionary = f.pier_plan(BreakwallWay.at(PackedVector2Array(_wall().pts), BreakwallWay.along(PackedVector2Array(_wall().pts), a)[0]), b)
	check(str(plan.why) == "" and str(plan.get("short", "")) != "", "short of wood it may be begun: %s" % str(plan))
	check(f.place_pier(plan) == "", "it is begun")
	await quiet()
	var s: Dictionary = f.services[-1]
	check(s.has("site") and str(s.kind) == "pier" and not f.is_landing(s), "it is a site, and no boat calls yet")
	if not s.has("site"):
		return
	var foot: Vector2 = f.site_foot(s)
	var way: PackedVector2Array = f.track_way(B.at, foot)
	check(Breakwall.dist(_wall().pts, foot) < 2.6 and way.size() > 1 and way[-1].distance_to(foot) < 2.5, "its wood is carried out to it along the wall: %s, %s" % [str(foot), str(way.slice(-2))])
	check(f.cannot_remove(f.services.find(_wall())) != "", "and the wall stays while it is being built")
	B.stock = had
	for d in 8:
		if not s.has("site"):
			break
		var d0 := Coin.rent_days
		while Coin.rent_days == d0:
			f._play_tick(float(Coin.cfg.rent.every_seconds) / 240.0)
		await m.get_tree().process_frame
		B.stock["wood"] = maxi(int(B.stock.get("wood", 0)), 200)
		B.stock["stone"] = maxi(int(B.stock.get("stone", 0)), 200)
	check(not s.has("site") and f.is_landing(s), "some days later it is a pier, and boats call: %s" % str(s.get("site", {})).left(300))
	await quiet()


## A second wall that begins at the end of the first, and one that comes to it from the open sea side.
func _second() -> void:
	var W := _wall()
	var P := _piers()
	var end: Vector2 = W.pts[-1]
	var w := (end - (W.pts[-2] as Vector2)).normalized()
	P.sort_custom(func(a, b): return (a.at as Vector2).distance_to(end) < (b.at as Vector2).distance_to(end))
	check(f.remove_service(P[0].at, P[0]), "the pier at its end can go")
	await quiet()
	for turn: float in [0.0, 25.0, -25.0, 50.0, -50.0, 80.0, -80.0]:
		var clicks := [end, end + w.rotated(deg_to_rad(turn)) * 14.0]
		if f.wall_check(clicks, clicks) != "":
			continue
		var no := _draw(clicks, [true])
		check(no == "", "a second wall goes on from its end: " + no)
		await quiet()
		var B := _wall()
		var all: Array = f.breakwalls().all()
		check(str(all[-1][1].get("kind")) == "wall" and not all[-1][1].get("shut", false), "people get from the first on to it")
		check(f.breakwalls().join(all[-2], end, end + w * 20.0).get("how", "") != "end", "no pier from the first one's end now: a wall goes on there")
		var line := PackedVector2Array(B.pts)
		var plan: Dictionary = f.pier_plan(line[1], line[1] + (line[1] - line[0]).normalized() * 15.0)
		if str(plan.why) == "":
			check(f.place_pier(plan) == "", "a pier from the second one")
			await quiet()
			var q: Dictionary = f.services[-1]
			var L := Piers.line_of(q, 0.0)
			var goal: Vector2 = L.at + L.dir * (float(L.len) - 1.0)
			var way: PackedVector2Array = Movers.route(f.walk_map(), Towns.book(int(B.town)).at, goal, -1.0)
			check(way.size() > 1 and way[-1].distance_to(goal) < 1.5, "and somebody gets there over both walls")
			var i: int = f.services.find(B)
			check(f.cannot_remove(i) == str(Breakwall.cfg.piers.words.stands), "the second one stays while its pier stands")
			check(f.remove_service(q.at, q), "that pier can go")
			await quiet()
		else:
			print("Bay: no pier from the second wall here: " + str(plan.why))
		check(f.remove_service(B.at, B), "the second wall can go")
		await quiet()
		return
	print("Bay: NO ROOM for a second wall")
	check(f.wall_start(end) != null, "a click on the end of a wall begins a second one there")


## The town's other landings are gone: its boats lie at the piers on the wall, and what a route brings comes ashore along it into the town.
func _unload() -> void:
	var tid := int(_wall().town)
	var others: Array = Towns.ids().filter(func(t): return int(t) != tid and f._dock_of(int(t)) != null)
	if others.is_empty():
		print("Bay: NO SECOND TOWN with a landing: nothing is brought")
		return
	var mine := _piers()
	if not QA.has("dock"):
		f.services = f.services.filter(func(s): return int(s.get("town", 0)) != tid or not str(s.kind) in ["dock", "pier", "quay", "dockhouse"] or mine.any(func(p): return is_same(p, s)))
	Routes.ready()
	RealCarry.ready()
	Routes.list = Routes.list.filter(func(q): return int(q.to) != tid and int(q.from) != tid)
	var from := int(others[0])
	var good := QA.arg("good", "lemons")      # (stone or wood: town270's store houses are full and take none, at its old dock neither)
	Routes.list.append({"id": 990, "from": from, "to": tid, "good": good, "boat": "gozzo", "days": 0, "waiting": 0, "last": 0, "every": 1})
	f.refresh()
	await quiet()
	f.moorings().refresh()
	var dock = f._dock_of(tid)
	if not QA.has("dock"):
		check(dock != null and mine.any(func(p): return is_same(p, dock)), "the pier on the wall is the town's landing now")
	var sp: Dictionary = f.moorings().spot("visit:990")
	var at_pier := mine.any(func(p): return sp.has("at") and Piers.dist(Piers.line_of(p, 0.0), sp.at) < 6.0)
	if not QA.has("dock"):
		check(at_pier, "the boat that brings goods ties up at a pier on the wall: %s" % str(sp))
	print("Bay: at the piers on the wall: %s" % str(_berths()))
	var over := {}
	var landed := 0                                            # of that good: laid down on the landing by the boat, and taken away from there by carriers
	var fetched := 0
	var lay := 0
	var aboard := 0
	for d in 5:
		var d0 := Coin.rent_days
		Towns.book(from).stock[good] = 400
		while Coin.rent_days == d0:
			f._play_tick(float(Coin.cfg.rent.every_seconds) / 240.0)
			var T: Dictionary = LiveFish.towns.get(tid, {})
			var lies := 0
			for k in T.get("places", {}):
				if BoatsLive.is_landed(str(k)):
					for b in T.places[k]:
						lies += int(b[0]) if str(b[2]) == good else 0
			var now := int(Routes.list.back().get("aboard", 0))      # (counted as it leaves the boat: the seller next door may take it off the pier in the same moment, and then it was never seen lying there)
			landed += maxi(0, aboard - now)
			aboard = now
			fetched = maxi(fetched, landed - lies)
			lay = lies
			for ld in T.get("loads", []):
				if BoatsLive.is_landed(str(ld.from)) and not over.has(str(ld.get("id", ld.from))):
					over[str(ld.get("id", ld.from))] = [str(ld.from), str(ld.to), str(ld.items)]
		var B := Towns.book(tid)
		print("Bay: day %d: the route %s; loads from the landing so far: %d; %s laid down there: %d, fetched: %d, lies there: %d; in store %s" % [d, str(Routes.list.back().get("last", 0)), over.size(), good, landed, fetched, lay, str(B.stock.get(good, 0))])
		await m.get_tree().process_frame
	check(landed > 0 and fetched > 0, "the boat's %s is laid down on the pier and fetched: %d, %d" % [good, landed, fetched])
	var ends := 0
	for k in over:
		ends += 1 if BoatsLive._spot(over[k][0]).distance_to(dock.at) < 1.0 else 0
	check(ends > 0, "loads are fetched from the pier on the wall: %s" % str(over).left(300))
	print("Bay: %d loads fetched from the pier, e.g. %s" % [ends, str(over.values().slice(0, 2))])


## What can be deleted when.
func _away() -> void:
	var W: Dictionary = {}
	for s in f.services:
		if str(s.kind) == "breakwall" and s.has("side") and not f.breakwalls().piers_on(s).is_empty():
			W = s
	var P := _piers()
	check(P.size() >= 2 and not W.is_empty(), "the piers are left")
	check(not f.remove_service(W.at, W) and f.services.any(func(s): return is_same(s, W)), "the wall stays while a pier starts from it: " + str(f.note))
	for p in P:
		check(f.remove_service(p.at, p), "a pier can go")
	await quiet()
	check(f.remove_service(W.at, W), "and then the wall")
	await quiet()
	check(f.moorings().hosts().all(func(h): return not h.line.has("lip")), "nothing of them is left with the harbour master")


func _pictures() -> void:
	await quiet()
	var W := _wall()
	var mid := BreakwallWay.at(PackedVector2Array(W.pts), Breakwall.length(W.pts) * 0.6)
	var P := _piers()
	var out: Vector2 = P[1].dir
	var yaw := rad_to_deg(atan2(out.x, out.y))
	var views := {"over": [mid, 2.0, yaw, 62.0, 75.0], "sea": [mid, 1.0, yaw - 35.0, 24.0, 42.0], "bay": [mid, 1.0, yaw + 150.0, 24.0, 42.0],
		"join_in": [P[0].at, 1.3, yaw + 215.0, 30.0, 11.0], "join_out": [P[1].at, 1.3, yaw - 40.0, 30.0, 12.0], "join_end": [P[2].at, 1.3, yaw - 30.0, 35.0, 13.0]}
	QA.prep(m, float(QA.arg("hour", "10.5")))
	Engine.time_scale = 0.0
	m.get_viewport().disable_3d = false
	for v in QA.arg("views", ",".join(views.keys())).split(","):
		var a: Array = views[v]
		QA.look(m, Vector3(a[0].x, a[1], a[0].y), deg_to_rad(a[2]) if QA.has("rad") else a[2], -a[3], a[4])
		await QA.snap(m, "%s/%s.jpg" % [QA.arg("out"), v])
		print("Picture: " + v)
	m.get_tree().quit()
