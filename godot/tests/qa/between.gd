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
	return ["RAMP_AND_WALL"]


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
