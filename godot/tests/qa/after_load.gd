extends RefCounted
## BOAT1 (30 Dec 2026): what does each picture of the first minute after a load cost, and does any of them work out the boats' ways or a carrier's in one go? Twice: with the save as it is (--nokept: as if it brought no
## ways), then saved here and loaded here. The longest pictures are told with what they were made of, in the game's own computing time. It also runs in an older version (with its whole path), to hold the two side by side.
##   godot --headless --path godot -- --play --plotdraw --askplots --qa=res://tests/qa/after_load.gd --qasave=late [--nokept (then neither load has any)] [--once] [--secs=60] [--top=8]
const QA := preload("res://tests/qa/qa.gd")
const BOATS_MS := 45.0                  # most that a picture may give to the boats' ways: getting ready, or a slice and the one way it is at (they take 12 to 25 here, 700 before)
const CARRIERS_MS := 70.0               # ... and to the carriers: ways_load_ms and what is over at its end (130 before)


func run(m) -> void:
	var tree: SceneTree = m.get_tree()
	var f = m.field
	var B = f.boat_ways()
	var stage := int(tree.root.get_meta("after_load", 1))
	var fails: Array = tree.root.get_meta("after_load_fails", [])
	Play.ready()
	Play.cfg["autosave"] = false
	PlotField.spread = true
	MoversView.on = true
	Growth.speed = "slow"
	m.get_viewport().disable_3d = true
	FreezeLog.ready()
	FreezeLog.on = true
	FreezeLog.fine_on = true
	FreezeLog.cfg["limit_ms"] = 1.0e9
	var what: String = ("nothing kept" if QA.has("nokept") else "the save as it is") if stage == 1 else "saved and loaded here"
	var rows := []
	var answers := []
	var last_plan = null
	var boats := 0.0
	var boats_most := 0.0
	var carriers_most := 0.0
	var all_in := -1.0
	var far := 0.0
	var was := {}
	var hour: float = f.live_hour()
	FreezeLog.fine_parts = {}
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < float(QA.arg("secs", "60")) * 1.0e6:
		var c0 := FreezeLog.now()
		await tree.process_frame
		var ms := (FreezeLog.now() - c0) / 1000.0
		var secs := (Time.get_ticks_usec() - t0) / 1.0e6
		var P: Dictionary = FreezeLog.fine_parts
		FreezeLog.fine_parts = {}
		var b := float(P.get("boats' ways", 0)) / 1000.0
		boats += b
		boats_most = maxf(boats_most, b)
		carriers_most = maxf(carriers_most, (float(P.get("carriers: out", 0)) + float(P.get("carriers: back", 0)) + float(P.get("carriers: ways ahead", 0))) / 1000.0)
		rows.append([ms, rows.size() + 1, secs, P])
		if all_in < 0.0 and f.live_view != null and f.live_view._all_in:
			all_in = secs
		if B.plan != last_plan:
			last_plan = B.plan
			answers.append("picture %d, %.1f s: %d boats, %d ways tried, %s" % [rows.size(), secs, last_plan.boats.size(), last_plan.looks, str(hash(last_plan.answer()))])
		var now: float = f.live_hour()                          # does a boat jump when its real way arrives?
		for key in f._outpost_boats:
			was[key] = _step(f._outpost_boats[key], was.get(key), now - hour, func(d: float) -> void: far = maxf(far, d))
		for c in f.boats_node.get_children():
			was[c] = _step(c, was.get(c), now - hour, func(d: float) -> void: far = maxf(far, d))
		hour = now
	rows.sort_custom(func(a, b): return a[0] > b[0])
	print("After load: %s: %s: %d pictures, longest after the first %s ms; the boats' ways %.0f ms in all, most in one picture %.1f; the carriers most in one %.1f, all on their ways after %.1f s; the longest step of a boat %.1f m" % [QA.arg("qasave"), what, rows.size(),
		", ".join(PackedStringArray(rows.filter(func(r): return r[1] > 1).slice(0, 8).map(func(r): return "%.0f" % r[0]))), boats, boats_most, carriers_most, all_in, far])
	for a in answers:
		print("After load:   the boats' ways: ", a)
	for r in rows.slice(0, int(QA.arg("top", "8"))):
		var ks: Array = r[3].keys().filter(func(k): return r[3][k] >= 2000)
		ks.sort_custom(func(a, b): return r[3][a] > r[3][b])
		print("After load:   %.0f ms, picture %d at %.1f s: %s" % [r[0], r[1], r[2], ", ".join(PackedStringArray(ks.slice(0, 9).map(func(k): return "%s %.0f" % [str(k).strip_edges(), r[3][k] / 1000.0])))])
	if boats_most > BOATS_MS:
		fails.append("%s: one picture gave %.0f ms to the boats' ways" % [what, boats_most])
	if carriers_most > CARRIERS_MS:
		fails.append("%s: one picture gave %.0f ms to the carriers" % [what, carriers_most])
	if B.plan == null:
		fails.append("%s: the boats have no ways after all that time" % what)
	if far > 3.0:
		fails.append("%s: a boat jumped %.1f m" % [what, far])
	tree.root.set_meta("after_load_fails", fails)
	if stage == 1 and not QA.has("once"):
		tree.root.set_meta("after_load", 2)
		SaveGame.save(f, "afterload")
		SaveGame.settle()
		f.load_game("afterload")
		await tree.create_timer(1.0e6).timeout
	DirAccess.remove_absolute(SaveGame.path("afterload"))
	print("After load: %s%s" % ["PASS" if fails.is_empty() else "FAIL: ", "; ".join(PackedStringArray(fails))])
	tree.quit(0 if fails.is_empty() else 1)


## How far has it come since the last picture, more than it could have sailed in that time (60 m an hour: 7 m a second)? Only while it is seen, and not when the clock was moved.
func _step(b: Node3D, before: Variant, hours: float, tell: Callable) -> Vector3:
	if not is_instance_valid(b) or not b.visible:
		return Vector3.INF
	var at := b.position
	if before != null and (before as Vector3).is_finite() and hours < 0.2:
		tell.call(Vector2(at.x - before.x, at.z - before.z).length() - hours * 60.0)
	return at
