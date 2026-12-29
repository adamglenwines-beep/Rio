extends "res://tests/qa/own_stairs.gd"
## N5b (28 Dec 2026, Adam: people always take "the shortest suitable trip. This is a rule for all pathfinding"): does everybody? A day goes by; stairs are placed with real clicks at a piazza, a quay, a road
## and a terrace of a saved town (up to --each=3 of each kind, where they shorten the most of the day's ways); then the rest of that day and a whole day, and the way of everybody seen on his way is held
## beside the shortest there is on the walking map, found anew: by the effort the game counts (metres and climb). Lines begin with "Stairs".
##   --play --plotdraw --askplots --qa=res://tests/qa/stairs_walkers.gd --qasave=late [--carts]        (without a window; --carts: the town has two carts and two mules more)
var wrong := 0


var seen := {}                                                 # "who|town:load" -> [who, a, b, its way]


func look_round() -> void:
	for k in f.live_view._rides:
		var R: Dictionary = f.live_view._rides[k]
		if R.has("W"):
			seen["%s|%.3f" % [k, R.left]] = [str(R.ld.who) if R.has("ld") and R.ld.has("who") else "walks back", R.a, R.b, R.W.path]


func trips() -> void:
	for i in f.movers.trips.size():
		var t: Dictionary = f.movers.trips[i]
		var p: PackedVector2Array = t.path
		if str(t.get("why", "")) == "water":                         # (he stands beside the well, his hand over its rim)
			p = p.slice(0, p.size() - 1)
		seen["trip%d" % i] = [str(t.why) if t.has("why") else "seller", p[0], p[-1], p]


func day(part := 1.0) -> void:
	var n := int(480 * part)
	for i in n:
		f._play_tick(float(Coin.cfg.rent.every_seconds) / 480.0)
		if i % 40 == 0:                                            # (the plans and the walkers' ways are made between pictures)
			await frames(2)
		f.live_view._follow(0.1)
		look_round()


func settle() -> void:
	f.finish_steps()
	f.movers.dirty = true
	for i in 400:
		await m.get_tree().process_frame
		if i > 12 and not f.movers.dirty and not f.movers._building:
			break


## How much longer each way of the list is over a flight (its look L): by the walking map as it is, before it stands.
func via(list: Array, L: Dictionary) -> Array:
	var hh: Households = f.walk_map()
	var head: Vector2 = (L.land.at - L.land.out * 0.6) if L.has("land") else L.top - L.way * 0.6
	var foot: Vector2 = L.top + L.way * (float(L.long) + 0.5)
	var up: PackedFloat64Array = hh.tree_from(head, float(L.y))[0]
	var down: PackedFloat64Array = hh.tree_from(foot, float(L.low))[0]
	var w := Households.effort(head, float(L.y), foot, float(L.low))
	var out := []
	for t in list:
		var A: Array = hh.hooks(t[0], hh.y_of(t[0]))
		var B: Array = hh.own_hooks(hh.hooks(t[1], hh.y_of(t[1])), t[1])
		var e := Households.over(hh.tree_from(t[0], hh.y_of(t[0]))[0], B)
		var v := minf(Households.over(up, A) + Households.over(down, B), Households.over(down, A) + Households.over(up, B)) + w
		out.append(v - e if is_finite(e) else INF)               # (below 0: shorter over it)
	return out


