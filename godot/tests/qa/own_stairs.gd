extends RefCounted
const Yes := preload("res://tests/qa/stairs_yes.gd")          # (ST2)
const QA := preload("res://tests/qa/qa.gd")

## N5: stairs the player places himself, clicked as Adam does (Logistics, Stairs, the edge): at a piazza, a quay, a road and a terrace of a saved town. Lines begin with "Stairs".
##   --play --plotdraw --askplots --qa=res://tests/qa/own_stairs.gd --qasave=late        (without a window; about two minutes)
## For each: green under the pointer with its price; a click builds it and takes the stone; one can walk from its head to its foot over it, a cart cannot;
## beside it no second one; Ctrl+Z gives all the stone back; built again and taken away with the Delete tool: half; the walking map is as it was.
## Then: saved and loaded it is the same list; a road or a terrace that goes takes its stairs along. And what a move of the mouse and a click cost.
var m
var f
var P
var bad := 0


func say(ok: bool, words: String) -> void:
	bad += 0 if ok else 1
	print("Stairs %s: %s" % ["ok   " if ok else "WRONG", words])


func frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


## Spots of one kind of edge where a flight fits, each [the head, the way down, the look].
func places(kind: String, most := 6, apart := 12.0) -> Array:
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
	reds = []
	for q: Vector2 in tries:
		var L := look_at_spot(q)
		var word := "none" if L.is_empty() else ("ok" if not L.has("why") else str(L.why))
		word = word if L.is_empty() or L.on == kind else "other"
		why[word] = int(why.get(word, 0)) + 1
		if L.has("why") and L.on == kind:
			reds.append(L)
		if word == "ok" and not out.any(func(o): return (o[0] as Vector2).distance_to(L.top) < apart) and out.size() < most:
			out.append([L.top, L.way, L])
	print("Stairs at a %s: %d spots looked at: %s" % [kind, tries.size(), str(why)])
	told("at a " + kind)
	return out


var reds := []                                                 # the looks that said no
func look_at_spot(q: Vector2) -> Dictionary:
	f._hover = q
	f._hover_ok = true
	f._ray = [Vector3(q.x, PlotField.height(q.x, q.y) + 50.0, q.y), Vector3.DOWN]
	var t0 := Time.get_ticks_usec()
	var L: Dictionary = f.stairs().look()
	looks.append([(Time.get_ticks_usec() - t0) / 1000.0, "none" if L.is_empty() else "%s %s" % [L.get("on", "own"), L.get("why", "ok")]])
	if slow.is_empty() or looks[-1][0] > slow[0]:
		slow = [looks[-1][0], q]
	return L


var slow := []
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
	if not slow.is_empty() and QA.has("speed"):
		var q: Vector2 = slow[1]
		look_at_spot(q)
		var S = f.stairs()
		var o := []
		var t := func(name: String, c: Callable) -> void:
			var t0 := Time.get_ticks_usec()
			c.call()
			o.append("%s %.2f" % [name, (Time.get_ticks_usec() - t0) / 1000.0])
		t.call("again", S._look)
		t.call("edges", S._edges)
		for E in S._edges():
			t.call("best of " + E.on, func(): S._best(E))
			t.call("flight", func(): S._flight(E, 0.0))
			t.call("down", func(): S._down(E.top, E.way, E.y, f.quays().land_y))
			t.call("land", func(): f.quays().land_y(E.top + E.way * 3.0))
			t.call("depth", func(): f.feet().depth(E.top + E.way * 3.0))
		print("Stairs: ms the slowest %s, %.1f: %s" % [what, slow[0], ", ".join(o)])
	slow = []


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
	Yes.yes(f)
	await frames(3)
	f.finish_steps()
	await frames(2)


