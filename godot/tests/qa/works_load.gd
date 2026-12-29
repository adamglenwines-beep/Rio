extends RefCounted
## FAULTS4 (29 Dec 2026): after a load the scaffolding round the houses that are being built is as high as those houses. It was put up from the saved town
## before the houses had their floors, two floors high round a house of four, and stood so until something else was built.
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
	print("Works after a load: %d houses being built, floors %s; %d pieces stood, %d ought to: %s" % [high.size(), str(high.values()), stood.size(), ought.size(), "PASS" if ok else "FAIL"])
	m.get_tree().quit(0 if ok else 1)


func places(f) -> Array:
	return [] if f.works_node == null else f.works_node.get_children().map(func(c): return (c as Node3D).position)
