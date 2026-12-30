extends RefCounted
## LIGHT2: pictures of the map of light, old beside new, from the same place; and what it does with a load, another town, another island and the end of the game. (--qa=res://tests/qa/shade_map.gd)
##   --shot=x.jpg [--hours=8,12,16] [--views=usual,close,lane,quay,arch] [--at=name:x,z,yaw,pitch,dist;...] [--apart] (also the map alone, without the sun) [--bare] (old without dark corners too)
const QA := preload("res://tests/qa/qa.gd")
var m
var tree: SceneTree
var map
var small_steps := true                    # the first photo: the sky's light follows the hour over some pictures


func run(m_) -> void:
	m = m_
	tree = m.get_tree()
	map = m.get_node("ShadeMap")
	Play.cfg["autosave"] = false
	ShadeMap.ready()
	ShadeMap.cfg.ahead.merge({"apart": [0.0, 0.0], "words": [0.0, 0.0], "programs": [0.0, 0.0]}, true)      # (stops do not matter here)
	Growth.speed = "paused"
	m.get_viewport().disable_3d = true                           # (a whole picture takes seconds without a graphics card: only the photos are painted)
	for i in 40: await tree.process_frame
	while not m.field._steps.is_empty(): await tree.process_frame
	QA.prep(m, 12.0)
	m.get_viewport().msaa_3d = Viewport.MSAA_4X                  # (the cloud's drawing program finds no corners at 2: claude/engine-facts.md)
	ProjectSettings.set_setting("rendering/anti_aliasing/quality/msaa_3d", Viewport.MSAA_4X)
	print("Shade map: %s, can %s, step %s" % [RenderingServer.get_video_adapter_name(), ShadeMap.can(), map.step])
	var shot := QA.arg("shot", "/tmp/x.jpg")
	var views := _views()
	var hours := QA.arg("hours", "12").split(",")
	var first := {}
	for v in views:
		for h in hours:
			await _place(v, float(h))
			first[v[0] + h] = await _photo(shot, "%s-%s-old" % [v[0], h.pad_zeros(2)])
			if QA.has("bare"):
				Quality.set_one("corners", "off", false)
				await _photo(shot, "%s-%s-bare" % [v[0], h.pad_zeros(2)])
				Quality.set_one("corners", "now", false)
	if views.size() * hours.size() > 1:                          # (is the first place the same once others have been looked at? near roofs and the sky remember)
		await _place(views[0], float(hours[0]))
		await _photo(shot, "")
		await _place(views[0], float(hours[0]))
		var again := await _photo(shot, "")
		print("Shade map: the first place once more, still without the map: %.3f %% of the dots differ" % _other(first[views[0][0] + hours[0]], again))
		first[views[0][0] + hours[0]] = again
	var t0 := Time.get_ticks_msec()
	map.switch(true)
	for v in views:
		for h in hours:
			await _place(v, float(h))
			await _ready()
			if t0 > 0: print("Shade map: ready after %d ms and %d pictures; box %s, points %s, %d squares looked at, %d materials, %d kinds, layers changed %d, why '%s'" % [Time.get_ticks_msec() - t0, Engine.get_process_frames(), str(map.box), str(map._n), map.looks, map._mats.size(), ShadeMap._copies.size(), map._laid.size(), map.why])
			t0 = 0
			if QA.has("dump"): _dump(shot, "%s-%s" % [v[0], h.pad_zeros(2)])
			await _photo(shot, "%s-%s-new" % [v[0], h.pad_zeros(2)])
			if QA.has("apart"):
				map.set_process(false)
				var s: float = m.sun.light_energy
				m.sun.light_energy = 0.0
				await _photo(shot, "%s-%s-map" % [v[0], h.pad_zeros(2)])
				m.sun.light_energy = s
				map.set_process(true)
	var no := []
	for own in ShadeMap._copies:
		if ShadeMap._copies[own][0] == null and ShadeMap._copies[own][1] != null: no.append(ShadeMap._copies[own][1].resource_path.get_file())
	print("Shade map: lit by themselves or not understood: ", no)
	# off: the picture is the old one again, to the last dot
	map.switch(false)
	for v in views.slice(0, 1):
		await _place(v, float(hours[0]))
		await _photo(shot, "")
		await _place(v, float(hours[0]))
		var b := await _photo(shot, "")
		var a: Image = first[v[0] + hours[0]]
		print("Shade map: off again: %.3f %% of the dots differ%s" % [_other(a, b), "" if _other(a, b) == 0.0 else " (NOT AS IT WAS: the white dots in the picture 'apart'; a boat at its mooring moves, and trees just between their near and far picture may take either)"])
		var d := Image.create_empty(a.get_width(), a.get_height(), false, Image.FORMAT_RGB8)
		for y in a.get_height():
			for x in a.get_width():
				if a.get_pixel(x, y) != b.get_pixel(x, y): d.set_pixel(x, y, Color.WHITE)
		if _other(a, b) > 0.0: d.save_jpg(shot.replace(".jpg", "-%s-%s-apart.jpg" % [v[0], hours[0].pad_zeros(2)]), 0.9)
	print("Shade map: done")
	tree.quit()


