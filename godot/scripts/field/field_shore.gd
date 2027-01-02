@abstract
extends "res://scripts/field/field_base.gd"
## The field: breakwalls and boat ramps (ARCH2, out of field_harbour.gd). Where they fit, how they are drawn and built up, and the Breakwall tool.
## Part of PlotField: see field_base.gd.

## A harbour piece (B1): the kit pieces of a dock, a slipway or a dockhouse, facing the sea, all
## at the same deck height above the water.
## L4 (v1.221): a breakwall as grey boxes, one a straight run, from below the sea bed to above_water over the sea.
var walls_store: Node3D = null              # S4: holds them, never shown itself
static var _setts_mat: StandardMaterial3D
var wall_ms := 0
var wall_tint_ms := 0


## KA5 (26 Dec 2026): how far a ramp's top stands out from the water's edge behind it, metres (0 = it stands at it, or on a quay).
func ramp_out(at: Vector2, dir: Vector2) -> float:
	var most := float(harbour_cfg().slipway.out.most) + 1.0
	var d := 0.0
	if not quays().at(at - dir * 0.9, 0.3).is_empty():
		return 0.0
	while d < most:
		var p := at - dir * d
		if height_raw(p.x, p.y) > 0.0:
			return d if d > 0.3 else 0.0
		d += 0.25
	return 0.0


## KA5: where the top of a ramp stands that is put at `p` on the water's edge, dir = the way out: on a quay at its edge; else so far out that the flat part
## behind it ends about at the water's edge, or as much further as the way down to a lane or piazza right behind it needs. s = the ramp itself, if it stands.
func ramp_spot(p: Vector2, dir: Vector2, s := {}) -> Vector2:
	var O: Dictionary = harbour_cfg().slipway.out
	if not hill or land != "island" or not quays().at(p - dir * 0.9, 0.3).is_empty():
		return p
	var best := p
	var cost := INF
	var out := float(O.least)
	while out <= minf(float(O.most) + 0.01, cost):                # (nothing further out can be cheaper than what costs less than going there)
		var at := p + dir * out
		if not _ramp_room(at, dir, out, s):
			break
		if best == p:
			best = at                                                # (it joins nothing: this is far enough)
		if StoneRun.on("stone") or StoneRun.on("walk"):
			var way := ramp_join_at(at, dir, s, true)
			if float(way.get("flat", 0.0)) >= float(O.flat):
				var aside := absf((-dir).angle_to((way.end.at as Vector2) - at)) + absf((-dir).angle_to(way.end["in"]))
				if out + aside * float(O.straight) < cost:                 # (rather a little further out and straight than close in and bent)
					cost = out + aside * float(O.straight)
					best = at
		out += float(O.step)
	if best == p:                                              # hardly any room: as far as there is
		out = float(O.least) - float(O.step)
		while out > 0.2:
			if _ramp_room(p + dir * out, dir, out, s):
				return p + dir * out
			out -= float(O.step)
	return best


## KA5: is there water to float off into in front of a ramp whose top stands at `at`, `out` metres from the shore, and does nothing stand where it and its flat part go?
func _ramp_room(at: Vector2, dir: Vector2, out: float, s: Dictionary) -> bool:
	var S: Dictionary = harbour_cfg().slipway
	var d := 7.0
	while d <= float(S.out.sea):
		var q := at + dir * d
		if height(q.x, q.y) > -0.5:
			return false
		d += 1.0
	var side := dir.orthogonal() * float(S.join.half)
	var own := PackedVector2Array([at - dir * out - side, at - dir * out + side, at + dir * 7.0 + side, at + dir * 7.0 - side])
	for o in services:
		if o == s or (o.at as Vector2).distance_to(at) > float(o.get("far", 60.0)) + 20.0 or Towns.has_piazza(str(o.kind)):
			continue
		var shapes := []
		match str(o.kind):
			"dock", "pier":
				shapes = Piers.shapes(Piers.line_of(o, dock_length() - Piers.head()), 0.2)
			"breakwall":
				shapes = Breakwall.shapes(o.pts, 0.2)
			"quay":
				shapes = Quay.parts(o.poly) if o.has("poly") else []
			_:
				shapes = service_shapes(o)
		if shapes.any(func(q): return not Geometry2D.intersect_polygons(own, PackedVector2Array(q)).is_empty()):
			return false
	return true


## KA5: the ramps of an older save, whose top stands right at the water's edge, are moved out once, with everything that goes by where they stand
## (their boat and its berth, winch, rope, the ways on to them). Where there is no room, or on a quay, they stay.
func ramps_out() -> void:
	if not services.any(func(s): return str(s.kind) == "slipway" and not s.has("out")):
		return
	var moved := false
	var kept := Towns.ids().filter(func(t): return str(Towns.book(t).get("berths_for", "")) == moorings()._harbour_sig(t))
	for s in services:
		if str(s.kind) != "slipway" or s.has("out"):
			continue
		var dir: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
		var at: Vector2 = ramp_spot(s.at, dir, s) if ramp_out(s.at, dir) == 0.0 else s.at
		s["out"] = at.distance_to(s.at) if at != s.at else ramp_out(at, dir)
		if at != s.at:
			Ramps.moved("way", s.at, at)
			for tid in Towns.ids():                                    # (the boat that lives on it knows it by its place)
				var berths: Dictionary = Towns.book(tid).get("berths", {})
				for k in berths:
					if str(berths[k].get("how", "")) == "ramp" and str(berths[k].get("ramp", "")) == str(s.at):
						berths[k]["ramp"] = str(at)
			s.at = at
			moved = true
	if moved:
		for tid in kept:                                          # (every boat keeps its berth)
			Towns.book(tid)["berths_for"] = moorings()._harbour_sig(tid)
		_pier_sig = "-"
		_sync_pier_blocks()


## How long a dock is, shore to the end of its head (B1).
static func dock_length() -> float:
	PropKit.ready()                                           # D3: a loaded save with a pier on a quay asks before anything is drawn
	var D: Dictionary = harbour_cfg().dock
	var z := 0.0
	for c in D.chain:
		z += float(PropKit.pieces[c[0]].length_m)
	return z + float(PropKit.pieces[D.head[0]].get("length_m", 4.8))

## HARB1: a breakwall that is still being built, under `whole`: all it will be, each stone with its turn. (Null = the plain grey boxes: nothing to lay.)
var _wall_works := {}                       # a wall's spot -> [what it was made for, its node, WallLaying]


func draw_wall_works(whole: Node3D, s: Dictionary) -> WallLaying:
	Breakwall.ready()
	if not StoneRun.on("stone") or (s.pts as Array).size() < 2:
		return null
	var line := PackedVector2Array(s.pts)
	var side := float(s.get("side", 1.0))
	var way: Dictionary = breakwalls().of(line, breakwalls().all(), side)      # (its slope down to the land, as it will be)
	var joined := _wall_joined(s, line)
	var key := hash([line, joined, StoneWall.style, way.get("line"), way.get("ys"), side])
	if _wall_works.has(s.at) and _wall_works[s.at][0] != key:
		wall_works_over(s)
	for at in _wall_works.keys():                              # one that was taken away half built
		if at != s.at and not services.any(func(o): return o.at == at and str(o.kind) == "breakwall" and o.has("site")):
			wall_works_over({"at": at})
	if not _wall_works.has(s.at):
		var laid := Node3D.new()
		_hold_laid().add_child(laid)
		var lay := [null]
		_lay_wall(laid, line, side, joined, way, [], lay)
		_wall_works[s.at] = [key, laid, lay[0], way]
	whole.add_child((_wall_works[s.at][1] as Node3D).duplicate())
	return _wall_works[s.at][2]


## HARB1: its slope down to the land, as it will be ({} = none, or nothing of it is drawn yet).
func wall_works_way(s: Dictionary) -> Dictionary:
	return _wall_works[s.at][3] if _wall_works.has(s.at) else {}


## HARB1: its last stone lies, or it was given up: the copy in which each stone has its turn is no longer wanted.
func wall_works_over(s: Dictionary) -> void:
	if _wall_works.has(s.at):
		(_wall_works[s.at][1] as Node).free()
		_wall_works.erase(s.at)


