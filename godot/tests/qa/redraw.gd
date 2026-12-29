extends "res://tests/qa/stories.gd"
## A5: the picture check on a late save, for before each release: is everything drawn as it should be after each kind of change? The game skips
## drawing what has not changed; here, after every change, all of it is drawn again and compared (lanes, yards, buildings, plants, ground, trees),
## and every house is held against what it should be now (plot_field.gd houses_stale). It needs a window: without one Godot forgets where each
## plant and stone stands, and there is nothing to compare.
##   bash tools/run/redraw_check.sh [SLOT]

var rows := []


func run(main) -> void:
	m = main
	f = m.field
	preload("res://scripts/step_works.gd").at_once()           # (ST1: they stand at once here, as before; step by step: step_works.gd)
	Play.ready()
	Play.cfg["autosave"] = false
	m.get_viewport().disable_3d = true                        # (what is drawn is compared, not the picture; without a graphics card that takes seconds)
	f.finish_steps()
	var t0 := Time.get_ticks_msec()
	var towns: Array = Towns.ids()
	for tid in towns:                                         # so that nothing here fails for want of coin or stone
		var b := Towns.book(tid)
		b.purse = 9000
		for g in ["stone", "wood", "lime"]:
			b.stock[g] = 500
	await _change("the town as it was saved", func(): f.refresh())
	# trades: houses of every town go from one trade to another that begins with the same letter, and back
	var pairs := [["woodcutter", "winemaker"], ["workshop", "woodcutter"], ["fishing", "fibre_gatherer"], ["shop", "shellfish"], ["clothing_workshop", "clay_digger"],
		["osteria_house", "olive_grower"]]
	for i in pairs.size():
		for use in pairs[i]:
			await _change("a trade: %s" % use, func(): _give(towns[i % towns.size()], use))
	for d in 2:
		await _change("a day passes", func(): _day())
	# a lane, a shape drawn along it, its houses approved, families, and the shape taken back
	var lane := _free_lane()
	if not lane.is_empty():
		await _change("a lane is finished", func():
			f.set_tool("draw")
			f.drawing = lane
			f.finish_path()
			f.finish_steps())
		var li: int = f.plots.lines.size() - 1
		await _change("a shape is ticked", func(): await _draw_quick(_along(li, 4, 36, 1.0)))
		await _change("its houses are approved", func(): f.zd_approve(PlotDraw.all_houses()))
		await _change("a day passes", func(): _day())
		await _change("undo", func(): f.zd_undo())
		f.set_tool("select")
	await _stairs()
	await _change("a cistern is placed", func(): _anywhere("cistern"))
	var piazza = null
	for s in f.services:
		if Towns.is_well(str(s.kind)):
			piazza = s
	await _change("a piazza is raised", func(): f.nudge_piazza(piazza, true))
	await _change("a piazza is lowered", func(): f.nudge_piazza(piazza, false))
	if not lane.is_empty():
		await _change("the lane is taken away", func():
			f.plots.remove_path(f.plots.paths.size() - 1)
			f.refresh())
	await _change("terrace walls are built", func(): await _walls())         # K7: beside the houses, on the open hill, and one above the other
	await _change("a day passes", func(): _day())
	await _change("they are pulled down", func():
		for w in Terraces.walls.duplicate():
			f.terraces().pull_down(w)
		f.terrace_view.all_now())
	await _change("a day passes", func(): _day())
	var worst := 0
	for r in rows:
		worst = maxi(worst, r[1])
	print("(and %d heights kept for the ways)" % f.spots_looked)
	print("Redraw check: %d changes, %d houses looked at in all, %d fault%s, %.0f s: %s" % [rows.size(), f.f2_houses, f.f2_faults.size(),
		"" if f.f2_faults.size() == 1 else "s", (Time.get_ticks_msec() - t0) / 1000.0, "PASS" if f.f2_faults.is_empty() and f.f2_houses > 0 else "FAIL"])
	m.get_tree().quit(0 if f.f2_faults.is_empty() and f.f2_houses > 0 else 1)


func _change(what: String, act: Callable) -> void:
	f.set_meta("f2_label", what)
	var faults: int = f.f2_faults.size()
	var t := Time.get_ticks_msec()
	await act.call()
	f.finish_steps()
	await _frames(1)
	rows.append([what, Time.get_ticks_msec() - t])
	print("Redraw check: %-30s %5d ms  %s" % [what, rows[-1][1], "as it should be" if f.f2_faults.size() == faults else "%d FAULTS" % (f.f2_faults.size() - faults)])


