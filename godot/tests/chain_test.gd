extends SceneTree
## v1.170: the resource chain's numbers (chain.gd), and the production screen's supply-against-demand view.
##   godot --headless --path godot --script res://tests/chain_test.gd

var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func good(made: int, used: int, by: Dictionary, wanted := 0, got := 0, stock := 0, inn := 0, lost := 0) -> Dictionary:
	return {"made": made, "used": used, "in": inn, "out": 0, "lost": lost, "stock": stock, "start": 0, "by": by, "wanted": wanted, "got": got}


## One day of a town with 6 fishing families, a salting house and salt from the ship.
func day(n: int, fish_made: int, set_aside: int, salted: int, wanted: int, got: int, lost := 0) -> Dictionary:
	return {"day": n, "idle": [], "users": [],
		"makers": [{"good": "fish", "key": "fish", "job": "Fisher", "n": 6, "made": fish_made, "at": Vector2(1, 1)}],
		"goods": {
			"fish": good(fish_made, fish_made - lost, {"made": fish_made, "eaten": 6, "bought": fish_made - 6 - set_aside - lost, "salting": set_aside, "spoiled": lost}, wanted, got, 0, 0, lost),
			"salt": good(0, 2 if salted > 0 else 0, {"ship_in": 2, "salting": 2 if salted > 0 else 0}, 0, 0, 8, 2),
			"salted_fish": good(salted, 4, {"salting_made": salted, "bought": 4}, wanted, got, 12)}}


