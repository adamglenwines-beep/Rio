extends RefCounted
## LIGHT2: what the map of light does when something is built, when another town is looked at, over night, after a load and a new game, and when the game is closed in the middle of it. Needs the PC renderer; paints nothing.
##   --qa=res://tests/qa/shade_map_ways.gd [--close=ahead|land|look|work] (only: close it there)
const QA := preload("res://tests/qa/qa.gd")
static var stage := 0
var m
var tree: SceneTree
var map
static var bad := 0


func ok(c: bool, what: String) -> void:
	print("Shade map ways: %s: %s" % ["ok" if c else "FAIL", what])
	if not c: bad += 1


func _until(what: Callable, most: int) -> bool:
	for i in most:
		if what.call(): return true
		await tree.process_frame
	return false


func _high(p: Vector2) -> float:
	var c := Vector2i(((p - map._hm_at) / float(map.cfg.look.dot)).floor())
	return RenderingServer.get_rendering_device().texture_get_data(map._t.high, 0).to_float32_array()[c.y * map._hm.x + c.x]


func run(m_) -> void:
	m = m_
	tree = m.get_tree()
	m.get_viewport().disable_3d = true
	Play.cfg["autosave"] = false
	ShadeMap.ready()
	ShadeMap.cfg.work.points = 60000
	ShadeMap.cfg.ahead.merge({"apart": [0.0, 0.0], "words": [1.0, 0.0], "programs": [0.0, 0.0]}, true)      # (stops do not matter here)
	map = m.get_node("ShadeMap")
	for i in 20: await tree.process_frame
	while not m.field._steps.is_empty(): await tree.process_frame
	Growth.speed = "paused"
	if stage == 1:
		ok(map.step != "off", "after a load it is on again by itself")
		ok(await _until(func(): return map.step == "ready", 6000), "and ready after %d squares and %d passes" % [map.looks, map.passes])
		stage = 2
		m.field.new_game()
		await _until(func(): return m.field.plots.houses.is_empty(), 600)
		for i in 60: await tree.process_frame
		ok(map.why == "", "a new game: %s, town %d, box %s" % [map.step, map.town, map.box])
		print("Shade map ways: %s" % ("PASS" if bad == 0 else "%d FAIL" % bad))
		map._plan_all(1) if not map._t.is_empty() else null
		await tree.process_frame
		m.get_tree().root.close_requested.emit()
		return
	m.sun_follows = false
	m._set_time(12.0)
	var ids := Towns.ids(false)
	var big: int = ids[0]
	for t in ids:
		if Play.families(int(t)) > Play.families(big): big = int(t)
	var w: Vector2 = Towns.book(big).at
	m.cam.set_view({"target": Vector3(w.x, 2, w.y), "yaw": 75.0, "pitch": -36.0, "dist": 60.0, "fov": 45.0})
	map.switch(true)
	var stop := QA.arg("close")
	if stop != "":
		ok(await _until(func(): return map.step == stop or stop == "ahead" and ShadeMap._pot.values().any(func(P): return P.at == 2), 6000), "closed at '%s'" % stop)
		m.get_tree().root.close_requested.emit()
		return
	ok(await _until(func(): return map.step == "ready", 6000), "ready: %d squares, %d passes, %d materials" % [map.looks, map.passes, map._mats.size() + map._twins.size()])
	ok(await _until(func(): return map.weight >= 1.0, 3000), "and faded in")
	for i in 4: await tree.process_frame
	ok(ShadeMap.corners_left() == 0.0 and not m.env.ssao_enabled, "no dark corners then")
	ok(m.fill.light_cull_mask == ShadeMap.LIT and m.valley_sea.layers & ShadeMap.LIT, "fill and bounce shine on the sea only")
	# every house is in it, with its roof (town270: they lay in a layer, and at a distance, that the small view did not see)
	var H: PackedFloat32Array = RenderingServer.get_rendering_device().texture_get_data(map._t.high, 0).to_float32_array()
	var no := []
	var all := 0
	for h in m.field.plots.houses:
		var p: Vector2 = h.m if h.has("m") else ((h.a as Vector2) + h.b) * 0.5
		var c := Vector2i(((p - map._hm_at) / float(map.cfg.look.dot)).floor())
		if not Rect2i(Vector2i.ZERO, map._hm).has_point(c): continue
		all += 1
		var top := 0.0                                           # (a cottage's middle lies before its door: look three metres round)
		for y in range(maxi(c.y - 6, 0), mini(c.y + 7, map._hm.y)):
			for x in range(maxi(c.x - 6, 0), mini(c.x + 7, map._hm.x)): top = maxf(top, H[y * map._hm.x + x])
		if top < PlotField.height(p.x, p.y) + 2.5: no.append(p.snapped(Vector2.ONE))
	ok(all > 5 and no.size() <= all * 0.1, "%d of %d houses are in the map; not (building works?): %s" % [all - no.size(), all, no])
	# built
	var spot := w + Vector2(12, 0)
	var was := _high(spot)
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	(box.mesh as BoxMesh).size = Vector3(8, 40, 8)
	box.position = Vector3(spot.x, 0, spot.y)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/plaster.gdshader")
	box.material_override = mat
	var looks: int = map.looks
	var passes: int = map.passes
	m.add_child(box)
	await _until(func(): return map.passes > passes and map._jobs.is_empty(), 3000)
	ok(absf(_high(spot) - 20.0) < 0.5, "something new stands there: the height there was %.1f, now %.1f" % [was, _high(spot)])
	ok(map.looks - looks <= 8, "only the squares round it were looked at anew (%d of %d)" % [map.looks - looks, map._tiles.x * map._tiles.y])
	ok(map._mats.has(mat.get_instance_id()), "its material reads the map")
	# a kind of material that was not there before: it keeps its own light until its copy has been made
	var odd := StandardMaterial3D.new()
	odd.clearcoat_enabled = true
	odd.cull_mode = BaseMaterial3D.CULL_FRONT
	odd.vertex_color_use_as_albedo = true
	odd.metallic_texture = GradientTexture2D.new()
	odd.roughness_texture = odd.metallic_texture
	var other_box: MeshInstance3D = box.duplicate()
	other_box.material_override = odd
	other_box.position.x += 9.0
	var had: int = ShadeMap._copies.size()
	m.add_child(other_box)
	for i in 3: await tree.process_frame
	ok(not map._twins.has(odd) and ShadeMap._pot.size() == 1, "a new kind of material: its copy is being made")
	ok(await _until(func(): return map._twins.has(odd), 4000) and ShadeMap._copies.size() == had + 1 and ShadeMap._pot.is_empty(), "and then it is given out")
	other_box.queue_free()
	box.queue_free()
	for i in map._tiles.x * map._tiles.y: map._due[Vector2i(i % map._tiles.x, i / map._tiles.x)] = 0
	await _until(func(): return map._due.is_empty() and map._eye_busy == 0, 600)
	ok(absf(_high(spot) - was) < 0.5, "taken away: %.1f again, once its square has had its turn" % _high(spot))
	# the sun
	passes = map.passes
	m._set_time(12.2)
	await _until(func(): return map.passes > passes, 1500)
	ok(map.passes == passes + 1, "the sun has moved: worked out anew, once")
	m._set_time(23.0)
	for i in 4: await tree.process_frame
	ok(ShadeMap.corners_left() == 1.0 and m.env.ssao_enabled == Quality.corners(), "at night all as it was")
	m._set_time(12.0)
	# another town
	if ids.size() > 1:
		var other: int = ids[0] if ids[0] != big else ids[1]
		var o: Vector2 = Towns.book(other).at
		m.cam.set_view({"target": Vector3(o.x, 2, o.y), "yaw": 75.0, "pitch": -36.0, "dist": 60.0, "fov": 45.0})
		ok(await _until(func(): return map.town == other and map.step == "ready", 6000), "town %d: its own box %s" % [other, map.box])
		ok(map.box.has_point(Vector3(o.x, map.box.get_center().y, o.y)), "round its well")
	for i in Island.isles.size():
		var a: Vector2 = Island.isles[i].get("at", Vector2.ZERO)
		m.cam.set_view({"target": Vector3(a.x, 2, a.y), "yaw": 75.0, "pitch": -36.0, "dist": 90.0, "fov": 45.0})
		for k in 80: await tree.process_frame
		print("Shade map ways: island %d: town %d, step %s, inside %.1f, corners %.1f, why '%s'" % [i, map.town, map.step, map._inside(), ShadeMap.corners_left(), map.why])
	# off and on again in the middle
	map.switch(false)
	ok(m.fill.light_cull_mask == 0xFFFFFFFF and m.sun.layers == 1 and ShadeMap.corners_left() == 1.0 and map._t.is_empty(), "off: lights, layers and corners as they were, nothing left on the card")
	m.cam.set_view({"target": Vector3(w.x, 2, w.y), "yaw": 75.0, "pitch": -36.0, "dist": 60.0, "fov": 45.0})
	map.switch(true)
	await _until(func(): return map.step == "work", 6000)
	stage = 1
	SaveGame.save(m.field, "shadetest")
	m.field.load_game("shadetest")