## A house of this town is given that trade, as with the picker.
func _give(tid: int, use: String) -> void:
	for h in f.plots.houses:
		if h.kind == "annex" or h.has("cottage") or int(Play.home_town.get(f.house_id(h), -1)) != tid:
			continue
		if not str(h.use) in ["home", "woodcutter", "winemaker", "workshop", "fishing", "fibre_gatherer", "shop", "shellfish", "clothing_workshop", "clay_digger",
				"osteria_house", "olive_grower"]:
			continue
		f.picked = h.m
		f.choose_function(use)
		return


func _day() -> void:
	var tick := float(Coin.cfg.rent.every_seconds) / 60.0
	var was: int = Coin.rent_days
	for i in 200:
		if Coin.rent_days != was:
			break
		f._play_tick(tick)


## A straight lane of about 40 m from a town's own lane out over free ground.
func _free_lane() -> Array:
	for li in f.plots.lines.size():
		var L: Dictionary = f.plots.lines[li]
		for i in [L.pts.size() - 1, 0, L.pts.size() / 2]:
			for k in 16:
				var to: Vector2 = L.pts[i] + Vector2.from_angle(TAU * k / 16.0) * 40.0
				var ok := true
				for t in range(3, 20):
					var q: Vector2 = (L.pts[i] as Vector2).lerp(to, t / 19.0)
					var y := PlotField.height(q.x, q.y)
					ok = ok and y > 1.0 and absf(y - PlotField.height(L.pts[i].x, L.pts[i].y)) < 9.0 and f.plots.lane_dist(q) > (4.0 if t > 4 else 0.0)
					for h in f.plots.houses:
						ok = ok and (h.c as Vector2).distance_to(q) > 12.0
					for s in f.services:
						ok = ok and (s.at as Vector2).distance_to(q) > 16.0
				if ok:
					return [L.pts[i], (L.pts[i] as Vector2).lerp(to, 0.5), to]
	return []


func _anywhere(kind: String) -> void:
	for s in f.services.duplicate():
		for k in 48:
			if f.place_service(kind, (s.at as Vector2) + Vector2.from_angle(k * 0.7) * (18.0 + k)) == "":
				f.refresh(false)
				return


## K7: six terrace walls where the hill has room for them, the first three as near to houses as they may stand.
func _walls() -> void:
	var T: TerraceTool = f.terraces()
	T.town = 0
	var spots := []
	for h in f.plots.houses:
		for k in 8:
			spots.append((h.m as Vector2) + Vector2.from_angle(k * TAU / 8.0) * 14.0)
	for w in 200:
		spots.append(Vector2(-120 + (w * 37) % 240, -120 + (w * 61) % 240))
	var near := 0
	for i in spots.size():
		if Terraces.walls.size() >= 6 or near >= 3 and i < spots.size() - 200:
			continue
		if not PlotField.height(spots[i].x, spots[i].y) > 1.5 or T.not_here(spots[i]) != "":
			continue
		var s := Terraces.snap(spots[i])
		var d := Terraces.Draft.new(s.at, Terraces.town_stop(f, s.at, 90.0), s.K)
		var P := d.to(Terraces.run(s, true, 24.0)[-1])
		if P.ok and T.build(P) == "":
			near += int(i < spots.size() - 200)
	f.terrace_view.all_now()
	print("Redraw check: %d terrace walls, %d of them beside houses" % [Terraces.walls.size(), near])


## N5c: stairs he places and steps he makes a ramp of: what is drawn anew goes by narrower keys since then, and it is spread over pictures.
func _stairs() -> void:
	var T = load("res://tests/qa/stairs_stop.gd").new()
	T.m = m
	T.f = f
	var was := PlotField.spread
	PlotField.spread = true
	f.set_tool("logistics")
	var S = f.stairs()
	S.on = true
	S.patience_ms = 1000.0
	for kind in ["pad", "quay", "lane", "terrace"]:
		var spots: Array = T.places(kind, 1)
		if spots.is_empty():
			continue
		await _change("stairs at %s" % T.KINDS[kind], func(): S.build(spots[0][2]))
		await _change("taken away", func(): S.remove(S.Own.made[-1]))
	S.on = false
	T.find_ramp()
	if not T.ramp_at.is_empty():
		var q: Array = f.ramps()._steps_shape(T.ramp_at.w)
		var mid := Vector2.ZERO
		for p in q[0]:
			mid += p / q[0].size()
		f.ramps().on = true
		for what in ["steps are made a ramp", "and steps again"]:
			f._hover = mid
			f._hover_ok = true
			f._ray = [Vector3(mid.x, PlotField.height(mid.x, mid.y) + 50.0, mid.y), Vector3.DOWN]
			var n: int = Ramps.made.size()
			await _change(what, func(): f.ramps().click())
			if Ramps.made.size() == n:
				print("Redraw check: no change there: ", f.note)
		f.ramps().on = false
	S.patience_ms = float(S.Own.cfg.patience)
	PlotField.spread = was
	f.set_tool("select")
