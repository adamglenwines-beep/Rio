extends RefCounted
## KA3 (26 Dec 2026), the yardstick: every place in a town where two things people walk on meet, and what is wrong there. It reads what is DRAWN
## (each separate stone, each piece of paving), so it can judge any way of building the joins, old or new; only where to look comes from the rules
## (the lanes' lines, the piazzas' and quays' outlines, the flights of steps). It changes nothing.
##   xvfb-run -a -s "-screen 0 640x360x24" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 640x360 -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/joins_count.gd
## A window is needed (without one Godot forgets where the stones lie); the 3D picture is off, so it takes half a minute.
##   --out=<file.json>  the whole list    --near=x,z,far  only the places there, each with all its numbers    --quiet  the totals alone
const QA := preload("res://tests/qa/qa.gd")

const STEP := 0.1                          # metres between two looks along a line
const SIDE := 0.3                          # so much at each side of an opening does not count (its own edge stones stand there)
const SEAM := 0.04                         # two pavings closer than this lie at one height
const TRIP := 0.12                         # a step this high wants stairs (a stair's own step is 0.18 to 0.2)
const HIGH := 0.2                          # a stone standing so far over the paving is a wall, not an edge stone
const FAR := 3.0                           # what lies further above or below does not belong to this meeting place

const KINDS := ["lane with lane", "lane with piazza", "lane beside piazza", "lane with quay", "lane beside quay", "piazza with quay", "piazza with piazza", "quay with quay",
	"pier with quay", "pier with lane or piazza", "ramp with something", "stairs with piazza", "stairs with quay", "stairs with lane", "stairs with stairs", "stairs beside dirt"]
const FAULTS := {
	"stones across": "edge stones lie across the opening",
	"wall across": "a wall stands across the opening",
	"gap": "earth or rubble shows between the two pavings",
	"overlap": "one paving lies over the other",
	"step": "a step in the ground without stairs",
	"square end": "a lane's square end stands proud or sinks in",
	"wall stops short": "a hole in the lane's side wall close to the corner",
	"two flights": "two flights within 1.5 m of each other",
	"runs into": "one flight runs into another",
	"other slabs": "the pier's own pale slabs lie between",
	"dirt over": "earth lies over the ends of the steps",
	"no side": "steps end at earth with neither a stone side nor a bank",
}

var f: PlotField
var paving := {}                           # square metre -> [[a, b, c, whose], ...] every piece of paving that faces up
var stones := {}                           # square metre -> [stone, ...]
var flights := []                          # every flight of steps: {"of", "id", "at", "way", "poly", "top", "low", "li"}
var slopes := []                           # the outlines of ramps
var slabs := []                            # the piers' own landings: [middle, way out]
var decks := []                            # piers and docks: [outline, height]
var places := []


func run(m) -> void:
	m.get_viewport().disable_3d = true
	for i in 30:
		await m.get_tree().process_frame
	f = m.field
	f.refresh()
	f.finish_steps()
	for i in 30:
		await m.get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	_gather()
	_find_flights()
	_lanes()
	_edges()
	_piers()
	_ramps()
	_stairs()
	_two_flights()
	_say(Time.get_ticks_msec() - t0)
	m.get_tree().quit()


# ---------------------------------------------------------------- what is drawn

func _gather() -> void:
	var blocks := StoneWall.meshes()
	var todo := [[f, ""]]
	while not todo.is_empty():
		var e: Array = todo.pop_back()
		var n: Node = e[0]
		var whose: String = e[1]
		if n is Node3D and not (n as Node3D).visible:
			continue
		if n == f.lanes_mi:
			whose = "lane"
		elif n.has_meta("svc_kind"):
			whose = str(n.get_meta("svc_kind"))
			if Towns.is_well(whose) or Towns.is_piazzetta(whose) or Towns.is_second(whose):
				whose = "piazza"
			elif whose == "slipway":
				whose = "ramp"
		elif str(n.name).begins_with("GroundRamp") or str(n.name).begins_with("RampStone"):
			whose = "ramp"
		elif str(n.name).begins_with("Yards"):
			whose = "yard"
		if str(n.name) == "PierRow":                               # KA3: the one straight row of caps at a pier's first plank is wanted there
			whose = "threshold"
		if str(n.name).begins_with("dock_abutment"):
			slabs.append(Vector2((n as Node3D).global_position.x, (n as Node3D).global_position.z))
		if n is MultiMeshInstance3D and n.multimesh != null and n.multimesh.mesh in blocks and n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			var to: Transform3D = n.global_transform
			for i in n.multimesh.instance_count:
				_stone(to * n.multimesh.get_instance_transform(i), whose)
		elif n is MeshInstance3D and n.mesh is ArrayMesh:
			for i in n.mesh.get_surface_count():
				var mt: Material = n.get_active_material(i)
				if mt is ShaderMaterial and mt.shader != null and mt.shader.resource_path.get_file() == "paving.gdshader":
					_floor(n.mesh.surface_get_arrays(i), n.global_transform, whose)
		for c in n.get_children():
			todo.append([c, whose])


func _stone(t: Transform3D, whose: String) -> void:
	var sx := t.basis.x.length()
	var sz := t.basis.z.length()
	if maxf(sx, sz) < 0.28:                                    # (a loose stone at a wall's foot)
		return
	var x := Vector2(t.basis.x.x, t.basis.x.z)
	var z := Vector2(t.basis.z.x, t.basis.z.z)
	var up := t.basis.y.normalized()
	if up.y < 0.0:
		up = -up
	var at := Vector2(t.origin.x, t.origin.z)
	var s := {"at": at, "x": x.normalized(), "z": z.normalized(), "hx": x.length() * 0.5, "hz": z.length() * 0.5, "y": t.origin.y + t.basis.y.length() * 0.5 / maxf(0.3, up.y), "up": up, "of": whose}
	var r := Vector2(s.hx, s.hz).length()
	for cx in range(floori(at.x - r), floori(at.x + r) + 1):
		for cz in range(floori(at.y - r), floori(at.y + r) + 1):
			(stones.get_or_add(Vector2i(cx, cz), []) as Array).append(s)


func _floor(arr: Array, to: Transform3D, whose: String) -> void:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	for i in range(0, idx.size() - 2, 3):
		var a := to * v[idx[i]]
		var b := to * v[idx[i + 1]]
		var c := to * v[idx[i + 2]]
		var n := (b - a).cross(c - a)
		if n.length() < 0.0004 or absf(n.normalized().y) < 0.6:
			continue
		var lo := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.z, minf(b.z, c.z)))
		var hi := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.z, maxf(b.z, c.z)))
		for cx in range(floori(lo.x), floori(hi.x) + 1):
			for cz in range(floori(lo.y), floori(hi.y) + 1):
				(paving.get_or_add(Vector2i(cx, cz), []) as Array).append([a, b, c, whose])


