extends RefCounted
## FAULTS4 (29 Dec 2026): after a load the scaffolding round the houses that are being built is as high as those houses. It was put up from the saved town
## before the houses had their floors, two floors high round a house of four, and stood so until something else was built.
## And nowhere does it stand higher than the roof of the house it is for: a low cottage had four floors of it.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=<a save with houses being built> --qa=res://tests/qa/works_load.gd

func run(m) -> void:
	var f = m.field
	for i in 60:
		await m.get_tree().process_frame
	f.finish_steps()
	var high := {}
	for h in f.plots.houses:
		if str(h.get("kind", "")) != "annex" and BuildingWorks.has(f.house_id(h)):
			high[f.house_id(h)] = int(h.floors)
	var stood := places(f)
	f._works_sig = ""                                          # put up once more, from the houses as they are now
	f._draw_works()
	for i in 200:
		if f.pace == null or f._works_sig != "" and stood != places(f):
			break
		await m.get_tree().process_frame
	var ought := places(f)
	var ok := not high.is_empty() and not stood.is_empty() and stood == ought
	ok = under_the_roofs(f) and ok
	print("Works after a load: %d houses being built, floors %s; %d pieces stood, %d ought to: %s" % [high.size(), str(high.values()), stood.size(), ought.size(), "PASS" if ok else "FAIL"])
	m.get_tree().quit(0 if ok else 1)


func places(f) -> Array:
	return [] if f.works_node == null else f.works_node.get_children().map(func(c): return (c as Node3D).position)


## The top of the scaffolding against the top of the house as it is drawn (its chimney with it), for each house being built.
func under_the_roofs(f) -> bool:
	var ok := true
	var cots := 0
	for h in f.plots.houses:
		if str(h.get("kind", "")) == "annex" or not BuildingWorks.has(f.house_id(h)):
			continue
		var roof := -INF
		for mi in f.house_nodes[h.key].find_children("*", "MeshInstance3D", true, false):
			roof = maxf(roof, ((mi as Node3D).global_transform * (mi as MeshInstance3D).get_aabb()).end.y)
		var top := -INF
		for at in places(f):
			if Vector2(at.x, at.z).distance_to(h.c) < 8.0 and absf(at.y - float(h.floor_y) - 2.0 * roundf((at.y - float(h.floor_y)) / 2.0)) < 0.001:       # (its own: its lifts are counted from its floor)
				top = maxf(top, at.y + float(BuildingWorks.cfg.lift_m))
		cots += 1 if h.has("cottage") else 0
		var good := top > float(h.floor_y) and top <= roof
		print("  %s: scaffolding %.1f m, house %.1f m to its highest point: %s" % [f.house_id(h), top - float(h.floor_y), roof - float(h.floor_y), "ok" if good else "TOO HIGH"])
		ok = ok and good
	print("  cottages among them: %d" % cots)
	return ok
