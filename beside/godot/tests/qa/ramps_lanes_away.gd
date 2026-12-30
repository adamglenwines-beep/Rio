extends RefCounted
## R2 (try 3, 26 Dec 2026): a lane at a ramp taken away again with the game's own Delete tool, at fourteen places: the lane that met the steps before they
## became a ramp, and the one that was led to the ramp's foot. No script error (a deletion made thousands of them, and stops the game when it is
## played from the editor), the ramp still the very same, one flight of steps when it is clicked away; and from a lane led to its foot people go up
## the ramp, not over the piazza's wall beside it. No window needed, under two minutes:
##   godot --headless --path godot -- --play --qa=res://tests/qa/ramps_lanes_away.gd
## Prints what failed, then "Lanes away from ramps: N checks, M failed".
const PLACES := [Vector2(81.1, -60.6), Vector2(40.6, -114.9), Vector2(46.8, -81.7), Vector2(85.0, -54.4), Vector2(21.2, -154.6), Vector2(49.6, -131.4), Vector2(21.2, -133.8),
	Vector2(58.4, 47.6), Vector2(38.4, -114.2), Vector2(25.4, -132.5), Vector2(49.3, -127.4), Vector2(48.2, -96.5), Vector2(41.8, 68.6), Vector2(61.2, -18.4)]


## Counts the script errors while it listens.
class Ear extends Logger:
	var heard := 0
	var first := ""
	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == Logger.ERROR_TYPE_SCRIPT:
			heard += 1
			if first == "":
				first = "%s:%d %s %s" % [file, line, code, rationale]


var m
var f
var checks := 0
var bad := 0
var kept := 0
var ear := Ear.new()


func run(main) -> void:
	m = main
	f = m.field
	preload("res://scripts/step_works.gd").at_once()           # (ST1: they stand at once here, as before; step by step: step_works.gd)
	m.get_viewport().disable_3d = true
	OS.add_logger(ear)
	await _frames(4)
	var made := 0
	for i in PLACES.size():
		made += int(await _one(PLACES[i], [0.4, -0.4, 0.0, 0.8][i % 4]))
	check(made >= 12, "a ramp at twelve places or more (%d)" % made)
	check(kept >= 6, "the lane that met the steps still counts for the piazza's shape (at %d places)" % kept)
	OS.remove_logger(ear)
	print("Lanes away from ramps: %d checks, %d failed" % [checks, bad])
	m.get_tree().quit(0 if bad == 0 else 1)


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		bad += 1
		print("FAILED: %s (the game says: %s)" % [what, f.game_ui.toast_label.text])


func _frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func _one(at: Vector2, way: float) -> bool:
	f.set_tool("select")
	f.new_game()
	Households.cfg.springs[PlotField.land] = [[at.x, at.y]]
	f.place_service("fountain", at)
	Towns.book(0).purse = 9000
	f.refresh()
	f.finish_steps()
	await _frames(2)
	var name := str(at)
	if f.services.is_empty() or f.pad_stairs(f.services[0]).is_empty():
		return false
	var s: Dictionary = f.services[0]
	ear.heard = 0
	ear.first = ""
	# the lane that is there first
	var st: Array = f.pad_stairs(s)[0]
	await _lane([st[0], st[0] + st[3] * 6.0, st[0] + (st[3] * 14.0).rotated(way)])
	var had: int = f.plots.paths.size()
	if f.pad_stairs(s).size() != 1:
		return false
	await _click(f.pad_stairs(s)[0][2], f.pad_stairs(s)[0][0])
	if f.ramps().on_ground().is_empty():
		return false
	var was := Ramps.shape(f.ramps().on_ground()[0])
	if had > 0:
		await _delete(st[0] + st[3] * 6.0)
		check(f.plots.paths.size() == had - 1, "%s: the lane is deleted" % name)
		_stands(was, "%s: after the lane at the steps was deleted" % name)
		kept += int(not (Ramps.made[0].get("came_in", []) as Array).is_empty()) if not Ramps.made.is_empty() else 0
		Ramps.from_save(str_to_var(var_to_str(Ramps.to_save())))      # (as a save keeps it)
		f.refresh()
		f.finish_steps()
		await _frames(2)
		_stands(was, "%s: ... and as it comes back from a save" % name)
	# one led to its foot
	var r: Dictionary = f.ramps().on_ground()[0] if not f.ramps().on_ground().is_empty() else {}
	if r.is_empty():
		return true
	var foot: Vector2 = f.ramps().lead(r.tip).point
	var end := foot + (r.e as Vector2).rotated(way) * 14.0
	await _lane([foot, foot + (r.e as Vector2).rotated(way) * 6.0, end])
	_stands(was, "%s: with a lane led to its foot" % name)
	if f.plots.paths.size() > 0:
		check(_off_the_wall(s, end) == "", "%s: people take the ramp: %s" % [name, _off_the_wall(s, end)])
		await _delete(foot + (r.e as Vector2).rotated(way) * 6.0)
		check(f.plots.paths.is_empty(), "%s: that lane is deleted" % name)
		_stands(was, "%s: after the lane at its foot was deleted" % name)
	await _click(Ramps._line(r, r.s1) - (r.f as Vector2) * float(r.wide) * 0.5, Ramps._line(r, r.s2) - (r.f as Vector2) * float(r.wide) * 0.5)
	check(f.ramps().on_ground().is_empty() and f.pad_stairs(s).size() == 1, "%s: steps again, and one flight of them" % name)
	check(ear.heard == 0, "%s: %d script errors, the first: %s" % [name, ear.heard, ear.first])
	return true


func _stands(was: PackedVector2Array, what: String) -> void:
	var now: Array = f.ramps().on_ground()
	check(now.size() == 1 and Ramps.shape(now[0]) == was, what + ": the very same ramp")
	check(f.services_node.find_children("GroundRamp", "", true, false).size() == now.size(), what + ": it is drawn")


## Do people on their way from the well to the lane's end leave the paving anywhere over a drop of more than 0.3 m? "" or where.
func _off_the_wall(s: Dictionary, end: Vector2) -> String:
	var way := Movers._fine(Movers.route(f.walk_map(), s.at, end, -1.0), 0.05)
	var edge: PackedVector2Array = f.pad_of(s.at, float(s.pad_y)).get("poly", PackedVector2Array())
	for i in range(1, way.size()):
		var up := absf(f.walk_y(way[i]) - f.walk_y(way[i - 1]))
		if up > 0.3 and Quay.away(edge, way[i]) < 1.0:
			return "%.2f m at %s" % [up, way[i]]
	return ""


func _lane(pts: Array) -> void:
	f.set_tool("draw")
	f.drawing = pts
	f.finish_path()
	f.finish_steps()
	await _frames(3)
	f.set_tool("select")


## A click with the Delete tool.
func _delete(at: Vector2) -> void:
	f.set_tool("delete")
	f._hover = at
	f._hover_ok = true
	f._click_pos = at
	f._ray = [Vector3(at.x, 90.0, at.y), Vector3(0, -1, 0)]
	f._click()
	f.finish_steps()
	await _frames(3)
	f.set_tool("select")


func _click(a: Vector2, b: Vector2) -> void:
	var p := a.lerp(b, 0.4)
	f._ray = [Vector3(p.x, 90.0, p.y), Vector3(0, -1, 0)]
	f._click_pos = p
	f.ramps().click()
	f.finish_steps()
	await _frames(3)
