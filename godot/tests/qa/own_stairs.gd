extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## N5: stairs the player places himself, clicked as Adam does (Logistics, Stairs, the edge): at a piazza, a quay, a road and a terrace of a saved town. Lines begin with "Stairs".
##   --play --plotdraw --askplots --qa=res://tests/qa/own_stairs.gd --qasave=late        (without a window; about two minutes)
## For each: green under the pointer with its price; a click builds it and takes the stone; one can walk from its head to its foot over it, a cart cannot;
## beside it no second one; Ctrl+Z gives all the stone back; built again and taken away with the Delete tool: half; the walking map is as it was.
## Then: saved and loaded it is the same list; a road or a terrace that goes takes its stairs along. And what a move of the mouse and a click cost.
## --shots=<dir>: pictures of the ghost and of what is built.
var m
var f
var P
var bad := 0
var shots := ""


func say(ok: bool, words: String) -> void:
	bad += 0 if ok else 1
	print("Stairs %s: %s" % ["ok   " if ok else "WRONG", words])


func frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


## Spots of one kind of edge where a flight fits, each [the head, the way down, the look].
func places(kind: String, most := 6) -> Array:
	var out := []
	var tries := []
	match kind:
		"pad", "quay":
			var A = f.meets()
			for n in A.surf.size():
				if A.surf[n].has("firm") and (A.surf[n].k == "piazza") == (kind == "pad"):
					var ring: PackedVector2Array = A.surf[n].ring
					for i in ring.size():
						var a := ring[i]
						var b := ring[(i + 1) % ring.size()]
						var t := (b - a).normalized()
						for k in maxi(1, int(a.distance_to(b) / 0.8)):
							tries.append(a.lerp(b, (k + 0.5) / maxi(1, int(a.distance_to(b) / 0.8))) + Vector2(t.y, -t.x) * 0.3)
		"lane":
			for li in f.plots.lines.size():
				var L: Dictionary = f.plots.lines[li]
				for i in range(2, L.pts.size() - 2, 3):
					for sd in [-1.0, 1.0]:
						tries.append(L.pts[i] + L.nrm[i] * sd * (f.plots.half_w + 0.3))
		"terrace":
			for w in Terraces.walls:
				for i in range(4, w.line.size() - 4, 4):
					tries.append(w.line[i])
	var why := {}
	for q: Vector2 in tries:
		var L := look_at_spot(q)
		var word := "none" if L.is_empty() else ("ok" if not L.has("why") else str(L.why))
		word = word if L.is_empty() or L.on == kind else "other"
		why[word] = int(why.get(word, 0)) + 1
		if word == "ok" and not out.any(func(o): return (o[0] as Vector2).distance_to(L.top) < 12.0) and out.size() < most:
			out.append([L.top, L.way, L])
	print("Stairs at a %s: %d spots looked at: %s" % [kind, tries.size(), str(why)])
	told("at a " + kind)
	return out


func look_at_spot(q: Vector2) -> Dictionary:
	f._hover = q
	f._hover_ok = true
	f._ray = [Vector3(q.x, PlotField.height(q.x, q.y) + 50.0, q.y), Vector3.DOWN]
	var t0 := Time.get_ticks_usec()
	var L: Dictionary = f.stairs().look()
	looks.append([(Time.get_ticks_usec() - t0) / 1000.0, "none" if L.is_empty() else "%s %s" % [L.get("on", "own"), L.get("why", "ok")]])
	return L


var looks := []
## The looks since the last asking: how long they took, by what they found.
func told(what: String) -> void:
	var by := {}
	for l in looks:
		by[l[1]] = by.get(l[1], []) + [l[0]]
	for k in by:
		var a: Array = by[k]
		a.sort()
		print("Stairs: ms %s, %s: %d looks, half under %.2f, 9 of 10 under %.2f, longest %.2f" % [what, k, a.size(), a[a.size() / 2], a[int(a.size() * 0.9)], a[-1]])
	looks.clear()


func stone() -> int:
	return int(Towns.book(town).stock.get("stone", 0))


var town := 0
var made_quay := false
## How far it is on foot from one spot to another by the walking map: metres of effort.
func way(a: Vector2, b: Vector2) -> float:
	f.walk_map()
	var p: PackedVector2Array = f.track_way(a, b)
	var d := 0.0
	for i in p.size() - 1:
		d += p[i].distance_to(p[i + 1])
	return d


func click_at(q: Vector2, y := NAN) -> void:
	await P._in_look(q, 30.0)
	await P._in_click(P._in_at(q))
	await frames(3)
	f.finish_steps()
	await frames(2)


