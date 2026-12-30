extends "res://tests/qa/why_town.gd"
## WHY2 (30 Dec 2026): a new small town with the troubles a first-time player met (28 to 29 Dec 2026): food that "did not reach" although it was bought, no wood store, no stone for the next home, houses that want
## to move up without lime. Prints what the game knows and what it says of it. No window needed.
##   godot --headless --path godot -- --play --qa=res://tests/qa/why_small.gd
const QA := preload("res://tests/qa/qa.gd")
var fails := 0


func ok(yes: bool, what: String) -> void:
	print("Why small: %s %s" % ["ok:  " if yes else "WRONG:", what])
	fails += 0 if yes else 1


## The card of a family's house, opened as a click does.
func card(hid: String) -> HomeCard:
	f.set_tool("select")
	f.close_picker()
	for h in f.plots.houses:
		if f.house_id(h) == hid:
			f.picked = h.m
			f._fill_picker()
	return f.picker_box.get_node_or_null("HomeCard") as HomeCard


## The small lines under the needs of the open card: need's name -> [line, is there something to click].
func lines(c: HomeCard) -> Dictionary:
	var out := {}
	for b in c.find_children("Why", "Button", true, false):
		out[(b.get_parent().get_child(0) as Label).text] = b
	return out


## Everything the box beside the card says when one points at this need.
func box(c: HomeCard, need: String) -> String:
	c.open_side("need_" + need, true)
	var t := PackedStringArray()
	for l in c.side.find_children("*", "Label", true, false) + c.side.find_children("*", "Button", true, false):
		t.append(str(l.text))
	return " | ".join(t)


func texts(id: String) -> String:
	f.game_ui._bar_ask()
	return " | ".join(PackedStringArray(f.game_ui.bar_lines(id).map(func(l): return str(l.text) + (" >" if l.has("go") else ""))))


func stuck() -> Array:
	return f.bar_facts(0).stuck


func said(part: String) -> bool:
	return stuck().any(func(s): return str(s.words).contains(part))


func make(use: String, near: Array) -> String:
	return await fs._do({"do": "function", "trade": use, "near": near, "keep_plain": 0})


func say(what: String) -> void:
	f.refresh(false)
	if not QA.has("facts"):
		return
	var C := WhyFacts.of(f, 0)
	print("Small: ---- %s, hour %.1f, day %d: %d families, room %d, stock %s, short '%s', purse %d" % [what, f.day_hour(), Records.today, Play.families(0), int(Play.room_by.get(0, 0)), str(Towns.book(0).stock), str(f.home_short.get(0, "")), int(Towns.book(0).purse)])
	for fam in C.fams:
		var fk := "%s/%d" % [fam.house, fam.floor]
		var h = f.plots.houses.filter(func(q): return f.house_id(q) == str(fam.house))[0]
		for need in fam.needs:
			if not bool(fam.needs[need].met):
				var A := FirstCause.of(C, fam, str(need))
				print("Small:   %s (%s) %s: says '%s'; finder %s sure %s good %s known %s; ate '%s' larder %s fed %s" % [fk, h.get("use", "home"), need, Households.why_not(need, fam.needs[need], f.need_context(need, h)), A.cause, A.sure, A.good, A.known, str(C.T.get("ate_food", {}).get(fk, "")), str(C.T.get("larder", {}).get(fk, [])), str(C.T.get("fed", {}).has(fk))])
	print("Small:   makers' reasons %s" % str((C.work.get("why", []) as Array).map(func(y): return "%s|%s|%s" % [y.id, y.reason, y.words])))
	if QA.has("facts"):
		print("Small:   triangle %s; ready %d" % [str(f.bar_facts(0).stuck), Upgrades.ready.size()])


