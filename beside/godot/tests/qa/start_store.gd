extends "res://tests/qa/why_town.gd"
## START1 (30 Dec 2026): how much does the first store help? The same small town played the same way with and without it, day by day: families, wood, stone, coin.
##   godot --headless --path godot -- --play --qa=res://tests/qa/start_store.gd [--store=0] [--way=near|late|far] [--days=30] [--second]
## near: two of the first six homes stand near the woods. late: the first six all stand too far away, the next ones near them. far: none ever does.
## --giveup: the same, but the site is taken away again after a day and a half: no stone, wood or coin may be lost.
## --second: at 10 families a second town is founded by lane on the next spring, near its own woods, and followed for the same number of days.

var way := "near"
var days := 30
var second := false
var giveup := false
var done := {}
var order := {}


func run(m) -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--store=0":
			Founding.cfg().store = {"stone": 0, "wood": 0}
		elif a.begins_with("--way="):
			way = a.trim_prefix("--way=")
		elif a.begins_with("--days="):
			days = int(a.trim_prefix("--days="))
		elif a == "--second":
			second = true
		elif a == "--giveup":
			second = true
			giveup = true
	f = m.field
	for i in 6:
		await m.get_tree().process_frame
	fs = start(m)
	var tag := "%s, store %s" % [way, Founding.store()]
	print("Store: ==== %s; in store at the start: %s, purse %d" % [tag, Towns.book(0).stock, Coin.purse])
	await fs._do(STEPS[0])
	await fs._do(STEPS[1])
	_order(0)
	_approve(0, 6)
	var site = null
	var asked := -1
	var born := -1
	print("Store: day | first: families, wait, wood, stone, coin | second")
	for day in days if not second else 200:
		hours(24.0)
		await _play(0, way != "far")
		if second and site == null and Play.families(0) >= 10 and int(Towns.book(0).purse) >= 60 and int(done.get("0:n", 0)) >= 5:
			await fs._do({"do": "lane", "pts": [[92, 12], [88, 30], [78, 48], [66, 60]]})
			var why: String = await fs._do({"do": "place", "kind": "fountain", "at": [61, 64]})
			if why == "":
				site = f.services[-1]
				fs.towns.append(int(site.town))
				asked = day
				f.refresh()
			if giveup and why == "":
				_give_up(site)
				break
			print("Store: day %d: a second well: '%s' %s" % [day + 1, why, Founding.wants(site.site) if site != null and site.has("site") else ""])
		if site != null and born < 0 and not site.has("site"):
			born = day
			print("Store: day %d: %s is founded, %d days after the well; its stock on that day: %s, purse %d; the first town holds %s" % [day + 1, Towns.book(1).name, day - asked, Towns.book(1).stock, int(Towns.book(1).purse), Towns.book(0).stock])
			_order(1)
			_approve(1, 6)
		if born >= 0:
			await _play(1, true)
		var line := "Store: %3d | %s" % [day + 1, _line(0)]
		if site != null:
			line += " | %s" % (_line(1) if born >= 0 else "building: wants %s; '%s'" % [Founding.list_words(Founding.wants(site.site)), f.note])
		print(line)
		if second and born >= 0 and day - born >= days:
			break
	print("Store: ==== end of %s; done: %s" % [tag, done])
	m.get_tree().quit()


func _give_up(site: Dictionary) -> void:
	hours(33.0)
	var has := func() -> Array:
		var out := [int(Towns.book(0).purse) + (int(site.site.coin) if f.services.has(site) else 0)]
		for g in ["stone", "wood"]:
			var n := int(site.site.get(g, 0)) if f.services.has(site) else 0
			var T: Dictionary = LiveFish.towns[0]
			for k in T.places:
				n += LiveFish.held_food(T, str(k), g)
			for ld in T.loads:
				for b in ld.items:
					n += int(b[0]) if LiveFish.food_of(b) == g else 0
			out.append(n)
		return out
	StockLive.settle(LiveFish.towns[0], Towns.book(0))
	var was: Array = has.call()
	print("Store: a day and a half after the well: the site has %s; on its way %s; coin, stone, wood in all: %s" % [site.site, site.site.get("coming", {}), was])
	print("Store: the question before it goes says: %s" % f._back_words(site))
	var gone: bool = f.remove_service(site.at)
	StockLive.settle(LiveFish.towns[0], Towns.book(0))
	var now: Array = has.call()
	print("Store: given up (%s): %s, coin, stone, wood in all: %s" % [gone, "ok" if gone and now == was else "WRONG", now])