func run(m_) -> void:
	m = m_
	f = m.field
	P = m.play("play_test")
	shots = QA.arg("shots")
	await frames(12)
	m.get_viewport().disable_3d = true
	f.finish_steps()
	await frames(6)
	for t in Towns.books:
		Towns.book(int(t)).stock["stone"] = 60
	if f.quays().standing().is_empty():                          # (a town without a quay gets one)
		for pts in [[Vector2(103, 4), Vector2(107, 14), Vector2(106, 25), Vector2(101, 35)], [Vector2(103, -38), Vector2(110.5, -37), Vector2(110.5, -23), Vector2(104, -22)]]:
			var Q: Dictionary = f.quays().look(pts)
			var why: String = f.quays().build(Q)
			print("Stairs: a quay for the check: ", why)
			if why == "":
				made_quay = true
				for q in f.services:
					if q.kind == "quay" and q.has("site"):
						q.erase("site")
				f.quays_changed()
				f.refresh(false)
				f.finish_steps()
	f.set_tool("logistics")
	await frames(3)
	if not await P._in_press("Logistics_stairs"):
		say(false, "the button is not on the screen")
	await frames(3)
	say(f.stairs().on and not f.ramps().on, "the button Stairs is picked")
	var A := {}
	for kind in ["pad", "quay", "lane", "terrace"]:
		A[kind] = places(kind)
		if A[kind].is_empty():
			say(false, "no place at any %s" % kind)
			continue
		if QA.has("speed"):
			continue
		await one(kind, A[kind][0])
	await times(A)
	if not QA.has("speed"):
		await rest(A)
	print("Stairs: %d wrong" % bad)
	m.get_tree().quit(0 if bad == 0 else 1)


func one(kind: String, e: Array) -> void:
	var L: Dictionary = e[2]
	town = int(L.town)
	var head: Vector2 = e[0] - (e[1] as Vector2) * 0.6
	var foot: Vector2 = e[0] + (e[1] as Vector2) * (float(L.long) + 0.3)
	var far := way(head, foot)
	var had := stone()
	var mark: int = f._walk_marks()
	var out: Vector2 = L.land.out if L.has("land") else e[1]
	e[0] = L.land.at if L.has("land") else e[0]
	var spot: Vector2 = e[0] + out * 0.2
	if L.has("land"):
		head = e[0] - out * 0.6
		foot = (L.top as Vector2) + (L.way as Vector2) * (float(L.long) + 0.3)
	await click_at(spot)
	var made: Array = f.stairs().Own.made
	say(made.size() == 1 and made[0].on == kind, "%s: a click at the edge builds a flight (%s)" % [kind, str(f.note)])
	if made.is_empty():
		print("Stairs: the pointer lies at %s, asked for %s: %s" % [f._hover, spot, str(f.stairs()._look()).left(400)])
		return
	say(stone() == had - int(L.stone) or HarbourSite.on() and stone() <= had, "%s: %d steps for %d stone, %d before, %d now" % [kind, L.n, L.stone, had, stone()])
	var near := way(head, foot)
	var over := 0
	var q0: PackedVector2Array = f.track_way(head, foot)
	for k in q0.size() - 1:
		for u in 5:
			over += int(Geometry2D.is_point_in_polygon(q0[k].lerp(q0[k + 1], u / 5.0), f.stairs().Own.strip(L.top, L.way, L.long, L.half)))
	say(over > 0 and near < float(L.long) + 6.5, "%s: the way from its head to its foot goes over it: %.1f m (%.1f before)" % [kind, near, far])
	var y0: float = f.walk_y((L.top as Vector2) + (e[1] as Vector2) * 0.1)
	var y1: float = f.walk_y((L.top as Vector2) + (e[1] as Vector2) * float(L.long) * 0.5)
	say(y0 > y1 + 0.1 and y1 > PlotField.height(foot.x, foot.y) + 0.05, "%s: people walk on its steps (%.2f, half way %.2f, the foot %.2f)" % [kind, y0, y1, f.walk_y(foot)])
	var again: Dictionary = look_at_spot(spot + out.orthogonal() * 1.6 - out * 0.1)
	say(again.is_empty() or again.has("own") or again.has("why") or not f.stairs().Own.meet(f.stairs().Own.strip(L.top, L.way, L.long, L.half), f.stairs().Own.strip(again.top, again.way, again.long, again.half)), "%s: none in or against it: %s" % [kind, f.stairs().say(again)])
	var hh: Array = f._hh_lanes()
	var mule: int = f.stairs().standing().size()
	say(mule == 1 and not hh.any(func(l): return l.has("steps") and bool(l.cart)), "%s: no cart and no mule goes up it" % kind)
	f.stairs().last = [made[0]]
	await m.play("drawn_plots")._pd_keyc(KEY_Z, true)
	await frames(3)
	f.finish_steps()
	say(made.is_empty() and stone() >= had - 1, "%s: Ctrl+Z takes it back, stone %d" % [kind, stone()])
	had = stone()
	await click_at(spot)
	f.set_tool("delete")
	await frames(2)
	L = f.stairs().standing()[0]                               # (the one that stands: a click reads the edge at its own height, so it may be another spot than places() gave)
	var mid: Vector2 = (L.top as Vector2) + (L.way as Vector2) * float(L.long) * 0.5
	await P._in_look(mid, 30.0)
	await P._in_click(m.get_viewport().get_camera_3d().unproject_position(Vector3(mid.x, (float(L.y) + float(L.low)) * 0.5, mid.y)))
	await frames(3)
	f.finish_steps()
	if not f.stairs().Own.made.is_empty():
		var F0: Dictionary = f.stairs().standing()[0]
		print("Stairs: pointer %s, on its foot %s, head %s, flight %s way %s long %.2f, y %.2f to %.2f, tool %s ok %s" % [f._hover, f.stairs()._on_y(F0.low), f.stairs()._on_y(F0.y), F0.top, F0.way, F0.long, F0.y, F0.low, f.tool, f._hover_ok])
	say(f.stairs().Own.made.is_empty(), "%s: the Delete tool takes it away (%s), stone %d of %d" % [kind, str(f.note), stone(), had])
	f.set_tool("logistics")
	await frames(2)
	f.ramps().on = false
	f.stairs().pick(true)
	f.stairs().Own.made.clear()


