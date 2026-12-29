extends RefCounted
## KA3 (27 Dec 2026, Adam's photo 20): the earth beside steps, and beside a lane that lies lower than the hill. What lay over the ends of the steps was the
## hill itself: it is cut away there (the same map of cut ground as under yards and piazzas), and a small bank of the ground's own earth goes from the
## steps up to the hill. In the seam lie gravel (painted by the ground's shader, from the second half of the map of trodden ground), loose stones and dry tufts.
## Only where open earth lies beside the edge: never before a house, a yard, paving or a wall, and never over a tread. Drawing only.
## Numbers: data/steps_bank.json. Used by preload, without a class_name.
##
## The bank is worked out when the hill is cut (PlotField._cut_lanes) and put in the scene in the same moment as the cut, so there is never a hole.
## Each lane's is kept until the lane or something beside it changes.

const NONE := -1e9
const COLS := 7                            # points of one row: under the edge, at it, three up the bank, on the hill, in it

static var cfg := {}
static var _stone_mat: StandardMaterial3D = null
static var _stones := []
static var _slabs := []

var f: PlotField
var root := Node3D.new()
var recs := {}                             # what a lane and its neighbours look like, as one number -> its bank (see _lane)
var _grid := {}                            # square of the cut map -> how high the bank lies there
var _wide := 0
var _flights := {}
var _hill := {}                            # (while one lane is worked out: the drawn hill at the spots asked for)
var made := 0                              # lanes worked out afresh the last time (for checks)


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/steps_bank.json"))


func _init(field: PlotField) -> void:
	ready()
	f = field
	root.name = "Banks"


## How ragged the ends of a lane's steps are (StoneWall.step).
static func ragged() -> Array:
	ready()
	return cfg.ragged


## Soft noise, -1 to 1.
static func noise(x: float, s: int) -> float:
	var i := floori(x)
	var a := float(hash([i, s]) % 1000) / 500.0 - 1.0
	var b := float(hash([i + 1, s]) % 1000) / 500.0 - 1.0
	var u := x - i
	return lerpf(a, b, u * u * (3.0 - 2.0 * u))


## How high the bank lies at a spot, or NAN where there is none.
func at(p: Vector2) -> float:
	if _grid.is_empty():
		return NAN
	var mr := PlotField.maps_rect()
	var m := PlotField.map_spot(p)
	if is_inf(m.x) or not mr.has_point(m):
		return NAN
	var q := (m - mr.position) / PlotField.CUT_CELL - Vector2(0.5, 0.5)
	var ix := floori(q.x)
	var iz := floori(q.y)
	var sum := 0.0
	var by := 0.0
	for k in 4:
		var c := (iz + (k >> 1)) * _wide + ix + (k & 1)
		if _grid.has(c):
			var w := (q.x - ix if k & 1 else 1.0 - q.x + ix) * (q.y - iz if k >> 1 else 1.0 - q.y + iz)
			sum += float(_grid[c]) * w
			by += w
	return sum / by if by > 0.45 else NAN


# ---------------------------------------------------------------- where it lies

## Everything beside lanes on one island that is no open earth, by squares (PlotField._note_beside).
## O1: a quay is not in it: a bank goes right up to the back of its wall (_quay). It kept 0.3 m away, and at the corner between the wall and a road that comes down
## to the quay a stump of the hill stood on.
func _solid(isle: int, M: Dictionary) -> Dictionary:
	var out := f._beside_lanes(true, M)
	for sv in f.services:
		if PlotField.isle_at(sv.at) != isle:
			continue
		if not (sv.get("land", []) as Array).is_empty():
			f._note_beside(out, PackedVector2Array(sv.land))
	for q: PackedVector2Array in f.feet().gaps():
		if PlotField.isle_at(q[0]) == isle:
			f._note_beside(out, q)
	for F in f.meets().flights_of(isle):
		if F.kind != "lane steps":
			var n := (F.way as Vector2).orthogonal() * (float(F.half) + 0.35)
			var a: Vector2 = (F.top as Vector2) - (F.way as Vector2) * 0.3
			var b: Vector2 = (F.top as Vector2) + (F.way as Vector2) * (float(F.long) + 0.3)
			f._note_beside(out, PackedVector2Array([a - n, a + n, b + n, b - n]))
	var M_ := f.meets()
	for m in M_.surf.size():                                   # the block at each corner of an opening
		if M_.surf[m].has("firm") and M_.surf[m].k != "quay" and PlotField.isle_at((M_.surf[m].poly as PackedVector2Array)[0]) == isle:
			for o: Array in M_.blocks(m):
				var c := (o[0] as Vector2) + (o[2] as Vector2) * 0.2
				f._note_beside(out, PackedVector2Array([c + Vector2(-0.35, -0.35), c + Vector2(0.35, -0.35), c + Vector2(0.35, 0.35), c + Vector2(-0.35, 0.35)]))
	return out


## Cut the hill away beside the lanes and over every flight of steps, in `map` (PlotField.cut).
## faces (scripts/cut_face.gd) = who closes the cuts: it is told where they are and how high the bank or the steps lie there.
## O4 (28 Dec 2026): a little in each picture (scripts/pace.gd, job "cut", begun as number me). Nothing is seen of it, and nobody else goes by it, until put().
## Gives back false when it was given up half-way.
func cut(map: PackedByteArray, faces, me: int) -> bool:
	made = 0
	var grid := {}
	var mr := PlotField.maps_rect()
	_wide = int(mr.size.x / PlotField.CUT_CELL)
	var kept := {}
	var by_isle := {}
	var rec_of := f.meets()
	for isle in f.marks.by:
		for li: int in f.marks.by[isle].lanes:
			if li >= f.lane_ys.size() or li >= f.plots.lines.size() or (f.plots.lines[li].pts as PackedVector2Array).size() < 2:
				continue
			if f.pace.over() and await f.pace.gone("cut", me):
				return false
			if not by_isle.has(isle):
				by_isle[isle] = _solid(isle, f.marks.by[isle])
			var key := hash([_key(li, by_isle[isle]), rec_of.edge_key(rec_of.number(li))])
			var r: Dictionary = recs.get(key, _ahead.get(key, {}))
			if r.is_empty():
				made += 1
				r = await _lane(li, by_isle[isle], rec_of, me)
				if r.is_empty():
					return false
				_ahead[key] = r
			kept[key] = r
			var cells: PackedInt32Array = r.cells
			var ys: PackedFloat32Array = r.ys
			for k in cells.size():
				grid[cells[k]] = ys[k]
			for c: int in r.gone:
				map[c] = 255
			if faces != null and not faces.has(key):
				var at_ := PackedFloat32Array()
				for c: int in r.gone:
					at_.append(grid[c])
				faces.say(key, r.gone, at_, _wide)
	_next = [kept, grid]
	_over_flights(map, rec_of, faces)
	return true


