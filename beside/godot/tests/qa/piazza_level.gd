extends RefCounted
## G3 (plots, checks and cliffs run, v1.356): does what stands on a piazza stand on its paving, whatever its level? In a saved game the piazza of every town is raised to the
## highest it goes and lowered to the lowest, half a metre at a time, as the buttons on its card do (PlotField.nudge_piazza). At every level the foot of the well, the
## stalls and whatever else is on it is held against the height people walk at there (PlotField.walk_y). Then the town is saved with its piazzas raised, loaded, and
## looked at again; and a new well is placed on slopes.
## Run (needs no window):  godot --headless --path godot -- --play --qasave=<slot> --qa=res://tests/qa/piazza_level.gd
## Prints one line a level and "Piazza level: N looked at, M wrong".

static var kept := {}                  # what was counted before the load (the script is started again after it)

var m
var f: PlotField
var bad := 0
var seen := 0


func run(main) -> void:
	m = main
	f = m.field
	var wells := f.services.filter(func(s): return Towns.has_piazza(str(s.kind)) and not s.has("site"))
	if kept.is_empty():
		for s in wells:
			await _one(s)
		await _on_slopes()
		for s in wells:
			f.nudge_piazza(s, true)
			f.nudge_piazza(s, true)
		kept = {"seen": seen, "bad": bad, "at": wells.map(func(s): return float(s.pad_y))}
		f.save_game("piazza_level")
		f.load_game("piazza_level")
		return
	seen = kept.seen
	bad = kept.bad
	for i in wells.size():
		if absf(float(wells[i].pad_y) - float(kept.at[i])) > 0.001:
			bad += 1
			print("  after a load the piazza at %s is at %.2f m, it was at %.2f m: WRONG" % [str(wells[i].at), float(wells[i].pad_y), float(kept.at[i])])
		_look(wells[i], "%s saved and loaded at %.2f m" % [_name(wells[i]), float(wells[i].pad_y)])
	print("Piazza level: %d looked at, %d wrong" % [seen, bad])
	m.get_tree().quit(1 if bad > 0 else 0)


func _name(s: Dictionary) -> String:
	return "%s of %s at (%.0f, %.0f)" % [str(s.kind), str(Towns.book(int(s.get("town", 0))).name), (s.at as Vector2).x, (s.at as Vector2).y]


func _one(s: Dictionary) -> void:
	_look(s, "%s at %.2f m" % [_name(s), float(s.get("pad_y", s.y))])
	if not s.has("pad_y"):
		return
	var b: Dictionary = Towns.book(int(s.get("town", 0)))
	for up in [true, false]:
		for k in 12:
			b.stock["stone"] = 9999                                  # (the stone it takes is not the question here)
			var why: String = f.nudge_piazza(s, up)
			await m.get_tree().process_frame
			await m.get_tree().process_frame
			if why != "":
				break
			_look(s, "%s %s to %.2f m" % [_name(s), "raised" if up else "lowered", float(s.pad_y)])


## Everything drawn within the piazza: how far its foot is from the paving people walk on.
func _look(s: Dictionary, what: String) -> void:
	var words := []
	for n in f.services_node.get_children():
		if not n.has_meta("svc_at") or n.is_queued_for_deletion():
			continue
		var at: Vector2 = n.get_meta("svc_at")
		if at != s.at and not Towns.on_piazza(s.at, at):
			continue
		seen += 1
		var off := (n as Node3D).global_position.y - f.walk_y(at + Vector2(0.6, 0.0))
		words.append("%s %+.2f" % [str(n.get_meta("svc_kind")), off])
		if absf(off) > 0.12:
			bad += 1
			words[-1] += " WRONG"
	print("  %s: %s" % [what, ", ".join(words)])


## A new well (a second one, which is paved at once) on sloping ground: it stands on its paving from the start.
func _on_slopes() -> void:
	var town: Dictionary = Towns.book(0)
	town.stock["stone"] = 9999
	town.purse = 99999
	var done := 0
	for k in 400:
		if done >= 3:
			break
		var a := k * 2.39996
		var p: Vector2 = (town.at as Vector2) + Vector2.from_angle(a) * (30.0 + 0.45 * k)
		if Island.which(p.x, p.y) < 0 or PlotField.height(p.x, p.y) < 3.0:
			continue
		var s := {"kind": "second_well", "at": p, "town": 0, "y": PlotField.height(p.x, p.y)}
		var hs := f.level_heights(p)
		var mean := Levelling.default_y(hs)
		if absf(mean - float(s.y)) < 0.35 or f.services.any(func(o): return (o.at as Vector2).distance_to(p) < 40.0):
			continue                                                # (only where the ground at the well is not the piazza's own height: the faulty case)
		s["pad_y"] = mean
		f.services.append(s)
		f.refresh(true)
		await m.get_tree().process_frame
		_look(s, "a new well at (%.0f, %.0f), where the ground is %.2f m and the piazza %.2f m" % [p.x, p.y, PlotField.height_raw(p.x, p.y), mean])
		f.services.erase(s)
		done += 1
	f.refresh(true)
	await m.get_tree().process_frame
	if done == 0:
		print("  no sloping spot found for a new well")
