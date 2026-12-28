extends SceneTree
## P3: scripted shortages show the right reason, and a click goes to the right place.
##   godot --headless --path godot --script res://tests/why_test.gd

const T := preload("res://scripts/trades.gd")
const H := preload("res://scripts/households.gd")
var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func lane(x0: float, x1: float) -> Dictionary:
	var pts := []
	var ys := []
	for i in int(absf(x1 - x0)) + 1:
		pts.append(Vector2(x0 + i, 0.0))
		ys.append(0.0)
	return {"pts": pts, "ys": ys}


func house(id: String, x: float, function := "home", floors := 1) -> Dictionary:
	return {"id": id, "at": Vector2(x, 4.0), "y": 0.0, "home_floors": floors, "function": function}


func svc(kind: String, x: float) -> Dictionary:
	return {"kind": kind, "at": Vector2(x, -3.0), "y": 0.0}


## The one reason of this kind among a day's reasons ({} if none, or more than one).
func one(list: Array, reason: String, key := "") -> Dictionary:
	var found := []
	for w in list:
		if str(w.reason) == reason and (key == "" or str(w.get("key", w.good)) == key):
			found.append(w)
	return found[0] if found.size() == 1 else {}


func _initialize() -> void:
	load("res://scripts/trades.gd").quiet_own_off = true   # F1 (v1.211): these checks hold the numbers of the rule before it (a fishing family's own food comes out of its catch); the new rule has tests/quiet_own_test.gd
	T.ready()
	H.ready()
	Records.ready()
	Records.on = true
	var hh = H.new()
	# 1. a workshop with no fibre: "idle: no fibre", listed under clothing and under fibre
	Coin.reset()
	var town := {"lanes": [lane(0, 900)], "houses": [house("ws", 14, "clothing_workshop", 2), house("a", 20), house("b", 28)], "services": [svc("clothing_stall", 30)], "stock": {}}
	var w: Dictionary = T.work(town, hh)
	Records.close(0, 1, {}, 0, w)
	var idle := Records.latest_idle([0])
	var r := one(idle, "no_input")
	ok(not r.is_empty() and int(r.n) == 2 and str(r.words) == "2 clothing maker families idle: no fibre", "no fibre: %s" % str(r.get("words", idle)))
	ok(not r.is_empty() and (r.at as Vector2) == Vector2(14, 4), "the reason knows where the workshop is")
	ok(Records.latest_idle_for([0], "clothing").has(r) and Records.latest_idle_for([0], "fibre").size() == 1, "it is listed under clothing, and under fibre (the input it waits for)")
	ok(not one(idle, "nothing_to_sell", "clothing").is_empty(), "and the clothing stall has nothing to sell")
	# the screen lists it, and a click goes there
	var ui := ProductionUI.new()
	root.add_child(ui)
	ui.build()
	var went := []
	ui.jumped = func(at: Vector2): went.append(at)
	ui.open("clothing")
	ok(ui.causes.size() > 0 and ui.causes.any(func(c): return str(c.words).contains("no fibre")), "the production screen lists the reason under Why, with a number")
	ok(bool((ui.row_of.clothing as Button).get_meta("trouble", false)), "and clothing has the sign in the list of goods")
	ok(str(ui.fix.get("words", "")) == "Bring in more plain cloth" and str(ui.fix.pic) == "fibre", "UI2: what would mend it: " + str(ui.fix.get("words", "")))
	ui.show_box("who")
	var i := ui.causes.map(func(c): return str(c.words).contains("no fibre")).find(true)
	var held := ui.find_child("Why_%d" % (i + 1), true, false) as Button
	ok(held != null, "with a line to click")
	if held != null:
		held.pressed.emit()
		ok(went.size() == 1 and went[0] == Vector2(14, 4) and not ui.visible, "clicking it jumps to the workshop and closes the screen")
	# 2. with fibre: no such reason; the workshop is named as maker of clothing and user of fibre
	town.stock = {"fibre": 5}
	w = T.work(town, hh)
	Records.close(0, 2, {"fibre": 3}, 0, w)
	ok(one(Records.latest_idle([0]), "no_input").is_empty(), "with fibre in stock nobody waits for input")
	var mk := Records.latest_who([0], "clothing", "makers")
	ok(mk.size() == 1 and int(mk[0].n) == 2 and str(mk[0].words).begins_with("2 clothing maker families") and (mk[0].places as Array).size() == 1, "who makes clothing: %s" % str(mk))
	var us := Records.latest_who([0], "fibre", "users")
	ok(us.size() == 1 and int(us[0].amount) == 2 * int(T.cfg.trades.clothing_workshop.uses.each), "who uses fibre: %s" % str(us))
	ui.open("fibre")
	ui.show_box("who")
	ok(ui.find_child("Makes", true, false) != null and ui.find_child("Uses", true, false) != null, "the box has the three lists")
	var one_use := ui.find_child("Uses_0", true, false)
	ok(one_use != null and str(one_use.get_meta("words")).begins_with("2 clothing maker families"), "fibre's users name the workshop: " + (str(one_use.get_meta("words")) if one_use != null else "nobody"))
	# 3. fishers and a stall, but no plain home to sell: the stall has no seller
	Records.reset()
	town = {"lanes": [lane(0, 900)], "houses": [house("f", 10, "fishing")], "services": [svc("fish_stall", 30)]}
	w = T.work(town, hh)
	Records.close(0, 1, {}, 0, w)
	r = one(Records.latest_idle([0]), "no_workers")
	ok(not r.is_empty() and str(r.words).begins_with("The fish stall has no seller") and (r.at as Vector2) == Vector2(30, -3), "no seller: %s" % str(r.get("words", "")))
	ok(Records.fault(Records.days[0][-1]) == "", "and the day's fish still adds up")
	# 4. fishers with no stall or store in reach: out of reach, the spare is wasted
	Records.reset()
	town = {"lanes": [lane(0, 900)], "houses": [house("f", 10, "fishing", 2), house("a", 20)], "services": []}
	w = T.work(town, hh)
	Records.close(0, 1, {}, 0, w)
	r = one(Records.latest_idle([0]), "out_of_reach")
	ok(not r.is_empty() and str(r.words).contains("no fish stall or store house in carrying reach") and int(r.n) == 2, "no stall: %s" % str(r.get("words", "")))
	ok(int(Records.days[0][-1].goods.fish.lost) == 2 * (int(T.cfg.trades.fishing.feeds) - 1), "the wasted catch is in the lost column")
	# 5. a maker's house nobody lives in
	Records.reset()
	town = {"lanes": [lane(0, 900)], "houses": [house("q", 10, "quarry", 0)], "services": []}
	w = T.work(town, hh)
	Records.close(0, 1, {}, 0, w)
	r = one(Records.latest_idle([0]), "no_workers")
	ok(not r.is_empty() and str(r.words).contains("stands empty"), "an empty maker's house: %s" % str(r.get("words", "")))
	# 6. a quarry with families is a maker of stone, with its place
	town = {"lanes": [lane(0, 900)], "houses": [house("q", 10, "quarry", 2), house("q2", 40, "quarry", 1)], "services": []}
	w = T.work(town, hh)
	Records.close(0, 2, {"stone": 6}, 0, w)
	mk = Records.latest_who([0], "stone", "makers")
	ok(mk.size() == 1 and int(mk[0].n) == 3 and (mk[0].places as Array).size() == 2 and int(mk[0].amount) == 3 * int(T.cfg.trades.quarry.yield), "who makes stone: %s" % str(mk[0].get("words", "")))
	ui.open("stone")
	went.clear()
	ui.show_box("who")
	var first := ui.find_child("Makes_0", true, false) as Button
	ok(first != null and str(first.get_meta("words")).contains("in 2 houses"), "the makers' line is a button")
	if first != null:
		first.pressed.emit()
		ui.visible = true
		first.pressed.emit()
		ok(went.size() == 2 and went[0] == Vector2(10, 4) and went[1] == Vector2(40, 4), "clicking it twice visits both houses")
	# 7. reasons from outside the trades come through with their good
	Records.reset()
	Records.close(0, 1, {"stone": 0}, 0, {}, [{"good": "stone", "reason": "no_workers", "n": 2, "at": Vector2(5, 5), "id": "outpost", "words": "The quarry camp brought nothing home: No family at home is free to go: all have jobs."}])
	ok(Records.latest_idle_for([0], "stone").size() == 1 and Records.latest_idle_for([0], "wood").is_empty(), "an outpost's reason is listed under its good only")
	Records.reset()
	print("Why tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