## The pavings at a spot, the highest first: [[height, whose], ...] (one and the same paving given twice is one).
func _pavings(p: Vector2, near := INF) -> Array:
	var out := []
	for t: Array in paving.get(Vector2i(floori(p.x), floori(p.y)), []):
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		var c: Vector3 = t[2]
		var d := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
		if absf(d) < 0.000001:
			continue
		var u := ((b.z - c.z) * (p.x - c.x) + (c.x - b.x) * (p.y - c.z)) / d
		var v := ((c.z - a.z) * (p.x - c.x) + (a.x - c.x) * (p.y - c.z)) / d
		if u < -0.001 or v < -0.001 or u + v > 1.001:
			continue
		var y := a.y * u + b.y * v + c.y * (1.0 - u - v)
		if near == INF or absf(y - near) < FAR:
			out.append([y, t[3]])
	for D in decks:
		if (near == INF or absf(float(D[1]) - near) < FAR) and Geometry2D.is_point_in_polygon(p, D[0]):
			out.append([D[1], "pier"])
	out.sort_custom(func(q, r): return q[0] > r[0])
	var kept := []
	for e in out:
		if kept.is_empty() or not (e[1] == kept[-1][1] and kept[-1][0] - e[0] < SEAM):
			kept.append(e)
	return kept


## The highest stone at a spot: [height, stone], or [].
func _stone_at(p: Vector2, near := INF, grown := 0.0) -> Array:
	var best := []
	for s: Dictionary in stones.get(Vector2i(floori(p.x), floori(p.y)), []):
		var d: Vector2 = p - s.at
		if absf(d.dot(s.x)) > s.hx + grown or absf(d.dot(s.z)) > s.hz + grown:
			continue
		var up: Vector3 = s.up
		var y: float = s.y - (d.x * up.x + d.y * up.z) / maxf(0.3, up.y)
		if (near == INF or absf(y - near) < FAR) and (best.is_empty() or y > best[0]):
			best = [y, s]
	return best


func _ground(p: Vector2) -> float:
	var up: float = f.banks.at(p)                             # (piece 4: the bank of earth beside steps and lanes; under it the hill is cut away)
	if not is_nan(up):
		return up
	if f.cut_at(p) or _cut_here(p):
		return -INF
	return f._ground_drawn(p)


## Is the hill not drawn at p?
func _cut_here(p: Vector2) -> bool:
	var mr: Rect2 = f.maps_rect()
	var q: Vector2 = (f.map_spot(p) - mr.position) / f.CUT_CELL
	var w := int(mr.size.x / f.CUT_CELL)
	return mr.has_point(f.map_spot(p)) and f.cut[int(q.y) * w + int(q.x)] != 0


# ---------------------------------------------------------------- the flights of steps and the ramps

func _find_flights() -> void:
	var C: Dictionary = Levelling.cfg
	for s in f.services:
		if s.has("site"):
			continue
		if s.has("pad_y"):
			for st in f.pad_stairs(s):
				_flight("piazza", s.at, st[2], st[3], int(st[4]) * float(C.step_tread), float(C.step_width) * 0.5, float(s.pad_y) + 0.05, float(s.pad_y) + 0.05 - int(st[4]) * float(C.step_rise))
		if str(s.kind) == "quay":
			for w in f.quays().ways(s):
				if str(w.kind) == "steps":
					_flight("quay", s.at, w.top, w["in"], float(w.long), float(w.half), float(w.y), float(w.low))
				elif str(w.kind) == "slope":
					slopes.append({"poly": Ramps.shape(w, 0.0, 0.3), "way": Ramps.way(w), "of": "quay's ramp", "wide": float(w.wide)})
		if str(s.kind) in ["pier", "dock"]:
			for q in Piers.shapes(Piers.line_of(s, PlotField.dock_length() - Piers.head())):
				decks.append([PackedVector2Array(q), float(PlotField.harbour_cfg().deck_above_water)])
	for r in f.ramps().on_ground():
		slopes.append({"poly": Ramps.shape(r, 0.0, 0.3), "way": Ramps.way(r), "of": "piazza's ramp", "wide": float(r.wide)})
	var J: Dictionary = f.ramp_joins()
	for k in J:
		var r: Dictionary = J[k]
		if r.is_empty():
			continue
		var half := RampJoin.half_of(r)
		var ys: PackedFloat32Array = r.ys
		slopes.append({"poly": RampJoin.shape(r, half, 0.0, float(r.steps_from) if int(r.steps) > 0 else INF), "way": [Array(r.line), Array(ys)], "of": "quay's stone way" if r.has("quay") else "boat ramp", "wide": half * 2.0, "to": str(r.kind)})
		if int(r.steps) > 0:
			var each := float(r.long) / maxi(1, (r.line as PackedVector2Array).size() - 1)
			var a: Vector2 = r.line[clampi(roundi(float(r.steps_from) / each), 0, r.line.size() - 1)]
			var b: Vector2 = r.line[clampi(roundi(float(r.steps_to) / each), 0, r.line.size() - 1)]
			if float(r.y2) > float(r.y0):
				var x := a
				a = b
				b = x
			_flight("way", k, a, (b - a).normalized(), a.distance_to(b), half, maxf(r.y0, r.y2), minf(r.y0, r.y2))
	for li in f.plots.lines.size():                            # a stepped stretch of a lane, its little level pieces with it
		var L: Dictionary = f.plots.lines[li]
		if bool(L.get("cart", false)):
			continue
		var pts: PackedVector2Array = L.pts
		var ys: PackedFloat32Array = f.lane_ys[li]
		var made := f.ramps().lane_ramp(li)
		var i := 0
		while i < pts.size() - 1:
			if absf(ys[i + 1] - ys[i]) / maxf(pts[i].distance_to(pts[i + 1]), 0.01) <= f.STEP_GRADE or (i < made.size() and made[i] == 1):
				i += 1
				continue
			var st := Ramps.stretch(pts, ys, i, f.STEP_GRADE)
			var b := maxi(i + 1, int(st[1])) if not st.is_empty() else i + 1
			var left := PackedVector2Array()
			var right := PackedVector2Array()
			for k in range(i, b + 1):
				left.append(pts[k] + (L.nrm[k] as Vector2) * f.plots.half_w)
				right.append(pts[k] - (L.nrm[k] as Vector2) * f.plots.half_w)
			right.reverse()
			left.append_array(right)
			var line := pts.slice(i, b + 1)
			var hs := ys.slice(i, b + 1)
			if hs[-1] > hs[0]:
				line.reverse()
				hs.reverse()
			flights.append({"of": "lane", "id": li, "at": line[0], "line": line, "ys": hs, "poly": left, "half": f.plots.half_w, "top": hs[0] + 0.05, "low": hs[-1] + 0.05})
			i = b + 1


