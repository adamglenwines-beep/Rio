extends "res://tests/qa/layouts.gd"
## Part B: does an approved house ever move, turn or change shape? On made-up layouts (those of layouts.gd): a shape is ticked and every second
## house of it approved; then the same ground is drawn again, twice as large, and then a lane is laid beside it.
## Each time every approved house, its added pieces and its paving are held against what they were, and no new house may stand on one.
##   godot --headless --path godot -- --play --plotdraw --askplots --qa=res://tests/qa/keeps.gd --layouts=48
## Flags: --layouts=N  --kinds=bend,loop  --only=numbers  --oldrows


func run(main) -> void:
	m = main
	f = m.field
	Growth.speed = "slow"
	Play.ready()
	Play.cfg["autosave"] = false
	m.get_viewport().disable_3d = true
	var kinds := QA.arg("kinds", "bend,spur,tee,sharp,cross,converge,loop,free,pair,loop_end,grid,wave").split(",")
	var only := QA.arg("only").split(",", false)
	var rng := RandomNumberGenerator.new()
	var n := int(QA.arg("layouts", "48"))
	var approved := 0
	var later := 0
	var bad := PackedStringArray()
	var t0 := Time.get_ticks_msec()
	for i in n:
		if not only.is_empty() and not str(i) in only:
			continue
		var lay: Dictionary = _layout(kinds[i % kinds.size()], rng, i)
		f.new_game()
		f.finish_steps()
		f.after_refresh = Callable()
		f.plots.clear()
		PlotDraw.reset()
		for l in lay.lanes:
			f.plots.add_path((l as Array).duplicate(), false)
		f.refresh()
		f.finish_steps()
		_shape(lay.shape)
		var half := _planned()
		half = range(half.size()).filter(func(k): return k % 2 == 0).map(func(k): return half[k])
		f.zd_approve(half)
		f.finish_steps()
		var was := _stored()
		approved += was.size()
		# the same ground drawn again, with more round it
		var c := Vector2.ZERO
		for q in lay.shape:
			c += (q as Vector2) / float(lay.shape.size())
		_shape((lay.shape as Array).map(func(q): return c + ((q as Vector2) - c) * 1.45))
		later += _planned().size()
		bad.append_array(_differ(was, _stored(), "layout %d, drawn round it again" % i))
		bad.append_array(_on_stored("layout %d" % i))
		# a new lane beside it
		var first: Array = lay.lanes[0]
		var side: Vector2 = ((first[-1] as Vector2) - first[0]).normalized().orthogonal() * 24.0
		f.plots.add_path(first.map(func(q): return (q as Vector2) + side), false)
		f.refresh()
		f.finish_steps()
		bad.append_array(_differ(was, _stored(), "layout %d, a lane laid beside it" % i))
		if i % 12 == 11:
			await m.get_tree().process_frame
			print("Keeps: %d of %d, %d approved, %d planned round them, %d faults, %.0f s" % [i + 1, n, approved, later, bad.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	for b in bad.slice(0, 12):
		print("  " + b)
	print("Keeps: %d houses approved, %d planned round them later: %s" % [approved, later, "none moved: PASS" if bad.is_empty() else "%d FAULTS: FAIL" % bad.size()])
	m.get_tree().quit(0 if bad.is_empty() else 1)


func _shape(corners: Array) -> void:
	f.set_tool("zone")
	PlotDraw.drawing = corners.map(func(q): return {"p": q, "ring": "", "s": 0.0, "corner": false, "kind": ""})
	f.zd_finish()


## Every approved house as it is kept: its outline, its added pieces, its paving.
func _stored() -> Dictionary:
	var out := {}
	for pid in Play.fixed:
		var h: Dictionary = Play.fixed[pid]
		out[pid] = [(h.poly as Array).duplicate(), (h.get("annexes", []) as Array).map(func(x): return (x.poly as Array).duplicate()), (h.get("paving", []) as Array).duplicate(true)]
	return out


func _differ(was: Dictionary, now: Dictionary, when: String) -> PackedStringArray:
	var out := PackedStringArray()
	for pid in was:
		if not now.has(pid):
			out.append("%s: house %s is gone" % [when, pid])
		else:
			for k in 3:
				if str(was[pid][k]) != str(now[pid][k]):
					out.append("%s: %s of house %s changed" % [when, ["the outline", "an added piece", "the paving"][k], pid])
	return out


## New houses that stand on an approved one by more than half a square metre.
func _on_stored(when: String) -> PackedStringArray:
	var out := PackedStringArray()
	for h in _planned():
		for pid in Play.fixed:
			var o := _shared(h.poly, Play.fixed[pid].poly)
			if o > 0.5:
				out.append("%s: a new house stands on house %s (%.1f m2)" % [when, pid, o])
	return out