## What a move of the mouse and a click cost.
func times(A: Dictionary) -> void:
	var T := []
	for kind in A:
		for e in A[kind]:
			for k in 12:
				var q: Vector2 = e[0] + (e[1] as Vector2) * 0.2 + (e[1] as Vector2).orthogonal() * (k - 6) * 0.35
				var t0 := Time.get_ticks_usec()
				look_at_spot(q)
				T.append((Time.get_ticks_usec() - t0) / 1000.0)
	var parts := {}
	var ms := func(k: String, c: Callable) -> void:
		var t0 := Time.get_ticks_usec()
		for i in 20:
			c.call()
		parts[k] = parts.get(k, []) + [snappedf((Time.get_ticks_usec() - t0) / 20000.0, 0.01)]
	for kind in A:
		for e in A[kind].slice(0, 2):
			var q: Vector2 = e[0] + (e[1] as Vector2) * 0.2
			var L := look_at_spot(q)
			var S = f.stairs()
			ms.call("town", func(): f.owner_town(q, true))
			ms.call("edges", S._edges)
			ms.call("under", S.under)
			ms.call("terrace edges", func(): S._terrace_edges(q, 2.6))
			ms.call("lane edges", func(): S._lane_edges(q, 1.6))
			ms.call("why", func(): S._why(L, {"of": L.of, "steep": 0.0, "n": f.meets().number(L.of.at) if L.on in ["pad", "quay"] else 0} if L.on in ["pad", "quay"] else {"of": L.of, "steep": 0.0}))
			ms.call("world", func():
				S._near_for = 0
				S._world(q))
			ms.call("all", S._look)
	print("Stairs: parts in ms ", parts)
	T.sort()
	if T.size() > 0:
		print("Stairs: a look under the pointer: %d of them, half under %.2f ms, 9 of 10 under %.2f, the longest %.2f ms" % [T.size(), T[T.size() / 2], T[int(T.size() * 0.9)], T[-1]])


## Saved and loaded; and what goes when its ground goes.
func rest(A: Dictionary) -> void:
	var O = f.stairs().Own
	for kind in A:
		if not A[kind].is_empty():
			f.stairs().build(look_at_spot(A[kind][0][0] + A[kind][0][1] * (0.2 if kind != "terrace" else 0.0)))
			f.finish_steps()
			await frames(2)
	var n: int = O.made.size()
	say(n == A.values().filter(func(a): return not a.is_empty()).size(), "%d flights stand" % n)
	var was := str(O.made)
	var kept = str_to_var(var_to_str(O.to_save()))
	O.from_save(kept)
	say(str(O.made).length() > 10 and O.made.size() == n and (O.made[0].at as Vector2).is_equal_approx(str_to_var(var_to_str(O.made[0].at))), "saved and loaded: %d of them" % O.made.size())
	f.refresh(false)
	f.finish_steps()
	say(O.made.size() == n and f.stairs().standing().size() == n, "after a new plan all %d stand, seen %d" % [O.made.size(), f.stairs().standing().size()])
	for r in O.made:
		if r.on == "terrace":
			var w := Terraces.walls.filter(func(x): return Own_near(x, r.at))
			if not w.is_empty():
				Terraces.remove(w[0].id)
	for r in O.made.duplicate():
		if r.on == "lane":
			f.plots.paths.remove_at(f.plots.paths.find(f.plots.paths[int(f.plots.nearest_sample(r.at - r["in"])[0])]))
	f.refresh()
	f.finish_steps()
	say(not O.made.any(func(r): return r.on in ["lane", "terrace"]), "their road and their terrace gone, they are gone: %s" % str(O.made.map(func(r): return r.on)))


func Own_near(w: Dictionary, p: Vector2) -> bool:
	for q in w.line:
		if (q as Vector2).distance_to(p) < 1.5:
			return true
	return false
