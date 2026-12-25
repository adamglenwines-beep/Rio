extends "res://tests/qa/freezes.gd"
func run(main) -> void:
	m = main
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	PlotField.spread = false
	MoversView.on = false
	m.get_viewport().disable_3d = true
	for tid in Towns.ids():
		var b := Towns.book(tid)
		b.purse = 90000
		for g in ["stone", "wood", "lime"]:
			b.stock[g] = 900
	await _frames(12)
	f.set_tool("draw")
	f.drawing = _free_lane(Towns.ids()[0])
	f.finish_path()
	f.set_tool("select")
	await _twice("lane")
	await _draw_quick(_along(f.plots.lines.size() - 1, 4, 36, 1.0))
	await _twice("ticked")
	f.zd_approve(PlotDraw.all_houses())
	f.set_tool("select")
	await _twice("approved")
	m.get_tree().quit()

func _twice(w) -> void:
	await _frames(2)
	var a := Words.words(f)
	f.refresh(false)
	await _frames(2)
	var b := Words.words(f)
	f.refresh(false)
	await _frames(2)
	var c := Words.words(f)
	print("TICK ", w, " by the next refresh: ", a.keys().filter(func(k): return a[k] != b.get(k)), " and the one after: ", b.keys().filter(func(k): return c[k] != b.get(k)))
