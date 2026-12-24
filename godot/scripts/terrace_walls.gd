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
var isle := ""                        # the island's name (its stone colours the walls)
var _new := false                     # C1: drawn the new way (data/cliff_look.json) when last built
var _args := []
var _flights := []                    # C1: [foot, its height, how high, out from the wall, along it, a number of its own]
var _stair_nodes := []
var _cols := {}                       # C1: the colour of each piece, beside its transform in `many`
var _batches := []                    # {mm: MultiMesh, xf: Array of Transform3D, at: PackedVector2Array}


## L3: with natural terraces on, flights of steps come more often.
func _steps_every() -> float:
	if PlotField.land == "island" and Island.natural and not Island.NT.is_empty() and bool(Island.NT.on):
		return float(Island.NT.steps_every)
	return float(cfg.steps_every)


## `parts` is the 1 m grid of PlotField.valley_parts over +-half (n by n).
func build(parts: PackedVector3Array, n: int, half: float) -> void:
	var t0 := Time.get_ticks_msec()
	_args = [parts, n, half]
	_new = TerraceLook.on()
	if _new:
		var wi := Island.which_at(origin)
		isle = str(Island.isles[wi].name) if wi >= 0 else ""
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
			var vmesh: Mesh = TerraceLook.vines()[int(key.get_slice("/", 0))] if _new else Kit.mesh("vine_row", key.get_slice("/", 0))
			if vmesh == null:
				continue
			var vmm := MultiMesh.new()
			vmm.transform_format = MultiMesh.TRANSFORM_3D
			vmm.use_custom_data = _new
			vmm.mesh = vmesh
			vmm.instance_count = _vmany[key].xf.size()
			for i in (vmm.instance_count if _new else 0):
				vmm.set_instance_custom_data(i, _vmany[key].col[i])
			var vmi := MultiMeshInstance3D.new()
			vmi.multimesh = vmm
			vmi.material_override = vmat
			vmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(vcfg.shadows) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			vmi.visibility_range_end = vrange
			vmi.lod_bias = float(vcfg.lod_bias)
			if _new:
				vmi.material_override = TerraceLook.leaf_material()
				vmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(TerraceLook.cfg.vines.shadow) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				vmi.visibility_range_end = float(TerraceLook.cfg.vines.range_m)
				vmi.lod_bias = 128.0
			vmi.visibility_range_end_margin = float(vcfg.range_margin)
			_vine_holder.add_child(vmi)
			_batches.append({"mm": vmm, "xf": _vmany[key].xf, "at": _vmany[key].at})
		_vmany = {}
	_vine_holder.visible = vines_on
	# ---- 3. one batch per piece and square of ground, so far ones are not drawn
	var range_m := float(cfg.range_web if OS.has_feature("web") else cfg.range_pc)
	for key in many:
		var node: String = key.get_slice("/", 0)
		var mesh: Mesh = null
		if node.begins_with("Wall"):                       # D2
			mesh = TerraceLook.walls()[int(node.trim_prefix("Wall"))]
		elif node.begins_with("Loose"):
			mesh = StoneWall.meshes()[int(node.trim_prefix("Loose"))]
		elif node == "Shade":
			mesh = TerraceLook.shade()
		else:
			mesh = Kit.mesh("twall_steps" if node == "Flight" else "twall_2000", node)
		if mesh == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = _new
		mm.use_custom_data = _new and not node.begins_with("Loose")
		mm.mesh = mesh
		mm.instance_count = many[key].xf.size()
		for i in (mm.instance_count if _new else 0):
			mm.set_instance_color(i, many[key].col[i])
			if mm.use_custom_data:
				mm.set_instance_custom_data(i, many[key].cus[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if node == "Flight" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = float(cfg.cap_range) if node.begins_with("Cap") else range_m
		mmi.lod_bias = float(cfg.lod_bias)
		if node.begins_with("Wall"):
			mmi.material_override = TerraceLook.wall_material()
			mmi.lod_bias = 1.0
		elif node.begins_with("Loose"):
			mmi.material_override = null                      # (the blocks bring their own)
		elif node == "Shade":
			mmi.material_override = TerraceLook.shade_material()
			mmi.visibility_range_end = float(TerraceLook.cfg.shade.range_m)
		mmi.visibility_range_end_margin = float(cfg.range_margin)
		add_child(mmi)
		_batches.append({"mm": mm, "xf": many[key].xf, "at": many[key].at, "feet": many[key].feet})
	if _new and not _flights.is_empty():
		_stairs()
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


## C1: build it again (the switch 'New cliffs and terraces').
func again() -> void:
	if _args.is_empty():
		return
	for c in get_children():
		if c != _vine_holder:
			c.queue_free()
	for c in _vine_holder.get_children():
		c.queue_free()
	if _vine_holder.get_parent() == self:
		remove_child(_vine_holder)
	_batches = []
	count = {"runs": 0, "caps": 0, "steps": 0, "vines": 0}
	build(_args[0], _args[1], _args[2])


func _add(many: Dictionary, node: String, cell: float, at: Vector2, xf: Transform3D, col := Color.WHITE, cus := Color(0, 0, 0, 0), feet := []) -> void:
	var key := "%s/%d,%d" % [node, int(floor(at.x / cell)), int(floor(at.y / cell))]
	if not many.has(key):
		many[key] = {"xf": [], "at": PackedVector2Array(), "col": PackedColorArray(), "cus": PackedColorArray(), "feet": PackedVector2Array()}
	many[key].feet.append_array(feet)
	many[key].xf.append(xf)
	many[key].at.append(at)
	many[key].col.append(col)
	many[key].cus.append(cus)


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
	var laid := []                                           # C1: the pieces of this line, one entry each, empty where there is none
	for i in np:
		laid.append({})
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
			if _new:
				_plants(a, b, tm, dn, slope, tst, wf, cell)
			else:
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
		if _new:
			var half := (i + 0.5) * seg                          # D2: where the terrace line itself is half way along: the piece bows out to it
			var h := j
			while h > 0 and acc[h] > half:
				h -= 1
			laid[i] = {"at": tm, "a": a, "b": b, "way": dn, "mid": line[h].lerp(line[h + 1], clampf((half - acc[h]) / maxf(acc[h + 1] - acc[h], 1e-6), 0.0, 1.0))}
			next_steps -= seg
			if next_steps <= 0.0 and i > 1 and i < np - 2 and parts.y > float(Island.NT.steps_tw) and w < 1.6 and hgt > 0.9:
				next_steps = _steps_every() * rng.randf_range(0.7, 1.3)
				laid[i]["flight"] = [bm, y_foot, hgt, out, bx, int(roundf(bm.x * 10.0)) * 7919 + int(roundf(bm.y * 10.0))]
			continue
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
	if _new:
		_wall_row(laid, tst, wf, cell, many)


## D2: the wall where two pieces meet (or at a free end), `p` on the terrace line, `way` straight out from the wall there:
## [the edge on top, the ground at its foot (Vector3), out (Vector2), how much the ground in front rises or falls a metre].
## The foot is looked for: where the ground has fallen the whole face.
func _joint(p: Vector2, way: Vector2, tst: float, wf: float) -> Array:
	var k := roundf(PlotField.valley_parts(p.x, p.y).x / tst)
	var run := (1.0 - wf) * tst / maxf(_grad(p).length(), 0.08)
	for i in 3:
		var fallen := k - PlotField.valley_parts(p.x + way.x * run, p.y + way.y * run).x / tst
		run = clampf(run * clampf((1.0 - wf) / maxf(fallen, 0.01), 0.5, 2.0), 0.08, 3.0)
	var q := p + way * run
	var r := p + way * (run + 0.05)
	var foot := minf(PlotField.height(q.x, q.y), PlotField.height(r.x, r.y))
	var far := p + way * (run + 1.0)
	return [Vector3(p.x, PlotField.height(p.x, p.y), p.y), Vector3(q.x, foot, q.y), way, clampf(PlotField.height(far.x, far.y) - foot, -0.5, 0.4)]


## D2: one line's wall: stretches of single stones that share their joints, so that the wall and its top row run on without a step or a
## kink; the shade at its foot; and a squared end of big stones where it stops. What a stretch carries: shaders/terrace_wall.gdshaderinc.
func _wall_row(laid: Array, tst: float, wf: float, cell: float, many: Dictionary) -> void:
	var L := TerraceLook.cfg
	var base := TerraceLook.wall_stone(isle)
	var upright := float(L.wall.upright)
	var ends := []                                             # the joint at the start of each piece and, one on, at its end
	for i in laid.size() + 1:
		var l: Dictionary = laid[i - 1] if i > 0 else {}
		var r: Dictionary = laid[i] if i < laid.size() else {}
		if l.is_empty() and r.is_empty():
			ends.append([])
			continue
		var along: Vector2 = (r.b if not r.is_empty() else l.b) - (l.a if not l.is_empty() else r.a)
		var way: Vector2 = Vector2(-along.y, along.x).normalized()
		if way.dot(r.way if not r.is_empty() else l.way) < 0.0:
			way = -way
		ends.append(_joint(r.a if not r.is_empty() else l.b, way, tst, wf))
	_trim(laid, ends)
	for i in laid.size():
		if laid[i].is_empty():
			continue
		if laid[i].has("flight"):
			_flights.append(laid[i].flight)
			count.steps += 1
		var tm: Vector2 = laid[i].at
		var rng := RandomNumberGenerator.new()                # from the place, so a wall is the same after a redraw
		rng.seed = hash([int(roundf(tm.x * 10.0)), int(roundf(tm.y * 10.0))])
		var left: bool = i == 0 or laid[i - 1].is_empty()
		var right: bool = i == laid.size() - 1 or laid[i + 1].is_empty()
		var tops := []
		var highs := []
		var leans := []
		for e in 2:                                            # the stretch's two ends: the top edge as drawn, how high, how far it leans
			var jt: Array = ends[i + e]
			var top: Vector3 = jt[0]
			var foot: Vector3 = jt[1]
			var run := Vector2(top.x - foot.x, top.z - foot.z).length()
			top.y += float(jt[4]) if jt.size() > 4 else 0.0     # (_trim: a little over the soil towards its ends, and never quite level)
			var high := maxf(top.y - foot.y, 0.05)
			tops.append(top + Vector3(jt[2].x, 0.0, jt[2].y) * run * upright)
			highs.append(high)
			leans.append(run * (1.0 - upright) / high)
		var o0: Vector2 = ends[i][2]
		var o1: Vector2 = ends[i + 1][2]
		var o := (o0 + o1).normalized()
		var turn := o.angle_to(o1)                             # (x and z of the ground: the other way round than about the upright axis)
		var out := Vector3(o.x, 0.0, o.y)
		var mid: Vector3 = (tops[0] + tops[1]) * 0.5
		var lean: float = (leans[0] + leans[1]) * 0.5
		var high: float = (highs[0] + highs[1]) * 0.5
		var flat := Vector2(mid.x, mid.z)
		var bow := clampf(((laid[i].mid as Vector2) - (laid[i].a + laid[i].b) * 0.5).dot(o), -0.4, 0.4)
		var xf := Transform3D(Basis((tops[1] - tops[0]) * 0.5, Vector3(-o.x * lean, 1.0, -o.y * lean), out), mid)
		var cus := Color((leans[1] - leans[0]) * 0.5, (highs[1] - highs[0]) * 0.5, -turn, bow)
		var g := 1.0 + rng.randf_range(-1.0, 1.0) * float(L.wall.vary)
		var reach := float(L.wall.stand_out) + float(L.wall.foot.proud[1]) + 0.05      # how far the stones at the foot come out
		var feet := []
		for e in 3:
			feet.append(flat + o * (high * lean + reach) if e == 2 else Vector2(tops[e].x, tops[e].z) + ends[i + e][2] * (highs[e] * leans[e] + reach))
		var tall := clampf(high / 4.0, 0.01, 0.99) + (1.0 if left else 0.0) + (2.0 if right else 0.0)
		_add(many, "Wall%d" % (rng.randi() % TerraceLook.SHAPES), cell, tm, xf, Color(base.r * g, base.g * g, base.b * g, tall), cus, feet)
		count.runs += 1
		count.caps += 1
		_add(many, "Shade", cell, tm, xf, Color(0.5 + float(ends[i][3]), 0.5 + float(ends[i + 1][3]), 0.0, tall), cus)
		for e in 2:                                            # where the wall stops: a squared end of big stones, as high as the wall
			if not (left if e == 0 else right):
				continue
			var way: Vector3 = (tops[1] - tops[0]).normalized() * (1.0 if e == 0 else -1.0)      # from the end into the wall
			var half := float(L.wall.end.length) * 0.5
			var oe: Vector2 = ends[i + e][2]
			var side := Vector3(oe.y, 0.0, -oe.x)                 # the same way round as the stretch
			if side.dot(tops[1] - tops[0]) < 0.0:
				side = -side
			var ex := Transform3D(Basis(side * half, Vector3(-oe.x * leans[e], 1.0, -oe.y * leans[e]), Vector3(oe.x, 0.0, oe.y)), (tops[e] as Vector3) + way * half * 0.8)
			_add(many, "Wall%d" % TerraceLook.SHAPES, cell, tm, ex, Color(base.r * g, base.g * g, base.b * g, clampf(highs[e] / 4.0, 0.01, 0.99)), Color(0, 0, 0, 0), feet.duplicate())


## D2, second try: a wall no longer runs out into a point. From each end the stretches are left out where the step in the ground is too
## low (wall.end.cut), and towards the ends the wall keeps some of its height by standing over the soil behind it (wall.end.keep, lift).
## Leftover bits that are too short are not drawn. Along the way the top sinks and rises a little (wall.sag).
func _trim(laid: Array, ends: Array) -> void:
	var E: Dictionary = TerraceLook.cfg.wall.end
	var sag := float(TerraceLook.cfg.wall.sag)
	var real := func(j: int) -> float: return (ends[j][0] as Vector3).y - (ends[j][1] as Vector3).y
	var i := 0
	while i < laid.size():
		if laid[i].is_empty():
			i += 1
			continue
		var a := i
		while i < laid.size() and not laid[i].is_empty():
			i += 1
		var b := i                                             # the wall is a ... b - 1, its joints a ... b
		var full := 0.0
		for j in range(a, b + 1):
			full = maxf(full, real.call(j))
		while a < b and real.call(a) < full * float(E.cut):
			laid[a] = {}
			a += 1
		while b > a and real.call(b) < full * float(E.cut):
			b -= 1
			laid[b] = {}
		if b - a < int(E.shortest):
			for j in range(a, b):
				laid[j] = {}
			continue
		for j in range(a, b + 1):
			var p: Vector3 = ends[j][0]
			var up := clampf(full * float(E.keep) - float(real.call(j)), 0.0, float(E.lift))
			ends[j].append(up + sag * 0.5 * (sin(p.x * 0.55 + p.z * 0.31) + sin(p.x * 0.23 - p.z * 0.71 + 1.7)))
		for j in range(a, b):
			if laid[j].has("flight") and (j - a < int(E.no_steps) or b - 1 - j < int(E.no_steps)):
				laid[j].erase("flight")


## C1: single vines on the level strip above one stretch of wall, in rows along it.
func _plants(a: Vector2, b: Vector2, tm: Vector2, dn: Vector2, slope: float, tst: float, wf: float, cell: float) -> void:
	for kind in vcfg.get("skip_in", []):
		for r in Island.resources(str(kind)):
			if tm.distance_to(r.at) <= float(r.radius):
				return
	var V: Dictionary = TerraceLook.cfg.vines
	var width := wf * tst / slope
	var level := roundf(PlotField.valley_parts(tm.x, tm.y).x / tst)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(roundf(tm.x * 10.0)), int(roundf(tm.y * 10.0)), "vines"])
	var along := (b - a)
	var n := maxi(1, int(roundf(along.length() / float(V.step_m))))
	var out := Vector3(dn.x, 0.0, dn.y)
	var bx := Vector3.UP.cross(out)
	var d := float(V.from_edge)
	while d <= width - float(V.from_wall):
		for k in n:
			var at := a + along * ((k + 0.5) / n) - dn * (d + rng.randf_range(-0.08, 0.08))
			var skip := rng.randf() < float(V.missing)
			var young := rng.randf() < float(V.young)
			var s := rng.randf_range(V.size[0], V.size[1]) * (0.55 if young else 1.0)
			var turn := rng.randf_range(-0.35, 0.35) + (PI if rng.randf() < 0.5 else 0.0)
			var tone := rng.randf_range(0.82, 1.12)
			var warm := rng.randf_range(0.94, 1.14)
			var kind := rng.randi() % TerraceLook.vines().size()
			var pr := PlotField.valley_parts(at.x, at.y)
			var lv := pr.x / tst
			if skip or pr.y < float(Island.NT.vines_tw) or pr.z < 0.999 or lv < level or lv - level > wf - 0.03:
				continue
			var key := "%d/%d,%d" % [kind, int(floor(at.x / cell)), int(floor(at.y / cell))]
			if not _vmany.has(key):
				_vmany[key] = {"xf": [], "at": PackedVector2Array(), "col": PackedColorArray()}
			_vmany[key].xf.append(Transform3D(Basis(bx, Vector3.UP, out).rotated(Vector3.UP, turn).scaled(Vector3(s, s * rng.randf_range(0.9, 1.1), s)), Vector3(at.x, PlotField.height(at.x, at.y) - 0.03, at.y)))
			_vmany[key].at.append(at)
			_vmany[key].col.append(Color(tone * warm, tone, tone * (2.0 - warm)))
			count.vines += 1
		d += float(V.gap)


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
	for sn in _stair_nodes:
		if is_instance_valid(sn[0]):
			sn[0].visible = cover == null or cover.wear_at(sn[1]) <= limit
	for bt in _batches:
		var mm: MultiMesh = bt.mm
		var feet: PackedVector2Array = bt.get("feet", PackedVector2Array())
		for i in bt.xf.size():
			var built := cover != null and cover.wear_at(bt.at[i]) > limit
			var xf: Transform3D = Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)) if built else bt.xf[i]
			if not built and cover != null and not feet.is_empty():
				for k in 3:                                     # D2: a lane, a yard or a house right at its foot: the stones keep back
					if cover.wear_at(feet[i * 3 + k]) > limit:
						xf.basis.z *= float(TerraceLook.cfg.wall.beside)
						break
			mm.set_instance_transform(i, xf)


