extends RefCounted
## EXE1 (29 Dec 2026): do the program of its own (tools/program/make_program.sh, preset "Linux with the tests") and the run from the editor read each
## other's saves? One of them plays a saved town and keeps it, both say what they find in it, then the other way round. No window needed.
##   ... -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/program.gd --keep=one [--hours=1] [--quit]     plays so many of its own hours, saves, loads that again
##   ... -- --play --plotdraw --askplots --qasave=one --qa=res://tests/qa/program.gd                                      only says what is in it
## The lines "Program: town" have to be the same in both.
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var tree: SceneTree = m.get_tree()
	Play.ready()
	Play.cfg["autosave"] = false
	m.get_viewport().disable_3d = true                             # (quick also where a processor draws; on again for the picture)
	if Engine.has_meta("program_kept"):
		await _say(m, "loaded again")
		if QA.has("window"):
			await _through(m)
		tree.quit()
		return
	print("Program: %s, saves in %s" % ["run by Godot" if OS.has_feature("editor") else "a program of its own", OS.get_user_data_dir()])
	await _say(m, "as loaded")
	if QA.arg("keep") == "":
		tree.quit()
		return
	var f: PlotField = m.field
	var hours := float(QA.arg("hours", "1"))
	var day := float(Coin.cfg.rent.every_seconds)
	PlotField.spread = true
	MoversView.on = true
	Growth.speed = "fastest"
	var from: float = Coin.clock + day * Records.today
	var t0 := Time.get_ticks_msec()
	var n := 0
	while Coin.clock + day * Records.today < from + day * hours / 24.0 and Time.get_ticks_msec() - t0 < 200000:
		await tree.process_frame
		n += 1
	Growth.speed = "paused"
	print("Program: played %.2f hours of the town in %d frames, %d ms" % [(Coin.clock + day * Records.today - from) / day * 24.0, n, Time.get_ticks_msec() - t0])
	for i in 30:
		await tree.process_frame
	f.save_game(QA.arg("keep"))
	await _say(m, "as saved")
	Engine.set_meta("program_kept", true)
	f.load_game(QA.arg("keep"))                                    # (the scene is built again, and this script runs once more)


## One line for the town, and what the save's own ways did.
func _say(m, when: String) -> void:
	var f: PlotField = m.field
	Growth.speed = "paused"
	for i in 90:
		await m.get_tree().process_frame
	while not f._steps.is_empty():
		await m.get_tree().process_frame
	var d := SaveGame.collect(f)
	for k in ["ways", "_head", "when", "version"]:       # (what may differ between two looks at the same town)
		d.erase(k)
	var each := PackedStringArray()
	for k in d:
		each.append("%s %s" % [k, SaveGame._text({k: d[k]}, true).md5_text().left(6)])
	print("Program: town %s: day %d, %d houses, %s | %s" % [when, Records.today, f.plots.houses.size(), "|".join(each).md5_text(), " ".join(each)])
	print("Program: ways taken from the save: %s; mark of the rules' files %d, %d" % [str(KeptWays.said), KeptWays.rules(KeptWays.LAND_RULES), KeptWays.rules(KeptWays.BOAT_RULES)])


## With a window: what else he meets. The fault key, the picture and the folders.
func _through(m) -> void:
	m.get_viewport().disable_3d = false
	for i in 6:
		await m.get_tree().process_frame
	m.get_viewport().get_texture().get_image().save_jpg(QA.arg("shot", "user://program.jpg"), 0.9)
	print("Program: window called \"%s\", picture %s" % [m.get_window().title, RenderingServer.get_video_adapter_name()])
	m.get_viewport().disable_3d = true
	print("Program: diary of freezes %s, there: %s" % [FreezeLog.file_path(), FileAccess.file_exists(FreezeLog.file_path())])
	var had := FaultReport.unpacked().size()
	for down in [true, false]:
		for key in [KEY_F1]:
			var ev := InputEventKey.new()
			ev.keycode = key
			ev.physical_keycode = key
			ev.pressed = down
			Input.parse_input_event(ev)
			await m.get_tree().process_frame
	var r = m.get_tree().root.find_children("*", "", true, false).filter(func(n): return n is FaultReport)[0]
	var t0 := Time.get_ticks_msec()
	while r._box == null and Time.get_ticks_msec() - t0 < 60000:    # (the line for the words comes once the picture is taken)
		await m.get_tree().process_frame
	print("Program: F1 asks what is wrong: %s, after %d ms" % [r._box != null, Time.get_ticks_msec() - t0])
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_ENTER
		ev.physical_keycode = KEY_ENTER
		ev.pressed = down
		Input.parse_input_event(ev)
		await m.get_tree().process_frame
	t0 = Time.get_ticks_msec()
	while FaultReport.unpacked().size() == had and Time.get_ticks_msec() - t0 < 60000:
		await m.get_tree().process_frame
	print("Program: fault reports: %d before, now %s" % [had, str(FaultReport.unpacked())])