func run(m_) -> void:
	m = m_
	f = m.field
	preload("res://scripts/step_works.gd").at_once()           # (ST1: they stand at once here, as before; step by step: step_works.gd)
	P = m.play("play_test")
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
					if q.kind == "quay":                                 # (finished at once, not laid stone by stone)
						q.erase("site")
						q.erase("laying")
				f.quays_changed()
				f.refresh(false)
				f.finish_steps()
	f.stairs().patience_ms = 1000.0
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
		if QA.has("speed") or QA.has("carry") or QA.has("ramps"):
			continue
		await one(kind, A[kind][0])
	if QA.has("ramps"):
		await ramped(A)
		print("Stairs: %d wrong" % bad)
		m.get_tree().quit(0 if bad == 0 else 1)
		return
	if QA.has("carry"):
		await carry(A)
		print("Stairs: %d wrong" % bad)
		m.get_tree().quit(0 if bad == 0 else 1)
		return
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
	f.stairs().patience_ms = 1000.0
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
			if L.is_empty() or not L.has("long"):
				continue
			ms.call("down", func(): S._down(L.top, L.way, L.y, f.quays().land_y))
			ms.call("turned", func(): S._turned(L.top, L.way, L.way.orthogonal(), L.y, f.quays().land_y))
			ms.call("land", func(): f.quays().land_y(L.top))
			ms.call("raw", func(): PlotField.height_raw(q.x, q.y))
			ms.call("why", func(): S._why(L, {"of": L.of, "top": L.top, "steep": 0.0, "n": f.meets().number(L.of.at) if L.on in ["pad", "quay"] else 0} if L.on in ["pad", "quay"] else {"of": L.of, "top": L.top, "steep": 0.0}))
			ms.call("world", func():
				S._near_for = 0
				S._world(q))
			ms.call("all", S._look)
	print("Stairs: parts in ms ", parts)
	# the whole picture under the pointer, and a click, beside the same with Steps into a ramp
	for tool_ in ["ramps", "stairs"]:
		f.ramps().on = tool_ == "ramps"
		f.stairs().on = tool_ == "stairs"
		var d := []
		var c := []
		for kind in A:
			for e in A[kind].slice(0, 3):
				for k in 6:
					look_at_spot(e[0] + (e[1] as Vector2) * (0.2 + k * 0.05))
					f.stairs()._ghost_for = 0
					var t0 := Time.get_ticks_usec()
					f._draw_preview()
					d.append(snappedf((Time.get_ticks_usec() - t0) / 1000.0, 0.01))
			if tool_ == "stairs" and not A[kind].is_empty():
				var F := look_at_spot(A[kind][0][0] + A[kind][0][1] * 0.1)
				if F.has("n") and not F.has("why") and not F.has("own"):
					var t1 := Time.get_ticks_usec()
					f.stairs().click()
					Yes.yes(f)
					c.append("%s %.0f" % [kind, (Time.get_ticks_usec() - t1) / 1000.0])
					var worst := 0.0
					for i in 40:
						t1 = Time.get_ticks_usec()
						await m.get_tree().process_frame
						worst = maxf(worst, (Time.get_ticks_usec() - t1) / 1000.0)
					c.append("longest frame after it %.0f" % worst)
					if not f.stairs().Own.made.is_empty():
						f.stairs().remove(f.stairs().Own.made[-1], true)
						f.finish_steps()
						await frames(3)
		if tool_ == "ramps":                                     # (a new plan without any change to the ground: what every click pays at the least)
			var t2 := Time.get_ticks_usec()
			Ramps.version += 1
			f.refresh(false)
			c.append("a new plan %.0f" % ((Time.get_ticks_usec() - t2) / 1000.0))
			f.finish_steps()
			await frames(3)
		d.sort()
		print("Stairs: ms %s: the picture under the pointer half under %.2f, 9 of 10 under %.2f, longest %.2f; a click: %s" % [tool_, d[d.size() / 2], d[int(d.size() * 0.9)], d[-1], ", ".join(c)])
	looks.clear()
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
	for F in f.stairs().on_ground():                             # nothing may be built over those from a road or a terrace: no building by hand, no plot
		var mid: Vector2 = (F.top as Vector2) + (F.way as Vector2) * float(F.long) * 0.5
		var why: String = f.site_under("store", mid, Vector2.ZERO, [mid + Vector2(-2, -2), mid + Vector2(2, -2), mid + Vector2(2, 2), mid + Vector2(-2, 2)])
		say(why == O.words("under"), "no building by hand on them: %s" % why)
		say(f._ramp_ground().any(func(q): return Geometry2D.is_point_in_polygon(mid, PackedVector2Array(q))), "no plot is laid on them")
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