func run(m_) -> void:
	m = m_
	f = m.field
	preload("res://scripts/step_works.gd").at_once()           # (ST1: they stand at once here, as before; step by step: step_works.gd)
	P = m.play("play_test")
	MoversView.on = true
	await frames(12)
	m.get_viewport().disable_3d = true
	f.finish_steps()
	for t in Towns.books:
		Towns.book(int(t)).stock["stone"] = 200
	if f.quays().standing().is_empty():
		for pts in [[Vector2(103, 4), Vector2(107, 14), Vector2(106, 25), Vector2(101, 35)], [Vector2(103, -38), Vector2(110.5, -37), Vector2(110.5, -23), Vector2(104, -22)]]:
			f.quays().build(f.quays().look(pts))
		for q in f.services:
			if q.kind == "quay":
				q.erase("site")
				q.erase("laying")
		f.quays_changed()
		f.refresh(false)
	if QA.has("carts"):
		add_carts()
	await settle()
	await day(1.0)
	trips()
	var before := seen.values()
	var ways := {}
	for t in before:
		ways["%s>%s" % [(t[1] as Vector2).round(), (t[2] as Vector2).round()]] = [t[1], t[2]]
	print("Stairs: a day without stairs: %d walks, %d different ways: %s" % [before.size(), ways.size(), str(tally(before))])
	f.stairs().patience_ms = 1000.0
	f.set_tool("logistics")
	await frames(3)
	await P._in_press("Logistics_stairs")
	await frames(3)
	var each := int(QA.arg("each", "3"))
	var made := []                                             # [kind, its look, its mark, how the ways lie to it]
	for kind in ["pad", "quay", "lane", "terrace"]:
		var all := places(kind, 60, 3.0)
		var by := []
		for e in all:
			var v := via(ways.values(), e[2])
			by.append([v.filter(func(x): return x < -0.5).size(), e, v])
		by.sort_custom(func(a, b): return a[0] > b[0])
		print("Stairs: %d places at a %s, so many ways would be shorter over each: %s" % [by.size(), kind, str(by.map(func(b): return b[0]))])
		var pick := []                                            # (not two that do the same)
		for b in by:
			if pick.size() < each and not pick.any(func(o): return (o[1][0] as Vector2).distance_to(b[1][0]) < 8.0):
				pick.append(b)
		for b in pick:
			var L: Dictionary = b[1][2]
			var had: int = f.stairs().Own.made.size()
			await click_at((L.land.at + L.land.out * 0.2) if L.has("land") else L.top + L.way * 0.2)
			if f.stairs().Own.made.size() == had + 1:
				made.append([kind, L, f.stairs().Own.made[-1], b[2]])
			else:
				print("Stairs: a click at a %s built nothing: %s" % [kind, str(f.note)])
	f.stairs().pick(false)
	f.set_tool("select")
	await settle()
	seen = {}
	await day(0.3)
	count(made, ways, "the rest of that day")
	await day(0.5)                                             # (past the next sunrise)
	seen = {}
	await day(1.0)
	trips()
	count(made, ways, "the day after")
	carts()
	print("Stairs: %d wrong" % wrong)
	m.get_tree().quit()


func eff_of(p: PackedVector2Array) -> float:
	var q := Movers._fine(p, 0.5)                                # (every rise counts, however few points the way has)
	return Track.effort_of(q, f.feet().heights(q))


## The shortest way there is, found anew; for a building on a terrace of its own (N26): to the foot of its steps or its level way, and in by that.
func shortest(hh: Households, a: Vector2, b: Vector2, cart: bool) -> PackedVector2Array:
	var ins := []
	for p in [a, b]:
		var W: Dictionary = f._stands_at[p].own_stand.way if f._stands_at.has(p) else {}
		ins.append(PackedVector2Array() if W.is_empty() else PackedVector2Array(W.pts))
	var from: Vector2 = a if ins[0].is_empty() else ins[0][0]
	var to: Vector2 = b if ins[1].is_empty() else ins[1][0]
	var w := Movers.route(hh, from, to, 0.2 if cart else -1.0)
	if not cart:
		w = f.feet().shorter(from, to, w) if w.size() >= 2 else f.feet().across(from, to)
		w = f.feet().round_pans(f.feet().round_terraces(w))
	if not ins[0].is_empty():
		ins[0].reverse()
		w = PackedVector2Array([a]) + ins[0] + w
	if not ins[1].is_empty():
		w = w + ins[1] + PackedVector2Array([b])
	return w


func long(p: PackedVector2Array) -> float:
	var d := 0.0
	for i in p.size() - 1:
		d += p[i].distance_to(p[i + 1])
	return d


