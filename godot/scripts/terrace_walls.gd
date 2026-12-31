class_name TerraceWalls
extends Node3D
## Dry-stone terrace walls built from kit pieces (v1.48, tools/kit/terrace.py). Drawing only: the
## ground and its flat wall faces are unchanged (main.gd -> _valley_ground); the pieces are laid
## over those faces along each terrace line, leaning and squashed to fit, with a capping course
## on top and here and there a flight of steps. Numbers: data/ground.json -> terrace_walls.
## Pieces that would stand in a house, a yard or a lane are hidden again after every re-plan.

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
static var _lines_kept := {}           # D2: see _lines_of
static var _walled := {}               # D2: see walled
static var boulders := {}              # X3: where the boulders at the walls' ends lie: `origin` -> PackedVector3Array of (x, half its width, z), for the hill plants
var _plan = null                       # D2: a dictionary while only the walled squares are wanted, nothing is drawn then
var _grid := []
var _hidden_for := 0                   # D2: the town as it was at the last rehide
var _built := 0
var own := {}                         # K7: the player's walls: number of the wall -> {"many", "vines": as `many` in build(), "rocks": its boulders, "mark"}
var _wall := {}                       # K7: the one that is being laid now (empty: the island's own terraces)
var _heads := []                      # TERR1: his stairs at the wall that is being laid now (heads_of)
var _own_nodes := {}                  # K7: piece and square of ground -> [node, batch]
var _batches := []                    # {mm: MultiMesh, xf: Array of Transform3D, at: PackedVector2Array}


## L3: on the islands' natural terraces flights of steps come more often.
func _steps_every() -> float:
	if PlotField.land == "island" and not Island.NT.is_empty():
		return float(Island.NT.steps_every)
	return float(cfg.steps_every)


## `parts` is the 1 m grid of PlotField.valley_parts over +-half (n by n).
func build(parts: PackedVector3Array, n: int, half: float) -> void:
	var t0 := Time.get_ticks_msec()
	_args = [parts, n, half]
	_new = TerraceLook.on()
	boulders[origin] = PackedVector3Array()                  # X3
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
	# ---- 1. the terrace lines; 2. pieces along each
	var many := {}                                     # "Node/cx,cz" -> {xf, at}
	var runs: Array = Kit.pieces["twall_2000"].get("runs", ["RunA"])
	var caps: Array = Kit.pieces["twall_2000"].get("caps", ["CapA"])
	var step_len := float(Kit.pieces["twall_steps"].get("length", 3.3)) if Kit.has("twall_steps") else 0.0
	for line in _lines_of(parts, n, half):
		_lay(line, plen, tst, wf, cell, rng, many, runs, caps, step_len)
	# ---- the vine rows: their own batches, material and distance
	add_child(_vine_holder)
	_vine_holder.name = "Vines"
	for key in _vmany:
		var made := _vine_batch(key, _vmany[key])
		if not made.is_empty():
			_vine_holder.add_child(made[0])
			_batches.append(made[1])
	_vmany = {}
	_vine_holder.visible = vines_on
	# ---- 3. one batch per piece and square of ground, so far ones are not drawn
	for key in many:
		var made := _batch(key, many[key])
		if not made.is_empty():
			add_child(made[0])
			_batches.append(made[1])
	if _new and not _flights.is_empty():
		_stairs()
	_walled.erase("%s %d" % [origin, n])    # (worked out afresh when the scene is built again)
	_built += 1
	rehide()
	ms = Time.get_ticks_msec() - t0
	print("Terrace walls: %d runs, %d caps, %d flights of steps, %d stretches of vine row in %d batches, %d ms" % [count.runs, count.caps, count.steps, count.vines, _batches.size(), ms])


var _vmat: ShaderMaterial
## The vines of one shape in one square of ground: [node, batch].
func _vine_batch(key: String, m: Dictionary) -> Array:
	if _vmat == null:
		_vmat = ShaderMaterial.new()
		_vmat.shader = load("res://shaders/ground_plant.gdshader")
		_vmat.set_shader_parameter("sway", 0.0)
	var vmesh: Mesh = TerraceLook.vines()[int(key.get_slice("/", 0))] if _new else Kit.mesh("vine_row", key.get_slice("/", 0))
	if vmesh == null:
		return []
	var vmm := MultiMesh.new()
	vmm.transform_format = MultiMesh.TRANSFORM_3D
	vmm.use_custom_data = _new
	vmm.mesh = vmesh
	vmm.instance_count = m.xf.size()
	for i in (vmm.instance_count if _new else 0):
		vmm.set_instance_custom_data(i, m.col[i])
	var vmi := MultiMeshInstance3D.new()
	vmi.multimesh = vmm
	vmi.material_override = _vmat
	vmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(vcfg.shadows) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var vines_to := float(vcfg.range_web if OS.has_feature("web") else vcfg.range_pc)
	vmi.lod_bias = float(vcfg.lod_bias)
	if _new:
		vmi.material_override = TerraceLook.leaf_material()
		vmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(TerraceLook.cfg.vines.shadow) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vines_to = float(TerraceLook.cfg.vines.range_m)
		vmi.lod_bias = 128.0
	Quality.reach(vmi, &"plants", vines_to)                # GS1
	vmi.visibility_range_end_margin = float(vcfg.range_margin)
	return [vmi, {"mm": vmm, "xf": m.xf, "at": m.at}]


