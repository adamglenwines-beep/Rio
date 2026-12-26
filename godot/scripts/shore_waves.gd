class_name ShoreWaves
extends RefCounted
## V14 (26 Dec 2026), a living shore: hands the picture of the waves near land (tools/sea/shore_waves.py: when a crest passes, how much of the swell comes in)
## to the sea, the ground and the rocks, and lays the calm behind breakwalls and quays built in play over it, on a thread, so that nothing stands still.
## Looks only: no rule, boat or depth reads any of it. Numbers: data/water.json -> live. Test tools "Sea: waves run up the shore"; --oldshore.

static var _base: Image              # the picture as made for the bare islands (half floats: seconds, share), laid out like the shore map
static var _tex: ImageTexture
static var _low: ImageTexture
static var _rect := Vector4.ZERO
static var _sig := 0                 # which walls the picture on the screen has in it
static var _task := -1
static var _done: Image
static var _swell := Vector2(0.0, -1.0)     # where the open sea's first wave runs to
static var _next := []               # [walls, numbers] still to be worked out, when more was built meanwhile


static func on() -> bool:
	return StoneRun.on("sea_shore") and SeaMend.lace()


## A new scene, or a new game: begin again.
static func fresh() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_done = null
	_next = []
	_sig = 0
	_base = null
	_tex = null
	_low = null


## Put the islands' pictures side by side, as main.gd _depth_bake() does with their depths, and tell every shader where they lie.
static func start(rect: Vector4, live: Dictionary) -> void:
	fresh()
	_rect = rect
	var w := int(round(1.0 / rect.z))
	var h := int(round(1.0 / rect.w))
	_base = Image.create(w, h, false, Image.FORMAT_RGH)
	_base.fill(Color(0.0, 1.0, 0.0))
	var low := Image.create(w, h, false, Image.FORMAT_RH)     # the smoothed height of the beaches, so that the edge of the sheet does not follow the ground's 1 m stairs
	low.fill(Color(99.0, 0.0, 0.0))
	var mg := float(Island.sea.get("shore_margin", 32.0))
	var lo := Vector2(rect.x, rect.y)
	var where := Projection(Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO)
	var wide := Vector4(Island.half + mg, 0, 0, 0)
	for i in Island.isles.size():
		var isl: Dictionary = Island.isles[i]
		var hw := float(isl.half) + mg
		var side := int(round(2.0 * hw))
		var shift: Vector2 = isl.shift[1] if Island.isles.size() > 1 else Vector2.ZERO
		if i in [1, 2, 3]:
			where[i - 1] = Vector4((isl.at as Vector2).x, (isl.at as Vector2).y, shift.x, shift.y)
			wide[i] = hw
		var path := "res://data/islands/%s_waves.bin" % str(isl.name)
		if not FileAccess.file_exists(path):
			continue
		var raw := FileAccess.get_file_as_bytes(path).decompress(side * side * 4, FileAccess.COMPRESSION_DEFLATE)
		if raw.size() != side * side * 4:
			push_warning("%s does not fit its island: run tools/sea/shore_waves.py again" % path)
			continue
		var at: Vector2 = (isl.at as Vector2) - Vector2(hw, hw) + shift - lo
		_base.blit_rect(Image.create_from_data(side, side, false, Image.FORMAT_RGH, raw), Rect2i(0, 0, side, side), Vector2i(at.round()))
		var sand := path.replace("_waves.bin", "_beach.bin")
		if FileAccess.file_exists(sand):
			raw = FileAccess.get_file_as_bytes(sand).decompress(side * side * 2, FileAccess.COMPRESSION_DEFLATE)
			if raw.size() == side * side * 2:
				low.blit_rect(Image.create_from_data(side, side, false, Image.FORMAT_RH, raw), Rect2i(0, 0, side, side), Vector2i(at.round()))
	_tex = ImageTexture.create_from_image(_base)
	var R := RenderingServer
	R.global_shader_parameter_set("shore_waves", _tex)
	_low = ImageTexture.create_from_image(low)
	R.global_shader_parameter_set("shore_low", _low)
	R.global_shader_parameter_set("shore_waves_at", rect)
	R.global_shader_parameter_set("shore_isles", where)
	R.global_shader_parameter_set("shore_half", wide)
	numbers(live)


