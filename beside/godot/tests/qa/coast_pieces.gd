extends "res://tests/qa/marks.gd"
## V3 (25 Dec 2026): the bushes, blocks and trees that make room for the town do so a part in each picture: do they end as they would all at once? Buildings
## go up and are taken away, also while the last one is still being made room for. On the whole game: the late save, no window needed.
##   godot --headless --path godot -- --play --plotdraw --askplots --qa=res://tests/qa/coast_pieces.gd --qasave=late


func run(main) -> void:
	m = main
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	PlotField.spread = true
	m.get_viewport().disable_3d = true
	for tid in Towns.ids():
		var b := Towns.book(tid)
		b.purse = 90000
		for g in ["stone", "wood", "lime"]:
			b.stock[g] = 900
	await _frames(12)
	await _done()
	var rng := RandomNumberGenerator.new()
	rng.seed = 25
	var hid := 0
	for i in 14:
		_put(0)
		if i % 3 != 0:                                          # caught at every stage of the drawing, the coast's among them
			await _frames(rng.randi_range(1, 90))
			if i % 3 == 1 and put.has(0):
				f.remove_service(put[0])
			else:
				_put(0)
		await _done()
		var a := _coast()
		for cl in m.cliffs:
			cl._seen = [-1, -1, -1]
		f.after_refresh.call()
		var b := _coast()
		checks += 1
		failed += int(a != b)
		hid = b[0]
		print("Coast: %2d: %d bushes and blocks hidden, %d trees stand: %s" % [i, b[0], b[1], "the same" if a == b else "DIFFERS: %s" % str(a)])
	ok(hid > 0, "something had to make room")
	print("Coast: %d checks, %d failed" % [checks, failed])
	m.get_tree().quit(0 if failed == 0 else 1)


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		failed += 1
		print("Coast: FAIL: ", what)


func _coast() -> Array:
	var n := 0
	var h := []
	for cl in m.cliffs:
		for b in cl._many:
			n += (b[4] as PackedByteArray).count(1)
			h.append(hash(b[4]))
	return [n, f.trees.shown, hash(h)]
