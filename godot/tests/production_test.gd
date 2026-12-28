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
	ui.build()
	ok(not ui.visible, "the screen starts closed")
	Towns.active = 0
	ui.open("stone")
	ok(ui.visible and ui.good == "stone", "it opens at the good asked for")
	ok(ui.span_box.get_child_count() == (Records.cfg.spans as Array).size() and (Records.cfg.spans as Array).size() >= 3, "a button for each time span (a day, a week, longer)")
	ok(ui.scope_box.get_child_count() == 3, "with two towns: this town, this island, all towns")
	ok(ui.legend.get_child_count() == 2, "the two lines are named in a legend")
	ok(ui.chart.series.size() == 2, "a line for made and a line for used")
	for i in (Records.cfg.spans as Array).size():
		ui.span = i
		ui.refresh()
		var want := mini(40, int(Records.cfg.spans[i].days))
		ok((ui.chart.series[0].values as Array).size() == want, "span %s shows %d days" % [str(Records.cfg.spans[i].name), want])
		ok(float(ui.chart.series[0].values[-1]) == 6.0 and float(ui.chart.series[1].values[-1]) == 2.0, "span %s: made 6, used 2 on the last day" % str(Records.cfg.spans[i].name))
		ok(ui.chart.first == 40 - want + 1, "span %s starts at day %d" % [str(Records.cfg.spans[i].name), 40 - want + 1])
	ok(float(ui.second.series[0].values[-1]) == 160.0, "a stored good's second graph is the stock (160)")
	ok(ui.head.text.contains("Stone") and ui.head.text.contains("grows"), "the heading says in words that the stock grows: " + ui.head.text)
	ui.span = 1
	ui.scope = "all"
	ui.refresh()
	ok(float(ui.chart.series[0].values[-1]) == 9.0, "all towns: 6 made and 3 brought in = 9")
	ok(float(ui.second.series[0].values[-1]) == 190.0, "all towns: the stock is both towns' (190)")
	ok(not ui.spoil_row.visible and ui.chart.series.size() == 2, "O5: stone does not spoil: no bars and no line about it")
	ui.scope = "town"
	Towns.active = second
	ui.refresh()
	ok(float(ui.chart.series[0].values[-1]) == 3.0 and float(ui.chart.series[1].values[-1]) == 0.0, "the other town's own numbers")
	Towns.active = 0
	ui.open("fish")
	ok(float(ui.chart.series[0].values[-1]) == 50.0 and float(ui.chart.series[1].values[-1]) == 47.0, "fish: 50 made, 47 used on day 40")
	ok(ui.chart.series.size() == 3 and bool(ui.chart.series[2].get("bars", false)) and float(ui.chart.series[2].values[-1]) == 3.0 and not ui.second.visible, "O5: what spoiled stands as bars in the big graph")
	var night := ui.spoil_row.find_child("SpoiledLastNight", true, false) as Label
	ok(ui.spoil_row.visible and night != null and night.text == "Spoiled last night: 3 fish", "O5: and in words under it: " + (night.text if night != null else "nothing"))
	ok(ui.goods_box.get_children().filter(func(c): return c is Button).size() == Records.keys([0]).size(), "one button per good the town has records of")
	ok(ui.summary.text.contains("bought by families"), "the last day is spelled out under the graph: " + ui.summary.text)
	# nothing recorded, and switched off
	Records.reset()
	ui.open()
	ok(ui.chart.count() == 0 and ui.head.text.contains("Nothing recorded yet"), "with no records it says so")
	Records.on = false
	ui._sig = ""
	ui.refresh()
	ok(ui.head.text.contains("switched off"), "with the records off it says so")
	Records.on = true
	# the colours of the two lines stand out from the panel and from each other
	var C: Dictionary = GameUI.cfg.production
	ok(GameUI.contrast(Color(str(C.made)), GameUI.col("panel")) >= 3.0 and GameUI.contrast(Color(str(C.used)), GameUI.col("panel")) >= 3.0, "both lines are at least 3 to 1 against the panel")
	print("Production screen tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
