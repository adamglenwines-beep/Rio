class_name SeaWash
extends RefCounted
## Sea round one (22 Dec 2026): what stands in the water, for the foam. A top-down picture of how far each spot is
## (0 to REACH metres) from the nearest sea rock, cliff boulder, pier leg or breakwall, at half-metre squares, laid out
## like the shore map (scripts/shore_map.gd). The water shader draws the wash round them from it. Looks only: the shore
## map that calms the waves, and every rule about boats and depth, are left alone. Made again when something is built.

const REACH := 6.0
const CELL := 0.5
static var boulders := []            # [Vector2, radius] of the cliff-foot rocks, noted when main.gd makes them
static var _sig := ""
static var _img: Image
static var _tex: ImageTexture
static var _d := PackedByteArray()   # HARB1: the picture's numbers, kept: while a quay, pier or breakwall goes up only the foam round its new stretch is put in
static var _plain := ""              # what stood when it was made, however far those that are being built were
static var _steps := {}              # a work's spot -> how much of it was in it


## A new scene: its material has no picture yet, so make one even if nothing has changed.
static func fresh() -> void:
	_sig = ""
	_tex = null
	_plain = ""
	_steps = {}


## A short text that changes when anything standing in the water does.
static func signature(tree: SceneTree, services: Array, steps := true) -> String:
	var n := 0
	for s in services:
		if str(s.kind) in ["pier", "dock", "breakwall", "quay"]:
			if not steps and str(s.kind) != "dock" and (_steps.has(s.at) or HarbourSiteView.growing(s)):      # (HARB1: a work, or one finished since: its own stretches are put in as they come)
				continue
			n = hash([n, s.kind, s.get("at"), s.get("dir"), s.get("pts"), s.has("site") if not HarbourSiteView.growing(s) else HarbourSiteView.step(s) + 2])
	return "%s/%d/%d/%d" % [SeaRocks.sig() + str(SeaRocks.aside.keys()), boulders.size(), n, tree.get_node_count_in_group("sea_pile") if steps else 0]


## rect: the shore map's (smallest x, z, 1 / width, 1 / depth). to_map: a spot's place in that map. Returns the
## picture, or null when nothing has changed since last time.
static func build(tree: SceneTree, services: Array, rect: Vector4, to_map: Callable) -> ImageTexture:
	var sig := signature(tree, services)
	if sig == _sig and _tex != null:
		return null
	_sig = sig
	var w := int(round(1.0 / rect.z / CELL))
	var h := int(round(1.0 / rect.w / CELL))
	var plain := signature(tree, services, false)
	var works := services.filter(func(s): return str(s.kind) in ["pier", "breakwall", "quay"] and (_steps.has(s.at) or HarbourSiteView.growing(s)))
	var here := works.map(func(s): return s.at)
	if plain == _plain and _tex != null and _d.size() == w * h and _steps.keys().all(func(at): return here.has(at)):  # HARB1: only the works have grown (one taken away: all of it anew)
		for s in works:
			var now := HarbourSiteView.step(s) if HarbourSiteView.growing(s) else 999
			if _steps.get(s.at, 0) != now:
				_stretch(tree, s, w, h, Vector2(rect.x, rect.y), to_map)
				_steps[s.at] = now
		_img.set_data(w, h, false, Image.FORMAT_R8, _d)
		_tex.update(_img)
		return _tex
	_steps = {}
	_plain = signature(tree, services, false)
	var d := PackedByteArray()
	d.resize(w * h)
	d.fill(255)
	var o := Vector2(rect.x, rect.y)
	if SeaRocks.on:
		for r in SeaRocks.seen():
			if float(r.top) > -0.35:                         # the ones that reach the surface
				_round(d, w, h, o, to_map.call(r.p), float(r.s) * 0.40)
	for b in boulders:
		_round(d, w, h, o, to_map.call(b[0]), float(b[1]) * 0.85)
	for n in tree.get_nodes_in_group("sea_pile"):
		if (n as Node3D).is_inside_tree() and (n as Node3D).visible and not n.is_queued_for_deletion():      # (HARB1: a pile of a pier being built is there from its turn on)
			var p: Vector3 = (n as Node3D).global_position
			_round(d, w, h, o, to_map.call(Vector2(p.x, p.z)), 0.16, 1.6)
	for sv in services:
		if str(sv.kind) in ["pier", "breakwall", "quay"] and HarbourSiteView.growing(sv):
			_steps[sv.at] = HarbourSiteView.step(sv)
		var s: Dictionary = sv if not HarbourSiteView.growing(sv) else HarbourSiteView.part(sv)   # W1: only round what stands of it
		if s.is_empty():
			continue
		if str(s.kind) == "breakwall" and s.has("pts"):
			var line := Breakwall.plain(s.pts)                      # BW1: a curve in few pieces
			for i in line.size() - 1:
				_run(d, w, h, o, to_map.call(line[i]), to_map.call(line[i + 1]), float(Breakwall.cfg.width) * 0.5)
		if str(s.kind) == "quay" and s.has("poly"):              # Q1: along every face that stands in the water
			_faces(d, w, h, o, s, to_map)
	_d = d
	_img = Image.create_from_data(w, h, false, Image.FORMAT_R8, d)
	_tex = ImageTexture.create_from_image(_img)
	return _tex


static func _faces(d: PackedByteArray, w: int, h: int, o: Vector2, s: Dictionary, to_map: Callable) -> void:
	var ring := Quay.outline(s.poly)
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		if minf(PlotField.height_raw(a.x, a.y), PlotField.height_raw(b.x, b.y)) < 0.4:
			_run(d, w, h, o, to_map.call(a), to_map.call(b), 0.1)


