extends "res://tests/qa/stairs_terrace.gd"
## TERR1 (31 Dec 2026): the wall's top stones make room for his stairs, and paths that end at stairs join them.
##   --play --plotdraw --askplots --qa=res://tests/qa/terraces1.gd [--do=joins,paths] [--out=DIR] [--nopics]
## Lines begin with "Tool"; the last says how many were not right.
const GOS := ["straight", "left", "right", "l_left", "l_right", "u_left", "u_right", "spiral_left"]
const Suits_ := preload("res://scripts/suits.gd")


func _edge(s: float) -> Dictionary:
	var q := _on(K_, s)
	q += Terraces.grad(0, q).normalized() * 0.3
	var L: Array = S()._terrace_edges(q, 2.6)
	return L[0] if not L.is_empty() else {}


## Stairs of a shape there, built at once. {} where they have no room.
func _built(s: float, go: String) -> Dictionary:
	Works.cfg()["secs"] = 0.0
	var E := _edge(s)
	if E.is_empty():
		print("Tool: no edge at %s" % s)
		return {}
	S().plan._look()
	S().patience_ms = 400.0
	S()._about = E.top
	var F: Dictionary = S()._flight(E, 0.0, 0, Shape.full({"go": go}))
	S().plan._done()
	if F.is_empty() or F.has("why"):
		print("Tool: %s at %s: no room: %s" % [go, s, F.get("why", "?")])
		return {}
	S().build(F)
	f.finish_steps()
	await _frames(6)
	f.finish_steps()
	await _frames(4)
	var mine: Array = S().on_ground().filter(func(G): return is_same(G.own, S().Own.made[-1]))
	return mine[0] if not mine.is_empty() else {}


func _gone(F: Dictionary) -> void:
	S().remove(F.own, true)
	f.finish_steps()
	await _frames(6)


## The tops of the wall's stretches: [[a, b (the two ends of its top edge)], ...].
func _tops() -> Array:
	var out_ := []
	var W: TerraceWalls = f.terrace_view.walls[0]
	for id in W.own:
		for key: String in W.own[id].many:
			if key.begins_with("Wall"):
				for x: Transform3D in W.own[id].many[key].xf:
					out_.append([x.origin - x.basis.x, x.origin + x.basis.x])
	return out_


## How far the wall's top stands through the head of the stairs (less than 0: it lies under it), and how wide the gap in the top row is.
func _through(F: Dictionary) -> Array:
	var h: Array = S().heads()[-1]
	var side := (h[1] as Vector2).orthogonal()
	var most := -9.0
	var beside := 0
	for e in _tops():
		for k in 21:
			var p: Vector3 = (e[0] as Vector3).lerp(e[1], k / 20.0)
			var d := Vector2(p.x, p.z) - (h[0] as Vector2)
			if absf(d.dot(h[1])) < 1.2:
				if absf(d.dot(side)) < float(h[2]) - 0.08:
					most = maxf(most, p.y - float(F.y))
				elif absf(d.dot(side)) < float(h[2]) + 0.45 and absf(d.dot(side)) > float(h[2]) + 0.05 and p.y > float(F.y) - 0.35:
					beside |= 1 if d.dot(side) > 0.0 else 2
	return [most, beside]


func _do_joins() -> void:
	await _terrace_new()
	var was := _tops().map(func(e): return [(e[0] as Vector3).snapped(Vector3.ONE * 0.01), (e[1] as Vector3).snapped(Vector3.ONE * 0.01)])
	for s: float in [0.0, 7.3, -20.5, 20.5]:
		for go: String in GOS:
			var F := await _built(s, go)
			if F.is_empty():
				continue
			var r := _through(F)
			check(r[0] < -0.25 and r[1] == 3, "%s at %s: the wall's top lies %.2f under their head, and goes on at both sides (%d)" % [go, s, -r[0], r[1]])
			await _shot("join_%s_%d" % [go, s])
			await _gone(F)
	var now := _tops().map(func(e): return [(e[0] as Vector3).snapped(Vector3.ONE * 0.01), (e[1] as Vector3).snapped(Vector3.ONE * 0.01)])
	check(now == was, "taken away: the wall is as it was")