func _flight(of: String, id, at: Vector2, way: Vector2, long: float, half: float, top: float, low: float) -> void:
	var o := way.orthogonal() * half
	flights.append({"of": of, "id": id, "at": at, "line": PackedVector2Array([at, at + way * long]), "ys": PackedFloat32Array([top - 0.05, low - 0.05]), "half": half, "top": top, "low": low,
		"poly": PackedVector2Array([at + o, at + way * long + o, at + way * long - o, at - o])})


## On a flight (or within `more` of one)? The flight, or {}.
func _on_flight(p: Vector2, more := 0.0) -> Dictionary:
	for F in flights:
		if (F.at as Vector2).distance_squared_to(p) < 2500.0 and (Geometry2D.is_point_in_polygon(p, F.poly) or (more > 0.0 and Quay.away(Array(F.poly), p) < more)):
			return F
	return {}


## The way down a flight at a spot, and its height there: [way, height].
func _down(F: Dictionary, p: Vector2) -> Array:
	var best := [Vector2.RIGHT, 0.0]
	var near := INF
	for i in F.line.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, F.line[i], F.line[i + 1])
		if q.distance_to(p) < near:
			near = q.distance_to(p)
			best = [(F.line[i] as Vector2).direction_to(F.line[i + 1]), lerpf(F.ys[i], F.ys[i + 1], (F.line[i] as Vector2).distance_to(q) / maxf(0.01, (F.line[i] as Vector2).distance_to(F.line[i + 1]))) + 0.05]
	return best


## Is this stone a step of a flight, or a cross-rib of a ramp? It lies in one, across the way down, and no higher than the steps there.
func _is_tread(s: Dictionary) -> bool:
	var F := _on_flight(s.at, 0.3)
	if not F.is_empty():
		var d := _down(F, s.at)
		if absf((s.x as Vector2).dot(d[0])) < 0.45 and float(s.y) < float(d[1]) + 0.26:
			return true
	for S in slopes:
		if Geometry2D.is_point_in_polygon(s.at, S.poly):
			for i in S.way[0].size() - 1:
				if Geometry2D.get_closest_point_to_segment(s.at, S.way[0][i], S.way[0][i + 1]).distance_to(s.at) < float(S.wide) * 0.5 + 0.2 and absf((s.x as Vector2).dot((S.way[0][i] as Vector2).direction_to(S.way[0][i + 1]))) < 0.4:
					return true
	return s.of == "lane" and _lane_rib(s)


## Is this stone part of a flight's or a ramp's own side? It lies just beside it, along the way down: it belongs there and closes nothing.
func _is_cheek(s: Dictionary) -> bool:
	for F in flights:
		if (F.at as Vector2).distance_squared_to(s.at) < 900.0 and _beside_way(s, F.line, float(F.half)):
			return true
	return slopes.any(func(S): return _beside_way(s, PackedVector2Array(S.way[0]), float(S.wide) * 0.5))


func _beside_way(s: Dictionary, line: PackedVector2Array, half: float) -> bool:
	for i in line.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(s.at, line[i], line[i + 1])
		var d := q.distance_to(s.at)
		var way := line[i].direction_to(line[i + 1])
		if d > half - 0.2 and d < half + 0.6 and absf(way.dot(q.direction_to(s.at))) < 0.35 and absf((s.x as Vector2).dot(way)) > 0.7:
			return true
	return false


func _lane_rib(s: Dictionary) -> bool:
	for li in f.plots.lines.size():
		var made := f.ramps().lane_ramp(li)
		if made.is_empty():
			continue
		var pts: PackedVector2Array = f.plots.lines[li].pts
		for i in mini(made.size(), pts.size() - 1):
			if made[i] == 1 and pts[i].distance_squared_to(s.at) < 4.0 and absf((s.x as Vector2).dot(pts[i].direction_to(pts[i + 1]))) < 0.4:
				return true
	return false


# ---------------------------------------------------------------- one meeting place

func _place(kind: String, who: String, at: Vector2, way: Vector2, ya: float, yb: float, angle: float) -> Dictionary:
	var P := {"kind": kind, "who": who, "at": at, "way": way, "ya": ya, "yb": yb, "angle": angle, "faults": {}}
	places.append(P)
	return P


func _fault(P: Dictionary, name: String, much: float, words := "") -> void:
	if not P.faults.has(name) or float(P.faults[name][0]) < much:
		P.faults[name] = [snappedf(much, 0.01), words]


## Lines across the opening: from `back` metres before `at` to `on` metres after it, along `way`, side by side over the width 2 * half.
func _lines(at: Vector2, way: Vector2, back: float, on: float, half: float) -> Array:
	var out := []
	var wide := half - SIDE
	var n := maxi(2, roundi(wide * 2.0 / 0.3))
	for k in n + 1:
		var o := way.orthogonal() * lerpf(-wide, wide, float(k) / n)
		out.append([at + o - way * back, at + o + way * on])
	return out