## Does its start, or its end, meet another wall?
func _wall_joined(s: Dictionary, line: PackedVector2Array) -> Array:
	var joined := [false, false]
	for o in services:
		if str(o.kind) == "breakwall" and o.has("pts") and o != s and not o.has("site"):   # (W1: s may be the part that stands of one still being built)
			for e in 2:
				var at: Vector2 = line[0] if e == 0 else line[line.size() - 1]
				if Breakwall.dist(o.pts, at) < float(Breakwall.cfg.width) * 0.6:
					joined[e] = true
	return joined


func _lay_wall(laid: Node3D, line: PackedVector2Array, side: float, joined: Array, way: Dictionary, from_it: Array, works := []) -> void:
	BreakwallStone.ready()
	BreakwallStone.draw(laid, line, float(Breakwall.cfg.width) * 0.5, float(Breakwall.cfg.above_water), func(p: Vector2) -> float: return height(p.x, p.y),
		side, joined, StoneWall.tint(Origins.colour(Origins.of_island(isle_name(line[0])))), _floor_mat(int(BreakwallStone.cfg.paving_level), true, str(BreakwallStone.cfg.paving), false, {"at": line[0]}), way, func(p: Vector2) -> bool: return not quays().at(p, 0.5).is_empty() or plots.lane_at(p) != 0, from_it, works)


func _draw_breakwall(root: Node3D, s: Dictionary) -> void:
	Breakwall.ready()
	root.position = Vector3.ZERO
	if StoneRun.on("stone") and (s.pts as Array).size() > 1:   # S4: in stone and boulders
		var line := PackedVector2Array(s.pts)
		var joined := _wall_joined(s, line)
		var others := services.filter(func(o): return str(o.kind) == "breakwall" and o.has("pts") and not o.has("site")).map(func(o): return o.pts)
		if s.has("whole"):
			others.append(s.pts)
			joined[1] = false
		var way := {}                                             # G5: its slope down to the land
		for e in breakwalls().all():
			if e[0] == s:
				way = e[1]
		var from_it := breakwalls().piers_on(s).map(func(o): return Piers.line_of(o, 0.0))   # BW1
		var key := hash([line, joined, others, StoneWall.style, way.get("line"), way.get("ys"), way.get("side"), s.get("side"), from_it.map(func(L): return [L.at, L.dir, L.len])])  # laid once, then copied (the copy shares the stones), until it or a wall near it changes
		if not walls_laid.has(key):
			for k in walls_laid.keys():                        # one that has gone or changed
				if not others.has(walls_laid[k][1]) or walls_laid[k][1] == s.pts:
					walls_laid[k][0].free()
					walls_laid.erase(k)
			var laid := Node3D.new()
			_hold_laid().add_child(laid)
			walls_laid[key] = [laid, s.pts]
			var side := float(s.side) if s.has("side") else float(way.side) if not way.is_empty() else wall_side(PackedVector2Array(s.get("whole", s.pts)))   # (W1: one still being built has its harbour on the side the whole one has)
			_lay_wall(laid, line, side, joined, way, from_it)
		root.add_child((walls_laid[key][0] as Node3D).duplicate())
		return
	var mat := StandardMaterial3D.new()
	var c: Array = Breakwall.cfg.colour
	mat.albedo_color = Color(c[0], c[1], c[2])
	mat.roughness = 1.0
	var pts: Array = s.pts
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var len := a.distance_to(b)
		if len < 0.01:
			continue
		var low := 0.0
		for k in 5:
			var q := a.lerp(b, k / 4.0)
			low = minf(low, height(q.x, q.y))
		var top := float(Breakwall.cfg.above_water)
		var bot := low - 0.5
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(float(Breakwall.cfg.width), top - bot, len + float(Breakwall.cfg.width) * (1.0 if i < pts.size() - 2 else 0.0))
		mi.mesh = bm
		mi.material_override = mat
		mi.name = "PLACEHOLDER_Breakwall_%d" % i
		var m := (a + b) * 0.5
		mi.position = Vector3(m.x, (top + bot) * 0.5, m.y)
		mi.rotation.y = atan2((b - a).x, (b - a).y)
		root.add_child(mi)


func _warm_setts(slip: Node3D) -> void:
	for mi in slip.find_children("*", "MeshInstance3D", true, false) + ([slip] if slip is MeshInstance3D else []):
		for i in (mi as MeshInstance3D).mesh.get_surface_count():
			var m := (mi as MeshInstance3D).mesh.surface_get_material(i) as StandardMaterial3D
			if m == null or not m.resource_name.begins_with("Setts"):
				continue
			if _setts_mat == null:
				_setts_mat = m.duplicate()
				var c: Array = harbour_cfg().slipway.setts
				_setts_mat.albedo_color = Color(c[0], c[1], c[2])
			(mi as MeshInstance3D).set_surface_override_material(i, _setts_mat)


## W2: the paved run behind a ramp's top: to what it joins, or a plain landing back to where the ground meets it (steps down
## if it does not): {"line", "ys", "steps", "steps_from", "long", "end" or none}.
func _ramp_run(s: Dictionary) -> Dictionary:
	if not _runs.has(s.at):
		_runs[s.at] = _ramp_run_new(s)
	return _runs[s.at]


func _ramp_run_new(s: Dictionary) -> Dictionary:
	var j: Dictionary = ramp_joins().get(s.at, {})
	if not j.is_empty():
		return j
	var C := RampJoin.cfg()
	var SL: Dictionary = harbour_cfg().slipway
	var deck := float(harbour_cfg().deck_above_water) - 0.05
	var d: Vector2 = s.dir
	var side := d.orthogonal() * float(C.half)
	var back := 0.0
	var met := false
	var on_quay := quays().at((s.at as Vector2) - d * 0.9, 0.3)
	if not on_quay.is_empty():                                # Q1: the quay is its landing: just up to the paving
		var run := quays().run_at(s.at)                          # (D3: where the edge bulges, as far in as its sides need)
		back = maxf(0.25, Quay.away(on_quay.poly, s.at) + 0.2) + (float(Quay.beside(run[0], run[1], float(C.half) * 2.0)[3]) if not run.is_empty() else 0.0)
		met = true
		if BoatRamp.on():                                         # Y6: where the edge runs aslant behind the ramp the paving goes back until it meets the quay on both sides, or a hole is left there
			var far := back
			while far < back + 2.6:
				if [1.0, -1.0].all(func(q: float) -> bool: return Geometry2D.is_point_in_polygon((s.at as Vector2) - d * far + side * 0.96 * q, on_quay.poly)):
					back = far
					break
				far += 0.2
	var stands_out := ramp_out(s.at, d)                        # KA5
	var most := stands_out + float(SL.out.land) if land == "island" else float(SL.landing_max)
	while not met and back < most:
		var low := INF
		for q: float in [-1.0, 0.0, 1.0]:
			var p: Vector2 = (s.at as Vector2) - d * (back + 0.5) + side * q
			low = minf(low, height_raw(p.x, p.y))
		if low >= deck - 0.1:
			met = true
			break
		if back + 0.5 > stands_out and [-0.9, 0.0, 0.9].any(func(q: float) -> bool: return plots.lane_at((s.at as Vector2) - d * (back + 0.5) + side * q) != 0):   # KA5: never over a road
			break
		back += 0.5
	back = maxf(back, 0.25 if not on_quay.is_empty() else 1.0)
	var steps := 0
	var y1 := deck
	if not met:
		var p: Vector2 = (s.at as Vector2) - d * back
		while steps < 12:                                          # KA5: down until the ground is met, which may rise towards it
			var q := p - d * float(C.step_tread) * (steps + 0.5)
			if deck - (steps + 0.5) * float(C.step_rise) <= height_raw(q.x, q.y):
				break
			steps += 1
		y1 = deck - steps * float(C.step_rise)
	var a: Vector2 = (s.at as Vector2) + d * float(C.start)
	var flat := back + float(C.start)
	var long := flat + steps * float(C.step_tread)
	var line := RampJoin.even(PackedVector2Array([a, a - d * long]), 0.3)
	var ys := PackedFloat32Array()
	for i in line.size():
		ys.append(deck if line[i].distance_to(a) <= flat else lerpf(deck, y1, (line[i].distance_to(a) - flat) / maxf(0.01, long - flat)))
	var out := {"kind": "ground", "line": line, "ys": ys, "steps": steps, "steps_from": flat, "steps_to": long, "long": long, "y0": deck, "y2": y1}
	if steps < 2 and on_quay.is_empty() and _lip_open(out, height_raw):      # K5: at open ground the paving comes down to it (or up) over its last metre and a half, in place of a single step
		var L := RampLip.cfg()
		var g := 0.0
		for q: float in [-0.6, 0.0, 0.6]:
			var p := line[-1] + side * q - d * 0.1
			g += height_raw(p.x, p.y) / 3.0
		var to := clampf(g - 0.04, deck - float(L.fall[0]), deck + float(L.fall[1]))
		var dip := minf(float(L.dip), back * 0.8)
		var gone := 0.0
		for i in line.size():
			gone = line[i].distance_to(line[-1])
			ys[i] = lerpf(deck, to, smoothstep(dip, 0.0, gone))
		out.merge({"ys": ys, "steps": 0, "steps_from": long, "y2": deck, "lip": true}, true)
	return out