func _path_way(from: Vector2, to: Vector2) -> Dictionary:
	f.set_tool("draw")
	f.drawing = [from]
	f._hover_ok = true
	f._hover = to
	f._draw_preview()
	var said: String = f.roads().says
	f._click()
	f.finish_path()
	f.finish_steps()
	await _frames(6)
	f.finish_steps()
	f._lane_heights()
	return {"said": said, "note": str(f.note), "drawing": f.drawing.duplicate()}


func _do_paths() -> void:
	await _terrace_new()
	for s: float in ([0.0, 20.5] if QA.arg("at") == "" else [float(QA.arg("at"))]):
		for go: String in GOS.slice(int(QA.arg("part", "0")) * 2, int(QA.arg("part", "0")) * 2 + 2) if QA.arg("part") != "" else GOS:
			for first: bool in [true, false]:                         # stairs first and then the path, or the other way round
				var F := await _built(s, go)
				if F.is_empty():
					break
				var ends: Array = S().joins.ends_of(F)
				for i in ends.size():
					var e: Array = ends[i]
					var name_ := "%s at %s, %s, %s first" % [go, s, ["foot", "head"][i], "stairs" if first else "path"]
					var side: Vector2 = (e[1] as Vector2).orthogonal()
					var best := []                                      # from where the ground lies easiest
					for a: float in [0.0, 0.5, -0.5, 0.9, -0.9]:
						var q: Vector2 = (e[0] as Vector2) + (e[1] as Vector2).rotated(a) * (11.0 if i == 0 else 7.0)
						var up := absf(PlotField.height(q.x, q.y) - float(e[2]))
						if i == 0 and Terraces.wall_between(e[0], q):
							up += 9.0
						if best.is_empty() or up < best[0] - 0.05:
							best = [up, q]
					var end: Vector2 = (e[0] as Vector2) + (e[1] as Vector2) * 1.0 + side * 1.1
					if not first:
						await _gone(F)
					var n: int = f.plots.paths.size()
					var R := await _path_way(best[1], end)
					if f.plots.paths.size() != n + 1:
						check(false, "%s: no path: %s" % [name_, R.note])
						f.drawing = []
						if not first:
							F = await _built(s, go)
						continue
					if not first:
						F = await _built(s, go)
						if F.is_empty():
							print("Tool: %s: the path is in the way of the stairs" % name_)
							f.plots.remove_path(n)
							f.refresh()
							F = await _built(s, go)
							continue
						e = S().joins.ends_of(F)[i]
					f._lane_heights()
					var L: PackedVector2Array = f.plots.lines[n].pts
					var d := (L[-1] - (e[0] as Vector2)).dot(e[1])
					var off := absf((L[-1] - (e[0] as Vector2)).dot(side))
					var turn := rad_to_deg(absf((L[-3] - L[-1]).angle_to(e[1])))
					var dy: float = f.lane_ys[n][L.size() - 1] - float(e[2])
					check(absf(d) < 0.08 and off <= 1.5 - float(e[3]) + (0.4 if go.begins_with("spiral") else 0.35) and turn < (19.0 if go.begins_with("spiral") else 16.0) and absf(dy) < 0.16, "%s: ends %.2f before the step, %.2f beside, turned %.0f, %.2f higher (%s)" % [name_, d, off, turn, dy, R.said])
					if first and i == 0 or go == "straight":
						await _shot("path_%s_%d_%d_%s" % [go, s, i, first])
					f.plots.remove_path(n)
					f.refresh()
					await _frames(3)
				await _gone(F)
	# one that only passes by stays as it is
	var F := await _built(0.0, "straight")
	var e: Array = S().joins.ends_of(F)[0]
	var side: Vector2 = (e[1] as Vector2).orthogonal()
	var a: Vector2 = (e[0] as Vector2) + (e[1] as Vector2) * 3.6 + side * 9.0
	var b: Vector2 = (e[0] as Vector2) + (e[1] as Vector2) * 3.6 - side * 9.0
	var r: Dictionary = f.route_round([a, b])
	check(not r.has("led") and r.pts.size() == 2, "a path past the foot stays as it is: %s" % [r])
	r = f.route_round([a, (e[0] as Vector2) + (e[1] as Vector2) * 2.3, b])
	check(not r.has("led"), "... with a click close to the foot too")