## HARB1: the foam round what stands of one work now, put into the kept picture. (More of it stands than before: nothing has to be taken out.)
static func _stretch(tree: SceneTree, whole: Dictionary, w: int, h: int, o: Vector2, to_map: Callable) -> void:
	if str(whole.kind) == "pier":
		var long := Piers.length(int(whole.get("n", 1))) + 4.0
		for n in tree.get_nodes_in_group("sea_pile"):
			if (n as Node3D).is_inside_tree() and (n as Node3D).visible and not n.is_queued_for_deletion():
				var p: Vector3 = (n as Node3D).global_position
				if Vector2(p.x, p.z).distance_to(whole.at) < long:
					_round(_d, w, h, o, to_map.call(Vector2(p.x, p.z)), 0.16, 1.6)
		return
	var s := HarbourSiteView.part(whole) if HarbourSiteView.growing(whole) else whole
	if s.is_empty():
		return
	if not HarbourSiteView.growing(whole) and str(s.kind) == "quay":      # finished: its two ends too
		_faces(_d, w, h, o, s, to_map)
		return
	var line := Breakwall.plain(s.pts)
	var old := HarbourSite.metres(whole) * maxf(0.0, minf(float(_steps.get(whole.at, 0)), float(HarbourSite.cfg.steps)) / float(HarbourSite.cfg.steps) - 0.02)      # (what was in it already)
	var far_end := bool((whole.get("site", {}) as Dictionary).get("far_end", false))
	if far_end:
		line.reverse()
	var gone := 0.0
	for i in line.size() - 1:
		var d := line[i].distance_to(line[i + 1])
		if gone + d > old:
			var a := line[i].move_toward(line[i + 1], maxf(0.0, old - gone))
			_run(_d, w, h, o, to_map.call(a), to_map.call(line[i + 1]), float(Breakwall.cfg.width) * 0.5 if str(s.kind) == "breakwall" else 0.1)
		gone += d


## The distance to one round thing. thin > 1: its wash dies away that much sooner (a pier leg makes little foam).
static func _round(d: PackedByteArray, w: int, h: int, o: Vector2, at: Vector2, r: float, thin := 1.0) -> void:
	if is_inf(at.x):
		return
	var m := r + REACH / thin
	var x0 := maxi(int((at.x - m - o.x) / CELL), 0)
	var x1 := mini(int((at.x + m - o.x) / CELL) + 1, w - 1)
	var y0 := maxi(int((at.y - m - o.y) / CELL), 0)
	var y1 := mini(int((at.y + m - o.y) / CELL) + 1, h - 1)
	var k := 255.0 / REACH * thin
	for y in range(y0, y1 + 1):
		var dz := (y + 0.5) * CELL + o.y - at.y
		for x in range(x0, x1 + 1):
			var dx := (x + 0.5) * CELL + o.x - at.x
			var v := int((sqrt(dx * dx + dz * dz) - r) * k)
			var i := y * w + x
			if v < d[i]:
				d[i] = maxi(v, 0)


## The distance to one straight run of wall.
static func _run(d: PackedByteArray, w: int, h: int, o: Vector2, a: Vector2, b: Vector2, r: float) -> void:
	if is_inf(a.x) or is_inf(b.x):
		return
	var m := r + REACH
	var x0 := maxi(int((minf(a.x, b.x) - m - o.x) / CELL), 0)
	var x1 := mini(int((maxf(a.x, b.x) + m - o.x) / CELL) + 1, w - 1)
	var y0 := maxi(int((minf(a.y, b.y) - m - o.y) / CELL), 0)
	var y1 := mini(int((maxf(a.y, b.y) + m - o.y) / CELL) + 1, h - 1)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var p := o + Vector2(x + 0.5, y + 0.5) * CELL
			var v := int((Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) - r) * 255.0 / REACH)
			var i := y * w + x
			if v < d[i]:
				d[i] = maxi(v, 0)


## The depth the water's colour follows: the true depth (`img`, heights, under 0 = water) with its steps smoothed out
## over about `spread` metres, so turquoise turns to blue slowly past a steep drop. Colour only.
static func soft_depth(img: Image, spread: float) -> ImageTexture:
	var s: Image = img.duplicate()
	s.convert(Image.FORMAT_RF)
	var w := s.get_width()
	var h := s.get_height()
	s.resize(maxi(w / 2, 1), maxi(h / 2, 1), Image.INTERPOLATE_BILINEAR)
	var a := s.get_data().to_float32_array()
	for i in a.size():
		a[i] = clampf(-a[i], 0.0, 24.0)
	var bw := s.get_width()
	var bh := s.get_height()
	var r := maxi(int(round(spread / 2.0 / 2.0)), 1)
	for pass_n in 2:                                          # two box blurs each way: close to a soft round one
		a = _blur(a, bw, bh, r, true)
		a = _blur(a, bw, bh, r, false)
	var out := Image.create_from_data(bw, bh, false, Image.FORMAT_RF, a.to_byte_array())
	out.convert(Image.FORMAT_RH)
	return ImageTexture.create_from_image(out)


static func _blur(a: PackedFloat32Array, w: int, h: int, r: int, along: bool) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(a.size())
	var n := w if along else h
	var lines := h if along else w
	var step := 1 if along else w
	var skip := w if along else 1
	var k := 1.0 / (2 * r + 1)
	for l in lines:
		var at := l * skip
		var sum := a[at] * r
		for i in r + 1:
			sum += a[at + mini(i, n - 1) * step]
		for i in n:
			b[at + i * step] = sum * k
			sum += a[at + mini(i + r + 1, n - 1) * step] - a[at + maxi(i - r, 0) * step]
	return b