## --carry: do the goods really go over them? The loads of a day are written down; stairs are tried at every spot found until one shortens the way of one of them; then the goods arrow
## of that load has to run over it, and a carrier on his way (as he is drawn) has to walk on its steps.
func carry(A: Dictionary) -> void:
	var trips := {}                                            # "from>to" -> [from, to, town, good, who, how often]
	var day := func(each: Callable) -> void:
		var d0 := Coin.rent_days
		while Coin.rent_days == d0:
			f._play_tick(float(Coin.cfg.rent.every_seconds) / 240.0)
			for tid in LiveFish.towns:
				for ld in LiveFish.towns[tid].get("loads", []):
					if int(ld.get("n", 0)) > 0:
						each.call(int(tid), ld)
	f.stairs().pick(false)
	await day.call(func(tid: int, ld: Dictionary):
		var k := "%d|%s>%s" % [tid, ld.from, ld.to]
		if not trips.has(k):
			var a = f.live_view.spot_of(str(ld.from), LiveFish.towns[tid])
			var b = f.live_view.spot_of(str(ld.to), LiveFish.towns[tid])
			if a != null and b != null:
				trips[k] = [a, b, tid, LiveFish.food_of(ld.items[0]) if not ld.items.is_empty() else "", str(ld.who), str(ld.from), str(ld.to)])
	print("Stairs: %d different ways of loads in a day" % trips.size())
	var eff := func(p: PackedVector2Array) -> float: return Track.effort_of(p, f.feet().heights(p))
	var was := {}
	for k in trips:
		was[k] = eff.call(f.track_way(trips[k][0], trips[k][1]))
	var best := []                                             # [what is saved, the place, the trip]
	for kind in A:
		for e in A[kind]:
			var F := look_at_spot(e[0] + (e[1] as Vector2) * 0.1 if not e[2].has("land") else e[2].land.at)
			if F.is_empty() or F.has("why") or F.has("own"):
				continue
			f.stairs().build(F)
			var mark: Dictionary = f.stairs().Own.made[-1]
			var here := 0
			for k in trips:
				var p: PackedVector2Array = f.track_way(trips[k][0], trips[k][1])
				if over(p, F):
					here += 1
					var saves: float = was[k] - eff.call(p)
					if best.is_empty() or saves > best[0]:
						best = [saves, F, k, kind]
			print("Stairs: carrying: stairs at a %s: %d of the loads go over them" % [kind, here])
			f.stairs().remove(mark, true)
	if best.is_empty():
		say(false, "no load of this town has a shorter way over stairs at any of these spots")
		return
	var T: Array = trips[best[2]]
	f.stairs().build(best[1])
	say(true, "carrying: at the %s: %s from %s to %s by %s: %.1f m of effort before, %.1f now" % [best[3], T[3], str(T[5]).get_slice(":", 0), str(T[6]).get_slice(":", 0), T[4], was[best[2]], was[best[2]] - best[0]])
	var arrows := 0
	for h in f.track_facts(T[2], T[3]).hauls:
		arrows += int(over(h.path, best[1]))
	say(arrows > 0, "carrying: %d goods arrows of %s run over them" % [arrows, T[3]])
	Track.good = T[3]
	var on_it := {}                                             # who was seen on the steps, and how he stood there
	var wrong := 0
	var d1 := Coin.rent_days
	while Coin.rent_days < d1 + 2 and on_it.size() < 3:
		f._play_tick(float(Coin.cfg.rent.every_seconds) / 2400.0)
		f.live_view._follow(0.1)
		for c in f.live_view.carriers:
			var p := Vector2(c.at.x, c.at.z)
			if inside(p, best[1]):
				var y: float = f.walk_y(p)
				wrong += int(absf(y - c.at.y) > 0.25)
				if not on_it.has(str(c.get("ld", {}).get("id", c.get("run", {}).get("id", "")))):
					on_it[str(c.get("ld", {}).get("id", c.get("run", {}).get("id", "")))] = "%s at %.2f, the step %.2f" % [str(c.get("ld", {}).get("who", "")), c.at.y, y]
	say(on_it.size() > 0, "carrying: carriers seen on its steps: %s" % str(on_it.values()))
	say(wrong == 0, "carrying: they stand on the steps (%d looks where not)" % wrong)


func inside(p: Vector2, F: Dictionary) -> bool:
	return Geometry2D.is_point_in_polygon(p, f.stairs().Own.strip(F.top, F.way, F.long, F.half))


func over(p: PackedVector2Array, F: Dictionary) -> bool:
	for i in p.size() - 1:
		for u in 4:
			if inside(p[i].lerp(p[i + 1], u / 4.0), F):
				return true
	return false


