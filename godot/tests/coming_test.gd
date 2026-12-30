extends SceneTree
## COMING1: what is coming, and in how many sunrises: the ship, the feast, the tuna, a boat home from exploring; the nearest first and four at the most; it changes nothing.
##   godot --headless --path godot --script res://tests/coming_test.gd

var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


## A field with only what Coming asks of it.
class Town extends RefCounted:
	var services := []
	var trade := {}
	var trade_by := {}
	var _trade_ships := {}
	var boats_node: Node3D = null
	var phase := 0.1
	func has_trade_post(tid: int) -> bool:
		return services.any(func(s): return str(s.kind) == "trade_post" and int(s.get("town", 0)) == tid and not s.has("site"))
	func day_phase() -> float:
		return phase


func _initialize() -> void:
	Coming.ready()
	Feast.ready()
	TunaRun.ready()
	TradePost.ready()
	RealCarry.ready()
	Coin.ready()
	SeaSpeed.ready()
	Feast.cfg.on = true
	Feast.cfg.every_evening = false
	RealCarry.on = true
	TunaRun.mode = "year"
	Trades.fleet_off = false
	var per := int(RealCarry.cfg.seasons.per_season)
	ok(Coming.year() == 4 * per, "a year is %d sunrises" % Coming.year())

	# the ship: against its own rule, day by day
	var every := int(TradePost.cfg.ship.every_days)
	for days in every:
		var n := Coming.ship_in(days, 0.05)
		ok(n == every - 1 - days, "ship, %d days after its last call: in %d" % [days, n])
	ok(Coming.ship_in(every - 1, float(TradePost.cfg.ship.sail.out_from)) == 0, "it still lies here: today")
	ok(Coming.ship_in(every - 1, float(TradePost.cfg.ship.sail.out_to)) == every, "it has sailed: the next one counts")
	ok(Coming.ship_in(every + 3, 0.05) == 0, "never less than none")

	# the feast and the tuna: against the week each really falls in, for two years
	for today in range(0, 2 * Coming.year() + 1):
		var d := maxi(1, today)
		var n := Coming.feast_in(today, 0.0)
		ok(n >= 0 and Feast.is_week(d + n), "day %d: the feast is on day %d" % [today, d + n])
		for k in n:
			ok(not Feast.is_week(d + k), "day %d: and not before that" % today)
		var t := Coming.tuna_in(today)
		if TunaRun.each(d) > 0:
			ok(t == -1, "day %d: the tuna are here, so they are not coming" % today)
		else:
			ok(t > 0 and TunaRun.each(d + t) > 0 and TunaRun.each(d + t - 1) == 0, "day %d: the tuna come in %d" % [today, t])
	var eve := per + int(Feast.cfg.week)                        # (the picture he chose: summer, week 3)
	ok(Coming.feast_in(eve, 100.0) == 0 and Coming.tuna_in(eve) == 11, "summer, week 3: the feast this evening, the tuna in 11")
	ok(Coming.feast_in(eve, Feast.bell() + float(Feast.cfg.times.last) + 1.0) == Coming.year(), "the last light is out: next year's")
	Feast.cfg.on = false
	TunaRun.mode = "off"
	ok(Coming.feast_in(eve, 0.0) == -1 and Coming.tuna_in(eve) == -1, "switched off: neither comes")
	Feast.cfg.on = true
	TunaRun.mode = "year"

	# a boat home from exploring
	Chart.ready()
	Chart.on = true
	Chart.reset("capraia")
	ok(Coming.next_home().is_empty(), "nobody is away")
	var way := PackedVector2Array([Vector2.ZERO, Vector2(400, 0)])
	var far := Chart.send(0, "giannutri", "gozzo", GameClock.day(), way[0], way[1], way)
	var near := Chart.send(0, "palmaria", "gozzo", 30.0, way[0], way[1], way)
	Chart.send(0, "", "gozzo", 1.0, way[0], way[1], way)
	ok(Coming.next_home() == near, "the one that is home first; not a route's boat called home")
	ok(Coming.home_in(near, 0.0) == 0, "home today")
	ok(Coming.home_in(near, GameClock.day() - 10.0) == 1, "sent late in the day: home after the next sunrise")
	ok(Coming.home_in(far, 0.0) == 2, "two days and a turn away: in %d" % Coming.home_in(far, 0.0))
	far.gone = GameClock.day() * 1.5
	ok(Coming.home_in(far, GameClock.day() * 0.5) == 1, "and fewer as it sails")

	# the row
	var all := [{"kind": "tuna", "in": 11}, {"kind": "ship", "in": 0}, {"kind": "home", "in": 3}, {"kind": "feast", "in": 0}, {"kind": "ship", "in": 5}]
	var row := Coming.first(all)
	ok(row.map(func(e): return e.kind) == ["feast", "ship", "home", "ship"] and row.size() == int(Coming.cfg.most), "the nearest first, four at the most: %s" % str(row))
	ok(all.size() == 5 and all[0].kind == "tuna", "what it was given stays as it was")

	# a town: only what it has
	var f := Town.new()
	Towns.ready()
	Chart.reset("capraia")
	Records.today = eve
	Coin.clock = 20.0
	ok(Coming.list(f, Towns.active).is_empty(), "a town with nothing: no row")
	f.trade = {"tartanas_out": {"h1": 1}}
	ok(Coming.list(f, Towns.active) == [{"kind": "tuna", "in": 11}], "a tartana that fishes: the tuna")
	var at := Vector2(12, 34)
	f.services = [{"kind": "trade_post", "town": Towns.active, "at": at, "site": {}}]
	ok(Coming.list(f, Towns.active).size() == 1, "a trade post that is being built: no ship yet")
	f.services[0].erase("site")
	var before := str(Towns.book(Towns.active)) if not Towns.ids().is_empty() else ""
	var now := Coming.list(f, Towns.active)
	ok(now.size() == 2 and now[0].kind == "ship", "it stands: the ship comes first: %s" % str(now))
	ok(Coming.place(f, Towns.active, now[0]) == at, "no ship in sight: a click goes to the trade post")
	ok(str(Coming.list(f, Towns.active)) == str(now) and (before == "" or str(Towns.book(Towns.active)) == before), "asked twice: the same, and nothing has changed")
	ok(Coming.place(Town.new(), Towns.active, {"kind": "tuna", "in": 3}) == Vector2.INF, "nowhere to go: no jump")

	# words and pictures
	for k in Coming.cfg.order:
		for n in [0, 1, 7]:
			var w := Coming.words({"kind": k, "in": n})
			ok(w != "" and not "{" in w, "words: %s" % w)
		var p := str(Coming.cfg.pictures[k])
		ok(ResourceLoader.exists(p) if p.begins_with("res://") else GameUI.icon(p) != null, "a picture for %s" % k)
	Coming.cfg.on = false
	ok(Coming.list(f, Towns.active).is_empty(), "switched off: no row")
	print("%d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
