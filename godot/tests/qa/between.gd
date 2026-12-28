extends RefCounted
## REV1 (28 Dec 2026): faults that lay between two new things, each of which was in order by itself. One part for each that was mended.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/between.gd [--parts=RAMP_AND_WALL]
## Prints what is wrong, then "Between: N checks, M wrong".
const QA := preload("res://tests/qa/qa.gd")
var m
var f
var checks := 0
var bad := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	bad += 0 if ok else 1
	print("Between %s: %s" % ["ok" if ok else "WRONG", what])


func frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func parts() -> Array:
	return ["RAMP_AND_WALL", "LANE_GONE", "FULL_BAR", "ENOUGH_SAID"]


func run(main) -> void:
	m = main
	f = m.field
	m.get_viewport().disable_3d = true
	PlotField.spread = true
	MoversView.on = true
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	for t in Towns.ids():
		Towns.book(t).purse = 9000
		for g in ["stone", "wood", "lime"]:
			Stock.put(Towns.book(t), g, 300, "test")
	await frames(20)
	f.finish_steps()
	var want := QA.arg("parts").split(",", false)
	for p in parts() if want.is_empty() else Array(want):
		await call("_" + p)
	print("Between: %d checks, %d wrong" % [checks, bad])
	m.get_tree().quit(0 if bad == 0 else 1)


## Somewhere round the towns where this kind can stand.
func place(kind: String) -> Dictionary:
	for t in Towns.ids():
		f.show_town(t)
		for r in range(8, 170, 5):
			for k in 24:
				var at: Vector2 = f.place_spot(kind, (Towns.book(t).at as Vector2) + Vector2.from_angle(TAU * k / 24.0) * r)
				if f.place_service(kind, at, false, true) == "" and f.place_service(kind, at) == "":
					return f.services[-1]
	return {}


## A boat ramp that the masons are still laying has no line of its own, as a quay or a breakwall has: the Breakwall tool asked for it, gave up in the middle, and a wall could go anywhere, through the ramp too.
func _RAMP_AND_WALL() -> void:
	var s := place("slipway")
	check(not s.is_empty() and s.has("site"), "a boat ramp is being laid")
	if s.is_empty():
		return
	var sh: PackedVector2Array = PackedVector2Array(PlotField.service_shape(s, 0.5))
	var c := Vector2.ZERO
	for p in sh:
		c += p / sh.size()
	var side := ((s.dir as Vector2) if s.has("dir") else (c - (s.at as Vector2)).normalized()).orthogonal()
	var line := [c - side * 7.0, c + side * 7.0]
	var why = f.wall_check(line)
	check(str(why) != "" and why != null, "a breakwall through it is refused: '%s'" % str(why))
	var half := str(why)
	s.erase("site")
	check(str(f.wall_check(line)) == half, "for the same reason as when it stands: '%s'" % str(f.wall_check(line)))
	f.remove_service(s.at, s)


## A lane is deleted, and the town follows a little later (v1.515): meanwhile everybody on the other lanes must stand where he stood. The lanes' heights went by number, and each lane had the next one's.
func _LANE_GONE() -> void:
	f.finish_steps()
	var were := []                                             # [a place on a lane, the height there]
	for li in range(1, f.plots.lines.size()):
		var L: Dictionary = f.plots.lines[li]
		for i in range(3, L.pts.size() - 3, 4):
			if L.pts[i].distance_to(f.plots.lines[0].pts[0]) > 25.0:
				were.append([L.pts[i], f.stand_height(L.pts[i])])
	var gone: Dictionary = f.plots.paths[0].duplicate(true)
	var n: int = f.plots.paths.size()
	f.plots.remove_path(0)
	f.refresh_soon(true)
	check(f.town_behind() and f.plots.lines.size() == n - 1, "a lane of %d is deleted, and the town follows a little later" % n)
	for when in ["in the same picture", "some pictures later", "when it has followed"]:
		var most := 0.0
		var off := 0
		for w in were:
			if f.plots.lane_dist(w[0]) > 0.5:                   # (it was on the one that went)
				continue
			var d := absf(f.stand_height(w[0]) - float(w[1]))
			most = maxf(most, d)
			off += int(d > 0.3)
		check(off <= (0 if when != "when it has followed" else were.size() / 20), "%s: of %d places on the other lanes %d are at another height (at most %.2f m)" % [when, were.size(), off, most])
		if when == "in the same picture":
			await frames(3)
		else:
			f.finish_steps()
	f.plots.paths.append(gone)
	f.refresh(true)
	await frames(10)


## A big town has boats of every kind, thousands in store and a town's name in its bar: Menu and Map must still be on the screen.
func _FULL_BAR() -> void:
	var ui = f.game_ui
	for id in ui.bar_parts:
		ui._bar_set(str(id), "888", "/88")
	for how in ["with numbers as they are", "with the longest numbers"]:
		if how == "with numbers as they are":
			ui.update()
		else:
			for id in ui.bar_parts:
				ui._bar_set(str(id), "8888" if id in TownBar.cfg.right else "88", "/8" if not id in TownBar.cfg.right else "")
			ui._bar_fit()
		await frames(3)
		var right: float = ui.map_btn.get_global_rect().end.x
		check(right <= ui.get_viewport().get_visible_rect().size.x and ui.town_btn.size.x >= float(TownBar.cfg.plate_least), "%s: Map ends at %d of %d, the name plate is %d wide" % [how, right, ui.get_viewport().get_visible_rect().size.x, ui.town_btn.size.x])
	ui.update()
	await frames(3)


## New furniture makers: "Made 20, wanted 35, short by 15" and beside it "Enough is made". The makers were enough, what they had made was not.
func _ENOUGH_SAID() -> void:
	CardKit.ready()
	var found := {}
	for t in Towns.ids():
		for key in ProdFacts.keys([t], "level"):
			var more := FixFacts.reason([t], {"key": key, "short": 3.0, "made": 30.0, "want": 30.0})
			if str(more.get("why", "")) == "enough":
				found[key] = str(FixFacts.reason([t], {"key": key, "short": 3.0, "made": 20.0, "want": 35.0}).words)
	print("Between: ", found)
	check(not found.is_empty() and not "Enough is made" in found.values(), "less made than wanted: it does not say that enough is made")