func _ramp_new(root: Node3D, s: Dictionary, deck: float) -> void:
	ramp_joins()                                               # (empties the runs if something about them changed)
	var r := _ramp_run(s)
	var near := []
	for i in range(0, (r.line as PackedVector2Array).size(), 3):
		near.append(snappedf(height_raw(r.line[i].x, r.line[i].y), 0.02))
	var lip := bool(r.get("lip", false)) and _lip_open(r, func(x: float, z: float) -> float: return _ground_drawn(Vector2(x, z)))      # K5 (at a cliff the rock that is drawn can lie far off the ground of the rules)
	var key := hash([r, s.dir, near, StoneWall.style, BoatRamp.on(), lip])
	if ramps_laid.has(s.at) and ramps_laid[s.at][0] != key:
		ramps_laid[s.at][1].free()
		ramps_laid.erase(s.at)
	if not ramps_laid.has(s.at):
		var node := Node3D.new()
		_hold_laid().add_child(node)
		ramps_laid[s.at] = [key, node]
		_lay_ramp(node, s, r, deck, lip)
	var copy: Node3D = (ramps_laid[s.at][1] as Node3D).duplicate()
	copy.name = "RampStone"
	root.add_child(copy)
	copy.transform = root.transform.affine_inverse()            # (it is laid in the map's own metres)
	root.set_meta("landing_back", float(r.long))
	root.set_meta("landing_met", str(r.kind) != "ground" or int(r.steps) == 0)


## K5 (26 Dec 2026): does this ramp's own way (r, as _ramp_run gives it) end at open ground, at about its own height? Then its end is worn and the ground creeps over it
## (scripts/ramp_lip.gd). ground = the height of the ground.
func _lip_open(r: Dictionary, ground: Callable) -> bool:
	if str(r.kind) != "ground" or land != "island" or not BoatRamp.on() or not StoneRun.on("softfoot"):
		return false
	var line: PackedVector2Array = r.line
	var t := (line[-1] - line[-2]).normalized()
	var o := t.orthogonal() * RampJoin.half_of(r)
	var earth := 0
	for u: float in [-0.9, -0.45, 0.0, 0.45, 0.9]:
		var p := line[-1] + t * 0.4 + o * u
		if not _lip_free(p):
			return false
		earth += 1 if absf(float(ground.call(p.x, p.y)) - float(r.ys[-1])) < 0.5 else 0
	return earth >= 4


## K5: is there nothing but ground at this spot: no lane, piazza, quay or building works?
func _lip_free(p: Vector2) -> bool:
	return plots.lane_at(p) == 0 and not _on_pad(p) and not cut_at(p) and quays().at(p, 0.1).is_empty()


## N11 (28 Dec 2026): a boat ramp that is still being built, under `whole` (which stands at the map's own middle): all it will be, each stone with its turn, and
## the fill between its walls. Its winch, bollards and the sea washing up it come last; nothing uses them yet (the ramp has a "site").
func draw_ramp_works(whole: Node3D, s: Dictionary) -> RampLaying:
	var deck := float(harbour_cfg().deck_above_water)
	var r: Dictionary = ramps().boat_way(s.at, ramp_join_at(s.at, s.dir))      # (as it will be: ramp_joins() leaves out what is not finished)
	if r.is_empty():
		r = _ramp_run(s)
	var lip := bool(r.get("lip", false)) and _lip_open(r, func(x: float, z: float) -> float: return _ground_drawn(Vector2(x, z)))
	var lay := RampLaying.new(s, r, deck, height_raw_at)
	_lay_ramp(whole, s, r, deck, lip, lay)
	lay.fill(whole, height_raw_at)
	var d := (s.dir as Vector2).normalized()
	var top := Node3D.new()
	whole.add_child(top)
	top.transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), Vector3(s.at.x, 0.0, s.at.y))
	if land == "island":
		RampWash.add(top, deck - 0.03, lay.slope, lay.length, calm_at((s.at as Vector2) + d * 7.0))
		for c in top.get_children():
			QuayLaying.at_turn(c, lay.part("wash", 0.5))
	var n := top.get_child_count()
	BoatRamp.landing(top, deck, s.at)
	for i in range(n, top.get_child_count()):
		QuayLaying.at_turn(top.get_child(i), lay.part("things", float(i - n) / 3.0))
	if BeachHaul.on():
		n = top.get_child_count()
		RampWinch.add(top, null, deck, s.at)
		QuayLaying.at_turn(top.get_child(n), lay.part("winch", 0.5))
	return lay


static func height_raw_at(p: Vector2) -> float:
	return height_raw(p.x, p.y)