## Look along the lines at what one would walk on. looks: which faults to look for.
func _walk(P: Dictionary, lines: Array, near: float, looks: Array) -> void:
	var gap := 0.0
	var gap_long := 0.0
	var over := 0.0
	var over_high := 0.0
	var trips := {}
	var slab := 0.0
	var apart: float = (lines[0][0] as Vector2).distance_to(lines[1][0]) if lines.size() > 1 else 0.3
	var across := {}
	for li in lines.size():
		var a: Vector2 = lines[li][0]
		var b: Vector2 = lines[li][1]
		var n := maxi(1, roundi(a.distance_to(b) / STEP))
		var tops := []
		var bare := []                                            # [is it bare, the ground's height]
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			var pv := _pavings(p, near)
			var st := _stone_at(p, near)
			var y := -INF
			var steps := false
			if not pv.is_empty():
				y = pv[0][0]
				if pv.size() > 1 and pv[0][0] - pv[1][0] < 1.2 and (pv[0][0] - pv[1][0] >= SEAM or pv[0][1] != pv[1][1]) and _on_flight(p).is_empty():
					over += apart * STEP
					over_high = maxf(over_high, pv[0][0] - pv[1][0])
			if not st.is_empty() and st[0] > y - 0.005:
				steps = _is_tread(st[1])
				if not steps and not _is_cheek(st[1]):
					var hi: float = st[0] - (y if y > -INF else _beside_y(p, near, st[0]))
					var id := Vector3(st[1].at.x, st[1].y, st[1].at.y)
					if hi > -0.02 and (not across.has(id) or across[id][0] < hi):
						across[id] = [hi, st[1].of]
				y = st[0]
			tops.append(y)
			bare.append(y == -INF)
			if y == -INF:
				for s: Vector2 in slabs:
					if s.distance_to(p) < 1.7:
						slab += apart * STEP
						bare[-1] = false
						break
		var first := bare.find(false)
		var last := bare.rfind(false)
		if first < 0:
			continue
		var run := 0
		for i in range(first, last + 1):
			if bare[i]:
				run += 1
				continue
			if run >= 2:
				gap += run * STEP * apart
				gap_long = maxf(gap_long, run * STEP)
			run = 0
		for i in range(first + 1, last + 1):                      # a step: from here to a hand's breadth further on
			var ya: float = tops[i - 1]
			var yb: float = tops[i]
			if ya == -INF or yb == -INF or absf(ya - yb) < TRIP:
				continue
			var p := a.lerp(b, (i - 0.5) / n)
			var F := _on_flight(p, 0.4)
			if not F.is_empty() or _on_slope(p):
				continue
			var s0 := _stone_at(a.lerp(b, float(i - 1) / n), near)
			var s1 := _stone_at(a.lerp(b, float(i) / n), near)
			if (not s0.is_empty() and s0[0] >= ya - 0.001 and s0[0] > yb + HIGH) or (not s1.is_empty() and s1[0] >= yb - 0.001 and s1[0] > ya + HIGH):
				continue                                               # (the side of a wall: told as a wall)
			trips[li] = maxf(trips.get(li, 0.0), absf(ya - yb))
	P["over"] = snappedf(over, 0.01)
	if "gap" in looks and gap >= 0.08:
		_fault(P, "gap", gap, "%.2f m2, %.1f m at the widest" % [gap, gap_long])
	if "overlap" in looks and over >= 0.15:
		_fault(P, "overlap", over, "%.1f m2, one up to %.2f m over the other" % [over, over_high])
	if "step" in looks and trips.size() >= maxi(2, lines.size() / 4):
		_fault(P, "step", trips.values().max(), "%.2f m high over %d of %d lines" % [trips.values().max(), trips.size(), lines.size()])
	if slab > 0.1:
		_fault(P, "other slabs", slab, "%.1f m2" % slab)
	if "stones" in looks:
		var low := {}
		var high := {}
		for id in across:
			if across[id][1] == "threshold" and across[id][0] < 0.1:
				continue
			if across[id][0] > HIGH:
				high[across[id][1]] = high.get(across[id][1], 0) + 1
			else:
				low[across[id][1]] = low.get(across[id][1], 0) + 1
		var nl: int = low.values().reduce(func(x, y): return x + y, 0)
		var nh: int = high.values().reduce(func(x, y): return x + y, 0)
		if nl >= 2:
			_fault(P, "stones across", nl, "%d stones (%s), up to %.2f m over the paving" % [nl, _whose(low), across.values().filter(func(e): return e[0] <= HIGH).map(func(e): return e[0]).max()])
		if nh >= 1:
			_fault(P, "wall across", nh, "%d stones (%s), up to %.2f m high" % [nh, _whose(high), across.values().map(func(e): return e[0]).max()])


func _whose(d: Dictionary) -> String:
	return ", ".join(d.keys().map(func(k): return "%s %d" % [k, d[k]]))


func _on_slope(p: Vector2) -> bool:
	for S in slopes:
		if Geometry2D.is_point_in_polygon(p, S.poly):
			return true
	return false


## The height of the paving nearest to a stone that lies on none.
func _beside_y(p: Vector2, near: float, other: float) -> float:
	var y := -INF
	for k in 8:
		var pv := _pavings(p + Vector2.from_angle(TAU * k / 8.0) * 0.45, near)
		if not pv.is_empty():
			y = maxf(y, pv[0][0])
	return y if y > -INF else other


## Does a lane's square end stand over, or sink into, what it runs on to? e = its end, t = its way out.
func _square_end(P: Dictionary, e: Vector2, t: Vector2, near: float) -> void:
	var worst := 0.0
	for k in range(-4, 5):
		var o := t.orthogonal() * (k / 4.0) * (f.plots.half_w - 0.1)
		for off: float in [0.0, 0.25, -0.25]:                      # (a new join may end it a little earlier)
			var a := _pavings(e + o + t * (off - 0.08), near)
			var b := _pavings(e + o + t * (off + 0.08), near)
			if a.is_empty() or b.is_empty() or not _on_flight(e + o, 0.35).is_empty():
				continue
			var d: float = a[0][0] - b[0][0]
			if absf(d) > absf(worst) and (d < 0.0 or not _stone_covers(e + o + t * (off + 0.08), near, a[0][0])):
				worst = d
	if absf(worst) > 0.05:
		_fault(P, "square end", absf(worst), "%.2f m %s" % [absf(worst), "proud" if worst > 0.0 else "under the other's edge"])


func _stone_covers(p: Vector2, near: float, y: float) -> bool:
	var s := _stone_at(p, near)
	return not s.is_empty() and s[0] > y - 0.03


## The side stones of a lane that comes in at c (way = in): is there a hole in them close to the corner? Looks outwards along each side, up to 5 m: a stretch
## of 0.75 to 3.6 m without a stone and with earth beside it, and then the lane's wall. Whose stones stand before the hole does not matter (photo 15: the piazza's).
func _short(P: Dictionary, pts: PackedVector2Array, nrm: PackedVector2Array, i: int, on: int, poly: PackedVector2Array, near: float) -> void:
	for side: float in [1.0, -1.0]:
		var s := 0.0
		var k := i
		var from := -1.0                                           # where the hole begins
		var began := -1.0                                          # where the lane's side leaves the piazza or quay
		var last := Vector2.INF
		var earth := 0
		while k >= 0 and k < pts.size() and s < 5.5:
			var e := pts[k] + nrm[k] * side * f.plots.half_w
			if last != Vector2.INF:
				s += last.distance_to(e)
			last = e
			k += on
			if Geometry2D.is_point_in_polygon(e, poly) or not _on_flight(e, 0.2).is_empty():
				continue
			if began < 0.0:
				began = s
			var has := false
			for q: float in [-0.15, 0.0, 0.15]:
				var st := _stone_at(e + nrm[k - on] * side * q, near)
				has = has or (not st.is_empty() and not _is_tread(st[1]))
			var out := e + nrm[k - on] * side * 0.45
			if has:
				if from >= 0.0 and earth >= 2 and s - from > 0.75 and s - from < 3.6 and from - began < 1.6:
					_fault(P, "wall stops short", s - from, "a hole of %.1f m, %.1f m from the corner, %s side" % [s - from, from - began, "left" if side > 0 else "right"])
				from = -1.0
				earth = 0
			else:
				if from < 0.0:
					from = s
				if _pavings(out, near).is_empty() and not _in_house(out):
					earth += 1