var _ahead := {}                           # O4: banks worked out in a cut that is not in place yet (or was given up: the next one finds them here)
var _next := []                            # O4: what recs and _grid will be


## O4: the cut is in place: its banks with it, and the earth of those that are no more goes.
func put() -> void:
	for k in recs:
		if not _next[0].has(k) and recs[k].node != null:
			recs[k].node.queue_free()
	recs = _next[0]
	_grid = _next[1]
	_next = []
	for k in _ahead:
		if not recs.has(k) and _ahead[k].node != null:
			_ahead[k].node.free()
	_ahead = {}
	for k in recs:
		if (recs[k].node as Node3D).get_parent() == null:
			root.add_child(recs[k].node)


## What a lane's bank is worked out from, as one number.
func _key(li: int, solid: Dictionary) -> int:
	var L: Dictionary = f.plots.lines[li]
	var all := [cfg, L.pts, L.nrm, bool(L.get("cart", false)), f.lane_ys[li], f.lane_tilt.get(li, []), f.ramps().lane_ramp(li), PlotField.maps_rect(), f.walls_near, f.plots.half_w]
	var seen := {}
	for p: Vector2 in L.pts:
		var k := Vector2i(floori(p.x / 4.0), floori(p.y / 4.0))
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				seen[k + Vector2i(dx, dz)] = true
	for k in seen:
		if solid.has(k):
			all.append(solid[k])
	var box := Rect2(L.pts[0], Vector2.ZERO)
	for p: Vector2 in L.pts:
		box = box.expand(p)
	box = box.grow(5.0)
	for o in f.plots.lines.size():                             # another lane that runs by
		if o != li:
			var by := false
			for p: Vector2 in f.plots.lines[o].pts:
				by = by or box.has_point(p)
			if by:
				all.append(f.plots.lines[o].pts)
	for y in f.yards:
		if box.has_point(y.poly[0]):
			all.append(y)
	for P in Levelling.pads + Levelling.stands:
		if box.grow(float(P.r)).has_point(P.at):
			all.append(P)
	return hash(all)


## The hill as it is drawn beside a lane. (Under the cliffs' rock the ground gives way, but not this near to a lane: the rock makes room there,
## shaders/cliff_gone.gdshaderinc. When a town is just being loaded that is not known yet, so what it has given way is put back.)
func _h(p: Vector2) -> float:
	var g := DrawnGround.at(p)
	return g.x + g.z


## Is it no open earth at p?
func _shut(p: Vector2, solid: Dictionary, M) -> bool:
	if not (M.at(p) as Array).is_empty() or f._paved_beside(solid, p) or f.cut_at(p):      # (by the lanes' own lines, its own too: plots.lane_at() goes by squares)
		return true
	return not Terraces.walls_at(p).is_empty() or f.gaps().covers(p)      # (N14, N15: a filled gap has its own floor)


## O1: the quay that p lies on (its number among the surfaces), or -1.
func _quay(p: Vector2, M) -> int:
	var n: int = M.paving_at(p)
	return n if n >= 0 and M.surf[n].k == "quay" else -1


## O1: does a lane come on to a quay at its height? (Where the quay's own flight or a wall stands there, that fills the corner.)
func _level(li: int, quay: int, M) -> bool:
	return M.gates_of(quay).any(func(g): return int(g.get("li", -1)) == li and g.how == "level")


## O1: a lane's edge that goes on to a quay between `from` (outside) and `to`: the bank goes round the corner to the back of the quay's wall, as rows like the spokes of a fan.
## Without them the hill stood on between the bank's end and the wall. [] where the quay's edge runs to the lane at a sharp angle: there the bank narrows by itself.
func _round_corner(li: int, from: Vector2, to: Vector2, n: Vector2, y: float, s: float, quay: int, solid: Dictionary, M, side: float, out: Dictionary) -> Array:
	var rows := []
	if not _level(li, quay, M):
		return rows
	var P: PackedVector2Array = M.surf[quay].poly
	for k in P.size():
		var b := P[(k + 1) % P.size()]
		var x = Geometry2D.segment_intersects_segment(from, to, P[k], b)
		if x == null:
			continue
		var t := P[k].direction_to(b)
		t = t if t.dot(n) > 0.0 else -t
		if t.dot(to - from) <= 0.0:
			return []
		var turn := n.angle_to(t)
		var many := maxi(1, ceili(absf(turn) / 0.3))
		for q in many + 1:
			var row = _row(li, x, n.rotated(turn * q / many), y, s + 0.1 * q, false, 0.0, solid, M, side, out, INF, 0.0, 2)
			if row == null:
				break
			row["fan"] = true
			rows.append(row)
		return rows
	return rows


## O1: a road's last piece ends where its middle meets a quay's edge. On the side where that edge falls away its own edge has some way to go yet: the bank goes on there
## in a straight line, and round the corner. e = the edge at the road's end, way = straight on.
func _to_quay(li: int, e: Vector2, way: Vector2, n: Vector2, y: float, s: float, solid: Dictionary, M, side: float, out: Dictionary) -> Array:
	var mid := e - n * f.plots.half_w + way * 0.4
	var quay := _quay(mid, M)
	if quay < 0 or _quay(e, M) >= 0 or not _level(li, quay, M):
		return []
	var far := 0.05
	while _quay(e + way * far, M) != quay:
		far += 0.05
		if far > 3.0:
			return []
	var rows := []
	var many := maxi(1, roundi(far / float(cfg.bank.every)))
	for q in range(1, many):
		var row = _row(li, e + way * (far * q / many), n, y, s + far * q / many, false, 0.0, solid, M, side, out, INF, 0.0, 1)
		rows.append(row)
	var fan := _round_corner(li, e, e + way * far, n, y, s + far, quay, solid, M, side, out)
	rows.append_array(fan)
	return rows


