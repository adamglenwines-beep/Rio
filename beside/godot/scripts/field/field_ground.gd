@abstract
extends "res://scripts/field/field_daily.gd"
## The field: the ground between the houses, drawn (S2, out of field_drawing.gd). Lanes with their edges and walls, the paving before houses, back yards,
## the hill cut away for the houses, their bases, feet and doorsteps.
## Part of PlotField: see field_base.gd.

var _kit_copies := {}
var yards := []                             # back yards cut into the hill (v1.23): {"poly": [4 Vector2], "y": float}
var cut := PackedByteArray()                # top-down map of ground that is not drawn, CUT_CELL squares over +-CUT_HALF
var dug := PackedByteArray()                # the same map, back yards only
const CUT_CELL := 0.25
var house_nodes := {}                       # key -> Node3D
var paving_hook: Callable                    # main.gd: called with each new piazza paving material
var _lanes_joins := 0                       # W2: the joins the lanes were last drawn with
var floor_worn := {}                        # PL4: floor material key -> the piazza it belongs to (its worn tracks follow the lanes)
## The base under each house (v1.24): rubble stone from the floor down into the ground, leaning
## outward a little towards its foot (a batter), with a stone band along its top where it shows.
## A tall base on a lane gets a cellar door; a middling one gets small barred vents.
## Numbers: plots.json -> hill.base.
var _bases_sig := 0
## M2: the hillside materials in the colour of one stone (made once per stone).
var _stone_kms := {}
## H2: a thin, uneven line of dirt, weeds and tufts where a Level 1 house stands on open ground. Never before a door, nor on
## paving, steps or a piazza. Laid again only when a house or a lane's surface changes.
var house_feet: Node3D
const SoftFoot := preload("res://scripts/soft_foot.gd")
const StepsBank := preload("res://scripts/steps_bank.gd")
const CutFace := preload("res://scripts/cut_face.gd")
var cut_faces := CutFace.new()         # KA3: earth that closes every cut in the hill
var banks := StepsBank.new(self)       # KA3: the earth beside steps and beside lanes that lie lower than the hill
var soft_foot := SoftFoot.new()          # V10: dirt and weeds at the foot of painted houses
var _feet_sig := 0
## R4 (v1.176, Adam: "it's just not needed"): no lane across a piazza's paving. A path may start or end at a
## piazza's edge; a stretch that runs over the paving further in than lane.paving.edge metres is added to
## the route's "bad" stretches (shown red, the path not kept) and "paving" is set. Lanes already there (an
## old save's) are not looked at.
var _lane_looks := {}                        # R7: lane -> the surface look of each of its pieces, as last drawn
var _lane_mats := {}
var _lane_mats_of := {}                      # V3: the same, island by island
const TownMarks := preload("res://scripts/town_marks.gd")
const Meets := preload("res://scripts/meets.gd")               # KA3
const MeetStone := preload("res://scripts/meet_stone.gd")
var marks := TownMarks.new(self)         # V3: what each island's part of the picture is drawn from
var _uphill_of := {}                     # V3: island -> what _uphill() found there: {"yards", "cells", "walls"}
var _f2_sig := {}                        # this rebuild's shared pieces of the keys
var _cut_fronts := 0                       # how they stood when the hill was last cut away


## S2: a lane across a levelled piazza at its height is not drawn from its point i to the next: the piazza's own floor is walked on there.
func _pad_floor(L: Dictionary, ys: PackedFloat32Array, i: int) -> bool:
	var mc := ((L.pts[i] as Vector2) + (L.pts[i + 1] as Vector2)) * 0.5
	var out: Vector2 = (L.nrm[i] as Vector2) * plots.half_w
	return absf(ys[i] - _pad_at(mc)) < 0.15 and (_on_pad(mc + out) or _on_pad(mc - out))


var _cutting := PackedByteArray()          # O4: `cut` while it is being worked out again, over several pictures
const SOON := 2                            # O4: pad_fronts(): the houses that will stand complete once the drawing is done
var _cut_done := 0                         # O4: what the hill was last cut from, as one number


## KA3: a piazza's own floor, for the slabs that lie among a lane's cobbles.
func _seam_mat(lvl: int, s: Dictionary) -> ShaderMaterial:
	var base := _floor_mat(lvl, false, "", false, s)
	var key := "floor_seam_%d_%s" % [lvl, str((s.at as Vector2).snapped(Vector2(0.01, 0.01)))]
	if not mats.has(key):
		var m: ShaderMaterial = base.duplicate()
		m.set_shader_parameter("seam", 1.0)
		m.set_shader_parameter("seam_from", float(Meets.cfg.seam_from))
		if paving_hook.is_valid():
			paving_hook.call(m)
		mats[key] = m
	floor_worn[key] = s
	_floor_tracks(mats[key], s)
	return mats[key]


func _v3(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)


func _g3(p: Vector2, dy := 0.0) -> Vector3:
	return Vector3(p.x, height(p.x, p.y) + dy, p.y)


## The uphill side of each house (v1.23). Where the hill stands above the floor against a wall
## that is open (not a lane front, not shared), a level back yard is cut into the hill and held
## by a retaining wall. Where there is no room, or the cut would be too high, the hill runs up
## to the wall and the floors below the ground get no windows there. Numbers: plots.json -> hill.
func _uphill() -> void:
	var me := pace.begin("uphill")
	for h in plots.houses:                                    # (a house planned anew has neither yet)
		if not h.has("buried"):
			h["buried"] = {}
			h["doors"] = {}
	var mr := maps_rect()
	var kept := {}
	var new_isles := []
	for isle in marks.by:                                     # V3: island by island, and only where something changed
		var key := hash([marks.by[isle].geo, marks.by[isle].ways, marks.by[isle].places, _f2_sig.land])
		if _uphill_of.has(isle) and marks.same("uphill", isle, key):
			kept[isle] = _uphill_of[isle]
			continue
		var K := {"yards": [], "cells": PackedInt32Array(), "walls": {}, "key": key, "said": []}
		kept[isle] = K
		new_isles.append(isle)
		if not hill:
			continue
		for h in marks.by[isle].houses:
			if h.has("cottage"):                                  # v1.217: its whole yard is its own (base, earth and walls)
				K.said.append([_cut_cells(h.poly), float(h.floor_y)])
				K.cells.append_array(K.said[-1][0])
			else:
				_uphill_house(h, marks.by[isle].houses, K)
			if pace.over() and await pace.gone("uphill", me):
				return
	var cells_x := int(mr.size.x / CUT_CELL)
	var cells_z := int(mr.size.y / CUT_CELL)
	var dug_ := PackedByteArray()
	dug_.resize(cells_x * cells_z)
	yards = []
	for isle in kept:
		yards.append_array(kept[isle].yards)
		for c in kept[isle].cells:
			dug_[c] = 255
	dug = dug_
	if cut.is_empty():
		cut = dug
	if hill:
		for isle in new_isles:
			for h in marks.by[isle].houses:
				kept[isle].walls[_uphill_id(h)] = [{}, {}] if h.has("cottage") else _burial(h)
				if pace.over() and await pace.gone("uphill", me):
					return
	for isle in marks.by:
		for h in marks.by[isle].houses:
			var w: Array = kept[isle].walls.get(_uphill_id(h), [{}, {}])
			h["buried"] = (w[0] as Dictionary).duplicate(true)
			h["doors"] = (w[1] as Dictionary).duplicate(true)
	_uphill_of = kept
	for isle in new_isles:
		marks.done("uphill", isle, kept[isle].key)
	if _cut_key() != _cut_done or _f2_checking or not f2_on or Pace.old or OS.get_cmdline_user_args().has("--noredrawskip"):
		await _cut_out()


## O4 (28 Dec 2026): all that the hill is cut away for, as one number. How many storeys a house has is not in it: nothing of the cut goes by that, and a
## house made bigger is the change that comes most often in a grown town. It had the whole hill cut anew, twice.
func _cut_key() -> int:
	return hash([_f2_sig.get("shape", 0), _f2_key_uphill().trim_prefix(str(_f2_sig.get("geo", ""))), plots.wedges, _uphill_of.keys().map(func(k): return [k, hash(_uphill_of[k].said)]), yards, fronts_sig(SOON),
		mats.has("field"), mats.has("terrace_face")])


## Cut the hill away for everything it is cut away for, and tell the ground's shader; the earth beside lanes and steps lies there from the same moment.
## (O4: a little in each picture, all of it on the side, and put in place at the end in one moment: hill, earth and shader always fit each other.)
func _cut_out() -> void:
	var me := pace.begin("cut")
	var key := _cut_key() if not _f2_sig.is_empty() else 0
	var fronts := fronts_sig(SOON)
	var mr := maps_rect()
	var cells_x := int(mr.size.x / CUT_CELL)
	var cells_z := int(mr.size.y / CUT_CELL)
	var _fn := FreezeLog.now()
	_cutting = dug.duplicate()
	if not await _cut_pads(me):
		return
	_fn = FreezeLog.fine("  cut: lanes, banks, piazzas", _fn)
	if banks.root.get_parent() == null:
		lanes_mi.add_child(banks.root)
		lanes_mi.add_child(cut_faces.root)
	if _f2_checking:                                           # (--redrawcheck: all of it anew, to hold against what was kept)
		cut_faces.forget()
	if not await banks.make(mats.get("field"), pace, me):
		return
	_fn = FreezeLog.fine("  cut: the banks' earth", _fn)
	if not await cut_faces.make(_cutting, cells_x, _hill_drawn, walls_near, pace, me):
		return
	_fn = FreezeLog.fine("  cut: faces of earth", _fn)
	cut = _cutting
	_cutting = PackedByteArray()
	banks.put()
	cut_faces.put(mats.get("field"))
	_cut_fronts = fronts                                      # (KA7)
	_cut_done = key
	if mats.has("field"):
		var img := ImageTexture.create_from_image(Image.create_from_data(cells_x, cells_z, false, Image.FORMAT_R8, cut))
		for m in [mats["field"], mats.get("terrace_face")]:       # (KA7: and the flat faces of the old terraces)
			if m != null:
				(m as ShaderMaterial).set_shader_parameter("cut_tex", img)
				(m as ShaderMaterial).set_shader_parameter("cut_rect", Vector4(mr.position.x, mr.position.y, 1.0 / mr.size.x, 1.0 / mr.size.y))
				maps_to_shader(m)
	FreezeLog.fine("  cut: the shader told", _fn)


func _uphill_id(h: Dictionary) -> String:
	return house_id(h) + "|" + str(h.get("kind", "")) + "|" + str(h.c)


## The yards one house has cut into the hill behind and beside it (K.yards, and the squares of ground they take: K.cells).
func _uphill_house(h: Dictionary, all: Array, K: Dictionary) -> void:
	var H: Dictionary = plots.cfg.hill
	var near := []
	for o in all:
		if not is_same(o, h) and (o.c as Vector2).distance_to(h.c) < 30.0:
			near.append(o)
	var ax := Vector2(cos(h.yaw), -sin(h.yaw))
	var n: Vector2 = -(h.back as Vector2)
	var local: Array = h.local
	var cnt := local.size()
	var fy: float = h.floor_y
	for i in cnt:
		if not (h.faces[i] in ["side", "back"]):
			continue
		var p: Vector2 = (h.m as Vector2) + ax * local[i].x + n * local[i].y
		var q: Vector2 = (h.m as Vector2) + ax * local[(i + 1) % cnt].x + n * local[(i + 1) % cnt].y
		var length := p.distance_to(q)
		if length < 1.0:
			continue
		var dir := (q - p) / length
		var out := Vector2(-dir.y, dir.x)
		if out.dot((p + q) * 0.5 - (h.c as Vector2)) < 0.0:
			out = -out
		# how far the hill stands above the floor along this wall, and over which part of it
		var steps := maxi(2, int(ceil(length)))
		var s0 := -1.0
		var s1 := -1.0
		var dig_max := -1e9
		for k in steps + 1:
			var sd := length * k / steps
			var at := p + dir * sd + out * 0.4
			var dig := _ground_y(at) - fy
			dig_max = maxf(dig_max, dig)
			if dig > float(H.dig_min) * 0.5:
				if s0 < 0.0:
					s0 = sd
				s1 = sd
		if dig_max < float(H.dig_min):
			continue
		# room for a yard: how far out from the wall the ground is free of lanes and houses
		var free := 0.0
		var d := 0.6
		var blocked := s1 - s0 < 1.5
		while not blocked and d <= float(H.yard_depth) + 0.45:
			var m := maxi(2, int(ceil(s1 - s0)))
			for k in m + 1:
				var pt := p + dir * lerpf(s0 + 0.3, s1 - 0.3, float(k) / m) + out * d
				if plots.lane_at(pt) != 0:
					blocked = true
				for o in near:
					if Plots._inside(o.poly, pt):
						blocked = true
						break
				if blocked:
					break
			if not blocked:
				free = d
			d += 0.4
		var depth := minf(float(H.yard_depth), free - 0.3)
		var cut_h := -1e9
		if depth >= float(H.yard_min):
			for k in steps + 1:
				var at2 := p + dir * lerpf(s0, s1, float(k) / steps) + out * depth
				cut_h = maxf(cut_h, _ground_y(at2) - fy)
		if depth >= float(H.yard_min) and cut_h <= float(H.cut_max):
			K.yards.append({"poly": [p + dir * s0, p + dir * s1, p + dir * s1 + out * depth, p + dir * s0 + out * depth], "y": fy, "out": out})
			K.said.append([_cut_cells([p + dir * s0 - out * 0.3, p + dir * s1 - out * 0.3, p + dir * s1 + out * depth, p + dir * s0 + out * depth]), fy])
			K.cells.append_array(K.said[-1][0])