# ---------------------------------------------------------------- lanes: with lanes, piazzas and quays

func _shapes() -> Array:
	var out := []
	for i in f.services.size():
		var s: Dictionary = f.services[i]
		if s.has("site"):
			continue
		if s.has("pad_y"):
			out.append({"what": "piazza", "at": s.at, "poly": f.ramps()._edge(s), "y": float(s.pad_y) + 0.05, "no": i})
		elif str(s.kind) == "quay":
			out.append({"what": "quay", "at": s.at, "poly": PackedVector2Array(s.poly), "y": float(s.y_deck), "no": i})
	return out


func _lanes() -> void:
	var lines: Array = f.plots.lines
	var hw := f.plots.half_w
	var seen := []
	for i in lines.size():
		var A: PackedVector2Array = lines[i].pts
		if A.size() < 2:
			continue
		for j in lines.size():
			if i == j or (lines[j].pts as PackedVector2Array).size() < 2:
				continue
			var B: PackedVector2Array = lines[j].pts
			for end in ([] if lines[i].closed else [0, 1]):           # an end that comes to another lane
				var e := A[0] if end == 0 else A[-1]
				var t := (A[1].direction_to(A[0]) if end == 0 else A[-2].direction_to(A[-1]))
				var k := _nearest(B, e)
				if B[k].distance_to(e) > hw + 1.5 or absf(f.lane_ys[i][0 if end == 0 else -1] - f.lane_ys[j][k]) > FAR or _have(seen, i, j, e):
					continue
				seen.append([i, j, e])
				var bw := B[maxi(0, k - 1)].direction_to(B[mini(B.size() - 1, k + 1)])
				var P := _place("lane with lane", "lane %d end, lane %d" % [i, j], e, t, f.lane_ys[i][0 if end == 0 else -1] + 0.05, f.lane_ys[j][k] + 0.05, rad_to_deg(acos(clampf(absf(t.dot(bw)), 0.0, 1.0))))
				_walk(P, _lines(e, t, hw + 1.5, minf(hw, 0.8), hw), P.ya, ["gap", "overlap", "step", "stones"])
				if k > 2 and k < B.size() - 3:                        # and along the other one, past the opening
					_walk_more(P, _lines(B[k], bw, hw + 1.0, hw + 1.0, hw), P.ya, ["step", "stones"])
				_square_end(P, e, t, P.ya)
			if j > i:                                                # two that cross
				for a in range(2, A.size() - 3):
					for b in range(2, B.size() - 3):
						if A[a].distance_squared_to(B[b]) > 1.0:
							continue
						var x = Geometry2D.segment_intersects_segment(A[a], A[a + 1], B[b], B[b + 1])
						if x == null or _have(seen, i, j, x) or absf(f.lane_ys[i][a] - f.lane_ys[j][b]) > FAR:
							continue
						seen.append([i, j, x])
						var t := A[a].direction_to(A[a + 1])
						var bw := B[b].direction_to(B[b + 1])
						var P := _place("lane with lane", "lanes %d and %d cross" % [i, j], x, t, f.lane_ys[i][a] + 0.05, f.lane_ys[j][b] + 0.05, rad_to_deg(acos(clampf(absf(t.dot(bw)), 0.0, 1.0))))
						_walk(P, _lines(x, t, hw + 1.0, hw + 1.0, hw), P.ya, ["gap", "overlap", "step", "stones"])
						_walk_more(P, _lines(x, bw, hw + 1.0, hw + 1.0, hw), P.ya, ["step", "stones"])
	for i in lines.size():
		for S in _shapes():
			_lane_and_shape(i, S)


func _walk_more(P: Dictionary, lines: Array, near: float, looks: Array) -> void:
	var was: Dictionary = P.faults.duplicate()
	var over = P.get("over", 0.0)
	P.faults = {}
	_walk(P, lines, near, looks)
	for k in was:
		_fault(P, k, was[k][0], was[k][1])
	P["over"] = maxf(over, P.over)


func _have(seen: Array, i: int, j: int, at: Vector2) -> bool:
	return seen.any(func(e): return (e[0] == i and e[1] == j or e[0] == j and e[1] == i) and (e[2] as Vector2).distance_to(at) < 3.0)


static func _nearest(pts: PackedVector2Array, p: Vector2) -> int:
	var best := 0
	for i in pts.size():
		if pts[i].distance_squared_to(p) < pts[best].distance_squared_to(p):
			best = i
	return best


func _lane_and_shape(li: int, S: Dictionary) -> void:
	var L: Dictionary = f.plots.lines[li]
	var pts: PackedVector2Array = L.pts
	var nrm: PackedVector2Array = L.nrm
	var ys: PackedFloat32Array = f.lane_ys[li]
	var poly: PackedVector2Array = S.poly
	var ring := Array(poly)
	var hw := f.plots.half_w
	if poly.size() < 3 or pts.size() < 3:
		return
	var close := PackedByteArray()
	var inside := PackedByteArray()
	var any := false
	var box := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		box = box.expand(q)
	box = box.grow(hw + 2.0)
	for i in pts.size():
		var into := box.has_point(pts[i]) and Geometry2D.is_point_in_polygon(pts[i], poly)
		var far := 0.0 if into else (Quay.away(ring, pts[i]) if box.has_point(pts[i]) else INF)
		var end: bool = not L.closed and (i == 0 or i == pts.size() - 1)
		inside.append(1 if into else 0)
		close.append(1 if (into or far < hw + 0.4 or (end and far < hw + 1.5)) and absf(ys[i] + 0.05 - float(S.y)) < FAR else 0)
		any = any or close[i] == 1
	if not any:
		return
	var who := "lane %d, %s %d" % [li, S.what, S.no]
	var i := 0
	while i < pts.size():
		if close[i] == 0:
			i += 1
			continue
		var j := i
		while j + 1 < pts.size() and close[j + 1] == 1:
			j += 1
		var came := false
		for k in range(maxi(i, 1), j + 1):                          # where its middle goes in or out over the edge
			if inside[k] == inside[k - 1]:
				continue
			came = true
			var into := inside[k] == 1
			var c := (pts[k] + pts[k - 1]) * 0.5
			for e in poly.size():
				var x = Geometry2D.segment_intersects_segment(pts[k - 1], pts[k], poly[e], poly[(e + 1) % poly.size()])
				if x != null:
					c = x
			_mouth(li, S, who, c, pts[k - 1].direction_to(pts[k]) * (1.0 if into else -1.0), k - 1 if into else k, -1 if into else 1, ys[k - 1 if into else k] + 0.05)
		if not came:
			for end in ([] if L.closed else [0, pts.size() - 1]):    # it ends just before the edge
				if end >= i and end <= j and inside[end] == 0:
					var t := pts[1].direction_to(pts[0]) if end == 0 else pts[-2].direction_to(pts[-1])
					var hit = null
					for e in poly.size():
						var x = Geometry2D.segment_intersects_segment(pts[end], pts[end] + t * (hw + 1.6), poly[e], poly[(e + 1) % poly.size()])
						if x != null and (hit == null or (x as Vector2).distance_to(pts[end]) < (hit as Vector2).distance_to(pts[end])):
							hit = x
					if hit != null:
						came = true
						_mouth(li, S, who + " (stops before it)", hit, t, end, 1 if end == 0 else -1, ys[end] + 0.05)
		if not came or j - i > 14:                                  # it runs along the edge
			_along(li, S, who, i, j, inside)
		i = j + 1


