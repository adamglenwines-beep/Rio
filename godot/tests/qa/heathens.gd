extends RefCounted
## HEATHEN1: a real town of a game begun as HEATHENS!, played from the first day without shrine, chapel or church (tests: the scripted game with --begin=faith:none --pdsave=<slot>). In a real window: does any card, number, goal
## or hint still speak of Faith; does the town become a Borgo by the game's own count; can a shrine still be built, and does it change nothing. The same town with Faith put back is the counter-check.
##   godot --path godot --resolution 1600x900 -- --play --plotdraw --askplots --qasave=<slot> --qa=res://tests/qa/heathens.gd [--out=<dir>]
## The town gets what the scripted game does not give it, and this job does not change: the piazza's size is not counted, and it is handed its Portoro. It saves nothing.
const QA := preload("res://tests/qa/qa.gd")
var m
var f
var ui: GameUI
var fails := 0
var holy := RegEx.create_from_string("(?i)faith|shrine|chapel|church")


func ok(yes: bool, what: String) -> void:
	print("Heathens: %s %s" % ["ok:  " if yes else "WRONG:", what])
	fails += 0 if yes else 1


func frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func snap(name: String) -> void:
	if QA.arg("out") != "":
		await QA.snap(m, "%s/%s.png" % [QA.arg("out"), name], 6)


## Every word on this part of the screen, with what the pointer would say.
func words(n: Node) -> Array:
	var out := []
	for c in [n] + n.find_children("*", "Control", true, false):
		if c is Label or c is Button or c is RichTextLabel:
			out.append(str(c.text))
		if c is Control:
			out.append(str(c.tooltip_text))
	return out


func speaks(all: Array) -> Array:
	var out := {}
	for w in all:
		for l in str(w).split("\n"):
			if holy.search(l) != null:
				out[l.left(110)] = true
	return out.keys()


func turn() -> void:
	f._households_turn()
	ui.update()
	await frames(4)


## All that is said of this town: the top bar with its hovers, the goal box, the town's panel, and the card of every house.
func said(tid: int, tag: String) -> Dictionary:
	var out := {}
	var bar := []
	for id in ui.bar_items:
		if (ui.bar_items[id] as Control).visible:
			ui._bar_fill_hover(id)
			bar.append_array(words(ui.bar_items[id]))
			bar.append_array(words(ui.hover_box))
			if str(id) in ["approval", "water", "food", "fuel", "faith"]:
				bar.append(ui.detail(str(id)))
	out["the top bar"] = speaks(bar)
	out["the goal box"] = speaks(words(ui.goal_card))
	for s in f.services:
		if Towns.is_well(str(s.kind)) and int(s.get("town", 0)) == tid:
			f._fill_service_popup(s)
			await frames(3)
			out["the town's panel"] = speaks(words(f.picker_box))
	await snap(tag + "-panel")
	f.close_picker()
	var cards := []
	var n := {}
	for h in f.plots.houses:
		if str(h.kind) == "annex" or not h.has("pid") or int(h.get("town", 0)) != tid:
			continue
		f.picked = h.m
		f._fill_picker()
		await frames(2)
		cards.append_array(words(f.picker_box))
		cards.append(f.house_lines(h))
		var l := int(h.get("level", 1))
		if not n.has(l):
			await snap("%s-house-%d" % [tag, l])
		n[l] = int(n.get(l, 0)) + 1
	f.close_picker()
	out["the house cards"] = speaks(cards)
	print("Heathens: houses looked at, by level: %s; %d words" % [str(n), cards.size()])
	return out


