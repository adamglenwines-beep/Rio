extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## O11 (every good carried live): who carries each good, seen close by, on a saved town: --qasave=late --goods=fuel,wine,pottery --out=<dir>. The day is played until somebody is on his way with that
## good, then he is looked at from beside. Then the cards of a stall and of a maker of each good (--cards), and the map with that good shown (--map).


func run(m) -> void:
	var f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	RenderingServer.render_loop_enabled = false
	for i in 6:
		await m.get_tree().process_frame
	for d in int(QA.arg("days", "1")):
		var d0 := Coin.rent_days
		while Coin.rent_days == d0:
			f._play_tick(float(Coin.cfg.rent.every_seconds) / 240.0)
	var pace := Growth.speed                                 # (between our own ticks the game stands still)
	Growth.speed = "paused"
	MoversView.on = true
	f.movers.dirty = true
	for i in 600:
		await m.get_tree().process_frame
		if not f.movers.dirty and not f.movers._building:
			break
	var tid := int(QA.arg("town", str(Towns.active)))
	var todo := Array(QA.arg("goods", "fuel,wine,oil,pottery,clothing").split(",", false))        # good or good:kind of carrier (fuel:mule)
	for i in int(QA.arg("ticks", "1500")):
		if todo.is_empty():
			break
		Growth.speed = pace
		f._play_tick(float(Coin.cfg.rent.every_seconds) / 960.0)
		Growth.speed = "paused"
		if i % 100 == 0:
			print("GoodsShots: %.1f h, still wanted: %s" % [f.day_hour(), ",".join(todo)])
		if f.day_hour() < 7.0 or f.day_hour() > 18.0 or i % 3 > 0:
			continue
		await m.get_tree().process_frame
		for c in f.live_view.carriers:
			var ld: Dictionary = c.ld
			if int(c.tid) != tid or bool(c.back) or not ld.has("items") or str(ld.who) == "shopper":
				continue
			var u: float = (f.live_hour() - float(ld.left)) / maxf(0.001, float(ld.arrive) - float(ld.left))
			if u < 0.2 or u > 0.8:
				continue
			for spec in todo:
				var kind: String = str(spec).get_slice(":", 1) if ":" in str(spec) else ""
				if (ld.items as Array).any(func(b): return LiveFish.food_of(b) == str(spec).get_slice(":", 0)) and str(c.carrier).begins_with(kind) and not f.house_between(c.at + Vector3(0, 0.9, 0)):
					todo.erase(spec)
					await _shoot(m, f, str(spec), c)
					break
	print("GoodsShots: nobody seen with: ", ",".join(todo))
	RenderingServer.render_loop_enabled = true
	for good in QA.arg("map", "").split(",", false):
		Track.good = good
		f.track_view.look_now()
		var v := QA.arg("view", "0,0,35,-52,90").split(",")
		QA.look(m, Vector3(float(v[0]), f.height(float(v[0]), float(v[1])), float(v[1])), float(v[2]), float(v[3]), float(v[4]))
		for i in 40:
			await m.get_tree().process_frame
		await _snap(m, "map_" + good)
	Track.good = ""
	m.get_viewport().disable_3d = true
	for kind in QA.arg("cards", "").split(",", false):
		var s: Array = f.services.filter(func(q): return str(q.kind) == kind and int(q.get("town", 0)) == tid)
		if not s.is_empty():
			f._fill_service_popup(s[0])
			f.picker.visible = true
			print("GoodsShots: card %s: %s" % [kind, " | ".join(f.picker_box.find_children("*", "Label", true, false).map(func(l): return str(l.text)))])
			await _snap(m, "card_" + kind)
	for use in QA.arg("makers", "").split(",", false):
		for i in f.plots.houses.size():
			if str(f.plots.houses[i].get("use", "home")) == use and f.plots.houses[i].has("pid"):
				f.picked = f.plots.houses[i].m
				f._fill_picker()
				f.picker.visible = true
				print("GoodsShots: card %s: %s" % [use, " | ".join(f.picker_box.find_children("*", "Label", true, false).map(func(l): return str(l.text)))])
				await _snap(m, "card_" + use)
				break
	print("GoodsShots: done")
	m.get_tree().quit()


func _shoot(m, f, spec: String, hit: Dictionary) -> void:
	print("GoodsShots: %s: %s with %s from %s to %s at %.1f h" % [spec, hit.carrier, str(hit.ld.items), str(hit.ld.from).get_slice(":", 0), str(hit.ld.to).get_slice(":", 0), f.day_hour()])
	RenderingServer.render_loop_enabled = true
	var best := [INF, 0.0]                                  # the side from which the fewest houses stand in between
	for yaw in [20.0, 65.0, 110.0, 155.0, 200.0, 245.0, 290.0, 335.0]:
		var eye: Vector2 = Vector2(hit.at.x, hit.at.z) + Vector2(sin(deg_to_rad(yaw)), cos(deg_to_rad(yaw))) * 8.0
		var n := 0.0
		for h in f.plots.houses:
			n += 1.0 / maxf(1.0, eye.distance_to(h.m))
		if n < best[0]:
			best = [n, yaw]
	QA.look(m, hit.at + Vector3(0, 0.8, 0), best[1], -28.0, 9.0)
	await _snap(m, "who_" + spec.replace(":", "_"))
	RenderingServer.render_loop_enabled = false


func _snap(m, name: String) -> void:
	for i in 12:
		await m.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im: Image = m.get_viewport().get_texture().get_image()
	im.save_jpg("%s/%s.jpg" % [QA.arg("out", "/tmp"), name], 0.9)