## One lane's: {"cells", "ys": the squares under its banks and how high they lie, "gone": where the hill is not drawn, "runs": each a list of rows, "seam": spots along
## the edges with open earth, "node"}. A row = {"e" (the edge), "n" (out), "y" (the earth at the edge), "w" (how wide), "top" (the hill there), "s" (metres along), "st" (beside steps)}.
## (O4: {} = given up half-way.)
func _lane(li: int, solid: Dictionary, M, me: int) -> Dictionary:
	var B: Dictionary = cfg.bank
	var L: Dictionary = f.plots.lines[li]
	var pts: PackedVector2Array = L.pts
	var nrm: PackedVector2Array = L.nrm
	var ys: PackedFloat32Array = f.lane_ys[li]
	var tilt: PackedFloat32Array = f.lane_tilt.get(li, PackedFloat32Array())
	var ramp := f.ramps().lane_ramp(li)
	var hw := f.plots.half_w
	var out := {"cells": PackedInt32Array(), "ys": PackedFloat32Array(), "gone": PackedInt32Array(), "runs": [], "seam": [], "node": null, "solid": solid}
	var cart := bool(L.get("cart", false))
	var rise := float(LaneStone.cfg.stairs.rise)
	var wall := float(LaneStone.cfg.wall_from)
	var wall_out := float(LaneStone.cfg.wall_out)
	var stepped := PackedByteArray()
	for i in pts.size() - 1:
		stepped.append(1 if not cart and absf(ys[i + 1] - ys[i]) > PlotField.STEP_GRADE * maxf(pts[i].distance_to(pts[i + 1]), 0.01) and not (i < ramp.size() and ramp[i] == 1) else 0)
	for side: float in [1.0, -1.0]:
		var rows := []                                         # null where there is no bank
		var s := 0.0
		var last := []                                         # O1: [the edge at the row before, is that on a quay]
		var closed := pts[0].distance_to(pts[-1]) < 0.01
		if not closed:
			var on_to := _to_quay(li, pts[0] + nrm[0] * side * hw, pts[1].direction_to(pts[0]), nrm[0] * side, ys[0], 0.0, solid, M, side, out)
			on_to.reverse()
			for r in on_to:
				if r != null:
					r.s = -float(r.s)
			rows.append_array(on_to)
		for i in pts.size() - 1:
			var long := pts[i].distance_to(pts[i + 1])
			var cuts := maxi(1, roundi(long / float(B.every)))
			var st := stepped[i] == 1
			var sub := maxi(1, ceili(absf(ys[i + 1] - ys[i]) / rise))
			if f.pace.over() and await f.pace.gone("cut", me):
				return {}
			for c in cuts + (1 if i == pts.size() - 2 else 0):
				var u := float(c) / cuts
				var n := nrm[i].lerp(nrm[i + 1], u).normalized() * side
				var e := pts[i].lerp(pts[i + 1], u) + n * hw
				var y := lerpf(ys[i], ys[i + 1], u)
				if absf(ys[i + 1] - ys[i]) > float(PlotField.Meets.cfg.jump) * maxf(pts[i].distance_to(pts[i + 1]), 0.01):      # (its last bit under a flight of steps: nothing is walked on there, and a bank down along it was a trench)
					rows.append(null)
					continue
				if not st and not tilt.is_empty():
					y += side * hw * lerpf(tilt[i], tilt[i + 1], u)
				var on := _quay(e, M)
				if not last.is_empty() and (on >= 0) != (last[1] >= 0):
					var fan := _round_corner(li, last[0] if on >= 0 else e, e if on >= 0 else last[0], n, y, 0.0, maxi(on, last[1]), solid, M, side, out)
					for q in fan.size():
						fan[q].s = s + long * u + 0.1 * (q if on >= 0 else -q)
					if on < 0:
						fan.reverse()
					rows.append_array(fan)
				last = [e, on]
				rows.append(_row(li, e, n, y, s + long * u, st, absf(ys[i + 1] - ys[i]) / sub, solid, M, side, out, wall, wall_out))
			s += long
		if not closed:
			rows.append_array(_to_quay(li, pts[-1] + nrm[-1] * side * hw, pts[-2].direction_to(pts[-1]), nrm[-1] * side, ys[-1], s, solid, M, side, out))
		_even(rows)
		var i := 0
		while i < rows.size():
			var j := i
			while j < rows.size() and rows[j] != null:
				j += 1
			if j - i >= 3:
				var run := rows.slice(i, j)
				run[0]["end"] = true
				run[-1]["end"] = true
				for r: Dictionary in run:                              # O1: at its two ends the bank goes over into the hill: it broke off there, with a ledge like a dark slit in the ground
					var near := minf(float(r.s) - float(run[0].s), float(run[-1].s) - float(r.s))
					if near < float(B.fade):
						r["fade"] = near / float(B.fade)
				_cells(run, li, out)
				out.runs.append(run)
			i = maxi(j, i + 1)
	return out


func _row(li: int, e: Vector2, n: Vector2, y: float, s: float, st: bool, rise: float, solid: Dictionary, M, side: float, out: Dictionary, wall: float, wall_out: float, past := 0):      # past: O1: 1 = beyond the lane's end, 2 = round a corner
	var B: Dictionary = cfg.bank
	var over := _h(e + n * 0.15) - y
	if over < -0.35:                                           # (far below: a wall stands there)
		return null
	if y + 0.05 - minf(PlotField.height(e.x + n.x * wall_out, e.y + n.y * wall_out), PlotField.height(e.x + n.x * 0.12, e.y + n.y * 0.12)) > wall:      # a wall stands there (PlotField._lanes_of)
		return null
	var some := over >= float(B.from_steps if st else B.from_level)
	if not some and out.seam.size() > 0 and (out.seam[-1][0] as Vector2).distance_to(e) < 0.4:      # (for the gravel alone a look every half metre will do)
		return null
	var code: Array = M.code_at(M.number(li), e, n, y) if over > 0.0 else []
	if past == 0 and not code.is_empty() and code[0] == M.OPEN and M.surf[code[1]].has("firm"):      # O1: between a road and a quay that meet at a slant: paved right across, so the hill does not stand on there
		_paved_over(e, n, y, code[1], M, out)
		return null
	if past == 0 and (_shut(e + n * 0.15, solid, M) or _shut(e + n * 0.32, solid, M) and _quay(e + n * 0.32, M) < 0):
		return null
	if past == 0 and (code if not code.is_empty() else M.code_at(M.number(li), e, n, y))[0] != M.EARTH:         # (a sliver that is paved over, an opening, a drop to what lies below)
		return null
	out.seam.append([e, n, st])
	if not some:
		return null
	var W: Array = B.steps if st else B.level
	var no := li * 2 + (1 if side > 0.0 else 0)
	var w := minf(float(W[0]) + float(W[1]) * maxf(over, 0.0) + float(W[2]) * noise(s * 0.9, 11 + no), float(B.most))
	var d := 0.5 if _quay(e + n * 0.32, M) < 0 or past == 2 else 0.32
	var by_quay := past == 2
	while d < w + 0.3:                                         # as wide as there is room
		if _shut(e + n * d, solid, M):
			if _quay(e + n * d, M) >= 0:                       # O1: right up to its wall
				if past == 2:
					d += 0.2
					continue
				by_quay = true
				while _quay(e + n * (d - 0.04), M) >= 0:
					d -= 0.04
				w = minf(w, d)
			else:
				w = minf(w, d - 0.22)
			break
		d += 0.2
	if w < (float(B.least) if not by_quay else 0.1):
		return null
	return {"e": e, "n": n, "y": y + (0.05 - rise * 0.5 - float(B.low) if st else 0.035), "w": w, "s": s, "st": st, "over": over, "no": no, "quay": by_quay}


