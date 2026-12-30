extends "res://tests/qa/why_town.gd"
## GOAL1 (30 Dec 2026): can a new town be stuck for good without wood? The worst case: six families (the free homes), not one house near the woods, no coin. Then every way out that is left, with the game's own rules.
## START1: with the first store twelve homes can come before that (--nostore: as before), and a second town takes wood from here: its site must wait and say so, until the trading ship has brought some.
##   godot --headless --path godot -- --play --qa=res://tests/qa/no_wood.gd

func run(m) -> void:
	f = m.field
	for i in 6:
		await m.get_tree().process_frame
	fs = start(m)
	await fs._do(STEPS[0])
	await fs._do(STEPS[1])
	var far := []
	var near := []
	for h in f._usable:
		if str(h.kind) == "annex":
			continue
		h["near"] = PlotField.near_dists(h.m)
		(far if Uses.can(h, "woodcutter") != "" else near).append(h)
	print("No wood: %d plots along the lane, %d of them too far from the woods; the stock at the start: %s, purse %d" % [far.size() + near.size(), far.size(), str(Towns.book(0).stock), int(Towns.book(0).purse)])
	far.sort_custom(func(a, b): return (a.m as Vector2).distance_to(Towns.book(0).at) < (b.m as Vector2).distance_to(Towns.book(0).at))
	_mark(far, false)
	f.refresh(false)
	var i := 0
	var most := 6 + Founding.store_homes()
	while Play.families(0) < most and i < 600:
		if i % 40 == 0:
			_box("with %d families" % Play.families(0))
		hours(0.25)
		i += 1
		if i == 40:
			print("No wood: a fishing house: '%s'" % await fs._do({"do": "function", "trade": "fishing", "near": [98, -30], "keep_plain": 0}))
	Towns.book(0).purse = 0
	hours(24.0)
	f.refresh(false)
	_tell("%d families, a day later" % Play.families(0))
	# every family is asked: who can cut wood?
	for h in f.plots.houses:
		if str(h.kind) != "annex" and int(Play.homes.get(Play.plot_id(h), 0)) > 0:
			print("No wood:   house %s: woodcutter %s | quarry %s" % [str((h.m as Vector2).round()), Uses.can(h, "woodcutter"), Uses.can(h, "quarry")])
	for k in ["shrine", "wood_store", "dock", "outpost", "trade_post"]:
		print("No wood:   %s costs %s: %s" % [k, Coin.price(k), Coin.cannot_afford(k, 0)])
	print("No wood: a quarry house: '%s'" % await fs._do({"do": "function", "trade": "quarry", "near": [94, -48], "keep_plain": 0}))
	for day in 4:
		hours(24.0 * 3.0)
		_tell("%d days later" % [3 * day + 3])
	Towns.book(0).stock["wood"] = 0                          # (START1: the last of the first store is spent on something else)
	# way out 1: a new plot near the woods: does anybody come?
	_mark(near.slice(0, 3), false)
	f.refresh(false)
	hours(24.0 * 2.0)
	_tell("three plots near the woods, two days later")
	# way out 2: take back the approval of one house with a family (Shift with the Approve brush)
	var home = null
	for h in f.plots.houses:
		if str(h.kind) != "annex" and int(Play.homes.get(Play.plot_id(h), 0)) > 0:
			home = h
	_mark([home], true)
	f.refresh(false)
	print("No wood: taken back with Shift: is it approved still: %s; families %d, waiting %d" % [str(Play.is_approved(home)), Play.families(0), int(Play.waiting_by.get(0, 0))])
	hours(1.0)
	_tell("one house taken back")
	# way out 3: a second town at the next spring, by land, near other woods: its first six homes are free again
	i = 0
	while int(Towns.book(0).purse) < 30 and i < 80:
		hours(12.0)
		i += 1
	await fs._do({"do": "lane", "pts": [[92, 12], [88, 30], [78, 48], [66, 60]]})
	print("No wood: the second well: '%s'" % await fs._do({"do": "place", "kind": "fountain", "at": [61, 64]}))
	f.refresh()
	var there := f._usable.filter(func(h): return str(h.kind) != "annex" and (h.m as Vector2).distance_to(Vector2(61, 64)) < 40.0)
	_mark(there.slice(0, 8), false)
	f.refresh(false)
	for day in 12:
		hours(24.0 * 2.0)
		if Towns.books.size() > 1 and not f.town_sites().is_empty():
			var st: Dictionary = f.town_sites().values()[0]
			print("No wood: ---- %d days after the second well: it wants %s; '%s'" % [2 * day + 2, Founding.list_words(Founding.wants(st.site)), f.note])
			if day == 4:                                              # what the trading ship would sell, by its own rules
				var post := TradePost.of(Towns.book(0))
				TradePost.change_import(post, "wood", 3)
				Towns.book(0).purse += 45
				print("No wood: (a trade post, 15 wood asked for, and the 45 coin for it) %s" % TradePost.words(TradePost.visit(Towns.book(0))))
		if Towns.books.size() > 1 and Play.families(1) > 0:
			var cut := there.filter(func(h): return Uses.can(h.merged({"near": PlotField.near_dists(h.m)}, true), "woodcutter") == "").size()
			print("No wood: ---- a second town after %d more days: %d families there, %d of its %d plots near woods, first town %d families, purses %d and %d" % [2 * day + 2, Play.families(1), cut, there.size(), Play.families(0), int(Towns.book(0).purse), int(Towns.book(1).purse)])
			break
	_tell("at the end")
	print("No wood: books %s" % str(Towns.books.keys().map(func(k): return [k, str(Towns.book(k).name), Towns.book(k).stock, int(Towns.book(k).purse), Play.families(k)])))
	m.get_tree().quit()


func _mark(list: Array, back: bool) -> void:
	f._hover_ok = true
	for h in list:
		f._hover = h.m
		var r = Play.cfg.approve.radius
		Play.cfg.approve.radius = 0.5
		f._paint(back)
		Play.cfg.approve.radius = r


func _box(what: String) -> void:
	for r in GoalBox.rows(f, f.bar_facts(0).homes):
		print("No wood:   the box, %s: '%s' [%s] %s" % [what, r.words, r.tip, r.go])


func _tell(what: String) -> void:
	_box(what)
	var woods := 0
	for h in f.plots.houses:
		if str(h.kind) != "annex" and int(Play.homes.get(Play.plot_id(h), 0)) > 0 and Uses.can(h, "woodcutter") == "":
			woods += 1
	print("No wood: ---- %s: %d families, %d wait, %d free plots, %d homes that could cut wood, stock %s, purse %d, approval %d; %s" % [what, Play.families(0), int(Play.waiting_by.get(0, 0)), int(Play.room_by.get(0, 0)), woods, str(Towns.book(0).stock), int(Towns.book(0).purse), int(f.approval_by.get(0, {}).get("score", 0)), str(f.home_lack(0))])
