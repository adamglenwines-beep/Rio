class_name TerraceWalls
extends Node3D
## Dry-stone terrace walls built from kit pieces (v1.48, tools/kit/terrace.py). Drawing only: the
## ground and its flat wall faces are unchanged (main.gd -> _valley_ground); the pieces are laid
## over those faces along each terrace line, leaning and squashed to fit, with a capping course
## on top and here and there a flight of steps. Numbers: data/ground.json -> terrace_walls.
## Pieces that would stand in a house, a yard or a lane are hidden again after every re-plan.

static var on := true
static var vines_on := true            # the vine rows (v1.49)
var vcfg := {}                        # data/ground.json -> vines
var _vine_holder := Node3D.new()
var _vmany := {}
var cfg := {}
var mat: Material                     # the terrace wall material (main.gd -> terrace_mat)
var cover: GroundCover                # for "is this spot built on"
var origin := Vector2.ZERO            # V3: where this island's middle is in the sea (the home island: 0, 0)
var count := {"runs": 0, "caps": 0, "steps": 0, "vines": 0}
var ms := 0
var _batches := []                    # {mm: MultiMesh, xf: Array of Transform3D, at: PackedVector2Array}


## L3: with natural terraces on, flights of steps come more often.
func _steps_every() -> float:
	if PlotField.land == "island" and Island.natural and not Island.NT.is_empty() and bool(Island.NT.on):
		return float(Island.NT.steps_every)
	return float(cfg.steps_every)


## `parts` is the 1 m grid of PlotField.valley_parts over +-half (n by n).
func build(parts: PackedVector3Array, n: int, half: float) -> void:
	var t0 := Time.get_ticks_msec()
	Kit.ready()
	if not Kit.has("twall_2000"):
		return
	var tst: float = PlotField.V.terrace_step
	var wf: float = PlotField.V.wall_from
	var plen := float(cfg.piece_len)
	var cell := float(cfg.chunk_m)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4848
	# ---- 1. the terrace lines: where the smooth height crosses a whole number of steps
	# next[level][edge] = the edge the line leaves this square by; pt[level][edge] = where
	var nxt := {}
	var pts := {}
	var is_to := {}
	for iz in n - 1:
		for ix in n - 1:
			var k := iz * n + ix
			var c := [parts[k], parts[k + 1], parts[k + n + 1], parts[k + n]]
			if maxf(maxf(c[0].y, c[1].y), maxf(c[2].y, c[3].y)) < float(cfg.min_tw):
				continue
			var lo: float = min(c[0].x, c[1].x, c[2].x, c[3].x) / tst
			var hi: float = max(c[0].x, c[1].x, c[2].x, c[3].x) / tst
			for level in range(int(ceil(lo)), int(floor(hi)) + 1):
				var lv := float(level) * tst
				# the four sides of the square: [corner a, corner b, edge id]
				var sides := [[0, 1, k * 2], [1, 2, (k + 1) * 2 + 1], [3, 2, (k + n) * 2], [0, 3, k * 2 + 1]]
				var cross := []
				for s in sides:
					var a: float = c[s[0]].x - lv
					var b: float = c[s[1]].x - lv
					if (a < 0.0) != (b < 0.0):
						var f := a / (a - b)
						var pa := _corner(ix, iz, s[0], half)
						var pb := _corner(ix, iz, s[1], half)
						cross.append([s[2], pa.lerp(pb, f)])
				if cross.size() != 2:
					continue
				if not nxt.has(level):
					nxt[level] = {}
					pts[level] = {}
					is_to[level] = {}
				# walk with the hill on the left
				var d: Vector2 = cross[1][1] - cross[0][1]
				var mid: Vector2 = (cross[0][1] + cross[1][1]) * 0.5
				var up := _uphill(mid)
				var from := 0 if d.x * up.y - d.y * up.x < 0.0 else 1
				var e0: int = cross[from][0]
				var e1: int = cross[1 - from][0]
				nxt[level][e0] = e1
				pts[level][e0] = cross[from][1]
				pts[level][e1] = cross[1 - from][1]
				is_to[level][e1] = true
	# ---- 2. chain them into lines and lay pieces along each
	var many := {}                                     # "Node/cx,cz" -> {xf, at}
	var runs: Array = Kit.pieces["twall_2000"].get("runs", ["RunA"])
	var caps: Array = Kit.pieces["twall_2000"].get("caps", ["CapA"])
	var step_len := float(Kit.pieces["twall_steps"].get("length", 3.3)) if Kit.has("twall_steps") else 0.0
	for level in nxt:
		var done := {}
		for start in nxt[level]:
			if is_to[level].has(start) or done.has(start):
				continue
			var line := PackedVector2Array()
			var e: int = start
			while true:
				done[e] = true
				line.append(pts[level][e])
				if not nxt[level].has(e):
					break
				e = nxt[level][e]
				if done.has(e):
					break
			_lay(line, plen, tst, wf, cell, rng, many, runs, caps, step_len)
	# ---- the vine rows: their own batches, material and distance
	add_child(_vine_holder)
	_vine_holder.name = "Vines"
	if not _vmany.is_empty():
		var vmat := ShaderMaterial.new()
		vmat.shader = load("res://shaders/ground_plant.gdshader")
		vmat.set_shader_parameter("sway", 0.0)
		var vrange := float(vcfg.range_web if OS.has_feature("web") else vcfg.range_pc)
		for key in _vmany:
			var vmesh := Kit.mesh("vine_row", key.get_slice("/", 0))
			if vmesh == null:
				continue
			var vmm := MultiMesh.new()
			vmm.transform_format = MultiMesh.TRANSFORM_3D
			vmm.mesh = vmesh
			vmm.instance_count = _vmany[key].xf.size()
			var vmi := MultiMeshInstance3D.new()
			vmi.multimesh = vmm
			vmi.material_override = vmat
			vmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(vcfg.shadows) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			vmi.visibility_range_end = vrange
			vmi.lod_bias = float(vcfg.lod_bias)
			vmi.visibility_range_end_margin = float(vcfg.range_margin)
			_vine_holder.add_child(vmi)
			_batches.append({"mm": vmm, "xf": _vmany[key].xf, "at": _vmany[key].at})
		_vmany = {}
	_vine_holder.visible = vines_on
	# ---- 3. one batch per piece and square of ground, so far ones are not drawn
	var range_m := float(cfg.range_web if OS.has_feature("web") else cfg.range_pc)
	for key in many:
		var node: String = key.get_slice("/", 0)
		var mesh := Kit.mesh("twall_steps" if node == "Flight" else "twall_2000", node)
		if mesh == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = many[key].xf.size()
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if node == "Flight" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = float(cfg.cap_range) if node.begins_with("Cap") else range_m
		mmi.lod_bias = float(cfg.lod_bias)
		mmi.visibility_range_end_margin = float(cfg.range_margin)
		add_child(mmi)
		_batches.append({"mm": mm, "xf": many[key].xf, "at": many[key].at})
	visible = on
	rehide()
	ms = Time.get_ticks_msec() - t0
	print("Terrace walls: %d runs, %d caps, %d flights of steps, %d stretches of vine row in %d batches, %d ms" % [count.runs, count.caps, count.steps, count.vines, _batches.size(), ms])