# ---- pictures: stairs at a wall, and paths that end 1.2 m beside their foot and their head
func _do_look() -> void:
	await _terrace_new()
	var tags := []
	for e in [[-8.0, "straight"], [6.0, "right"]]:
		var F := await _built(e[0], e[1])
		if F.is_empty():
			continue
		var foot := Shape.foot(F)
		var out_: Vector2 = foot[1]
		var side := out_.orthogonal()
		var h: Dictionary = Shape.parts(F)[0]
		var way: Vector2 = F.land.out if F.has("land") else F.way
		await _path_way((foot[0] as Vector2) + out_ * 10.0 + side * 1.0, (foot[0] as Vector2) + out_ * 1.2 + side * 1.0)
		f.drawing = []
		await _path_way((h.top as Vector2) - way * 7.0 + way.orthogonal() * 5.0, (h.top as Vector2) - way * 1.2 + way.orthogonal() * 1.0)
		f.drawing = []
		tags.append([F, e[1]])
	for i in 200:
		f.finish_steps()
		await _frames(1)
	f.set_tool("select")
	_bare(true)
	for t in tags:
		var h: Dictionary = Shape.parts(t[0])[0]
		for v in [["front", -38.0, 17.0, 60.0], ["top", -62.0, 15.0, 40.0]]:
			await _cam(h.top, v[3], v[1], v[2])
			await _shot("look_%s_%s" % [t[1], v[0]])
	_bare(false)


# ---- LEVELS: a house, its paving, a court and roads at a wall (the place of Adam's fault of 30 Dec)
const WALL := [Vector2(46.46, -90.02), Vector2(48.72, -103.0), Vector2(48.91, -115.92)]


func _wall_there(high := 2.4) -> Dictionary:
	var D := Terraces.Draft.new(Terraces.snap(WALL[0], 1).at, Callable(), 1)
	var plan: Dictionary = D.to(Terraces.snap(WALL[2], 1).at)
	if absf(high - 2.4) > 0.01:
		plan["high"] = high
	check(plan.ok, "the wall of his town can stand: %.0f m long (%s)" % [plan.get("long", 0.0), plan.get("why", "")])
	var w := Terraces.add(plan)
	await _frames(3)
	f.terrace_view.all_now()
	f.finish_steps()
	return w