func count(made: Array, ways: Dictionary, when: String) -> void:
	print("Stairs: %s, with %d stairs: %d walks: %s" % [when, made.size(), seen.size(), str(tally(seen.values()))])
	var hh: Households = f.walk_map()
	var anew := {}                                             # "from>to" -> [the shortest way found anew, its effort, does it go over stairs of his]
	var F := made.map(func(M): return flight(M[2])).filter(func(x): return not x.is_empty())
	var on_steps := func(p: PackedVector2Array) -> bool: return F.any(func(x): return over(p, x))
	var bad_who := {}
	var over_ := {}
	var more := []
	var cart_steps := 0
	for k in seen:
		var t: Array = seen[k]
		var cart: bool = t[0] == "cart"
		var name := "%s>%s%s" % [t[1], t[2], "#" if cart else ""]
		if not anew.has(name):
			var w := shortest(hh, t[1], t[2], cart)
			anew[name] = [w, eff_of(w), on_steps.call(w)]
		var A: Array = anew[name]
		var e := eff_of(t[3])
		var mine: bool = on_steps.call(t[3])
		if mine:
			over_[t[0]] = int(over_.get(t[0], 0)) + 1
		if cart and mine:
			cart_steps += 1
		more.append(e - float(A[1]))
		if e > float(A[1]) + 3.5 or mine != A[2] and e > float(A[1]) + 0.3:     # (up to there: round the steps at a door, and the same way looked at at other points)
			var W: Array = bad_who.get_or_add(t[0], [0, 0.0, 0, ""])
			W[0] += 1
			W[2] += int(A[2] and not mine)
			if e - float(A[1]) > W[1]:
				W[1] = e - float(A[1])
				W[3] = "%s to %s: %.1f, the shortest %.1f" % [t[1], t[2], e, A[1]]
	more.sort()
	wrong += bad_who.values().reduce(func(a, b): return a + b[0], 0)
	print("Stairs: over his stairs: %s; carts on steps of his: %d" % [str(over_), cart_steps])
	var worst := seen.values().map(func(t): return [eff_of(t[3]) - float(anew["%s>%s%s" % [t[1], t[2], "#" if t[0] == "cart" else ""]][1]), t])
	worst.sort_custom(func(a, b): return a[0] > b[0])
	for w in worst.slice(0, 3) + worst.slice(-2):
		var A: Array = anew["%s>%s%s" % [w[1][1], w[1][2], "#" if w[1][0] == "cart" else ""]]
		var far := 0.0                                             # how far the two ways lie apart at the most
		var where := Vector2.ZERO
		for q in w[1][3]:
			var d := INF
			for i in A[0].size() - 1:
				d = minf(d, Geometry2D.get_closest_point_to_segment(q, A[0][i], A[0][i + 1]).distance_to(q))
			if d > far:
				far = d
				where = q
		print("Stairs:   %.1f: %s %s to %s, %.1f m apart at %s; metres %.1f and %.1f" % [w[0], w[1][0], w[1][1], w[1][2], far, where, long(w[1][3]), long(A[0])])
	print("Stairs: way taken less the shortest, in metres of effort: least %.2f, half %.2f, 9 of 10 %.2f, 99 of 100 %.2f, most %.2f" % [more[0], more[more.size() / 2], more[int(more.size() * 0.9)], more[int(more.size() * 0.99)], more[-1]])
	for w in bad_who:
		print("Stairs WRONG: %s: %d not on the shortest way, %d of those should go over his stairs; the worst by %.1f: %s" % [w, bad_who[w][0], bad_who[w][2], bad_who[w][1], bad_who[w][3]])
	for i in made.size():                                      # what the map without the stairs promised: is it kept?
		var x := flight(made[i][2])
		var v: Array = made[i][3]
		var n := 0
		var kept := 0
		var least := 0.0
		var all := ways.values()
		for q in all.size():
			if v[q] < -0.5:
				n += 1
				var p: PackedVector2Array = f.track_way(all[q][0], all[q][1])
				var ok_: bool = on_steps.call(p)
				kept += int(ok_)
				if not ok_ and v[q] < least:
					least = v[q]
		print("Stairs: at a %s, %d steps%s: %d walks over it; of %d different ways that it makes shorter %d go over stairs of his%s" % [made[i][0], int(x.get("n", 0)), " (landing)" if x.has("land") else "",
			seen.values().filter(func(t): return over(t[3], x)).size() if not x.is_empty() else 0, n, kept, "" if kept == n else "; the most that is missed: %.1f m" % -least])
	general()