## The land's numbers (the sea's own go to its material: SeaMend.numbers).
static func numbers(live: Dictionary) -> void:
	var L: Dictionary = live.get("land", {})
	for k in ["run", "sheet"]:
		if L.has(k):
			RenderingServer.global_shader_parameter_set("shore_" + k, Vector4(L[k][0], L[k][1], L[k][2], L[k][3]))
	RenderingServer.global_shader_parameter_set("shore_even", float(L.get("even", 0.4)))
	RenderingServer.global_shader_parameter_set("shore_damp", float(L.get("damp", 0.45)))
	var c: Array = L.get("colour", [0.5, 0.66, 0.62])
	RenderingServer.global_shader_parameter_set("shore_sheet_col", Color(c[0], c[1], c[2]))


## Each frame: the sea's clock, for the land too. sea: the island's sea, whose first wave gives the beat.
static func tick(sea: Sea, live: Dictionary) -> void:
	if _tex == null or sea.waves.is_empty():
		return
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_tex.update(_done)
		_done = null
		if _next.size() > 0:                                    # something else was built meanwhile
			var again := _next
			_next = []
			_begin(again[0], again[1])
	_swell = sea.waves[0][0]
	RenderingServer.global_shader_parameter_set("shore_beat", Vector4(Sea.now(), TAU / float(sea.waves[0][4]), 1.0 if on() else 0.0, float(live.get("uneven", 0.3))))


## Something in the water was built, grew or was taken away (main.gd, where the foam round it is made again): work out the calm behind breakwalls and quays
## anew, on a thread; the sea takes it when it is ready (tick). to_map: a spot's place in the packed picture.
static func walls(services: Array, to_map: Callable, live: Dictionary) -> void:
	if _base == null:
		return
	var segs := segments(services, to_map)
	var sig := hash(segs) if not segs.is_empty() else 0
	if sig == _sig:
		return
	_sig = sig
	if _task >= 0:
		_next = [segs, live.get("walls", {})]
	else:
		_begin(segs, live.get("walls", {}))


static func _begin(segs: PackedVector2Array, W: Dictionary) -> void:
	var swell := _swell
	_task = WorkerThreadPool.add_task(func() -> void: _done = calm(_base, _rect, segs, W, swell), false, "calm behind walls")


## The straight pieces that stand in the way of waves, two points each: breakwalls, and the faces of quays that stand in the water; half-built ones as far as they stand.
static func segments(services: Array, to_map: Callable) -> PackedVector2Array:
	var out := PackedVector2Array()
	for sv in services:
		if not str(sv.kind) in ["breakwall", "quay"]:
			continue
		var s: Dictionary = sv if not HarbourSite.is_one(sv) else HarbourSiteView.part(sv)
		if s.is_empty():
			continue
		var ring := PackedVector2Array()
		if str(s.kind) == "breakwall" and s.has("pts"):
			ring = PackedVector2Array(s.pts)
		elif str(s.kind) == "quay" and s.has("poly"):
			ring = Quay.outline(s.poly)
			if ring.size() > 0:
				ring.append(ring[0])
		for i in ring.size() - 1:
			var a := ring[i]
			var b := ring[i + 1]
			if str(s.kind) == "quay" and minf(PlotField.height_raw(a.x, a.y), PlotField.height_raw(b.x, b.y)) >= 0.4:
				continue
			var ma: Vector2 = to_map.call(a)
			var mb: Vector2 = to_map.call(b)
			if not is_inf(ma.x) and not is_inf(mb.x):
				out.append(ma)
				out.append(mb)
	return out