func _do_levels() -> void:
	_quick(true)
	await _town([[Vector2(44.11, -88.49), Vector2(48.72, -91.04), Vector2(51.15, -104.86)]], false)
	f._lane_heights()
	var a := Vector2(47.08, -104.62)                              # (the house of his fault: its front, and what is asked of the ground before it)
	var b := Vector2(46.66, -99.26)
	var h := {"a": a, "b": b, "back": Vector2(-1.0, 0.08).normalized(), "path": 0, "kind": "house", "yaw": 0.0, "m": (a + b) * 0.5, "poly": [a, b, Vector2(40.32, -99.76), Vector2(40.74, -105.12)]}
	var before: Dictionary = f._floor_today(h)
	var paved := func() -> Array:
		f.plots.wedges = []
		f.plots._reach_kept = {}
		f.plots._apron(a, b, -(h.back as Vector2), -1)
		var far := 0.0
		for q in f.plots.wedges:
			for p: Vector2 in q:
				far = maxf(far, (p - a).dot(-(h.back as Vector2)))
		return [f.plots.wedges.duplicate(), far]
	var was: Array = paved.call()
	var w := await _wall_there()
	var top := Terraces.top_of(w)
	var now: Dictionary = f._floor_today(h)
	check(absf(float(now.floor_y) - top) < 0.05, "the house's floor is at %.2f, the flat at %.2f (without the wall %.2f)" % [now.floor_y, top, before.floor_y])
	var is_: Array = paved.call()
	var over := 0
	for q in is_[0]:
		for k in 4:
			if (q[k] as Vector2).distance_to(q[(k + 1) % 4]) > 0.01 and Terraces.wall_between(q[k], q[(k + 1) % 4]):
				over += 1
	check(over == 0 and is_[1] > 0.3, "its paving reaches %.2f m and crosses the wall nowhere (%d; without the wall %.2f m)" % [is_[1], over, was[1]])
	PlotDraw.ready()
	PlotDraw.cfg["reach_m"] = 3.0
	check(not f.zd_reached(h), "the road below the wall does not reach its door")
	# the roads of his fault, without the house and the old road
	await _town([], false)
	w = await _wall_there()
	var at := Vector2(46.94, -94.0)
	var c := Terraces.near_on_wall(w, at)
	var up := Terraces.grad(0, c).normalized()
	for e in [["from below", c - up * 12.0, c + up * 10.0], ["from above", c + up * 10.0, c - up * 12.0], ["begun on the wall, up", c + up * 0.1, c + up * 11.0], ["begun on the wall, down", c + up * 0.1, c - up * 11.0], ["begun on the flat", c + up * 3.5, c - up * 12.0]]:
		var r: Dictionary = f.route_round([e[1], e[2]])
		var line := Plots.smooth(r.pts, false, 0.5)
		var n := 0
		for i in line.size() - 1:
			n += 1 if Terraces.wall_between(line[i], line[i + 1]) else 0
		var to := "goes round it (%d points, %.0f m)" % [r.pts.size(), f._path_len(r.pts)] if n == 0 else "goes through it"
		check(n == 0 or not (r.bad as Array).is_empty(), "%s: %s, %s" % [e[0], to, "refused: " + f._route_why(r) if not (r.bad as Array).is_empty() else "allowed"])
	var acc := Terraces.lengths(w.line)
	for e in [["along the flat", 3.0], ["along its foot", -2.2]]:
		var pts := []
		for s in [5.0, 12.0, 19.0]:
			var q := Terraces.at_length(w.line, acc, s)
			pts.append(q + Terraces.grad(0, q).normalized() * float(e[1]))
		var r: Dictionary = f.route_round(pts)
		check((r.bad as Array).is_empty() and r.pts.size() == 3, "%s: %d points, %s" % [e[0], r.pts.size(), f._route_why(r) if not (r.bad as Array).is_empty() else "allowed"])


# ---- PART 4: where the stairs straight out have no room those along the wall are seen while he points, and one click builds them (STAIRSHOW1) (--high=0..3: which height)
func _do_along() -> void:
	await _terrace_new(int(QA.arg("high", "3")))
	Works.cfg()["secs"] = 0.0
	var sides := {}
	var red := 0
	for s: float in [-22.0, -16.0, -9.0, 0.0, 9.0, 16.0, 22.0]:
		var F := await _click_once(s, true)
		if F.is_empty():
			red += 1
			continue
		sides[str(S().shape_of(F.own).go)] = true
		await _gone(F)
	check(red == 0, "red at %d of 7 spots along the wall" % red)
	print("Tool: the shapes offered: %s" % [sides.keys()])
	# each hand, from the middle
	var hands := 0
	for go: String in ["left", "right", "u_left", "u_right"]:
		var F := await _built(0.0, go)
		if not F.is_empty():
			hands += 1
			_stand(F, go)
			await _shot("along_" + go)
			await _gone(F)
	check(hands > 0, "%d of the four along the wall have room in the middle" % hands)
	if QA.arg("high", "3") != "3":
		return
	# both sides taken: it stays red and says why
	for side: float in [-1.0, 1.0]:
		var F := {}
		for k in 5:
			for go: String in ["left", "right", "u_left", "u_right", "spiral_left", "spiral_right"]:
				if F.is_empty():
					F = await _built(side * (2.5 + k * 0.4), go)
					if not F.is_empty() and Shape.parts(F).any(func(p): return (Shape.strip(p) as Array).any(func(q): return absf((q - (_edge(0.0).top as Vector2)).dot((_edge(0.0).way as Vector2).orthogonal())) < 0.8)):
						await _gone(F)                          # (it runs across the middle)
						F = {}
	check(S().Own.made.size() == 2, "stairs stand at both sides")
	var n: int = S().Own.made.size()
	var F := await _click_once(0.0, false)
	check(F.is_empty() and S().Own.made.size() == n and str(f.note).begins_with("No room along"), "both sides taken: %s" % f.note)
	await _shot("along_taken")


