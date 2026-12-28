extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## O11 step 8: do the screens say what the live count says? On a saved town: --qasave=late --qa=res://tests/qa/carry_screens.gd [--hours=8,12,17] [--out=<dir>: pictures] [--times: how long the open
## screens take]. For every good its marks and arrows; for every building its card; who carries; and asking changes nothing in the town.
var m
var f
var bad := 0
var n := 0


func check(cond: bool, what: String) -> void:
	n += 1
	if not cond:
		bad += 1
		if bad < 40:
			print("CarryScreens: WRONG: ", what)


func run(m_) -> void:
	m = m_
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	for i in 6:
		await m.get_tree().process_frame
	var pace := Growth.speed
	for d in int(QA.arg("days", "1")):                        # (a day first, so that every record is of the live carriers)
		var d0 := Coin.rent_days
		while Coin.rent_days == d0:
			f._play_tick(float(Coin.cfg.rent.every_seconds) / 240.0)
			_placed()
	for h in QA.arg("hours", "8,12,17").split(",", false):
		var guard := 0
		while absf(f.day_hour() - float(h)) > 0.15 and guard < 4000:
			guard += 1
			Growth.speed = pace
			f._play_tick(float(Coin.cfg.rent.every_seconds) / 960.0)
			_placed()
		Growth.speed = "paused"
		for tid in Towns.ids():
			if not CarryNow.town(tid).is_empty():
				_town(tid)
		await _road()
		if QA.arg("out") != "":
			await _pictures(str(h))
	if QA.has("times"):
		await _times()
	check(lost.is_empty(), "on the road and never seen (from > to, by whom: how many): %s" % lost)
	print("CarryScreens: %d checks, %d wrong; %d trips were looked at" % [n, bad, met.size()])
	m.get_tree().quit()


var met := {}                          # every trip there and back that was seen
var lost := {}                         # those among them whose carrier cannot be placed on the map


## Everybody on the road has a place on the map, at every hour of the days that are played (the builders' check looked only at three hours, and passed over whom it could not place).
func _placed() -> void:
	for tid in LiveFish.towns:
		var T: Dictionary = LiveFish.towns[tid]
		for ld in T.loads + T.get("returns", []):
			var id := "%d:%s:%s:%s:%.3f" % [tid, str(ld.get("id", "")), str(ld.get("carrier", "")), str(ld.to), float(ld.left)]
			if met.has(id):
				continue
			met[id] = true
			if f.live_view.spot_of(str(ld.from), T) == null or f.live_view.spot_of(str(ld.to), T) == null or f.live_spot(str(ld.from), T) == null or f.live_spot(str(ld.to), T) == null:
				var k := "%s > %s, %s" % [str(ld.from).get_slice(":", 0), str(ld.to).get_slice(":", 0), str(ld.who)]
				lost[k] = int(lost.get(k, 0)) + 1


## The figures in the picture: one for everybody on the road, and with a good on the map the numbers over them add up to what is on the road of it.
func _road() -> void:
	var was := Track.good
	var out := 0
	var by := {}
	var hour: float = f.live_hour()
	for tid in LiveFish.towns:
		var T: Dictionary = LiveFish.towns[tid]
		var rounds := {}                                         # O6: a round has a load for each stop, but one carrier
		for ld in T.loads:
			if ld.has("round"):
				rounds[int(ld.round)] = int(rounds.get(int(ld.round), 0)) + 1
		out += T.loads.size() - rounds.values().reduce(func(a, n): return a + n - 1, 0) + T.get("returns", []).filter(func(r): return float(r.left) <= hour and float(r.arrive) > hour).size()
		for ld in T.loads:
			for b in (ld.get("items", []) if str(ld.who) != "shopper" else []):
				by[LiveFish.food_of(b)] = int(by.get(LiveFish.food_of(b), 0)) + int(b[0])
	for i in 40:                                              # (new ways are found a few in each picture)
		await m.get_tree().process_frame
	check(f.live_view.carriers.size() == out, "%d figures walk, %d are on the road" % [f.live_view.carriers.size(), out])
	for g in by:
		Track.good = g
		Track.version += 1
		f.live_view._follow(0.0)
		var said := 0
		for q in f.live_view.last:
			said += int(q.n) if str(q.who) != "landing" else 0
		check(said == int(by[g]), "%s: %d on the road, the numbers over the carriers say %d" % [g, by[g], said])
	print("CarryScreens: at %.1f h %d are on the road; of each good: %s" % [hour, out, by])
	Track.good = was
	Track.version += 1


