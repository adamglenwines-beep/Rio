extends RefCounted
## G3 (plots, checks and cliffs run): does what stands on a piazza stand on it, whatever its level? In a saved game every piazza of every town is raised to the highest it
## goes and lowered to the lowest, by the buttons on its card, half a metre a press; at every level the feet of the well, the stalls and whatever else is on it are held
## against the paving's own height (PlotField.walk_y, and the drawn floor). It is saved and loaded at a level that is not the first, and looked at again.
## Run (needs no window):  godot --headless --path godot -- --play --qasave=<slot> --qa=res://tests/qa/piazza_level.gd
## Prints one line a level and "Piazza level: N looked at, M wrong".

var m
var f: PlotField
var bad := 0
var seen := 0


func run(main) -> void:
	m = main
	f = m.field
	var wells := f.services.filter(func(s): return Towns.has_piazza(str(s.kind)) and not s.has("site"))
	for s in wells:
		await _one(s)
	print("Piazza level: %d looked at, %d wrong" % [seen, bad])
	m.get_tree().quit(1 if bad > 0 else 0)


func _one(s: Dictionary) -> void:
	var name := "%s of %s at (%.0f, %.0f)" % [str(s.kind), str(Towns.book(int(s.get("town", 0))).name), (s.at as Vector2).x, (s.at as Vector2).y]
	if not s.has("pad_y"):
		print("  %s: not levelled" % name)
		_look(s, name + ", as it lies")
		return
	var first := float(s.pad_y)
	_look(s, "%s at %.2f m" % [name, first])
	var b: Dictionary = Towns.book(int(s.get("town", 0)))
	for up in [true, false]:
		for k in 12:
			b.stock["stone"] = 9999                                  # (the stone it takes is not the question here)
			var why: String = f.nudge_piazza(s, up)
			await m.get_tree().process_frame
			await m.get_tree().process_frame
			if why != "":
				break
			_look(s, "%s %s to %.2f m" % [name, "raised" if up else "lowered", float(s.pad_y)])


## Everything drawn within the piazza: how far its foot is from the paving.
func _look(s: Dictionary, what: String) -> void:
	var words := []
	for n in f.services_node.get_children():
		if not n.has_meta("svc_at") or n.is_queued_for_deletion():
			continue
		var at: Vector2 = n.get_meta("svc_at")
		if at != s.at and not Towns.on_piazza(s.at, at):
			continue
		var kind := str(n.get_meta("svc_kind"))
		var y := (n as Node3D).global_position.y
		var floor_y := f.walk_y(at + Vector2(0.6, 0.0)) if at == s.at else f.walk_y(at)
		seen += 1
		var off := y - floor_y
		words.append("%s %+.2f" % [kind, off])
		if absf(off) > 0.12:
			bad += 1
			words[-1] += " WRONG"
	print("  %s: %s" % [what, ", ".join(words)])