## Beside the stairs: ways of the day that are longer than they need be by the same reckoning.
func general() -> void:
	var hh: Households = f.walk_map()
	var n := {"straight over open ground is shorter": [], "there and back are not the same length": [], "a trip of the day's plan is longer than the map's way": []}
	var had := {}
	for k in seen:
		var t: Array = seen[k]
		var name := "%s>%s" % [t[1], t[2]]
		if had.has(name) or t[0] == "cart":
			continue
		had[name] = true
		var p: PackedVector2Array = f.track_way(t[1], t[2])
		var e := eff_of(p)
		var d := eff_of(PackedVector2Array([t[1], t[2]])) + (t[1] as Vector2).distance_to(t[2])
		if d < e - 2.0 and f.feet().dry(t[1], t[2]) and f.feet().clear(t[1], t[2]) and not f.feet().climbs(t[1], t[2]):
			n["straight over open ground is shorter"].append(e - d)
		var back := eff_of(f.track_way(t[2], t[1]))
		if absf(back - e) > 1.0:
			n["there and back are not the same length"].append(absf(back - e))
		if str(k).begins_with("trip") and eff_of(t[3]) > e + 1.5:
			n["a trip of the day's plan is longer than the map's way"].append(eff_of(t[3]) - e)
	for w in n:
		n[w].sort()
		print("Stairs: all ways (%d): %s: %d%s" % [had.size(), w, n[w].size(), "" if n[w].is_empty() else ", half by %.1f, the most by %.1f" % [n[w][n[w].size() / 2], n[w][-1]]])


## A cart is seen on the way that is free of steps, whatever way those on foot take between the same two places: tried with a load from every store house to every stall of its town.
## (Where no cart gets anywhere in this town: once more as if carts could climb steeper lanes, to see that their ways are kept apart.)
func carts(grade := 0.0) -> void:
	var was = Carrying.cfg.cart_grade
	if grade > 0.0:
		Carrying.cfg.cart_grade = grade
		f._land_ways = {}
		f.live_view._paths = {}
		f.live_view._ways = {}
	var n := {"ways": 0, "no way for a cart": 0, "a way of its own": 0, "wrong": 0}
	for tid in LiveFish.towns:
		var T: Dictionary = LiveFish.towns[tid]
		var all: Array = T.plan.places
		for a in all.filter(func(k): return str(k).begins_with("store:")):
			for b in all.filter(func(k): return str(k).begins_with("stall:")):
				var pa = f.live_view.spot_of(a, T)
				var pb = f.live_view.spot_of(b, T)
				var w := Movers.route(f.walk_map(), pa, pb, float(Carrying.cfg.cart_grade))
				if w.size() < 2:
					n["no way for a cart"] += 1
					continue
				n.ways += 1
				n["a way of its own"] += int(absf(eff_of(w) - eff_of(f.track_way(pa, pb))) > 1.0)
				var R: Dictionary = f.live_view._ride({"who": "cart", "from": a, "to": b, "left": 1.0, "arrive": 2.0}, T, false)
				n.wrong += int(absf(eff_of(R.p) - eff_of(w)) > 0.5)
	wrong += n.wrong
	print("Stairs: carts from store house to stall%s: %s" % ["" if grade == 0.0 else ", as if they climbed %.1f" % grade, str(n)])
	Carrying.cfg.cart_grade = was
	if n["a way of its own"] == 0 and grade < 1.0:
		carts(grade + 0.4)


## A flight of his as it stands now.
func flight(mark: Dictionary) -> Dictionary:
	for F in f.stairs().standing():
		if is_same(F.get("own", {}), mark):
			return F
	return {}


func tally(list: Array) -> Dictionary:
	var o := {}
	for t in list:
		o[t[0]] = int(o.get(t[0], 0)) + 1
	return o


## A cart shed and a mule stable for each town, standing at once.
func add_carts() -> void:
	f.set_tool("place")
	for tid in Towns.ids():
		for g in ["stone", "wood", "lime"]:
			Towns.book(int(tid)).stock[g] = 300
		for kind in ["cart_shed", "mule_stable"]:
			for k in 200:
				var q: Vector2 = f.place_spot(kind, (Towns.book(int(tid)).at as Vector2) + Vector2.from_angle(k * 0.7) * (12.0 + k * 0.5))
				if f.place_service(kind, q, false, true) == "":
					print("Stairs: a %s for town %d: %s" % [kind, tid, str(f.place_service(kind, q))])
					break
	for s in f.services:
		s.erase("site")
	f.set_tool("select")
	f.refresh(false)