func _stand(F: Dictionary, name_: String) -> void:
	var e := Shape.foot(F)
	var q: Vector2 = (e[0] as Vector2) + (e[1] as Vector2) * 0.3
	var g: float = f.quays().land_y(q)
	var way: Array = f.feet().route(F.top - (F.land.out if F.has("land") else F.way) * 2.0, q) if f.feet().has_method("route") else []
	check(absf(g - float(F.low)) < 0.4, "%s: %d steps, %.2f m down, %.2f from the ground at their foot %s" % [name_, F.n, float(F.y) - float(F.low), float(F.low) - g, "" if way.is_empty() else str(way.size())])


## The pointer on the edge there, until the tool has made up its mind; what is seen then.
func _point(s: float, near := true) -> Dictionary:
	await _stairs_tool()
	S().plan.close()
	var q := _on(K_, s)
	q += Terraces.grad(0, q).normalized() * 0.3
	if near:
		await P._in_look(q, 34.0)
	await P._in_move(P._in_at(q))
	for k in 60:
		if not S().plan.looking() and not S().seen().has("looking"):
			break
		await _frames(1)
	return S().seen()


## ... and one click there: it builds what was seen in green. (Straight ones that fit open their shapes first, as ever: a second click.)
func _click_once(s: float, wanted: bool) -> Dictionary:
	var G := await _point(s)
	var hover := "none" if G.is_empty() else str(G.get("why", "green"))
	var n: int = S().Own.made.size()
	var had: int = int(Towns.book(int(G.get("town", 0))).stock.get("stone", 0))
	var q := _on(K_, s)
	q += Terraces.grad(0, q).normalized() * 0.3
	await P._in_click(P._in_at(q))
	await _frames(3)
	if S().plan.open():
		check(not G.has("offered"), "at %s: the shapes open only where nothing was offered" % s)
		S().plan.build()
	await _frames(8)
	f.finish_steps()
	await _frames(3)
	var is_: bool = S().Own.made.size() == n + 1
	if not wanted:
		return S().Own.made[-1] if is_ else {}
	check(is_ and hover == "green", "at %s: %s under the pointer (%s, %s stone), one click builds it (%d stone before): %s" % [s, hover, S().plan.shape_at(G).go if G.has("n") else "-", G.get("stone", "?"), had, f.note])
	if not is_:
		return {}
	var mine: Array = S().on_ground().filter(func(H): return is_same(H.own, S().Own.made[-1]))
	if mine.is_empty():
		return {}
	check(S().plan.shape_at(G).go == S().shape_of(mine[0].own).go and (mine[0].top as Vector2).distance_to(G.top) < 0.3, "... and it is the one that was seen")
	_stand(mine[0], "... they")
	return mine[0]


