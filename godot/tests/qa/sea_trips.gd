extends "res://tests/qa/stories.gd"
## Part N, batch 3 (Adam's feedback on v1.455): boats sail at a real speed (N34, N36) and a town being built can be sent goods (N37), played with the
## real mouse and keys. The picture of the town is off (a frame then takes milliseconds), the panels are not. Needs a window (xvfb-run is enough):
##   godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/sea_trips.gd --parts=N34
## --out=<dir>: a picture of each panel; --look: with the town in it (slow without a graphics card).

var out := ""
var pt                                   # the hands: tests/play/play_test.gd


func run(main) -> void:
	m = main
	f = m.field
	pt = m.play("play_test")
	out = QA.arg("out")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	m.get_viewport().disable_3d = not QA.has("look")
	Play.ready()
	var want := QA.arg("parts").split(",", false)
	after = loading
	loading = {}
	var bad := int(after.get("bad", 0))
	for part in ["N34"]:
		if not want.is_empty() and not part in want or after.has("part") and part != str(after.part):
			continue
		fails = PackedStringArray(after.get("fails", []))
		await call("_" + part)
		if not loading.is_empty():                               # a saved game is being loaded: this script starts again, at this part
			loading.merge({"part": part, "bad": bad, "fails": fails})
			f.load_game(str(loading.slot))
			return
		after = {}
		bad += 0 if fails.is_empty() else 1
		print("Sea trips %s: %s" % [part, "passed" if fails.is_empty() else "FAILED: " + "; ".join(fails)])
	print("Sea trips: done, %d failed" % bad)
	m.get_tree().quit(0 if bad == 0 else 1)


func _panel(tag: String) -> void:
	if out == "":
		return
	await _frames(3)
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png(out.path_join(tag + ".png"))


func _toast() -> String:
	return str(f.game_ui.toast_label.text) if f.game_ui.toast_panel.visible else ""


## So many seconds of the game's clock, the way the game itself lets them pass.
func _secs(n: float) -> void:
	var left := n
	while left > 0.0:
		f._play_tick(minf(left, 0.5))
		left -= 0.5
	await _frames(2)


## The dock's card, by a click on its deck.
func _dock_card(tid: int) -> void:
	var d: Dictionary = f._dock_of(tid)
	await pt._in_look(d.at, 60.0)
	await pt._in_click(pt._in_at((d.at as Vector2) + (d.get("dir", Vector2.RIGHT) as Vector2).normalized() * 4.0))
	await _frames(3)
	check(f.picker.visible and f.picker_box.find_child("DockTab_boats", true, false) != null, "a click on the dock opens its card")


## An exploring boat: it is there when it says, off the island for a moment, home when it says; saved and loaded on its way.
func _N34() -> void:
	var isle := "gorgona"
	if after.is_empty():
		f.game_ui.set_speed(0) if f.game_ui.has_method("set_speed") else null
		Coin.purse = maxi(Coin.purse, 60)
		await _dock_card(0)
		await pt._in_press("DockTab_boats", f.picker_box)
		check(await pt._in_press("Explore_" + isle, f.picker_box), "the button that sends a boat to Gorgona")
		var said := _toast()
		print("  the message: %s" % said)
		check(said.contains("There today, about "), "the message says when it is there")
		check(Chart.trips.size() == 1, "a boat is on its way")
		await _panel("n34-message")
		if Chart.trips.is_empty():
			return
		await _secs(60.0)
		var t: Dictionary = Chart.trips[0]
		var gone: float = SeaLanes.length(t.path) * float(Chart.at(t).get("t", (Chart.at(t).at as Vector2).distance_to(t.a) / maxf(1.0, SeaLanes.length(t.path))))
		print("  after a minute %.0f m of %.0f m" % [gone, SeaLanes.length(t.path)])
		check(gone > 100.0 and gone < 60.0 * SeaSpeed.pace(str(t.boat)), "after a minute it has come as far as a gozzo sails in one")
		check(f._voyage_boats.has("x%d" % int(t.id)), "and it is seen at sea")
		await _panel("n34-minute")
		f.save_game("qa_sea")
		loading = {"slot": "qa_sea", "gone": float(t.gone), "secs": float(t.secs)}
		return
	check(Chart.trips.size() == 1 and absf(float(Chart.trips[0].gone) - float(after.gone)) < 2.0, "after loading it is where it was")
	if Chart.trips.is_empty():
		return
	var t2: Dictionary = Chart.trips[0]
	await _secs(float(t2.secs) - float(t2.gone) - 2.0)
	check(not Chart.known(isle), "two seconds before its time the island is not charted yet")
	await _secs(4.0)
	check(Chart.known(isle) and _toast().contains("Gorgona"), "then it is, and the game says so at once (%s)" % _toast())
	await _panel("n34-there")
	await _secs(Chart.whole(t2) - float(t2.gone) - 2.0)
	check(Chart.trips.size() == 1, "not home yet")
	await _secs(4.0)
	check(Chart.trips.is_empty() and Chart.boats_away(0).is_empty(), "home when it said, and free for the next trip")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://saves/qa_sea.save"))
