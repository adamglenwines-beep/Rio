extends RefCounted
## N35: how do boats come in to their places? A day of a saved town is sailed without pictures, a fifth of a second at a time, and every boat's place, heading and what it does
## are written down, with what lies around it (decks, dockhouses, boats at their places, the depth of the water): tools/run/ashore_plot.py draws it and says what is wrong.
##   godot --headless --fixed-fps 5 --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/ashore.gd --into=<file>
## --at=<part of the day>, --for=<parts of a day>: only this piece.
const QA := preload("res://tests/qa/qa.gd")
var f: PlotField


func run(m) -> void:
	f = m.field
	for i in 8:
		await m.get_tree().process_frame
	f.set_process(false)
	f._draw_boats()
	f._moored_t = 1.0
	f._draw_moored(0.0)
	for s in [TradePost, Routes, Coin]:
		s.ready()
	for tid in Towns.ids():
		TradePost.of(Towns.book(tid)).days = int(TradePost.cfg.ship.every_days) - 1
	var day := float(Coin.cfg.rent.every_seconds)
	var from := float(QA.arg("at", "0")) * day
	var n := int(float(QA.arg("for", "1")) * day / 0.2)
	var tracks := {}
	var spent := 0
	for i in n:
		Coin.clock = minf(from + i * 0.2, day - 0.01)
		GameClock._at = Coin.clock
		f._sea_clock(0.2)
		if i == 0:
			f.boat_ways().look(true)
		var t0 := Time.get_ticks_usec()
		f._sail_boats()
		f._sail_route_boats()
		f._sail_outposts()
		f._sail_trade_ships()
		spent += Time.get_ticks_usec() - t0
		for b in f.boats_node.get_children():
			if not b.is_queued_for_deletion() and b.has_meta("sails") and bool(b.get_meta("sails")):
				_note(tracks, BoatWays.key_of(b), b)
		for d in [["route:", f._route_boats], ["outpost:", f._outpost_boats], ["ship:", f._trade_ships]]:
			for k in d[1]:
				if is_instance_valid(d[1][k]):
					_note(tracks, d[0] + str(k), d[1][k])
	print("Ashore: %d moments, %.3f ms each for all boats" % [n, spent / 1000.0 / n])
	print("Ashore: %d bends looked for, %.1f ms the longest, %.1f ms on the whole; %d found no way" % [ComesIn.spent[1], ComesIn.spent[2] / 1000.0, ComesIn.spent[3] / 1000.0, ComesIn._bends.values().count({})])
	var solids := []
	for h in f.moorings().hosts():
		for q in Piers.shapes(h.line, 0.0):
			solids.append(Array(q).map(func(p): return [p.x, p.y]))
	for s in f.services:
		if str(s.kind) == "dockhouse" and s.has("dir") and not s.has("site"):
			solids.append(Array(PlotField.dockhouse_rect(s, 0.0)).map(func(p): return [p.x, p.y]))
	var spots := {}
	var hm := f.moorings()
	for k in hm.spots:
		var o: Dictionary = hm.spots[k]
		spots[k] = {"how": o.how, "kind": str(o.get("kind", "")), "at": [o.at.x, o.at.y], "yaw": o.yaw, "way": Array(o.way).map(func(p): return [p.x, p.y]), "tie": o.has("tie"), "sort": Berthing.kind(o)}
	var out := {"day": day, "from": from, "tracks": tracks, "solids": solids, "spots": spots, "depth": {}}
	for k in tracks:
		for e in [tracks[k][0], tracks[k][n / 2 - 1]]:
			var c := Vector2i(int(e[0]), int(e[1])) / 40
			for x in range(c.x - 1, c.x + 2):
				for y in range(c.y - 1, c.y + 2):
					if not out.depth.has("%d,%d" % [x, y]):
						var g := []
						for i in 20:
							for j in 20:
								g.append(snappedf(f.height(x * 40.0 + i * 2.0 + 1.0, y * 40.0 + j * 2.0 + 1.0), 0.1))
						out.depth["%d,%d" % [x, y]] = g
	var file := FileAccess.open(QA.arg("into", "user://ashore.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(out))
	file.close()


func _note(tracks: Dictionary, key: String, b: Node3D) -> void:
	if not tracks.has(key):
		tracks[key] = []
	var crew: GozzoNew = b.get_meta("crew") if b.has_meta("crew") else null
	(tracks[key] as Array).append([snappedf(b.position.x, 0.001), snappedf(b.position.z, 0.001), snappedf(b.rotation.y, 0.0001), snappedf(crew.rowing.out, 0.01) if crew != null else -1.0, Coin.clock])