## All pieces of one kind in one square of ground: [node, batch].
func _batch(key: String, m: Dictionary, mine := false) -> Array:      # (mine: of the walls the player built)
	var node: String = key.get_slice("/", 0)
	var mesh: Mesh = null
	if node.begins_with("Wall"):                               # D2
		mesh = TerraceLook.walls()[int(node.trim_prefix("Wall"))]
	elif node.begins_with("Rock"):
		mesh = BreakwallStone.rock_meshes()[int(node.trim_prefix("Rock"))]
	elif node == "Shade":
		mesh = TerraceLook.shade()
	else:
		mesh = Kit.mesh("twall_steps" if node == "Flight" else "twall_2000", node)
	if mesh == null:
		return []
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = _new
	mm.use_custom_data = _new and not node.begins_with("Rock")
	mm.mesh = mesh
	mm.instance_count = m.xf.size()
	for i in (mm.instance_count if _new else 0):
		mm.set_instance_color(i, m.col[i])
		if mm.use_custom_data:
			mm.set_instance_custom_data(i, m.cus[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if node == "Flight" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = float(cfg.cap_range) if node.begins_with("Cap") else float(cfg.range_web if OS.has_feature("web") else cfg.range_pc)
	mmi.lod_bias = float(cfg.lod_bias)
	if node.begins_with("Wall"):
		mmi.material_override = TerraceLook.wall_material()
		mmi.lod_bias = 1.0
	elif node.begins_with("Rock"):
		mmi.material_override = BreakwallStone.rock_material()
		mmi.visibility_range_end = float(TerraceLook.cfg.wall.end.rocks.range_m)
		mmi.lod_bias = 1.0
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	elif node == "Shade":
		mmi.material_override = TerraceLook.shade_material()
		mmi.visibility_range_end = float(TerraceLook.cfg.shade.range_m)
	mmi.visibility_range_end_margin = float(cfg.range_margin)
	var area := Rect2(m.at[0], Vector2.ZERO)
	for p in m.at:
		area = area.expand(p)
	var made := {"mm": mm, "xf": m.xf, "at": m.at, "feet": m.feet, "area": area.grow(4.0)}
	if mine and mm.use_custom_data:    # N19
		made["cus"] = m.cus
	return [mmi, made]


# ---------------------------------------------------------------- K7: the walls the player builds (scripts/terrace_view.gd says when)
#
# They are laid by the very same code as the island's own. What it asks of the ground (_parts) is answered so that the top edge of this one wall lies on a
# whole step. All the player's walls of an island are in one TerraceWalls and share their batches, so ten walls cost hardly more to draw than one.

## Lays one wall anew and remembers its pieces; own_show() puts them in the picture. The batches it was in or is in now are added to `keys`.
func own_lay(w: Dictionary, keys: Dictionary) -> void:
	own_drop(int(w.id), keys)
	_new = true
	isle = str(Island.isles[w.isle].name)
	_wall = w
	_vmany = {}
	var many := {}
	own[w.id] = {"many": many, "vines": _vmany, "rocks": PackedVector3Array(), "mark": own_mark(w)}
	_heads = heads_of(w)
	own[w.id]["cut"] = hash(_heads)
	var line: PackedVector2Array = w.line
	var top := PackedVector2Array()                            # the wall's top edge: where the hill is LEAN higher than at its foot
	var E: float = w.K * Terraces.H + Terraces.LEAN
	for p in line:
		for j in 4:
			var g := Terraces.grad(w.isle, p)
			var off := E - Terraces.hill(w.isle, p)
			if absf(off) < 0.004:
				break
			p += (g * off / maxf(g.length_squared(), 0.02)).limit_length(0.6)
		if top.is_empty() or top[top.size() - 1].distance_to(p) > 0.15:
			top.append(p)
	var was := vcfg
	if str(w.crop) != "vines":
		vcfg = {}
	if top.size() > 1:
		var high := Terraces.high_of(w)                         # TH1
		_lay(top, float(cfg.piece_len), high, 1.0 - Terraces.LEAN / high, float(cfg.chunk_m), RandomNumberGenerator.new(), many, [], [], 0.0)
	vcfg = was
	_heads = []
	_flights = []                                              # (stairs between the player's terraces come later)
	_wall = {}
	_vmany = {}
	_keys_of(int(w.id), keys)


## TERR1 (31 Dec 2026): where stairs of his begin on this wall: [[their head, the way out, half how wide], ...]. The wall's top stones are left out there (_lay, _wall_row).
func heads_of(w: Dictionary) -> Array:
	if cover == null or cover.field == null:
		return []
	var box := Rect2(w.line[0], Vector2.ZERO)
	for p in w.line:
		box = box.expand(p)
	box = box.grow(3.0)
	return cover.field.stairs().heads().filter(func(h): return box.has_point(h[0]))


## ... has that changed since the wall was laid?
func cut_moved(w: Dictionary) -> bool:
	return own.has(w.id) and own[w.id].has("cut") and int(own[w.id].cut) != hash(heads_of(w))


## Where along `line` (its length so far at each point: acc) his stairs begin: [[from, to], ...] in metres.
func _cuts(line: PackedVector2Array, acc: PackedFloat32Array) -> Array:
	var out := []
	for h: Array in _heads:
		var best := -1.0
		var bd := 2.0
		for i in line.size() - 1:
			var x = Geometry2D.segment_intersects_segment((h[0] as Vector2) - (h[1] as Vector2) * 2.0, (h[0] as Vector2) + (h[1] as Vector2) * 2.0, line[i], line[i + 1])
			if x != null and (x as Vector2).distance_to(h[0]) < bd:
				bd = (x as Vector2).distance_to(h[0])
				best = acc[i] + (x as Vector2).distance_to(line[i])
		if best >= 0.0:
			out.append([maxf(0.0, best - float(h[2])), minf(acc[acc.size() - 1], best + float(h[2]))])
	return out


## The ends of the pieces along a line: every `seg` metres, and at both sides of each flight; no piece shorter than 0.4 m beside one.
static func _ends_of(np: int, seg: float, cuts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in np + 1:
		var d := i * seg
		if i == 0 or i == np or not cuts.any(func(c): return d > float(c[0]) - 0.4 and d < float(c[1]) + 0.4):
			out.append(d)
	for c in cuts:
		for d: float in c:
			if not cuts.any(func(o): return not is_same(o, c) and d > float(o[0]) and d < float(o[1])) and not Array(out).any(func(e): return absf(e - d) < 0.05):
				out.append(d)
	out.sort()
	return out


## N17: the stones of a wall that is being built, for scripts/terrace_laying.gd: {what and where -> its lists}. They are not among the walls' own batches.
func works_lay(w: Dictionary) -> Dictionary:
	var had = own.get(w.id)                                    # (TH1: of a wall that gives way to another one: what grows on it stays as it is)
	own.erase(w.id)
	own_lay(w, {})
	var many: Dictionary = own[w.id].many
	own.erase(w.id)
	if had != null:
		own[w.id] = had
	return many


## What a wall was laid from: when it is something else, it has to be laid again.
static func own_mark(w: Dictionary) -> int:
	return hash([w.K, w.line, w.built, w.crop, Terraces.high_of(w)])


func own_drop(id: int, keys: Dictionary) -> void:
	_keys_of(id, keys)
	own.erase(id)


## TH1: a wall that is being made higher or lower: only what grows on it is still drawn here, its stones by scripts/terrace_laying.gd.
func own_no_stones(id: int, keys := {}) -> void:
	for key in own[id].many:
		keys["many:" + key] = true
	own[id].many = {}
	own[id].rocks = PackedVector3Array()
	own[id].mark = 0


## ... and its vines stand on the ground as it is now.
func own_vines_up(id: int, keys: Dictionary) -> void:
	for key in own[id].vines:
		var m: Dictionary = own[id].vines[key]
		for i in m.xf.size():
			var p: Vector2 = m.at[i]
			var xf: Transform3D = m.xf[i]
			var y := PlotField.height(p.x, p.y) - 0.03
			if absf(xf.origin.y - y) > 0.005:
				xf.origin.y = y
				m.xf[i] = xf
				keys["vines:" + key] = true


## GROW1: a day has gone by: the leaves of what still grows are as big as they are now.
func own_vines_grow(w: Dictionary, keys: Dictionary) -> void:
	var all := Terraces.size_at(w, Vector2.ZERO) if (w.get("older", []) as Array).is_empty() else -1.0      # (one age: worked out once)
	for key in own.get(w.id, {}).get("vines", {}):
		var m: Dictionary = own[w.id].vines[key]
		for i in m.at.size():
			var c: Color = m.col[i]
			var s := all if all >= 0.0 else Terraces.size_at(w, m.at[i])
			if absf(c.a - s) > 0.001:
				c.a = s
				m.col[i] = c
				keys["vines:" + key] = true


func _keys_of(id: int, keys: Dictionary) -> void:
	for sort in ["many", "vines"]:
		for key in own.get(id, {}).get(sort, {}):
			keys[sort + ":" + key] = true


func own_show(keys: Dictionary) -> void:
	if _vine_holder.get_parent() == null:
		add_child(_vine_holder)
		_vine_holder.name = "Vines"
	_vine_holder.visible = vines_on
	for id_key: String in keys:
		if _own_nodes.has(id_key):
			(_own_nodes[id_key][0] as Node3D).visible = false
			(_own_nodes[id_key][0] as Node3D).queue_free()
			_own_nodes.erase(id_key)
		var sort := id_key.get_slice(":", 0)
		var key := id_key.trim_prefix(sort + ":")
		var all := {}
		for id in own:
			var m = own[id][sort].get(key)
			if m == null:
				continue
			if all.is_empty():
				all = m.duplicate()                            # (its lists are not changed: they are added to below as new ones)
				continue
			for list in all:
				all[list] = all[list] + m[list]
		if all.is_empty():
			continue
		var made := _batch(key, all, true) if sort == "many" else _vine_batch(key, all)
		if made.is_empty():
			continue
		if sort == "many":
			add_child(made[0])
		else:
			_vine_holder.add_child(made[0])
		_own_nodes[id_key] = made
	_batches = _own_nodes.values().map(func(e): return e[1])
	_built += 1
	rehide()


func _parts(p: Vector2) -> Vector3:
	if _wall.is_empty():
		return PlotField.valley_parts(p.x, p.y)
	return Vector3(Terraces.hill(_wall.isle, p) - Terraces.LEAN - _wall.K * Terraces.H + Terraces.high_of(_wall), Terraces.spot(p).x, 1.0)      # (TH1: so that its top edge lies on a whole step whatever its height)


## The ground at the top edge of a wall, `p` on the terrace line.
func _edge(p: Vector2) -> float:
	if _wall.is_empty():
		return PlotField.height(p.x, p.y)
	return lerpf(Terraces.hill(_wall.isle, p), Terraces.top_of(_wall), Terraces.spot(p).x)      # (the edge is a line: a hand's breadth beside it the ground is a wall's height lower)


## The terrace lines of this island. D2: asked for twice, by the ground's tiles (walled, below) and by the walls, and worked out once.
func _lines_of(parts: PackedVector3Array, n: int, half: float) -> Array:
	var key := "%s %d" % [origin, n]
	if _lines_kept.has(key):
		var kept: Array = _lines_kept[key]
		_lines_kept.erase(key)
		return kept
	var tst: float = PlotField.V.terrace_step
	var lines := []
	# where the smooth height crosses a whole number of steps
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
	# ---- chain them into lines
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
			lines.append(line)
	return lines


## D2, third try: the squares of ground (number in the 1 m grid) where a wall will really be drawn. Only there the ground's own steep faces
## look like masonry; elsewhere, where a step is too short or too low for a wall, they are hill. (A patch of painted wall lay there.)
static func walled(parts: PackedVector3Array, n: int, half: float, at: Vector2) -> Dictionary:
	var key := "%s %d" % [at, n]
	if not _walled.has(key):
		var g: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/ground.json"))
		var t := TerraceWalls.new()
		t.cfg = g.terrace_walls
		t.origin = at
		t._new = true
		t._plan = {}
		t._grid = [n, half]
		var lines := t._lines_of(parts, n, half)
		var rng := RandomNumberGenerator.new()
		for line in lines:
			t._lay(line, float(t.cfg.piece_len), PlotField.V.terrace_step, PlotField.V.wall_from, float(t.cfg.chunk_m), rng, {}, [], [], 0.0)
		_lines_kept[key] = lines
		_walled[key] = t._plan
		t._vine_holder.free()
		t.free()
	return _walled[key]


func _corner(ix: int, iz: int, which: int, half: float) -> Vector2:
	return origin + Vector2(-half + ix + (1 if which == 1 or which == 2 else 0), -half + iz + (1 if which >= 2 else 0))


## The uphill direction of the smooth ground (before terracing), and its steepness in .length().
func _grad(p: Vector2) -> Vector2:
	var e := 0.5
	return Vector2(_parts(Vector2(p.x + e, p.y)).x - _parts(Vector2(p.x - e, p.y)).x,
		_parts(Vector2(p.x, p.y + e)).x - _parts(Vector2(p.x, p.y - e)).x) / (2.0 * e)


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
	var cuts := _cuts(line, acc) if _new and not _heads.is_empty() else []
	var at_ := _ends_of(np, seg, cuts)
	if not cuts.is_empty():                                  # TERR1: what grows there stays where it is, wherever his stairs are
		_plants_along(line, acc, np, seg, tst, wf, cell)
		np = at_.size() - 1
	for i in np:
		laid.append({})
		var d1 := at_[i + 1]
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
		var parts := _parts(tm)
		if parts.y < float(cfg.min_tw) or parts.z < 0.999:
			continue
		if _plan == null and not vcfg.is_empty() and bool(vcfg.on) and Kit.has("vine_row"):
			if _new:
				if cuts.is_empty():
					_plants(a, b, tm, dn, slope, tst, wf, cell)
			else:
				_vines(a, b, tm, dn, slope, tst, wf, cell, rng)
		var w := (1.0 - wf) * tst / slope                      # how far the wall face runs out, on plan
		var bm := tm + dn * w
		var y_top := _edge(tm)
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
			var half := (at_[i] + d1) * 0.5                       # D2: where the terrace line itself is half way along: the piece bows out to it
			var h := j
			while h > 0 and acc[h] > half:
				h -= 1
			laid[i] = {"at": tm, "a": a, "b": b, "way": dn, "mid": line[h].lerp(line[h + 1], clampf((half - acc[h]) / maxf(acc[h + 1] - acc[h], 1e-6), 0.0, 1.0))}
			if cuts.any(func(c): return half > float(c[0]) and half < float(c[1])):
				laid[i]["stairs"] = true
			next_steps -= seg
			if next_steps <= 0.0 and i > 1 and i < np - 2 and parts.y > float(Island.NT.steps_tw) and w < 1.6 and hgt > 0.9 \
					and not laid[i - 2].is_empty() and absf(dn.angle_to(laid[i - 2].way)) < 0.16:      # (D2: only where the wall runs straight)
				next_steps = _steps_every() * rng.randf_range(0.7, 1.3)
				laid[i]["flight"] = [bm, y_foot, hgt, out, bx, w, int(roundf(bm.x * 10.0)) * 7919 + int(roundf(bm.y * 10.0))]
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


## The plants along a line whose stones are cut at his stairs: piece by piece as _lay puts them where there are none.
func _plants_along(line: PackedVector2Array, acc: PackedFloat32Array, np: int, seg: float, tst: float, wf: float, cell: float) -> void:
	if _plan != null or vcfg.is_empty() or not bool(vcfg.on) or not Kit.has("vine_row"):
		return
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
		var parts := _parts(tm)
		if g.length() >= 0.02 and parts.y >= float(cfg.min_tw) and parts.z >= 0.999:
			_plants(a, b, tm, -g.normalized(), g.length(), tst, wf, cell)


## D2: the wall where two pieces meet (or at a free end), `p` on the terrace line, `way` straight out from the wall there:
## [the edge on top, the ground at its foot (Vector3), out (Vector2), how much the ground in front rises or falls a metre].
## The foot is looked for: where the ground has fallen the whole face.
func _joint(p: Vector2, way: Vector2, tst: float, wf: float) -> Array:
	var k := roundf(_parts(p).x / tst)
	var run := (1.0 - wf) * tst / maxf(_grad(p).length(), 0.08)
	for i in 3:
		var fallen := k - _parts(p + way * run).x / tst
		run = clampf(run * clampf((1.0 - wf) / maxf(fallen, 0.01), 0.5, 2.0), 0.08, 3.0)
	var q := p + way * run
	var r := p + way * (run + 0.05)
	var foot := minf(PlotField.height(q.x, q.y), PlotField.height(r.x, r.y))
	var far := p + way * (run + 1.0)
	return [Vector3(p.x, _edge(p), p.y), Vector3(q.x, foot, q.y), way, clampf(PlotField.height(far.x, far.y) - foot, -0.5, 0.4)]


## D2: one line's wall: stretches of single stones that share their joints, so that the wall and its top row run on without a step or a
## kink; the shade at its foot; and where it stops, a curved bit that runs into the hill. What a stretch carries: shaders/terrace_wall.gdshaderinc.
func _wall_row(laid: Array, tst: float, wf: float, cell: float, many: Dictionary) -> void:
	var W: Dictionary = TerraceLook.cfg.wall
	var base := TerraceLook.wall_stone(isle)
	var upright := float(W.upright)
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
	if _plan != null:
		for i in laid.size():
			if not laid[i].is_empty():
				_mark(ends[i], ends[i + 1], i == 0 or laid[i - 1].is_empty(), i == laid.size() - 1 or laid[i + 1].is_empty())
		return
	var js := []                                               # the joints as drawn
	for jt in ends:
		if jt.size() < 5:
			js.append({})
			continue
		var top: Vector3 = jt[0]
		var foot: Vector3 = jt[1]
		var run := Vector2(top.x - foot.x, top.z - foot.z).length()
		top.y += float(jt[4])                                  # (_trim: a little over the soil towards its ends, and never quite level)
		var high := maxf(top.y - foot.y, 0.05)
		js.append({"top": top + Vector3(jt[2].x, 0.0, jt[2].y) * run * upright, "way": jt[2], "high": high, "lean": run * (1.0 - upright) / high, "rise": float(jt[3])})
	var own := Color.WHITE                                     # each wall a tone of its own
	for i in laid.size():
		if laid[i].is_empty():
			continue
		if laid[i].has("flight"):
			_flights.append(laid[i].flight)
			count.steps += 1
		var tm: Vector2 = laid[i].at
		var rng := RandomNumberGenerator.new()                # from the place, so a wall is the same after a redraw
		rng.seed = hash([int(roundf(tm.x * 10.0)), int(roundf(tm.y * 10.0))])
		if i == 0 or laid[i - 1].is_empty():
			var t := 1.0 + rng.randf_range(-1.0, 1.0) * float(W.wall_vary)
			var warm := rng.randf_range(-1.0, 1.0) * float(W.wall_warm)
			own = Color(base.r * t * (1.0 + warm), base.g * t, base.b * t * (1.0 - warm))
			_curl(js[i], -1, own, cell, many, tm)
		var o: Vector2 = (js[i].way + js[i + 1].way).normalized()
		var bow := clampf(((laid[i].mid as Vector2) - (laid[i].a + laid[i].b) * 0.5).dot(o), -0.4, 0.4)
		var j0: Dictionary = js[i]
		var j1: Dictionary = js[i + 1]
		if laid[i].has("stairs"):                             # TERR1: only as high as lies under the first step
			j0 = _lower(j0)
			j1 = _lower(j1)
		_stretch("Wall%d" % (rng.randi() % TerraceLook.SHAPES + (TerraceLook.SHAPES + 1 if tst > float(W.deepest) else 0)), j0, j1, bow, own * (1.0 + rng.randf_range(-1.0, 1.0) * float(W.vary)), tm, 0.0, cell, many)
		count.runs += 1
		count.caps += 1
		if i == laid.size() - 1 or laid[i + 1].is_empty():
			_curl(js[i + 1], 1, own, cell, many, tm)


## TERR1: a joint under the head of his stairs: without the top stones.
func _lower(j: Dictionary) -> Dictionary:
	var by := minf(float(TerraceLook.cfg.wall.get("under_stairs", 0.5)), float(j.high) - 0.05)
	var out := j.duplicate()
	out.top = (j.top as Vector3) + Vector3(j.way.x * j.lean * by, -by, j.way.y * j.lean * by)
	out.high = float(j.high) - by
	return out


## D2: one stretch of wall between two joints, with the shade at its foot. `free`: 1 = it stops at its left end, 2 = at its right end.
func _stretch(node: String, j0: Dictionary, j1: Dictionary, bow: float, col: Color, at: Vector2, free: float, cell: float, many: Dictionary) -> void:
	var W: Dictionary = TerraceLook.cfg.wall
	var o: Vector2 = (j0.way + j1.way).normalized()
	var turn := o.angle_to(j1.way)                             # (x and z of the ground: the other way round than about the upright axis)
	var mid: Vector3 = (j0.top + j1.top) * 0.5
	var lean: float = (j0.lean + j1.lean) * 0.5
	var high: float = (j0.high + j1.high) * 0.5
	var flat := Vector2(mid.x, mid.z)
	var xf := Transform3D(Basis((j1.top - j0.top) * 0.5, Vector3(-o.x * lean, 1.0, -o.y * lean), Vector3(o.x, 0.0, o.y)), mid)
	var cus := Color((j1.lean - j0.lean) * 0.5, (j1.high - j0.high) * 0.5, -turn, bow)
	var reach := float(W.stand_out) + float(W.foot.proud[1]) + 0.05      # how far the stones at the foot come out
	var feet := []
	for j in [j0, j1]:
		feet.append(Vector2(j.top.x, j.top.z) + j.way * (j.high * j.lean + reach))
	feet.append(flat + o * (high * lean + reach))
	var tall := clampf(high / 4.0, 0.01, 0.99) + free
	_add(many, node, cell, at, xf, Color(col.r, col.g, col.b, tall), cus, feet)
	_add(many, "Shade", cell, at, xf, Color(0.5 + float(j0.rise), 0.5 + float(j1.rise), 0.0, tall), cus, feet)


## D2, third try: where a wall stops it turns up the slope in a bend and runs into the rising ground, its top coming down until the hill
## covers it (before, it ended in the open in a squared stack). `side`: -1 = the wall's left end, 1 = its right end.
func _curl(j: Dictionary, side: int, col: Color, cell: float, many: Dictionary, at: Vector2) -> void:
	var E: Dictionary = TerraceLook.cfg.wall.end
	var way: Vector2 = j.way
	var on := Vector2(-way.y, way.x)                           # on along the wall, away from it
	if on.dot(at - Vector2(j.top.x, j.top.z)) > 0.0:
		on = -on
	var n := int(E.pieces)
	var all := deg_to_rad(float(E.turn_deg))
	var r := float(E.radius)
	var from := Vector2(j.top.x, j.top.z)
	var js := [j]
	var last := 0.0
	for k in range(n, 0, -1):                                  # the last one first: it has to be under the ground
		var t := all * k / n
		var p := from + on * r * sin(t) - way * r * (1.0 - cos(t))
		var w := way * cos(t) + on * sin(t)
		var out := INF                                         # the ground outside it, and behind it
		for d in [0.1, 0.3, 0.6]:
			out = minf(out, PlotField.height(p.x + w.x * d, p.y + w.y * d))
		var back := PlotField.height(p.x - w.x * 0.25, p.y - w.y * 0.25)
		var y: float
		if k == n:
			y = minf(j.top.y + 0.35, minf(out, back) - float(E.under))
			last = y
		else:
			y = minf(j.top.y - 0.02 * k, maxf(lerpf(j.top.y, minf(last, j.top.y), pow(float(k) / n, 1.5)), out + float(E.over)))
		js.insert(1, {"top": Vector3(p.x, y, p.y), "way": w, "high": clampf(y - out + 0.1, 0.05, 3.5), "lean": j.lean * (1.0 - float(k) / n) + 0.04, "rise": 0.0})
	var bow := r * (1.0 - cos(all / n * 0.5))
	for k in n:
		var free := 0.0 if k < n - 1 else (1.0 if side < 0 else 2.0)
		var a: Dictionary = js[k] if side > 0 else js[k + 1]
		var b: Dictionary = js[k + 1] if side > 0 else js[k]
		_stretch("Wall%d" % (TerraceLook.SHAPES + (TerraceLook.SHAPES + 1 if maxf(a.high, b.high) > float(TerraceLook.cfg.wall.deepest) else 0)), a, b, bow, col, Vector2(a.top.x + b.top.x, a.top.z + b.top.z) * 0.5, free, cell, many)
	_rocks(js[n - 1], js[n], cell, many)


## D2, third try: the rocks a wall runs up against where it stops (its last bit goes from `i` to `j`), half in the ground: a big one where
## the top row dives into the ground and one or two smaller ones beside it (the weathered boulders of the breakwalls).
func _rocks(i: Dictionary, j: Dictionary, cell: float, many: Dictionary) -> void:
	var R: Dictionary = TerraceLook.cfg.wall.end.rocks
	var end := Vector2(i.top.x, i.top.z).lerp(Vector2(j.top.x, j.top.z), float(R.at)) + (j.way as Vector2) * float(R.out)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(roundf(end.x * 10.0)), int(roundf(end.y * 10.0)), "rocks"])
	var own := Origins.tint(Origins.of_island(isle), 1.0) if isle != "" else Color.WHITE
	own = Color.WHITE.lerp(own / maxf(0.05, own.get_luminance()), float(R.own_stone))
	var on := Vector2(-j.way.y, j.way.x)
	var mine: PackedVector3Array = boulders.get(origin, PackedVector3Array()) if _wall.is_empty() else self.own[_wall.id].rocks
	for k in rng.randi_range(int(R.number[0]), int(R.number[1])):
		var size := rng.randf_range(R.size[0], R.size[1]) * (1.0 if k == 0 else rng.randf_range(0.35, 0.6))
		var at: Vector2 = end if k == 0 else end + (j.way * rng.randf_range(-0.2, 1.0) + on * (1.0 if k == 1 else -1.0) * rng.randf_range(0.2, 0.7)).normalized() * float(R.size[1]) * rng.randf_range(0.5, 0.8)
		var kind := int(R.kinds[rng.randi() % R.kinds.size()])
		var bb: AABB = (BreakwallStone.rock_meshes()[kind] as Mesh).get_aabb()
		var big := size / maxf(bb.size.x, bb.size.z)
		var tall := size * rng.randf_range(R.tall[0], R.tall[1])
		var low := INF                                         # it rests on the lowest ground under it
		for q in 6:
			var c: Vector2 = at + Vector2.from_angle(q * TAU / 6.0) * size * 0.35
			low = minf(low, PlotField.height(c.x, c.y))
		var y := maxf(low + tall * 0.2, PlotField.height(at.x, at.y) - tall * float(R.sunk))
		if k == 0:                                             # the big one stands a little over the top row
			y = clampf(lerpf(i.top.y, j.top.y, float(R.at)) + float(R.over) - tall * 0.5, y, y + tall * 0.25)
		var b := (Basis(Vector3(1, 0, 0), rng.randf_range(-0.25, 0.25)) * Basis(Vector3.UP, rng.randf() * TAU)).scaled_local(Vector3(big, tall / maxf(bb.size.y, 0.01), big))
		var v := rng.randf_range(R.light[0], R.light[1])
		_add(many, "Rock%d" % kind, cell, at, Transform3D(b, Vector3(at.x, y, at.y) - b * bb.get_center()), Color(own.r * v, own.g * v, own.b * v), Color(0, 0, 0, 0),
			[at + Vector2(size * 0.5, 0), at - Vector2(size * 0.5, 0), at + j.way * size * 0.5])
		mine.append(Vector3(at.x, size * 0.5, at.y))           # X3: no plant grows inside it
	if _wall.is_empty():
		boulders[origin] = mine
	else:
		self.own[_wall.id].rocks = mine


## D2: the squares of the ground's grid under one stretch, and one square round them.
func _mark(e0: Array, e1: Array, stops0: bool, stops1: bool) -> void:
	var n: int = _grid[0]
	for k in 9:
		var t := lerpf(0.6 if stops0 else 0.0, 0.4 if stops1 else 1.0, (k % 3) * 0.5)      # (not beyond a wall's end)
		var a: Vector3 = (e0[0] as Vector3).lerp(e1[0], t)
		var p := a.lerp((e0[1] as Vector3).lerp(e1[1], t), (k / 3) * 0.5)
		var ix := int(floor(p.x - origin.x + float(_grid[1])))
		var iz := int(floor(p.z - origin.y + float(_grid[1])))
		for dz in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				_plan[(iz + dz) * n + ix + dx] = true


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
		var few := b - a < int(E.shortest) if _wall.is_empty() else b - a < 1      # (K7: a wall he built is drawn, however short)
		if _wall.is_empty() and not few and b - a < int(E.alone):                   # a short wall needs another one above or below it
			var m: Array = ends[(a + b) / 2]
			var c := Vector2((m[0] as Vector3).x, (m[0] as Vector3).z)
			var next := PlotField.V.terrace_step / maxf(_grad(c).length(), 0.1) as float
			few = maxf(_parts(c + (m[2] as Vector2) * next).y, _parts(c - (m[2] as Vector2) * next).y) < 0.7
		if few:
			for j in range(a, b):
				laid[j] = {}
			continue
		for j in range(a, b + 1):
			var p: Vector3 = ends[j][0]
			var up := clampf(full * float(E.keep) - float(real.call(j)), 0.0, float(E.lift))
			var dip := 0.0                                      # a place where it has slumped, over three joints
			for q in range(maxi(j - 1, a + 2), mini(j + 1, b - 2) + 1):
				var c: Vector3 = ends[q][0]
				if posmod(hash([int(roundf(c.x * 10.0)), int(roundf(c.z * 10.0)), "dip"]), 1000) < 1000.0 * float(TerraceLook.cfg.wall.slump_share):
					dip = maxf(dip, float(TerraceLook.cfg.wall.slump) * (1.0 if q == j else 0.45))
			ends[j].append(up - dip + sag * 0.5 * (sin(p.x * 0.55 + p.z * 0.31) + sin(p.x * 0.23 - p.z * 0.71 + 1.7)))
		for j in range(a, b):
			if laid[j].has("flight") and (j - a < int(E.no_steps) or b - 1 - j < int(E.no_steps)):
				laid[j].erase("flight")


## C1: single vines on the level strip above one stretch of wall, in rows along it.
func _plants(a: Vector2, b: Vector2, tm: Vector2, dn: Vector2, slope: float, tst: float, wf: float, cell: float) -> void:
	for kind in vcfg.get("skip_in", []) if _wall.is_empty() else []:      # (K7: what grows on the player's own terraces is what he plants)
		for r in Island.resources(str(kind)):
			if tm.distance_to(r.at) <= float(r.radius):
				return
	var V: Dictionary = TerraceLook.cfg.vines
	var width := wf * tst / slope
	var level := roundf(_parts(tm).x / tst)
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
			var pr := _parts(at)
			var lv := pr.x / tst
			if skip or pr.y < float(Island.NT.vines_tw) or pr.z < 0.999 or lv < level or lv - level > wf - 0.03 or (not _wall.is_empty() and Fertility.level("vines", at) == Fertility.NONE):      # (O13: none on red ground)
				continue
			var key := "%d/%d,%d" % [kind, int(floor(at.x / cell)), int(floor(at.y / cell))]
			if not _vmany.has(key):
				_vmany[key] = {"xf": [], "at": PackedVector2Array(), "col": PackedColorArray()}
			_vmany[key].xf.append(Transform3D(Basis(bx, Vector3.UP, out).rotated(Vector3.UP, turn).scaled(Vector3(s, s * rng.randf_range(0.9, 1.1), s)), Vector3(at.x, PlotField.height(at.x, at.y) - 0.03, at.y)))
			_vmany[key].at.append(at)
			_vmany[key].col.append(Color(tone * warm, tone, tone * (2.0 - warm), 1.0 if _wall.is_empty() else Terraces.size_at(_wall, at)))      # (GROW1: alpha = how big its leaves are; the stake stands from the first day)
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
	var level := roundf(_parts(tm).x / tst)
	var out := Vector3(dn.x, 0.0, dn.y)
	var bx := Vector3.UP.cross(out)
	var sx := a.distance_to(b) / 2.0 * float(vcfg.overlap)
	var d := float(vcfg.from_edge)
	while d <= width - float(vcfg.from_wall):
		var at := tm - dn * d
		d += float(vcfg.gap)
		var pr := _parts(at)
		var k := pr.x / tst
		if pr.y < (float(Island.NT.vines_tw) if PlotField.land == "island" and not Island.NT.is_empty() else float(vcfg.min_tw)) or pr.z < 0.999 or k < level or k - level > wf - 0.03:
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


## Hide the pieces that stand where the town now is (called after every re-plan; nothing is done when nothing was built since the last time).
func rehide() -> void:
	var limit := float(cfg.hide_wear)
	var stands := _stands()
	var key := hash([cover._wear if cover != null else null, stands, _batches.size(), _built])
	if key == _hidden_for:
		return
	_hidden_for = key
	for sn in _stair_nodes:
		if is_instance_valid(sn[0]):
			sn[0].visible = cover == null or (cover.wear_at(sn[1]) <= limit and not _on_one(stands, sn[1]))
	var gone := Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0))
	var S: Dictionary = TerraceLook.cfg.get("shade", {})
	for bt in _batches:
		var mm: MultiMesh = bt.mm
		var feet: PackedVector2Array = bt.get("feet", PackedVector2Array())
		var here := []                                          # D2: the placed buildings that reach into this batch's square of ground
		if not feet.is_empty():
			for st in stands:
				if (st[0] as Rect2).intersects(bt.area):
					here.append(st)
		var is_shade: bool = _new and mm.mesh == TerraceLook.shade()
		for i in bt.xf.size():
			var built := cover != null and cover.wear_at(bt.at[i]) > limit
			var xf: Transform3D = bt.xf[i]
			if bt.has("cus") and cover != null and not feet.is_empty():      # N19: his own walls run on right up to what is built across them
				var left: Array = _left_of(xf, feet[i * 3], feet[i * 3 + 1], limit)
				built = left.is_empty()
				if not built:
					xf = left[0]
					mm.set_instance_custom_data(i, (bt.cus[i] as Color) * float(left[1]))
			if not built and not here.is_empty():
				if mm.use_custom_data:                          # (a stretch that only reaches into its side runs up against it)
					built = _on_one(here, bt.at[i], 2)
				else:
					built = _on_one(here, bt.at[i]) or _on_one(here, feet[i * 3]) or _on_one(here, feet[i * 3 + 1]) or _on_one(here, feet[i * 3 + 2])
			if built:
				xf = gone
			elif cover != null and not feet.is_empty():
				for k in 3:                                     # D2: a lane, a yard or a house right at its foot: the stones keep back
					if cover.wear_at(feet[i * 3 + k]) > limit:
						if mm.use_custom_data:
							xf.basis.z *= float(TerraceLook.cfg.wall.beside)
						else:                                       # (a rock is left out)
							xf = gone
						break
				if is_shade and xf.basis.z.length() > 0.9:     # and the shade ends before the next thing built, however wide it is elsewhere
					var way := Vector2(xf.basis.z.x, xf.basis.z.z)
					var wide := float(S.out) + float(S.start)
					for d in [0.5, 1.0, 1.5]:
						var met := false
						for k in 3:
							var q: Vector2 = feet[i * 3 + k] + way * d
							met = met or cover.wear_at(q) > limit or _on_one(here, q)
						if met:
							xf.basis.z *= clampf((d - 0.2) / wide, 0.1, 0.9)
							break
			mm.set_instance_transform(i, xf)