func run(main) -> void:
	m = main
	f = m.field
	ui = f.game_ui
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	m.sun_follows = false
	m._set_time(11.0)
	await frames(6)
	f.finish_steps()
	await frames(20)
	var tid := 0
	Towns.active = tid
	var b := Towns.book(tid)
	var F := Households
	ok(GameStart.heathens(), "the save is a game of HEATHENS!")
	ok(not f.services.any(func(s): return F.for_looks(str(s.kind))), "nobody ever built a shrine, a chapel or a church here")
	await turn()
	print("Heathens: %s, level %d, %d families, approval %s" % [b.name, int(b.level), Play.families(tid), str(f.shown_approval())])
	ok(not (ui.bar_items["faith"] as Control).visible and (ui.bar_items["fuel"] as Control).visible, "Faith is gone from the top bar, the rest is there")
	await snap("town")
	var S := await said(tid, "heathens")
	for k in S:
		ok((S[k] as Array).is_empty(), "%s say nothing of Faith %s" % [k, str(S[k])])
	b.goal = Coin.goals_of().size()
	b.level = 1
	Towns.cfg.piazza["counts"] = true
	ui.update()
	await frames(4)
	ok(speaks(words(ui.goal_card)).is_empty(), "nor does the box for the next level: %s" % ui.goal_head.text)
	await snap("next-level")

	# --- the town's level, by the game's own count
	Towns.cfg.piazza["counts"] = false
	var want := Towns.level_portoro(1, 5)
	b.stock["stone"] = int(b.stock.get("stone", 0)) + want
	Origins.heap(b)[str(Origins.cfg.luxury.origin)] = want
	var had: Dictionary = b.duplicate(true)
	await turn()
	ok(Towns.level_name(int(b.level)) in ["Borgo", "Città"], "it becomes a %s: %s" % [Towns.level_name(int(b.level)), str(f.town_counts(tid))])
	await snap("borgo")

	# --- the counter-check: the same town with Faith
	GameStart.now.faith = "yes"
	b.level = 1
	b.stock = had.stock.duplicate(true)
	await turn()
	ok(int(b.level) == 1 and (ui.bar_items["faith"] as Control).visible, "with Faith the same town stays a %s and has its number again" % Towns.level_name(int(b.level)))
	var with_ := await said(tid, "faith")
	ok(not (with_["the house cards"] as Array).is_empty() and not (with_["the town's panel"] as Array).is_empty() and not (with_["the top bar"] as Array).is_empty(), "(and this check does find the words where they are)")
	var ap_with := int(f.approval_by[tid].score)
	GameStart.now.faith = "none"
	b.level = int(had.level)
	await turn()

	# --- a shrine, for its looks
	await turn()
	var idle := [int(f.approval_by[tid].score), float(f.town_sum[tid].wealth), str(f.town_sum[tid].needs)]
	await turn()
	var before := [int(f.approval_by[tid].score), float(f.town_sum[tid].wealth), str(f.town_sum[tid].needs)]
	b.purse = 999
	var why := "no room"
	var c: Vector2 = b.at
	for r in range(20, 90, 5):
		for k in 24:
			if why != "":
				why = f.place_service("shrine", c + Vector2.from_angle(TAU * k / 24.0) * r)
	f.finish_steps()
	await turn()
	ok(why == "" and str(f.services[-1].kind) == "shrine", "a shrine can be built %s" % why)
	var after := [int(f.approval_by[tid].score), float(f.town_sum[tid].wealth), str(f.town_sum[tid].needs)]
	if before != after:
		print("Heathens: looked at twice before it: %s\nHeathens: then %s\nHeathens: after it %s\nHeathens: %s" % [str(idle), str(before), str(after), str(f.shown_approval())])
	ok(before == after, "it changes neither approval nor any need (approval %d; with Faith and no shrine %d)" % [before[0], ap_with])
	f._fill_service_popup(f.services[-1])
	await frames(3)
	ok(not str(words(f.picker_box)).to_lower().contains("faith") and str(words(f.picker_box)).to_lower().contains("decoration"), "its card: %s" % str(words(f.picker_box)).left(160))
	await snap("shrine-card")
	f.close_picker()
	f.set_tool("place")
	ui.build_group = "faith"
	ui.cards_open = true
	await turn()
	var cards := []                                            # (what is on the screen: the Test tools' own words are not the game's)
	for c2 in ui.find_children("*", "Control", true, false):
		if c2.is_visible_in_tree() and ("%s %s" % [c2.get("text"), c2.tooltip_text]).to_lower().contains("faith"):
			cards.append(c2.name)
	ok(cards.is_empty(), "the Build menu does not say Faith %s" % str(cards))
	await snap("build-menu")
	print("Heathens: %d wrong" % fails)
	m.get_tree().quit(1 if fails > 0 else 0)
