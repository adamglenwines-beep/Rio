extends "res://tests/qa/own_stairs.gd"
## N5b (28 Dec 2026, Adam: "people should actually walk on placed stairs"): who goes over the stairs he places. Part of a day goes by; stairs are placed with real clicks at a piazza, a quay, a road and
## a terrace of a saved town (up to --each=3 of each kind: where the most of the day's ways pass near, and one where few do); then a whole day goes by and everybody seen on his way is counted. Lines begin with "Stairs".
##   --play --plotdraw --askplots --qa=res://tests/qa/stairs_walkers.gd --qasave=late        (without a window)
## For each flight: who goes over it, and beside it how many of the day's different ways would be no more than so much longer over it (0, 10, 20, 30 of a hundred).

var seen := {}                                                 # "who|town:load" -> [who, a, b, its way]


func look_round() -> void:
	for k in f.live_view._rides:
		var R: Dictionary = f.live_view._rides[k]
		if R.has("W"):
			seen["%s|%.3f" % [k, R.left]] = [str(R.ld.who) if R.has("ld") and R.ld.has("who") else "walks back", R.a, R.b, R.W.path]


func trips() -> void:
	for i in f.movers.trips.size():
		var t: Dictionary = f.movers.trips[i]
		seen["trip%d" % i] = [str(t.why) if t.has("why") else "seller", t.path[0], t.path[-1], t.path]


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


## How much longer each way of the list is over a flight from head to foot: by the walking map as it is, without the flight.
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
		out.append(v / maxf(e, 0.01) if is_finite(e) else INF)
	return out


func shares(v: Array) -> String:
	return "0: %d, 10: %d, 20: %d, 30: %d" % [v.filter(func(x): return x <= 1.0).size(), v.filter(func(x): return x <= 1.1).size(), v.filter(func(x): return x <= 1.2).size(), v.filter(func(x): return x <= 1.3).size()]


func run(m_) -> void:
	m = m_
	f = m.field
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
		var all := places(kind, 40, 6.0)
		var by := []
		for e in all:
			var v := via(ways.values(), e[2])
			by.append([v.filter(func(x): return x <= 1.2).size(), e, v])
		by.sort_custom(func(a, b): return a[0] > b[0])
		print("Stairs: %d places at a %s, ways within a fifth of each: %s" % [by.size(), kind, str(by.map(func(b): return b[0]))])
		var pick := by.slice(0, each - 1)
		if by.size() >= each:
			pick.append(by[by.size() / 2])
		else:
			pick = by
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
	await day(float(QA.arg("days", "1.0")))
	trips()
	print("Stairs: a day with %d stairs: %d walks: %s" % [made.size(), seen.size(), str(tally(seen.values()))])
	var hh: Households = f.walk_map()
	var used := 0
	var on_any := {}
	for M in made:
		var F: Dictionary = flight(M[2])
		if F.is_empty():
			print("Stairs: at a %s: it is gone" % M[0])
			continue
		var who := {}
		for k in seen:
			if over(seen[k][3], F):
				who[seen[k][0]] = int(who.get(seen[k][0], 0)) + 1
				on_any[k] = true
		used += int(not who.is_empty())
		var foot: Vector2 = F.top + F.way * (float(F.long) + 0.3)
		var net := []
		for q in [[F.top - F.way * 0.5, float(F.y)], [foot, float(F.low)]]:
			var N := {}
			for h in hh.hooks(q[0], q[1]):
				N[hh._net[int(h[0])]] = true
			net.append(N.keys())
		print("Stairs: at a %s, %d steps%s: %d walks over it %s; different ways that are no longer over it by so many of a hundred: %s; joined: %s" % [M[0], int(F.n), " (landing)" if F.has("land") else "",
			who.values().reduce(func(a, b): return a + b, 0), str(who), shares(M[3]), str(net)])
	print("Stairs: %d of %d stairs are walked on; %d of %d walks go over one" % [used, made.size(), on_any.size(), seen.size()])
	m.get_tree().quit()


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
