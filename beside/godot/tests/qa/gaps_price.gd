extends "res://tests/qa/gaps.gd"
## FIX1 (28 Dec 2026): what a gap costs is what its small picture says: every gap of the town, every filling it offers, the numbers read off the button, the button pressed twice in a row, then all of it taken back. (In an
## early test of v1.495 two stones went where the price said one.) The game's clock stands still, so that nothing else in the town takes a stone meanwhile.
##   --play --plotdraw --askplots --qa=res://tests/qa/gaps_price.gd --qasave=late        (without a window)
func run(m_) -> void:
	m = m_
	f = m.field
	P = m.play("play_test")
	G = f.gaps()
	await frames(12)
	f.set_speed("paused")
	f.finish_steps()
	for t in Towns.books:
		Towns.book(int(t)).stock["stone"] = 400
		Towns.book(int(t)).purse = 5000
	f.set_tool("gaps")
	var tried := 0
	var stones := {}
	for g in find():
		if str(g.why) != "" or (g.open as Array).is_empty():
			continue
		var q := spot(g)
		for what in G.offers(float(g.area), q):
			var L: Dictionary = G.ground.look(q, 1.0e6)
			if not L.has("poly"):
				continue
			G.ground.plan(L)
			if str(L.why) != "":
				continue
			G.open(L)
			var b := f.game_ui.get_node("GapPanel").find_child("Fill_" + str(what), true, false) as Button
			if b == null or b.disabled:
				G.close()
				continue
			var said := {"coin": 0, "stone": 0}
			var pics := b.find_children("*", "TextureRect", true, false).filter(func(p): return p.texture in [GameUI.icon("coin"), GameUI.icon("stone")])
			for p in pics:
				said["coin" if p.texture == GameUI.icon("coin") else "stone"] = int((p.get_parent().get_child(p.get_index() + 1) as Label).text)
			var all := {}
			for t in Towns.books:
				all[t] = [int(Towns.book(int(t)).purse), int(Towns.book(int(t)).stock.stone)]
			var others: Dictionary = stone_out()
			b.pressed.emit()
			if is_instance_valid(b):
				b.pressed.emit()                                      # (a hasty second click)
			await frames(2)
			var own: Dictionary = G.Fills.at(q)
			if own.is_empty():
				say(false, "%s was not built: %s" % [what, f.note])
				continue
			var coin := 0
			var stone := 0
			for t in all:
				coin += int(all[t][0]) - int(Towns.book(int(t)).purse)
				stone += int(all[t][1]) - int(Towns.book(int(t)).stock.stone)
			tried += 1
			stones[said.stone] = int(stones.get(said.stone, 0)) + 1
			if coin != said.coin or stone != said.stone:
				say(false, "%s in %.2f m2: the button says %s, %d coin and %d stone went (%s, before %s)" % [what, own.area, said, coin, stone, stone_out(), others])
			G.take_back()
			await frames(2)
			var back := true
			for t in all:
				back = back and int(Towns.book(int(t)).purse) == int(all[t][0]) and int(Towns.book(int(t)).stock.stone) == int(all[t][1])
			if not back:
				say(false, "%s: not all of it came back" % what)
	say(tried >= 20, "%d fillings bought for what the button says; stones: %s" % [tried, stones])
	print("Gaps price: %d wrong" % bad)
	m.get_tree().quit(1 if bad > 0 else 0)