func _corner(ix: int, iz: int, which: int, half: float) -> Vector2:
	return origin + Vector2(-half + ix + (1 if which == 1 or which == 2 else 0), -half + iz + (1 if which >= 2 else 0))


## The uphill direction of the smooth ground (before terracing), and its steepness in .length().
func _grad(p: Vector2) -> Vector2:
	var e := 0.5
	return Vector2(PlotField.valley_parts(p.x + e, p.y).x - PlotField.valley_parts(p.x - e, p.y).x,
		PlotField.valley_parts(p.x, p.y + e).x - PlotField.valley_parts(p.x, p.y - e).x) / (2.0 * e)


func _uphill(p: Vector2) -> Vector2:
	return _grad(p).normalized()


func _add(many: Dictionary, node: String, cell: float, at: Vector2, xf: Transform3D) -> void:
	var key := "%s/%d,%d" % [node, int(floor(at.x / cell)), int(floor(at.y / cell))]
	if not many.has(key):
		many[key] = {"xf": [], "at": PackedVector2Array()}
	many[key].xf.append(xf)
	many[key].at.append(at)


## Pieces along one terrace line (`line` runs along the top edge of the wall, hill on the left).
func _lay(line: PackedVector2Array, plen: float, tst: float, wf: float, cell: float, rng: RandomNumberGenerator,
		many: Dictionary, runs: Array, caps: Array, step_len: float) -> void:
	var total := 0.0
	var acc := PackedFloat32Array([0.0])
	for i in range(1, line.size()):
		total += line[i].distance_to(line[i - 1])
		acc.append(total)
	if total < plen * 0.6:
		return
	var np := maxi(1, int(round(total / plen)))
	var seg := total / np
	var next_steps := rng.randf_range(0.3, 1.0) * _steps_every()
	var j := 0
	var prev := line[0]
	for i in np:
		var d1 := (i + 1) * seg
		while j < line.size() - 2 and acc[j + 1] < d1:
			j += 1
		var b := line[j].lerp(line[j + 1], clampf((d1 - acc[j]) / maxf(acc[j + 1] - acc[j], 1e-6), 0.0, 1.0))
		var a := prev
		prev = b
		var tm := (a + b) * 0.5
		var g := _grad(tm)
		var slope := g.length()
		if slope < 0.02:
			continue
		var dn := -g / slope                                      # downhill
		var parts := PlotField.valley_parts(tm.x, tm.y)
		if parts.y < float(cfg.min_tw) or parts.z < 0.999:
			continue
		if not vcfg.is_empty() and bool(vcfg.on) and Kit.has("vine_row"):
			_vines(a, b, tm, dn, slope, tst, wf, cell, rng)
		var w := (1.0 - wf) * tst / slope                      # how far the wall face runs out, on plan
		var bm := tm + dn * w
		var y_top := PlotField.height(tm.x, tm.y)
		var y_foot := PlotField.height(bm.x, bm.y)
		var hgt := y_top - y_foot
		if hgt < float(cfg.min_height):
			continue
		var along := Vector3(b.x - a.x, 0.0, b.y - a.y)
		var out := Vector3(dn.x, 0.0, dn.y)
		var bx := Vector3.UP.cross(out)
		var sx := along.length() / plen * float(cfg.overlap)
		var lean := Vector3(-dn.x * w, hgt, -dn.y * w) / tst      # the piece's up: from foot to top edge
		_add(many, runs[rng.randi() % runs.size()], cell, tm, Transform3D(Basis(bx * sx, lean, out), Vector3(bm.x, y_foot - float(cfg.sink), bm.y) + out * float(cfg.stand_out)))
		count.runs += 1
		if hgt >= float(cfg.cap_min):
			_add(many, caps[rng.randi() % caps.size()], cell, tm, Transform3D(Basis(bx * sx, Vector3.UP, out), Vector3(tm.x, y_top, tm.y)))
			count.caps += 1
		# a flight of steps now and then, where the wall is whole and steep enough to take one
		next_steps -= seg
		var nat := _steps_every() != float(cfg.steps_every)   # L3: natural terraces have lower walls; a flight is squashed to fit
		if next_steps <= 0.0 and step_len > 0.0 and parts.y > (float(Island.NT.steps_tw) if nat else 0.98) and w < float(cfg.steps_max_run) * (float(Island.NT.steps_run) if nat else 1.0) and hgt > tst * (float(Island.NT.steps_height) if nat else 0.95):
			next_steps = _steps_every() * rng.randf_range(0.7, 1.3)
			var sb := Basis(bx, Vector3.UP * (hgt / tst), out)
			_add(many, "Flight", cell, bm, Transform3D(sb, Vector3(bm.x, y_foot, bm.y) - bx * (step_len * 0.5)))
			count.steps += 1