func _line(tid: int) -> String:
	var b := Towns.book(tid)
	return "%2d fam, %d wait, %d free plots, approval %d, wood %d, stone %d, coin %d" % [Play.families(tid), int(Play.waiting_by.get(tid, 0)), int(Play.room_by.get(tid, 0)), int(f.approval_by.get(tid, {}).get("score", 0)), int(b.stock.get("wood", 0)), int(b.stock.get("stone", 0)), int(b.purse)]


## The plots of a town in the order they are approved.
func _order(tid: int) -> void:
	var at: Vector2 = Towns.book(tid).at
	var near := []
	var off := []
	for h in f._usable:
		if str(h.kind) == "annex" or (h.m as Vector2).distance_to(at) > (110.0 if tid == 0 else 60.0) or tid == 1 and (h.m as Vector2).distance_to(Towns.book(0).at) < (h.m as Vector2).distance_to(at):
			continue
		(near if float(PlotField.near_dists(h.m).get("woods", INF)) <= float(Trades.cfg.trades.woodcutter.near_within) else off).append(h.m)
	var by := func(a, b): return (a as Vector2).distance_to(at) < (b as Vector2).distance_to(at)
	near.sort_custom(by)
	off.sort_custom(by)
	var L := []
	if tid == 1 or way == "near":
		L = near.slice(0, 2) + off.slice(0, 4) + near.slice(2) + off.slice(4)
	elif way == "late":
		L = off.slice(0, 6) + near + off.slice(6)
	else:
		L = off
	order[tid] = L
	print("Store: town %d: %d plots near the woods, %d too far away" % [tid, near.size(), off.size()])


func _approve(tid: int, n: int) -> void:
	var L: Array = order[tid]
	f._hover_ok = true
	var r = Play.cfg.approve.radius
	Play.cfg.approve.radius = 0.5
	while n > 0 and not L.is_empty():
		f._hover = L.pop_front()
		f._paint(false)
		n -= 1
	Play.cfg.approve.radius = r
	f.refresh(false)


## One day of a plain player: the next thing he can afford, and six more plots when every home is taken.
func _play(tid: int, wood: bool) -> void:
	f.show_town(tid)
	var at: Vector2 = Towns.book(tid).at
	var a := [at.x, at.y]
	var steps := [{"do": "function", "trade": "fishing"}, {"do": "place", "kind": "fish_stall"}] + ([{"do": "function", "trade": "woodcutter"}] if wood else []) + [{"do": "function", "trade": "quarry"}, {"do": "place", "kind": "wood_store"}, {"do": "function", "trade": "fishing"}, {"do": "place", "kind": "shrine"}] + ([{"do": "function", "trade": "woodcutter"}] if wood else [])
	for i in steps.size():
		var k := "%d:%d" % [tid, i]
		if done.has(k):
			continue
		var s: Dictionary = steps[i].merged({"near": a, "at": a, "town": tid, "keep_plain": 0})
		if s.do == "place" and int(Towns.book(tid).purse) < Coin.cost(s.kind):
			break                                                   # (he saves for it)
		if await fs._do(s) == "":
			done[k] = true
			done["%d:n" % tid] = int(done.get("%d:n" % tid, 0)) + 1
	if int(Play.room_by.get(tid, 0)) == 0:
		_approve(tid, 6)