## O1: the squares between a lane's edge and the piazza's or quay's it is open to: the hill is not drawn there.
func _paved_over(e: Vector2, n: Vector2, y: float, other: int, M, out: Dictionary) -> void:
	var mr := PlotField.maps_rect()
	var sh := PlotField.map_spot(e) - e - mr.position
	if is_inf(sh.x):
		return
	var P: PackedVector2Array = M.surf[other].poly
	for a: float in [-0.12, 0.0, 0.12]:
		var d := 0.0
		var squares := {}
		while d < float(PlotField.Meets.cfg.sliver) + 0.12:
			var p := e + n * d + n.orthogonal() * a
			d += 0.12
			if Geometry2D.is_point_in_polygon(p, P):               # (it is reached: the paving goes right across)
				for c: int in squares:
					var mid := Vector2((c % _wide + 0.5) * PlotField.CUT_CELL, (c / _wide + 0.5) * PlotField.CUT_CELL) - sh
					if not out.gone.has(c) and not Geometry2D.is_point_in_polygon(mid, P):
						out.cells.append(c)
						out.ys.append(y)
						out.gone.append(c)
				break
			if _h(p) > y - 0.03:
				squares[int((p.y + sh.y) / PlotField.CUT_CELL) * _wide + int((p.x + sh.x) / PlotField.CUT_CELL)] = true


## No sudden changes of width, and how high the hill stands at the outer edge.
func _even(rows: Array) -> void:
	for go: int in [1, -1]:
		for q in range(1, rows.size()):
			var k := q if go == 1 else rows.size() - 1 - q
			var a = rows[k - go]
			var b = rows[k]
			if a != null and b != null:
				b.w = minf(b.w, float(a.w) + 0.8 * absf(float(b.s) - float(a.s)) + 0.02)
	for k in rows.size():
		var r = rows[k]
		if r != null:
			r["top"] = _h(r.e + r.n * r.w)
			if k > 0 and rows[k - 1] != null and r.st != rows[k - 1].st:      # from steps to level floor: the earth's edge does not jump (nor climb on to a tread)
				var flat: Dictionary = rows[k - 1] if r.st else r
				flat.y = float(flat.y) - 0.04


## How high the bank stands d metres out from the edge.
func height(r: Dictionary, d: float) -> float:
	if d <= 0.0:
		return float(r.y) - 0.35 * minf(-d, 0.14) * (1.0 if r.st else 0.0)
	var w: float = r.w
	if d >= w:
		return _h(r.e + r.n * d)
	var k := d / w
	k = k * k * (3.0 - 2.0 * k) * 0.5 + k * 0.5
	if r.has("fade"):
		var y := lerpf(r.y, r.top, k)
		return lerpf(y, _h(r.e + r.n * d) + 0.01, (1.0 - float(r.fade)) * minf(1.0, d * 4.0))
	return lerpf(r.y, r.top, k) + float(cfg.bank.rough) * noise(float(r.s) * 2.7 + d * 3.1, 3 + int(r.no)) * minf(1.0, d * 5.0) * minf(1.0, (w - d) * 5.0)


## The squares of the cut map a run of rows lies on.
func _cells(run: Array, li: int, out: Dictionary) -> void:
	var mr := PlotField.maps_rect()
	var sh := PlotField.map_spot(run[0].e) - (run[0].e as Vector2) - mr.position
	if is_inf(sh.x):
		return
	var seen := {}
	for q in run.size() - 1:
		var a: Dictionary = run[q]
		var b: Dictionary = run[q + 1]
		var n := maxi(1, ceili(maxf((a.e as Vector2).distance_to(b.e), ((a.e + a.n * a.w) as Vector2).distance_to(b.e + b.n * b.w)) / 0.14))
		for k in n:
			var u := (k + 0.5) / n
			var e := (a.e as Vector2).lerp(b.e, u)
			var o := (a.n as Vector2).lerp(b.n, u)
			var w := lerpf(a.w, b.w, u)
			var d := 0.0 if a.has("fan") or b.has("fan") else -float(cfg.bank.in_steps if a.st else cfg.bank.in_level)
			while d < w - 0.04:
				var p := e + o * d
				var c := int((p.y + sh.y) / PlotField.CUT_CELL) * _wide + int((p.x + sh.x) / PlotField.CUT_CELL)
				if not seen.has(c):
					seen[c] = true
					var y := lerpf(height(a, d), height(b, d), u)
					out.cells.append(c)
					out.ys.append(y)
					var mid := Vector2((c % _wide + 0.5) * PlotField.CUT_CELL, (c / _wide + 0.5) * PlotField.CUT_CELL) - sh      # (the square's own middle lies on the bank)
					var on := (mid - (a.e as Vector2)).dot(((b.e - a.e) as Vector2).normalized())
					var to_wall := bool(a.quay) and bool(b.quay)
					if d < w - (0.0 if to_wall else 0.12) and _h(p) > y - 0.02 and (mid - e).dot(o) < w - (0.0 if to_wall else 0.03) and (q > 0 or on > 0.02 or a.has("fan")) and (q < run.size() - 2 or b.has("fan") or on < (a.e as Vector2).distance_to(b.e) - 0.02):
						out.gone.append(c)
				d += 0.12


const StairRound := preload("res://scripts/stair_round.gd")
func _flight_key(F: Dictionary) -> int:
	return hash([F.top, F.way, F.half, F.long, F.y, F.y1, F.round.hash() if F.has("round") else 0, PlotField.maps_rect(), f.walls_near] + f.gaps().beside(F.top, float(F.long) + 3.0))