## N19 (27 Dec 2026): a stretch of a wall the player built is left out only where a lane, a house or a piazza lies on it. (Trodden earth beside a lane was enough
## before: then the stretches near it went, and behind them the ground's own face showed, a picture of another, grey stone.) Where only a part of it is
## covered, the stretch is made shorter and ends there. [where it stands now, how much of it is left (0 to 1)], or [] when nothing is.
## (Mend: a lane that runs along the wall at a small angle lies on its top edge long before it reaches its foot. The stones run on there, behind the lane's own
## wall, until that hides them all; before, they stopped at once, and two or three metres of the ground's flat face showed in between.)
func _left_of(xf: Transform3D, foot0: Vector2, foot1: Vector2, limit: float) -> Array:
	var way := Vector2(xf.basis.x.x, xf.basis.x.z)
	var mid := Vector2(xf.origin.x, xf.origin.z)
	if cover.wear_at(mid) <= 0.0 and cover.wear_at(mid + way) <= 0.0 and cover.wear_at(mid - way) <= 0.0:
		return [xf, 1.0]                                       # (nothing is near)
	const N := 8
	var near := _houses_by(mid)
	var stick := float(TerraceLook.cfg.wall.under_lane)
	var high := xf.origin.y
	var sink := PackedFloat32Array()                           # how far each piece has to go down to stay under what lies on its top edge
	var from := -1
	var best := Vector2i(0, 0)                                 # the longest piece on which nothing lies: from, to
	for k in N + 1:
		var u := (k * 2.0 + 1.0) / N - 1.0
		var free := k < N
		var down := 0.0
		if free:
			var top := xf.origin.y + xf.basis.x.y * u
			var foot := foot0.lerp(foot1, (u + 1.0) * 0.5)
			var on := _covered(mid + way * u, limit, near)
			if _covered(foot, limit, near):                    # (steps that go down in front of it cover only what of it is lower than they are)
				free = not on and _lane_top(foot) > -INF and _lane_top(foot) < top - stick
			elif on:
				down = top + 0.05 - _lane_top(mid + way * u)
				free = down < stick
		sink.append(maxf(down, 0.0))
		if free and from < 0:
			from = k
		elif not free and from >= 0:
			if k - from > best.y - best.x:
				best = Vector2i(from, k)
			from = -1
	for k in range(best.x, best.y):
		xf.origin.y = minf(xf.origin.y, high - sink[k])
	if best == Vector2i(0, N):
		return [xf, 1.0]
	var part := float(best.y - best.x) / N
	if part * way.length() < 0.35:
		return []
	xf.origin += xf.basis.x * (float(best.x + best.y) / N - 1.0)
	xf.basis.x *= part
	return [xf, part]


## How high the lane or the piazza lies that is here; under everything where it is neither.
func _lane_top(p: Vector2) -> float:
	var f := cover.field
	if f.plots.lane_dist(p) < f.plots.half_w + 0.1:
		return f.lane_y_at(p)
	return PlotField.height(p.x, p.y) if f._on_pad(p) else -INF


## The outlines of the houses, yards and ramps that may reach a stretch of wall here.
func _houses_by(p: Vector2) -> Array:
	var out := []
	for list in [cover.field.plots.houses, cover.field.yards]:
		for h in list:
			var q: Vector2 = h.poly[0]
			if q.distance_squared_to(p) < 900.0:
				out.append(PackedVector2Array(h.poly))
	for r in cover.field.ramps().on_ground():
		if (r.top as Vector2).distance_squared_to(p) < 900.0:
			out.append(Ramps.shape(r))
	return out


## Does a lane, a house, a yard or a paved place lie here (not only earth trodden round one)? `near`: _houses_by. (Mend: beside a lane the earth is trodden
## bare for a metre and more, and was taken for the lane itself.)
func _covered(p: Vector2, limit: float, near: Array) -> bool:
	var worn := cover.wear_at(p)
	if worn <= limit:
		return false
	var lane := cover.field.plots.lane_dist(p) - cover.field.plots.half_w
	if lane < 0.1 or (worn > 0.97 and lane > 1.6):
		return true
	return near.any(func(q) -> bool: return Geometry2D.is_point_in_polygon(p, q)) or cover.field._on_pad(p)