## Which parts of which walls are below the ground or the lane outside them (v1.26), and where
## the doors on second lanes go. Measured a metre at a time along every wall that is not shared:
## a floor whose foot is more than bury_from below what is outside gets no openings there.
## A wall on a second lane keeps its door only if the lane is within door_reach of the floor
## near one end of it; the door then goes at that end.
## V3: of one house, as [for each such wall its stretches, for each such wall its door].
func _burial(h: Dictionary) -> Array:
	var buried := {}
	var doors := {}
	var H: Dictionary = plots.cfg.hill
	var gh: float = Kit.dim("ground_h")
	var uh: float = Kit.dim("upper_h")
	var fy: float = h.floor_y
	for i in (h.local as Array).size():
		var w := _wall(h, i)
		if w.face == "party" or w.len < 1.0:
			continue
		var steps := maxi(1, int(round(float(w.len))))
		var segs := []
		for k in steps:
			var u0 := float(w.len) * k / steps
			var u1 := float(w.len) * (k + 1) / steps
			var at: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * ((u0 + u1) * 0.5) + (w.out as Vector2) * 0.45
			var dig := _foot_y(at, w.face, fy) - fy
			var under := 0
			for f in int(h.floors) - 1:
				if dig > (0.0 if f == 0 else gh + uh * (f - 1)) + float(H.bury_from):
					under = f + 1
			if under > 0:
				if not segs.is_empty() and int(segs[-1][2]) == under and absf(float(segs[-1][1]) - u0) < 0.01:
					segs[-1][1] = u1
				else:
					segs.append([u0, u1, under])
		if not segs.is_empty():
			buried[i] = segs
		if i != 0 and w.face == "lane" and h.kind != "wedge":
			var best := ""
			var best_d: float = H.door_reach
			for end in ["first", "last"]:
				var u := minf(1.3, float(w.len) * 0.5)
				var at2: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * (u if end == "first" else float(w.len) - u) + (w.out as Vector2) * 0.9
				var d := absf(_pave_y(at2) - fy)
				if d < best_d:
					best_d = d
					best = end
			# v1.43: no door at floor level, but the lane meets an upper floor: the door goes there
			# anywhere along the wall, a metre at a time, clear of the corners
			var up := 0
			var up_u := 0.0
			var UD: Dictionary = H.get("upper_door", {})
			if best == "" and not UD.is_empty() and Kit.has("door_2400_upper") and w.len >= 2.4:
				best_d = 99.0
				for f in range(1, int(h.floors)):
					var lvl := fy + gh + uh * (f - 1)
					var u := 1.0
					while u <= float(w.len) - 1.0:
						var at2: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * u + (w.out as Vector2) * 0.9
						var over := _pave_y(at2) - lvl               # the lane above (+) or below (-) that floor
						if over <= float(UD.above) and over >= -float(UD.below) and absf(over) < best_d and _steps_have_room(h, w, u, over, UD):
							best_d = absf(over)
							up = f
							up_u = u
						u += 0.5
			doors[i] = best if best != "" else ("none" if up == 0 else "u%.2f@%d" % [up_u, up])
			if up > 0:
				var um: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * up_u
				_dbg.append("updoor %.0f,%.1f,%.0f,%.0f floor %d" % [um.x, fy + gh + uh * (up - 1) + 1.0, um.y, rad_to_deg(atan2(w.out.x, w.out.y)), up])
	return [buried, doors]


## X1X2 (25 Dec 2026): could the steps to a door on an upper floor stand here, u metres along the wall? Not where the middle of the lane runs close
## along the wall (they would shut the lane), nor behind a piece added to the house itself. over = the lane's height over that floor.
func _steps_have_room(h: Dictionary, w: Dictionary, u: float, over: float, UD: Dictionary) -> bool:
	var at: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * u
	for x in plots.houses:
		if str(x.get("kind", "")) == "annex" and x.has("owner") and plots.houses[int(x.owner)].key == h.key and Geometry2D.is_point_in_polygon(at + (w.out as Vector2) * 0.4, PackedVector2Array(x.poly)):
			return false
	if over > -float(UD.level):
		return true
	var need := float(UD.room_low if over >= -float(UD.low) else UD.room_stairs)
	door_steps.f = self
	for e: float in [-0.65, 0.0, 0.65]:
		if door_steps.lane_away(at + (w.dir as Vector2) * e) < need:
			return false
	return true


