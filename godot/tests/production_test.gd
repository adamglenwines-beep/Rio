extends SceneTree
## P2: the production screen shows what the records hold.   godot --headless --path godot --script res://tests/production_test.gd

var checks := 0
var failed := 0

func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func _initialize() -> void:
	# the scale: a round top at or above the biggest number, a handful of level lines
	for v in [0.0, 1.0, 3.0, 7.0, 12.0, 36.0, 99.0, 100.0, 368.0, 1234.0]:
		var sc := LineChart.scale_for(v)
		ok(float(sc[0]) >= v and float(sc[0]) / float(sc[1]) <= 8.01 and float(sc[0]) / float(sc[1]) >= 1.99, "scale for %s: top %s in steps of %s" % [v, sc[0], sc[1]])
		ok(float(sc[0]) <= maxf(4.0, v * 1.5), "scale for %s is not wastefully tall (%s)" % [v, sc[0]])
	ok(LineChart._num(3.0) == "3" and LineChart._num(2.5) == "2.5" and LineChart._num(1.9999999) == "2", "numbers read plainly (and 1.9999999 is 2)")
	# two towns with 40 days of records
	Coin.reset()
	Records.on = true
	var home := Towns.open_book(Vector2(0, 0), "First", true)
	var second := Towns.open_book(Vector2(900, 0), "Second", true, home)
	ok(home == 0 and second != home, "two towns")
	var s0 := {"stone": 0}
	var s1 := {"stone": 0}
	for d in range(1, 41):
		Records.today = d
		Records.note(0, "stone", "made", 6)
		Records.note(0, "stone", "building", 2)
		s0.stone += 4
		Records.close(0, d, s0, 10, {"goods": {"fish": {"caught": 10 + d, "own": 2, "sold": 5 + d, "left": 3}}})
		if d > 30:
			Records.note(second, "stone", "route_in", 3)
			s1.stone += 3
			Records.close(second, d, s1, 5)
	var ui := ProductionUI.new()
	root.add_child(ui)
	ok(ui.list == null and not ui.visible, "the screen starts closed, and nothing of it is made")
	Towns.active = 0
	ui.open("stone")
	var line := func(what: String) -> Array:
		for l in ui.chart.lines:
			if str(l.name) == what:
				return l.values
		return []
	ok(ui.visible and ui.good == "stone", "it opens at the good asked for")
	ok(range((Records.cfg.spans as Array).size()).all(func(i): return ui.find_child("Span_%d" % i, true, false) != null), "a button for each time span")
	ok(ui.find_child("Town_0", true, false) != null and ui.find_child("Town_%d" % second, true, false) != null and ui.find_child("Scope_all", true, false) != null, "with two towns: each by its name, and all together")
	ok(ui.chart.lines.size() == 2, "a line for made and a line for wanted")
	for i in (Records.cfg.spans as Array).size():
		ui.span = i
		ui.refresh()
		var want := mini(40, int(Records.cfg.spans[i].days))
		ok(ui.chart.count() == want, "span %s shows %d days" % [str(Records.cfg.spans[i].name), want])
		ok(float(line.call("Made")[-1]) == 6.0 and float(line.call("Wanted")[-1]) == 2.0, "span %s: made 6, used 2 on the last day" % str(Records.cfg.spans[i].name))
		ok(ui.chart.first == 40 - want + 1, "span %s starts at day %d" % [str(Records.cfg.spans[i].name), 40 - want + 1])
	ok(int(ui.R.made) == 6 and int(ui.R.want) == 2 and int(ui.R.store) == 160, "its line in the list: made 6, wanted 2, 160 in store")
	ok(ui.verdict(ui.towns()) == "grows", "the stock grows")
	ui._turn_graph("store")
	ok(ui.chart.lines.size() == 1 and float(ui.chart.lines[0].values[-1]) == 160.0, "the graph can show what is in store (160)")
	ui._turn_graph("store")
	ui.span = 1
	ui.scope = "all"
	ui.refresh()
	ok(float(line.call("Made")[-1]) == 9.0, "all towns: 6 made and 3 brought in = 9")
	ok(int(ui.R.store) == 190, "all towns: the stock is both towns' (190)")
	ok(ui.find_child("FactSpoiled", true, false) == null and ui.chart.lines.size() == 2, "O5: stone does not spoil: no bars and nothing about it")
	ui.scope = "town"
	Towns.active = second
	ui.refresh()
	ok(ui.towns() == [second] and float(line.call("Made")[-1]) == 3.0 and float(line.call("Wanted")[-1]) == 0.0, "another town in the top bar: its own numbers")
	Towns.active = 0
	ui.open("fish")
	ok(float(line.call("Made")[-1]) == 50.0 and float(line.call("Wanted")[-1]) == 47.0, "fish: 50 made, 47 taken on day 40")
	ok(ui.chart.lines.size() == 3 and bool(ui.chart.lines[0].get("bars", false)) and float(ui.chart.lines[0].values[-1]) == 3.0, "O5: what spoiled stands as bars in the graph")
	var night := ui.find_child("FactSpoiled", true, false)
	ok(night != null and (night.find_child("N", true, false) as Label).text == "3", "O5: and as a number under it")
	ok(ui.list.get_child_count() == Records.keys([0]).size() + (1 if RealCarry.on else 0), "one line for each good the town has records of")
	ok(str(ProdFacts.people([0], "fish", "out")).contains("bought by families"), "the last day is spelled out: " + str(ProdFacts.people([0], "fish", "out")))
	# what is missed counts as wanted; a stored good with a day good of its own is not what families ask for
	var e := {"day": 1, "goods": {"fish": Records._blank(), "wood": Records._blank(), "fuel": Records._blank()}}
	e.goods.fish.merge({"made": 98, "used": 98, "wanted": 104, "got": 98}, true)
	e.goods.wood.merge({"used": 4, "wanted": 104, "got": 40, "stock": 9}, true)
	e.goods.fuel.merge({"made": 40, "used": 40, "wanted": 104, "got": 40}, true)
	Records.days[0] = [e]
	var rows := {}
	for r in ProdFacts.rows([0], ["fish", "wood", "fuel"]):
		rows[r.key] = r
	ok(int(rows.fish.want) == 104 and int(rows.fish.short) == 6 and bool(rows.fish.trouble), "98 taken and 6 without: 104 wanted, short by 6")
	ok(int(rows.wood.want) == 4 and int(rows.wood.short) == 0 and int(rows.wood.level) == 99, "timber is not what the families without firewood ask for")
	ok(int(rows.fuel.want) == 104 and int(rows.fuel.short) == 64, "firewood is")
	# nothing recorded, and switched off
	Records.reset()
	ui.open()
	ok(ui.chart.count() == 0 and ui.chart.empty.contains("is not over yet"), "with no records it says so (NUM1: a day that is not over is not 'nothing')")
	Records.on = false
	ui.refresh()
	ok(ui.chart.empty.contains("switched off"), "with the records off it says so")
	Records.on = true
	# the colours stand out from the card and from each other
	var C := ProductionUI.C()
	for k in ["made", "want", "short", "spoiled", "store"]:
		ok(GameUI.contrast(Color(str(C[k])), CardKit.col("list")) >= 3.0, "%s is at least 3 to 1 against the card" % k)
	print("Production screen tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