func _initialize() -> void:
	GameUI.ready()
	Records.ready()
	Records.on = true
	Coin.reset()
	var home := Towns.open_book(Vector2(0, 0), "First", true)
	Records.reset()
	# 1. what makes what
	ok(Chain.recipe("fish").is_empty(), "fish is made from nothing")
	var R := Chain.recipe("salted_fish")
	ok(str(R.kind) == "salting_house" and bool(R.inputs.fish.spare) and not bool(R.inputs.salt.spare) and int(R.makes) == int(Works.cfg.works.salting_house.makes.salted_fish), "salted fish: a salting house, fish set aside from the catch and salt from the stock")
	ok(str(Chain.recipe("clothing").kind) == "clothing_workshop" and Chain.recipe("clothing").inputs.has("fibre"), "clothing: the workshop, from fibre")
	# 2. a day on which everything works: a row per good, and every place each good went (v1.171)
	Records.today = 1
	Records.days = {home: [day(1, 30, 6, 6, 24, 24)]}
	Towns.book(home)["works_last"] = {"salting_house": {"n": 1, "made": {"salted_fish": 6}, "used": {}, "idle": 0, "why": ""}}
	var m := Chain.build(null, [home], "salted_fish")
	var rows: Array = m.rows
	ok(rows.size() == 3 and str(rows[0].key) == "fish" and str(rows[1].key) == "salt" and str(rows[2].key) == "salted_fish", "the salted fish chain: a fish row, a salt row, then salted fish itself")
	ok(int(rows[0].made) == 30 and int(rows[0].n) == 6 and str(rows[0].who) == "Fisher families" and bool(rows[0].made_ok), "the fish row: 6 fisher families, 30 a day")
	var by_name := func(r: Dictionary) -> Dictionary:
		var d := {}
		for e in r.ends:
			d[str(e.name)] = e
		return d
	var fe: Dictionary = by_name.call(rows[0])
	ok(fe.has("Salting house x 1") and int(fe["Salting house x 1"].amount) == 6 and bool(fe["Salting house x 1"].ok) and str(fe["Salting house x 1"].label).begins_with("Set aside"), "fish goes to the salting house: 6 set aside, all it asks")
	ok(fe.has("Market") and int(fe["Market"].amount) == 18 and int(fe["Market"].supply) == 18 and int(fe["Market"].demand) == 18 and not bool(fe["Market"].short) and bool(fe["Market"].ok), "fish goes to the market: 18 bought, 18 wanted there (24 less the 6 fed at home)")
	ok(fe.has("The makers' own homes") and int(fe["The makers' own homes"].amount) == 6, "and 6 stay in the makers' own homes")
	var total := 0
	for e in rows[0].ends:
		total += int(e.amount)
	ok(total == int(rows[0].made), "every fish made is drawn going somewhere: %d of %d" % [total, int(rows[0].made)])
	ok(str(rows[0].ends[0].kind) == "works" and str(rows[0].ends[1].kind) == "market", "the works comes first, then the market")
	var se: Dictionary = by_name.call(rows[1])
	ok(str(rows[1].who) == "Trading ship" and int(rows[1].stop.held) == 8 and not bool(rows[1].stop.carried) and int(se["Salting house x 1"].amount) == 2 and bool(se["Salting house x 1"].ok), "the salt row: from the trading ship, 8 in the town's stock, 2 to the salting house")
	ok(str(rows[2].who) == "Salting house" and int(rows[2].n) == 1 and int(rows[2].can) == 6 and int(rows[2].made) == 6 and str(rows[2].why) == "" and str(rows[2].recipe).begins_with("Recipe: 6 fish + 2 salt"), "the salted fish row: the salting house with its recipe, can make 6, makes 6")
	ok(int(by_name.call(rows[2])["Market"].amount) == 4 and int(rows[2].stop.held) == 12 and (m.carriers as Dictionary).is_empty(), "salted fish: 12 in stock, 4 sold at the market; no carriers without a game")
	# 3. too few shares set aside: the works stands idle and says why; fish is lost on the way to the market
	Records.today = 2
	(Records.days[home] as Array).append(day(2, 30, 0, 0, 30, 26, 4))
	Towns.book(home)["works_last"] = {"salting_house": {"n": 1, "made": {}, "used": {}, "idle": 1, "why": "too little fish set aside today"}}
	m = Chain.build(null, [home], "salted_fish")
	rows = m.rows
	fe = by_name.call(rows[0])
	ok(int(fe["Salting house x 1"].amount) == 0 and not bool(fe["Salting house x 1"].ok) and not bool(rows[0].made_ok), "nothing set aside: the arrow to the salting house is red, though the town has one")
	ok(int(rows[2].made) == 0 and not bool(rows[2].made_ok) and str(rows[2].why).begins_with("Too little fish"), "the salting house says why it stopped")
	ok(not bool(fe["Market"].ok) and bool(fe["Market"].short) and fe.has("Spoiled") and str(fe["Spoiled"].kind) == "lost" and int(fe["Spoiled"].amount) == 4, "fish was lost and families went short: the market arrow is red, and Spoiled is drawn as a place it went")
	# 4. the fish chain on its own: one row, and the salting house is still one of the places fish goes
	m = Chain.build(null, [home], "fish")
	ok((m.rows as Array).size() == 1 and str(m.rows[0].recipe) == "" and by_name.call(m.rows[0]).has("Salting house x 1") and (m.rows[0].stop as Dictionary).is_empty(), "the fish chain: one row; without a game no store house is known")
	# 4b. a store house on the way (from the day's work, as the game holds it)
	var fake := RefCounted.new()
	fake.set_script(load("res://tests/chain_test_field.gd"))
	fake.trade_by = {home: {"goods": {"fish": {"no_stall": 0}}, "stores": [{"stock": {"fish": 20}, "passed": {"fish": 12}, "held": {"fish": 8}}, {"stock": {}}]}}
	m = Chain.build(fake, [home], "fish")
	var st: Dictionary = m.rows[0].stop
	ok(str(st.name) == "Store house x 1" and int(st["in"]) == 20 and int(st.held) == 8 and bool(st.carried) and bool(st.in_ok), "one store house took 20 fish and 8 wait there for a carrier")
	ok(not bool(by_name.call(m.rows[0])["Market"].ok), "so the arrow on to the market is red")
	# 5. the production screen: supply against demand, the shortage, the cards, the sort
	var ui := ProductionUI.new()
	root.add_child(ui)
	ui.build()
	Towns.active = home
	ui.span = 1
	ui.open("fish")
	ok(ui.cards.visible and ui.legend.get_child_count() == 3 and ui.chart.series.size() == 2, "fish is drawn as supply and demand, with a shortage in the legend")
	ok(float(ui.chart.series[0].values[-1]) == 26.0 and float(ui.chart.series[1].values[-1]) == 30.0 and bool(ui.chart.series[1].dash), "supply 26 (delivered), demand 30 (dashed)")
	ok(float(ui.chart.shade.top[-1]) == 30.0 and float(ui.chart.shade.bottom[-1]) == 26.0, "the shortage band runs from 26 up to 30")
	ok(ui.short_big.text.begins_with("4 families"), "the Short by card says 4 families: " + ui.short_big.text)
	ok(ui.fix_big.text.begins_with("Enough is made") and ui.fix_sub.text.begins_with("4 a day is lost"), "the fix: enough is made, 4 are lost on the way: " + ui.fix_big.text)
	ok(str(ui.fix_words([home], 12, 0)[0]) == "Add 3 more fisher families", "12 short with nothing lost, at 5 a family: 3 more families: " + str(ui.fix_words([home], 12, 0)[0]))
	ok(not ui.second.visible, "a day good's lost graph is put away in this view")
	ok(ui.chart.numbered.size() == 1 and int(ui.chart.numbered[0].n) == 1 and int(ui.chart.numbered[0].i) == 1, "the rise in demand is cause 1, marked on day 2")
	var heads := []
	var fishb: Button = null
	for c in ui.goods_box.get_children():
		if c is Label:
			heads.append((c as Label).text)
		elif (c as Button).text.begins_with("Fish"):
			fishb = c
	ok(heads.size() >= 2 and str(heads[0]) == "Level 1 needs" and str(heads[-1]) == "Building and other", "the list is grouped by housing level: %s" % str(heads))
	ok(fishb != null and fishb.text.ends_with("Short today") and bool(fishb.get_meta("trouble", false)), "fish says Short today and is marked")
	ui.sort = "az"
	ui.refresh()
	var names := []
	for c in ui.goods_box.get_children():
		ok(c is Button, "A to Z has no group headings")
		names.append((c as Button).text.split("   ")[0].to_lower())
	var sorted := names.duplicate()
	sorted.sort()
	ok(names == sorted and names.size() == 3, "A to Z: %s" % str(names))
	ok(ui.sort_box.get_child_count() == 3, "the sort row: a label and two buttons")
	ok(ProductionUI.level_of("fish") == 1 and ProductionUI.level_of("wine") == 3 and ProductionUI.level_of("stone") == 99, "fish is a level 1 need, wine level 3, stone none")
	# 6. the chain button opens the chain screen at the good shown
	var ch := ChainUI.new()
	root.add_child(ch)
	ch.build()
	ui.chain = ch
	ui._sig = ""
	ui.refresh()
	ok(ui.chain_button.visible and ui.chain_button.text == "Open fish chain", "the button names the good: " + ui.chain_button.text)
	ui.chain_button.pressed.emit()
	ok(ch.visible and not ui.visible and ch.good == "fish" and ch.title_l.text.begins_with("Fish chain"), "pressing it opens the fish chain and closes the graph")
	# 7. the chain screen's colours stand out from the panel
	for k in ["bad", "good", "line"]:
		ok(GameUI.contrast(Color(str(GameUI.cfg.chain.colours[k])), GameUI.col("panel")) >= 4.5, "%s reads on the panel" % k)
	print("Chain tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
