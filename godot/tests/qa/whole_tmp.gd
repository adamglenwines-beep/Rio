extends "res://tests/qa/freezes.gd"
func run(main) -> void:
	m = main
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	FreezeLog.fine_on = true
	PlotField.spread = false
	MoversView.on = false
	m.get_viewport().disable_3d = true
	await _frames(20)
	var R := {"all of it, planned anew": [], "all of it": [], "nothing changed": []}
	for i in 5:
		for k in R:
			f._f2_checking = k != "nothing changed"
			f._f2_keys = {} if k != "nothing changed" else f._f2_keys
			var t := FreezeLog.now()
			f.refresh(k == "all of it, planned anew")
			f.finish_steps()
			R[k].append(int((FreezeLog.now() - t) / 1000.0))
			f._f2_checking = false
			await _frames(3)
	print("WHOLE ", R, " memory ", int(OS.get_static_memory_usage() / 1048576.0), " MB, most ", int(OS.get_static_memory_peak_usage() / 1048576.0), " nodes ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " drawn things ", Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	m.get_tree().quit()