## A lane that goes in over the edge of a piazza or a quay at c; way = in; k, on: its points from there outwards.
func _mouth(li: int, S: Dictionary, who: String, c: Vector2, way: Vector2, k: int, on: int, ya: float) -> void:
	var hw := f.plots.half_w
	var edge := Vector2.ZERO
	var near := INF
	for e in (S.poly as PackedVector2Array).size():
		var a: Vector2 = S.poly[e]
		var b: Vector2 = S.poly[(e + 1) % S.poly.size()]
		var d := Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c)
		if d < near and a.distance_to(b) > 0.05:
			near = d
			edge = a.direction_to(b)
	if places.any(func(P): return P.kind == "lane with " + S.what and P.who.begins_with(who.split(" (")[0]) and (P.at as Vector2).distance_to(c) < 1.5):
		return
	var P := _place("lane with " + S.what, who, c, way, ya, S.y, rad_to_deg(acos(clampf(absf(way.dot(edge)), 0.0, 1.0))))
	var looks := ["gap", "overlap", "step", "stones"]
	if absf(ya - float(S.y)) > 0.35 and _on_flight(c, 2.2).is_empty() and not [0.0, 0.8, 1.6].any(func(d): return _on_slope(c + way * d) or _on_slope(c - way * d)):
		looks = ["overlap"]                                    # one simply ends above the other: no way down here, so a wall is right
		P["no way"] = true
	_walk(P, _lines(c, way, 2.0, 1.6, hw), (ya + float(S.y)) * 0.5, looks)
	var pts: PackedVector2Array = f.plots.lines[li].pts
	for end: int in [0, -1]:
		if not f.plots.lines[li].closed and pts[end].distance_to(c) < 14.0 and (Geometry2D.is_point_in_polygon(pts[end], S.poly) or pts[end].distance_to(c) < 2.0):
			_square_end(P, pts[end], pts[1].direction_to(pts[0]) if end == 0 else pts[-2].direction_to(pts[-1]), S.y)
			if Geometry2D.is_point_in_polygon(pts[end], S.poly):
				P["runs in"] = snappedf(pts[end].distance_to(c), 0.1)
	_short(P, pts, f.plots.lines[li].nrm, k, on, S.poly, ya)


## A lane that runs along the edge of a piazza or a quay.
func _along(li: int, S: Dictionary, who: String, i: int, j: int, inside: PackedByteArray) -> void:
	var pts: PackedVector2Array = f.plots.lines[li].pts
	var poly: PackedVector2Array = S.poly
	var ys: PackedFloat32Array = f.lane_ys[li]
	var mid := (i + j) / 2
	var lines := []
	var steep := 0.0
	for k in range(i, j + 1):
		if inside[k] == 1:
			continue
		var q := _on_edge(poly, pts[k])
		if q.distance_to(pts[k]) < 0.2:
			continue
		var way := pts[k].direction_to(q)
		lines.append([q - way * minf(1.0, q.distance_to(pts[k])), q + way * 0.8])
		steep = maxf(steep, absf(ys[k] + 0.05 - float(S.y)))
	if lines.size() < 3:
		return
	var P := _place("lane beside " + S.what, who + ", %.0f m" % ((j - i) * 0.5), pts[mid], pts[mid].direction_to(_on_edge(poly, pts[mid])), ys[mid] + 0.05, S.y, 0.0)
	P["most apart"] = snappedf(steep, 0.01)
	_walk(P, lines, (ys[mid] + 0.05 + float(S.y)) * 0.5, ["gap", "overlap"])


static func _on_edge(poly: PackedVector2Array, p: Vector2) -> Vector2:
	var best := poly[0]
	for e in poly.size():
		var q := Geometry2D.get_closest_point_to_segment(p, poly[e], poly[(e + 1) % poly.size()])
		if q.distance_squared_to(p) < best.distance_squared_to(p):
			best = q
	return best


# ---------------------------------------------------------------- piazzas and quays that touch

func _edges() -> void:
	var all := _shapes()
	for i in all.size():
		for j in range(i + 1, all.size()):
			var A: Dictionary = all[i]
			var B: Dictionary = all[j]
			if absf(float(A.y) - float(B.y)) > FAR or (A.at as Vector2).distance_to(B.at) > 160.0:
				continue
			var run := []                                             # where A's edge lies within a metre of B: [spot, way over to B]
			var pa: PackedVector2Array = QuayStone.outward(A.poly)
			for e in pa.size():
				var a := pa[e]
				var b := pa[(e + 1) % pa.size()]
				var n := maxi(1, roundi(a.distance_to(b) / 0.4))
				for k in n:
					var p := a.lerp(b, (k + 0.5) / n)
					var q := _on_edge(B.poly, p)
					if q.distance_to(p) < 1.0 or Geometry2D.is_point_in_polygon(p, B.poly):
						var o := Vector2(a.direction_to(b).y, -a.direction_to(b).x)
						run.append([p - o * 0.8, p + o * minf(1.8, q.distance_to(p) + 0.9)])
			if run.size() < 2:
				continue
			var kind := "%s with %s" % ([A.what, B.what] if A.what == "piazza" else [B.what, A.what])
			var level := absf(float(A.y) - float(B.y)) < 0.3
			var mid: Array = run[run.size() / 2]
			var P := _place(kind, "%s %d, %s %d, along %.0f m" % [A.what, A.no, B.what, B.no, run.size() * 0.4], (mid[0] + mid[1]) * 0.5, (mid[0] as Vector2).direction_to(mid[1]), A.y, B.y, 0.0)
			_walk(P, run, (float(A.y) + float(B.y)) * 0.5, ["gap", "overlap", "step", "stones"] if level else ["gap", "overlap"])


# ---------------------------------------------------------------- piers, ramps

