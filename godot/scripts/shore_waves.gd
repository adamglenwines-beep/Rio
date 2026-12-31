class_name ShoreWaves
extends RefCounted
## V14 (26 Dec 2026), a living shore: hands the picture of the waves near land (tools/sea/shore_waves.py: when a crest passes, how much of the swell comes in)
## to the sea, the ground and the rocks, and lays the calm behind breakwalls and quays built in play over it, on a thread, so that nothing stands still.
## Looks only: no rule, boat or depth reads any of it. Numbers: data/water.json -> live. Test tools "Sea: waves run up the shore"; --oldshore.

static var _base: Image              # the picture as made for the bare islands (half floats: seconds, share), laid out like the shore map
static var _tex: ImageTexture
static var _now: Image               # the picture on the screen: the sea's floats ask it too (left)
static var _sig := 0                 # which walls the picture on the screen has in it
static var _task := -1
static var _done: Image
static var _next := []               # [walls] still to be worked out, when more was built meanwhile


static func on() -> bool:
	return StoneRun.on("sea_shore") and SeaMend.lace()


## N2 (28 Dec 2026): long foam fronts, holes that stretch behind them, collars and webs round the rocks (water.json -> fronts; Test tools "Sea: long foam fronts"; --oldfronts).
static func fronts() -> bool:
	return StoneRun.on("sea_fronts") and on()


## A new scene, or a new game: begin again.
static func fresh() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_done = null
	_next = []
	_sig = 0
	_base = null
	_now = null
	_tex = null
	Calm.fresh()


## Put the islands' pictures side by side, as main.gd _depth_bake() does with their depths, and tell every shader where they lie.
static func start(rect: Vector4, live: Dictionary, heights: Texture2D = null, long: Dictionary = {}) -> void:
	fresh()
	var S := Calm.isles()                                          # (the same picture the rule for unloading reads)
	if S.img == null:
		return
	_base = S.img
	_now = _base
	var where := Projection(Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO)
	var mg := float(Island.sea.get("shore_margin", 32.0))
	var wide := Vector4(Island.half + mg, 0, 0, 0)
	for i in range(1, mini(Island.isles.size(), 4)):
		var isl: Dictionary = Island.isles[i]
		var shift: Vector2 = isl.shift[1]
		where[i - 1] = Vector4((isl.at as Vector2).x, (isl.at as Vector2).y, shift.x, shift.y)
		wide[i] = float(isl.half) + mg
	_tex = ImageTexture.create_from_image(_base)
	var R := RenderingServer
	R.global_shader_parameter_set("shore_waves", _tex)
	R.global_shader_parameter_set("shore_waves_at", rect)
	if heights:
		R.global_shader_parameter_set("shore_land", heights)      # N2: the sand's own height, smooth, for the edge of the sheet
	if long.has("land"):
		var L: Array = long.land.long
		R.global_shader_parameter_set("shore_long", Vector4(L[0], L[1], L[2], L[3]))
	R.global_shader_parameter_set("shore_isles", where)
	R.global_shader_parameter_set("shore_half", wide)
	numbers(live)


## The land's numbers (the sea's own go to its material: SeaMend.numbers).
static func numbers(live: Dictionary) -> void:
	var L: Dictionary = live.get("land", {})
	for k in ["run", "sheet"]:
		if L.has(k):
			RenderingServer.global_shader_parameter_set("shore_" + k, Vector4(L[k][0], L[k][1], L[k][2], L[k][3]))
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
		_now = _done
		_done = null
		if _next.size() > 0:                                    # something else was built meanwhile
			var again := _next
			_next = []
			_begin(again[0])
	var C: Dictionary = Calm.cfg
	RenderingServer.global_shader_parameter_set("shore_calm", Vector4(float(C.calm_below), float(C.look.foam), float(C.look.swell) / Sea.lift(), 1.0e5 if walled() else float(live.get("from", [0, 0, 58.0])[2])))
	RenderingServer.global_shader_parameter_set("shore_beat", Vector4(Sea.now(), TAU / float(sea.waves[0][4]), (2.0 if fronts() else 1.0) if on() else 0.0, float(live.get("uneven", 0.3))))


## Something in the water was built or taken away (main.gd, where the foam round it is made again): work out the calm behind breakwalls and quays
## anew, on a thread; the sea takes it when it is ready (tick). to_map: a spot's place in the packed picture.
static func walls(services: Array, to_map: Callable) -> void:
	if _base == null:
		return
	var segs := Calm.segments(services, to_map)
	var sig := hash(segs) if not segs.is_empty() else 0
	if sig == _sig:
		return
	_sig = sig
	if _task >= 0:
		_next = [segs]
	else:
		_begin(segs)


static func _begin(segs: PackedVector2Array) -> void:
	var S := Calm.isles()
	var W: Dictionary = Calm.cfg.walls
	_task = WorkerThreadPool.add_task(func() -> void: _done = calm(S, segs, W), false, "calm behind walls")


## Is a picture with walls on the screen? Then the sea looks it up further out too (the bare islands' ends 58 m from land).
static func walled() -> bool:
	return _now != null and _now != _base


## What is left of the moving swell at a spot (packed map), as roll_left in the water shader: a boat in a calm bay lies as still as the water round it.
static func left(p: Vector2, rect: Vector4) -> float:
	return left_there(p, rect) if on() else 1.0


## The same for who has asked on() already (FPS2: the sea, once a picture for all boats).
static func left_there(p: Vector2, rect: Vector4) -> float:
	if _now == null:
		return 1.0
	var x := int((p.x - rect.x) * rect.z * _now.get_width())
	var y := int((p.y - rect.y) * rect.w * _now.get_height())
	if x < 0 or y < 0 or x >= _now.get_width() or y >= _now.get_height():
		return 1.0
	return lerpf(float(Calm.cfg.look.swell) / Sea.lift(), 1.0, _now.get_pixel(x, y).g)


## A copy of the picture with the calm behind those walls in it: exactly what Calm.share() answers (the same spots, two metres apart, mixed in the same way).
## Plain data only: runs on a thread.
static func calm(S: Dictionary, segs: PackedVector2Array, W: Dictionary) -> Image:
	var base: Image = S.img
	if segs.is_empty():
		return base
	var out: Image = base.duplicate()
	var far := float(W.reach)
	var step := Calm.STEP
	var w := base.get_width()
	var h := base.get_height()
	var o: Vector2 = S.lo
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
		var x0 := maxi(int(box.position.x) / step * step, 0)       # (on the same squares wherever the box begins)
		var y0 := maxi(int(box.position.y) / step * step, 0)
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
				mine.append(segs[i])
				mine.append(segs[i + 1])
		var cut := PackedFloat32Array()
		cut.resize(gw * gh)
		for gy in gh:
			for gx in gw:
				cut[gy * gw + gx] = Calm.kept_out(o + Vector2(x0 + gx * step + 1.0, y0 + gy * step + 1.0), mine, S, W)
		var soft := Image.create_from_data(gw, gh, false, Image.FORMAT_RF, cut.to_byte_array())
		soft.resize(row, gh * step, Image.INTERPOLATE_BILINEAR)
		var c := soft.get_data().to_float32_array()
		for i in c.size():
			if c[i] > 0.0:
				v[2 * i + 1] *= 1.0 - c[i]
		here = Image.create_from_data(row, gh * step, false, Image.FORMAT_RGF, v.to_byte_array())
		here.convert(Image.FORMAT_RGH)
		out.blit_rect(here, Rect2i(0, 0, row, gh * step), near.position)
	return out