## The hill is not drawn over the steps of piazzas and quays either (their walls stand beside them).
func _over_flights(map: PackedByteArray, M, faces = null) -> void:
	var mr := PlotField.maps_rect()
	var high := int(mr.size.y / PlotField.CUT_CELL)
	var kept := {}
	for F in M.flights_of():
		if not F.kind in ["piazza steps", "quay steps", "way"] and not F.has("shaped"):      # (ST2: nor over the shapes he picked)
			continue
		var key := _flight_key(F)
		if not _flights.has(key):
			var cells := PackedInt32Array()
			var sh := PlotField.map_spot(F.top) - (F.top as Vector2) - mr.position
			var n := (F.way as Vector2).orthogonal()
			var less := PlotField.CUT_CELL * 0.6
			var from := 0.02 if not F.has("shaped") or F.shaped[0] else -less
			var to := float(F.long) - (0.12 if not F.has("shaped") else (less if F.shaped[1] else 0.0))
			var side := float(F.half) - (less if F.has("shaped") else 0.0)      # (ST2: the walls of those stand inside their strip: a square that reached out beside them was a dark hole in the grass)
			var d := 0.0
			while d < float(F.long) and not is_inf(sh.x):
				var y := lerpf(F.y, F.y1, d / maxf(F.long, 0.01))
				var o := -float(F.half)
				while o <= float(F.half):
					var p: Vector2 = F.top + F.way * d + n * o
					if F.has("round"):                                      # (ST3)
						y = StairRound.under(F.round, p)
					if _h(p) > y - 0.08:
						var iz := int((p.y + sh.y) / PlotField.CUT_CELL)
						var c := iz * _wide + int((p.x + sh.x) / PlotField.CUT_CELL)
						var mid := Vector2((c % _wide + 0.5) * PlotField.CUT_CELL, (iz + 0.5) * PlotField.CUT_CELL) - sh - (F.top as Vector2)      # (the square's own middle lies over the flight)
						if iz >= 0 and iz < high and not c in cells and absf(mid.dot(n)) < side and mid.dot(F.way) > from and mid.dot(F.way) < to:
							cells.append(c)
					o += 0.12
				d += 0.12
			_flights[key] = cells
		kept[key] = _flights[key]
		if faces != null and not faces.has(key):
			var sh := PlotField.map_spot(F.top) - (F.top as Vector2) - mr.position
			var at_ := PackedFloat32Array()
			for c in kept[key]:
				var mid := Vector2((c % _wide + 0.5) * PlotField.CUT_CELL, (c / _wide + 0.5) * PlotField.CUT_CELL) - sh - (F.top as Vector2)
				at_.append(StairRound.under(F.round, mid + (F.top as Vector2)) - 0.1 if F.has("round") else lerpf(F.y, F.y1, clampf(mid.dot(F.way) / maxf(F.long, 0.01), 0.0, 1.0)) - 0.1)
			faces.say(key, kept[key], at_, _wide)
		for c in kept[key]:
			map[c] = 255
	_flights = kept


# ---------------------------------------------------------------- what is drawn

## Make the banks that are not there yet (put() hangs them in the scene). mat = the ground's own material. False: given up half-way.
func make(mat: Material, pace, me: int) -> bool:
	for k in _next[0]:
		var r: Dictionary = _next[0][k]
		if r.node == null:
			if pace.over() and await pace.gone("cut", me):
				return false
			r.node = Node3D.new()
			r.node.name = "Bank"
			if not r.runs.is_empty():
				_earth(r, mat)
				_strew(r, r.solid)
			r.erase("solid")
	return true


func _earth(r: Dictionary, mat: Material) -> void:
	var B: Dictionary = cfg.bank
	var reach := float(cfg.dirt.reach)
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for run: Array in r.runs:
		var from := v.size()
		for a: Dictionary in run:
			var ins := (float(B.in_steps) + 0.03 * noise(float(a.s) * 2.3, 5 + int(a.no))) if a.st else float(B.in_level)
			var w: float = a.w
			var D := [-ins, 0.0, w * 0.22, w * 0.5, w * 0.78, w + 0.04, w + float(B.lap)]
			for q in COLS:
				var p: Vector2 = a.e + a.n * float(D[q])
				var y := height(a, D[q])
				if q == COLS - 2:
					y += 0.012
				elif q == COLS - 1:
					y -= 0.04
				v.append(Vector3(p.x, y, p.y))
				uv.append(Vector2(clampf(1.0 - (maxf(D[q], 0.0) + (0.0 if a.st else float(cfg.dirt.level))) / reach, 0.0, 1.0), 1.0))
				nr.append(Vector3(_h(p + Vector2(-1, 0)) - _h(p + Vector2(1, 0)), 2.0, _h(p + Vector2(0, -1)) - _h(p + Vector2(0, 1))).normalized() if q >= COLS - 2 else Vector3.ZERO)
		for q in run.size() - 1:
			for c in COLS - 1:
				var i := from + q * COLS + c
				_tri(v, nr, ix, i, i + COLS, i + COLS + 1)
				_tri(v, nr, ix, i, i + COLS + 1, i + 1)
		for e: int in [0, run.size() - 1]:                     # at its ends the hill stands on: a face of earth closes the step up to it
			var a: Dictionary = run[e]
			if a.has("fan"):                                   # (O1: it lies along the back of a quay's wall)
				continue
			var k := from + e * COLS
			var base := v.size()
			var way := ((run[1].e - run[0].e) as Vector2 if e == 0 else (run[-2].e - run[-1].e) as Vector2).normalized()
			var some := false
			for c in COLS - 1:
				var p := Vector2(v[k + c].x, v[k + c].z)
				var up := maxf(_h(p) + 0.01, v[k + c].y)
				some = some or up > v[k + c].y + 0.04 or a.has("fade")
				if a.has("fade"):                                   # (O1: the squares cut away for it go on a little past its end: earth over them, and its edge in the hill)
					up = maxf(_h(p - way * 0.2) - 0.01, v[k + c].y - 0.05)
				v.append(v[k + c])
				v.append(Vector3(p.x - way.x * (0.2 if a.has("fade") else 0.12), up, p.y - way.y * (0.2 if a.has("fade") else 0.12)))
				for t in 2:
					uv.append(uv[k + c])
					nr.append((nr[k + c].normalized() if nr[k + c].length_squared() > 0.0 else Vector3.UP) if a.has("fade") else Vector3(way.x, 1.2, way.y).normalized())      # (O1: that face lies nearly flat now: lit as a steep one it was a dark stick on the ground)
			if some:
				for c in COLS - 2:
					var i := base + c * 2
					for t: Array in [[i, i + 2, i + 3], [i, i + 3, i + 1]]:
						var N := (v[t[1]] - v[t[0]]).cross(v[t[2]] - v[t[0]])
						ix.append_array(PackedInt32Array(t if N.dot(Vector3(way.x, 0.3, way.y)) < 0.0 else [t[0], t[2], t[1]]))
	for i in nr.size():
		nr[i] = nr[i].normalized() if nr[i].length_squared() > 0.0 else Vector3.UP
	var col := PackedColorArray()
	col.resize(v.size())
	col.fill(Color(0, 0, 1, 1))                               # (no terrace, no rock over it, not sunk: shaders/field.gdshader)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = "BankEarth"
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.node.add_child(mi)


## One triangle, front up; its lie is added to its corners' (not to the outer ones: those lie as the hill does).
static func _tri(v: PackedVector3Array, nr: PackedVector3Array, ix: PackedInt32Array, a: int, b: int, c: int) -> void:
	var N := (v[b] - v[a]).cross(v[c] - v[a])
	if N.y > 0.0:
		ix.append_array(PackedInt32Array([a, c, b]))
	else:
		ix.append_array(PackedInt32Array([a, b, c]))
		N = -N
	for i: int in [a, b, c]:
		if absf(nr[i].length_squared() - 1.0) > 0.00001:
			nr[i] += N