func run(m) -> void:
	f = m.field
	for i in 6:
		await m.get_tree().process_frame
	fs = start(m)
	for s in STEPS:
		await fs._do(s)
	hours(3)
	await fs._do({"do": "place", "kind": "fish_stall", "at": [60.5, -68.5]})
	say("one stall")
	# nobody fishes yet
	var fam: Dictionary = without("food")[0]
	var c := card(str(fam.house))
	var L := lines(c)
	ok(L.has("Food") and str(L.Food.text).begins_with("Nobody brings in food yet") and not L.Food.disabled, "a stall and nobody who fishes: the card says under Food: %s" % (L.Food.text if L.has("Food") else "nothing"))
	ok(L.has("Shrine") and str(L.Shrine.text).begins_with("No shrine yet"), "under Shrine: %s" % (L.Shrine.text if L.has("Shrine") else "nothing"))
	L.Shrine.pressed.emit()
	ok(f.tool == "place" and f.place_kind == "shrine" and f.game_ui.build_group == "faith", "a click on that has the shrine in hand, from its own drawer: %s, %s, %s" % [f.tool, f.place_kind, f.game_ui.build_group])
	c = card(str(fam.house))
	lines(c).Food.pressed.emit()
	ok(f.tool == "use" and f.picked_house() != null and f.game_ui.function_menu.asked == "fishing", "a click on the food opens a free home with the fishing square marked: %s, %s" % [f.tool, f.game_ui.function_menu.asked])
	ok(texts("food").contains("2 families: Nobody brings in food yet"), "the food number at the top says it too: %s" % texts("food"))
	# find 3: they have bought it, and the seller goes fishing
	ok(await make("fishing", [88, -64]) == "", "a fishing house")
	hours(2.0)
	for i in 30:
		if await make("woodcutter", [74, -58]) == "":
			break
		hours(0.5)
	hours(2.0)
	f.refresh(false)
	# the first-time player's town grew into a Hamlet at this moment: then nobody buys at the maker's door any more (trades.json direct), and food fell from 60% to 0% though there was fish
	var before := without("food").size()
	f.game_ui.update()
	Towns.book(0).level = 2
	f.refresh(false)
	f.game_ui.update()
	ok(f.game_ui.toast_label.text.contains("% to ") and not f.game_ui.toast_label.text.begins_with("Food "), "what falls is said at that moment, with the cause; food does not (GOAL1: fish at home counts, a promise that ends is no fall): %s" % f.game_ui.toast_label.text)
	ok(int(f.food_at_home(0)[0]) > 0 and f.game_ui.bar_parts.food.a.text != "0%", "the food number at the top does not fall to 0%% then: %s" % f.game_ui.bar_parts.food.a.text)
	say("a hamlet")
	ok(without("food").size() > before, "a town that grows to level 2: %d without food before, %d after" % [before, without("food").size()])
	var told := without("food").map(func(q): return str(lines(card(str(q.house))).Food.text) if lines(card(str(q.house))).has("Food") else "nothing")
	ok(told.all(func(t): return t in ["Bought: eaten at sunrise", "The first fish is on its way"]), "each card tells the truth of it: %s" % str(told))
	await make("fishing", [88, -64])
	f.refresh()
	say("the seller fishes")
	ok(said("no seller"), "the list 'Cannot go on' says at once that the stall has lost its seller: %s" % str(stuck().map(func(s): return s.words)))
	hours(2.0)
	f.refresh(false)
	say("later")
	var bought := without("food").filter(func(q): return not (LiveFish.towns[0].larder.get("%s/%d" % [q.house, q.floor], []) as Array).is_empty())
	ok(not bought.is_empty(), "families with fish at home whom the count calls unfed: %d" % bought.size())
	c = card(str(bought[-1].house))
	L = lines(c)
	ok(L.has("Food") and str(L.Food.text) == "Bought: eaten at sunrise" and L.Food.disabled, "their card says so, with nothing to click: %s" % (L.Food.text if L.has("Food") else "nothing"))
	var b := box(c, "food")
	ok(not b.contains("did not reach") and not b.contains("no seller") and b.contains("Bought: eaten at sunrise"), "and the box beside it does not say that it came to nothing: %s" % b)
	var d := Records.today
	while Records.today == d:
		hours(0.5)
	f.refresh(false)
	say("a new day")
	ok(without("food").is_empty(), "at sunrise they ate it: %d without food" % without("food").size())
	# find 1: free plots and no stone
	await fs._do({"do": "brush", "pts": [[85.4, -46.1], [96.7, -52.6], [86.8, -43.3], [99.7, -44.7], [87.2, -39.3], [100.1, -40.8], [87.6, -35.3], [100.6, -36.8]]})
	f.refresh(false)
	ok(not said("No new homes"), "the first six homes need no stone: nothing is said")
	var i := 0
	while Play.families(0) + int(Play.waiting_by.get(0, 0)) < 6 and i < 200:
		hours(0.25)
		i += 1
	f.refresh(false)
	say("six families")
	ok(int(Play.room_by.get(0, 0)) > 0 and str(f.home_short.get(0, "")) == "", "six families, %d plots free, and nobody has been turned away yet" % int(Play.room_by.get(0, 0)))
	ok(said("No new homes: 1 stone missing") or said("No new homes: 1 stone and"), "the list says at once: %s" % str(stuck().map(func(s): return s.words)))
	ok(texts("room").contains("No new homes") and texts("families").contains("No new homes"), "so do the numbers of families and of free plots: %s" % texts("room"))
	ok(texts("approval").contains("Nobody comes: 1 stone"), "and the approval, with a button: %s" % texts("approval").right(120))
	# the third first-time player (30 Dec 2026), who does not point at things: a sign over the free plots
	f.close_picker()
	f.set_tool("select")
	QA.look(m, f._g3(Vector2(84, -52), 0.0), 215.0, -34.0, 95.0)
	f.game_ui.update()
	await m.get_tree().process_frame
	f.game_ui.update()
	await m.get_tree().process_frame
	var sign: WhySign = f.game_ui.why_sign
	ok(sign.visible and sign.F.need.get("stone", []) == [0, 1] and not sign.F.waits, "a sign stands over a free plot: %s at %s" % [str(sign.F.need), str(sign.position)])
	ok(sign.find_children("*", "Label", true, false).any(func(l): return l.text == "No new homes"), "it says so in three words, with pictures")
	f.set_tool("place")
	await m.get_tree().process_frame
	ok(not sign.visible, "it is not in the way while a building is placed")
	f.set_tool("zone")
	await m.get_tree().process_frame
	ok(not sign.visible, "nor does it take the clicks of the Plots tool")
	f.set_tool("select")
	sign.pressed.emit()
	ok(f.tool == "use" and f.game_ui.function_menu.asked == "quarry", "a click on it opens a home with the quarry square marked: %s, %s" % [f.tool, f.game_ui.function_menu.asked])
	f.game_ui.function_menu.asked = ""
	f.close_picker()
	f.set_tool("select")
	var go: Dictionary = f.bar_facts(0).homes.go
	ok(go.get("do", "") == "work" and go.get("use", "") == "quarry", "nobody cuts stone: a click chooses a quarry family: %s" % str(go))
	WhyGo.go(f, go)
	ok(f.tool == "use" and f.game_ui.function_menu.asked == "quarry" and f.picked_house() != null and Uses.can(f.picked_house(), "quarry") == "", "a free home that can do it is open, the square is marked")
	f.choose_function("quarry")
	ok(f.bar_facts(0).homes.go.get("do", "") == "at", "now a click goes to the quarry family: %s" % str(f.bar_facts(0).homes.go))
	# find 2: firewood
	f.game_ui.update()
	ok(f.game_ui.why_sign.F.is_empty() or f.game_ui.why_sign.F.waits, "once somebody cuts it, the sign only says that the next home waits: %s" % str(f.game_ui.why_sign.F))
	var room_was: int = Play.room_by[0]
	Play.room_by[0] = 0
	Play.room = 0
	PlotDraw.mode = "on"                                      # (as in the game; the steps here approve with the brush)
	ok(texts("approval").contains("every approved plot has its house") and texts("approval").contains("Draw more plots") and not texts("approval").contains("brush"), "no plot free: it says so, and opens the tool that draws them: %s" % texts("approval").right(110))
	Play.room_by[0] = room_was
	Play.room = room_was
	PlotDraw.mode = "off"
	# another first-time player's town (30 Dec 2026): three answers for one hunger of families who had only just come
	f.refresh(false)
	var fresh := without("food").filter(func(q): return WhyGo.new_here(LiveFish.towns[0], "%s/%d" % [q.house, q.floor]))
	ok(not fresh.is_empty() and fresh.size() == without("food").size(), "%d families came today and have no food yet" % fresh.size())
	if not fresh.is_empty():
		ok(lines(card(str(fresh[0].house))).Food.text == "Moved in today: eats tomorrow", "the card says so: %s" % str(lines(card(str(fresh[0].house))).Food.text))
		var said := []
		var hh: Array = f.plots.houses.filter(func(h): return f.house_id(h) == str(fresh[0].house))
		var tabs: Dictionary = f.card_tabs(hh[0])
		for k in tabs:
			for blk in tabs[k] if tabs[k] is Array else []:
				for one in blk.get("lines", []) if blk is Dictionary else []:
					said.append(str(one.words))
		ok(said.has("Moved in today, shops from tomorrow") and not said.any(func(w): return w.contains("No food stall")), "so does the family's box, and not 'No food stall to shop at': %s" % str(said))
		for key in ["fish", "food"]:
			var R := {"key": key, "short": fresh.size(), "made": 14.0, "want": 9.0, "stopped": false, "store": 8.0}
			ok(str(ProdFacts.mend([0], R).get("words", "")) == "They moved in today", "the Production screen, %s: no more fishers for that: %s" % [key, str(ProdFacts.mend([0], R))])
		d = Records.today
		while Records.today == d:
			hours(0.5)
		f.refresh(false)
		var last: Dictionary = ProdFacts.rows([0], ["fish"])[0]
		var after := ProdFacts.mend([0], last)
		ok(without("food").is_empty() and int(last.short) > 0 and after.get("words", "") == "They have it by now", "the next morning they have food, and it does not say 'Other food was left over' of the fish itself: %s" % str(after))
	var row: Dictionary = ProdFacts.rows([0], ["wood", "coin"])[0]
	var shown: Dictionary = ProdFacts.rows([0], ["wood", "coin"])[1]
	ok(int(row.store) == int(Towns.book(0).stock.get("wood", 0)) and int(shown.store) == int(Towns.book(0).purse), "in store: the same as the bar at the top: wood %d, coin %d" % [row.store, shown.store])
	Towns.book(0).stock = {"stone": 20, "wood": 40}
	i = 0
	while without("fuel").is_empty() and i < 200:                # (the woodcutter warms so many at his own door; then more families come)
		hours(0.5)
		i += 1
	f.refresh(false)
	say("nine families")
	var cold := without("fuel")
	ok(not cold.is_empty(), "%d without firewood, and there is no wood store" % cold.size())
	c = card(str(cold[0].house))
	L = lines(c)
	ok(L.has("Firewood") and str(L.Firewood.text).begins_with("No wood store yet"), "their card: %s" % (L.Firewood.text if L.has("Firewood") else "nothing"))
	ok(said("no wood store or store house"), "the list calls it what the Build menu calls it: %s" % str(stuck().map(func(s): return s.words)))
	var idle: Dictionary = f.bar_facts(0).stuck.filter(func(s): return str(s.words).contains("no wood store"))[0]
	var there := WhyGo.entry(f, 0, idle.of)
	ok(there.get("do", "") == "place" and there.get("kind", "") == "wood_store", "and its click has one in hand: %s" % str(there))
	var y := {"good": "wood", "name": "firewood", "held": 14, "how": "all", "reason": "enough"}
	ok(str(f.rest_words(y, 0).get("words", "")) == "14 firewood lie here: no wood store yet", "a woodcutter who rests: %s" % str(f.rest_words(y, 0)))
	Towns.book(0).purse = 100
	ok(await fs._do({"do": "place", "kind": "wood_store", "at": [56, -62]}) == "", "a wood store")
	f.refresh(false)
	ok(not said("no wood store"), "as soon as it stands the list says no more that there is none: %s" % str(stuck().map(func(s): return s.words)))
	ok(f.rest_words(y, 0).is_empty(), "and who rests then rests because there is enough")
	# find 4: ready, but nothing to build with
	Towns.book(0).purse = 100
	await fs._do({"do": "place", "kind": "shrine", "at": [62, -54]})
	Upgrades.auto = false                                    # (the player's clicks move the houses up, as in a new game)
	await make("woodcutter", [92, -40])                         # (one cuts too little for nine)
	i = 0
	while Upgrades.ready.is_empty() and i < 200:
		hours(1.0)
		i += 1
	say("ready")
	print("Small: levels %s, needs not met %s" % [str(f.fams_by[0].map(func(q): return int(q.get("level", 1)))), str(f.fams_by[0].map(func(q): return (q.needs as Dictionary).keys().filter(func(n): return not bool(q.needs[n].met))))])
	Towns.book(0).purse = 500
	Towns.book(0).stock = {"stone": 50, "wood": 50}
	ok(not Upgrades.ready.is_empty() and f.ready_words().contains("but lime is missing"), "%d ready and no lime: %s" % [Upgrades.ready.size(), f.ready_words()])
	if not Upgrades.ready.is_empty():
		f.game_ui.toast("nothing")
		f._ready_seen = 0
		f._ready_told = ""
		f._draw_ready_marks()
		ok(f.game_ui.toast_label.text.contains("lime is missing"), "said once: %s" % f.game_ui.toast_label.text)
		f.game_ui.toast("nothing")
		f._ready_seen = 0
		f._draw_ready_marks()
		ok(f.game_ui.toast_label.text == "nothing", "and not again for the next house, while the same is missing")
		c = card(str(Upgrades.ready.keys()[0]))
		ok(c.find_child("Missing", true, false) != null, "the dark bar shows what is missing")
		c.open_side("up", true)
		var gb := c.side.find_child("Build_lime_kiln", true, false) as Button
		ok(gb != null and c.side.find_child("Because", true, false).text == "Nobody makes lime yet", "its box says who is to make it, with a button")
		if gb != null:
			gb.pressed.emit()
			ok(f.tool == "place" and f.place_kind == "lime_kiln", "which has the lime kiln in hand")
		Towns.book(0).stock["lime"] = 50
		ok(f.ready_words().contains("ready to upgrade"), "with lime: %s" % f.ready_words())
		var up := str(Upgrades.ready.keys()[0]) if not Upgrades.ready.is_empty() else ""
		if up != "" and BuildingWorks.on():
			Towns.book(0).purse = 500
			var why: String = f.approve_upgrade(up)
			ok(why == "" and BuildingWorks.has(up) and not BuildingWorks.supplied(up) and Upgrades.said(up) == "Paid. The goods are on their way to the house.", "paid, and its goods are still to be carried: %s %s" % [why, Upgrades.said(up)])
			c = card(up)
			ok((c.find_child("BeingBuilt", true, false) as Button).text == "Level 2: goods on the way", "the card says the same")
	print("Why small: %s" % ("PASS" if fails == 0 else "%d WRONG" % fails))
	m.get_tree().quit(0 if fails == 0 else 1)
