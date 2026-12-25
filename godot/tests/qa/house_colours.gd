extends "res://tests/qa/stories.gd"
## A2 (v1.341): a house always takes its new trade colour. Every house of a small town is changed from one trade to another, for every pair
## of trades whose names begin with the same letter (woodcutter and winemaker, fishing and fibre gatherer ...), and between poor, middle
## and rich. Each time every house must be built anew in the new trade's colour, or the new wealth. No clicks, so no window is needed:
##   godot --headless --path godot -- --play --plotdraw --askplots --qa=res://tests/qa/house_colours.gd


func run(main) -> void:
	m = main
	f = m.field
	await _town([SHORE])
	await _draw_quick(_along(0, 24, 60, 1.0))
	f.zd_approve(PlotDraw.all_houses())
	Play.ready()
	Play.cfg.arrivals.first_families = 200
	await _days(3)
	Play.colours = true
	f.refresh()
	f.finish_steps()
	var homes: Array = f.plots.houses.filter(func(h): return h.kind != "annex")
	check(homes.size() >= 5, "only %d houses" % homes.size())
	var base: Array = f.plots.houses.map(func(h): return str(h.key).get_slice("@", 0))   # each house's label before the redraw adds to it
	var show := func() -> void:
		for i in base.size():
			f.plots.houses[i].key = base[i]
		f._sync_houses()
	var nodes := func() -> Array:
		return homes.map(func(h): return f.house_nodes.get(h.key))
	if QA.arg("shot") != "":                                  # --shot=<file>: a picture of them all just after woodcutters became winemakers (use --nostages)
		for use in ["woodcutter", "winemaker"]:
			for h in homes:
				h.use = use
				h["level"] = 2                                    # (plastered: a level 1 house shows its trade on its shutters only)
			show.call()
		QA.prep(m, 11.0)
		f.set_tool("select")
		QA.look(m, Vector3(91, f.height(91, -33), -33), 75.0, -30.0, 48.0, 45.0)
		await QA.snap(m, QA.arg("shot"), 12)
		m.get_tree().quit()
		return
	var pairs := 0
	var kinds: Array = Uses.cfg.uses.keys().filter(func(k): return Trades.cfg.colours.has(k))
	for a in kinds:
		for b in kinds:
			if a == b or str(a).left(1) != str(b).left(1):
				continue
			pairs += 1
			for h in homes:
				h.use = a
			show.call()
			var was: Array = nodes.call()
			for h in homes:
				h.use = b
			show.call()
			for i in homes.size():
				var h: Dictionary = homes[i]
				if f.house_nodes.get(h.key) == was[i]:
					fails.append("%s to %s: the house at %s is still the old one" % [a, b, str((h.m as Vector2).round())])
				elif not _shows(h, str(b)):
					fails.append("%s to %s: the house at %s has another colour" % [a, b, str((h.m as Vector2).round())])
	for h in homes:
		h.use = "home"
	var bands := ["poor", "middle", "rich"]
	for a in bands:
		for b in bands:
			if a == b:
				continue
			pairs += 1
			for h in homes:
				h.wealth = a
			show.call()
			var was: Array = nodes.call()
			for h in homes:
				h.wealth = b
			show.call()
			for i in homes.size():
				var h: Dictionary = homes[i]
				if f.house_nodes.get(h.key) == was[i] or str(f.house_drawn[h.key].spec.wealth) != b:
					fails.append("%s to %s: the house at %s is still the old one" % [a, b, str((h.m as Vector2).round())])
	print("House colours: %d houses, %d changes, %s" % [homes.size(), pairs, "all shown: PASS" if fails.is_empty() else "FAIL: %d not shown; %s" % [fails.size(), "; ".join(fails.slice(0, 6))]])
	m.get_tree().quit(0 if fails.is_empty() else 1)


## Is this house drawn in one of the shades of that trade?
func _shows(h: Dictionary, trade: String) -> bool:
	var spec: Dictionary = f.house_drawn[h.key].spec
	var tint: Color = spec.tint
	var ls: String = f.look_stone(h)
	var wt := Origins.tint(ls, float(Origins.cfg.looks.get("wall_mix", 0.0))) if ls != "" else Color.WHITE
	for avoid in [-1, 0, 1, 2, 3, 4, 5, 100, 101, 102, 103]:
		var c: Color = Trades.colour(trade, int(h.seed), avoid).tint
		if (c * wt).is_equal_approx(tint):
			return true
	return false