func _piers() -> void:
	var all := _shapes()
	for s in f.services:
		if not str(s.kind) in ["pier", "dock"] or s.has("site"):
			continue
		var L := Piers.line_of(s, PlotField.dock_length() - Piers.head())
		var at: Vector2 = L.at
		var d: Vector2 = L.dir
		var y := float(PlotField.harbour_cfg().deck_above_water)
		var with := ""
		var yb := y
		var near := 3.0
		for S in all:
			var far := 0.0 if Geometry2D.is_point_in_polygon(at, S.poly) else _on_edge(S.poly, at).distance_to(at)
			if far < near and absf(float(S.y) - y) < FAR:
				near = far
				with = S.what
				yb = S.y
		if with != "quay":
			for li in f.plots.lines.size():
				var k := _nearest(f.plots.lines[li].pts, at)
				var far: float = (f.plots.lines[li].pts[k] as Vector2).distance_to(at) - f.plots.half_w
				if far < near and absf(f.lane_ys[li][k] - y) < FAR:
					near = far
					with = "lane"
					yb = f.lane_ys[li][k] + 0.05
		if with == "":
			continue
		var P := _place("pier with quay" if with == "quay" else "pier with lane or piazza", "%s, %s %.1f m off" % [s.kind, with, maxf(0.0, near)], at, -d, y, yb, 0.0)
		_walk(P, _lines(at, -d, 0.8, near + 1.6, 1.2), y, ["gap", "overlap", "step", "stones"])


func _ramps() -> void:
	for S in slopes:
		var pts: Array = S.way[0]
		var ys: Array = S.way[1]
		var n := pts.size()
		if n < 2:
			continue
		for end in [0, n - 1]:                                     # each end that meets paving
			var e: Vector2 = pts[end]
			var t: Vector2 = (pts[1] as Vector2).direction_to(e) if end == 0 else (pts[-2] as Vector2).direction_to(e)
			var got := ""
			for d: float in [0.3, 0.7, 1.1, 1.5]:
				for pv in _pavings(e + t * d, ys[end]):
					if pv[1] != "ramp" or not _on_slope(e + t * d):
						got = pv[1]
						break
				if got != "":
					break
			if got == "" or got == "ramp":
				continue
			var P := _place("ramp with something", "%s, %s, its %s" % [S.of, got, "head" if ys[end] >= ys[n - 1 - end] else "foot"], e, t, ys[end], ys[end], 0.0)
			_walk(P, _lines(e, t, 0.8, 1.3, maxf(0.6, float(S.wide) * 0.5 - 0.1)), ys[end], ["gap", "overlap", "step", "stones"])
	for s in f.services:                                       # a boat ramp in a quay's edge
		if str(s.kind) == "slipway" and not s.has("site"):
			var d: Vector2 = (s.get("dir", Vector2.RIGHT) as Vector2).normalized()
			var y := float(PlotField.harbour_cfg().deck_above_water)
			var q := f.quays().at((s.at as Vector2) - d * 0.8, 0.3)
			if not q.is_empty():
				var P := _place("ramp with something", "boat ramp, quay, its head", s.at, -d, y, float(q.y_deck), 0.0)
				_walk(P, _lines(s.at, -d, 0.2, 1.5, 1.2), y, ["gap", "overlap", "step", "stones"])


# ---------------------------------------------------------------- stairs

func _stairs() -> void:
	for F in flights:
		var name := {"piazza": "a piazza's steps", "quay": "a quay's steps", "way": "steps of a stone way", "lane": "steps in lane %s" % str(F.id)}[F.of] as String
		for head in [true, false]:                                # what is at its head and at its foot?
			var e: Vector2 = F.line[0] if head else F.line[-1]
			var t: Vector2 = (F.line[1] as Vector2).direction_to(e) if head else (F.line[-2] as Vector2).direction_to(e)
			var y: float = F.top if head else F.low
			var got := {}
			for d: float in [0.45, 0.8, 1.2]:
				for o: float in [-0.5, 0.0, 0.5]:
					var pv := _pavings(e + t * d + t.orthogonal() * o * float(F.half), y)
					if not pv.is_empty() and absf(pv[0][0] - y) < 0.5:
						got[pv[0][1]] = got.get(pv[0][1], 0) + 1
			var with := ""
			for k in got:
				if with == "" or got[k] > got[with]:
					with = k
			if with == "" and head and F.of == "piazza":
				with = "piazza"
			if with == F.of and F.of == "lane" or not with in ["piazza", "quay", "lane"]:
				continue
			var P := _place("stairs with " + with, "%s, its %s" % [name, "head" if head else "foot"], e, t, y, y, 0.0)
			_walk(P, _lines(e, t, 0.7, 1.2, float(F.half)), y, ["gap", "overlap", "step", "stones"])
		_sides(F, name)


## Along each side of a flight: is there earth, does it lie over the steps, and is there a stone side between?
func _sides(F: Dictionary, name: String) -> void:
	for side: float in [1.0, -1.0]:
		var earth := 0.0
		var over := 0.0
		var over_most := 0.0
		var open := 0.0
		var where := Vector2.ZERO
		for i in F.line.size() - 1:
			var a: Vector2 = F.line[i]
			var b: Vector2 = F.line[i + 1]
			var n := maxi(1, roundi(a.distance_to(b) / 0.25))
			var o := a.direction_to(b).orthogonal() * side
			for k in n:
				var u := (k + 0.5) / n
				var p := a.lerp(b, u)
				var y := lerpf(F.ys[i], F.ys[i + 1], u) + 0.05
				var each := a.distance_to(b) / n
				var out := p + o * (float(F.half) + 0.45)
				var g := _ground(out)
				if not _pavings(out, y).is_empty() or not f.quays().at(out).is_empty() or absf(g - y) > 0.6 or _in_house(out):
					continue
				earth += each
				where += out * each
				var most := -INF                                       # how far the earth stands over the step's end, a hand and two inside its side
				for q: float in [0.12, 0.3]:
					var at := p + o * (float(F.half) - q)
					var st := _stone_at(at, y)
					most = maxf(most, _ground(at) - (st[0] if not st.is_empty() else y))
				if most > 0.03:
					over += each
					over_most = maxf(over_most, most)
				var has := not is_nan(f.banks.at(p + o * (float(F.half) + 0.2)))      # (piece 4: a side with a bank of earth on it is finished: his own picture has no side stones there)
				for q: float in [-0.1, 0.05, 0.2]:
					var st := _stone_at(p + o * (float(F.half) + q), y)
					has = has or (not st.is_empty() and not _is_tread(st[1]) and st[0] > g - 0.02)
				if not has:
					open += each
		if earth < 0.7:
			continue
		var P := _place("stairs beside dirt", "%s, %s side, %.1f m of earth" % [name, "left" if side > 0.0 else "right", earth], where / earth, Vector2.ZERO, F.top, F.low, 0.0)
		if over > 0.4:
			_fault(P, "dirt over", over, "%.1f m of its side, up to %.2f m deep" % [over, over_most])
		if open > 0.4:
			_fault(P, "no side", open, "%.1f of %.1f m" % [open, earth])