## A copy of the picture with the calm behind those walls in it. From each spot a fan of lines is drawn back to where the waves come from (halfway between the
## open swell and the way the crests run there); the share of them that a wall cuts is the share of the swell that does not come in. Plain data only: runs on a thread.
static func calm(base: Image, rect: Vector4, segs: PackedVector2Array, W: Dictionary, swell: Vector2) -> Image:
	var out: Image = base.duplicate()
	var far := float(W.get("reach", 45.0))
	var takes := float(W.get("takes", 0.85))
	var fan := deg_to_rad(float(W.get("fan", 60.0)))
	var rays := maxi(int(W.get("rays", 11)), 3)
	var step := 2                                                  # metres between two spots that are worked out
	var w := base.get_width()
	var h := base.get_height()
	var o := Vector2(rect.x, rect.y)
	# walls near each other are worked out together, so that no spot is calmed twice
	var boxes: Array[Rect2] = []
	for i in range(0, segs.size(), 2):
		var r := Rect2(segs[i] - o, Vector2.ZERO).expand(segs[i + 1] - o).grow(far)
		var k := 0
		while k < boxes.size():
			if boxes[k].intersects(r):
				r = r.merge(boxes[k])
				boxes.remove_at(k)
				k = 0
			else:
				k += 1
		boxes.append(r)
	for box in boxes:
		var x0 := maxi(int(box.position.x), 0)
		var y0 := maxi(int(box.position.y), 0)
		var gw := (mini(int(box.end.x), w) - x0) / step
		var gh := (mini(int(box.end.y), h) - y0) / step
		if gw < 4 or gh < 4:
			continue
		var near := Rect2i(x0, y0, gw * step, gh * step)
		var here := base.get_region(near)
		here.convert(Image.FORMAT_RGF)
		var v := here.get_data().to_float32_array()
		var row := gw * step
		var mine := PackedVector2Array()
		for i in range(0, segs.size(), 2):
			if box.grow(1.0).has_point(segs[i] - o):
				mine.append(segs[i] - o - Vector2(x0, y0))
				mine.append(segs[i + 1] - o - Vector2(x0, y0))
		var cut := PackedFloat32Array()
		cut.resize(gw * gh)
		for gy in gh:
			for gx in gw:
				var p := Vector2(gx * step + 1.0, gy * step + 1.0)
				var close := PackedVector2Array()
				for i in range(0, mine.size(), 2):
					if Geometry2D.get_closest_point_to_segment(p, mine[i], mine[i + 1]).distance_squared_to(p) < far * far:
						close.append(mine[i])
						close.append(mine[i + 1])
				if close.is_empty():
					continue
				var xa := maxi(gx * step - 3, 0)
				var xb := mini(gx * step + 3, row - 1)
				var ya := maxi(gy * step - 3, 0)
				var yb := mini(gy * step + 3, gh * step - 1)
				var g := Vector2(v[2 * (gy * step * row + xb)] - v[2 * (gy * step * row + xa)], v[2 * (yb * row + gx * step)] - v[2 * (ya * row + gx * step)])
				var way := (g.normalized() + swell)
				way = way.normalized() if way.length() > 0.3 else swell
				var got := 0.0
				var all := 0.0
				for i in rays:
					var t := 2.0 * i / (rays - 1) - 1.0
					var weight := exp(-1.6 * t * t)
					all += weight
					var to := p - way.rotated(t * fan) * far
					var first := far
					for j in range(0, close.size(), 2):
						var hit: Variant = Geometry2D.segment_intersects_segment(p, to, close[j], close[j + 1])
						if hit != null:
							first = minf(first, p.distance_to(hit))
					got += weight * (1.0 - smoothstep(0.55, 1.0, first / far))
				cut[gy * gw + gx] = got / all
		var soft := Image.create_from_data(gw, gh, false, Image.FORMAT_RF, cut.to_byte_array())
		soft.resize(row, gh * step, Image.INTERPOLATE_BILINEAR)
		var c := soft.get_data().to_float32_array()
		for i in c.size():
			if c[i] > 0.0:
				v[2 * i + 1] *= 1.0 - takes * c[i]
		here = Image.create_from_data(row, gh * step, false, Image.FORMAT_RGF, v.to_byte_array())
		here.convert(Image.FORMAT_RGH)
		out.blit_rect(here, Rect2i(0, 0, row, gh * step), near.position)
	return out