func _views() -> Array:
	var out := []
	var big: int = Towns.ids()[0]
	for t in Towns.ids():
		if Play.families(int(t)) > Play.families(big): big = int(t)
	var w: Vector2 = Towns.book(big).at
	for v in QA.arg("views", "usual,close").split(",", false):
		var d: Array = {"usual": [0, 0, 75, -36, 60], "close": [0, 0, 30, -30, 24], "high": [0, 0, 75, -45, 120]}[v]
		out.append([v, w.x + d[0], w.y + d[1], d[2], d[3], d[4]])
	for one in QA.arg("at").split(";", false):
		var n := one.get_slice(":", 1).split_floats(",")
		out.append([one.get_slice(":", 0)] + Array(n))
	return out


func _place(v: Array, hour: float) -> void:
	small_steps = small_steps or absf(m.time_h - hour) > 0.01
	m._set_time(hour)
	QA.look(m, Vector3(v[1], maxf(0.0, m.cam.ground_h(v[1], v[2])) + (v[6] if v.size() > 6 else 1.0), v[2]), v[3], v[4], v[5])
	for i in 4: await tree.process_frame


func _ready() -> void:
	map.cfg.work.points = 60000
	var from: int = map.passes
	var n := 0
	while (map.step != "ready" or map.weight < 1.0 or map.passes == from and map._sun_way().angle_to(map._sun_done) > 0.01) and n < 3000:
		if map.step == "ready" and map._jobs.is_empty() and map.passes == from: map._stale = true
		if map.step == "ready": map.weight = 1.0
		await tree.process_frame
		n += 1
	if n >= 3000: print("Shade map: NOT READY: step %s, %d jobs, due %d" % [map.step, map._jobs.size(), map._due.size()])


## The map itself, as it lies on the card (for looking at it outside the game).
func _dump(shot: String, name: String) -> void:
	var rd := RenderingServer.get_rendering_device()
	for k in ["high", "dark", "paint", "map"]:
		var f := FileAccess.open(shot.replace(".jpg", "-%s-%s.bin" % [name, k]), FileAccess.WRITE)
		f.store_buffer(rd.texture_get_data(map._t[k], 0))
		f.close()
	print("Shade map: DUMP hm %s at %s, box %s, points %s" % [map._hm, map._hm_at, map.box, map._n])


func _photo(shot: String, name: String) -> Image:
	RoofTiles.pump(-1.0)
	for i in 20: await tree.process_frame
	m.get_viewport().disable_3d = false
	for i in 10 if small_steps else 3: await tree.process_frame
	await RenderingServer.frame_post_draw
	var im: Image = m.get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	m.get_viewport().disable_3d = true
	small_steps = false
	if name != "": im.save_jpg(shot.replace(".jpg", "-%s.jpg" % name), 0.93)
	return im


static func _other(a: Image, b: Image) -> float:
	var x := a.get_data()
	var y := b.get_data()
	var n := 0
	for i in range(0, x.size(), 3):
		if x[i] != y[i] or x[i + 1] != y[i + 1] or x[i + 2] != y[i + 2]: n += 1
	return 300.0 * n / x.size()