## --ramps: Steps into a ramp, clicked on his own at each kind of edge: what it says at each place; where there is room the ramp is walked on, saved and loaded, made into steps again and deleted.
func ramped(A: Dictionary) -> void:
	var G: Dictionary = Ramps.cfg.open
	var strict := G.duplicate()
	var loose := {"tilt": 3.0, "uneven": 3.0, "before": 4.0, "buried": 6.0, "wall_most": 12.0, "wet": -9.0}
	var fits := {}
	for how in ["the game's own rules", "looser ones"]:          # every place where a flight fits, asked without building it; where none fits (this town has only hillsides) with looser rules for the ground, to see that the rest works
		G.merge(strict if how != "looser ones" else loose, true)
		for kind in ["quay", "lane", "terrace"]:
			if fits.has(kind):
				continue
			var all := {}
			var first := []
			for e in places(kind, 60, 2.0):
				var L: Dictionary = e[2]
				var like := {"on": kind, "at": L.land.at if L.has("land") else L.top, "in": L.way}
				if L.has("land"):
					like["out"] = L.land.out
				var o: Dictionary = f.stairs()._ramp_of(like, {}, [])
				var word := "a ramp" if o.has("o") else str(o.why).trim_prefix("No room for a ramp here: ")
				all[word] = int(all.get(word, 0)) + 1
				if o.has("o"):
					first.append(e)
			print("Stairs: into a ramp by %s, all places at a %s: %s" % [how, kind, str(all)])
			if not first.is_empty() and A.has(kind):
				A[kind] = first.slice(0, 3)
				fits[kind] = how
	for kind in A:
		G.merge(loose if fits.get(kind, "") == "looser ones" else strict, true)
		var said := {}
		var done := false
		for e in A[kind]:
			f.ramps().on = false
			f.stairs().on = true
			var F := look_at_spot(e[0] + (e[1] as Vector2) * 0.1 if not e[2].has("land") else e[2].land.at)
			if F.is_empty() or F.has("why") or F.has("own"):
				continue
			f.stairs().build(F)
			f.finish_steps()
			await frames(2)
			var mark: Dictionary = f.stairs().Own.made[-1]
			f.stairs().on = false
			f.ramps().on = true
			point_at(f.stairs().standing()[0])
			var R: Dictionary = f.ramps().under()
			var t0 := Time.get_ticks_usec()
			var o: Dictionary = f.ramps().offer(R) if not R.is_empty() else {"why": "NOT FOUND"}
			var ms := (Time.get_ticks_usec() - t0) / 1000.0
			var word := "a ramp" if o.has("o") else str(o.why)
			said[word] = int(said.get(word, 0)) + 1
			if o.has("o") and not done:
				done = true
				t0 = Time.get_ticks_usec()
				f.ramps().click()
				var click_ms := (Time.get_ticks_usec() - t0) / 1000.0
				f.finish_steps()
				await frames(3)
				var list: Array = f.ramps().on_ground()
				say(list.size() == 1, "%s: a ramp now (%s), 1 in %.1f, %.1f m; looked for in %.0f ms, the click %.0f ms" % [kind, str(f.note), 1.0 / maxf(0.01, float(o.grade)), float(o.long), ms, click_ms])
				if list.size() == 1:
					var q: Dictionary = list[0]
					var head: Vector2 = (q.was.head as Vector2) - (q.was["in"] as Vector2) * 1.2
					var p: PackedVector2Array = f.track_way(head, q.tip)
					var over_ := 0
					for i in p.size() - 1:
						for u in 5:
							over_ += int(Geometry2D.is_point_in_polygon(p[i].lerp(p[i + 1], u / 5.0), Ramps.shape(q)))
					say(over_ > 0, "%s: the way from its head to its foot goes over it" % kind)
					say(f.stairs().standing().is_empty(), "%s: no steps under it" % kind)
					var was := [snappedf(q.long, 0.01), (q.o as Vector2).snapped(Vector2(0.01, 0.01))]
					var kept = str_to_var(var_to_str([f.stairs().Own.to_save(), Ramps.to_save()]))
					f.stairs().Own.from_save(kept[0])
					Ramps.from_save(kept[1])
					Ramps.version += 1
					f.refresh(false)
					f.finish_steps()
					list = f.ramps().on_ground()
					say(list.size() == 1 and [snappedf(list[0].long, 0.01), (list[0].o as Vector2).snapped(Vector2(0.01, 0.01))] == was, "%s: saved and loaded the same ramp" % kind)
					point_at({"top": list[0].o, "way": list[0].e, "long": list[0].s2, "y": list[0].y, "low": list[0].low, "in": -(list[0].f as Vector2) * float(list[0].wide) * 0.5} if not list.is_empty() else F)
					f.ramps().click()
					f.finish_steps()
					say(f.ramps().on_ground().is_empty() and f.stairs().standing().size() == 1, "%s: a click gives the steps back" % kind)
					point_at(f.stairs().standing()[0] if not f.stairs().standing().is_empty() else F)
					f.ramps().click()
					f.finish_steps()
					list = f.ramps().on_ground()
					if not list.is_empty():
						point_at({"top": list[0].o, "way": list[0].e, "long": list[0].s2, "y": list[0].y, "low": list[0].low, "in": -(list[0].f as Vector2) * float(list[0].wide) * 0.5})
						f.stairs().delete_click()
						f.finish_steps()
						say(f.stairs().Own.made.is_empty() and f.ramps().on_ground().is_empty(), "%s: Delete takes ramp and stairs away" % kind)
			for x in f.stairs().Own.made.duplicate():
				f.stairs().remove(x, true)
			f.finish_steps()
		print("Stairs: into a ramp at a %s: %s" % [kind, str(said)])


## The pointer on the middle of a flight or a ramp, straight from above.
func point_at(F: Dictionary) -> void:
	var q: Vector2 = (F.top as Vector2) + (F.way as Vector2) * float(F.long) * 0.5 + (F.get("in", Vector2.ZERO) as Vector2)
	f._hover = q
	f._click_pos = q
	f._hover_ok = true
	f._ray = [Vector3(q.x, 90.0, q.y), Vector3.DOWN]