# ---- STAIRSHOW1: what is seen while he only points: along the wall, his own choice, the keys, no jumping, and how long it takes
func _do_show() -> void:
	await _terrace_new(3)
	Works.cfg()["secs"] = 0.0
	var F := await _point(0.0)
	check(F.has("offered") and not F.has("why") and S().say(F).contains("%d stone" % int(F.stone)), "only along the wall: seen in green: %s" % S().say(F))
	await _shot("show_green")
	# his own choice stays his
	S().plan.pick["go"] = "straight"
	F = await _point(0.0)
	check(F.has("why") and not F.has("offered") and F.has("would") and S().say(F).contains("This would fit"), "his own choice, straight: red: %s" % S().say(F))
	check(S().plan.pick.go == "straight", "... and it stays his choice")
	await _shot("show_own")
	S().plan.pick["go"] = ""
	# the keys
	for w in [[true, "left"], [true, "right"], [true, ""], [false, "right"], [false, "left"], [false, ""]]:     # DEMO-ROTATE: Shift + wheel up (was R), down (was T)
		await P._in_wheel(w[0])
		F = await _point(0.0, false)
		check(S().plan.pick.go == w[1] and (w[1] == "" or F.has("no") or S().plan.shape_at(F).go == w[1]), "Shift + wheel %s: '%s': %s" % ["up" if w[0] else "down", S().plan.pick.go, S().say(F)])
	# to and fro along the wall, a hand at a time: in the middle, and where both sides have room
	for mid: float in [0.0, -16.0]:
		var tops := []
		var hands := []
		var most := 0.0
		var all := []
		var red := 0
		var none := 0
		var q0 := _on(K_, mid)
		await P._in_look(q0, 34.0)
		for k in 160:
			var s := mid + 4.0 * sin(k * 0.08) + (0.12 if k % 2 == 0 else -0.12)
			var q := _on(K_, s)
			q += Terraces.grad(0, q).normalized() * 0.3
			f._hover = q
			f._hover_ok = true
			f._ray = [Vector3(q.x, 200.0, q.y), Vector3.DOWN]
			var t0 := Time.get_ticks_usec()
			var G: Dictionary = S().seen()
			var ms := (Time.get_ticks_usec() - t0) / 1000.0
			all.append(ms)
			if G.has("looking"):
				none += 1
				t0 = Time.get_ticks_usec()
				S().plan.seek()
				all.append((Time.get_ticks_usec() - t0) / 1000.0)
				continue
			if G.has("why"):
				red += 1
			if G.has("n"):
				var go := str(S().plan.shape_at(G).go)
				if hands.is_empty() or hands[-1] != go:
					hands.append(go)
				if tops.is_empty() or (tops[-1] as Vector2).distance_to(G.top) > 0.01:
					tops.append(G.top)
		all.sort()
		print("Tool: round %s: 160 moves of the pointer: half of them under %.1f ms, 95 of 100 under %.1f, the longest %.1f; nothing shown yet at %d; the stairs moved %d times" % [mid, all[all.size() / 2], all[int(all.size() * 0.95)], all[-1], none, tops.size()])
		check(red == 0, "red at %d of them" % red)
		check(hands.size() <= 2, "no jumping to and fro (one change at the most, where a side ends): %s" % [hands])


# ---- STAIRSHOW1: a low terrace, where straight stairs fit: those are seen, and a click opens their shapes as ever
func _do_straight() -> void:
	await _terrace_new(0)
	Works.cfg()["secs"] = 0.0
	var fits := 0
	for s: float in [-9.0, 0.0, 9.0]:
		var F := await _point(s)
		var bare: Dictionary = S().look()
		if bare.has("why"):
			print("Tool: at %s straight ones have no room: %s; seen: %s" % [s, bare.why, S().say(F)])
			continue
		fits += 1
		check(not F.has("offered") and S().plan.shape_at(F).go == "straight", "straight fits at %s: %s" % [s, S().say(F)])
	check(fits > 0, "straight ones fit at %d of 3 spots" % fits)


## What fits to the left and to the right all along a wall (--high=, --most= another longest flight), and how long a click on red looks.
func _do_count() -> void:
	await _terrace_new(int(QA.arg("high", "3")))
	S().Own.cfg.along_wall["most"] = int(QA.arg("most", str(S().Own.cfg.along_wall.most)))
	var none := 0
	var ms := 0.0
	for k in 17:
		var s := -24.0 + k * 3.0
		var E := _edge(s)
		if E.is_empty():
			print("Tool: %s: no edge" % s)
			continue
		var row := []
		S().plan._look()
		S()._about = E.top
		for go: String in ["straight", "left", "right"]:
			var F: Dictionary = S()._flight(E, 0.0, 0, Shape.full({"go": go}))
			row.append("%s %s" % [go, F.get("n", "") if not F.has("why") else F.why])
		S().plan._done()
		S().plan.clear()
		var red: Dictionary = {"edge": E, "why": "deep", "on": "terrace", "top": E.top}
		var t0 := Time.get_ticks_usec()
		var G: Dictionary = S().plan.offer(red, true)
		ms = maxf(ms, (Time.get_ticks_usec() - t0) / 1000.0)
		none += 1 if G.has("no") else 0
		print("Tool: %s: %s; offered: %s" % [s, row, G.no if G.has("no") else G.shape.go if G.has("shape") else G.look.go if G.has("look") else G.no])
	check(none == 0, "it finds nothing at %d spots; it looks %.0f ms (all in one go) at the most" % [none, ms])