func _town(tid: int) -> void:
	var T := CarryNow.town(tid)
	var was := hash(var_to_str(T))
	var keys := {}
	var arrows := 0
	var carts := 0
	var own_ways := 0
	var goods := {}                                            # what there is, from the crates themselves: not from the list the screens ask (which had no stone and no timber)
	for g in CarryNow.goods() + ["stone", "wood", "clay", "tiles", "lime", "flour", "salt", "grain"]:
		goods[g] = true
	for k in T.places:
		for b in T.places[k]:
			goods[LiveFish.food_of(b)] = true
	for g in goods:
		var F: Dictionary = f.track_facts(tid, g)
		var lies := 0
		for k in T.places:
			if not str(k).begins_with("home:"):
				lies += LiveFish.held_food(T, str(k), g)
		var shown := 0
		for s in F.stores:
			shown += int(s.n)
		for s in F.stalls:
			shown += int(s.stock)
		check(shown == lies, "town %d, %s: the marks show %d, there lie %d" % [tid, g, shown, lies])
		var spots := {}
		for s in F.stores:
			check(not spots.has(s.at), "%s: two numbers on one spot %s" % [g, s.at])
			spots[s.at] = true
		for h in F.hauls:
			arrows += 1
			check(str(h.get("key", "")) != "", "%s: a line without a name: %s" % [g, str(h).left(120)])
			var k := "%s|%s" % [h.key, g]
			check(not keys.has(k), "%s: two lines with one name: %s" % [g, h.key])
			keys[k] = true
		# what is on the road now has its line
		for ld in T.loads:
			if str(ld.who) == "shopper" or int(ld.n) <= 0 or not ld.items.any(func(b): return LiveFish.food_of(b) == g):
				continue
			var a = f.live_spot(str(ld.from), T)
			var b = f.live_spot(str(ld.to), T)
			if a == null or b == null:
				continue
			var kk := "%s>%s" % [CarryNow.by_spot(str(ld.from), a), CarryNow.by_spot(str(ld.to), b)]
			if str(ld.who) == "cart":                            # a cart's line goes the way the cart goes
				carts += 1
				var ln: Array = F.hauls.filter(func(h): return str(h.get("key", "")).trim_suffix("#cart") == kk and h.path == f.cart_way(a, b))
				check(not ln.is_empty() and int(ln[0].now) >= int(ld.n), "%s: a cart goes from %s to %s and no line lies on its way" % [g, ld.from, ld.to])
				own_ways += 1 if f.cart_way(a, b) != f.track_way(a, b) else 0
				continue
			check(keys.has("%s|%s" % [kk, g]), "%s: somebody carries it from %s to %s and no arrow says so" % [g, ld.from, ld.to])
	if carts > 0:
		print("CarryScreens: %d carts on the road, %d of them on a way of their own" % [carts, own_ways])
	# the cards
	var cards := 0
	var seen := {}
	for i in f.services.size():
		var s: Dictionary = f.services[i]
		if int(s.get("town", 0)) != tid:
			continue
		var c := CarryNow.card(tid, s.at, i)
		cards += 1
		for p in c.places:
			seen[p] = int(seen.get(p, 0)) + 1
	for h in f.plots.houses:
		if int(h.get("town", 0)) == tid and h.has("pid"):
			var c := CarryNow.card(tid, h.m, -1, f.house_id(h))
			cards += 1
			for p in c.places:
				seen[p] = int(seen.get(p, 0)) + 1
	var lost := []
	for k in T.places:
		if LiveFish.held(T, str(k)) > 0 and not seen.has(str(k)) and not str(k).begins_with("home:"):
			lost.append(str(k).get_slice(":", 0))
	print("CarryScreens: town %d at %.1f h: %d lines, %d cards; goods that lie where no card shows them: %s" % [tid, f.live_hour(), arrows, cards, str(lost)])
	var C := CarryNow.carriers(T, f.town_mules(tid))
	var by := {}
	for ld in T.loads:
		by[CarryNow.kind_of(str(ld.carrier))] = int(by.get(CarryNow.kind_of(str(ld.carrier)), 0)) + 1
	print("CarryScreens:   carriers [out, all] %s, loads on the road by kind %s; waiting %s" % [C, by, _why(CarryNow.waits_of(tid))])
	for k in CarryNow.KINDS:
		check(int(C[k][0]) >= mini(int(C[k][1]), int(by.get(k, 0))), "%s: %d on the road, %d said to be out" % [k, int(by.get(k, 0)), int(C[k][0])])
	print("CarryScreens:   the last day: ", str(CarryNow.record(T, f.town_mules(tid))).left(400))
	check(was == hash(var_to_str(T)), "asking changed something in town %d" % tid)


func _why(list: Array) -> Dictionary:
	var out := {}
	for w in list:
		out[w.why] = int(out.get(w.why, 0)) + int(w.n)
	return out