func _in_house(p: Vector2) -> bool:
	for h in f.plots.houses:
		if (h.m as Vector2).distance_squared_to(p) < 400.0 and Geometry2D.is_point_in_polygon(p, PackedVector2Array(h.poly)):
			return true
	return false


func _two_flights() -> void:
	for i in flights.size():
		for j in range(i + 1, flights.size()):
			var A: Dictionary = flights[i]
			var B: Dictionary = flights[j]
			if (A.at as Vector2).distance_to(B.at) > 60.0 or minf(A.top, B.top) < maxf(A.low, B.low) - 0.6:
				continue
			var near := INF
			var at := Vector2.ZERO
			var other := Vector2.ZERO
			for p: Vector2 in A.poly:
				var q := _on_edge(B.poly, p)
				if q.distance_to(p) < near:
					near = q.distance_to(p)
					at = p
					other = q
			for p: Vector2 in B.poly:
				var q := _on_edge(A.poly, p)
				if q.distance_to(p) < near:
					near = q.distance_to(p)
					at = p
					other = q
			var both := 0.0
			for q: PackedVector2Array in Geometry2D.intersect_polygons(A.poly, B.poly):
				both += _drawn_twice(A, B, q)
			if near > 1.5 and both < 0.05:
				continue
			var wa: Vector2 = _down(A, at)[0]
			var wb: Vector2 = _down(B, at)[0]
			var same: bool = A.of == "lane" and B.of == "lane" and A.id == B.id
			var P := _place("stairs with stairs", "%s and %s" % [_flight_name(A), _flight_name(B)] + (" (one lane, a short level piece between)" if same else ""), (at + other) * 0.5, wa, A.top, B.top, rad_to_deg(acos(clampf(wa.dot(wb), -1.0, 1.0))))
			if both >= 0.05:
				_fault(P, "runs into", both, "%.1f m2 of both" % both)
			else:
				_fault(P, "two flights", 1.5 - near, "%.1f m apart" % near)


## Of a place where two flights lie over each other: the part where both are drawn (KA3: a lane's own steps end at the outline of a flight that takes their place).
func _drawn_twice(A: Dictionary, B: Dictionary, q: PackedVector2Array) -> float:
	var all := absf(_area(q))
	if not f.has_method("meets"):
		return all
	var box := Rect2(q[0], Vector2.ZERO)
	for p in q:
		box = box.expand(p)
	var seen := 0
	var gone := 0
	var x := box.position.x + 0.05
	while x < box.end.x:
		var z := box.position.y + 0.05
		while z < box.end.y:
			var p := Vector2(x, z)
			z += 0.1
			if not Geometry2D.is_point_in_polygon(p, q):
				continue
			seen += 1
			for F in [A, B]:
				if F.of == "lane" and f.meets().hidden(int(F.id), p, float(_down(F, p)[1]) - 0.05):
					gone += 1
					break
		x += 0.1
	return all * (1.0 - float(gone) / maxi(1, seen))


func _flight_name(F: Dictionary) -> String:
	return {"piazza": "a piazza's steps", "quay": "a quay's steps", "way": "steps of a stone way", "lane": "lane %s's steps" % str(F.id)}[F.of]


static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		a += p[i].cross(p[(i + 1) % p.size()])
	return a * 0.5


# ---------------------------------------------------------------- the answer

func _say(ms: int) -> void:
	var near := QA.arg("near")
	var list := places
	if near != "":
		var b := near.split_floats(",")
		list = places.filter(func(P): return (P.at as Vector2).distance_to(Vector2(b[0], b[1])) < b[2])
	if not QA.has("quiet"):
		for P in list:
			var words := []
			for k in P.faults:
				words.append("%s: %s" % [k, P.faults[k][1]])
			print("JOIN %s | %s | at %.1f,%.1f | heights %.2f and %.2f | %d degrees | %s%s" % [P.kind, P.who, P.at.x, P.at.y, P.ya, P.yb, roundi(P.angle), "; ".join(words) if not words.is_empty() else "clean",
				((" | runs %.1f m in" % float(P["runs in"])) if P.has("runs in") else "") + (" | no way from one to the other" if P.has("no way") else "")])
	var bad := 0
	var by_fault := {}
	print("JOINS %-26s %6s %6s   %s" % ["", "places", "faulty", "what is wrong"])
	for k in KINDS:
		var of := places.filter(func(P): return P.kind == k)
		if of.is_empty():
			continue
		var faulty := of.filter(func(P): return not P.faults.is_empty())
		bad += faulty.size()
		var c := {}
		for P in of:
			for w in P.faults:
				c[w] = c.get(w, 0) + 1
				by_fault[w] = by_fault.get(w, 0) + 1
		print("JOINS %-26s %6d %6d   %s" % [k, of.size(), faulty.size(), ", ".join(FAULTS.keys().filter(func(w): return c.has(w)).map(func(w): return "%s %d" % [w, c[w]]))])
	print("JOINS %-26s %6d %6d" % ["all", places.size(), bad])
	for w in FAULTS:
		var most := places.filter(func(P): return P.faults.has(w))
		if most.is_empty():
			print("JOINS fault %-18s %4d   (%s)" % [w, 0, FAULTS[w]])
			continue
		most.sort_custom(func(a, b): return a.faults[w][0] > b.faults[w][0])
		var sum := 0.0
		for P in most:
			sum += float(P.faults[w][0])
		print("JOINS fault %-18s %4d   sum %7.1f   (%s) worst at %s" % [w, most.size(), sum, FAULTS[w], ", ".join(most.slice(0, 3).map(func(P): return "%.0f,%.0f" % [P.at.x, P.at.y]))])
	print("JOINS town: %d lanes, %d flights of steps, %d stones gathered, %d ms" % [f.plots.lines.size(), flights.size(), stones.size(), ms])
	if QA.arg("out") != "":
		var out := places.map(func(P):
			var d: Dictionary = P.duplicate()
			d.at = [snappedf(P.at.x, 0.1), snappedf(P.at.y, 0.1)]
			d.way = [snappedf(P.way.x, 0.01), snappedf(P.way.y, 0.01)]
			return d)
		DirAccess.make_dir_recursive_absolute(QA.arg("out").get_base_dir())
		var w := FileAccess.open(QA.arg("out"), FileAccess.WRITE)
		w.store_string(JSON.stringify(out, "\t"))
		w.close()
