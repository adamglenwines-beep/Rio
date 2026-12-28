extends SceneTree
## v1.170, v1.172: the resource chain's numbers (chain.gd), and the production screen's supply-against-demand view.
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
			"salt": good(0, 3 if salted > 0 else 0, {"ship_in": 2, "salting": 3 if salted > 0 else 0}, 0, 0, 8, 2),
			"salted_fish": good(salted, 4, {"salting_made": salted, "bought": 4}, wanted, got, 12)}}


func _initialize() -> void:
	load("res://scripts/trades.gd").quiet_own_off = true   # F1 (v1.211): these checks hold the numbers of the rule before it (a fishing family's own food comes out of its catch); the new rule has tests/quiet_own_test.gd
	GameUI.ready()
	Records.ready()
	Records.on = true
	Coin.reset()
	var home := Towns.open_book(Vector2(0, 0), "First", true)
	Records.reset()
	# 1. what makes what
	ok(Chain.recipe("fish").is_empty(), "fish is made from nothing")
	var R := Chain.recipe("salted_fish")
	ok(str(R.kind) == "salting_house" and bool(R.inputs.fish.spare) and not bool(R.inputs.salt.spare) and int(R.makes) == 20 and int(R.inputs.fish.n) == 20 and int(R.inputs.salt.n) == 10, "salted fish: a salting house, 20 fish left over and 10 salt a day at most")
	ok(str(Chain.recipe("clothing").kind) == "clothing_workshop" and Chain.recipe("clothing").inputs.has("fibre"), "clothing: the workshop, from fibre")
	# 2. a day on which everything works: every arrow is fine
	Records.today = 1
	Records.days = {home: [day(1, 30, 6, 6, 24, 24)]}
	Towns.book(home)["works_last"] = {"salting_house": {"n": 1, "made": {"salted_fish": 6}, "used": {}, "idle": 0, "why": ""}}
	var m := Chain.build(null, [home], "salted_fish")
	ok((m.sources as Array).size() == 2 and str(m.sources[0].key) == "salt" and str(m.sources[1].key) == "fish", "the salted fish chain has a salt row and a fish row; fish, with its own way to the market, comes last")
	m.sources.reverse()                                     # the checks below were written fish first
	ok(int(m.sources[0].made) == 24 and int(m.sources[0].n) == 6 and str(m.sources[0].who) == "Fisher families", "the fish row: 6 fisher families, 24 a day left over (F1, v1.211: 30 caught less the 6 eaten at the makers' own homes; 6 set aside + 18 to the market)")
	ok(int(m.sources[0].carried) == 6 and bool(m.sources[0].carried_ok) and str(m.sources[0].label).begins_with("Left over"), "6 fish are salted, and that is all there was")
	ok(str(m.sources[1].who) == "Trading ship" and int(m.sources[1].stock.held) == 8 and int(m.sources[1].carried) == 3 and bool(m.sources[1].carried_ok), "the salt row: from the trading ship, 8 in storage, 3 taken")
	ok(int(m.works.n) == 1 and int(m.works.can) == 20 and int(m.works.made) == 6 and bool(m.works.made_ok) and str(m.works.why) == "", "the salting house can make 20 and makes 6")
	ok(not (m.sources[0].side as Dictionary).is_empty() and int(m.sources[0].side.carried) == 18 and bool(m.sources[0].side.ok), "families want fish too: its own way to the market carries the 18 bought")
	ok((m.market as Array).size() == 2 and int(m.market[0].supply) == 18 and int(m.market[0].demand) == 18 and not bool(m.market[0].short), "the market's fish line: 18 supplied, 18 wanted there (24 less the 6 fed at home), nobody short")
	ok(int(m.market[1].supply) == 4 and (m.carriers as Dictionary).is_empty(), "the market's salted fish line: 4 sold; no carriers without a game")
	# 3. no salt: the works stands idle and says why; fish is lost on the way to the market
	Records.today = 2
	(Records.days[home] as Array).append(day(2, 30, 0, 0, 30, 26, 4))
	Towns.book(home)["works_last"] = {"salting_house": {"n": 1, "made": {}, "used": {}, "idle": 1, "why": "no salt"}}
	m = Chain.build(null, [home], "salted_fish")
	m.sources.reverse()
	ok(str(m.sources[0].also) == "Also, a day: 6 kept at the makers' own homes, 4 spoiled.", "the other places fish went are one quiet line: " + str(m.sources[0].also))
	ok(int(m.sources[0].carried) == 0 and not bool(m.sources[0].carried_ok), "nothing salted while 4 spoil: the arrow to the salting house is red")
	ok(int(m.works.made) == 0 and not bool(m.works.made_ok) and str(m.works.why).begins_with("No salt"), "the salting house says why it stopped")
	ok(not bool(m.sources[0].side.ok) and bool(m.market[0].short), "fish was lost and families went short: the branch to the market is red and the market line is marked")
	# 4. the fish chain on its own: makers, then the market
	m = Chain.build(null, [home], "fish")
	ok((m.sources as Array).size() == 1 and (m.works as Dictionary).is_empty() and not bool(m.sources[0].carried_ok) and int(m.sources[0].carried) == 20, "the fish chain: one row to the market, red because 4 were lost")
	# 4b. v1.172: the average over two days, the store houses and the carrying each day keeps
	m = Chain.build(null, [home], "salted_fish", 7)
	m.sources.reverse()
	ok(int(m.days) == 2 and float(m.sources[0].made) == 24.0 and float(m.sources[0].carried) == 3.0 and float(m.works.made) == 3.0, "over the two days kept: 24 fish a day left over, 3 set aside a day, 3 salted fish a day")
	ok(float(m.sources[0].side.carried) == 19.0 and Chain.num(2.5) == "2.5" and Chain.num(3.0) == "3", "19 a day to the market; figures read plainly")
	ok((m.sources[0].store as Dictionary).is_empty() and (m.carriers as Dictionary).is_empty(), "no store house and no carriers were written down on these days")
	Records.days[home][0]["stores"] = {"fish": {"n": 1, "in": 20, "held": 0, "wasted": 0}}
	Records.days[home][1]["stores"] = {"fish": {"n": 1, "in": 20, "held": 8, "wasted": 0}}
	Records.days[home][0]["carry"] = {"porters": 3, "mules": 2, "carts": 1, "busy_porters": 1, "busy_mules": 2, "busy_carts": 0, "by_cart": 0, "cart_blocked": 0, "waiting": 0, "waited": {}}
	Records.days[home][1]["carry"] = {"porters": 3, "mules": 2, "carts": 1, "busy_porters": 3, "busy_mules": 2, "busy_carts": 0, "by_cart": 0, "cart_blocked": 5, "waiting": 8, "waited": {"fish": 8}}
	m = Chain.build(null, [home], "fish", 7)
	var st: Dictionary = m.sources[0].store
	ok(int(st.n) == 1 and float(st["in"]) == 20.0 and float(st.held) == 4.0 and bool(st.in_ok), "one store house: 20 fish a day in, 4 a day left waiting (0 and 8)")
	ok(not bool(m.sources[0].carried_ok), "so the way on to the market is red")
	var K: Dictionary = m.carriers
	ok(int(K.porters[0]) == 2 and int(K.porters[1]) == 3 and int(K.mules[0]) == 2 and int(K.carts[0]) == 0 and float(K.waiting) == 4.0 and str(K.cart_note).begins_with("Carts idle"), "carriers over the two days: 2 of 3 porters busy on an average day, 4 a day waiting, the cart shut out by steps")
	m = Chain.build(null, [home], "fish", 1)
	ok(float(m.sources[0].store.held) == 8.0 and int(m.carriers.porters[0]) == 3, "the last day alone: 8 waiting, all 3 porters busy")
	var fake := RefCounted.new()
	fake.set_script(load("res://tests/chain_test_field.gd"))
	var was_live := [NewTime.on, RealCarry.on]
	RealCarry.ready()
	NewTime.on = true
	RealCarry.on = true
	var LT := LiveFish.blank(home)                             # O11 step 8: crate by crate: two store houses' doors, one of them for the fish
	LT["carried"] = {1: {"who": {}, "good": {}, "in": {"fish": {"store:3": 20}}, "late": {"fish": 10}, "late_store": {"fish": 8}, "late_at": []}}
	LiveFish.towns[home] = LT
	var td: Dictionary = Chain.stores_today(fake, home)
	LiveFish.towns.erase(home)
	NewTime.on = was_live[0]
	RealCarry.on = was_live[1]
	ok(int(td.fish.n) == 1 and int(td.fish["in"]) == 20 and int(td.fish.held) == 8 and int(td.fish.wasted) == 2, "what a day keeps of its store houses: one took 20 fish, 8 wait, 2 never got there")
	# 5. the production screen: supply against demand, the shortage, the cards, the sort
	var ui := ProductionUI.new()
	root.add_child(ui)
	ui.build()
	Towns.active = home
	ui.span = 1
	ui.open("fish")
	ok(ui.cards.visible and ui.legend.get_child_count() == 4 and ui.chart.series.size() == 3, "fish is drawn as supply and demand, with a shortage and what spoiled in the legend")
	ok(float(ui.chart.series[0].values[-1]) == 26.0 and float(ui.chart.series[1].values[-1]) == 30.0 and bool(ui.chart.series[1].dash), "supply 26 (delivered), demand 30 (dashed)")
	ok(float(ui.chart.shade.top[-1]) == 30.0 and float(ui.chart.shade.bottom[-1]) == 26.0, "the shortage band runs from 26 up to 30")
	ok(ui.short_big.text.begins_with("4 families"), "the Short by card says 4 families: " + ui.short_big.text)
	ok(ui.fix_big.text.begins_with("Enough is made") and ui.fix_sub.text.begins_with("4 spoiled last night"), "the fix: enough is made, 4 are lost on the way: " + ui.fix_big.text)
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
	ok(ch.span == 1 and str(Records.cfg.spans[1].name) == "Week", "the chain screen opens on the week")
	ui.chain = ch
	ui._sig = ""
	ui.refresh()
	ok(ui.chain_button.visible and ui.chain_button.text == "Open fish chain", "the button names the good: " + ui.chain_button.text)
	ui.chain_button.pressed.emit()
	ok(ch.visible and not ui.visible and ch.good == "fish" and ch.title_l.text.begins_with("Fish chain"), "pressing it opens the fish chain and closes the graph")
	ok(ch.span_box.get_child_count() == (Records.cfg.spans as Array).size() and ch.day_l.text.begins_with("Average per day over the last 2 days"), "it has the time spans and says what the figures cover: " + ch.day_l.text)
	(ch.span_box.get_child(0) as Button).pressed.emit()
	ok(ch.span == 0 and ch.day_l.text.begins_with("Figures are for day 2"), "Day shows the last day alone")
	# 7. the chain screen's colours stand out from the panel
	for k in ["bad", "good", "line"]:
		ok(GameUI.contrast(Color(str(GameUI.cfg.chain.colours[k])), GameUI.col("panel")) >= 4.5, "%s reads on the panel" % k)
	print("Chain tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