## The cards of one building of each kind, a home of each trade, a building site; the map with a good; the production screen.
func _pictures(h: String) -> void:
	var tid: int = Towns.active
	var T := CarryNow.town(tid)
	var kinds := {}
	for s in f.services:
		var k := str(s.kind) + ("_site" if s.has("site") else "")
		if int(s.get("town", 0)) != tid or str(s.kind) in ["well", "shrine", "piazzetta", "bench"]:
			continue
		var c := CarryNow.card(tid, s.at, f.services.find(s))
		var score: int = (c.here as Dictionary).size() * 2 + (c.coming as Dictionary).size() * 3 + (c.waits as Array).size()
		if not kinds.has(k) or score > int(kinds[k][0]):
			kinds[k] = [score, s]
	m.get_viewport().disable_3d = true                       # (cards need no town behind them: ten times as quick)
	for k in kinds:
		f._fill_service_popup(kinds[k][1])
		f.picker.visible = true
		await _snap("%s_card_%s" % [h, k])
	f.close_picker()
	var uses := {}
	for q in f.plots.houses:
		if int(q.get("town", 0)) == tid and q.has("pid"):
			var c := CarryNow.card(tid, q.m, -1, f.house_id(q))
			var score: int = (c.here as Dictionary).size() * 2 + (c.coming as Dictionary).size() * 3 + (c.waits as Array).size()
			var k := str(q.get("use", "home")) + ("_works" if BuildingWorks.list.has(f.house_id(q)) else "")
			if score > 0 and (not uses.has(k) or score > int(uses[k][0])):
				uses[k] = [score, q]
	for k in uses:
		f.picked = uses[k][1].m
		f._fill_picker()
		f.picker.visible = true
		(f.picker_box.get_node("HomeCard") as HomeCard).open_side("work", true)   # UI3: what lies there and what is coming stands in the box of the work
		await _snap("%s_house_%s" % [h, k])
	f.close_picker()
	m.get_viewport().disable_3d = false
	for g in QA.arg("map", "stone,pottery").split(",", false):
		Track.good = g
		f.track_view.look_now()
		var o: Vector2 = Towns.book(tid).at
		var v := QA.arg("view", "%f,%f,35,-52,110" % [o.x, o.y]).split(",")
		QA.look(m, Vector3(float(v[0]), f.height(float(v[0]), float(v[1])), float(v[1])), float(v[2]), float(v[3]), float(v[4]))
		await _snap("%s_map_%s" % [h, g], 14)
	Track.good = ""
	m.get_viewport().disable_3d = true
	for g in QA.arg("graph", "stone,fish").split(",", false):
		f.game_ui.production.open(g)
		await _snap("%s_graph_%s" % [h, g], 20)
	f.game_ui.production.visible = false
	m.get_viewport().disable_3d = false
	print("CarryScreens: words of who carries: ", " | ".join(_lines(tid)))


## The first line of every carrier's tip, each kind once.
func _lines(tid: int) -> PackedStringArray:
	var out := PackedStringArray()
	var kinds := {}
	for ld in CarryNow.town(tid).loads:
		var L: PackedStringArray = f.carrier_lines({"tid": tid, "ld": ld, "carrier": ld.carrier, "who": ld.who, "back": false, "at": Vector3.ZERO})
		var k := "%s %s" % [L[0], str(ld.from).get_slice(":", 0)]
		if not kinds.has(k):
			kinds[k] = true
			out.append(" / ".join(L))
	return out


func _snap(name: String, frames := 12) -> void:
	print("CarryScreens: picture ", name)
	for i in frames:
		await m.get_tree().process_frame
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [QA.arg("out"), name], 0.9)


## What the open screens cost in a late town: the marks and lines of each good, the top bar, a card's look.
func _times() -> void:
	var tid: int = Towns.active
	var t := {}
	for r in 5:
		for g in ["fish", "stone", "wood", "fuel", "pottery"]:
			CarryNow.forget()
			var t0 := Time.get_ticks_usec()
			f.track_facts(tid, g)
			t["marks " + g] = minf(float(t.get("marks " + g, INF)), (Time.get_ticks_usec() - t0) / 1000.0)
		CarryNow.forget()
		var t1 := Time.get_ticks_usec()
		f.bar_facts(tid)
		t["bar"] = minf(float(t.get("bar", INF)), (Time.get_ticks_usec() - t1) / 1000.0)
		t1 = Time.get_ticks_usec()
		f.moving_ends()
		t["moving"] = minf(float(t.get("moving", INF)), (Time.get_ticks_usec() - t1) / 1000.0)
	print("CarryScreens: ms: ", str(t))
	await m.get_tree().process_frame
