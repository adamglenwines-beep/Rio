extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## TRADE1: a saved town (--qasave=) with an osteria loses its winemakers (every route of the good too) and buys the good from the trading ship alone. --good=wine --days=14 --order=30 --coin=2000 (its purse at the start).
## Is every crate somewhere, does it come by way of the quay and a store house, do families have it, what do the cards say. With --makers= the makers stay and half of the order is still asked for. --save=<slot> saves in the middle
## with crates under way and goes on from the loaded town. Prints "Trade: ...".
var m
var f
var fails := 0
var good := "wine"
var tid := 0
var _ways := {}
var _best := 0


func ok(yes: bool, what: String) -> void:
	print("Trade: %s %s" % ["ok:  " if yes else "WRONG:", what])
	fails += 0 if yes else 1


func run(main) -> void:
	m = main
	f = m.field
	m.get_viewport().disable_3d = true
	Play.ready()
	Play.cfg["autosave"] = false
	m.sun_follows = false
	await _frames(6)
	good = QA.arg("good", "wine")
	for t in Towns.ids():
		print("Trade: town %d %s: post %s, dock %s, stores %d, purse %d, families %s, level %d" % [int(t), str(Towns.book(t).name), str(f.has_trade_post(int(t))), str(f.docks_by_town().has(t)), f.town_stores(int(t)).size(), int(Towns.book(t).purse), str(f.town_sum.get(t, {}).get("levels", {})), int(Towns.book(t).get("level", 1))])
	tid = int(QA.arg("town", str(Towns.active)))
	var b := Towns.book(tid)
	var sum := GoodsLive.sum_name(good)
	var trade := FirstCause._trade(good)
	if not QA.has("after"):
		for r in Routes.list.duplicate():
			if str(r.good) == sum:
				Routes.remove(int(r.id))
		if not QA.has("makers"):
			for h in f.plots.houses:
				if str(h.get("use", "")) == trade and int(h.get("town", 0)) == tid:
					Uses.choose(f.plots.houses, h, "home")
			f.refresh(false)
		b.purse = int(QA.arg("coin", "2000"))
		var n: int = TradePost.change_import(TradePost.of(b), sum, int(QA.arg("order", "30")) / int(TradePost.cfg.import_step))
		ok(n > 0 and not TradePost.of(b).export.has(sum), "%d %s are asked for each call, and none is sold" % [n, good])
	print("Trade: makers now %d; w.makers %s" % [f.plots.houses.filter(func(h): return str(h.get("use", "")) == trade and int(h.get("town", 0)) == tid).size(), str(f.trade_by[tid].makers.filter(func(x): return str(x.good) == sum))])
	var days := int(QA.arg("days", "14"))
	for d in days:
		_day(d)
		await _frames(1)
	var T: Dictionary = LiveFish.towns[tid]
	print("Trade: ways the crates went: %s" % str(_ways))
	ok(LiveFish.balance(T).ok, "every crate is somewhere: %s" % str(LiveFish.balance(T).get("where", {})).left(200))
	var need := str(Trades.cfg.goods[sum].need)
	var N: Dictionary = f.need_tally([tid], need)
	ok((_sum("ship_in", days) > 0 or QA.has("makers")) and _sum("route_in", days) == 0, "in %d days the ship brought %d (the makers here: %d)" % [days, _sum("ship_in", days), _sum("made", days)])
	ok(_sum("bought", days) > 0 and _best > 0, "families bought %d; today %d want it, %d have it" % [_sum("bought", days), int(N.wanted), int(N.got)])
	var S := Chain.source([tid], Records.day_key(sum), 3)
	print("Trade: the graph says it comes from: %s, %.1f a day" % [S.who, float(S.made)])
	print("Trade: soon on the map: %s" % str(f.lands_soon(tid, good).map(func(x): return [x.n, x.kind])))
	print("Trade: why: %s" % str(WhyGo.need(f, tid, need)))
	print("Trade: last call: %s" % TradePost.words(b.post.last))
	if QA.arg("save") != "":
		ok(SaveGame.save(f, QA.arg("save", "trade_mid")), "saved: %d on the quay, %d loads under way" % [_quay(), T.loads.size()])
	print("Trade: %s" % ("PASS" if fails == 0 else "%d WRONG" % fails))
	m.get_tree().quit(0 if fails == 0 else 1)


func _quay() -> int:
	var n := 0
	for q in BoatsLive.on_quay(LiveFish.towns[tid], good):
		n += int(q.n)
	return n


func _day(d: int) -> void:
	var T: Dictionary = LiveFish.towns[tid]
	var seen := {}
	var most := 0
	for i in 160:
		f._play_tick(float(Coin.cfg.rent.every_seconds) / 160.0)
		T = LiveFish.towns[tid]
		most = maxi(most, _quay())
		for ld in T.loads:
			if not seen.has(ld.id) and str(ld.who) != "shopper":
				seen[ld.id] = true
				for it in ld.items:
					if LiveFish.food_of(it) == good:
						var k := "%s>%s" % [str(ld.from).get_slice(":", 0), str(ld.to).get_slice(":", 0)]
						_ways[k] = int(_ways.get(k, 0)) + int(it[0])
		if QA.arg("save") != "" and d == int(QA.arg("days", "14")) - 1 and _quay() > 0 and T.loads.any(func(ld): return str(ld.from).begins_with("quay:")):
			return
	var N: Dictionary = f.need_tally([tid], str(Trades.cfg.goods[GoodsLive.sum_name(good)].need))
	_best = maxi(_best, int(N.got))
	var P: Dictionary = Towns.book(tid).post
	print("Trade: day %d: ship %d made %d bought %d; quay at most %d, now %d; lying %d; want %d got %d; purse %d rent %d; %s" % [d, _sum("ship_in", 1), _sum("made", 1), _sum("bought", 1), most, _quay(), int(LiveFish.there(T).get(good, 0)), int(N.wanted), int(N.got),
		int(Towns.book(tid).purse), int(Towns.book(tid).last_rent), str(P.last.get("bought", {}))])


func _sum(why: String, days: int) -> int:
	var n := 0
	for v in Records.series([tid], good, why, days).values:
		n += int(v)
	return n


func _frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame
