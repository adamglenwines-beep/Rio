@abstract
extends "res://scripts/field/field_ground.gd"
## The field: the piazzas, drawn (S2, out of field_drawing.gd). Their floors, gates and tracks, the kerb, walls and steps of a levelled one, and the hill cut away for it.
## Part of PlotField: see field_base.gd.

var pad_flights := {}                        # V2: well index -> the first flight of steps its levelled piazza has {out, count, y, r, top}
var pad_walls := {}                         # issue 1: service index -> {"segs", "R", "rise": {segment: true}} from _draw_pad
var _pad_cells := {}
const FlightStone := preload("res://scripts/flight_stone.gd")


## P1: draw a piazza model at its well.
func _draw_piazza_model(root: Node3D, s: Dictionary, lvl: int) -> void:
	var PM := piazza_model(s)
	var sc: Node3D = load(str(PM.file)).instantiate()
	sc.name = "PiazzaModel"
	root.add_child(sc)
	sc.position = Vector3(float(PM.at[0]), float(PM.y), float(PM.at[1])) - root.position
	var ST: Dictionary = PM.stone
	var st := StandardMaterial3D.new()
	st.vertex_color_use_as_albedo = true
	st.vertex_color_is_srgb = false
	st.albedo_texture = load(str(ST.texture))
	st.albedo_color = Color(float(ST.colour[0]), float(ST.colour[1]), float(ST.colour[2]))
	st.normal_enabled = true
	st.normal_texture = load(str(ST.normal))
	st.normal_scale = float(ST.normal_scale)
	st.roughness = float(ST.rough)
	st.uv1_triplanar = true
	st.uv1_scale = Vector3.ONE * float(ST.uv_scale)
	var bk := StandardMaterial3D.new()
	bk.albedo_color = Color(float(PM.back[0]), float(PM.back[1]), float(PM.back[2]))
	bk.cull_mode = BaseMaterial3D.CULL_DISABLED
	for m in sc.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.name.begins_with("Stone"):
			mi.material_override = st
		elif mi.name.begins_with("Back"):
			mi.material_override = bk
		else:
			mi.material_override = _paving_mat(lvl, false)
	var stt := SurfaceTool.new()                               # plan P2: the steps of the stepped entrances, part of the piazza
	stt.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		var nrm := (b - a).cross(d - a).normalized()
		for tri in [[a, b, c], [a, c, d], [c, b, a], [d, c, a]]:
			for v in tri:
				stt.set_normal(nrm)
				stt.set_color(Color(0.9, 0.88, 0.84))
				stt.add_vertex((v as Vector3) - root.position)
	for E in piazza_entrances(s):
		if bool(E.level) or int(E.steps) <= 0:
			continue
		any = true
		var o: Vector2 = E.out
		var sd := Vector2(-o.y, o.x) * float(E.width) * 0.5
		var y0 := float(PM.y)
		var rise := float(PM.steps.rise)
		var tread := float(PM.steps.tread)
		for i in int(E.steps):
			var f0: Vector2 = (E.at as Vector2) + o * (i * tread)
			var f1: Vector2 = (E.at as Vector2) + o * ((i + 1) * tread)
			var ty := y0 - (i + 1) * rise
			quad.call(_v3(f0 - sd, ty + rise), _v3(f0 + sd, ty + rise), _v3(f0 + sd, ty), _v3(f0 - sd, ty))        # the riser
			quad.call(_v3(f0 - sd, ty), _v3(f0 + sd, ty), _v3(f1 + sd, ty), _v3(f1 - sd, ty))                      # the tread
			var gy := minf(height_raw(f1.x, f1.y), ty) - 0.5
			for k in [-1.0, 1.0]:                                  # cheeks, so the flight is solid from the side
				quad.call(_v3(f0 + sd * k, gy), _v3(f1 + sd * k, gy), _v3(f1 + sd * k, ty), _v3(f0 + sd * k, ty + rise))
	if any:
		var smi := MeshInstance3D.new()
		smi.name = "EntranceSteps"
		smi.mesh = stt.commit()
		smi.material_override = st
		root.add_child(smi)


## The paving of a town's piazza for one look (W1): the town paving shader with that look's
## textures. `apron` = the copy for the well model's own apron, which keeps its baked shading.
func _paving_mat(lvl: int, apron: bool) -> ShaderMaterial:
	var key := "piazza_%d_%s" % [lvl, "a" if apron else "p"]
	if not mats.has(key):
		var L: Dictionary = Towns.cfg.levels[lvl - 1]
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/ground.gdshader")
		m.set_shader_parameter("col_tex", load(L.c))
		m.set_shader_parameter("nrm_tex", load(L.n))
		m.set_shader_parameter("hgt_tex", load(L.h))
		m.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		m.set_shader_parameter("tex_scale", 1.0 / float(L.tile_m))
		m.set_shader_parameter("tint", Color(L.tint[0], L.tint[1], L.tint[2]))
		m.set_shader_parameter("calm_col", Color(L.calm[0], L.calm[1], L.calm[2]))
		m.set_shader_parameter("contrast", float(L.contrast))
		m.set_shader_parameter("parallax_depth", float(L.depth))
		m.set_shader_parameter("vertex_shade", 1.0)
		if paving_hook.is_valid():
			paving_hook.call(m)                                 # main.gd sets the parallax mode and keeps it in step
		mats[key] = m
	return mats[key]


## PL3: the piazza's floor: slabs or cobbles (data/piazza_look.json floors). kind "cobbles" = the step treads.
func _floor_mat(lvl: int, apron: bool, kind := "", tread := false, s: Dictionary = {}) -> ShaderMaterial:
	StoneWall.ready()
	var k := kind if kind != "" else StoneWall.floor_kind
	var own: bool = not tread and not apron and not s.is_empty()   # PL4: a floor with worn tracks is that piazza's own
	var key := "floor_%d_%s%s%s" % [lvl, k, "_t" if tread else "", "_a" if apron else ""]
	var town_stone := Color(0, 0, 0, 0)
	if not s.is_empty():                                        # PL5: the floor takes a share of its island's stone colour
		var isle := isle_name(s.at)
		key += "_" + isle
		town_stone = Origins.colour(Origins.of_island(isle))
		town_stone.a = 1.0
	if own:
		key += "_%d" % hash([snappedf(s.at.x, 0.01), snappedf(s.at.y, 0.01)])
	if not mats.has(key):
		var m := StoneWall.floor_material(lvl, k, tread, town_stone, own)
		if paving_hook.is_valid():
			paving_hook.call(m)
		mats[key] = m
	if own:
		floor_worn[key] = s
		_floor_tracks(mats[key], s)
	return mats[key]


## S2: the floors' materials are made again (new numbers).
func stone_floors_reset() -> void:
	BreakwallStone.reset()
	quays().forget()
	for k in walls_laid:
		walls_laid[k][0].free()
	walls_laid = {}
	for k in ramps_laid:
		ramps_laid[k][1].free()
	ramps_laid = {}
	for k in mats.keys():
		if str(k).begins_with("floor_"):
			mats.erase(k)
	floor_worn = {}


## PL4: where people come onto a piazza: the head of its flight of steps and every place a lane crosses
## or ends at its edge. For the worn tracks; drawing only.
func piazza_gates(s: Dictionary) -> Array:
	var at: Vector2 = s.at
	var out := []
	var fi := services.find(s)
	if pad_flights.has(fi):
		out.append(pad_flights[fi].top)
	var found := []
	for p in plots.paths:
		var pts: Array = p.pts
		var n := pts.size()
		for i in n:
			var a: Vector2 = pts[i]
			var ina := Towns.on_piazza(at, a)
			if i + 1 < n or (bool(p.closed) and n > 2):
				var b: Vector2 = pts[(i + 1) % n]
				if ina != Towns.on_piazza(at, b):
					var lo := a if ina else b                   # lo is on the piazza, hi is off it
					var hi := b if ina else a
					for it in 10:
						var mid := (lo + hi) * 0.5
						if Towns.on_piazza(at, mid):
							lo = mid
						else:
							hi = mid
					found.append(lo)
			if (i == 0 or i == n - 1) and not bool(p.closed) and not ina and Towns.on_piazza(at, a, 1.5):
				found.append(a)
	for g in found:
		var near := false
		for o in out:
			if (o as Vector2).distance_to(g) < 2.0:
				near = true
		if not near:
			out.append(g)
	return out.slice(0, int(StoneWall.cfg.wear.tracks_most))


func _floor_tracks(m: ShaderMaterial, s: Dictionary) -> void:
	var arr := PackedVector4Array()
	var at: Vector2 = s.at
	var gates := piazza_gates(s)
	for g in gates:
		arr.append(Vector4(g.x, g.y, at.x, at.y))
	m.set_shader_parameter("track_n", arr.size())
	while arr.size() < 6:
		arr.append(Vector4.ZERO)
	m.set_shader_parameter("tracks", arr)
	var stalls := []                                            # LOOK3: people walk from stall to stall
	for o in services:
		if Towns.is_stall(str(o.kind)) and Towns.on_piazza(at, o.at):
			stalls.append(o.at)
	var ways := StoneWall.trodden(stalls, gates + [at])
	m.set_shader_parameter("way_n", ways.size())
	ways.resize(StoneWall.WAYS_MOST)
	m.set_shader_parameter("ways", ways)


## PL4: lanes changed: every piazza's worn tracks follow them.
func floor_tracks_refresh() -> void:
	for key in floor_worn.keys():
		if services.has(floor_worn[key]) and mats.has(key):
			_floor_tracks(mats[key], floor_worn[key])
		else:
			floor_worn.erase(key)


## KA4: the ground a levelled piazza's stonework stands on: the land as it was made, but where a quay's paving lies before it that paving, dug in as it
## may be, so that its wall goes down to it. (They ended at the land that had been there: bare earth showed under them, or a wall up to a hill long gone.)
func _land_before(at: Vector2, R: float) -> Callable:
	if quays().standing().any(func(q): return (q.at as Vector2).distance_to(at) < float(q.far) + R + 4.0):
		return quays().land_y
	return func(p: Vector2) -> float: return height_raw(p.x, p.y)


## KA7: the stretches of a levelled piazza's edge where a house holds the hill back (scripts/pad_fronts.gd). finished = only houses that stand
## there complete (the wall stays until the house is up); 0 = every house, for the height people and door steps stand at. SOON (O4) = also a house that
## stood complete until this very change and is drawn again in a moment, as every house is that has got a storey: so the hill is cut once for it, not twice.
var _fronts := {}                          # finished or not -> the piazza's middle -> its fronts, until houses or piazzas change
var _fronts_for: Array = []
var _fronts_memo := {}
var _aprons := []                          # [the piazza's middle, from and to how far off it (squared), its fronts, its level]
var _aprons_known := false


func pad_fronts(s: Dictionary, finished := 1) -> Array:
	if not hill or not s.has("pad_y") or s.has("site") or not Towns.has_piazza(str(s.kind)) or not piazza_model(s).is_empty():
		return []
	if not is_same(_fronts_for, plots.houses):
		fronts_changed()
	var by: Dictionary = _fronts.get_or_add(finished, {})
	if by.has(s.at):
		return by[s.at]
	var C: Dictionary = Levelling.cfg
	var F: Dictionary = C.fronts
	var at: Vector2 = s.at
	var y := float(s.pad_y)
	var R := Levelling.radius(at) + 8.0
	var houses := []
	var sig := [at, y, R, Towns.shape_of(at)]
	for h in plots.houses:
		var up := float(h.get("floor_y", y)) - y
		if h.has("cottage") or up < -float(F.low) or up > float(F.high_most) or (h.c as Vector2).distance_to(at) > R + float(h.get("r", 8.0)):
			continue
		if finished > 0 and (not (house_nodes.has(h.key) or finished == SOON and _stood.get(_uphill_id(h), 0) == hash([h.poly, h.floor_y])) or _site_for(house_id(h)) != null):
			continue
		houses.append([PackedVector2Array(h.poly), float(F.behind), float(F.on)] if up <= float(F.high) else [PackedVector2Array(h.poly), float(F.high_behind)])
	sig.append(houses)
	var no := hash(sig)
	if _fronts_memo.has(no):                                   # (worked out again only where a house beside it is another)
		by[at] = _fronts_memo[no]
		return by[at]
	var rim := func(a: float) -> float: return Towns.rim(at, a) + float(C.margin)
	var out := []
	if not houses.is_empty():
		var hill_at := func(a: float) -> float:                    # how high the hill stands over the piazza just behind its edge
			var q := at + Vector2.from_angle(a) * (float(rim.call(a)) + 0.3)
			return height_raw(q.x, q.y) - y
		var turn := TAU / 48.0
		var goes_on := func(p: Vector2) -> bool:                   # past here a front goes on to its house's corner: the hill stands there, and no lane holds it
			var ns := plots.nearest_sample(p)
			return height_raw(p.x, p.y) - y > 0.1 and not (ns[0] >= 0 and ns[2] < plots.half_w + 0.2)
		for f in PadFronts.find(at, rim, houses, goes_on):
			for e in [["run0", f.a0, (ceilf(float(f.a0) / turn) - 1.0) * turn], ["run1", f.a1, (floorf(float(f.a1) / turn) + 1.0) * turn]]:
				var hi := maxf(0.0, maxf(hill_at.call(e[1]), hill_at.call(e[2])))   # (as _draw_pad looks at the stretch beside it)
				f[e[0]] = maxf(float(F.run_out), hi * float(F.run_slope)) if not Levelling.wants_wall(hi) or (hi <= float(F.run_high) and PadFronts.midway(at, f, e[1], houses)) else 0.0
			for i in range(0, (f.a as PackedFloat32Array).size(), 3):     # only where the hill stands high enough for a wall
				var q := at + Vector2.from_angle(f.a[i]) * (float(rim.call(f.a[i])) + 0.3)
				if Levelling.wants_wall(maxf(0.0, height_raw(q.x, q.y) - y)):
					out.append(f)
					break
	by[at] = out
	if _fronts_memo.size() > 60:
		_fronts_memo = {}
	_fronts_memo[no] = out
	return out


## KA7: houses, their floors or a piazza have changed, or a house has been finished.
func fronts_changed() -> void:
	_fronts = {}
	_fronts_for = plots.houses
	_aprons = []
	_aprons_known = false


## KA7: all of them as one number, for what is only drawn again when it changes.
func fronts_sig(finished := 1) -> int:
	var out := []
	for s in services:
		if s.has("pad_y"):
			for f in pad_fronts(s, finished):
				out.append([s.at, f.a, f.t])
	return hash(out)


## KA7: the level of the paving between a piazza's edge and the house behind it, or INF elsewhere.
func apron_y(p: Vector2) -> float:
	if not _aprons_known or not is_same(_fronts_for, plots.houses):
		fronts_changed()
		_aprons_known = true
		for s in services:
			var fs := pad_fronts(s, 0)
			if fs.is_empty():
				continue
			var lo := INF
			var hi := 0.0
			for f in fs:
				for i in (f.a as PackedFloat32Array).size():
					lo = minf(lo, Towns.rim(s.at, f.a[i]))
					hi = maxf(hi, float(f.t[i]))
			_aprons.append([s.at, lo * lo * 0.98, (hi + 0.1) * (hi + 0.1), fs, float(s.pad_y)])
	for A in _aprons:
		var at: Vector2 = A[0]
		var d2 := p.distance_squared_to(at)
		if d2 < A[1] or d2 > A[2]:
			continue
		var a := (p - at).angle()
		var i := PadFronts.which(A[3], a)
		if i >= 0 and sqrt(d2) <= PadFronts.far(A[3][i], a) + 0.1 and sqrt(d2) >= Towns.rim(at, a):
			return front_y(at, A[4], A[3][i], p)
	return INF


## KA7: the level of the paving before a house at this spot: the piazza's, and at an end where the hill is low it runs up to the hill.
func front_y(at: Vector2, y: float, f: Dictionary, p: Vector2) -> float:
	var F: Dictionary = Levelling.cfg.fronts
	var a := (p - at).angle()
	var k := PadFronts.rise(f, a)
	if k <= 0.0:
		return y
	k *= clampf((p.distance_to(at) - Towns.rim(at, a) - float(Levelling.cfg.margin)) / float(F.run_in) + 0.5, 0.0, 1.0)
	return y + k * maxf(0.0, height_raw(p.x, p.y) - y)


## L1: the levelled piazza's stonework: a kerb ring round the paving, a retaining wall where
## the land falls away or was cut into, an apron where the difference is small, and a flight of
## steps down the steepest drop.
func _draw_pad(pm: MeshBuilder, s: Dictionary, off: Vector3, root: Node3D) -> bool:
	var C: Dictionary = Levelling.cfg
	var at: Vector2 = s.at
	var y := float(s.pad_y)
	var R := Levelling.radius(at)
	var margin := float(C.margin)
	var segs := 48
	var two := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
		pm.quad("rubble", a - off, b - off, c - off, d - off, n, col)
		pm.quad("rubble", d - off, c - off, b - off, a - off, -n, col)   # issue 1: the back face faces the other way (it was lit from behind and shone like the sea)
	var land_ := _land_before(at, R)
	StoneWall.ready()
	var back := StoneWall.backing()                            # PL1: walls and kerb of separate stones (data/piazza_look.json)
	var rim_pt := PackedVector2Array()                         # PL1: the rim's corners, the ground outside each, and what stands on each stretch
	var rim_g := PackedFloat32Array()
	var rim_kind := PackedInt32Array()                         # 0 = apron, 1 = a wall down to the land, 2 = a wall up to the cut hill
	pad_flights.erase(services.find(s))
	var rise_walls := {}                                       # issue 1: the segments with a wall up to the cut hill (for --cutcheck)
	pad_walls[services.find(s)] = {"segs": segs, "R": R, "rise": rise_walls, "at": at}
	for k in segs:                                            # paving under the well's own apron, where the hill was cut away
		var c0 := Vector2(cos(TAU * k / segs), sin(TAU * k / segs)) * 2.75
		var c1 := Vector2(cos(TAU * (k + 1) / segs), sin(TAU * (k + 1) / segs)) * 2.75
		pm.tri("piazza", _v3(at, y + 0.02) - off, _v3(at + c1, y + 0.02) - off, _v3(at + c0, y + 0.02) - off, Vector3.UP)
		pm.tri("piazza", _v3(at, y + 0.02) - off, _v3(at + c0, y + 0.02) - off, _v3(at + c1, y + 0.02) - off, Vector3.UP)
	var fronts := pad_fronts(s)                                # KA7: where a house holds the hill back
	var legs := {}                                             # a corner of the rim -> the spot in a house where the wall that begins or ends there runs to
	var met: Meets = meets()                                   # KA3: where its edge is open, and whose wall stands where
	var me := met.number(at)
	var turns := pad_turns(segs, fronts)
	var kinds := _rim_kinds(met, me, at, turns)
	turns = kinds[0]
	pad_walls[services.find(s)]["turns"] = turns
	pad_walls[services.find(s)]["fronts"] = fronts
	for k in turns.size() - 1:
		var a0: float = turns[k]
		var a1: float = turns[k + 1]
		var d0 := Vector2(cos(a0), sin(a0))
		var d1 := Vector2(cos(a1), sin(a1))
		var dm := ((d0 + d1) * 0.5).normalized()
		var R0: float = kinds[2][k]                               # follow-on B: the edge in each direction
		var R1: float = kinds[2][k + 1]
		var code: int = kinds[1][k]
		var ri0 := R0 - margin - 0.25
		var ri1 := R1 - margin - 0.25
		var g0: float = land_.call(Vector2(at.x + d0.x * (R0 + 0.3), at.y + d0.y * (R0 + 0.3)))
		var g1: float = land_.call(Vector2(at.x + d1.x * (R1 + 0.3), at.y + d1.y * (R1 + 0.3)))
		# PL1: the paving runs out to the cap stones
		pm.quad("piazza", _v3(at + d1 * R1, y + 0.05) - off, _v3(at + d0 * R0, y + 0.05) - off, _v3(at + d0 * ri0, y + 0.05) - off, _v3(at + d1 * ri1, y + 0.05) - off, Vector3.UP, Color(0.88, 0.86, 0.83))
		two.call(_v3(at + d0 * ri0, y + 0.04), _v3(at + d1 * ri1, y + 0.04), _v3(at + d1 * R1, y + 0.04), _v3(at + d0 * R0, y + 0.04), Vector3.UP, back)
		if code == Meets.MINE or code == Meets.THEIRS:            # KA3: as high as what lies there (a wall down to it, or the dark sheet behind the other's wall)
			var o0 := at + d0 * (R0 + 0.3)
			var o1 := at + d1 * (R1 + 0.3)
			var h0 := met.y_of(kinds[3][k], o0) + 0.05
			var h1 := met.y_of(kinds[3][k], o1) + 0.05
			g0 = minf(g0, h0) if code == Meets.MINE else h0 - 0.1
			g1 = minf(g1, h1) if code == Meets.MINE else h1 - 0.1
		var drop := y - minf(g0, g1)
		var rise := maxf(g0, g1) - y
		rim_pt.append(at + d0 * R0)
		rim_g.append(g0)
		var fi := PadFronts.which(fronts, (a0 + a1) * 0.5)
		if fi >= 0 and rise > 0.05:                              # KA7: a house stands here: the paving runs up to it and a little under it, and there is no wall
			rim_kind.append(3)
			var from: float = a0
			while from < a1 - 0.0005:
				var to := minf(a1, from + TAU / PadFronts.ROUND)
				var e0 := Vector2.from_angle(from)
				var e1 := Vector2.from_angle(to)
				var t0 := maxf(PadFronts.far(fronts[fi], from) + float(C.fronts.paved_under), R0 - 0.2)
				var t1 := maxf(PadFronts.far(fronts[fi], to) + float(C.fronts.paved_under), R1 - 0.2)
				var s0 := Towns.rim(at, from) - 0.25
				var s1 := Towns.rim(at, to) - 0.25
				var bits := 1
				if maxf(PadFronts.rise(fronts[fi], from), PadFronts.rise(fronts[fi], to)) > 0.0:
					bits = ceili(maxf(t0 - s0, t1 - s1) / 0.25)            # (where it runs up to the hill: small pieces)
				for b in bits:
					var p0 := at + e0 * lerpf(s0, t0, float(b) / bits)
					var p1 := at + e1 * lerpf(s1, t1, float(b) / bits)
					var q0 := at + e0 * lerpf(s0, t0, float(b + 1) / bits)
					var q1 := at + e1 * lerpf(s1, t1, float(b + 1) / bits)
					var y_of := func(p: Vector2) -> Vector3: return _v3(p, front_y(at, y, fronts[fi], p) + 0.05) - off
					pm.quad("piazza", y_of.call(q1), y_of.call(q0), y_of.call(p0), y_of.call(p1), Vector3.UP, Color(0.88, 0.86, 0.83))
				from = to
			if absf(angle_difference(a0, float(fronts[fi].a0))) < 0.001 and float(fronts[fi].run0) == 0.0:
				legs[k] = PadFronts.into(at, fronts[fi], a0, 1.0)
			if absf(angle_difference(a1, float(fronts[fi].a1))) < 0.001 and float(fronts[fi].run1) == 0.0:
				legs[(k + 1) % (turns.size() - 1)] = PadFronts.into(at, fronts[fi], a1, -1.0)
		elif code == Meets.OPEN or code == Meets.HEAD:              # KA3: something to walk on goes on from here: nothing stands across it
			rim_kind.append(5)
			if drop > 0.05:
				two.call(_v3(at + d0 * R0, g0 - 0.4), _v3(at + d1 * R1, g1 - 0.4), _v3(at + d1 * R1, y + 0.02), _v3(at + d0 * R0, y + 0.02), Vector3(dm.x, 0, dm.y), back)
		elif code == Meets.THEIRS:                                # KA3: the wall of what lies higher stands there: a dark sheet behind it, so that no gap shows
			rim_kind.append(5)
			two.call(_v3(at + d0 * R0, y), _v3(at + d1 * R1, y), _v3(at + d1 * R1, g1), _v3(at + d0 * R0, g0), Vector3(-dm.x, 0, -dm.y), back)
		elif code == Meets.MINE or drop > rise and Levelling.wants_wall(drop):          # the land falls away: a wall down to it (issue 1: only where it falls, not where it rises)
			rim_kind.append(1)
			two.call(_v3(at + d0 * R0, g0 - 0.4), _v3(at + d1 * R1, g1 - 0.4), _v3(at + d1 * R1, y + 0.05), _v3(at + d0 * R0, y + 0.05), Vector3(dm.x, 0, dm.y), back)
		elif Levelling.wants_wall(rise):                        # cut into the hill: a wall up to the land
			rim_kind.append(2)
			rise_walls[k] = true
			var t := float(C.wall_thick)
			two.call(_v3(at + d0 * R0, y), _v3(at + d1 * R1, y), _v3(at + d1 * R1, g1 + 0.12), _v3(at + d0 * R0, g0 + 0.12), Vector3(-dm.x, 0, -dm.y), back)
			two.call(_v3(at + d0 * R0, g0 + 0.12), _v3(at + d1 * R1, g1 + 0.12), _v3(at + d1 * (R1 + t), g1 + 0.12), _v3(at + d0 * (R0 + t), g0 + 0.12), Vector3.UP, back)
			var b0 := at + d0 * (R0 + t + 1.6)                      # a stony bank behind the wall covers the edge of the cut
			var b1 := at + d1 * (R1 + t + 1.6)
			two.call(_v3(at + d0 * (R0 + t), g0 + 0.12), _v3(at + d1 * (R1 + t), g1 + 0.12), _v3(b1, land_.call(b1) - 0.05), _v3(b0, land_.call(b0) - 0.05), Vector3.UP, Color(0.72, 0.69, 0.64))
		else:                                                    # nearly level: an apron melts into the ground
			rim_kind.append(0)
			var far0 := _skirt(met, me, at + d0 * R0, d0)            # KA3: never on to a lane or a quay
			var far1 := _skirt(met, me, at + d1 * R1, d1)
			if minf(far0, far1) > 0.15:
				var e0: float = land_.call(Vector2(at.x + d0.x * (R0 + far0), at.y + d0.y * (R0 + far0))) - 0.03
				var e1: float = land_.call(Vector2(at.x + d1.x * (R1 + far1), at.y + d1.y * (R1 + far1))) - 0.03
				two.call(_v3(at + d0 * R0, y + 0.05), _v3(at + d1 * R1, y + 0.05), _v3(at + d1 * (R1 + far1), e1), _v3(at + d0 * (R0 + far0), e0), Vector3.UP, Color(0.8, 0.77, 0.72))
	var flights := []                                          # v1.165: down where a lane arrives at a corner, if the drop there wants steps; else down the steepest side
	for st in pad_stairs(s):                                   # (G1: one list of them, so that people walk on what is drawn)
		flights.append([st[2], st[3], st[4]])                    # [the top, the way down, how many steps (PL2)]
	for fl in flights:
		var top: Vector2 = fl[0]
		var out: Vector2 = fl[1]
		var side := Vector2(-out.y, out.x) * float(C.step_width) * 0.5
		for i in range(1, int(fl[2]) + 1):
			var ty := y + 0.05 - i * float(C.step_rise)
			var f0 := top + out * ((i - 1) * float(C.step_tread))
			var f1 := top + out * (i * float(C.step_tread))
			two.call(_v3(f0 - side, ty + float(C.step_rise)), _v3(f0 + side, ty + float(C.step_rise)), _v3(f0 + side, ty), _v3(f0 - side, ty), Vector3(out.x, 0, out.y), back)
			# PL2: a cobbled tread behind the row of block stones
			pm.quad("tread", _v3(f1 - side, ty) - off, _v3(f1 + side, ty) - off, _v3(f0 + side, ty) - off, _v3(f0 - side, ty) - off, Vector3.UP, Color(0.9, 0.88, 0.85))
			pm.quad("tread", _v3(f0 - side, ty) - off, _v3(f0 + side, ty) - off, _v3(f1 + side, ty) - off, _v3(f1 - side, ty) - off, Vector3.UP, Color(0.9, 0.88, 0.85))
			var gy := quays().land_y(f1)
			for sd in [-1.0, 1.0]:                                # cheeks, so the flight is solid from the side
				two.call(_v3(f0 + side * sd, gy - 0.4), _v3(f1 + side * sd, gy - 0.4), _v3(f1 + side * sd, ty), _v3(f0 + side * sd, ty + float(C.step_rise)), Vector3(side.x * sd, 0, side.y * sd).normalized(), back)
		for k in 8:                                                # KA3: where the edge runs aslant or bends before the first step: paved up to it (there was a hole at one side)
			var w := [side * (k / 4.0 - 1.0), side * ((k + 1) / 4.0 - 1.0)].map(func(sd: Vector2) -> Array: return [top + sd, _back_to(rim_pt, top + sd, out)])
			if w[0][1] != w[0][0] or w[1][1] != w[1][0]:
				pm.quad("piazza", _v3(w[0][0], y + 0.045) - off, _v3(w[1][0], y + 0.045) - off, _v3(w[1][1], y + 0.045) - off, _v3(w[0][1], y + 0.045) - off, Vector3.UP, Color(0.88, 0.86, 0.83))
				pm.quad("piazza", _v3(w[0][1], y + 0.045) - off, _v3(w[1][1], y + 0.045) - off, _v3(w[1][0], y + 0.045) - off, _v3(w[0][0], y + 0.045) - off, Vector3.UP, Color(0.88, 0.86, 0.83))
		if not pad_flights.has(services.find(s)):
			pad_flights[services.find(s)] = {"out": out, "count": int(fl[2]), "y": y + 0.05, "r": (top - at).dot(out), "top": top}
	var ends := []                                             # KA7: both ends of every such house front: [the corner of the rim, the spot in the house, does the front end here]
	for f in fronts:
		for k in turns.size() - 1:
			if absf(angle_difference(turns[k], float(f.a0))) < 0.001:
				ends.append([k, PadFronts.into(at, f, turns[k], 1.0), false])
			elif absf(angle_difference(turns[k], float(f.a1))) < 0.001:
				ends.append([k, PadFronts.into(at, f, turns[k], -1.0), true])
	if await _breath() or not await _pad_stones(s, root, off, rim_pt, rim_g, rim_kind, flights, legs, ends, met.blocks(me) if me >= 0 else []) or await _breath():
		return false
	for r in ramps().on_ground(s):                              # R2: the flights the player made into ramps down to the ground
		var node := Node3D.new()
		node.name = "GroundRamp"
		node.position = -off
		root.add_child(node)
		RampStone.draw(node, r, ramps().land_at, StoneWall.tint(Origins.colour(Origins.of_island(isle_name(at)))),
			_floor_mat(int(Quay.cfg.look.paving_level), true, str(LaneStone.cfg.paving), false, {"at": at}))
	return true


## KA3: the levelled piazza's edge with a corner wherever something else begins: [the directions, one code for each piece, how far out the edge is in each direction,
## the other surface of each piece].
func _rim_kinds(met: Meets, me: int, at: Vector2, turns: PackedFloat32Array) -> Array:
	var margin := float(Levelling.cfg.margin)
	var out := [PackedFloat32Array(), PackedInt32Array(), PackedFloat32Array(), PackedInt32Array()]
	var line := PackedVector2Array()
	for k in turns.size() - 1:
		line.append(at + Vector2.from_angle(turns[k]) * (Towns.rim(at, turns[k]) + margin))
	var C := met.cut(me, line, true) if me >= 0 else [line, PackedInt32Array(), PackedInt32Array()]
	if me < 0:                                                 # (not a floor of the town yet)
		C[1].resize(line.size())
		C[2].resize(line.size())
	var n := (C[0] as PackedVector2Array).size()
	var a := turns[0]
	for k in n:
		var p: Vector2 = (C[0][k] as Vector2) - at
		if k > 0:
			a += angle_difference(a, p.angle())
		out[0].append(a)
		out[1].append(C[1][k])
		out[2].append(p.length())
		out[3].append(C[2][k])
	out[0].append(turns[0] + TAU)
	out[2].append(out[2][0])
	for k in turns.size() - 1:                                 # (the corners that were asked for keep their exact directions)
		var i := (C[0] as PackedVector2Array).find(line[k])
		if i >= 0:
			out[0][i] = turns[k]
	return out


## KA3: how far the last of a piazza's paving may run out over the ground, up to 1.4 m: to where a lane, quay or steps begin.
func _skirt(met: Meets, me: int, p: Vector2, out: Vector2) -> float:
	for far: float in [0.3, 0.6, 0.9, 1.2, 1.5]:
		if not met.at(p + out * far, me).is_empty():
			return far - 0.3
	return 1.4


## KA7: the directions the levelled piazza's edge is cut at: 48 all round, and one at each end of a house that holds the hill back.
func pad_turns(segs: int, fronts: Array) -> PackedFloat32Array:
	var ends := []
	for f in fronts:
		if float(f.a1) - float(f.a0) < TAU - 0.001:
			ends.append_array([fposmod(float(f.a0), TAU), fposmod(float(f.a1), TAU)])
	var out := []
	for k in segs:
		var a := TAU * k / segs
		if not ends.any(func(e): return absf(angle_difference(e, a)) < 0.012):
			out.append(a)
	out.append_array(ends)
	out.sort()
	out.append(out[0] + TAU)
	return PackedFloat32Array(out)


## KA3: from a spot at the head of a flight back against its way to where the piazza's paving begins, and a little way under it (at most 1.2 m: else the spot itself).
func _back_to(rim: PackedVector2Array, p: Vector2, out: Vector2) -> Vector2:
	if Geometry2D.is_point_in_polygon(p, rim):
		return p - out * 0.35
	for i in rim.size():
		var x = Geometry2D.segment_intersects_segment(p, p - out * 1.2, rim[i], rim[(i + 1) % rim.size()])
		if x != null:
			return x - out * 0.35
	return p


## PL1: the levelled piazza's walls and kerb as separate stones (scripts/stone_wall.gd): a wall down to the
## land where it falls away, a wall up to the cut hill, and a row of cap stones right round the rim.
## rim_pt = the rim's corners in order, rim_g = the ground outside each, rim_kind = what stands on the
## stretch from each corner to the next (0 apron, 1 wall down, 2 wall up, 3 a house, 4 a narrow gap between two, 5 nothing: KA3); blocks = the corners of its openings (Meets.blocks); flights = [[top, out] ...].
## legs = a corner where a stretch before a house begins or ends -> the spot in the house that the wall runs into; ends = the same for both ends of every house front there (KA7).
func _pad_stones(s: Dictionary, root: Node3D, off: Vector3, rim_pt: PackedVector2Array, rim_g: PackedFloat32Array, rim_kind: PackedInt32Array, flights: Array, legs := {}, ends := [], blocks := []) -> bool:
	var C: Dictionary = Levelling.cfg
	var at: Vector2 = s.at
	var y := float(s.pad_y)
	var n := rim_pt.size()
	var sw := StoneWall.new(hash([snappedf(at.x, 0.01), snappedf(at.y, 0.01)]))
	var land_ := _land_before(at, Levelling.radius(at))
	var foot: LaneStone.Foot = null
	if StoneRun.on("stone"):                                    # S2: rows at the heights the lanes' walls use too, and dirt at the foot
		sw.datum = y + 0.05
		foot = LaneStone.Foot.new(land_)
	var tint := StoneWall.tint(Origins.colour(Origins.of_island(isle_name(at))))
	sw.by_place = true                                        # KA3
	var across := []                                            # KA7: at a narrow gap between two houses: one level wall straight across it
	#                                                             (over so short a way the hill's slope stood the one cap stone on end)
	rim_kind = rim_kind.duplicate()
	for from in ends:
		if not from[2]:
			continue
		var gap := []
		var e: int = from[0]
		var to := []
		while to.is_empty() and gap.size() < n:
			gap.append(e)
			e = (e + 1) % n
			for x in ends:
				if x[0] == e:
					to = x
		var kinds := gap.map(func(i: int) -> int: return rim_kind[i])
		if to.is_empty() or not kinds.has(2) or kinds.has(1) or (from[1] as Vector2).distance_to(to[1]) > float(C.fronts.gap):
			continue
		var up := y + 0.3                                        # (as high as the hill anywhere behind it: else one looks over it into where the hill is cut away)
		for i in gap:
			rim_kind[i] = 4
			up = maxf(up, rim_g[i])
		across.append([PackedVector2Array([from[1], to[1]]), up + 0.12])
	var runs := func(want: Callable) -> Array:                  # the stretches of the rim that `want`, each as a list of corner numbers
		var out := []
		var start := -1
		for k in n:
			if not want.call(rim_kind[k]):
				start = k
				break
		if start < 0:
			var all := []
			for k in n + 1:
				all.append(k % n)
			return [all]
		var cur := []
		for j in n:
			var k := (start + 1 + j) % n
			if want.call(rim_kind[k]):
				if cur.is_empty():
					cur.append(k)
				cur.append((k + 1) % n)
			elif not cur.is_empty():
				out.append(cur)
				cur = []
		if not cur.is_empty():
			out.append(cur)
		return out
	for run in runs.call(func(kd: int) -> bool: return kd == 1):     # walls down to the land
		var line := PackedVector2Array()
		var bot := PackedFloat32Array()
		var top := PackedFloat32Array()
		for k in run:
			line.append(rim_pt[k])
			bot.append(rim_g[k] - 0.4)
			top.append(y + 0.05)
		sw.wall(line, bot, top, 1.0, tint, false)
		if foot != null:
			foot.along(line, 1.0)
	if foot == null:                      # PL4: a few loose stones at the wall's foot
		var LS: Dictionary = StoneWall.cfg.wear.loose
		var lrng := RandomNumberGenerator.new()
		lrng.seed = hash([snappedf(at.x, 0.01), snappedf(at.y, 0.01), 43])
		var li := 0
		for k in n:
			if rim_kind[k] != 1:
				continue
			var a: Vector2 = rim_pt[k]
			var b: Vector2 = rim_pt[(k + 1) % n]
			var want := a.distance_to(b) * float(LS.wall_per_m)
			var cnt := int(want) + (1 if lrng.randf() < want - int(want) else 0)
			for c in cnt:
				var p := a.lerp(b, lrng.randf())
				p += (p - at).normalized() * lrng.randf_range(0.25, float(LS.wall_out))
				var size := lrng.randf_range(float(LS.size[0]), float(LS.size[1]))
				li += 1
				if absf(height_raw(p.x, p.y) - rim_g[k]) < 0.6:
					sw.loose(Vector3(p.x, height_raw(p.x, p.y), p.y), size, tint, li)
	if await _breath():
		return false
	for run in runs.call(func(kd: int) -> bool: return kd < 2):     # the kerb: cap stones wherever no wall stands up
		var line := PackedVector2Array()
		var top := PackedFloat32Array()
		for k in run:
			line.append(rim_pt[k])
			top.append(y + 0.05)
		sw.caps(line, top, 1.0, tint)
	for b in blocks:                                          # KA3: a block at each corner of an opening
		var top := y + 0.05
		for k in n:                                              # (as high as a wall up to the hill that ends on it)
			if rim_pt[k].distance_to(b[0]) < 0.12 and (rim_kind[k] == 2 or rim_kind[(k + n - 1) % n] == 2):
				top = maxf(top, rim_g[k] + 0.12)
		MeetStone.block(sw, b[0], b[2], minf(land_.call((b[0] as Vector2) + (b[3] as Vector2) * 0.3), y), top, tint, (b[2] as Vector2) * (-0.08 if top > y + 0.1 else 0.0))      # (beside steps that go up it stands a little into them: else a slit)
	for run in runs.call(func(kd: int) -> bool: return kd == 2):     # walls up to the cut hill, facing the piazza
		var line := PackedVector2Array()
		var bot := PackedFloat32Array()
		var top := PackedFloat32Array()
		for k in run:
			line.append(rim_pt[k])
			bot.append(y)
			top.append(rim_g[k] + 0.12)
		if legs.has(run[0]):
			line.insert(0, legs[run[0]])
			bot.insert(0, y)
			top.insert(0, top[0])
		if legs.has(run[-1]):
			line.append(legs[run[-1]])
			bot.append(y)
			top.append(top[-1])
		sw.wall(line, bot, top, -1.0, tint, true, float(C.wall_thick) + 0.12, Callable(), 0.4)
	for g in across:
		sw.wall(g[0], PackedFloat32Array([y, y]), PackedFloat32Array([g[1], g[1]]), -1.0, tint, true, float(C.wall_thick) + 0.12, Callable(), 0.4)
	if await _breath():
		return false
	# PL2: the flights: a row of block stones along each step's front edge, and stone sides
	var rise := float(C.step_rise)
	var tread := float(C.step_tread)
	for fi in flights.size():
		var ftop: Vector2 = flights[fi][0]
		var fout: Vector2 = flights[fi][1]
		var steps := int(flights[fi][2]) if (flights[fi] as Array).size() > 2 else 0
		FlightStone.stones(sw, ftop, fout, steps, y + 0.05, rise, tread, float(C.step_width) * 0.5, tint, fi * 100, land_, rim_pt)   # (N5: the same for those the player places on a road or a terrace)
	if foot != null:
		foot.commit(root, sw, tint, off)
	if await _breath():
		return false
	sw.commit(root, off)
	return true


## Issue 1 (--cutcheck): every cell of ground cut away round a levelled piazza must be covered:
## inside the kerb by the paving, outside it by a wall up to the hill (and its bank) within a metre.
## Returns [cut cells looked at, cells with nothing over them, a few of them as text].
func cut_check() -> Array:
	var mr := maps_rect()
	var cells_x := int(mr.size.x / CUT_CELL)
	var cells_z := int(mr.size.y / CUT_CELL)
	var seen := 0
	var bad := 0
	var where := []
	for i in services.size():
		var s: Dictionary = services[i]
		if not (Towns.has_piazza(str(s.kind)) and s.has("pad_y")):
			continue
		var at: Vector2 = s.at
		var W: Dictionary = pad_walls.get(i, {})
		var R := float(W.get("R", Levelling.radius(at)))
		var reach := R + float(Levelling.cfg.wall_thick) + 1.6 + 1.0
		var m0 := map_spot(at)
		var sh: Vector2 = m0 - at
		for iz in range(maxi(0, int((m0.y - reach - 4.0 - mr.position.y) / CUT_CELL)), mini(cells_z, int((m0.y + reach + 4.0 - mr.position.y) / CUT_CELL) + 1)):
			for ix in range(maxi(0, int((m0.x - reach - 4.0 - mr.position.x) / CUT_CELL)), mini(cells_x, int((m0.x + reach + 4.0 - mr.position.x) / CUT_CELL) + 1)):
				if cut[iz * cells_x + ix] == 0 or dug[iz * cells_x + ix] != 0:
					continue
				var w := Vector2((ix + 0.5) * CUT_CELL + mr.position.x, (iz + 0.5) * CUT_CELL + mr.position.y) - sh
				var d := w.distance_to(at)
				if d > R + 4.0:
					continue
				seen += 1
				var ang := fposmod(atan2(w.y - at.y, w.x - at.x), TAU)
				var turns: PackedFloat32Array = W.get("turns", PackedFloat32Array([0.0, TAU]))
				var k := maxi(0, turns.bsearch(ang if ang >= turns[0] else ang + TAU, false) - 1)
				var fs: Array = W.get("fronts", [])                      # KA7: under the paving before a house, and under the house
				var hi := PadFronts.which(fs, ang)
				if hi >= 0 and d <= PadFronts.far(fs[hi], ang) + float(Levelling.cfg.fronts.cut_under) + 0.3:
					continue
				var walled := (W.get("rise", {}) as Dictionary).has(k)
				R = Towns.rim(at, ang) + float(Levelling.cfg.margin)    # follow-on B
				reach = R + float(Levelling.cfg.wall_thick) + 1.6 + 1.0
				if d <= R - 1.0:
					continue                                       # under the paving, away from the rim
				if d <= R - 0.05 and (walled or not Levelling.wants_wall(height_raw(w.x, w.y) - float(s.pad_y))):
					continue                                       # by the rim: fine if the hill there is low, or walled
				if d > R - 0.05 and walled and d <= reach:
					continue
				bad += 1
				if where.size() < 6:
					where.append("%.1f,%.1f (%.1f m from the well, R %.1f)" % [w.x, w.y, d, R])
	return [seen, bad, where]


## KA3: nor where it stands over a lane, which lies lower than the hill beside it where it comes down to a piazza, a quay or another lane.
var _lane_cells := {}                      # a lane as it lies -> the squares of ground it takes


func _cut_lanes(me: int) -> bool:               # (O4: false = given up half-way: the town has changed again)
	if not hill:
		return true
	Meets.ready()
	var mr := maps_rect()
	var cells_x := int(mr.size.x / CUT_CELL)
	var cells_z := int(mr.size.y / CUT_CELL)
	var kept := {}
	for li in mini(plots.lines.size(), lane_ys.size()):
		var L: Dictionary = plots.lines[li]
		var pts: PackedVector2Array = L.pts
		var ys: PackedFloat32Array = lane_ys[li]
		var tilt: PackedFloat32Array = lane_tilt.get(li, PackedFloat32Array())
		var key := hash([pts, ys, tilt, L.nrm, mr, walls_near, Levelling.pads, Levelling.stands_by(pts)])
		if _lane_cells.has(key):
			kept[key] = _lane_cells[key]
		else:
			var took := {}
			var cart := bool(L.get("cart", false))
			var d0 := pts[1] - pts[0] if pts.size() > 1 else Vector2.ZERO
			var d1 := pts[-1] - pts[-2] if pts.size() > 1 else Vector2.ZERO
			for i in pts.size() - 1:
				if pace.over() and await pace.gone("cut", me):
					return false
				var ab := pts[i + 1] - pts[i]
				var steps_ := not cart and absf(ys[i + 1] - ys[i]) > STEP_GRADE * maxf(ab.length(), 0.01)
				var in_ := plots.half_w - (0.05 if steps_ else float(Meets.cfg.cut_in))
				if not steps_ and _pad_floor(L, ys, i):                # (nor where a piazza's own floor lies in its place: past that there is nothing but the hill)
					continue
				var sh := map_spot(pts[i]) - pts[i]
				if is_inf(sh.x) or ab.length_squared() < 0.0001:
					continue
				var near0: bool = pts[i].distance_to(pts[0]) < plots.half_w and not L.closed
				var near1: bool = pts[i + 1].distance_to(pts[-1]) < plots.half_w and not L.closed
				var box := Rect2(pts[i], Vector2.ZERO).expand(pts[i + 1]).grow(plots.half_w)
				box.position += sh - mr.position
				for iz in range(maxi(0, int(box.position.y / CUT_CELL)), mini(cells_z, int(box.end.y / CUT_CELL) + 1)):
					for ix in range(maxi(0, int(box.position.x / CUT_CELL)), mini(cells_x, int(box.end.x / CUT_CELL) + 1)):
						var c := iz * cells_x + ix
						if took.has(c):
							continue
						var w := Vector2((ix + 0.5) * CUT_CELL + mr.position.x, (iz + 0.5) * CUT_CELL + mr.position.y) - sh
						var u := clampf((w - pts[i]).dot(ab) / ab.length_squared(), 0.0, 1.0)
						if w.distance_to(pts[i] + ab * u) > in_ or (near0 and (w - pts[0]).dot(d0) < 0.0) or (near1 and (w - pts[-1]).dot(d1) > 0.0):
							continue                                 # (nor past the lane's ends: there is no floor there)
						var y := lerpf(ys[i], ys[i + 1], u)
						if not tilt.is_empty():
							y += (w - pts[i]).dot(L.nrm[i]) * lerpf(tilt[i], tilt[i + 1], u)
						if height_raw(w.x, w.y) > y - 0.03:
							took[c] = y - (absf(ys[i + 1] - ys[i]) * 0.5 if steps_ else 0.0)
			kept[key] = PackedInt32Array(took.keys())
			_lane_cells[key] = kept[key]
			cut_faces.say(key, kept[key], took.values(), cells_x)
		cut_faces.has(key)
		for c in kept[key]:
			_cutting[c] = 255
	_lane_cells = kept
	return await banks.cut(_cutting, cut_faces, me)                      # and beside them, where a bank of earth goes up to the hill (scripts/steps_bank.gd)


## L1: the hill is not drawn where it stands above a levelled piazza (the cut on the uphill side).
var _left := PackedInt32Array()            # KA3: single squares left over between two cuts (see _cut_pads)
var _left_key := 0
var _stood := {}                           # O4: house -> its outline and floor as it stood when the houses were last drawn
var _cut_still := 0                        # `cut` as it is without what is laid of the quays still being built (W1): the plants and the trodden ground go by that


func _cut_pads(me: int) -> bool:
	var still := 0
	cut_faces.begin()
	for isle in _uphill_of:                                     # O1: a yard dug into the hill closes its own cut too: where another cut ran into it, slits a hand wide stayed open beside the house's foot
		for Y: Array in _uphill_of[isle].said:
			var k := hash(Y)
			if not cut_faces.has(k):
				cut_faces.say(k, Y[0], Y[1], int(maps_rect().size.x / CUT_CELL))
	if not await _cut_lanes(me):
		return false
	if Levelling.pads.is_empty():
		_left = PackedInt32Array()
		_left_key = 0
		_cut_still = 0
		return true
	var mr := maps_rect()
	var cells_x := int(mr.size.x / CUT_CELL)
	var cells_z := int(mr.size.y / CUT_CELL)
	var kept := {}                                             # v1.274: the squares each piazza takes, worked out once for its shape
	for p in pads_still() + Levelling.stands + gaps().round.pads() + Levelling.pads.filter(func(q): return q.has("begun")):      # (N26: and for a building's terrace)
		if p.has("begun") and still == 0:
			still = hash(_cutting)
		var at: Vector2 = p.at
		var m0 := map_spot(at)
		if is_inf(m0.x):
			continue
		var fronts := []                                           # KA7: and up to the houses that hold the hill back, and a little under them
		for sv in services:
			if sv.has("pad_y") and (sv.at as Vector2) == at:
				fronts = pad_fronts(sv, SOON)
		var pkey := hash([p, mr, m0, fronts])
		if _pad_cells.has(pkey):
			kept[pkey] = _pad_cells[pkey]
			cut_faces.has(pkey)
			for c in _pad_cells[pkey]:
				_cutting[c] = 255
			continue
		var cells := PackedInt32Array()
		var sh: Vector2 = m0 - at
		var back := float(p.get("back", -0.05))                    # D3: behind a quay's back wall a little beyond its edge, else the ground hangs over the stones here and there
		var r := float(p.r) + back if p.has("back") else float(p.r) - 0.05
		if not p.has("back"):                                      # KA3: so too behind a piazza's wall up to the hill
			back = float(Meets.cfg.cut_behind)
			r = float(p.r) + back
		var box := Rect2(m0 - Vector2(r, r), Vector2(r, r) * 2.0)
		if p.has("poly"):                                          # (D3: no need to look further than its outline)
			var own := Rect2(p.poly[0], Vector2.ZERO)
			for q in p.poly:
				own = own.expand(q)
			own = own.grow(maxf(back, 0.0) + CUT_CELL)
			own.position += sh
			box = box.intersection(own)
		for iz in range(maxi(0, int((box.position.y - mr.position.y) / CUT_CELL)), mini(cells_z, int((box.end.y - mr.position.y) / CUT_CELL) + 1)):
			if pace.over() and await pace.gone("cut", me):
				return false
			for ix in range(maxi(0, int((box.position.x - mr.position.x) / CUT_CELL)), mini(cells_x, int((box.end.x - mr.position.x) / CUT_CELL) + 1)):
				var w := Vector2((ix + 0.5) * CUT_CELL + mr.position.x, (iz + 0.5) * CUT_CELL + mr.position.y) - sh
				var inside := w.distance_to(at) <= r
				if inside and not p.has("poly"):
					inside = w.distance_to(at) <= float(p.r) - 0.05 or height_raw(w.x, w.y) > float(p.y) + 0.2
				if inside and p.has("poly"):                        # follow-on B: its own outline
					var off := PiazzaShape.edge_dist(p.poly, w)
					inside = off <= -0.05 or (off <= back and height_raw(w.x, w.y) > float(p.y) + 0.2)
				if inside and height_raw(w.x, w.y) > float(p.y) - float(p.get("cut", 0.02)):
					_cutting[iz * cells_x + ix] = 255
					cells.append(iz * cells_x + ix)
		var homes := []
		if not fronts.is_empty():
			for h in plots.houses:
				if not h.has("cottage") and (h.c as Vector2).distance_to(at) < float(p.r) + 16.0:
					homes.append(PackedVector2Array(h.poly))
		var under := float(Levelling.cfg.fronts.cut_under)
		var most := 0.0
		for f in fronts:
			for t in (f.t as PackedFloat32Array):
				most = maxf(most, t + under)
		for iz in range(maxi(0, int((m0.y - most - mr.position.y) / CUT_CELL)), mini(cells_z, int((m0.y + most - mr.position.y) / CUT_CELL) + 1) if most > 0.0 else 0):
			if pace.over() and await pace.gone("cut", me):
				return false
			for ix in range(maxi(0, int((m0.x - most - mr.position.x) / CUT_CELL)), mini(cells_x, int((m0.x + most - mr.position.x) / CUT_CELL) + 1)):
				var w := Vector2((ix + 0.5) * CUT_CELL + mr.position.x, (iz + 0.5) * CUT_CELL + mr.position.y) - sh
				var a := (w - at).angle()
				var d := w.distance_to(at)
				if _cutting[iz * cells_x + ix] != 0 or d > most or d < Towns.rim(at, a) + float(Levelling.cfg.margin) - 0.4 or height_raw(w.x, w.y) <= float(p.y) - 0.02:
					continue
				var i := PadFronts.which(fronts, a)
				if i < 0:
					continue
				var t := PadFronts.far(fronts[i], a)
				if d > t + under or (d > t + 0.1 and not homes.any(func(q): return Geometry2D.is_point_in_polygon(w, q))):
					continue                                         # (behind the front only under the house itself: beside it there would be a hole)
				_cutting[iz * cells_x + ix] = 255
				cells.append(iz * cells_x + ix)
		kept[pkey] = cells
		_pad_cells[pkey] = cells
		if not p.has("begun"):                                     # (a quay being laid shows its own bare bank)
			cut_faces.say(pkey, cells, float(p.y), cells_x)
	_pad_cells = kept
	# KA3: a square left over on the line between a lane and a paving would stand up as a clod in the middle of the floor
	var key := hash([_pad_cells.keys(), _lane_cells.keys()])
	if key != _left_key:
		_left_key = key
		_left = PackedInt32Array()
		for k in _pad_cells:
			for c in _pad_cells[k]:
				for d: int in [1, -1, cells_x, -cells_x, cells_x + 1, cells_x - 1, -cells_x + 1, -cells_x - 1]:
					if c + d * 2 >= 0 and c + d * 2 < _cutting.size() and _cutting[c + d] == 0 and _cutting[c + d * 2] != 0:
						_left.append(c + d)
	for c in _left:
		_cutting[c] = 255
	_cut_still = still
	return true


## PL4: a few small loose stones along the ragged edge of a piazza that lies on the ground.
func _edge_stones(s: Dictionary, root: Node3D, r_out: float, skm: float) -> void:
	var L: Dictionary = StoneWall.cfg.wear.loose
	var at: Vector2 = s.at
	var seed_ := hash([snappedf(at.x, 0.01), snappedf(at.y, 0.01), 41])
	var sw := StoneWall.new(seed_)
	var tint := StoneWall.tint(Origins.colour(Origins.of_island(isle_name(at))))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var gates := piazza_gates(s)
	var shaped := not Towns.shape_of(at).is_empty()
	for i in int(TAU * r_out * float(L.edge_per_m)):
		var a := rng.randf() * TAU
		var rr := Towns.rim(at, a) if shaped else r_out
		var p := at + Vector2(cos(a), sin(a)) * (rr + rng.randf_range(0.0, skm + 0.3))
		var size := rng.randf_range(float(L.size[0]), float(L.size[1]))
		var near := false
		for g in gates:
			if (g as Vector2).distance_to(p) < float(L.gap):
				near = true
		if not near:
			sw.loose(Vector3(p.x, height(p.x, p.y) if hill else 0.0, p.y), size, tint, i)
	sw.commit(root, root.position)


## A town's well at its look, and the piazza laid on the ground round it (W1).
## False: it was given up in the middle, and `root` is gone. (Out of sight until it is done.)
func _draw_well(root: Node3D, s: Dictionary, lvl: int, with_well := true) -> bool:
	root.visible = false
	var L: Dictionary = Towns.cfg.levels[lvl - 1]
	var todo: Array = []
	if with_well:
		var scn: PackedScene = load(L.model)
		var inst := scn.instantiate()
		root.add_child(inst)
		todo = [inst]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children())
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var mi := n as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(i)
				if m and m.resource_name.begins_with("Paving_"):
					mi.set_surface_override_material(i, _well_floor_mat(lvl, s))
	# the piazza: rings from under the apron out to the rim, lying on the ground
	var pm := MeshBuilder.new()
	var r_out := Towns.radius_at(s.at)
	var r_in := 2.6 if with_well else 0.05                     # B1: a piazzetta is paved right across
	var rings := 8
	var segs := 64
	var at: Vector2 = s.at
	var padded: bool = s.has("pad_y") and hill
	StoneWall.ready()
	# PL4: dirt and weeds at the edge, and a ragged strip past it
	var W: Dictionary = StoneWall.cfg.wear
	var em := float(W.edge_m)
	var skm := 0.0 if padded else float(W.skirt_m)          # a levelled piazza ends at its kerb
	var seen := {}                                            # V3: each point is asked for by up to four squares
	var wp := func(k: int, j: int) -> Array:                # a point of the floor, and [how near the edge, how far across the strip]
		var nr := j * segs + k % segs
		if seen.has(nr):
			return seen[nr]
		var a := TAU * (k % segs) / segs
		var rr := Towns.rim(at, a) if not Towns.shape_of(at).is_empty() else r_out
		var r := lerpf(r_in, maxf(r_in, rr - em), float(mini(j, rings)) / rings)
		var uv := Vector2(minf(0.0, r - maxf(r_in, rr - em)), 0.0)      # LOOK3: how far in from the edge band (the old look reads less than nothing as nothing)
		if j == rings + 1:
			r = maxf(r_in, rr - em * 0.45)
			uv = Vector2(0.55, 0.0)
		elif j == rings + 2:
			r = rr
			uv = Vector2(1.0, 0.0)
		elif j == rings + 3:
			r = rr + skm
			uv = Vector2(1.0, 1.0)
		var p := at + Vector2(cos(a), sin(a)) * r
		var lift := 0.0 if j == 0 else (0.02 if j == rings + 3 else 0.065)
		seen[nr] = [Vector3(p.x, (height(p.x, p.y) if hill else 0.0) + lift, p.y) - root.position, uv]
		return seen[nr]
	for j in rings + (3 if skm > 0.0 else 2):
		for k in segs:
			var q1: Array = wp.call(k, j + 1)
			var q2: Array = wp.call(k + 1, j + 1)
			var q3: Array = wp.call(k + 1, j)
			var q4: Array = wp.call(k, j)
			pm.quad("piazza", q1[0], q2[0], q3[0], q4[0], Vector3.UP, Color.WHITE, [q1[1], q2[1], q3[1], q4[1]])
	if skm > 0.0:
		_edge_stones(s, root, r_out, skm)
	if await _breath():
		root.queue_free()
		return false
	if s.has("pad_y") and hill:
		if not piazza_model(s).is_empty():
			_draw_piazza_model(root, s, lvl)
		else:
			if not await _draw_pad(pm, s, root.position, root):
				root.queue_free()
				return false
			var met := meets()                                    # KA3: its slabs run out among a lane's cobbles where it is open to one
			if StoneWall.floor_kind != str(LaneStone.cfg.paving) and met.number(s.at) >= 0:
				MeetStone.runs_out(pm, met, met.number(s.at), root.position)
	var pmi := MeshInstance3D.new()
	pmi.name = "Piazza"
	pmi.mesh = pm.commit({"seam": _seam_mat(lvl, s), "piazza": _floor_mat(lvl, false, "", false, s), "rubble": mats.get("rubble", mats.get("stone", flat_mat)), "tread": _floor_mat(lvl, false, str(StoneWall.cfg.floors.tread), true, s)})   # PL3: the new floor; step treads are always cobbles   # flat ground has no rubble stone (found by --switchtest)
	pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pmi)
	root.visible = true
	return true


## LOOK3: the round paving that comes with the well's model: as trodden as the floor it lies in, but without an edge of its own.
func _well_floor_mat(lvl: int, s: Dictionary) -> ShaderMaterial:
	var key := "floor_well_%d_%s" % [lvl, str((s.at as Vector2).snapped(Vector2(0.01, 0.01)))]
	if not mats.has(key):
		var m: ShaderMaterial = _floor_mat(lvl, true, "", false, s).duplicate()
		StoneWall.live_too(m)
		if paving_hook.is_valid():
			paving_hook.call(m)
		mats[key] = m
	floor_worn[key] = s
	_floor_tracks(mats[key], s)
	return mats[key]