## The squares of ground a four-sided piece takes: dug out, so the hill is not drawn there.
func _cut_cells(poly: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var mr := maps_rect()
	var cells_x := int(mr.size.x / CUT_CELL)
	var cells_z := int(mr.size.y / CUT_CELL)
	var m0 := map_spot(poly[0])
	if is_inf(m0.x):
		return out
	var sh: Vector2 = m0 - poly[0]                         # the whole piece is on one island
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for q in poly:
		lo = lo.min(q + sh)
		hi = hi.max(q + sh)
	for iz in range(maxi(0, int((lo.y - mr.position.y) / CUT_CELL)), mini(cells_z, int((hi.y - mr.position.y) / CUT_CELL) + 1)):
		for ix in range(maxi(0, int((lo.x - mr.position.x) / CUT_CELL)), mini(cells_x, int((hi.x - mr.position.x) / CUT_CELL) + 1)):
			if Plots._inside(poly, Vector2((ix + 0.5) * CUT_CELL + mr.position.x, (iz + 0.5) * CUT_CELL + mr.position.y) - sh):
				out.append(iz * cells_x + ix)
	return out


## Has a back yard been dug out at this spot?
func cut_at(p: Vector2) -> bool:
	var mr := maps_rect()
	var m := map_spot(p)
	if is_inf(m.x) or m.x < mr.position.x or m.y < mr.position.y:
		return false
	var cells_x := int(mr.size.x / CUT_CELL)
	var ix := int((m.x - mr.position.x) / CUT_CELL)
	var iz := int((m.y - mr.position.y) / CUT_CELL)
	return ix < cells_x and iz < int(mr.size.y / CUT_CELL) and dug.size() > 0 and dug[iz * cells_x + ix] != 0


## The back yards: paving at the house's floor level, and a rubble wall with a stone cap along
## the back and both ends, standing a little above the hill it holds.
## S2: the walls round the yards cut into the hill, in the same separate stones and flat caps as the lanes' walls.
func _stone_yards(H: Dictionary, mine: Array, me: int) -> bool:
	var standing := {}
	for yd in yards:
		standing[isle_name(yd.poly[0])] = true
	lane_stone.only_yards(standing)
	var isles := {isle_name(mine[0].poly[0]): mine}
	for nm in isles:
		var works := []                                        # [line, bottoms, tops, face, with caps]
		for yd in isles[nm]:
			if pace.over() and await pace.gone("yards", me):       # FPS2: a few yards in each picture (false: not wanted any more)
				return false
			var q: Array = yd.poly
			var y: float = yd.y
			var mid: Vector2 = ((q[0] as Vector2) + q[1] + q[2] + q[3]) * 0.25
			var line := PackedVector2Array([q[0]])
			for e in [[0, 3], [3, 2], [2, 1]]:
				var a: Vector2 = q[e[0]]
				var b: Vector2 = q[e[1]]
				var segs := maxi(1, int(ceil(a.distance_to(b))))
				for k in range(1, segs + 1):
					line.append(a.lerp(b, float(k) / segs))
			var t := (line[1] - line[0]).normalized()
			var face := 1.0 if Vector2(t.y, -t.x).dot(mid - line[0]) > 0.0 else -1.0
			var top := PackedFloat32Array()
			var bot := PackedFloat32Array()
			for p in line:
				top.append(maxf(_ground_y(p) + float(H.wall_over), y + float(H.wall_min)))
				bot.append(y - 0.2)
			works.append_array(_clear_of_houses(line, bot, top, face, true, mid))
			var out := PackedVector2Array()                      # the outer face, where the ground behind lies well below the wall's top
			var ot := PackedFloat32Array()
			var ob := PackedFloat32Array()
			for i in line.size() + 1:
				var low := INF
				var o := Vector2.ZERO
				if i < line.size():
					var tn := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
					o = line[i] - Vector2(tn.y, -tn.x) * face * float(H.wall_thick)
					low = _ground_y(o)
				if i < line.size() and top[i] - low > 0.3:
					out.append(o)
					ot.append(top[i])
					ob.append(low - 0.3)
				else:
					if out.size() > 1:
						works.append_array(_clear_of_houses(out, ob, ot, -face, false, mid))
					out = PackedVector2Array()
					ot = PackedFloat32Array()
					ob = PackedFloat32Array()
		lane_stone.yards(nm, works, StoneWall.tint(Origins.colour(Origins.of_island(nm))), _rows_from(isles[nm][0].poly[0]), float(H.wall_thick) + 0.12)
	return true


## KA7, N8: a yard's wall as the pieces of it that stand outside every house and off all paving: one that runs into a neighbour stops at his wall (it came out in his doors
## and windows), and goes on after it. mid = the yard's middle; the rest as in _stone_yards.
func _clear_of_houses(line: PackedVector2Array, bot: PackedFloat32Array, top: PackedFloat32Array, face: float, caps: bool, mid: Vector2) -> Array:
	var near := []
	for h in plots.houses:
		if (h.c as Vector2).distance_to(mid) < 24.0:
			near.append_array(Geometry2D.offset_polygon(PackedVector2Array(h.poly), -0.12))
	var paved = outlines()                                     # N8 (Adam, 27 Dec 2026): nor out over a piazza, a quay or a lane: his yard's walls ran out on to the piazza
	var inside := func(p: Vector2) -> bool: return near.any(func(q): return Geometry2D.is_point_in_polygon(p, q)) or not (paved.at(p) as Array).is_empty()
	var out := []
	var cur := [PackedVector2Array(), PackedFloat32Array(), PackedFloat32Array(), face, caps]
	var cut_any := false
	for i in line.size():
		var steps := 1 if i == 0 else maxi(1, ceili(line[i].distance_to(line[i - 1]) / 0.2))
		for k in range(1, steps + 1):
			var u := float(k) / steps
			var p := line[i] if k == steps else line[i - 1].lerp(line[i], u)
			if inside.call(p):
				cut_any = true
				if (cur[0] as PackedVector2Array).size() > 1:
					out.append(cur)
				cur = [PackedVector2Array(), PackedFloat32Array(), PackedFloat32Array(), face, caps]
			elif k == steps or (cur[0] as PackedVector2Array).is_empty() or inside.call(line[i - 1].lerp(line[i], u + 1.0 / steps)):
				cur[0].append(p)
				cur[1].append(bot[i] if k == steps else lerpf(bot[i - 1], bot[i], u))
				cur[2].append(top[i] if k == steps else lerpf(top[i - 1], top[i], u))
	if not cut_any:
		return [[line, bot, top, face, caps]]
	if (cur[0] as PackedVector2Array).size() > 1:
		out.append(cur)
	return out


func _draw_backyards(mb: MeshBuilder, mine: Array, me: int) -> bool:
	if not hill or mine.is_empty():
		return true
	var H: Dictionary = plots.cfg.hill
	var thick: float = H.wall_thick
	var cap := Color(0.74, 0.71, 0.65)
	var stone: bool = StoneRun.on("stone")
	if stone:
		if not await _stone_yards(H, mine, me):
			return false
	for yd in mine:
		var q: Array = yd.poly
		var y: float = yd.y
		# R6: the floor of the cut is trodden earth, not cobbles (the hill is not drawn here, so something must be)
		if SoftFoot.on():                                     # V10: earth and fine gravel, with pebbles along the walls
			SoftFoot.yard_floor(mb, q, y + 0.02)
		else:
			mb.quad("yard_earth", _v3(q[0], y + 0.02), _v3(q[1], y + 0.02), _v3(q[2], y + 0.02), _v3(q[3], y + 0.02), Vector3.UP)
		if stone:
			continue
		var mid: Vector2 = ((q[0] as Vector2) + q[1] + q[2] + q[3]) * 0.25
		for e in [[3, 2, 0.0], [0, 3, 0.03], [1, 2, 0.03]]:
			var a: Vector2 = q[e[0]]
			var b: Vector2 = q[e[1]]
			var nn := Vector2(-(b - a).y, (b - a).x).normalized()        # pointing away from the yard
			if nn.dot((a + b) * 0.5 - mid) < 0.0:
				nn = -nn
			a -= nn * float(e[2])
			b -= nn * float(e[2])
			var segs := maxi(1, int(ceil(a.distance_to(b))))
			for k in segs:
				var p0 := a.lerp(b, float(k) / segs)
				var p1 := a.lerp(b, float(k + 1) / segs)
				var t0 := maxf(_ground_y(p0) + float(H.wall_over), y + float(H.wall_min))
				var t1 := maxf(_ground_y(p1) + float(H.wall_over), y + float(H.wall_min))
				var o0 := p0 + nn * thick
				var o1 := p1 + nn * thick
				var bot := minf(y, minf(_ground_y(o0), _ground_y(o1))) - 0.3
				mb.quad("rubble", _v3(p0, y - 0.2), _v3(p1, y - 0.2), _v3(p1, t1), _v3(p0, t0), Vector3(-nn.x, 0, -nn.y))
				mb.quad("rubble", _v3(o0, bot), _v3(o1, bot), _v3(o1, t1), _v3(o0, t0), Vector3(nn.x, 0, nn.y))
				mb.quad("stone", _v3(p0, t0), _v3(p1, t1), _v3(o1, t1), _v3(o0, t0), Vector3.UP, cap)
			# close the two ends of this stretch of wall
			for end in [[a, 1.0], [b, -1.0]]:
				var pe: Vector2 = end[0]
				var te := maxf(_ground_y(pe) + float(H.wall_over), y + float(H.wall_min))
				var oe := pe + nn * thick
				var along := (a - b).normalized() * float(end[1])
				mb.quad("rubble", _v3(pe, y - 0.2), _v3(oe, y - 0.2), _v3(oe, te), _v3(pe, te), Vector3(along.x, 0, along.y))
	return true


## A house wall in the world: its two ends, its direction, the way it faces and what it looks onto.
func _wall(h: Dictionary, i: int) -> Dictionary:
	var ax := Vector2(cos(h.yaw), -sin(h.yaw))
	var n: Vector2 = -(h.back as Vector2)
	var local: Array = h.local
	var cnt := local.size()
	var p: Vector2 = (h.m as Vector2) + ax * local[i].x + n * local[i].y
	var q: Vector2 = (h.m as Vector2) + ax * local[(i + 1) % cnt].x + n * local[(i + 1) % cnt].y
	var length := p.distance_to(q)
	var dir := (q - p) / maxf(length, 0.001)
	var out := Vector2(-dir.y, dir.x)
	if out.dot((p + q) * 0.5 - (h.c as Vector2)) < 0.0:
		out = -out
	return {"p": p, "q": q, "len": length, "dir": dir, "out": out, "face": h.faces[i]}


## The ground a wall stands on at a spot just outside it: the lane or paving beside a lane,
## a back yard's floor where one has been cut, the hill elsewhere.
func _foot_y(at: Vector2, face: String, fy: float) -> float:
	if cut_at(at):
		return fy
	var ap := apron_y(at)                                      # KA7: the piazza's paving runs up to this wall
	if is_finite(ap):
		return ap
	return _pave_y(at) if face == "lane" else _ground_y(at)


func _draw_bases() -> void:
	base_kit.visible = show_houses                            # (tool stops: they wait unseen while the boxes are shown)
	if not show_houses:
		_bases_sig = 0                                         # (looked at again when the houses are back)
		return
	var me := pace.begin("bases")
	var sig := _bases_key()
	for isle in marks.by:                                     # V3: island by island, and only where something changed
		var M: Dictionary = marks.by[isle]
		var key := hash([M.geo, M.ways, M.places, _f2_sig.land, M.houses.map(func(h: Dictionary) -> Array: return [look_stone(h), int(h.get("seed", 0))]), (_uphill_of.get(isle, {}) as Dictionary).get("yards", [])])
		if marks.same("bases", isle, key):
			continue
		var piece := Node3D.new()
		if hill and not await _kit_bases(piece, M.houses, me):
			piece.free()
			return
		TownMarks.hang(base_kit, isle, piece)
		marks.done("bases", isle, key)
	marks.sweep("bases", base_kit)
	_bases_sig = sig


## H2: the stone of the base under each house. When that changes the bases are drawn again. (D7: houses of every level stand on the
## stone of the Level 1 walls, so a house that is plastered at Level 2 keeps its base.)
func _bases_key() -> int:
	var out := []
	if hill:
		for h in plots.houses:
			if not h.has("cottage"):
				out.append([h.m, look_stone(h), int(h.get("seed", 0))])
	return hash(out)


## D7: does so much of the base under a house show that no foot of stones runs round its walls? (The base itself goes up to the floor.)
func _on_a_base(h: Dictionary) -> bool:
	Look.level1_ready()
	return hill and _base_most(h) >= float(Look.level1.foot.up_to)


## H2: how much of the base under a house shows, at the most, on its open walls.
func _base_most(h: Dictionary) -> float:
	var most := 0.0
	for i in (h.local as Array).size():
		var w := _wall(h, i)
		if w.len < 0.3 or w.face == "party":
			continue
		for k in 3:
			var at: Vector2 = (w.p as Vector2).lerp(w.q, k * 0.5)
			most = maxf(most, float(h.floor_y) - _foot_y(at + (w.out as Vector2) * 0.45, w.face, float(h.floor_y)))
	return most


## The base under each house as kit pieces (v1.42, tools/kit/hillside.py): runs of battered rubble
## that hang from the floor line into the ground, the dressed band along the top where base
## shows, corner stones where two open walls meet, and on lanes a cellar door or barred vents.
## The materials for the hillside kit pieces, by slot name.
func _kit_km() -> Dictionary:
	if not mats.has("kit_stone"):                       # normally made with the first kit house
		for pair in [["kit_stone", Color(0.72, 0.69, 0.63)], ["kit_iron", Color(0.07, 0.07, 0.07)], ["kit_interior", Color(0.04, 0.035, 0.03)], ["kit_wood", Color(0.42, 0.31, 0.22)]]:
			var sm := StandardMaterial3D.new()
			sm.vertex_color_use_as_albedo = true
			sm.albedo_color = pair[1]
			sm.roughness = 0.9
			mats[pair[0]] = sm
	return {"Rubble": mats.get("rubble", flat_mat), "Stone": mats["kit_stone"], "Iron": mats["kit_iron"], "Interior": mats["kit_interior"], "Wood": mats["kit_wood"]}


## (V3: of these houses, on `into`. False: not wanted any more.)
func _kit_bases(into: Node3D, houses: Array, me: int) -> bool:
	Kit.ready()
	if not Kit.has("base_2400"):
		return true
	var B: Dictionary = plots.cfg.hill.base
	var P: Dictionary = Kit.pieces["base_2400"]
	var pw: float = P.width
	var drop: float = P.drop
	var top_out: float = P.top_out
	var km := _kit_km()
	var many := {}                                      # "piece/node" -> transforms; drawn as one batch each
	var of_stone := [""]                                # M2: the stone of the house being drawn
	var own := [Color()]                                # H2: a Level 1 house's own number, floor height and light, for its batch
	var customs := {}
	var put := func(piece: String, node: String, xf: Transform3D) -> void:
		var key := piece + "/" + node + ("/" + str(of_stone[0]) if of_stone[0] != "" else "")
		if not many.has(key):
			many[key] = []
		many[key].append(xf)
		if str(of_stone[0]).begins_with("L1-"):
			if not customs.has(key):
				customs[key] = []
			customs[key].append(own[0])
	for h in houses:
		if pace.over() and await pace.gone("bases", me):
			return false
		if h.has("cottage"):                                    # v1.217: it brings its own base
			continue
		of_stone[0] = look_stone(h)
		var fy: float = h.floor_y
		var plain_base := false                              # H2: the wall's own stone carries on down, with no pale band
		var kmh := km
		if look_stone(h) != "":                                 # D7: under houses of every level (H2: only the bare ones)
			var LH := Look.level1_house(int(h.get("seed", 0)))
			own[0] = Color(LH.r, fy, LH.k)
			of_stone[0] = "L1-%s-%d" % [look_stone(h), LH.which]
			plain_base = not bool(Look.level1.base_band)
			kmh = _stone_km(km, of_stone[0])
		var cnt: int = (h.local as Array).size()
		var rng := RandomNumberGenerator.new()
		rng.seed = int(h.seed) * 131 + 17
		var walls := []
		var shows := []                                 # per wall: base showing at its start and its end
		for i in cnt:
			var w := _wall(h, i)
			walls.append(w)
			shows.append([0.0, 0.0])
			if w.len < 0.3:
				continue
			var out3 := Vector3(w.out.x, 0, w.out.y)
			var x3 := Vector3.UP.cross(out3)            # the piece's own "along the wall"
			var lane: bool = w.face == "lane"
			var party: bool = w.face == "party"
			var lean: float = float(B.batter_lane) if lane else float(B.batter)
			var segs := maxi(1, int(ceil(float(w.len) / 1.0)))
			var hs := []
			var feet := []
			for k in segs + 1:
				var at: Vector2 = (w.p as Vector2).lerp(w.q, float(k) / segs)
				var g := _foot_y(at + (w.out as Vector2) * 0.45, w.face, fy)
				hs.append(fy - g)
				feet.append(g)
			shows[i] = [0.0 if party else float(hs[0]), 0.0 if party else float(hs[segs])]
			# the runs: as many as fit, all stretched alike, like bays
			var set_in: Vector2 = -(w.out as Vector2) * (top_out + 0.002 if plain_base and not party else 0.0)   # H2: flush with the wall above
			var n := maxi(1, int(round(float(w.len) / pw)))
			var sx := float(w.len) / (n * pw)
			for j in n:
				var k0 := int(floor(float(j) / n * segs))
				var k1 := mini(segs, int(ceil(float(j + 1) / n * segs)))
				var most := -99.0
				for k in range(k0, k1 + 1):
					most = maxf(most, hs[k])
				if most < -0.05 and not party:
					continue                            # the ground stands above the floor all along here
				var mid: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * ((j + 0.5) / n * float(w.len)) + set_in
				var xf := Transform3D(Basis(x3 * sx, Vector3.UP, out3), _v3(mid, fy + (0.03 if plain_base else -0.004)))
				var names: Array = [P.party] if party else (P.lane_runs if lane else P.runs)
				put.call("base_2400", names[rng.randi() % names.size()], xf)
				if most > drop - 0.5:                   # a very tall base: a second run below the first
					put.call("base_2400", names[rng.randi() % names.size()], xf.translated(Vector3(0, -drop, 0) + out3 * (0.0 if party else minf(float(B.batter_max), lean * drop))))
				if most > float(B.band_from) and not party and not plain_base:
					put.call("base_2400", P.band, xf)
			if w.len < 3.0:
				continue
			if not lane:                                       # v1.168: a tall base facing away from the lanes (the valley side of a hillside house): barred vents high up
				if str(w.get("face", "")) == "party" or not B.has("back_vent_from"):
					continue
				var basis_b := Basis(x3, Vector3.UP, out3)
				var last_u := -INF
				for kb in segs:
					var hb: float = minf(hs[kb], hs[kb + 1])
					var ub := (float(kb) + 0.5) / segs * float(w.len)
					if hb < float(B.back_vent_from) or ub < 0.9 or ub > float(w.len) - 0.9 or ub - last_u < float(B.back_vent_every):
						continue
					var ctrb: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * ub + set_in
					var vyb: float = fy - float(B.back_vent_below)
					var offb: float = top_out + minf(float(B.batter_max), lean * (fy - vyb))
					Kit.add(into, "base_vent", "Vent", Transform3D(basis_b, _v3(ctrb + (w.out as Vector2) * offb, vyb)), kmh)
					last_u = ub
				continue
			# openings in a base that faces a lane: one cellar door where it is tall enough,
			# otherwise small vents
			var door_done := false
			var k := 0
			var basis := Basis(x3, Vector3.UP, out3)
			while k < segs:
				var hh: float = minf(hs[k], hs[k + 1])
				var u := (float(k) + 0.5) / segs * float(w.len)
				var ctr: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * u + set_in
				var gy: float = maxf(feet[k], feet[k + 1])
				if not door_done and hh >= float(B.door_from) and u > 1.0 and u < float(w.len) - 1.0:
					var off: float = top_out + minf(float(B.batter_max), lean * (fy - gy))
					Kit.add(into, "base_door", "Door", Transform3D(basis, _v3(ctr + (w.out as Vector2) * off, gy)), kmh)
					door_done = true
					_dbg.append("cellar %.0f,%.1f,%.0f,%.0f" % [ctr.x, gy + 1.0, ctr.y, rad_to_deg(atan2(w.out.x, w.out.y))])
					k += 3
					continue
				if hh >= float(B.vent_from) and hh < float(B.door_from) and u > 0.8 and u < float(w.len) - 0.8 and rng.randf() < float(B.vent_chance):
					var vy: float = gy + hh * 0.5 + 0.05
					var offv: float = top_out + minf(float(B.batter_max), lean * (fy - vy))
					Kit.add(into, "base_vent", "Vent", Transform3D(basis, _v3(ctr + (w.out as Vector2) * offv, vy)), kmh)
					k += 3
					continue
				k += 1
		# corner stones where two open walls meet at an outward corner and base shows
		for i in cnt:
			var a: Dictionary = walls[i]
			var b: Dictionary = walls[(i + 1) % cnt]
			if a.len < 0.3 or b.len < 0.3 or a.face == "party" or b.face == "party":
				continue
			if (a.out as Vector2).dot(b.dir) > -0.2:
				continue                                # an inward corner, or nearly straight on
			if maxf(shows[i][1], shows[(i + 1) % cnt][0]) < 0.3:
				continue
			for pair in [[a, a.q, -(a.dir as Vector2)], [b, b.p, b.dir]]:
				var w: Dictionary = pair[0]
				var out3 := Vector3(w.out.x, 0, w.out.y)
				var x3 := Vector3.UP.cross(out3)
				var body: Vector2 = pair[2]              # the way the wall runs from the corner
				var plus := Vector2(x3.x, x3.z).dot(body) > 0.0
				var node := ("LaneQuoin" if w.face == "lane" else "Quoin") + ("A" if plus else "B")
				put.call("base_quoins", node, Transform3D(Basis(x3, Vector3.UP, out3), _v3(pair[1] - ((a.out as Vector2) + b.out) * (top_out + 0.002) * (1.0 if plain_base else 0.0), fy - 0.004)))
	_kit_batches(many, km, into, customs)
	return true


func _stone_km(km: Dictionary, origin: String) -> Dictionary:
	if not _stone_kms.has(origin) and origin.begins_with("L1"):   # H2: "L1-<stone>-<which wall>" is a base; D7: "L1s-..." the outside stairs
		_stone_kms[origin] = Look.level1_base(km, origin.get_slice("-", 1), int(origin.get_slice("-", 2)), origin.begins_with("L1s-"))
	if not _stone_kms.has(origin):
		var t := Origins.tint(origin, float(Origins.cfg.looks.base_mix))
		var out := km.duplicate()
		for slot in ["Rubble", "Stone"]:
			var m: Material = (km[slot] as Material).duplicate()
			if m is ShaderMaterial:
				var was = m.get_shader_parameter("tint")
				var w: Color = Color(was.x, was.y, was.z) if was is Vector3 else (was if was is Color else Color(1, 1, 1))
				m.set_shader_parameter("tint", w * t)
			elif m is StandardMaterial3D:
				m.albedo_color = m.albedo_color * t
			out[slot] = m
		_stone_kms[origin] = out
	return _stone_kms[origin]


## Draw many copies of kit pieces, one batch per kind. many: "piece/node" -> [Transform3D].
func _kit_batches(many: Dictionary, km_all: Dictionary, parent: Node3D, customs := {}) -> void:
	for key in many:
		var km := km_all
		var piece: String = key.get_slice("/", 0)
		var node: String = key.get_slice("/", 1)
		var mesh := Kit.mesh(piece, node)
		if mesh == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = customs.has(key)
		mm.mesh = mesh
		mm.instance_count = many[key].size()
		for i in many[key].size():
			mm.set_instance_transform(i, many[key][i])
			if customs.has(key):
				mm.set_instance_custom_data(i, customs[key][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		var slot := mesh.surface_get_material(0).resource_name if mesh.surface_get_material(0) else ""
		if key.get_slice_count("/") > 2:                    # M2: this batch is of one stone
			km = _stone_km(km, key.get_slice("/", 2))
		if km.has(slot):
			mmi.material_override = km[slot + "@Quoin" if piece == "base_quoins" and km.has(slot + "@Quoin") else slot]
		if mesh.get_surface_count() > 1:                    # more than one material: a copy with ours set on it
			if not _kit_copies.has(key):
				var copy: Mesh = mesh.duplicate()
				for si in copy.get_surface_count():
					var sm2 := mesh.surface_get_material(si)
					if sm2 and km.has(sm2.resource_name):
						copy.surface_set_material(si, km[sm2.resource_name])
				_kit_copies[key] = copy
			mm.mesh = _kit_copies[key]
			mmi.material_override = null
		parent.add_child(mmi)


## H2: dirt, loose stones, weeds and grass where bare stone houses stand on open earth. V10: and at every painted house, with dirt on the wall and
## a line of soil on whatever lies before it (scripts/soft_foot.gd); on open earth a house that is plastered keeps the strip it had.
func _draw_house_feet() -> void:
	var me := pace.begin("feet")
	var soft: bool = hill and show_houses and SoftFoot.on()
	var list := []                                            # the houses that get one: the bare ones, and V10 the painted ones
	var piazzas := []
	for sv in services:
		if Towns.has_piazza(str(sv.kind)) and not sv.has("site"):
			piazzas.append(sv.at)
	if hill and show_houses:
		for h in plots.houses:
			if house_nodes.has(h.key) and not h.has("cottage") and (soft or house_bare(h)):
				list.append(h)
	var from := hash([_lane_looks, piazzas])
	if soft:                                                  # V10: these lie on the paving and in the yards too
		soft_foot.f = self
		from = hash([from, soft_foot.town(), Levelling.pads])  # (try 3: what lies in each square of the town is worked out once, for this question and for the drawing)
	var sig := hash([list.map(func(h): return h.key), from, soft])
	if house_feet != null and sig == _feet_sig:
		return
	if not soft or house_feet == null or _feet_sig == 0 or not soft_foot.lies():
		if house_feet != null:
			house_feet.queue_free()
		house_feet = Node3D.new()
		house_feet.name = "HouseFeet"
		add_child(house_feet)
		soft_foot.forget()
	if soft:
		_feet_sig = -1                                        # (begun, not done: if it is cut off, the next drawing goes on with what there is)
		if not await soft_foot.draw(house_feet, list, piazzas, hash([piazzas, Levelling.pads]), me):
			return
	elif not list.is_empty():
		var solid := _beside_lanes(false)
		var foot := LaneStone.Foot.new(_ground_y)
		for h in list:
			_earth_foot(foot, h, solid, piazzas)
		var sw := StoneWall.new(7)
		foot.commit(house_feet, sw, StoneWall.tint(Origins.colour(Origins.of_island("Capraia"))))
		sw.commit(house_feet)
	_feet_sig = sig


## The strip of dirt, loose stones and plants along those walls of one house that stand on open earth, into `foot`.
## part (V10, 26 Dec, try 3): a painted house: what the soft foot has just found along its walls (walls, spots, outs), so that nothing is asked anew.
func _earth_foot(foot: LaneStone.Foot, h: Dictionary, solid: Dictionary, piazzas: Array, part := {}) -> void:
	Look.level1_ready()
	var G: Dictionary = Look.level1.grass
	var B: Dictionary = plots.cfg.hill.base
	var info: Dictionary = (house_nodes[h.key] as Node).get_meta("info", {})
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(h.seed), "grass"])
	var bare := house_bare(h)
	var pitch := float(SoftFoot.cfg.bare_step) if bare and SoftFoot.on() else 0.6      # (V10, try 3: as far apart as at painted houses nearly, that makes up for part of their work)
	foot.cut = pitch + 0.01
	for i in (h.local as Array).size():
		var w: Dictionary = part.walls[i] if part.has("walls") else _wall(h, i)
		if w.len < 1.0 or w.face == "party":
			continue
		if not bare and ((w.face == "lane" and i == 0) or not part.spots.has(i)):   # V10: a front stands on its lane's paving; others may have no open earth before them
			continue
		var gaps := []                                       # along the wall: where a door is, and its step
		if i < (info.get("walls", []) as Array).size():
			for bay in info.walls[i].bays:
				if bay.ground in ["door", "archdoor"] or int(bay.get("door_floor", 0)) > 0:
					gaps.append(float(bay.u))
		if not bare:                                         # V10: a painted house: along the same spots as its soft foot
			var S: Array = part.spots[i]
			var outs: Array = part.outs[i]
			var line := PackedVector2Array()
			var given := []
			for k in S.size():
				var s: Array = S[k]
				var u := float(s[3])
				var ok: bool = rng.randf() > float(G.gaps) and s[0] == "earth" and not gaps.any(func(g: float) -> bool: return absf(u - g) <= float(G.door))
				if ok and not _lane_looks.is_empty():
					var ns: Array = plots._near_kept.get(SoftFoot._beside(w, u), [-1, 0, 99.0])      # (only where a lane is near enough that it was asked for)
					if ns[0] >= 0 and ns[2] < 4.5 and _lane_looks.has(ns[0]):
						var L: PackedInt32Array = _lane_looks[ns[0]]
						ok = L.is_empty() or L[mini(ns[1], L.size() - 1)] <= 0
				if ok:
					line.append(outs[k][0])
					given.append(outs[k])
				if (not ok or k == S.size() - 1) and not line.is_empty():
					if line.size() > 1:
						foot.along(line, 1.0, given)
					line = PackedVector2Array()
					given = []
			continue
		var n := maxi(1, ceili(float(w.len) / pitch))
		var run := PackedVector2Array()
		for k in n + 1:
			var u := float(w.len) * k / n
			var at: Vector2 = (w.p as Vector2).lerp(w.q, float(k) / n)
			var ok := rng.randf() > float(G.gaps)
			for g: float in gaps:
				ok = ok and absf(u - g) > float(G.door)
			if ok:                                           # (V10, 26 Dec, try 3: nothing is asked of the ground where nothing lies anyway)
				var show := maxf(0.0, float(h.floor_y) - _ground_y(at + (w.out as Vector2) * 0.45))
				var lean: float = float(B.batter_lane) if w.face == "lane" else float(B.batter)
				at += (w.out as Vector2) * minf(float(B.batter_max), lean * show)
				ok = _foot_open(at + (w.out as Vector2) * 0.4, solid, piazzas)
				ok = ok and not (SoftFoot.on() and soft_foot.on_quay(at + (w.out as Vector2) * 0.4))      # V10: nothing on a quay
			if ok:
				run.append(at)
			if (not ok or k == n) and not run.is_empty():
				if run.size() > 1:
					var t := (run[1] - run[0]).normalized()
					foot.along(run, 1.0 if Vector2(t.y, -t.x).dot(w.out) > 0.0 else -1.0)
				run = PackedVector2Array()


## Whether the ground here is open earth: no paved lane or apron, no other house, no piazza and no dug yard.
func _foot_open(p: Vector2, solid: Dictionary, piazzas: Array) -> bool:
	if cut_at(p) or _paved_beside(solid, p):
		return false
	var ns := plots.nearest_sample(p)
	if ns[0] >= 0 and ns[2] < 4.5 and _lane_looks.has(ns[0]):
		var L: PackedInt32Array = _lane_looks[ns[0]]
		if not L.is_empty() and L[mini(ns[1], L.size() - 1)] > 0:
			return false
	for z: Vector2 in piazzas:
		if p.distance_to(z) < 40.0 and p.distance_to(z) <= Towns.rim(z, (p - z).angle()) + 0.4:
			return false
	return true


## S1 (v1.316): a thin mark lying on the ground from a to b. In short pieces, each level across, and left out where the
## ground steps (a piazza's edge, a lane's wall): one long strip with its two edges at different heights stood up there
## as a plain white slab.
func _ground_line(mb: MeshBuilder, a: Vector2, b: Vector2, half: float, lift: float, col: Color) -> void:
	var L := a.distance_to(b)
	if L < 0.01:
		return
	var n := Vector2(-(b - a).y, (b - a).x).normalized() * half
	var cnt := maxi(1, ceili(L / 0.5))
	var y0 := height(a.x, a.y)
	for i in cnt:
		var p := a.lerp(b, float(i) / cnt)
		var q := a.lerp(b, float(i + 1) / cnt)
		var y1 := height(q.x, q.y)
		var low := minf(height(p.x - n.x, p.y - n.y), height(q.x + n.x, q.y + n.y))
		var top := maxf(height(p.x - n.x, p.y - n.y), height(q.x + n.x, q.y + n.y))
		if maxf(absf(y1 - y0), top - low) < 0.75 * L / cnt:
			mb.quad("preview", _v3(p - n, y0 + lift), _v3(p + n, y0 + lift), _v3(q + n, y1 + lift), _v3(q - n, y1 + lift), Vector3.UP, col)
		y0 = y1


## Doorsteps (v1.24). Every door gets a stone threshold. Where the lane is lower than the floor
## at the door, a landing at floor level and a flight of steps along the wall, climbing down in
## whichever direction the lane comes up to meet it soonest. Numbers: plots.json -> hill.steps.
## X1, X2 (25 Dec 2026): scripts/door_steps_view.gd draws them now; what follows here is the old way, for the switches in Test tools.
func _draw_steps() -> void:
	for c in step_kit.get_children():
		c.queue_free()
	door_steps.clear()
	if hill and show_houses and DoorSteps.on():             # X1, X2: a rail on some of the stairs, low steps that face the lane
		door_steps.draw(self, step_kit)
		return
	door_steps._cellars_back(self)
	if hill and show_houses:
		var T: Dictionary = plots.cfg.hill.steps
		var SP: Dictionary = Kit.pieces.get("steps", {})
		var many := {}
		var customs := {}
		var of_stone := [""]                                       # D7: the Level 1 stone of the house being drawn, as its base has it, and that house's own numbers
		var own := [Color()]
		var gh: float = Kit.dim("ground_h")
		var uh: float = Kit.dim("upper_h")
		var put := func(node: String, at2: Vector2, top: float, out3: Vector3) -> void:
			var key := "steps/" + node + str(of_stone[0])
			if not many.has(key):
				many[key] = []
			many[key].append(Transform3D(Basis(Vector3.UP.cross(out3), Vector3.UP, out3), _v3(at2, top)))
			if DoorStepsView.keep:
				door_steps.old_pieces.append([node, many[key][-1]])
			if of_stone[0] != "":
				if not customs.has(key):
					customs[key] = []
				customs[key].append(own[0])
		for h in plots.houses:
			if not house_nodes.has(h.key) or not (house_nodes[h.key] as Node).has_meta("info"):
				continue
			of_stone[0] = ""
			if look_stone(h) != "":
				var LH := Look.level1_house(int(h.get("seed", 0)))
				of_stone[0] = "/L1s-%s-%d" % [look_stone(h), LH.which]
				own[0] = Color(LH.r, h.floor_y, LH.k)
			var info: Dictionary = house_nodes[h.key].get_meta("info")
			var fy0: float = h.floor_y
			for i in mini((info.walls as Array).size(), (h.local as Array).size()):
				var w := _wall(h, i)
				for bay in info.walls[i].bays:
					var upf: int = bay.get("door_floor", 0)
					if not (bay.ground in ["door", "archdoor"]) and upf == 0:
						continue
					var fy := fy0 + (gh + uh * (upf - 1) if upf > 0 else 0.0)   # the floor this door is on
					var out: Vector2 = w.out
					var dir: Vector2 = w.dir
					var at: Vector2 = (w.p as Vector2) + dir * float(bay.u)
					var out3 := Vector3(out.x, 0, out.y)
					var deep: float = T.depth
					var ly := _pave_y(at + out * (deep + 0.3))
					var drop := fy - ly
					if drop < float(T.from):
						if drop > -0.12:
							if upf == 0:                         # level with the lane: pots by the door (v1.45)
								HousePlants.doorstep(info.walls[i].node, bay, HousePlants.band(h.wealth, house_bare(h)), int(h.seed), pot_slots(h.m))
							put.call(SP.threshold, at, fy, out3)
						continue
					# the landing, solid down into the lane
					var lw: float = T.landing
					put.call(SP.landing, at, fy, out3)
					# which way to go down: try both ways along the wall, take the shorter flight
					var best := []
					for sgn: float in [1.0, -1.0]:
						var flight := []
						var top := fy
						var ok := false
						for sidx in int(T.max_steps):
							top -= drop / ceilf(drop / float(T.riser)) if sidx == 0 else float(T.riser)
							var u := lw * 0.5 + float(T.tread) * (sidx + 0.5)
							var sp := at + dir * (sgn * u)
							var g := _pave_y(sp + out * (deep + 0.3))
							if top <= g + 0.03:
								ok = true
								break
							flight.append([sp, top, g])
						if ok and (best.is_empty() or flight.size() < (best[0] as Array).size()):
							best = [flight]
					if best.is_empty():
						continue
					var shade := 0
					_dbg.append("steps%d %.0f,%.1f,%.0f,%.0f drop %.2f" % [(best[0] as Array).size(), at.x, fy, at.y, rad_to_deg(atan2(out.x, out.y)), drop])
					var flight: Array = best[0]
					if flight.size() >= 3 and upf == 0:               # pots up the steps, on the wall side (v1.46)
						var srng := RandomNumberGenerator.new()
						srng.seed = hash([int(h.seed), i, int(bay.i), "steppots"])
						if srng.randf() < float(HousePlants.cfg.step_pots[h.wealth]):
							var last: Array = flight[-1]
							var down: Vector2 = ((last[0] as Vector2) - at).normalized()
							var foot: Vector2 = (last[0] as Vector2) + down * (float(T.tread) * 0.5) + out * 0.2
							var variant: String = "Row3" if flight.size() < 5 else ("Row5" if srng.randf() < 0.5 else "Row5Mixed")
							var scols := HousePlants.colours(int(h.seed))
							scols.merge(pot_slots(h.m), true)
							HousePlants._put(step_kit, "doorstep", "step_pots", variant, _v3(foot, float(last[2])), scols, rad_to_deg(atan2(-down.x, -down.y)))
					for st in best[0]:
						var sp2: Vector2 = st[0]
						var top2: float = st[1]
						shade += 1
						put.call(SP.steps[shade % (SP.steps as Array).size()], sp2, top2, out3)
		_kit_batches(many, _kit_km(), step_kit, customs)


func _draw_lanes() -> void:
	var me := pace.begin("lanes")
	var met: Meets = meets() if hill else null                      # KA3: where the lanes' edges are open: the record as it is now, for all of this drawing
	var LS: Dictionary = Play.cfg.get("lane_surface", {})      # follow-on C: dirt first, paving as the houses along a lane rise
	var by_lane := {}                                          # lane -> [[front middle, house level], ...]
	for h in plots.houses:
		if str(h.get("kind", "")) != "annex" and h.has("path"):
			if not by_lane.has(int(h.path)):
				by_lane[int(h.path)] = []
			by_lane[int(h.path)].append([h.m, int(h.get("level", 1))])
	var stone: bool = StoneRun.on("stone")      # S2: edges and walls in separate stones, floors in worn cobbles
	LaneStone.ready()
	var J := {}
	if stone:                                                 # W2: no wall or edging stones where a ramp's way comes in
		J = ramp_joins()
		_lanes_joins = _lanes_open()
	if stone:
		LaneStone.ready()
		if lane_stone.root.get_parent() == null:
			lanes_mi.add_child(lane_stone.root)
		lane_stone.laid = 0
		lane_stone.keep_only(plots.lines.size())
	lane_stone.root.visible = stone
	lanes_mi.mesh = null
	for pi in _lane_looks.keys():
		if pi >= plots.lines.size():
			_lane_looks.erase(pi)
	for isle_no in marks.by:                                  # V3: island by island, and only where something changed
		if pace.over() and await pace.gone("lanes", me):
			return
		var M: Dictionary = marks.by[isle_no]
		var key := hash([M.ways, M.places, _f2_sig.land, LS, M.lanes.map(func(li: int) -> Array: return by_lane.get(li, [])), M.wedges, M.houses.map(func(h: Dictionary) -> Array: return h.poly),
			_lanes_joins, stone, ramps().made_key(), SoftFoot.on(), M.lanes.map(func(li: int) -> int: return met.edge_key(met.number(li))) if met != null else 0])
		if marks.same("lanes", isle_no, key):
			continue
		var piece := await _lanes_of(isle_no, me, by_lane, J, met)
		if piece == null:
			return
		TownMarks.hang(lanes_mi, isle_no, piece)
		marks.done("lanes", isle_no, key)
	marks.sweep("lanes", lanes_mi)
	_lane_mats = {}
	for isle_no in marks.by:
		_lane_mats.merge(_lane_mats_of.get(isle_no, {}))
	floor_tracks_refresh()                                    # PL4: the piazzas' worn tracks follow the lanes


var _beside_kept := {}                                         # Y3: island -> what lies beside its lanes (_beside_lanes), as they were last drawn


## One island's lanes (null: not wanted any more).
func _lanes_of(isle_no: int, me: int, by_lane: Dictionary, J: Dictionary, met: Meets) -> MeshInstance3D:
	var mb := MeshBuilder.new()
	var hw := plots.half_w
	var pale := Color(0.80, 0.76, 0.69)
	var tread_col := Color(0.76, 0.73, 0.67)
	var LS: Dictionary = Play.cfg.get("lane_surface", {})
	var stone: bool = StoneRun.on("stone")
	var lane_mats := {}
	var looks := {}
	var M: Dictionary = marks.by[isle_no]
	var beside := {}
	var foot_steps := {}
	var qs := quays().standing()
	var sandy := stone and hill and SoftFoot.on()             # Y3: sand between the outer stones where the paving ends at open ground
	if stone:
		beside = _beside_lanes(true, M)
		for sv in services:                                     # G5: nor where the slope of a breakwall does
			if not (sv.get("land", []) as Array).is_empty() and isle_at(sv.at) == isle_no:
				_note_beside(beside, PackedVector2Array(sv.land))
		foot_steps = _foot_steps(isle_no)
		for q: PackedVector2Array in feet().gaps(foot_steps.keys()):   # P1: nor where the way from a pier's foot does (O1: unless the lane lies higher there: then its wall goes on, with steps before it)
			if isle_at(q[0]) == isle_no:
				_note_beside(beside, q)
		for k in J:
			if not J[k].is_empty() and str(J[k].kind) == "lane":
				_note_beside(beside, RampJoin.shape(J[k], RampJoin.half_of(J[k])))
		for r in ramps().on_ground():                            # R2: nor where a ramp comes down on open ground
			if isle_at(r.top) == isle_no:
				_note_beside(beside, Ramps.shape(r, 0.0, 0.6))
		_beside_kept[isle_no] = beside                          # Y3: for the paving before the houses
	for pi: int in M.lanes:
		var lk := PackedInt32Array()
		lk.resize((plots.lines[pi].pts as PackedVector2Array).size())
		var ln: Dictionary = plots.lines[pi]
		var pts: PackedVector2Array = ln.pts
		var nrm: PackedVector2Array = ln.nrm
		var ys: PackedFloat32Array = lane_ys[pi]
		var aslant: PackedFloat32Array = lane_tilt.get(pi, PackedFloat32Array())   # R2: where it comes up to a ramp's foot
		var others := ~plots.path_bit(pi)
		var prev_end := -1e9
		var isle := isle_name(pts[0]) if pts.size() > 0 else ""
		var stairs := []                                        # S3: the lane's steps, for LaneStone
		var was_step := false
		var edges := [_lane_edge(), _lane_edge()] if stone else []
		var pieces := []                                        # Y3: its floor, piece by piece, and what lies along each side
		var sides := [PackedByteArray(), PackedByteArray()]
		if sandy:
			sides[0].resize(pts.size())
			sides[1].resize(pts.size())
		var codes := [_edge_codes(met, pi, 0), _edge_codes(met, pi, 1)] if stone and met != null else []   # KA3: what each side does along each piece
		var tails := [met.tail(pi, false), met.tail(pi, true)] if not codes.is_empty() else [{}, {}]
		var made := ramps().lane_ramp(pi)                        # R1: which of its pieces the player made a ramp of
		for i in pts.size() - 1:
			if i % 8 == 7 and pace.over() and await pace.gone("lanes", me):
				return null
			var a := pts[i]
			var b := pts[i + 1]
			var na := nrm[i]
			var nb := nrm[i + 1]
			# the height at each end of this half-metre piece: sloping on a ramp, level on a step
			var ya: float = ys[i]
			var yb: float = ys[i + 1]
			var stepped: bool = absf(yb - ya) / maxf(a.distance_to(b), 0.01) > STEP_GRADE and not bool(plots.lines[pi].get("cart", false))   # carts plan D1: a cart road is never built as steps
			var on_ramp := i < made.size() and made[i] == 1
			if on_ramp:
				stepped = false
				if stone and (i == 0 or made[i - 1] == 0):          # its cross-ribs
					var to := i
					while to < made.size() and made[to] == 1:
						to += 1
					stairs.append_array(_lane_ribs(pts, nrm, ys, i, to))
			if stepped:
				ya = (ya + yb) * 0.5
				yb = ya
			var ta := 0.0 if stepped or aslant.is_empty() else aslant[i] * hw       # (so much higher at the side its normal points to)
			var tb := 0.0 if stepped or aslant.is_empty() else aslant[i + 1] * hw
			var up := Vector3.UP
			if not stepped and absf(yb - ya) > 0.0005:
				var along := Vector3(b.x - a.x, yb - ya, b.y - a.y)
				up = Vector3(na.x, ta / hw, na.y).cross(along).normalized()
				if up.y < 0.0:
					up = -up
			var look := LaneSurface.look_at((a + b) * 0.5, by_lane.get(pi, []), LS)
			lk[i] = look
			if stone:                                         # S2: each island's lanes in its own stone: look + 10 for each island
				lk[i] = look + 10 * (absi(hash(isle)) % 1000)
				if not lane_mats.has(lk[i]):
					lane_mats[lk[i]] = _lane_floor(int(LaneStone.cfg.paving_levels[look - 1]), {"at": pts[0]})
			elif not lane_mats.has(look):
				lane_mats[look] = _paving_mat(look, false)
			var mc := (a + b) * 0.5
			if met == null and stone and not stepped and _pad_floor(ln, ys, i):
				pass                                               # S2: across a levelled piazza its own floor is walked on; the lane is not drawn over it
			elif stepped and stone:                               # S3: rows of separate blocks (LaneStone.lane)
				var sub := maxi(1, ceili(absf(ys[i + 1] - ys[i]) / float(LaneStone.cfg.stairs.rise)))
				for q in sub:
					var f0 := float(q) / sub
					var f1 := float(q + 1) / sub
					stairs.append([a.lerp(b, f0), na.lerp(nb, f0), a.lerp(b, f1), na.lerp(nb, f1), lerpf(ys[i], ys[i + 1], (f0 + f1) * 0.5) + 0.05, (ys[i + 1] - ys[i]) / sub])
			elif stepped:
				mb.quad("stone", _v3(a - na * hw, ya + 0.05), _v3(a + na * hw, ya + 0.05), _v3(b + nb * hw, yb + 0.05), _v3(b - nb * hw, yb + 0.05), up, tread_col.darkened(0.05 * (i % 3)))
			elif sandy:                                          # Y3: put down when both its edges are known all along
				pieces.append([i, "cobble_warm" if look == 0 else "lane_%d" % lk[i], a, b, na, nb, ya, yb, ta, tb, up])
			else:
				mb.quad("cobble_warm" if look == 0 else "lane_%d" % lk[i], _v3(a - na * hw, ya - ta + 0.05), _v3(a + na * hw, ya + ta + 0.05), _v3(b + nb * hw, yb + tb + 0.05), _v3(b - nb * hw, yb - tb + 0.05), up)
			# the riser where this piece starts higher or lower than the last one ended
			if stone:
				if prev_end > -1e8 and not (stepped and was_step) and absf(prev_end - ya) > 0.03 and (stepped or was_step):   # S3: the edge of the lane above the first step down
					var tl := (b - a).normalized() * (1.0 if ya > prev_end else -1.0)
					stairs.append([a, na, -tl, maxf(prev_end, ya) + 0.055, absf(prev_end - ya)])
				was_step = stepped
			elif prev_end > -1e8 and absf(prev_end - ya) > 0.01:
				var lo := minf(prev_end, ya) + 0.05
				var hi := maxf(prev_end, ya) + 0.05
				var t := (b - a).normalized() * (1.0 if ya > prev_end else -1.0)
				mb.quad("stone", _v3(a - na * hw, lo), _v3(a + na * hw, lo), _v3(a + na * hw, hi), _v3(a - na * hw, hi), Vector3(-t.x, 0, -t.y), tread_col.darkened(0.22))
			prev_end = yb
			if i == pts.size() - 2:
				lk[i + 1] = lk[i]
				looks[pi] = lk                             # (a packed array is copied into the list, so it goes in when full)
			for side: float in [1.0, -1.0]:
				var o0 := a + na * (side * hw)
				var o1 := b + nb * (side * hw)
				if stone:
					var E: Dictionary = edges[0 if side > 0.0 else 1]
					var c := (o0 + o1) * 0.5
					var n := (na + nb).normalized() * side
					var kd := 0
					var kdm := 0                                       # KA3: what stands there if something else to walk on lies lower
					var gl := minf(height(c.x + n.x * float(LaneStone.cfg.wall_out), c.y + n.y * float(LaneStone.cfg.wall_out)), height(c.x + n.x * 0.12, c.y + n.y * 0.12))
					var S0: Array = codes[0 if side > 0.0 else 1][i] if not codes.is_empty() else []
					var free := _code_mid(S0) == Meets.EARTH if not codes.is_empty() else plots.lane_at(c + n * 0.15) & others == 0 and not _on_pad(c)
					if (free or not codes.is_empty()) and not _paved_beside(beside, c + n * 0.3):
						if hill and minf(ya + ta * side, yb + tb * side) + 0.05 - gl > float(LaneStone.cfg.wall_from):
							kd = 2
						elif not stepped and (look >= int(LS.get("kerb_from", 3)) or on_ramp):
							kd = 1
						elif stepped:
							kd = 3
						kdm = 2
						if free and sandy and not stepped and kd < 2 and _earth_beside(c + n * 0.35, (ya + yb) * 0.5, qs):
							sides[0 if side > 0.0 else 1][i] = 1 + kd      # Y3: open earth lies here (2 = with edging stones before it)
					if hill and (free or not codes.is_empty()):
						E.low = minf(E.low, gl)
					E.alt.append(kdm)
					var step_up := absf(ys[i + 1] - ys[i]) * 0.5 if stepped and absf(ys[i + 1] - ys[i]) < float(Meets.cfg.jump) * a.distance_to(b) else 0.0
					if E.pts.is_empty():
						E.pts.append(o0)
						E.top.append(ys[i] + ta * side + 0.05 + step_up)
						E.bot.append(ys[i] + ta * side - 0.4)
						var t3 := Vector2(b.y - a.y, a.x - b.x)
						E.face = 1.0 if t3.dot(n) > 0.0 else -1.0
					E.pts.append(o1)
					E.top[-1] = maxf(E.top[-1], ys[i] + ta * side + 0.05 + step_up)
					E.top.append(ys[i + 1] + tb * side + 0.05 + step_up)
					var under: float = (minf(height(o0.x, o0.y), minf(height(o1.x, o1.y), minf(ya, yb))) if not hill else E.low) - float(LaneStone.cfg.sink)
					E.bot[-1] = minf(E.bot[-1], under)
					E.bot.append(under)
					E.low = INF
					E.kind.append(kd)
					continue
				# on a hillside: a retaining wall from the lane's edge down into the ground
				if hill:
					var g0 := minf(height(o0.x, o0.y), height(o1.x, o1.y)) - 0.5
					if minf(ya, yb) - g0 > 0.52:
						mb.quad("rubble", _v3(o0, g0), _v3(o1, g0), _v3(o1, yb + 0.05), _v3(o0, ya + 0.05), Vector3(na.x * side, 0, na.y * side))
				# a pale stone band down each edge, left out where another lane joins and on steps
				if stepped or plots.lane_at((a + b) * 0.5 + (na + nb) * (0.5 * side * (hw + 0.15))) & others != 0:
					continue
				if look > 0 and look < int(LS.get("kerb_from", 3)):   # follow-on C: an earth or rough lane has no kerb stones
					continue
				var i0 := a + na * (side * (hw - 0.26))
				var i1 := b + nb * (side * (hw - 0.26))
				mb.quad("stone", _v3(o0, ya + 0.064), _v3(o1, yb + 0.064), _v3(i1, yb + 0.064), _v3(i0, ya + 0.064), up, pale)
		if not pieces.is_empty():
			var ends := [pieces[0][0] == 0 and _lane_ends(pts[0], pts[0] - pts[1], others, beside, lane_ys[pi][0], qs), pieces[-1][0] == pts.size() - 2 and _lane_ends(pts[-1], pts[-1] - pts[-2], others, beside, lane_ys[pi][-1], qs)]
			if not (tails[0] as Dictionary).is_empty():             # KA3: (it goes on to the edge it is joined to)
				ends[0] = false
			if not (tails[1] as Dictionary).is_empty():
				ends[1] = false
			var had := {}
			for k: String in mb.surf:
				had[k] = (mb.surf[k].v as PackedVector3Array).size()
			SandEdge.lane(mb, pieces, sides, ends, hw, _ground_drawn)
			for at_end in 2:                                        # KA3: the three-cornered piece up to that edge
				var T: Dictionary = tails[at_end]
				if T.is_empty() and met != null and pieces[-1 if at_end == 1 else 0][0] == (pts.size() - 2 if at_end == 1 else 0):      # O1: (nearly in line with the next lane: the crack between the two)
					var W: PackedVector2Array = met.crack(pi, at_end == 1)
					var yc: float = ys[-1 if at_end == 1 else 0] + 0.049
					if not W.is_empty():
						mb.quad(pieces[-1 if at_end == 1 else 0][1], _v3(W[0], yc), _v3(W[1], yc), _v3(W[2], yc), _v3(W[3], yc), Vector3.UP)
				if not T.is_empty():
					var e: Array = pieces[-1] if at_end == 1 else pieces[0]
					var on_: Vector2 = -(T.way as Vector2) * 0.35
					mb.quad(e[1], _v3(T.a, T.y + 0.05), _v3(T.b, T.y + 0.05), _v3(T.pb, T.y1 + 0.05), _v3(T.pa, T.y1 + 0.05), Vector3.UP)
					if T.has("bend"):
						continue
					mb.quad(e[1], _v3(T.pa, T.y1 + 0.05), _v3(T.pb, T.y1 + 0.05), _v3((T.pb as Vector2) + on_, T.y1 + 0.05), _v3((T.pa as Vector2) + on_, T.y1 + 0.05), Vector3.UP)
			if met != null:                                         # KA3: and it ends where another floor begins
				for k: String in mb.surf.keys():
					if k.begins_with("lane_") or k == "cobble_warm":
						MeetStone.cut_floor(mb, k, int(had.get(k, 0)), met, pi)
				var mat_of := func(i: int) -> String: return "cobble_warm" if lk[i] % 10 == 0 else "lane_%d" % lk[i]
				for q in 2:
					MeetStone.seam(mb, met, pi, codes[q], 1.0 if q == 0 else -1.0, mat_of)
				MeetStone.ring_seam(mb, met, pi, mat_of)
				MeetStone.hem(mb, met, pi, mat_of)
		if stone and pts.size() > 1:
			for q in 2:
				_lane_runs(edges[q], others)
				edges[q].erase("low")
				if not codes.is_empty():
					_meet_edges(edges[q], codes[q], met, pi, q, tails, ys, beside)
				edges[q].erase("alt")
			if met != null:
				stairs = MeetStone.cut_stairs(stairs, met, pi, hw)
			for w in foot_steps:
				if foot_steps[w][0] == pi:
					stairs.append_array(foot_steps[w][1])
			for w: Array in met.over_steps(pi):                      # O1: beside another lane's steps that go down from here: a low wall, as along its own sides
				var E2 := _lane_edge()
				E2.erase("low")
				E2.erase("alt")
				E2.pts = w[0]
				for k in w[1].size():
					E2.top.append(w[1][k] + 0.05)
					E2.bot.append(w[2][k] - 0.35)
				E2.kind.resize(w[1].size() - 1)
				E2.kind.fill(2)
				E2.face = w[3]
				edges.append(E2)
			lane_stone.lane(pi, edges, StoneWall.tint(Origins.colour(Origins.of_island(isle))), _rows_from(pts[0]), stairs, func(p: Vector2) -> float: return height(p.x, p.y), hw, gaps().by_line(pts, hw + 2.0))
	for pi in M.lanes:
		_lane_looks.erase(pi)
	_lane_looks.merge(looks)
	_lane_mats_of[isle_no] = lane_mats
	var lm := mats.duplicate()
	for k in lane_mats:
		lm["lane_%d" % k] = lane_mats[k]
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit(lm)
	return mi


## R1: the cross-ribs of a lane's pieces from .. to - 1, as LaneStone.lane lays them.
static func _lane_ribs(pts: PackedVector2Array, nrm: PackedVector2Array, ys: PackedFloat32Array, from: int, to: int) -> Array:
	var cum := PackedFloat32Array([0.0])
	for k in range(from, to):
		cum.append(cum[-1] + pts[k].distance_to(pts[k + 1]))
	return RampStone.ribs(0.0, cum[-1], func(d: float) -> Array:
		var i := clampi(cum.bsearch(d), 1, cum.size() - 1)
		var u := clampf((d - cum[i - 1]) / maxf(0.001, cum[i] - cum[i - 1]), 0.0, 1.0)
		var k := from + i - 1
		return [pts[k].lerp(pts[k + 1], u), nrm[k].lerp(nrm[k + 1], u).normalized(), lerpf(ys[k], ys[k + 1], u) + 0.05])


## Y3: the floor of the lanes: the same as before, and it knows of the sand at its edges.
func _lane_floor(lvl: int, s: Dictionary) -> ShaderMaterial:
	var base := _floor_mat(lvl, true, str(LaneStone.cfg.paving), false, s)
	if not SoftFoot.on():
		return base
	var key := "floor_lane_%d_%s" % [lvl, isle_name(s.at)]
	if not mats.has(key):
		var m: ShaderMaterial = base.duplicate()
		SandEdge.set_up(m)
		if paving_hook.is_valid():
			paving_hook.call(m)
		mats[key] = m
	return mats[key]


## Y3: the height of the ground as it is drawn (triangles a metre wide), a finger or two off what the rules know: the sand's outer end hung over it and threw a thin line.
## The hill as it is drawn, with what it gives way under the cliffs' rock put back (see StepsBank._h).
func _hill_drawn(p: Vector2) -> float:
	return DrawnGround.whole(p)


func _ground_drawn(p: Vector2) -> float:
	var y := banks.at(p)                                      # KA3: beside a lane that lies lower than the hill: the bank
	return DrawnGround.at(p).x if is_nan(y) else y


## Y3: is there open earth at p, at about the height y of the paving that ends beside it? qs = the quays that stand. (Whoever asks has made sure that no paving, lane or house is there.)
func _earth_beside(p: Vector2, y: float, qs: Array) -> bool:
	if absf(_ground_y(p) - y) > 0.35 or cut_at(p) or _on_pad(p):
		return false
	for q in qs:
		if (q.poly[0] as Vector2).distance_squared_to(p) < 22500.0 and Geometry2D.is_point_in_polygon(p, PackedVector2Array(q.poly)):
			return false
	return true


## Y3: does a lane end at open earth here? way = on past its end.
func _lane_ends(p: Vector2, way: Vector2, others: int, beside: Dictionary, y: float, qs: Array) -> bool:
	var t := way.normalized()
	var o := Vector2(-t.y, t.x) * plots.half_w * 0.6
	for q: Vector2 in [p + t * 0.4, p + t * 0.4 + o, p + t * 0.4 - o]:
		if plots.lane_at(q) & others != 0 or _paved_beside(beside, q) or not _earth_beside(q, y, qs):
			return false
	return true


## Y3: the middles of all the edges of the paving before houses: one met twice lies between two pieces and is no end of the paving (asked first: it settles most of them).
func _met_edges(wedges: Array) -> Dictionary:
	var out := {}
	for w: Array in wedges:
		for i in 4:
			var k := Vector2i(((w[i] as Vector2) + w[(i + 1) % 4]) * 8.0)
			out[k] = int(out.get(k, 0)) + 1
	return out


## O1 (28 Dec 2026): how high the paving before a house lies at p: at the lane beside it, and where another lane's floor takes that one's place (one begins on another), at that lane.
func _front_pave_y(p: Vector2, rec: Meets, kept: Dictionary) -> float:
	if rec == null:
		return _pave_y(p)
	if not kept.has(p):
		var y := _pave_y(p)
		var ns := plots.nearest_sample(p)
		if ns[0] >= 0 and ns[0] < lane_ys.size() and ns[2] < 4.5 and not is_finite(apron_y(p)):
			var c: Vector2 = plots.lines[ns[0]].pts[ns[1]]
			var q := c + (p - c).limit_length(plots.half_w - 0.1)
			var h: float = lane_ys[ns[0]][ns[1]]
			for e: Array in rec.covers(ns[0]):
				if e[2] < 0 and e.size() > 5 and rec.hides(e, q, h):
					var pts: PackedVector2Array = plots.lines[e[5]].pts
					var best := 0
					for i in pts.size():
						if pts[i].distance_squared_to(p) < pts[best].distance_squared_to(p):
							best = i
					y = maxf(lane_ys[e[5]][best], height(p.x, p.y))
					break
		kept[p] = y
	return kept[p]


## O1: the three-cornered gaps between the paving before one house and that before the next, where their fronts stand at an angle: earth was seen there, or the dark under the cut
## hill. A piece between two edges that run from the lane towards the houses, no wider than Meets.cfg.pave_gap: as four corners, like those it lies between.
func _pave_gaps(wedges: Array, lone: Dictionary, beside: Dictionary) -> Array:
	var most := float(Meets.cfg.pave_gap)
	var ends := {}                                             # square of 2 m -> [[at the lane, by the house, which piece], ...]
	var all := []
	for k in wedges.size():
		var w: Array = wedges[k]
		var mid: Vector2 = ((w[0] as Vector2) + w[1] + w[2] + w[3]) * 0.25
		for i in 4:
			var a: Vector2 = w[i]
			var b: Vector2 = w[(i + 1) % 4]
			if a.distance_squared_to(b) < 0.09 or lone[Vector2i((a + b) * 50.0)] > 1:
				continue
			var da: float = plots.nearest_sample(a)[2]
			var db: float = plots.nearest_sample(b)[2]
			if da > db:
				var t := a
				a = b
				b = t
			if minf(da, db) > plots.half_w + 0.12 or absf(da - db) < 0.25:      # (one that runs along the lane)
				continue
			var o := (b - a).orthogonal().normalized()
			if o.dot(mid - a) > 0.0:
				o = -o
			if _paved_beside(beside, (a + b) * 0.5 + o * 0.04):
				continue
			all.append([a, b, k, o])
			ends.get_or_add(Vector2i((a * 0.5).floor()), []).append(all[-1])
	var out := []
	var had := {}
	for e: Array in all:
		var best := []
		var bd := most
		var sq := Vector2i(((e[0] as Vector2) * 0.5).floor())
		for x in 3:
			for z in 3:
				for g: Array in ends.get(sq + Vector2i(x - 1, z - 1), []):
					var d: float = (g[0] as Vector2).distance_to(e[0])
					if g[2] == e[2] or d >= bd or (g[1] as Vector2).distance_to(e[1]) > most or d + (g[1] as Vector2).distance_to(e[1]) < 0.02:
						continue
					if (g[3] as Vector2).dot(e[3]) > -0.3 or (((g[0] as Vector2) + g[1] - e[0] - e[1]) as Vector2).dot(e[3]) < 0.0:      # (they look at each other)
						continue
					bd = d
					best = g
		if best.is_empty() or had.has([best[2], e[2]]):
			continue
		var c: Vector2 = ((e[0] as Vector2) + e[1] + best[0] + best[1]) * 0.25
		if _paved_beside(beside, c) or plots.lane_at(c) != 0 and plots.lane_dist(c) < plots.half_w - 0.05:
			continue
		had[[e[2], best[2]]] = true
		out.append([e[0], best[0], best[1], e[1]])
	return out


## O1: the edges of the paving before a house that no other piece goes on from: they go on down for a hand's breadth, so that nothing dark shows under them where a lane's steps or
## another piece lie a little lower. y = its corners as they are drawn.
func _pave_hems(mb: MeshBuilder, mat: String, w: Array, at: Array, lone: Dictionary, houses: Dictionary) -> void:
	var deep := float(Meets.cfg.pave_hem)
	var mid: Vector2 = ((w[0] as Vector2) + w[1] + w[2] + w[3]) * 0.25
	for i in 4:
		var a: Vector2 = w[i]
		var b: Vector2 = w[(i + 1) % 4]
		var ab := b - a
		if ab.length_squared() < 0.01 or lone.get(Vector2i((a + b) * 50.0), 0) > 1:
			continue
		var o := Vector2(ab.y, -ab.x).normalized()
		if o.dot(a - mid) < 0.0:
			o = -o
		if _paved_beside(houses, (a + b) * 0.5 + o * 0.15):
			continue
		var p: Vector3 = at[i]
		var q: Vector3 = at[(i + 1) % 4]
		mb.quad(mat, p, q, q - Vector3(0, deep, 0), p - Vector3(0, deep, 0), Vector3(o.x, 0, o.y))


## Y3: which edges of a piece of paving before a house have open earth before them, all along? [] = none, else 1 for each that has.
func _open_edges(w: Array, beside: Dictionary, met: Dictionary, qs: Array) -> PackedByteArray:
	var out := PackedByteArray()
	var mid: Vector2 = ((w[0] as Vector2) + w[1] + w[2] + w[3]) * 0.25
	for i in 4:
		var a: Vector2 = w[i]
		var b: Vector2 = w[(i + 1) % 4]
		var ab := b - a
		if ab.length_squared() < 0.04 or met.get(Vector2i((a + b) * 8.0), 0) > 1:
			continue
		var o := Vector2(ab.y, -ab.x).normalized()
		if o.dot(a - mid) < 0.0:
			o = -o
		if plots.lane_at((a + b) * 0.5 + o * 0.45) != 0:
			continue
		var free := true
		for f: float in [0.5, 0.12, 0.88]:
			var p := a.lerp(b, f)
			if plots.lane_at(p + o * 0.15) != 0 or _paved_beside(beside, p + o * 0.12) or plots.lane_at(p + o * 0.45) != 0 or not _earth_beside(p + o * 0.35, _pave_y(p), qs):
				free = false
				break
		if free:
			if out.is_empty():
				out.resize(4)
			out[i] = 1
	return out


## O1: where the way from a pier's foot comes up to a lane that lies higher than the ground there: the lane's wall used to leave a gap for it, a hole of 1 to 2 m with a drop behind it
## (round the piazza of Cala dello Spalmatoio). Now the wall goes on and a step or two of its stone lie before it. {the way's number: [the lane, its steps as LaneStone.lane takes them]}
func _foot_steps(isle_no: int) -> Dictionary:
	var out := {}
	if not hill:
		return out
	var met: Meets = meets()
	var ways: Array = feet().ways_up()
	var W: Dictionary = feet().cfg.foot
	for w in ways.size():
		var P: PackedVector2Array = ways[w]
		var ns := plots.nearest_sample(P[-1])
		if isle_at(P[0]) != isle_no or ns[0] < 0 or ns[0] >= lane_ys.size() or float(ns[2]) > plots.half_w:
			continue
		var li: int = ns[0]
		var L: PackedVector2Array = plots.lines[li].pts
		var e := Vector2.INF                                       # where it crosses the lane's edge, and straight out from there
		var n := Vector2.ZERO
		for k in range(P.size() - 1, 0, -1):
			for u in maxi(1, ceili(P[k].distance_to(P[k - 1]) / 0.05)):
				var p := P[k].move_toward(P[k - 1], u * 0.05)
				var i := Meets._piece(L, p)
				var c := Geometry2D.get_closest_point_to_segment(p, L[i], L[i + 1])
				if p.distance_to(c) >= plots.half_w:
					e = c + c.direction_to(p) * plots.half_w
					n = c.direction_to(p)
					break
			if n != Vector2.ZERO:
				break
		if n == Vector2.ZERO or met.code_at(met.number(li), e, n)[0] != Meets.EARTH or met._past_end(li, L, e) or not met.at(e + n * 0.5).is_empty():      # (at a lane's end, or straight off a pier: no wall stands across there)
			continue
		var y := met.y_of(met.number(li), e) + 0.05
		var out_ := e + n * float(LaneStone.cfg.wall_out)
		var drop := y - minf(height(out_.x, out_.y), height(e.x + n.x * 0.12, e.y + n.y * 0.12))      # (as a lane's wall is asked for: _lanes_of)
		if drop <= float(LaneStone.cfg.wall_from):
			continue
		var steps := []
		var many := ceili(drop / float(LaneStone.cfg.stairs.rise))
		for k in range(1, many):
			var a := e + n * (float(W.step_out) + float(W.step_deep) * (k - 1))
			steps.append([a, n.orthogonal(), a + n * float(W.step_deep), n.orthogonal(), y - drop * k / many, -drop / many, float(W.step_half)])
		out[w] = [li, steps]
	return out


## S2: one side of a lane, to be filled piece by piece (LaneStone.lane).
static func _lane_edge() -> Dictionary:
	return {"pts": PackedVector2Array(), "top": PackedFloat32Array(), "bot": PackedFloat32Array(), "kind": PackedInt32Array(), "alt": PackedInt32Array(), "face": 1.0, "low": INF}


## KA3: one side of a lane, piece by piece, as the record of meetings has it: for each of its pieces [[from, to (0..1), code, the other surface], ...].
func _edge_codes(met: Meets, li: int, side: int) -> Array:
	var E: Array = met.edges(met.number(li))[side]
	var L: Dictionary = plots.lines[li]
	var pts: PackedVector2Array = L.pts
	var sd := plots.half_w * (1.0 if side == 0 else -1.0)
	var at: PackedVector2Array = E[0]
	var out := []
	var k := 0
	for i in pts.size() - 1:
		var a := pts[i] + (L.nrm[i] as Vector2) * sd
		var b := pts[i + 1] + (L.nrm[i + 1] as Vector2) * sd
		var long := maxf(a.distance_to(b), 0.0001)
		var here := []
		while k < E[1].size():
			var u0 := clampf(a.distance_to(at[k]) / long, 0.0, 1.0)
			var last: bool = at[k + 1] == b and (k + 1 >= E[1].size() or a.distance_to(at[k + 1]) >= long - 0.0001)
			var u1 := 1.0 if last else clampf(a.distance_to(at[k + 1]) / long, 0.0, 1.0)
			here.append([u0, u1, E[1][k], E[2][k]])
			k += 1
			if last:
				break
		out.append(here if not here.is_empty() else [[0.0, 1.0, Meets.EARTH, -1]])
	return out


static func _code_mid(S0: Array) -> int:
	for e in S0:
		if float(e[1]) >= 0.5:
			return e[2]
	return Meets.EARTH


## KA3: one side of a lane with a point wherever something else begins, and with nothing standing where it is open, where the other's wall stands and where the lane's own floor is not laid.
## Where it ends just before the edge it is joined to, the side goes on to the corner of that opening; and beside the sea its low wall goes on from a quay's corner.
func _meet_edges(E: Dictionary, S0: Array, met: Meets, li: int, side: int, tails: Array, ys: PackedFloat32Array, beside: Dictionary) -> void:
	var pts := PackedVector2Array([E.pts[0]])
	var top := PackedFloat32Array([E.top[0]])
	var bot := PackedFloat32Array([E.bot[0]])
	var kind := PackedInt32Array()
	var own := PackedInt32Array()                              # which piece of the lane each is, and is it open earth
	var L: Dictionary = plots.lines[li]
	var sd := 1.0 if side == 0 else -1.0
	for i in E.kind.size():
		for e: Array in S0[i]:
			var m := lerpf(e[0], e[1], 0.5)
			var p := (E.pts[i] as Vector2).lerp(E.pts[i + 1], m)
			var n: Vector2 = ((L.nrm[i] as Vector2) + (L.nrm[i + 1] as Vector2)).normalized() * sd
			var kd := 0
			var low := INF
			var jump := absf(ys[i + 1] - ys[i]) > float(Meets.cfg.jump) * (L.pts[i] as Vector2).distance_to(L.pts[i + 1])      # (its last bit under a flight of steps goes straight up or down to the paving: caps along that stood on end beside the block at the corner)
			if not jump and not met.hidden(li, p - n * 0.05, lerpf(ys[i], ys[i + 1], m)):
				if e[2] == Meets.EARTH:
					kd = E.kind[i]
				elif e[2] == Meets.MINE:
					var other := met.y_of(e[3], p + n * 0.3)
					var drop := lerpf(ys[i], ys[i + 1], m) - other
					if not met.surf[e[3]].has("top") or drop > float(Meets.cfg.beside_steps):          # (beside a flight of steps or a ramp only where that lies well below: its own side is as high as itself)
						var under := met.at(p, met.number(li))             # (over another lane, where the two cross: nothing)
						kd = E.alt[i] if under.is_empty() or met.surf[under[0]].k != "lane" else 0
					if kd == 2:                                           # (down to the floor there, wherever the hill was)
						low = other - 0.3
			pts.append((E.pts[i] as Vector2).lerp(E.pts[i + 1], e[1]))
			top.append(lerpf(E.top[i], E.top[i + 1], e[1]))
			bot.append(minf(lerpf(E.bot[i], E.bot[i + 1], e[1]), low))
			bot[-2] = minf(bot[-2], low)
			kind.append(kd)
			own.append(i if e[2] == Meets.EARTH and kd != 0 or e[2] == Meets.EARTH and not jump and not _paved_beside(beside, p + n * 0.3) and not met.hidden(li, p - n * 0.05, lerpf(ys[i], ys[i + 1], m)) else -1)
	_shore_wall(pts, top, bot, kind, own, met, li, sd)
	for at_end in 2:
		var T: Dictionary = tails[at_end]
		if T.is_empty():
			continue
		var from: Vector2 = T.a if side == 0 else T.b
		var to: Vector2 = T.pa if side == 0 else T.pb
		if from.distance_to(to) < 0.06:
			continue
		var t := (to - from).normalized()
		var n := t.orthogonal()
		if n.dot((L.nrm[0 if at_end == 0 else L.nrm.size() - 1] as Vector2) * sd) < 0.0:
			n = -n
		var c := (from + to) * 0.5
		var g := minf(height(c.x + n.x * 0.4, c.y + n.y * 0.4), height(to.x + n.x * 0.3, to.y + n.y * 0.3))
		var near: int = kind[0] if at_end == 0 else kind[-1]
		var kd := 0
		var by := met.at(c + n * 0.3, met.number(li))
		if not by.is_empty() and T.has("bend") and met.surf[by[0]].has("firm"):        # (something to walk on well below that corner: the wall down to it goes round the bend)
			var yo := met.lane_y(by[0])
			if minf(float(T.y), float(T.y1)) - yo > float(Meets.cfg.flush):
				kd = 2
				g = minf(g, yo)
		elif by.is_empty() and not _paved_beside(beside, c + n * 0.3):
			kd = 2 if near == 2 or minf(float(T.y), float(T.y1)) + 0.05 - g > float(LaneStone.cfg.wall_from) else 1
		if T.has("bend") and met.hidden(li, c - n * 0.05, float(T.y)):                    # (O1: another lane's steps go down there: no floor, no wall)
			kd = 0
		var b := minf(g, minf(float(T.y), float(T.y1))) - float(LaneStone.cfg.sink)
		var k := 0 if at_end == 0 else pts.size()
		pts.insert(k, to)
		top.insert(k, float(T.y1) + 0.05)
		bot.insert(k, b)
		kind.insert(k if at_end == 0 else kind.size(), kd)
	E.pts = pts
	E.top = top
	E.bot = bot
	E.kind = kind


## KA3 (photo 22): a road along the shore comes on to a quay: on the side of the sea its low wall goes on from the quay's corner and sinks into the ground at its end; on the other
## side edging stones for a few metres.
func _shore_wall(pts: PackedVector2Array, top: PackedFloat32Array, bot: PackedFloat32Array, kind: PackedInt32Array, own: PackedInt32Array, met: Meets, li: int, sd: float) -> void:
	var C: Dictionary = Meets.cfg
	var L: Dictionary = plots.lines[li]
	for g in met.gates_of(met.number(li)):
		if met.surf[g.a].k != "quay" or g.how != "level" or not g.has("i") or int(g.li) != li:
			continue
		var go: int = g.go
		var k := -1                                               # the first piece out from the edge
		for q in own.size():
			var j := q if go > 0 else own.size() - 1 - q
			if own[j] >= 0 and (own[j] - int(g.i)) * go >= -1:
				k = j
				break
		if k < 0 or absi(own[k] - int(g.i)) > 4:
			continue
		var i: int = own[k]
		var n := (L.nrm[i] as Vector2) * sd
		var sea := false
		for far: float in [2.0, 3.5, float(C.shore_sea)]:
			var p := pts[k] + n * far
			sea = sea or height_raw(p.x, p.y) < 0.1
		var most := float(C.shore) if sea else float(C.shore_kerb)
		var done := 0.0
		var run := []
		while k >= 0 and k < kind.size() and done < most and own[k] >= 0 and kind[k] != 3:
			run.append(k)
			done += pts[k].distance_to(pts[k + 1])
			k += go
		if not sea:
			for q: int in run:
				kind[q] = maxi(kind[q], 1)
			continue
		var on: bool = k >= 0 and k < kind.size() and kind[k] == 2   # (a wall stands there anyway: it simply goes on)
		var was := 0.0
		for q: int in run:
			var bare := kind[q] != 2
			kind[q] = 2
			var e := q + 1 if go > 0 else q
			was += pts[q].distance_to(pts[q + 1])
			if bare and not on:
				top[e] -= smoothstep(done - float(C.shore_end), done, was) * 0.17


## S2: no scraps: a stretch of wall or edging shorter than a metre becomes what is on both sides of it. (Where it ends at a piazza or quay: KA3, _meet_edges.)
func _lane_runs(E: Dictionary, _others: int) -> void:
	var k: PackedInt32Array = E.kind
	var i := 0
	while i < k.size():
		var j := i
		while j < k.size() and k[j] == k[i]:
			j += 1
		if j - i < 2 and i > 0 and j < k.size() and k[i - 1] == k[j]:
			for q in range(i, j):
				k[q] = k[j]
		i = j
	E.kind = k


## S2: the height the rows of stones are counted from near here: the nearest levelled piazza's, so that a lane's wall and the
## piazza's wall have their rows at the same heights where they meet.
func _rows_from(p: Vector2) -> float:
	var best := INF
	var y := 0.0
	for s in services:
		if s.has("pad_y") and (s.at as Vector2).distance_squared_to(p) < best:
			best = (s.at as Vector2).distance_squared_to(p)
			y = float(s.pad_y)
	return y + 0.05


## S3: paving before plots that have no house yet, on falling ground: it would hang in the air at the lane's height.
func _hangs(w: Array, built: Dictionary) -> bool:
	var drop := 0.0
	var c: Vector2 = ((w[0] as Vector2) + w[1] + w[2] + w[3]) * 0.25
	var ys := [_pave_y(w[0]), _pave_y(w[1]), _pave_y(w[2]), _pave_y(w[3])]
	for i in 4:                                                # against the paving as it is drawn: flat between its corners
		var j := (i + 1) % 4
		for f: float in [0.0, 0.25, 0.5, 0.75]:
			var p := (w[i] as Vector2).lerp(w[j], f)
			drop = maxf(drop, lerpf(ys[i], ys[j], f) - height(p.x, p.y))
	if drop < float(LaneStone.cfg.get("apron_hang", 0.35)):
		return false
	for i in 4:
		for p: Vector2 in [w[i], ((w[i] as Vector2) + w[(i + 1) % 4]) * 0.5]:
			if _paved_beside(built, p + (p - c).normalized() * 0.5):
				return false
	return true


## S2: the paving and houses that lie beside lanes, by 4 m squares, for _paved_beside.
func _beside_lanes(paving := true, of := {}) -> Dictionary:   # (V3: `of`: one island's, from marks.by)
	var out := {}
	for list in [of.get("wedges", plots.wedges) if paving else [], of.get("houses", plots.houses).map(func(h): return h.poly)]:
		for w in list:
			var box := Rect2(w[0], Vector2.ZERO)
			for p in w:
				box = box.expand(p)
			for ix in range(floori(box.position.x / 4.0), floori(box.end.x / 4.0) + 1):
				for iz in range(floori(box.position.y / 4.0), floori(box.end.y / 4.0) + 1):
					var k := Vector2i(ix, iz)
					if not out.has(k):
						out[k] = []
					out[k].append(PackedVector2Array(w))
	return out


func _note_beside(out: Dictionary, w: PackedVector2Array) -> void:
	var box := Rect2(w[0], Vector2.ZERO)
	for p in w:
		box = box.expand(p)
	box = box.grow(0.6)
	for ix in range(floori(box.position.x / 4.0), floori(box.end.x / 4.0) + 1):
		for iz in range(floori(box.position.y / 4.0), floori(box.end.y / 4.0) + 1):
			var k := Vector2i(ix, iz)
			if not out.has(k):
				out[k] = []
			out[k].append(w)


func _paved_beside(grid: Dictionary, p: Vector2) -> bool:
	for w: PackedVector2Array in grid.get(Vector2i(floori(p.x / 4.0), floori(p.y / 4.0)), []):
		if Geometry2D.is_point_in_polygon(p, w):
			return true
	return false


func _draw_yards() -> void:
	var me := pace.begin("yards")
	if not mats.has("yard_earth"):
		var em := StandardMaterial3D.new()
		var gj = JSON.parse_string(FileAccess.get_file_as_string("res://data/ground.json"))
		var wc: Array = gj.wear.colour if gj is Dictionary and gj.has("wear") else [0.74, 0.66, 0.52]
		em.albedo_color = Color(wc[0], wc[1], wc[2]).darkened(0.12)
		em.roughness = 1.0
		mats["yard_earth"] = em
	yards_mi.mesh = null
	if not hill or yards.is_empty():
		lane_stone.only_yards({})                              # A3 (v1.342): the last yard is gone, so its garden walls go too
	var yards_of := {}
	for yd in yards:
		yards_of.get_or_add(isle_at(yd.poly[0]), []).append(yd)
	for isle in marks.by:                                     # V3: island by island, and only where something changed
		if pace.over() and await pace.gone("yards", me):
			return
		var M: Dictionary = marks.by[isle]
		var mine: Array = yards_of.get(isle, [])
		var key := hash([M.geo, M.ways, M.places, _f2_sig.land, mine, M.wedges, M.lanes.map(func(li: int) -> Array: return [li, _lane_looks.get(li, [])]), StoneRun.on("stone"), SoftFoot.on()])
		if marks.same("yards", isle, key):
			continue
		var _fn := FreezeLog.now()
		var mb := MeshBuilder.new()
		# the paving beside the lanes (aprons before the fronts, thin leftovers). R7: in the surface of the lane it
		# lies by, so it reads as the lane widening; drawn every time, as a lane's surface changes with its houses
		var built := _beside_lanes(false, M) if StoneRun.on("stone") and hill else {}
		var beside := {}                                      # Y3: the paving as well as the houses
		if StoneRun.on("stone") and hill and SoftFoot.on():
			beside = _beside_kept.get(isle, {})                 # (as the lanes found it: they are drawn afresh whenever any of it changes)
			if beside.is_empty():
				beside = _beside_lanes(true, M)
		var met := _met_edges(M.wedges) if not beside.is_empty() else {}
		var qs := quays().standing() if not beside.is_empty() else []
		var rec: Meets = meets() if not met.is_empty() else null        # O1
		var pave := {}
		var lone := {}                                               # (each edge of a piece -> how many pieces have it, to the finger: Y3's `met` takes two that lie a hand apart for one)
		var paving: Array = M.wedges
		if not met.is_empty():
			for w: Array in M.wedges:
				for i in 4:
					var k := Vector2i(((w[i] as Vector2) + w[(i + 1) % 4]) * 50.0)
					lone[k] = int(lone.get(k, 0)) + 1
			var gaps := _pave_gaps(M.wedges, lone, beside)
			paving = M.wedges + gaps
			for w: Array in gaps:                                      # (their long edges are the two pieces' own)
				for i in 4:
					var k := Vector2i(((w[i] as Vector2) + w[(i + 1) % 4]) * 50.0)
					lone[k] = int(lone.get(k, 0)) + 1
		for w in paving:
			if pace.over() and await pace.gone("yards", me):
				return
			if not built.is_empty() and _hangs(w, built):
				continue
			var ns := plots.nearest_sample(((w[0] as Vector2) + w[1] + w[2]) / 3.0)
			var wm := "cobble_warm"
			if ns[0] >= 0 and _lane_looks.has(ns[0]):
				var look: int = (_lane_looks[ns[0]] as PackedInt32Array)[mini(ns[1], (_lane_looks[ns[0]] as PackedInt32Array).size() - 1)]
				if look > 0:
					wm = "lane_%d" % look
			var c0 := _v3(w[0], _front_pave_y(w[0], rec, pave) + 0.036)            # (Y3: each corner's height is asked for once; it was up to twice)
			var c1 := _v3(w[1], _front_pave_y(w[1], rec, pave) + 0.036)
			var c2 := _v3(w[2], _front_pave_y(w[2], rec, pave) + 0.036)
			var four: bool = (w[2] as Vector2).distance_to(w[3]) > 0.001
			var c3 := _v3(w[3], _front_pave_y(w[3], rec, pave) + 0.036) if four else c2
			if not met.is_empty():
				_pave_hems(mb, wm, w, [c0, c1, c2, c3], lone, built)
			if not beside.is_empty() and wm != "cobble_warm":      # Y3: sand between its outer stones where it ends at open ground
				var open := _open_edges(w, beside, met, qs)
				if not open.is_empty():
					SandEdge.piece(mb, wm, w, [c0.y, c1.y, c2.y, c3.y], open, _ground_drawn)
					continue
			mb.tri(wm, c0, c1, c2, Vector3.UP)
			if four:
				mb.tri(wm, c0, c2, c3, Vector3.UP)
		_fn = FreezeLog.fine("  paving", _fn)
		if not await _draw_backyards(mb, mine, me):
			return
		_fn = FreezeLog.fine("  back yards", _fn)
		var ym := mats.duplicate()
		for k in _lane_mats:
			ym["lane_%d" % k] = _lane_mats[k]
		if SoftFoot.on():
			ym["yard_earth"] = SoftFoot.yard_material()
		var mi := MeshInstance3D.new()
		mi.mesh = mb.commit(ym)
		TownMarks.hang(yards_mi, isle, mi)
		marks.done("yards", isle, key)
		_fn = FreezeLog.fine("  yards put in", _fn)
	marks.sweep("yards", yards_mi)
	await _draw_bases()
