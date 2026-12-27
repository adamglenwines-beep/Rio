extends RefCounted
## O7 (28 Dec 2026), pictures: a saved town is played on for some days with a bigger catch (so that there is fish left over), until an hour of the afternoon: the way from the stall to the
## salting house with the fish shown on the map; then to the next morning: the salting house's card. Runs on v1.477 too (its old card).
##   --qasave=late --shot=<file without .jpg> [--days=3] [--catch=3] [--hour=15.9] [--salt=60] [--view=x,z,yaw,pitch,dist]
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	m.get_viewport().disable_3d = true
	for i in 6:
		await m.get_tree().process_frame
	var times := int(QA.arg("catch", "3"))
	Trades.cfg.trades.fishing.feeds = int(Trades.cfg.trades.fishing.feeds) * times
	var C: Dictionary = Trades.cfg.trades.fishing.fleet["catch"]
	for boat in C:
		C[boat].fish = int(C[boat].fish) * times
	Towns.book(Towns.active).stock["salt"] = int(QA.arg("salt", "60"))
	f.refresh(false)
	for d in int(QA.arg("days", "3")):
		var d0 := Coin.rent_days
		while Coin.rent_days == d0:
			f._play_tick(float(Coin.cfg.rent.every_seconds) / 240.0)
	_to(f, float(QA.arg("hour", "15.9")))
	Growth.speed = "paused"
	var house: Dictionary = f.services.filter(func(s): return str(s.kind) == "salting_house")[0]
	Track.good = "fish"
	m.get_viewport().disable_3d = false
	var v := QA.arg("view", "%f,%f,35,-52,70" % [house.at.x - 6.0, house.at.y + 4.0]).split(",")
	QA.look(m, Vector3(float(v[0]), f.height(float(v[0]), float(v[1])), float(v[1])), float(v[2]), float(v[3]), float(v[4]))
	if f.track_view != null:
		f.track_view.look_now()
	for i in 40:
		await m.get_tree().process_frame
	print("Shots: loads ", LiveFish.towns[Towns.active].loads.filter(func(l): return str(l.who) != "shopper").map(func(l): return [l.who, l.n, l.from, l.to]))
	await _snap(m, "map")
	m.get_viewport().disable_3d = true
	Growth.speed = "normal"
	Track.good = ""
	_to(f, 23.0)
	_to(f, 6.4)
	Growth.speed = "paused"
	f._fill_service_popup(house)
	f.picker.visible = true
	print("Shots: card ", f.picker_box.find_children("*", "Label", true, false).map(func(l): return l.text))
	await _snap(m, "card")
	print("Shots: done")
	m.get_tree().quit()


func _to(f, hour: float) -> void:
	var i := 0
	while absf(f.day_hour() - hour) > 0.12 and i < 2000:
		i += 1
		f._play_tick(float(Coin.cfg.rent.every_seconds) / 480.0)


func _snap(m, name: String) -> void:
	for n in ["toast_panel", "goal_card"]:
		if m.field.game_ui.get(n) is Control:
			m.field.game_ui.get(n).visible = false
	for i in 8:
		await m.get_tree().process_frame
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_jpg("%s-%s.jpg" % [QA.arg("shot", "/tmp/salting"), name], 0.92)