## Vine rows on the level strip above one stretch of wall: lines parallel to the wall, `gap`
## apart, kept clear of this wall's edge and of the foot of the next wall up.
func _vines(a: Vector2, b: Vector2, tm: Vector2, dn: Vector2, slope: float, tst: float, wf: float, cell: float, rng: RandomNumberGenerator) -> void:
	if Island.n > 0:                                       # G9: no vine rows where another crop grows (the lemon terraces)
		for kind in vcfg.get("skip_in", []):
			for r in Island.resources(str(kind)):
				if ((a + b) * 0.5).distance_to(r.at) <= float(r.radius):
					return
	var rows: Array = Kit.pieces["vine_row"].get("rows", ["VineA"])
	var width := wf * tst / slope
	var level := roundf(PlotField.valley_parts(tm.x, tm.y).x / tst)
	var out := Vector3(dn.x, 0.0, dn.y)
	var bx := Vector3.UP.cross(out)
	var sx := a.distance_to(b) / 2.0 * float(vcfg.overlap)
	var d := float(vcfg.from_edge)
	while d <= width - float(vcfg.from_wall):
		var at := tm - dn * d
		d += float(vcfg.gap)
		var pr := PlotField.valley_parts(at.x, at.y)
		var k := pr.x / tst
		if pr.y < (float(Island.NT.vines_tw) if PlotField.land == "island" and Island.natural and not Island.NT.is_empty() and bool(Island.NT.on) else float(vcfg.min_tw)) or pr.z < 0.999 or k < level or k - level > wf - 0.03:
			continue
		if rng.randf() < float(vcfg.missing):
			continue
		var grow := rng.randf_range(float(vcfg.size[0]), float(vcfg.size[1]))
		var flip := -1.0 if rng.randf() < 0.5 else 1.0
		var key := "%s/%d,%d" % [rows[rng.randi() % rows.size()], int(floor(at.x / cell)), int(floor(at.y / cell))]
		if not _vmany.has(key):
			_vmany[key] = {"xf": [], "at": PackedVector2Array()}
		_vmany[key].xf.append(Transform3D(Basis(bx * sx * flip, Vector3.UP * grow, out * flip), Vector3(at.x, PlotField.height(at.x, at.y) - 0.02, at.y)))
		_vmany[key].at.append(at)
		count.vines += 1


## Hide the pieces that stand where the town now is (called after every re-plan).
func rehide() -> void:
	var limit := float(cfg.hide_wear)
	for bt in _batches:
		var mm: MultiMesh = bt.mm
		for i in bt.xf.size():
			var built := cover != null and cover.wear_at(bt.at[i]) > limit
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)) if built else bt.xf[i])