## Loose stones, flat stones and tufts beside the steps. O1 C: as in Adam's target picture: tufts in the seam itself, here two or three together and then none for a while; larger
## ones at the foot of the hill; flat stones that lie in the earth with chips round them; now and then a small heap. Nothing on a tread, on paving or on a way (_free).
func _strew(r: Dictionary, solid: Dictionary) -> void:
	var S: Dictionary = cfg.stones
	var G: Dictionary = cfg.grass
	var P: Dictionary = cfg.slabs
	var H: Dictionary = cfg.heaps
	var M = f.meets()
	var small := []
	var large := []
	var flat := []
	var tufts := []
	for run: Array in r.runs:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([(run[0].e as Vector2).snapped(Vector2(0.1, 0.1)), "strew"])
		var tint := StoneWall.tint(Origins.colour(Origins.of_island(f.isle_name(run[0].e))))
		var earth := Color(0.72, 0.62, 0.47)
		var far := PackedFloat32Array()                        # how far along each row is from the nearest step
		far.resize(run.size())
		far.fill(1e9)
		for go: int in [1, -1]:
			var was := 1e9
			for q in run.size():
				var k := q if go == 1 else run.size() - 1 - q
				was = 0.0 if run[k].st else was + float(cfg.bank.every)
				far[k] = minf(far[k], was)
		var next := {"in": _far_on(rng, G.gap) * 0.5, "out": _far_on(rng, G.out_gap), "slab": _far_on(rng, P.gap) * 0.5, "heap": _far_on(rng, H.gap)}      # metres to the next one of each
		for q in run.size() - 1:
			var a: Dictionary = run[q]
			var b: Dictionary = run[q + 1]
			var much := 1.0 - minf(far[q], far[q + 1]) / float(S.ends)
			if much <= 0.0:
				continue
			var long := (a.e as Vector2).distance_to(b.e)
			var heap := 0.75 + 0.6 * noise(float(a.s) * 1.3, 31 + int(a.no))     # (here more, there fewer)
			for K: Array in S.kinds:
				var want := float(K[0]) * long * much * heap
				for i in int(want) + (1 if rng.randf() < want - int(want) else 0):
					var d := -0.05 + pow(rng.randf(), float(K[4])) * float(K[3])
					if rng.randf() < 0.4:                      # (some lie together, in a line that wanders)
						d = 0.1 + 0.9 * absf(noise(float(a.s) * 0.5, 41 + int(a.no))) + rng.randf_range(-0.13, 0.13)
					_stone(small, large, run, q, rng.randf(), d, lerpf(float(K[1]), float(K[2]), pow(rng.randf(), 1.6)), tint, earth, rng, solid, M)
			for k: String in next:
				next[k] = float(next[k]) - long * much
				if next[k] > 0.0:
					continue
				var u := rng.randf()
				match k:
					"in":
						next[k] = _far_on(rng, G.gap)
						for i in rng.randi_range(int(G.clump[0]), int(G.clump[1])):
							_tuft(tufts, run, q, u + i * rng.randf_range(0.5, 1.1), rng.randf_range(float(G.near[0]), float(G.near[1])) + (0.0 if i == 0 else rng.randf_range(0.0, 0.18)), rng.randf_range(float(G.size[0]), float(G.size[1])) * (1.0 if i == 0 else 0.75), rng, solid, M)
					"out":
						next[k] = _far_on(rng, G.out_gap)
						var d := rng.randf_range(float(G.out[0]), float(G.out[1]))
						for i in rng.randi_range(int(G.clump[0]), int(G.clump[1]) + 1):
							_tuft(tufts, run, q, u + rng.randf_range(-1.0, 1.0), d + rng.randf_range(-0.2, 0.2), rng.randf_range(float(G.size[0]), float(G.size[1])) * 1.2, rng, solid, M)
					"slab":
						next[k] = _far_on(rng, P.gap)
						var size := lerpf(float(P.size[0]), float(P.size[1]), pow(rng.randf(), 1.5))
						var d := maxf(lerpf(float(P.out[0]), float(P.out[1]), pow(rng.randf(), 1.3)), size * 0.62 + 0.05)
						if not _slab(flat, run, q, u, d, size, tint, earth, rng, solid, M):
							continue
						for i in rng.randi_range(int(P.chips[0]), int(P.chips[1])):
							var round_ := Vector2.from_angle(rng.randf() * TAU) * size * rng.randf_range(0.6, 1.1)
							_stone(small, large, run, q, u + round_.x / maxf(long, 0.05), d + round_.y, rng.randf_range(0.03, 0.075), tint, earth, rng, solid, M)
					"heap":
						next[k] = _far_on(rng, H.gap)
						var d := rng.randf_range(float(H.out[0]), float(H.out[1]))
						for i in rng.randi_range(int(H.many[0]), int(H.many[1])):
							var off := Vector2.from_angle(rng.randf() * TAU) * float(H.wide) * sqrt(rng.randf())
							_stone(small, large, run, q, u + off.x / maxf(long, 0.05), d + off.y, rng.randf_range(float(H.size[0]), float(H.size[1])), tint, earth, rng, solid, M)
	_shapes()
	_hang(r.node, "BankChips", small, [_stones[0]], _stone_mat, false, float(S.near))
	_hang(r.node, "BankStones", large, _stones, _stone_mat, true, float(S.range))
	_hang(r.node, "BankSlabs", flat, _slabs, _stone_mat, true, float(S.range))
	var kinds: Array = G.kinds                                  # (the hill's own straw-coloured grass, scripts/hill_plants.gd: a few leaf pictures each)
	for k in kinds.size():
		_hang(r.node, "BankTufts", tufts.filter(func(e): return e[2] == k), [HillPlants.shapes()[kinds[k]][0]], HillPlants.material(), false, float(G.range))


static func _far_on(rng: RandomNumberGenerator, between: Array) -> float:
	return lerpf(float(between[0]), float(between[1]), pow(rng.randf(), 1.4))


## u of the way from row q to the next one may lie before the one or past the other: [the row it lies behind, how far on from there, 0 to 1].
static func _rows_at(run: Array, q: int, u: float) -> Vector2:
	var s := clampf(q + u, 0.0, run.size() - 1.001)
	return Vector2(floorf(s), s - floorf(s))


## The spot u of the way from row a to row b and d metres out from the edge.
static func _spot(a: Dictionary, b: Dictionary, u: float, d: float) -> Vector2:
	return (a.e as Vector2).lerp(b.e, u) + (a.n as Vector2).lerp(b.n, clampf(u, 0.0, 1.0)) * d


## O1 C: may something lie at p? On the bank itself unless something is paved or built there; beyond it only on open earth.
func _free(a: Dictionary, b: Dictionary, p: Vector2, d: float, solid: Dictionary, M) -> bool:
	if f.gaps().covers(p):                                     # N14, N15: nor on the floor of a filled gap
		return false
	if d < minf(a.w, b.w) - 0.1 and not a.has("fan") and not b.has("fan"):
		return not f._paved_beside(solid, p)                   # (_row looked every few steps only)
	return not _shut(p, solid, M)


