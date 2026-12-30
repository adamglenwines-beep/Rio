extends RefCounted
func run(m) -> void:
	var f = m.field
	for i in 10: await m.get_tree().process_frame
	var near := func(x: float, z: float) -> float:
		var b := 1e9
		for h in f.plots.houses: b = minf(b, (h.m as Vector2).distance_to(Vector2(x, z)))
		return b
	print("CNT houses %d near fronts %.1f near lane %.1f" % [f.plots.houses.size(), near.call(93.4, -7.5), near.call(71.0, -44.0)])
	m.get_tree().quit()