## works (N11): it is still being built: every stone is given its turn.
func _lay_ramp(node: Node3D, s: Dictionary, r: Dictionary, deck: float, open_end := false, works: RampLaying = null) -> void:
	LaneStone.ready()
	BreakwallStone.ready()
	var C := RampJoin.cfg()
	var hw := RampJoin.half_of(r)
	var line: PackedVector2Array = r.line
	var ys: PackedFloat32Array = r.ys
	var n := line.size()
	var isle := isle_name(s.at)
	var tint := StoneWall.tint(Origins.colour(Origins.of_island(isle)))
	var ground := func(p: Vector2) -> float: return height_raw(p.x, p.y)
	var poly: PackedVector2Array = s.get("poly", PackedVector2Array())   # D3: a quay's way: steps may stand on its paving, and what lies level on that is not laid again
	var paved := func(p: Vector2) -> bool: return not poly.is_empty() and Geometry2D.is_point_in_polygon(p, poly)
	var sw := StoneWall.new(hash([(s.at as Vector2).snapped(Vector2(0.01, 0.01)), "ramp"]))
	sw.datum = _rows_from(s.at)
	sw.few = int(LaneStone.cfg.few)
	sw.wet_y = float(BreakwallStone.cfg.wet)
	sw.wet_dark = float(BreakwallStone.cfg.wet_dark)
	sw.lay = works
	var foot := LaneStone.Foot.new(ground)
	var mb := MeshBuilder.new()
	var pave := func(a: Vector2, na: Vector2, ya: float, b: Vector2, nb: Vector2, yb: float, up: Vector3) -> void:      # a stretch of paving from a to b, as wide as na and nb to each side
		var parts := 1 if works == null else maxi(1, roundi(na.length() / 0.35))      # (N11: in pieces that are laid one by one)
		for k in parts:
			var u0 := float(k) / parts * 2.0 - 1.0
			var u1 := float(k + 1) / parts * 2.0 - 1.0
			if works != null:
				mb.num = works.key(_v3((a + b) * 0.5 + (na + nb) * 0.25 * (u0 + u1), ya), QuayLaying.PAVING)
			mb.quad("cobble", _v3(a + na * u0, ya + 0.05), _v3(a + na * u1, ya + 0.05), _v3(b + nb * u1, yb + 0.05), _v3(b + nb * u0, yb + 0.05), up)
	var nrm := PackedVector2Array()
	var cum := PackedFloat32Array([0.0])
	for i in n:
		nrm.append((line[mini(i + 1, n - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal())
		if i > 0:
			cum.append(cum[i - 1] + line[i].distance_to(line[i - 1]))
	var at_s := func(d: float) -> Array:                       # [place, sideways] at so many metres along
		var i := clampi(cum.bsearch(d), 1, n - 1)
		var u := clampf((d - cum[i - 1]) / maxf(0.001, cum[i] - cum[i - 1]), 0.0, 1.0)
		return [line[i - 1].lerp(line[i], u), nrm[i - 1].lerp(nrm[i], u).normalized()]
	var steps := int(r.steps)
	var from := float(r.steps_from)
	var y0 := float(r.y0)
	var to := float(r.steps_to)
	var y2 := float(r.y2)
	var fresh: bool = BoatRamp.on() and land == "island" and (s.dir as Vector2) != Vector2.ZERO     # Y6 (no direction: this is a quay's own way to the lane, not a boat ramp)
	var start := float(C.start)
	var strips := []
	if fresh:
		BoatRamp.ready()
		sw.weed = BoatRamp._col(BoatRamp.cfg.wet.weed_col)
	var end := line[n - 1]                                     # K5: the end at open ground: from the point `worn` on its paving is laid by RampLip
	var on_way := (end - line[n - 2]).normalized()
	var worn := n
	var stops := [0.0, 0.0]                                    # (how far before the end the edging stones stop, on the side its normals point away from, and to)
	var on_it := RampLip.stands(s.at, s.dir) if open_end else []
	if open_end:
		worn = n - 2
		while worn > 0 and cum[worn - 1] > start - 0.01 and cum[n - 1] - cum[worn] < float(RampLip.cfg().back):
			worn -= 1
		for k in 2:
			var free := INF                                            # (they stay beside the winch and the coil)
			for q: Array in on_it:
				if ((q[0] as Vector2) - end).dot(on_way.orthogonal() * (k * 2.0 - 1.0)) > hw * 0.6:
					free = minf(free, (end - (q[0] as Vector2)).dot(on_way) - float(q[1]))
			stops[k] = minf(RampLip.kerb_stops(s.at, k, end + on_way.orthogonal() * hw * (k * 2.0 - 1.0), on_way, ys[n - 1] + 0.05, _ground_drawn), minf(free, cum[n - 1] - cum[worn] - 0.1))
			if float(stops[k]) < 0.25:
				stops[k] = 0.0
		if cum[worn] < start - 0.01:
			worn = n
			stops = [0.0, 0.0]
		else:
			RampLip.paving(mb, "lip", s.at, end, on_way, hw, cum[n - 1] - cum[worn], func(d2: float) -> float:
				var at2 := clampf(cum[n - 1] + d2, cum[worn], cum[n - 1])
				var i := clampi(cum.bsearch(at2), 1, n - 1)
				return lerpf(ys[i - 1], ys[i], clampf((at2 - cum[i - 1]) / maxf(0.001, cum[i] - cum[i - 1]), 0.0, 1.0)) + 0.05, stops, _ground_drawn, deck, on_it, works)
	for i in n - 1:                                            # the cobbled top, before and after the steps
		if steps > 0 and cum[i] > from - 0.01 and cum[i + 1] < to + 0.01:
			continue
		if i >= worn:
			continue
		var a := line[i]
		var b := line[i + 1]
		var na := nrm[i] * hw
		var nb := nrm[i + 1] * hw
		var ya := ys[i]
		var yb := ys[i + 1]
		if steps > 0 and cum[i] < from - 0.01 and cum[i + 1] > from:
			var e: Array = at_s.call(from)
			b = e[0]
			nb = e[1] * hw
			yb = y0
		elif steps > 0 and cum[i] >= from - 0.01:
			var e: Array = at_s.call(to)
			a = e[0]
			na = e[1] * hw
			ya = y2
		if fresh and cum[i] < start - 0.01:                       # Y6: the slope begins at the ramp's own top: beside it the landing stands out over the water as before
			if cum[i + 1] > start + 0.01:
				var e: Array = at_s.call(start)
				b = e[0]
				nb = e[1] * hw
				yb = y0
				for sd: float in [-1.0, 1.0]:
					strips.append([a, b, na * sd, nb * sd, ya, yb])
				a = b
				na = nb
				ya = yb
				b = line[i + 1]
				nb = nrm[i + 1] * hw
				yb = ys[i + 1]
			else:
				for sd: float in [-1.0, 1.0]:
					strips.append([a, b, na * sd, nb * sd, ya, yb])
				continue
		if maxf(ya, yb) < deck + 0.012 and paved.call(a - na) and paved.call(a + na) and paved.call(b - nb) and paved.call(b + nb):
			continue
		var along := Vector3(b.x - a.x, yb - ya, b.y - a.y)
		var up := Vector3(na.x, 0, na.y).cross(along).normalized()
		pave.call(a, na, ya, b, nb, yb, up if up.y > 0.0 else -up)
	for q: Array in strips:                                      # (Y6)
		var u := (float(BoatRamp.cfg.kerb.out) - 0.05) / hw
		if works != null:
			mb.num = works.key(_v3((q[0] + q[1]) * 0.5 + q[2], q[4]), QuayLaying.PAVING)
		mb.quad("cobble", _v3(q[0] + q[2] * u, q[4] + 0.05), _v3(q[0] + q[2], q[4] + 0.05), _v3(q[1] + q[3], q[5] + 0.05), _v3(q[1] + q[3] * u, q[5] + 0.05), Vector3.UP)
	var St: Dictionary = LaneStone.cfg.stairs
	sw.what = QuayLaying.PAVING                                # (N11)
	if steps > 0:
		var tread := (to - from) / steps
		var rise := (y2 - y0) / steps
		for k in steps:
			var e0: Array = at_s.call(from + k * tread)
			var e1: Array = at_s.call(from + (k + 1) * tread)
			sw.step(e0[0], e0[1], e1[0], e1[1], hw, y0 + (k + 0.5) * rise + 0.05, rise, tint, St, k)
		var lip: Array = at_s.call(from if rise < 0.0 else to)   # the edge of the paving above the top step
		var t := (line[n - 1] - line[n - 2]).normalized() * (1.0 if rise < 0.0 else -1.0)
		sw.row(lip[0] - lip[1] * hw, lip[0] + lip[1] * hw, maxf(y0, y2) + 0.055, t, tint, float(St.lip_depth), absf(rise) * 0.5 + 0.12, St.length, [St.uneven_edge, St.uneven_top], 77)
	if r.has("was"):                                           # R1: the player had its steps away: cross-ribs for hooves and wheels
		var cs := RampStone.ribs(0.0 if r.has("slope") else float(C.start) + 0.4, cum[n - 1], func(d2: float) -> Array:
			var c: Array = at_s.call(d2)
			var i := clampi(cum.bsearch(d2), 1, n - 1)
			return c + [lerpf(ys[i - 1], ys[i], clampf((d2 - cum[i - 1]) / maxf(0.001, cum[i] - cum[i - 1]), 0.0, 1.0)) + 0.05])
		for k in cs.size() - 1:
			RampStone.rib(sw, cs[k], hw - 0.3, tint, 300 + k)
	sw.what = QuayLaying.WALL
	for sd: float in [1.0, -1.0]:                              # both sides, from over the ramp's top to the end
		var E := {"pts": PackedVector2Array(), "top": PackedFloat32Array(), "bot": PackedFloat32Array(), "kind": PackedInt32Array(), "face": 1.0}
		var on := PackedByteArray()                                # (which of its points stand on the quay's paving)
		for i in n:
			var p := line[i] + nrm[i] * hw * sd
			on.append(1 if paved.call(p) else 0)
			var g := minf(height_raw(p.x, p.y), minf(height_raw(p.x + nrm[i].x * sd * 0.4, p.y + nrm[i].y * sd * 0.4), ys[i]))
			if on[i] == 1:
				g = deck
			E.pts.append(p)
			E.top.append((ys[i] if on_it.is_empty() else lerpf(ys[i], deck - 0.05, RampLip.level(p, on_it))) + 0.05 + (absf(y2 - y0) / maxi(1, steps) * 0.5 if steps > 0 and cum[i] > from - 0.05 and cum[i] < to + 0.05 else 0.0))
			E.bot.append(g - 0.4)
			if i < n - 1:
				E.kind.append(2 if ys[i] + 0.05 - g > float(LaneStone.cfg.wall_from) or ys[i + 1] - g > 0.3 else 1)
		var k0 := 1 if sd > 0.0 else 0                             # K5: at a worn end they stop a little before it
		if worn < n and float(stops[k0]) > 0.0:
			var last := cum[n - 1] - float(stops[k0])
			while E.pts.size() > 2 and cum[E.pts.size() - 2] > last - 0.12:
				for list in ["pts", "top", "bot", "kind"]:
					E[list].resize(E[list].size() - 1)
			var w: int = E.pts.size() - 1
			var u := clampf((last - cum[w - 1]) / maxf(0.001, cum[w] - cum[w - 1]), 0.0, 1.0)
			E.pts[w] = (E.pts[w - 1] as Vector2).lerp(E.pts[w], u)
			E.top[w] -= 0.03
		var t3 := line[1] - line[0]
		E.face = 1.0 if Vector2(t3.y, -t3.x).dot(nrm[0] * sd) > 0.0 else -1.0
		_lane_runs(E, 0)
		var i := 0
		var m: int = E.pts.size()                                  # (K5: = n but at a worn end)
		while i < m - 2 and on[i + 1] == 1 and ys[i + 1] < deck + 0.012:
			i += 1
		while i < m - 1:
			var j := i
			while j < m - 1 and E.kind[j] == E.kind[i] and on[j] == on[i]:
				j += 1
			lane_stone._run(sw, foot if on[i] == 0 else LaneStone.Foot.new(ground), E, i, j, E.kind[i], tint)
			i = j
	# the ramp's own body: upright stone sides and foot under the slab, a plain sheet below the stones
	var d: Vector2 = s.dir
	var SL: Dictionary = harbour_cfg().slipway
	var info: Dictionary = PropKit.pieces.get("slipway", {})
	var length := float(info.get("length_m", 7.0))
	var slope := tan(deg_to_rad(float(info.get("slope_deg", 16.7))))
	var bw := float(SL.solid_half)
	var out: Vector2 = d.orthogonal()
	var under := tint * 0.4
	under.a = 1.0
	var core := StandardMaterial3D.new()
	core.vertex_color_use_as_albedo = true
	core.vertex_color_is_srgb = true
	core.cull_mode = BaseMaterial3D.CULL_DISABLED
	core.roughness = 1.0
	var low := -float(BreakwallStone.cfg.stone_down)
	var top_at := func(z: float) -> float: return deck - z * slope - 0.03
	for sd: float in [1.0, -1.0]:
		var L := PackedVector2Array()
		var tp := PackedFloat32Array()
		var bt := PackedFloat32Array()
		for k in 15:
			var z := lerpf(0.2, length, k / 14.0)
			var p: Vector2 = (s.at as Vector2) + d * z + out * bw * sd
			L.append(p)
			tp.append(top_at.call(z))
			bt.append(minf(tp[k] - 0.1, maxf(height_raw(p.x, p.y) - 0.35, low)))
			if k > 0:
				var q := L[k - 1]
				var g0 := minf(height_raw(q.x, q.y), height_raw(p.x, p.y)) - 0.5
				var o := -out * sd * 0.12
				if works != null:
					mb.num = works.part("kerbs", 1.0 - z / length, 0.01)      # (N11: with the stone that covers its edge)
				mb.quad("core", _v3(q + o, g0), _v3(p + o, g0), _v3(p + o, tp[k] - 0.05), _v3(q + o, tp[k - 1] - 0.05), Vector3(out.x * sd, 0, out.y * sd), under)
		sw.wall(L, bt, tp, (1.0 if Vector2(d.y, -d.x).dot(out * sd) > 0.0 else -1.0), tint, false, 0.0, Callable(), 0.4)
		# the landing's front beside the slab
		var f0: Vector2 = line[0] + out * hw * sd
		var f1: Vector2 = line[0] + out * (bw - 0.1 if not fresh else float(BoatRamp.cfg.kerb.out) - 0.06) * sd
		var fb := maxf(minf(height_raw(f0.x, f0.y), height_raw(f1.x, f1.y)) - 0.4, low)
		var ft := f1 - f0
		sw.wall(PackedVector2Array([f0, f1]), PackedFloat32Array([fb, fb]), PackedFloat32Array([ys[0] + 0.05, ys[0] + 0.05]), 1.0 if Vector2(ft.y, -ft.x).dot(d) > 0.0 else -1.0, tint, true, float(LaneStone.cfg.cap_depth), Callable(), 0.2)
	var e0: Vector2 = (s.at as Vector2) + d * length - out * bw
	var e1: Vector2 = (s.at as Vector2) + d * length + out * bw
	var eg := minf(height_raw(e0.x, e0.y), height_raw(e1.x, e1.y)) - 0.5
	if works != null:
		mb.num = works.key(_v3((e0 + e1) * 0.5, top_at.call(length)), QuayLaying.WALL)
	mb.quad("core", _v3(e0, eg), _v3(e1, eg), _v3(e1, top_at.call(length) - 0.02), _v3(e0, top_at.call(length) - 0.02), Vector3(d.x, 0, d.y), under)
	var mi := MeshInstance3D.new()
	mi.name = "Paving"
	var of := {"cobble": _floor_mat(int(LaneStone.cfg.paving_levels[3]), true, str(LaneStone.cfg.paving), false, {"at": s.at}), "core": core, "lip": _lane_floor(int(LaneStone.cfg.paving_levels[3]), {"at": s.at})}
	if works != null:
		for k in of:
			of[k] = works.material(of[k])
	mi.mesh = mb.commit(of)
	node.add_child(mi)
	if open_end:                                                # K5: single stones, weeds and grass before the end
		var single := RampLip.stones(foot, s.at, end, on_way, hw, ys[n - 1] + 0.05, stops, _ground_drawn, tint, _lip_free)
		if single != null:
			node.add_child(single)
			if works != null:
				QuayLaying.at_turn(single, works.part("late", 0.3))
	sw.what = QuayLaying.LATE
	var before := node.get_child_count()
	foot.commit(node, sw, tint)
	for i in (range(before, node.get_child_count()) if works != null else []):      # (N11: the dirt and the weeds at its foot)
		QuayLaying.at_turn(node.get_child(i), works.part("late", 0.8))
	sw.commit(node, Vector3.ZERO, 32.0)
	if fresh:                                                   # Y6: the slope itself: setts, kerb stones, timbers, rings
		BoatRamp.lay(node, s.at, d, deck, slope, length, tint, calm_at((s.at as Vector2) + d.normalized() * 7.0), works)


## Where stonework that is laid once and then copied is kept (never shown itself).
func _hold_laid() -> Node3D:
	if walls_store == null:
		walls_store = Node3D.new()
		walls_store.name = "BreakwallsLaid"
		walls_store.visible = false
		add_child(walls_store)
	return walls_store


## R9 (v1.181): the stone a boat ramp stands on, drawn in the ramp's own frame (z runs out to sea from its top).
## Under the slab: rubble down to the beach and the sea bed on both sides and at the foot, leaning out a little,
## with a pale stone band, as under the houses. Behind the top: a paved landing, level with it, back to where
## the ground comes up to meet it; built up in rubble where the ground is lower; ending in steps if the ground
## is not met within landing_max. Numbers: harbour.json slipway.
func _ramp_stone(root: Node3D, deck: float) -> void:
	var SL: Dictionary = harbour_cfg().slipway
	var info: Dictionary = PropKit.pieces.get("slipway", {})
	var length := float(info.get("length_m", 7.0))
	var slope := tan(deg_to_rad(float(info.get("slope_deg", 16.7))))
	var bed_floor := float(harbour_cfg().bed_floor)
	var ground := func(lx: float, lz: float) -> float:
		var w: Vector3 = root.transform * Vector3(lx, 0, lz)
		return maxf(height(w.x, w.z), bed_floor)
	var mb := MeshBuilder.new()
	var band := Color(0.78, 0.75, 0.69)
	var bh := float(SL.get("band_h", 0.18))
	# one upright piece of wall from (x0, z0) to (x1, z1), its top at t0 / t1, facing `out`; down into the ground
	var wall := func(x0: float, z0: float, x1: float, z1: float, t0: float, t1: float, out: Vector3) -> void:
		var g0: float = minf(ground.call(x0 + out.x * 0.4, z0 + out.z * 0.4), ground.call(x0, z0)) - 0.4
		var g1: float = minf(ground.call(x1 + out.x * 0.4, z1 + out.z * 0.4), ground.call(x1, z1)) - 0.4
		if g0 >= t0 - 0.02 and g1 >= t1 - 0.02:
			return
		g0 = minf(g0, t0 - 0.02)
		g1 = minf(g1, t1 - 0.02)
		var l0: float = minf(float(SL.get("batter_max", 0.3)), float(SL.get("batter", 0.12)) * (t0 - g0))
		var l1: float = minf(float(SL.get("batter_max", 0.3)), float(SL.get("batter", 0.12)) * (t1 - g1))
		mb.quad("rubble", Vector3(x0, g0, z0) + out * l0, Vector3(x1, g1, z1) + out * l1, Vector3(x1, t1 - bh, z1) + out * 0.03, Vector3(x0, t0 - bh, z0) + out * 0.03, out)
		mb.quad("stone", Vector3(x0, t0 - bh, z0) + out * 0.05, Vector3(x1, t1 - bh, z1) + out * 0.05, Vector3(x1, t1, z1) + out * 0.05, Vector3(x0, t0, z0) + out * 0.05, out, band)
		mb.quad("stone", Vector3(x0, t0, z0), Vector3(x1, t1, z1), Vector3(x1, t1, z1) + out * 0.05, Vector3(x0, t0, z0) + out * 0.05, Vector3.UP, band)
	var hw := float(SL.get("solid_half", 1.75))
	var top := func(z: float) -> float: return deck - z * slope - 0.04
	var z := 0.0
	while z < length - 0.001:
		var z2 := minf(z + 0.5, length)
		for sd: float in [1.0, -1.0]:
			wall.call(sd * hw, z, sd * hw, z2, top.call(z), top.call(z2), Vector3(sd, 0, 0))
		z = z2
	wall.call(-hw, length, hw, length, top.call(length), top.call(length), Vector3(0, 0, 1))
	var lh := float(SL.get("landing_half", 2.5))
	var most := float(SL.get("landing_max", 8.0))
	var back := 0.0
	var met := false
	while back < most:                                      # back from the ramp's top until the ground comes up to it
		var low := minf(ground.call(0.0, -back - 0.5), minf(ground.call(-lh, -back - 0.5), ground.call(lh, -back - 0.5)))
		if low >= deck - 0.12:
			met = true
			break
		back += 0.5
	back = maxf(back, 0.5)
	var y := deck - 0.03
	mb.quad("cobble", Vector3(-lh, y, -back), Vector3(lh, y, -back), Vector3(lh, y, 0.6), Vector3(-lh, y, 0.6), Vector3.UP)
	var zb := -back
	while zb < 0.6 - 0.001:
		var zb2 := minf(zb + 0.5, 0.6)
		for sd: float in [1.0, -1.0]:
			wall.call(sd * lh, zb, sd * lh, zb2, y, y, Vector3(sd, 0, 0))
		zb = zb2
	for sd: float in [1.0, -1.0]:                           # the landing's seaward face either side of the ramp
		wall.call(sd * float(SL.get("solid_half", 1.75)), 0.6, sd * lh, 0.6, y, y, Vector3(0, 0, 1))
	if met:
		wall.call(-lh, -back, lh, -back, y, y, Vector3(0, 0, -1))
	else:                                                   # the ground was not met: steps down off the back
		var rise := float(SL.get("step_rise", 0.2))
		var tread := float(SL.get("step_tread", 0.35))
		var sy := y
		var sz := -back
		for i in 40:
			var g: float = ground.call(0.0, sz - tread)
			if sy - rise <= g:
				break
			sy -= rise
			mb.quad("stone", Vector3(-lh, sy, sz - tread), Vector3(lh, sy, sz - tread), Vector3(lh, sy, sz), Vector3(-lh, sy, sz), Vector3.UP, band)
			mb.quad("stone", Vector3(-lh, sy, sz), Vector3(lh, sy, sz), Vector3(lh, sy + rise, sz), Vector3(-lh, sy + rise, sz), Vector3(0, 0, -1), band.darkened(0.12))
			for sd: float in [1.0, -1.0]:
				wall.call(sd * lh, sz - tread, sd * lh, sz, sy, sy, Vector3(sd, 0, 0))
			sz -= tread
		wall.call(-lh, sz, lh, sz, sy, sy, Vector3(0, 0, -1))
	root.set_meta("landing_back", back)
	root.set_meta("landing_met", met)
	var mi := MeshInstance3D.new()
	mi.name = "RampStone"
	var rm := mats.duplicate()
	rm["cobble"] = town_cobble({"at": Vector2(root.position.x, root.position.z)})
	mi.mesh = mb.commit(rm)
	root.add_child(mi)


## L4 (v1.221): may a breakwall start here (on the shore, or at the end of a wall already there)? Returns the
## spot it starts at (snapped to the wall's end), or null.
func wall_start(at: Vector2):
	Breakwall.ready()
	if site_busy(at) != "":                              # W1: nothing starts from what is still being built
		return null
	for s in services:
		if str(s.kind) == "breakwall" and s.has("pts") and not s.has("site"):
			for e in [s.pts[0], s.pts[-1]]:
				if (e as Vector2).distance_to(at) <= float(Breakwall.cfg.join_m):
					return e
	for q in quays().standing():                              # G5: on the edge of a quay, towards the water
		if (q.at as Vector2).distance_to(at) > float(q.far) + 4.0:
			continue
		var from := float(Breakwall.cfg.join_m) if Quay.away(q.poly, at) > 0.0 else INF   # (a click anywhere on its paving means the edge in front)
		var spot = null
		for L in Quay.runs(q.poly, q.pts, 0.0, q.get("turns")):
			var e := Quay.nearest(L, at)
			if e[0] <= from:
				from = e[0]
				spot = Quay.spot(L, e[1])[0]
		if spot != null:
			return spot
	return at if wall_ashore(at, height) else null


## BW1: is the Breakwall tool in hand?
func wall_drawing() -> bool:
	return tool == "place" and place_kind == "breakwall"


## BW1: the middle line the clicks make so far, with `to` as the next place if there is one.
func wall_line(to := Vector2.INF) -> Array:
	while wall_bent.size() < wall_pts.size() - 1:             # (corners put there by a check: straight)
		wall_bent.append(false)
	return Breakwall.line(wall_pts, wall_bent) if is_inf(to.x) else Breakwall.line(wall_pts + [to], wall_bent + [quays().curved])


## BW1: the pointer's place; close to the end of a wall that stands it is that end, so that the two meet without a gap.
func wall_here() -> Vector2:
	for s in services:
		if str(s.kind) == "breakwall" and s.has("pts") and not s.has("site"):
			for e: Vector2 in [s.pts[0], s.pts[-1]]:
				if e.distance_to(_hover) <= float(Breakwall.cfg.join_m) * 0.7 and not wall_pts.has(e):
					return e
	return _hover


## L4: why a wall along these corners may not be built ("" = it may), with stone, crossings and harbours checked.
func wall_check(pts: Array, clicks := []) -> String:
	Breakwall.ready()
	var others := []
	for o in services:
		if HarbourSite.is_one(o) and str(o.kind) in ["quay", "breakwall"]:   # W1: nor over what is still being built (a pier or a boat ramp being built: as if it stood, below)
			others.append_array(Quay.parts(o.poly) if str(o.kind) == "quay" else Breakwall.shapes(o.pts, 0.5))
			continue
		if Founding.is_site(o) or str(o.kind) in ["breakwall", "quay"] or Towns.is_well(str(o.kind)) or Towns.is_piazzetta(str(o.kind)):
			continue
		if str(o.kind) in ["dock", "pier"]:
			others.append_array(Piers.shapes(Piers.line_of(o, dock_length() - Piers.head()), 0.5))
		else:
			others.append(service_shape(o, 0.5))
	var gone := 0.0
	for i in pts.size() - 1:                                  # G5: not over a quay either; it may start from its edge
		var far := (pts[i] as Vector2).distance_to(pts[i + 1])
		var side := (pts[i] as Vector2).direction_to(pts[i + 1]).orthogonal() * float(Breakwall.cfg.width) * 0.5
		var m := 0.0
		while m < far:
			var q := (pts[i] as Vector2).move_toward(pts[i + 1], m)
			if gone + m > 1.2 and not quays().at(q).is_empty() or gone + m > 4.0 and not (quays().at(q + side).is_empty() and quays().at(q - side).is_empty()):   # (nor close along its edge)
				return str(Breakwall.cfg.words.crosses)
			m += 0.5
		gone += far
	var why := Breakwall.why(pts, func(q: Vector2) -> float: return height(q.x, q.y), others, pts.size() > 0 and wall_start(pts[0]) != null, clicks)
	if why != "":
		return why
	var tid := owner_town(pts[0], true)
	var b := Towns.book(tid)
	var need := int(Breakwall.cost(Breakwall.length(pts)).stone)
	if need > int(b.stock.get("stone", 0)) and not HarbourSite.on():
		return str(Breakwall.cfg.words.stone) % [str(b.name) if str(b.name) != "" else "The town", need, int(b.stock.get("stone", 0))]
	if wall_shuts(pts):
		return str(Breakwall.cfg.words.shut)
	return ""


## W1: what is short of stone for a wall along these corners, in words, when that is all that is missing ("" = nothing is).
func wall_short(pts: Array) -> String:
	if pts.size() < 2:
		return ""
	var b := Towns.book(owner_town(pts[0], true))
	return HarbourSite.short_words(Breakwall.cost(Breakwall.length(pts)), b.stock, str(b.name) if str(b.name) != "" else "the town")


## L4: would this wall shut a harbour in? Every dock's, pier's and boat ramp's way to the open sea, and every
## course sailed today, that is open now must stay open.
func wall_shuts(pts: Array) -> bool:
	return sea_shut_by(Breakwall.shapes(pts, float(Breakwall.cfg.keep)), true)


## BW1: the water just off the end of a pier that starts from a breakwall. (Inside a small bay there is none farther off.)
static func pier_berth(s: Dictionary) -> Vector2:
	return (s.at as Vector2) + (s.dir as Vector2) * (Piers.length(int(s.n)) + 2.0)


## The same for any shapes put in the water (Q1: a quay).
func sea_shut_by(shapes: Array, wall := false) -> bool:
	if not SeaLanes.is_set():
		return false
	var Z: Dictionary = Piers.cfg
	var ways := []
	for e in boat_ends():
		ways.append([e[0], e[1]])
	for s in services:
		if Founding.is_site(s):                                   # (W1: the way to one still being built is kept open too)
			continue
		if str(s.kind) in ["dock", "pier"]:
			var dl := Piers.line_of(s, dock_length() - Piers.head())
			var berth: Vector2 = (dl.at as Vector2) + (dl.dir as Vector2) * (float(dl.len) + 6.0) if not s.has("lip") else pier_berth(s)
			ways.append([berth, _open_sea(s, berth, dl.dir)])
		elif str(s.kind) == "quay" and s.has("poly"):          # Q3
			var ql := Piers.line_of(s, 0.0)
			var off: Vector2 = (ql.at as Vector2) + (ql.dir as Vector2) * (float(ql.len) + 6.0)
			ways.append([off, off + (ql.dir as Vector2) * float(Z.get("open_sea", 150.0))])
		elif str(s.kind) == "slipway":
			var sd: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
			var foot: Vector2 = (s.at as Vector2) + sd * 10.0
			ways.append([foot, foot + sd * float(Z.get("open_sea", 150.0))])
	_sync_pier_blocks()
	var _fn := FreezeLog.now()
	var before := SeaLanes.kept()                                # D3: put back below; finding every course again took half a second
	SeaRocks.ignore = true                                       # K1: a rock is never why a wall is refused
	SeaLanes.set_blocks(_pier_block_polys())
	var open := []
	for w in ways:
		open.append(SeaLanes.reaches(w[0], w[1]))
	var polys := _pier_block_polys()
	polys.append_array(shapes)
	SeaLanes.set_blocks(polys)
	var shut := false
	for i in ways.size():
		if bool(open[i]) and (not SeaLanes.reaches(ways[i][0], ways[i][1]) or wall and SeaLanes.cut_off(ways[i][0], shapes)):   # (BW1: a pocket too small to have water of its own)
			shut = true
	SeaRocks.ignore = false
	SeaLanes.put_back(before)
	FreezeLog.fine(" sea: shut in?", _fn)
	return shut


## L4: a click with the Breakwall tool: the start, then each corner.
func _wall_click() -> void:
	Breakwall.ready()
	if not Breakwall.on:
		note = "The Breakwall tool is switched off (Test tools)."
		_status()
		return
	if wall_pts.is_empty():
		var st = wall_start(_hover)
		if st == null:
			note = site_busy(_hover) if site_busy(_hover) != "" else str(Breakwall.cfg.words.start)
			if game_ui:
				game_ui.toast(note)
		else:
			wall_pts = [st]
			wall_bent = []
			note = str(Breakwall.cfg.words.next)
	else:
		var t0 := Time.get_ticks_msec()
		var to := wall_here()
		var W: Dictionary = Breakwall.cfg.words
		var why := Breakwall.why(wall_line(to), func(q: Vector2) -> float: return height(q.x, q.y), [], true, wall_pts + [to])
		if why in [str(W.short), str(W.land), str(W.deep), str(W.tight), str(W.itself)]:
			note = why
			if game_ui:
				game_ui.toast(why)
		else:
			wall_pts.append(to)
			wall_bent.append(quays().curved)
			var line := wall_line()
			wall_why = wall_check(line, wall_pts)
			_wall_seen = _wall_key(line)
			_wall_tint_make()
			note = str(W.preview) % [Breakwall.length(line), int(Breakwall.cost(Breakwall.length(line)).stone), wall_why if wall_why != "" else HarbourSite.time_words("breakwall", Breakwall.length(line)) + (wall_short(line) if wall_short(line) != "" else str(W.next))]
		wall_ms = Time.get_ticks_msec() - t0
	_draw_preview()
	_status()

## BW1: what the last look at a wall was for (wall_check): the same corners in the same town need no second one when he finishes it.
var _wall_seen := 0


func _wall_key(line: Array) -> int:
	return hash([line, services.size(), SeaRocks.sig(), plots.lines.size(), PlotField.hill])


## L4: Enter or a right-click: build the wall as drawn, if it may be built.
func wall_finish() -> bool:
	if tool != "place" or place_kind != "breakwall" or wall_pts.is_empty():
		return false
	if wall_pts.size() < 2:
		wall_pts = []
		wall_bent = []
		_draw_preview()
		return true
	var _fn := FreezeLog.now()
	var line := wall_line()
	var why := wall_why if _wall_seen == _wall_key(line) else wall_check(line, wall_pts)   # (looked at when the last corner was clicked)
	_fn = FreezeLog.fine("wall: may it stand", _fn)
	if why != "":
		note = why
		if game_ui:
			game_ui.toast(why)
		_status()
		return true
	var tid := owner_town(line[0], true)
	var len := Breakwall.length(line)
	var c := Breakwall.cost(len)
	var placed := {"kind": "breakwall", "at": line[0], "y": 0.0, "pts": line, "side": wall_side(PackedVector2Array(line)), "town": tid, "level": 1}
	var pace := HarbourSite.pace("breakwall", len)
	if pace > 0.0 or wall_short(line) != "":                 # W1: marked out now, and finished as the stone comes (HARB1: and as the masons get on)
		placed["site"] = HarbourSite.begin(c, pace)
		placed["land"] = breakwalls().outline(breakwalls().of(PackedVector2Array(line), breakwalls().all(), float(placed.side)))   # (the slope up to it is kept free from the start)
		wall_pts = []
		wall_bent = []
		wall_tint = []
		note = begin_site(placed)
		if game_ui:
			game_ui.toast(note)
		return true
	var b := Towns.book(tid)
	if Origins.on:
		Origins.spend(b, int(c.stone))
	Stock.take(b, "stone", int(c.stone), "building")
	Records.note(int(b.id), "stone", "building", int(c.stone))
	placed["paid"] = c.duplicate()
	services.append(placed)
	LastActs.did("built: " + str(placed.kind), placed.at)
	_save_services()
	_fn = FreezeLog.fine("wall: put there", _fn)
	_pier_sig = "-"
	_sync_pier_blocks()
	_fn = FreezeLog.fine("wall: the boats' map", _fn)
	wall_pts = []
	wall_bent = []
	wall_tint = []
	note = str(Breakwall.cfg.words.built) % [len, int(c.stone)]
	for e in breakwalls().all():                              # G5: who can get on to it
		if e[0] == placed:
			note += " " + breakwalls().words(e[1])
	FreezeLog.fine("wall: who gets on to it", _fn)
	if game_ui:
		game_ui.toast(note)
	_built_out(placed)                                         # boats plan their courses round it
	return true


## BW1: a breakwall or a pier stands there with the click; the ways on it, the boats' courses and the houses follow over the next pictures, as for a road (refresh_soon).
func _built_out(s: Dictionary) -> void:
	if soon():
		refresh_soon()
		show_now(s)
	else:
		refresh(false)


## W1: which squares of water near the wall being drawn would be calmer with it than without.
func _wall_tint_make() -> void:
	wall_tint = []
	if wall_pts.size() < 2:
		return
	var t0 := Time.get_ticks_msec()
	Calm.ready()
	var C: Dictionary = Calm.cfg
	var line := wall_line()
	var mine := Calm.pieces(Breakwall.plain(line), func(p: Vector2) -> Vector2: return Island.to_map(p, 1))
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in line:
		lo = lo.min(q)
		hi = hi.max(q)
	lo -= Vector2.ONE * float(C.tint_m)
	hi += Vector2.ONE * float(C.tint_m)
	var cell := float(C.tint_cell)
	var rank := {"open": 0, "half": 1, "calm": 2}
	var x := lo.x
	while x <= hi.x:
		var y := lo.y
		while y <= hi.y:
			var q := Vector2(x, y)
			if height(q.x, q.y) < -0.3 and Breakwall.dist(line, q) <= float(C.tint_m) and Breakwall.dist(line, q) > 3.0:
				var now := calm_at(q)
				var then := Calm.band(calm_share(q, mine))
				if int(rank[then]) > int(rank[now]):
					wall_tint.append([q, then])
			y += cell
		x += cell
	wall_tint_ms = Time.get_ticks_msec() - t0


## L4: Backspace takes the last corner back; Esc gives the wall up.
func wall_undo() -> bool:
	if tool != "place" or place_kind != "breakwall" or wall_pts.is_empty():
		return false
	wall_pts.pop_back()
	wall_bent.resize(maxi(0, wall_pts.size() - 1))
	wall_why = wall_check(wall_line(), wall_pts) if wall_pts.size() >= 2 else ""
	_wall_tint_make()                                         # E1: the calmer water is that of the wall as it is now
	_draw_preview()
	_status()
	return true


func wall_again() -> bool:
	if tool != "place" or place_kind != "breakwall" or wall_pts.is_empty():
		return false
	wall_pts = []
	wall_bent = []
	wall_tint = []
	note = "Gave the breakwall up. " + str(Breakwall.cfg.words.first)
	_draw_preview()
	_status()
	return true


## L4: the wall being drawn, white where it may go and red where it may not, and the run to the pointer.
func _wall_preview(mb: MeshBuilder) -> void:
	Breakwall.ready()
	if _hover_ok and wall_pts.is_empty():
		_dot(mb, _hover, 0.9, Color(1, 1, 1, 0.9) if wall_start(_hover) != null else Color(0.95, 0.2, 0.12, 0.9))
		note = str(Breakwall.cfg.words.first) if wall_start(_hover) != null else str(Breakwall.cfg.words.start)
	var to := wall_here()
	var on := _hover_ok and not wall_pts.is_empty() and (wall_pts.size() == 1 or to.distance_to(wall_pts[-1]) > 0.6)
	var pts := wall_line(to if on else Vector2.INF)
	var lift := float(Breakwall.cfg.above_water) + 0.15
	var good := wall_why == ""
	var few := good and wall_short(wall_line()) != ""          # W1: it may be begun, not finished at once
	var way_ := PackedVector2Array(pts)
	var set_m := float(BreakwallWay.along(way_, wall_pts[-1])[0]) if wall_pts.size() > 1 else 0.0   # (as far as it has been clicked)
	var few_pts := Breakwall.plain(pts)
	var box := Breakwall.shapes(pts)
	for k in box.size():
		var clicked := set_m > 0.0 and float(BreakwallWay.along(way_, (few_pts[k] + few_pts[mini(k + 1, few_pts.size() - 1)]) * 0.5)[0]) < set_m
		var col := Color(1, 1, 1, 0.9 if clicked or not on else 0.55)
		if clicked:
			col = Color(0.95, 0.2, 0.12, 0.9) if not good else (HarbourSite.colour() if few else col)
		for e in 4:
			if e == 1 and k < box.size() - 1 and (box[k][1] as Vector2).distance_to(box[k + 1][0]) < 0.01 or e == 3 and k > 0 and (box[k][0] as Vector2).distance_to(box[k - 1][1]) < 0.01:
				continue                                             # (in a curve only its two sides)
			var a: Vector2 = box[k][e]
			var b: Vector2 = box[k][(e + 1) % 4]
			var nn := (b - a).orthogonal().normalized() * 0.15
			mb.quad("preview", Vector3(a.x - nn.x, lift, a.y - nn.y), Vector3(a.x + nn.x, lift, a.y + nn.y), Vector3(b.x + nn.x, lift, b.y + nn.y), Vector3(b.x - nn.x, lift, b.y - nn.y), Vector3.UP, col)
	if pts.size() > 1:                                        # G5: the slope to its land end, or why there is none
		var way := breakwalls().look(PackedVector2Array(pts))
		var line: PackedVector2Array = way.get("line", PackedVector2Array())
		if not line.is_empty() and float(way.from) > 0.3:
			for sh in Breakwall.shapes([line[0], line[1]], -0.6):
				for e in [0, 2, 3]:
					var a: Vector2 = sh[e]
					var b: Vector2 = sh[(e + 1) % 4]
					var nn := (b - a).orthogonal().normalized() * 0.12
					var ya := BreakwallWay.height_at(way, BreakwallWay.along(line, a)[0]) + 0.15
					var yb := BreakwallWay.height_at(way, BreakwallWay.along(line, b)[0]) + 0.15
					mb.quad("preview", Vector3(a.x - nn.x, ya, a.y - nn.y), Vector3(a.x + nn.x, ya, a.y + nn.y), Vector3(b.x + nn.x, yb, b.y + nn.y), Vector3(b.x - nn.x, yb, b.y - nn.y), Vector3.UP, Color(1, 1, 1, 0.7))
		if way.is_empty() and good and (pts[-1] as Vector2).distance_to(pts[-2]) >= float(Breakwall.cfg.least_run) and not breakwalls().waits():
			note = "Breakwall: %.0f m. %s" % [Breakwall.length(pts), breakwalls().words(way)]
	if not wall_tint.is_empty():                              # W1: the water the wall would make calmer, tinted
		var tc: Array = Calm.cfg.tint
		var half := float(Calm.cfg.tint_cell) * 0.5
		for c in wall_tint:
			var q: Vector2 = c[0]
			var col := Color(tc[0], tc[1], tc[2], float(tc[3]) * (1.0 if str(c[1]) == "calm" else 0.55))
			mb.quad("preview", Vector3(q.x - half, 0.12, q.y - half), Vector3(q.x + half, 0.12, q.y - half), Vector3(q.x + half, 0.12, q.y + half), Vector3(q.x - half, 0.12, q.y + half), Vector3.UP, col)
	if game_ui and game_ui.strip_hint:
		game_ui.strip_hint.text = tool_hint()


## W2: the height of a ramp's landing and way at a spot, or -INF beside it.
func _ramp_way_y(s: Dictionary, p: Vector2) -> float:
	var r := _ramp_run(s)
	var b := RampJoin.beside(r, p)
	if b[1] > float(RampJoin.cfg().half) + 0.05:
		return -INF
	walk_steps = walk_steps or int(r.get("steps", 0)) > 0
	var y := RampJoin.tread_y(r, b) + 0.05
	var d := float(r.long) - float(b[0])
	if bool(r.get("lip", false)) and d < float(RampLip.cfg().reach) + 0.5:   # KA5: the worn end has settled into the ground (RampLip.paving): people walked up to 14 cm over it
		y = lerpf(RampLip.lies(y, height(p.x, p.y), d), float(harbour_cfg().deck_above_water), RampLip.level(p, RampLip.stands(s.at, s.dir)))
	return y