## D2: the outlines of the placed buildings: [the rectangle it lies in, a little wider than it is, its inner part]. (The trodden ground, `cover`,
## knows houses, yards, lanes, quays and piazzas, not these: walls ran through a mill or a lighthouse put on a terrace.)
func _stands() -> Array:
	var out := []
	if not _new or cover == null or cover.field == null:
		return out
	for s in cover.field.services:
		var poly := PackedVector2Array(PlotField.service_shape(s, 0.3))
		if poly.size() < 3:
			continue
		var r := Rect2(poly[0], Vector2.ZERO)
		for p in poly:
			r = r.expand(p)
		var inner := PackedVector2Array(PlotField.service_shape(s, 0.0))
		for k in inner.size():
			inner[k] = r.get_center().lerp(inner[k], 0.8)
		out.append([r, poly, inner])
	return out


func _on_one(stands: Array, p: Vector2, which := 1) -> bool:
	for st in stands:
		if (st[0] as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, st[which]):
			return true
	return false


## C1: the flights of steps up the terrace walls. D2, third try: as such walls have them: single long flat stones, one above the other
## along the wall, held by it and standing out from its face. (The blocks reached down to the ground before and looked like broken wall.)
func _stairs() -> void:
	var P: Dictionary = TerraceLook.cfg.wall.stairs
	var K: Array = TerraceLook.cfg.wall.steps_tint
	var col := (TerraceLook.wall_stone(isle) * Color(K[0], K[1], K[2])).linear_to_srgb()
	var upright := float(TerraceLook.cfg.wall.upright)
	_stair_nodes = []
	for f in _flights:
		var holder := Node3D.new()
		holder.name = "TerraceSteps"
		add_child(holder)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(f[6])
		var sw := StoneWall.new(int(f[6]))
		var high := float(f[2])
		var n := maxi(3, int(roundf(high / float(P.rise))))
		var out: Vector3 = f[3]
		var bx: Vector3 = f[4]
		var foot := Vector3((f[0] as Vector2).x, float(f[1]), (f[0] as Vector2).y)
		for i in n:
			var y := high * (i + 1.0) / n - 0.03
			var thick := rng.randf_range(P.thick[0], P.thick[1])
			var deep := float(P.out) + float(P.within)
			var face := float(TerraceLook.cfg.wall.stand_out) - float(f[5]) * (1.0 - upright) * y / high      # where the wall's face is at this height
			var at := foot + bx * (i - (n - 1) * 0.5) * float(P.tread) + out * (face + deep * 0.5 - float(P.within) + rng.randf_range(-0.04, 0.04)) + Vector3(0, y - thick * 0.5, 0)
			var yaw := rng.randf_range(-0.05, 0.05)
			sw._put(rng, at, bx.rotated(Vector3.UP, yaw), Vector3.UP, out.rotated(Vector3.UP, yaw), Vector3(float(P.tread) * rng.randf_range(0.95, 1.12), thick, deep), sw._colour(rng, col), 0.25)
		sw.commit(holder)
		for part in holder.find_children("*", "GeometryInstance3D", true, false):
			(part as GeometryInstance3D).material_override = TerraceLook.steps_material()
		_stair_nodes.append([holder, f[0]])
	_flights = []