func _y(a: Dictionary, b: Dictionary, u: float, d: float) -> float:
	return lerpf(_drawn(a, d), _drawn(b, d), u)


## The bank as it is drawn (_earth): straight from one point of a row to the next. A small stone was under it where it stood a little higher than height().
func _drawn(r: Dictionary, d: float) -> float:
	var w: float = r.w
	if d <= 0.0 or d >= w:
		return height(r, d)
	var from := 0.0
	for k: float in [0.22, 0.5, 0.78, 1.0]:
		if d <= w * k:
			return lerpf(height(r, from), height(r, w * k), (d - from) / (w * k - from))
		from = w * k
	return height(r, d)


## How high the bank stands there (while it is being made its squares are in _next only), or the hill.
func at_or_hill(p: Vector2) -> float:
	var was := _grid
	if not _next.is_empty():
		_grid = _next[1]
	var y := at(p)
	_grid = was
	return _h(p) if is_nan(y) else y


func _stone(small: Array, large: Array, run: Array, at_row: int, u: float, d: float, size: float, tint: Color, earth: Color, rng: RandomNumberGenerator, solid: Dictionary, M) -> void:
	var on := _rows_at(run, at_row, u)
	var a: Dictionary = run[int(on.x)]
	var b: Dictionary = run[int(on.x) + 1]
	u = on.y
	var p := _spot(a, b, u, d)
	if d < -0.05 or not _free(a, b, p, d, solid, M):
		return
	var col := tint.lerp(earth, float(cfg.stones.earth) if size < 0.09 else 0.35) * (rng.randf_range(0.68, 0.85) if rng.randf() < 0.4 else rng.randf_range(0.85, 1.2))
	var bs := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25))
	bs = bs * Basis.from_scale(Vector3(size * rng.randf_range(1.0, 1.5), size * rng.randf_range(0.5, 0.85), size * rng.randf_range(0.8, 1.15)))
	(large if size >= float(cfg.stones.shadow) else small).append([Transform3D(bs, Vector3(p.x, _y(a, b, u, d) - size * 0.06, p.y)), Color(col.r, col.g, col.b)])


## A flat stone, sunk in the earth and lying as the earth does. False: no room for it.
func _slab(flat: Array, run: Array, at_row: int, u: float, d: float, size: float, tint: Color, earth: Color, rng: RandomNumberGenerator, solid: Dictionary, M) -> bool:
	var on := _rows_at(run, at_row, u)
	var a: Dictionary = run[int(on.x)]
	var b: Dictionary = run[int(on.x) + 1]
	u = on.y
	var p := _spot(a, b, u, d)
	var n := (a.n as Vector2).lerp(b.n, u).normalized()
	for q: Vector2 in [Vector2.ZERO, n, n.orthogonal(), -n.orthogonal()]:
		if not _free(a, b, p + q * size * 0.6, d + (size * 0.6 if q == n else 0.0), solid, M):
			return false
	var h := size * 0.5
	var out := (_y(a, b, u, d + h) - _y(a, b, u, d - h)) / size
	var t := n.orthogonal()
	var along := (at_or_hill(p + t * h) - at_or_hill(p - t * h)) / size
	if maxf(absf(out), absf(along)) > float(cfg.slabs.steep):
		return false
	var up := Vector3(-n.x * out - t.x * along, 1.0, -n.y * out - t.y * along).normalized()
	var x := up.cross(Vector3(cos(size * 997.0), 0.0, sin(size * 997.0))).normalized()
	var col := tint.lerp(earth, float(cfg.slabs.earth)) * rng.randf_range(float(cfg.slabs.light[0]), float(cfg.slabs.light[1]))
	var bs := Basis(x, up, x.cross(up)) * Basis.from_scale(Vector3(size, size * rng.randf_range(0.7, 1.0), size * rng.randf_range(0.65, 0.95)))
	flat.append([Transform3D(bs, Vector3(p.x, _y(a, b, u, d) + size * rng.randf_range(-0.01, 0.05), p.y)), Color(col.r, col.g, col.b)])
	return true


func _tuft(tufts: Array, run: Array, at_row: int, u: float, d: float, k: float, rng: RandomNumberGenerator, solid: Dictionary, M) -> void:
	var on := _rows_at(run, at_row, u)
	var a: Dictionary = run[int(on.x)]
	var b: Dictionary = run[int(on.x) + 1]
	u = on.y
	var G: Dictionary = cfg.grass
	var p := _spot(a, b, u, d)
	if not _free(a, b, p, d, solid, M):
		return
	var kind := int(rng.randf() * (G.kinds as Array).size())
	var L: Dictionary = HillPlants.C().colour
	var by: Array = L.straw if HillPlants.kind(G.kinds[kind]).has("straw") else L.other
	var lum := rng.randf_range(float(L.light[0]), float(L.light[1]))
	tufts.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(k, k * rng.randf_range(float(G.tall[0]), float(G.tall[1])), k)), Vector3(p.x, _y(a, b, u, d), p.y)), Color(lum * float(by[0]), lum * float(by[1]), lum * float(by[2])), kind])


func _hang(node: Node3D, name: String, list: Array, shapes: Array, mat: Material, shadow: bool, until: float) -> void:
	var cells := {}
	for e: Array in list:
		var o: Vector3 = (e[0] as Transform3D).origin
		cells.get_or_add(Vector2i(floori(o.x / 16.0), floori(o.z / 16.0)), []).append(e)
	for c: Vector2i in cells:
		var all: Array = cells[c]
		var mid := Vector3(c.x * 16.0 + 8.0, (all[0][0] as Transform3D).origin.y, c.y * 16.0 + 8.0)
		for k in shapes.size():
			var mine := range(k, all.size(), shapes.size())
			if mine.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = shapes[k]
			mm.instance_count = mine.size()
			for i in mine.size():
				var t: Transform3D = all[mine[i]][0]
				t.origin -= mid
				mm.set_instance_transform(i, t)
				mm.set_instance_color(i, all[mine[i]][1])
			var mi := MultiMeshInstance3D.new()
			mi.name = name
			mi.set_meta("what", name)                             # (for tests/qa/bank_things.gd: Godot changes a name that is there twice)
			mi.multimesh = mm
			mi.material_override = mat
			mi.position = mid
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = until
			node.add_child(mi)