## C1: the flights of steps up the terrace walls, laid of worn blocks like the stairs in the lanes (S3).
func _stairs() -> void:
	LaneStone.ready()
	var S: Dictionary = LaneStone.cfg.stairs
	var P: Dictionary = TerraceLook.cfg.steps
	var tread := float(P.tread)
	var K: Array = TerraceLook.cfg.wall.steps_tint
	var col := (TerraceLook.wall_stone(isle) * Color(K[0], K[1], K[2])).linear_to_srgb()      # D2: the wall's own stone (it was a paler grey, blue in the shade)
	_stair_nodes = []
	for f in _flights:
		var holder := Node3D.new()
		holder.name = "TerraceSteps"
		add_child(holder)
		var sw := StoneWall.new(int(f[5]))
		var n := maxi(2, int(roundf(float(f[2]) / float(S.rise))))
		var rise := float(f[2]) / n
		var bx := Vector2((f[4] as Vector3).x, (f[4] as Vector3).z)
		var out := Vector2((f[3] as Vector3).x, (f[3] as Vector3).z)
		var c: Vector2 = f[0] + out * float(P.out)
		for i in n:
			var a: Vector2 = c + bx * (i - n * 0.5) * tread
			sw.step(a, out, a + bx * tread, out, float(P.half), float(f[1]) + rise * (i + 1), rise * (i + 1), col, S, i)
		sw.commit(holder)
		for part in holder.find_children("*", "GeometryInstance3D", true, false):
			(part as GeometryInstance3D).material_override = TerraceLook.steps_material()
		_stair_nodes.append([holder, f[0]])
	_flights = []
