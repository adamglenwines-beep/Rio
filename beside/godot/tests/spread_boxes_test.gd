extends SceneTree
## O12: the marks over places and the pills beside arrows make room for each other (scripts/spread_boxes.gd).
func _init() -> void:
	var bad := 0
	var n := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for k in 60:
		var area := Rect2(8, 60, 1584, 700)
		var items := []
		for i in rng.randi_range(2, 9):
			var w := Vector2(rng.randf_range(500, 1000), rng.randf_range(250, 550))
			items.append({"want": w, "size": Vector2(140, 50) if k % 2 else Vector2(68, 74), "c": w})
		var fixed := []
		for i in rng.randi_range(0, 6):
			fixed.append(Rect2(rng.randf_range(400, 1100), rng.randf_range(150, 600), 90, 40))
		for i in 40:                                              # (forty pictures: it settles)
			SpreadBoxes.step(items, fixed, area, 6.0)
		n += 1
		if SpreadBoxes.covered(items, fixed) > 0:
			bad += 1
			print("FAIL: %d of %d boxes cover something in case %d" % [SpreadBoxes.covered(items, fixed), items.size(), k])
		var still := 0.0
		for i in 3:
			var was := items.map(func(it): return it.c)
			SpreadBoxes.step(items, fixed, area, 6.0)
			for j in items.size():
				still = maxf(still, (was[j] as Vector2).distance_to(items[j].c))
		n += 1
		if still > 6.0:
			bad += 1
			print("FAIL: case %d does not come to rest: %.1f pixels a picture" % [k, still])
		n += 1
		if items.any(func(it): return not area.grow(1.0).encloses(Rect2(it.c - it.size * 0.5, it.size))):
			bad += 1
			print("FAIL: case %d: outside its part of the screen" % k)
	print("Spread boxes test: %d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)