## Rounded pebbles of 14 triangles, flat stones of 21 to 27.
static func _shapes() -> Array:
	if not _stones.is_empty():
		return _stones
	_stone_mat = StandardMaterial3D.new()
	_stone_mat.vertex_color_use_as_albedo = true
	_stone_mat.vertex_color_is_srgb = true
	_stone_mat.roughness = 1.0
	_stone_mat.metallic_specular = 0.15
	var K: Dictionary = cfg.stones.picture                     # O1 C: real rock on them: without it a flat stone was a piece of paper
	_stone_mat.albedo_texture = load(K.c)
	_stone_mat.albedo_color = Color(pow(1.0 / float(K.mean[0]), 1.0 / 2.2), pow(1.0 / float(K.mean[1]), 1.0 / 2.2), pow(1.0 / float(K.mean[2]), 1.0 / 2.2))      # (its own colour taken out: theirs comes with each stone)
	_stone_mat.normal_enabled = true
	_stone_mat.normal_texture = load(K.n)
	_stone_mat.uv1_triplanar = true
	_stone_mat.uv1_world_triplanar = true
	_stone_mat.uv1_scale = Vector3.ONE * float(K.per_m)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4127
	for shape in 3:
		var n := 5
		var ring := [[], []]
		for i in n:
			var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / n
			var r := rng.randf_range(0.42, 0.56)
			ring[0].append(Vector3(cos(a) * r, rng.randf_range(-0.12, 0.05), sin(a) * r))
			a += TAU * 0.5 / n
			r *= rng.randf_range(0.5, 0.75)
			ring[1].append(Vector3(cos(a) * r, rng.randf_range(0.28, 0.5), sin(a) * r))
		var v := PackedVector3Array()
		for t in ring:
			v.append_array(PackedVector3Array(t))
		v.append(Vector3(rng.randf_range(-0.1, 0.1), 0.5, rng.randf_range(-0.1, 0.1)))
		var ix := PackedInt32Array()
		for i in n:
			var k := (i + 1) % n
			ix.append_array(PackedInt32Array([i, k, n + i, k, n + k, n + i, n + i, n + k, 2 * n]))
		for i in range(0, ix.size(), 3):                       # (front out)
			if (v[ix[i + 1]] - v[ix[i]]).cross(v[ix[i + 2]] - v[ix[i]]).dot(v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) > 0.0:
				var k := ix[i + 1]
				ix[i + 1] = ix[i + 2]
				ix[i + 2] = k
		var nr := PackedVector3Array()
		for p in v:
			nr.append((p + Vector3(0, 0.12, 0)).normalized())
		_stones.append(_mesh(v, nr, ix))
	for shape in 3:                                            # O1 C: a flat stone 1 m across: a broken edge in the earth, a rim, and a top that is nearly level
		var n := 7 + shape
		var v := PackedVector3Array()
		var nr := PackedVector3Array()
		var ix := PackedInt32Array()
		var col := PackedColorArray()
		var ring := []
		for i in n:
			var a := TAU * (i + rng.randf_range(-0.42, 0.42)) / n
			ring.append(Vector3(cos(a), rng.randf_range(0.03, 0.12), sin(a)))
			var far := rng.randf_range(0.34, 0.57)
			ring[-1] = Vector3(ring[-1].x * far, ring[-1].y, ring[-1].z * far)
		for i in n:                                            # (its sides, each lit by itself)
			var p0: Vector3 = ring[i]
			var p1: Vector3 = ring[(i + 1) % n]
			var side := Vector3(p0.x + p1.x, 0.35, p0.z + p1.z).normalized()
			for c: Vector3 in [Vector3(p0.x * 1.06, -0.12, p0.z * 1.06), Vector3(p1.x * 1.06, -0.12, p1.z * 1.06), p1, p0]:
				v.append(c)
				nr.append(side)
				col.append(Color.WHITE * (0.45 if c.y < 0.0 else 0.8))      # (darker where it goes into the earth)
			ix.append_array(PackedInt32Array([i * 4, i * 4 + 1, i * 4 + 2, i * 4, i * 4 + 2, i * 4 + 3]))
		var base := v.size()
		for c: Vector3 in ring:
			v.append(c)
			nr.append(Vector3(c.x * 0.7, 1.0, c.z * 0.7).normalized())
			col.append(Color.WHITE)
		v.append(Vector3(rng.randf_range(-0.1, 0.1), 0.13, rng.randf_range(-0.1, 0.1)))
		nr.append(Vector3.UP)
		col.append(Color.WHITE)
		for i in n:
			ix.append_array(PackedInt32Array([base + i, base + (i + 1) % n, base + n]))
		_slabs.append(_mesh(v, nr, ix, PackedVector2Array(), col))
	return _stones


static func _mesh(v: PackedVector3Array, n: PackedVector3Array, ix: PackedInt32Array, uv := PackedVector2Array(), c := PackedColorArray()) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	if not uv.is_empty():
		arr[Mesh.ARRAY_TEX_UV] = uv
	if not c.is_empty():
		arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


# ---------------------------------------------------------------- the map of trodden ground

## Under a bank nothing grows; and how near each square is to an edge with open earth goes into the second half of the map (1.0 = 1 m inside it, 0 = `reach`
## metres out, along a straight line, so that it blends well between the squares, 1 m wide). worn = the map as it is, w = squares side by side, lo = its corner.
func paint(worn: PackedByteArray, w: int, lo: Vector2, cell: float) -> Array:
	var grit := {}
	var reach := float(cfg.dirt.reach)
	for k in recs:
		var r: Dictionary = recs[k]
		for run: Array in r.runs:
			for a: Dictionary in run:
				var d := 0.0
				while d < float(a.w):
					var m := (PlotField.map_spot(a.e + a.n * d) - lo) / cell
					var c := int(m.y) * w + int(m.x)
					if c >= 0 and c < worn.size() and worn[c] < 200:
						worn[c] = 200
					d += 0.5
		var last := Vector2(1e9, 1e9)
		for e: Array in r.seam:
			if (e[0] as Vector2).distance_to(last) < 0.4 and not e[2]:
				continue
			last = e[0]
			var m0 := PlotField.map_spot(e[0])
			if is_inf(m0.x):
				continue
			var n: Vector2 = e[1]
			var t := n.orthogonal()
			var more := 0.0 if e[2] else float(cfg.dirt.level)
			var c0 := (m0 - lo) / cell
			for iz in range(floori(c0.y) - 3, floori(c0.y) + 4):
				for ix in range(floori(c0.x) - 3, floori(c0.x) + 4):
					var q := (Vector2(ix + 0.5, iz + 0.5) * cell + lo) - m0
					if absf(q.dot(t)) > 0.75:
						continue
					var d := q.dot(n)
					if d < -1.6 or d > reach:
						continue
					var v := (1.0 - (d + more) / reach) / (1.0 + 1.0 / reach)
					var c := iz * w + ix
					if v > float(grit.get(c, 0.0)):
						grit[c] = v
	return [worn, grit]


## The numbers of the painted gravel go to the ground's material (shaders/field.gdshader).
func to_shader(m: ShaderMaterial) -> void:
	var D: Dictionary = cfg.dirt
	m.set_shader_parameter("seam", Vector4(1.0 + 1.0 / float(D.reach), D.far[0], D.far[1], 1.0 if str(D.way) == "paint" else 0.0))