# ---- pictures of a wall of 4.8 m: bare, the green stairs along it, and built
func _do_high() -> void:
	await _terrace_new(3)
	f.set_tool("select")
	_bare(true)
	await _cam(_edge(4.0).top, 60.0, -24.0, 34.0)
	await _shot("high_wall")
	_bare(false)
	await _stairs_tool()
	var q := _on(K_, 3.0)
	await P._in_look(q + Terraces.grad(0, q).normalized() * 0.3, 34.0)
	await _point(3.0, false)
	await _cam(_edge(4.0).top, 60.0, -24.0, 34.0)
	await _shot("high_plan")
	var F := await _built(3.0, "right")
	f.set_tool("select")
	_bare(true)
	await _cam(_edge(5.0).top, 60.0, -24.0, 30.0)
	await _shot("high_front")
	await _cam(_edge(5.0).top, 20.0, -50.0, 34.0)
	await _shot("high_side")
	check(not F.is_empty(), "stairs at the wall of the pictures")


# ---- LEVELS 3 and the houses that are sunk already: a court on the flat at the wall, and a house whose kept floor lies at the road below
func _do_sunk() -> void:
	_quick(true)
	await _town([], false)
	var w := await _wall_there()
	var top := Terraces.top_of(w)
	var tool_: RefCounted = f.gap_tool() if f.has_method("gap_tool") else f.gaps()
	var G: RefCounted = tool_.ground
	for e in [["before the house", -112.0, -96.0], ["at the wall's end", -115.5, -107.0]]:
		var poly := PackedVector2Array()
		for q: Vector2 in [Vector2(-3.0, e[1]), Vector2(0.0, e[1]), Vector2(0.0, e[2]), Vector2(-3.0, e[2])]:
			var c := Terraces.near_on_wall(w, Vector2(48.0, q.y))
			poly.append(c + Vector2(q.x, 0.0))
		var ys := []
		for near: float in [-1.0, float(Terraces.cfg.levels.flat)]:
			var was: float = Terraces.cfg.levels.flat
			Terraces.cfg.levels["flat"] = near
			var g := {"poly": poly, "area": Suits_.size_of(poly), "why": "", "todo": 4, "at": poly[0]}
			G._cut(g)
			ys.append((g.floors as Array).map(func(F): return F.y))
			Terraces.cfg.levels["flat"] = was
		check(ys[1].size() == 1 and absf(ys[1][0] - top) < 0.02, "a court %s lies at %s, the flat at %.2f (before: %s)" % [e[0], ys[1], top, ys[0]])
	var a := Vector2(47.08, -104.62)
	var b := Vector2(46.66, -99.26)
	var h := {"pid": "sunk", "a": a, "b": b, "back": Vector2(-1.0, 0.08).normalized(), "path": -1, "kind": "house", "yaw": 0.0, "m": (a + b) * 0.5, "c": (a + b) * 0.5, "poly": [a, b, Vector2(40.32, -99.76), Vector2(40.74, -105.12)], "floors": 2}
	var kept: Array = f.plots.houses
	f.plots.houses = [h]
	Play.homes[f.house_id(h)] = 1                                  # (a family lives there: such a floor is kept)
	Play.fixed["sunk"] = {"floor": {"a": a, "b": b, "gives": {"floor_y": 2.31, "front_rise": 0.0, "door_at": ""}}}
	f._floors()
	check(absf(float(h.floor_y) - top) < 0.05, "a house that kept its floor at 2.31 is lifted to %.2f" % h.floor_y)
	Play.fixed["sunk"].floor.gives.floor_y = 3.9
	f._floors()
	check(absf(float(h.floor_y) - 3.9) < 0.01, "once only: after that it keeps the floor it has (%.2f)" % h.floor_y)
	Play.fixed.erase("sunk")
	Play.homes.erase(f.house_id(h))
	f.plots.houses = kept
