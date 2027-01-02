@abstract
extends "res://scripts/field/field_base.gd"
## The field: the harbour (F3). What is built at the shore: docks, dockhouses, piers, boat ramps, breakwalls and quays, where they fit, what they cost and how they are drawn.
## Part of PlotField: see field_base.gd.

## Metres from a house to the sea (INF if there is none within trades.json -> boats.search),
## found by looking outward in rings for ground under the water. Kept per plan.
var _shore_at := {}
var _shore_pads := 0
## A harbour piece (B1): the kit pieces of a dock, a slipway or a dockhouse, facing the sea, all
## at the same deck height above the water.
## L4 (v1.221): a breakwall as grey boxes, one a straight run, from below the sea bed to above_water over the sea.
var walls_store: Node3D = null              # S4: holds them, never shown itself
static var _setts_mat: StandardMaterial3D
## M1 (stone and quay run): the harbour master and what he drew from (scripts/mooring.gd).
var _moorings: Mooring
## Q1: the Quay tool and the quays that stand (scripts/quay_tool.gd).
var _quays: QuayTool = null
var _terraces: TerraceTool = null             # K7: the Terraces tool (scripts/terrace_tool.gd)
var fertility_view: FertilityView = null      # O13: the wash over the land that shows what grows where, its column of icons and the disc beside the pointer (set by itself)
var well_view: WellGroundView = null          # COT2: the ground no well reaches, and where a cistern goes (made when it is first asked for)
var terrace_view: TerraceView = null          # K7: what draws the player's terraces, and the height lines on the hill (set by itself)
var _ramps: RampTool = null                 # R1
## True if p is within `keep` metres of a placed dock (boats sail round it, C1).
## L4 (v1.221): is this spot of sea on a breakwall or a drawn pier, or too close to one for a boat?
var _blocks_for := ""
var _blocks := []
var depth_shade: MeshInstance3D = null        # H2: the water shaded by depth band while the Pier tool is picked
var _shade := preload("res://scripts/depth_shade.gd").new()
var _layers_v := -1
var wall_ms := 0
var wall_tint_ms := 0


func shore_dist(h: Dictionary) -> float:
	var id := house_id(h)
	if _shore.has(id):
		return _shore[id]
	var d := INF
	if land == "valley" or land == "island":
		var pk := hash([Levelling.pads, hill])       # v1.278: the same spot is as far from the sea as before, until ground is levelled
		if pk != _shore_pads:
			_shore_pads = pk
			_shore_at = {}
		if _shore_at.has(h.m):
			d = _shore_at[h.m]
		else:
			var sp = shore_point(h.m)
			if sp != null:
				d = (sp as Vector2).distance_to(h.m)
			_shore_at[h.m] = d
	_shore[id] = d
	return d


## What near_dists looks through: the same for every spot, so who asks for many in one go asks for it once.
static func near_all() -> Dictionary:
	return {} if land != "island" else {"grounds": Terraces.grounds(), "idle": Terraces.idle_walls() if Terraces.some else [], "growing": Terraces.growing_all() if Terraces.some or FlatFields.any() else []}


## Metres from a spot to the edge of the nearest area of each island resource the trades ask
## for (A1): {"woods": m, "stone": m}; 0 inside the area. {} on grounds with no such areas.
static func near_dists(at: Vector2, all := near_all()) -> Dictionary:
	var out := {}
	if land != "island":
		return out
	var soil := {}                                             # O13: crop -> how much of a full harvest grows where he works (Fertility.harvest)
	var part := {}                                             # GROW1: crop -> {bears, left} of the young vines he works on
	var ranks := {}
	for r in all.grounds:                                      # (K7: his planted terraces too)
		var d := maxf(0.0, (r.at as Vector2).distance_to(at) - float(r.radius))
		if r.has("soil"):                                      # O13: green ground in reach before yellow
			var o := Fertility.rank(str(r.kind), d, r.soil)
			if o < float(ranks.get(r.kind, INF)):
				ranks[r.kind] = o
				out[r.kind] = d
				soil[r.kind] = float(r.soil)
				if float(r.get("bears", 1.0)) < 1.0:
					part[r.kind] = {"bears": float(r.bears), "left": int(r.left)}
				else:
					part.erase(r.kind)
			continue
		if not out.has(r.kind) or d < float(out[r.kind]):
			out[r.kind] = d
			if r.has("herd"):                                     # GOAT1: how much cheese the nearest pen gives
				out["herd"] = int(r.herd)
	if not soil.is_empty():
		out["soil"] = soil
	if not part.is_empty():
		out["part"] = part
	if Terraces.some or FlatFields.any():                      # (and those that are planted but feed nobody: why not; DEMO-TERR3: flat fields too)
		var lacks := Terraces.lacks(at, all.idle)
		if not lacks.is_empty():
			out["lacks"] = lacks
		if not (all.get("growing", []) as Array).is_empty():   # GROW1: and those that bear nothing yet
			out["growing"] = Terraces.growing_near(at, all.growing)
	return out


## A house's distances, with whether a dock or slipway is near enough to land its catch (B1).
## On grounds other than the island the question is not asked.
func _near_with_landing(h: Dictionary) -> Dictionary:
	var out: Dictionary = (h.get("near", {}) as Dictionary).duplicate()
	if land != "island":
		return out
	var ok := false
	for s in services:
		if str(s.kind) in ["dock", "slipway", "pier"] and not s.has("site") and (s.at as Vector2).distance_to(h.m) <= float(harbour_cfg().landing_within):
			ok = true
	out["landing"] = ok
	return out


## The water's edge nearest a click, for harbour pieces (B1): {"ok", "at": Vector2 on the shore,
## "dir": the way out to sea} or {"ok": false}. Looks along the slope both ways from the click.
func shore_snap(at: Vector2) -> Dictionary:
	var H := harbour_cfg()
	var best := {"ok": false}
	var bd := float(H.snap)
	for k in 24:
		var d := Vector2(cos(TAU * k / 24.0), sin(TAU * k / 24.0))
		var prev := height(at.x, at.y)
		var r := 0.5
		while r <= float(H.snap):
			var q := at + d * r
			var y := height(q.x, q.y)
			if (prev > 0.0) != (y > 0.0):
				if r < bd:
					bd = r
					var t := prev / (prev - y) if absf(prev - y) > 1e-6 else 0.5
					best = {"ok": true, "at": at + d * (r - 0.5 + 0.5 * t)}
				break
			prev = y
			r += 0.5
	if not best.ok:
		return best
	var p: Vector2 = best.at
	var qn := quays().seaward(p)
	if qn != Vector2.ZERO:                                    # Q1: square to a quay's edge
		best["dir"] = qn
		return best
	var g := Vector2(height(p.x - 2.0, p.y) - height(p.x + 2.0, p.y), height(p.x, p.y - 2.0) - height(p.x, p.y + 2.0))
	best["dir"] = g.normalized() if g.length() > 1e-5 else Vector2(1, 0)       # downhill = out to sea
	return best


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


static var _planks: Material


static func _plank_mat() -> Material:                         # (the pier's own planks)
	if _planks == null:
		var piece := Node3D.new()
		PropKit.add(piece, "dock_walk_2400", Vector3.ZERO, 0.0, "A")
		for mi: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var had := mi.mesh.surface_get_material(i)
				if had is StandardMaterial3D and (_planks == null or "plank" in had.resource_name.to_lower()):
					_planks = had
		piece.free()
	return _planks


## A board with the grain of the pier's planks along its length (its x), each cut from another part of the picture. (0.5 of the picture a metre along, 2 across: as the planks of the kit.)
static func _board(mb: MeshBuilder, at: Vector3, size: Vector3, b: Basis, no: float) -> void:
	var h := size * 0.5
	var o := Vector2(fposmod(sin(no * 12.9) * 43.7, 1.0), fposmod(sin(no * 7.3) * 91.1, 1.0))
	for e: Array in [[b.y, b.z, h.y, h.z], [-b.y, b.z, h.y, h.z], [b.z, b.y, h.z, h.y], [-b.z, b.y, h.z, h.y], [b.x, b.y, h.x, h.y], [-b.x, b.y, h.x, h.y]]:
		var along: Vector3 = b.x * h.x if (e[0] as Vector3).abs() != b.x.abs() else b.z * h.z
		var c: Vector3 = at + (e[0] as Vector3) * float(e[2])
		var w: Vector3 = (e[1] as Vector3) * float(e[3])
		var u := along.length()
		var v := w.length() * 4.0
		mb.quad("wood", c - along - w, c + along - w, c + along + w, c - along + w, e[0], Color.WHITE, [o, o + Vector2(u, 0), o + Vector2(u, v), o + Vector2(0, v)])


## BW1: the boards between a breakwall's top and the planks of a pier that starts from it: flat until all of the pier is off the wall, then sloping down.
func _gangway(root: Node3D, lip: float, deck: float) -> void:
	Breakwall.ready()
	var C: Dictionary = Breakwall.cfg.piers
	var top := float(Breakwall.cfg.above_water)
	var half := float(Piers.cfg.walk_width) * 0.5 - 0.12
	var long := float(C.gangway)
	var mb := MeshBuilder.new()
	var n := ceili((lip + long) / 0.2)
	for i in n:                                                 # one board after the other, across
		var z := (lip + long) * (i + 0.5) / n
		var y := lerpf(top, deck, clampf((z - lip) / long, 0.0, 1.0)) + 0.035
		var tilt := atan((top - deck) / long) if z > lip else 0.0
		_board(mb, Vector3(0, y - 0.03, z), Vector3(half * 2.0 - 0.06 * (i % 3), 0.06, (lip + long) / n - 0.015), Basis(Vector3.RIGHT, tilt), i + root.position.x)
	for x: float in [-half + 0.25, half - 0.25]:                # what they are nailed to
		var a := Vector3(x, top - 0.09, lip)
		var b := Vector3(x, deck - 0.02, lip + long)
		_board(mb, (a + b) * 0.5, Vector3(a.distance_to(b), 0.16, 0.12), Basis(Vector3.RIGHT, atan((top - deck) / long)) * Basis(Vector3.UP, PI * 0.5), x)
	var mi := MeshInstance3D.new()
	mi.name = "Gangway"
	mi.mesh = mb.commit({"wood": _plank_mat()})
	root.add_child(mi)


func _draw_harbour(root: Node3D, s: Dictionary) -> void:
	PropKit.ready()
	var H := harbour_cfg()
	var dir: Vector2 = s.get("dir", Vector2(1, 0))
	var deck := float(H.deck_above_water)
	root.position = Vector3(s.at.x, 0.0, s.at.y)
	root.rotation.y = atan2(dir.x, dir.y)                     # the pieces run out along their own +Z
	var what := str(Households.cfg.services[s.kind].harbour)
	var shafts := func(origin: Vector3, piles: Array) -> void:
		for p in piles:
			var top := origin + Vector3(p[0], p[1], p[2])
			var w: Vector3 = root.transform * top
			var bed := maxf(height(w.x, w.z), float(H.bed_floor))
			var sh := PropKit.add(root, "dock_pile_shaft", top, 0.0)
			if sh:
				sh.scale = Vector3(1.0, maxf(0.1, top.y - bed), 1.0)
				if bed < -0.05:
					sh.add_to_group("sea_pile")                 # the foam round pier legs (scripts/sea_wash.gd)
	if what == "boatyard":                                    # Z2/Z3: the placeholder models, the ramp and rails by code
		var SB: Dictionary = Households.cfg.services[s.kind]
		var lv := 2 if flag("--boatyard2") else int(s.get("level", 1))
		for pr in SB.props:
			var lp := Vector3(float(pr.at[0]), 0.0, float(pr.at[2]))
			var w: Vector3 = root.transform * lp
			lp.y = maxf(height(w.x, w.z), 0.2)
			var v := str(pr.get("variant", ""))
			if pr.has("variant_by_level"):
				v = str(pr.variant_by_level[clampi(lv - 1, 0, (pr.variant_by_level as Array).size() - 1)])
			PropKit.add(root, str(pr.prop), lp, float(pr.get("yaw", 0)), v)
		_draw_slip(root, s, SB.slip)
		return
	var joined := func(zc: float) -> bool:                    # plan H1: does a pier leave this 2.4 m of walkway? Then no rail there
		var w: Vector3 = root.transform * Vector3(0, 0, zc)
		for o in services:
			if str(o.kind) == "pier" and o != s and (o.at as Vector2).distance_to(Vector2(w.x, w.z)) < 1.6:
				return true
		return false
	var lone := true                                          # KA3: is there no paving behind its first plank that can be carried on to it?
	if what in ["pier", "dock"] and hill and not s.has("site") and StoneRun.on("stone"):
		var met: RefCounted = meets()
		var me: int = met.number(s.at)
		if me >= 0 and float(met.surf[me].land) > 0.0:
			lone = false
			var node := Node3D.new()
			node.name = "PierLanding"
			node.transform = root.transform.affine_inverse()
			root.add_child(node)
			preload("res://scripts/meet_stone.gd").landing(node, met, me, func(p: Vector2) -> float: return height(p.x, p.y), StoneWall.tint(Origins.colour(Origins.of_island(isle_name(s.at)))),
				_floor_mat(int(Quay.cfg.look.paving_level), true, str(LaneStone.cfg.paving), false, {"at": s.at}))
	if what == "pier":                                        # plan H1: a drawn pier: walkway pieces along its line, then the head
		Piers.ready()
		if s.has("laid"):                                       # W1: the part that stands of one still being built: pile by pile, plank by plank
			if str(s.get("from", "shore")) == "shore" and quays().at(s.at, 0.8).is_empty():
				PropKit.add(root, "dock_abutment", Vector3(0, deck, 0), 0.0)
			var no := 0                                           # HARB1: piece by piece, each with its turn (QuayLaying.at_turn)
			var order := HarbourSiteView.laying(s)
			for e in (order if not s.laid is int else order.slice(0, int(s.laid))):
				var had := root.get_child_count()
				var at_z := Vector3(0, deck, Piers.unit() * int(e[0]))
				var last := int(e[0]) == int(s.get("n", 1))
				var vb: String = ["A", "B", "C"][(int(e[0]) + int(absf(s.at.x) * 3.0)) % 3]
				if str(e[1]) == "piles":
					shafts.call(at_z, PropKit.pieces[H.dock.head[0]].get("piles", []) if last else PropKit.pieces.dock_walk_2400.variants[vb].get("piles", []))
				elif last:
					PropKit.add(root, H.dock.head[0], at_z, 0.0, H.dock.head[1])
				else:
					PropKit.add(root, "dock_walk_2400", at_z, 0.0, vb)
				for i in range(had, root.get_child_count() if not s.laid is int else 0):
					QuayLaying.at_turn(root.get_child(i), (no + 0.9 * (i - had + 1) / float(root.get_child_count() - had)) / order.size())
				no += 1
			return
		if s.has("lip"):                                        # BW1: from a breakwall's top down to its planks
			_gangway(root, float(s.lip), deck)
		var zp := 0.0
		if lone and str(s.get("from", "shore")) == "shore" and quays().at(s.at, 0.8).is_empty():   # (a quay's own edge carries it)
			PropKit.add(root, "dock_abutment", Vector3(0, deck, 0), 0.0)
		var kp := 0
		var first := true
		for c in Piers.chain(int(s.get("n", 1))):
			var id := "dock_walk_4800" if int(c) == 2 else "dock_walk_2400"
			var v: String = ["A", "B", "C"][(kp + int(absf(s.at.x) * 3.0) + int(absf(s.at.y) * 5.0)) % 3]
			PropKit.add(root, id, Vector3(0, deck, zp), 0.0, v)
			shafts.call(Vector3(0, deck, zp), PropKit.pieces[id].variants[v].get("piles", []))
			if bool(Piers.cfg.rails):
				for j in int(c):
					if zp + 2.4 * j < float(s.get("lip", -9.0)) + float(Breakwall.cfg.get("piers", {}).get("gangway", 0.0)) - 0.2:   # (BW1: no rail beside those)
						continue
					if not joined.call(zp + 2.4 * j + 1.2):
						PropKit.add(root, "dock_rail_2400", Vector3(0, deck, zp + 2.4 * j), 0.0, "Start" if first else "Run").add_to_group(&"dock_rail")   # (T3-hoist)
						first = false
					else:
						first = true
			zp += 2.4 * int(c)
			kp += 1
		PropKit.add(root, H.dock.head[0], Vector3(0, deck, zp), 0.0, H.dock.head[1])
		shafts.call(Vector3(0, deck, zp), PropKit.pieces[H.dock.head[0]].get("piles", []))
		return
	if what == "dock":
		var z := 0.0
		if lone:
			PropKit.add(root, "dock_abutment", Vector3(0, deck, 0), 0.0)
		var k := 0
		for c in H.dock.chain:
			var info: Dictionary = PropKit.pieces[c[0]]
			PropKit.add(root, c[0], Vector3(0, deck, z), 0.0, c[1])
			shafts.call(Vector3(0, deck, z), info.variants[c[1]].get("piles", []))
			if bool(H.dock.rails):
				var steps := int(round(float(info.length_m) / 2.4))
				for j in steps:
					if joined.call(z + 2.4 * j + 1.2):
						continue
					PropKit.add(root, "dock_rail_2400", Vector3(0, deck, z + 2.4 * j), 0.0, "Start" if k == 0 and j == 0 else "Run").add_to_group(&"dock_rail")
			if (H.dock.lamp_at as Array).has(float(k)) or (H.dock.lamp_at as Array).has(k):
				PropKit.add(root, "dock_lamp", Vector3(0, deck, z + 1.2), 0.0)
			z += float(info.length_m)
			k += 1
		PropKit.add(root, H.dock.head[0], Vector3(0, deck, z), 0.0, H.dock.head[1])
		shafts.call(Vector3(0, deck, z), PropKit.pieces[H.dock.head[0]].get("piles", []))
	elif what == "slipway":
		var fresh := BoatRamp.on() and StoneRun.on("stone") and hill      # Y6: its own stones, laid with the paving behind it (_lay_ramp)
		var slip: Node3D = PropKit.add(root, "slipway", Vector3(0, deck, 0), 0.0) if not fresh else null
		if StoneRun.on("stone") and slip:            # (R1: its stones as warm as the paving it joins, so wet stone shows dark)
			_warm_setts(slip)
		if BeachHaul.on():                                        # P2: a hand winch in the place of the capstan
			RampWinch.add(root, slip, deck, s.at)
		if StoneRun.on("stone") and hill:   # W2
			_ramp_new(root, s, deck)
		else:
			_ramp_stone(root, deck)
		if land == "island" and hill:                             # R1: the sea washes up it
			var SI: Dictionary = PropKit.pieces.get("slipway", {})
			RampWash.add(root, deck - (0.03 if fresh else 0.0), tan(deg_to_rad(float(SI.get("slope_deg", 16.7)))), float(SI.get("length_m", 7.0)), calm_at((s.at as Vector2) + dir.normalized() * 7.0))
		if fresh:                                                 # Y6: a bollard at each side of the landing and a coil of rope
			BoatRamp.landing(root, deck, s.at)
	elif what == "dockhouse":
		PropKit.add(root, "dockhouse", Vector3(0, 0, 0), 180.0, "Level%d" % clampi(int(s.get("level", 1)), 1, 5))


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


## Does fuel come from woodcutters on this ground (A1)? Only where there are woods.
static func wood_rules() -> bool:
	return land == "island" and not Island.resources("woods").is_empty()


## The nearest spot of sea to a place, or null: the first ring (2 m apart) on which the ground
## is under water.
func shore_point(from: Vector2):
	Trades.ready()
	var r := 2.0
	while r <= float(Trades.cfg.boats.search):
		var n := int(maxf(12.0, r * 1.2))
		var best = null
		var low := 0.0
		for k in n:
			var a := TAU * k / n
			var q := from + Vector2(cos(a), sin(a)) * r
			var y := height(q.x, q.y)
			if y < low:
				low = y
				best = q
		if best != null:
			return best
		r += 2.0
	return null


func quays() -> QuayTool:
	if _quays == null:
		_quays = QuayTool.new(self)
	return _quays


var _salts: SaltTool = null


func salts() -> SaltTool:                                        # O14
	if _salts == null:
		_salts = SaltTool.new(self)
	return _salts


func terraces() -> TerraceTool:                                  # K7
	if _terraces == null:
		_terraces = TerraceTool.new(self)
	return _terraces


const GapTool := preload("res://scripts/gap_tool.gd")
var _gaps: GapTool = null


func gaps() -> GapTool:                                         # N14, N15: the gaps between houses the player filled
	if _gaps == null:
		_gaps = GapTool.new(self)
	return _gaps


const OwnPlotTool := preload("res://scripts/own_plot_tool.gd")
var _own_plots: OwnPlotTool = null


func own_plots() -> OwnPlotTool:                                # YARD1: a placed building on a plot of four corners
	if _own_plots == null:
		_own_plots = OwnPlotTool.new(self)
	return _own_plots


const SinglePlotTool := preload("res://scripts/single_plot_tool.gd")
var _singles: SinglePlotTool = null


func singles() -> SinglePlotTool:                               # PLOT1: one plot with one house, drawn with the Plots tool
	if _singles == null:
		_singles = SinglePlotTool.new(self)
	return _singles


const DecorTool := preload("res://scripts/decor_tool.gd")
var _decor: DecorTool = null


func decor() -> DecorTool:                                      # DECO1: the decorations round the town
	if _decor == null:
		_decor = DecorTool.new(self)
	return _decor


const StairsTool := preload("res://scripts/stairs_tool.gd")
var _stairs: StairsTool = null


func stairs() -> StairsTool:                                    # N5: the stairs the player placed
	if _stairs == null:
		_stairs = StairsTool.new(self)
	return _stairs


func stairs_gone() -> void:
	if _stairs != null:
		_stairs.clear()
	_stairs = null


func ramps() -> RampTool:                                       # R1
	if _ramps == null:
		_ramps = RampTool.new(self)
	return _ramps


## Q1: a quay was built or taken away: the ground is flat there, or as it was.
func quays_changed() -> void:
	sync_pads()
	_pier_sig = "-"
	_sync_pier_blocks()


func moorings() -> Mooring:
	if _moorings == null:
		_moorings = Mooring.new(self)
	return _moorings


## Overnight 5: the Map layers that this node draws: springs, reach view, boat courses.
func _apply_layers() -> void:
	if MapLayers.version == _layers_v:
		return
	MapLayers.ready()
	_layers_v = MapLayers.version
	springs_mi.visible = MapLayers.near("springs", "spring")   # (RINGS1)
	var rv := "all" if MapLayers.shown("reach") else "off"
	if rv != reach_view and (rv == "off" or reach_view == "off"):
		reach_view = rv
		if reach_btn:
			reach_btn.text = " Reach: %s " % reach_view
		_draw_reach()
	if show_courses != MapLayers.shown("courses"):
		show_courses = MapLayers.shown("courses")
		if courses_btn:
			courses_btn.text = " Show boat courses: %s " % ("on" if show_courses else "off")


func in_sea_block(p: Vector2) -> bool:
	return Mooring.within(sea_blocks(), p)


## V3 (25 Dec 2026): those outlines with the box round each, for whoever asks about many spots at once: [[box, outline], ...].
func sea_blocks() -> Array:
	var sig := ""
	for s in services:
		if str(s.kind) in ["breakwall", "pier", "quay"]:
			sig += "%s%d%s;" % [str(s.at), hash(s.get("pts", 0)), str(s.get("n", ""))]
	if sig != _blocks_for:
		_blocks_for = sig
		_blocks = _pier_block_polys().map(func(poly): return Mooring.boxed(PackedVector2Array(poly)))
	return _blocks


## L4: a way by sea from a to b round land, piers and breakwalls (SeaLanes), or empty.
func sea_route(a: Vector2, b: Vector2) -> PackedVector2Array:
	_sync_pier_blocks()
	if not SeaLanes.is_set() or not SeaLanes.reaches(a, b):
		return PackedVector2Array()
	return sea_path(a, b)


func _by_dock(p: Vector2, keep: float) -> bool:
	for s in services:
		if str(s.kind) == "dock":
			var a: Vector2 = s.at
			var b: Vector2 = a + (s.get("dir", Vector2(1, 0)) as Vector2) * (dock_length() + 6.0)
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < keep:
				return true
	return false


## J4: the towns that have a dock, {town id: true}.
## X1: {town id: the level of its highest dockhouse (0 = a bare dock)} for every town with a dock.
func docks_by_town() -> Dictionary:
	var out := {}
	for s in services:
		if is_landing(s):
			out[int(s.get("town", 0))] = dockhouse_level(int(s.get("town", 0)))
	_berths_tell(out)
	return out


## H2: is this a place boats call: a dock, or a pier built out from the shore (BW1: or from a breakwall)? (A pier that only branches
## from another is part of that one's harbour.)
static func is_landing(s: Dictionary) -> bool:
	return not s.has("site") and (str(s.kind) == "dock" or (str(s.kind) == "pier" and str(s.get("from", "shore")) != "pier") or (str(s.kind) == "quay" and s.has("poly") and StoneRun.on("quay")))


## H3: a town's dockhouse (the one of the highest level), or null.
func _dockhouse_of(tid: int):
	var best = null
	for s in services:
		if str(s.kind) == "dockhouse" and not s.has("site") and int(s.get("town", 0)) == tid and (best == null or int(s.get("level", 1)) > int(best.get("level", 1))):
			best = s
	return best


## H3: where a town's boats stand off, `extra` metres clear: beyond its dockhouse (the harbour's fixed point)
## when it has one, else beyond the far end of this dock or pier.
func sea_end_of(dock: Dictionary, extra: float) -> Vector2:
	var dh = _dockhouse_of(int(dock.get("town", 0)))
	if dh != null and dh.has("dir"):
		return (dh.at as Vector2) + (dh.dir as Vector2).normalized() * (float(dockhouse_size(int(dh.get("level", 1)))[1]) + extra)
	return (dock.at as Vector2) + (dock.get("dir", Vector2(1, 0)) as Vector2).normalized() * (dock_reach(dock) + extra)


## H3: where a dockhouse clicked at `click` would stand: the nearest joint of a dock or pier within reach:
## {"ok", "why", "at", "dir", "town"}. Not ok with the reason when no deck is near or the nearest joint has
## no room.
func dockhouse_spot(click: Vector2, level := 1) -> Dictionary:      # (PL1: level: the size it is to have)
	Piers.ready()
	var Z: Dictionary = harbour_cfg().dockhouse
	var best := {"ok": false, "why": str(Z.words.where)}
	var bd := INF
	var dock_walk := dock_length() - Piers.head()
	for s in services:
		if not (str(s.kind) in ["dock", "pier"]) or s.has("site"):
			continue
		var L := Piers.line_of(s, dock_walk)
		if Piers.dist(L, click) > float(Z.snap):
			continue
		var cands := Piers.joints(L)
		if str(s.kind) == "dock" and click.distance_to(L.at) < 3.0:   # as before: a click where the dock meets the shore puts it on the dock's end
			cands = [cands[0]]
		for c in cands:
			var dd: float = (c[0] as Vector2).distance_to(click)
			if dd < bd:
				bd = dd
				var why := _dockhouse_why({"kind": "dockhouse", "at": c[0], "dir": c[1], "level": level})
				best = {"ok": why == "", "why": why, "at": c[0], "dir": c[1], "town": int(s.get("town", 0))}
	for s in quays().standing():                              # Q3: against a quay's edge, out over the water, as against a pier's side
		if not StoneRun.on("quay") or Quay.away(s.poly, click) > float(Z.snap) + 4.0 or bd < 4.0:
			continue
		var tries := []
		for h in quays().hosts(s):
			var n := maxi(1, int(float(h.line.len) / float(Quay.cfg.berths.house_every)))
			for k in n:
				var by := Quay.beside(h.line, float(h.line.len) * (k + 0.5) / n, float(dockhouse_size(level)[0]))   # (D3: along a curve, where its front touches)
				tries.append([(by[0] as Vector2).distance_to(click), by[0], by[2]])
		tries.sort_custom(func(a, b): return a[0] < b[0])
		for k in mini(3, tries.size()):                        # the nearest place, or the next if there is no room
			var why := _dockhouse_why({"kind": "dockhouse", "at": tries[k][1], "dir": tries[k][2], "level": level})
			if k == 0 or why == "":
				bd = tries[0][0]
				best = {"ok": why == "", "why": why, "at": tries[k][1], "dir": tries[k][2], "town": int(s.get("town", 0)), "on": "quay"}
			if why == "":
				break
	return best


func _dockhouse_why(h: Dictionary) -> String:
	var Z: Dictionary = harbour_cfg().dockhouse
	match _dockhouse_hits(h):
		"": return ""
		"land": return str(Z.words.land)
		var kind: return str(Z.words.into) % str(Households.cfg.services.get(kind, {}).get("name", kind))


## What a dockhouse of this size would run into there: "", "land" or the kind of that thing. but: this one does not count (the dockhouse itself, when it is to be raised).
func _dockhouse_hits(h: Dictionary, but := {}) -> String:
	var rect := dockhouse_rect(h, 0.0, 0.3)
	var mid: Vector2 = (rect[0] + rect[1] + rect[2] + rect[3]) * 0.25
	for q in [rect[0], rect[1], rect[2], rect[3], mid]:
		if height(q.x, q.y) > 0.0:
			return "land"
	var dock_walk := dock_length() - Piers.head()
	for o in services:
		if Founding.is_site(o) or Towns.is_well(str(o.kind)) or Towns.is_piazzetta(str(o.kind)) or is_same(o, but):
			continue
		var theirs := service_shapes(o, 0.2) if str(o.kind) != "quay" else service_shapes(o)
		if str(o.kind) in ["dock", "pier"]:
			theirs = Piers.shapes(Piers.line_of(o, dock_walk))
		elif HarbourSite.is_one(o) and str(o.kind) == "breakwall":
			theirs = Breakwall.shapes(o.pts)
		for b in theirs:
			if Plots._overlap(rect, b):
				return str(o.kind)
	return ""


## FIX1: room for a dockhouse that is to be one level higher, by the same rules as for placing it at that level: {"hits": "" or what is in the way, "at", "dir"}. It stays where it is, except at a curved quay: a wider
## front touches a curve a little further out or in.
func dockhouse_bigger(s: Dictionary) -> Dictionary:
	var up := {"kind": "dockhouse", "at": s.at, "dir": s.get("dir", Vector2.ZERO), "level": int(s.get("level", 1)) + 1}
	if land != "island" or not s.has("dir") or int(up.level) > (harbour_cfg().dockhouse.levels as Array).size():
		return {"hits": "", "at": s.at, "dir": up.dir}
	if str(s.get("on", "")) == "quay":
		var near := INF
		for q in quays().standing():
			for h in quays().hosts(q):
				if not (h.line as Dictionary).has("bend"):
					continue
				var by := Quay.nearest(h.line, s.at)
				if float(by[0]) < minf(near, 3.0):
					near = by[0]
					var to := Quay.beside(h.line, float(by[1]), float(dockhouse_size(int(up.level))[0]))
					up.at = to[0]
					up.dir = to[2]
	return {"hits": _dockhouse_hits(up, s), "at": up.at, "dir": up.dir}


## H2: shore to the far end of a dock or pier, in metres.
static func dock_reach(s: Dictionary) -> float:
	if str(s.kind) == "quay":
		return float(Piers.line_of(s, 0.0).len)
	return Piers.length(int(s.get("n", 1))) if str(s.kind) == "pier" else dock_length()


## H2: the depth of each berth of a town's docks and piers, shallowest first.
func berth_depths(tid: int) -> Array:
	var mine := []
	var lines := []
	for s in services:
		if str(s.kind) in ["dock", "pier"] and not s.has("site"):
			var L := Piers.line_of(s, dock_length() - Piers.head())
			lines.append(L)
			if int(s.get("town", 0)) == tid:
				mine.append(L)
	var B: Dictionary = harbour_cfg().berths
	var more := []                                            # Q3: along a quay's edge
	for s in quays().standing():
		if int(s.get("town", 0)) == tid and StoneRun.on("quay"):
			for h in quays().hosts(s):
				for k in int(floor(float(h.line.len) / float(B.every) + 0.001)):
					var by := Quay.spot(h.line, (k + 0.5) * float(B.every))
					more.append((by[0] as Vector2) + (by[2] as Vector2) * float(B.off))
	for s in services:                                        # H3: a dockhouse takes the berths under it
		if str(s.kind) == "dockhouse" and s.has("dir") and not s.has("site"):
			var sz := dockhouse_size(int(s.get("level", 1)))
			lines.append({"at": s.at as Vector2, "dir": (s.dir as Vector2).normalized(), "walk": float(sz[1]), "len": float(sz[1]), "walk_w": float(sz[0]), "head_w": float(sz[0])})
	var out := Piers.berth_depths(mine, lines, B, func(q: Vector2) -> float: return -height(q.x, q.y))
	for q: Vector2 in more:
		if -height(q.x, q.y) >= float(B.least_depth) and not lines.any(func(L): return Piers.dist(L, q) < float(B.off)):
			out.append(-height(q.x, q.y))
	if not more.is_empty():
		out.sort()
	return out


## H2: tell the route rules each harbour's berths, and how many an outpost's boat holds.
func _berths_tell(docks: Dictionary) -> void:
	Routes.ready()
	var all := {}
	var taken := {}
	if berths_on and land == "island":
		for tid in docks:
			all[tid] = berth_depths(int(tid))
		for s in services:
			if s.has("outpost") and not s.has("site"):
				taken[int(s.outpost.home)] = int(taken.get(int(s.outpost.home), 0)) + 1
	if has_meta("berth_hold"):                                # a test holds berths of the first town, as more outposts' boats would
		for tid in docks:
			taken[tid] = int(taken.get(tid, 0)) + int(get_meta("berth_hold"))
			break
	Routes.berths = all
	Routes.berths_taken = taken


## H2: how a town's berths stand: {"total", "used": boats that call here (routes by sea, outposts),
## "by": {boat kind: berths deep enough for it}, "deepest"}.
func berths_of(tid: int) -> Dictionary:
	var depths := berth_depths(tid)
	var used := 0
	for r in Routes.list:
		if not Routes.is_land(r) and (int(r.from) == tid or int(r.to) == tid):
			used += 1
	for s in services:
		if s.has("outpost") and not s.has("site") and int(s.outpost.home) == tid:
			used += 1
	var by := {}
	for k in Routes.cfg.boats:
		by[k] = 0
		for d in depths:
			by[k] += 1 if float(d) >= Routes.depth_need(str(k)) else 0
	return {"total": depths.size(), "used": used, "by": by, "deepest": float(depths[-1]) if not depths.is_empty() else 0.0}


func berth_words(tid: int) -> String:
	var B := berths_of(tid)
	var parts := []
	for k in Routes.cfg.boats:
		parts.append("%s %d" % [str(Routes.cfg.boats[k].name), int(B.by[k])])
	return "Berths: %d of %d in use. Deep enough for: %s. The deepest berth has %s m of water." % [mini(int(B.used), int(B.total)), int(B.total), ", ".join(parts), Routes._m(float(B.deepest))]


## B1, X1: raise a dockhouse one level, paid from the active town's purse and stone. "" or why not.
func raise_dockhouse(s: Dictionary) -> String:
	var lv := int(s.get("level", 1))
	var LV: Array = harbour_cfg().dockhouse.levels
	if lv >= LV.size():
		return "the dockhouse is at its top level"
	var c := int(LV[lv].coin)
	var st := int(LV[lv].stone)
	if (Coin.purse < c or int(Trades.stock.get("stone", 0)) < st):
		return "raising the dockhouse to level %d wants %d coin and %d stone" % [lv + 1, c, st]
	var room := dockhouse_bigger(s)                            # FIX1: it was made bigger into whatever stood beside it
	if room.hits != "":
		return no_room_words(str(room.hits))
	if s.has("dir"):
		s["at"] = room.at
		s["dir"] = room.dir
	Coin.purse -= c
	Stock.take(-1, "stone", st, "dockhouse")
	if Origins.on:
		Origins.spend(Towns.book(), st)
	Records.note(int(Towns.book().id), "coin", "building", c)
	Records.note(int(Towns.book().id), "stone", "building", st)
	s["level"] = lv + 1
	_save_services()
	services_changed()
	return ""


## FIX1: "No room: pier" for the card, the box that opens on its button, and the game's message.
static func no_room_words(hits: String) -> String:
	CardKit.ready()
	return CardKit.say("store.no_room") % str(CardKit.say("store.land") if hits == "land" else Households.cfg.services.get(hits, {}).get("name", hits))


## SH1: what a store house's next level costs and what the town has of it: [[good ("coin"), need, have], ...]; [] = it has no higher level.
func store_cost(s: Dictionary) -> Array:
	var out := []
	var b := Towns.book(int(s.get("town", 0)))
	var c := StoreRules.next_cost(str(s.kind), int(s.get("level", 1)))
	if str(s.kind) == "dockhouse" and int(s.get("level", 1)) < (harbour_cfg().dockhouse.levels as Array).size():
		var L: Dictionary = harbour_cfg().dockhouse.levels[int(s.get("level", 1))]
		c = {"stone": int(L.stone), "coin": int(L.coin)}
	for g in c:
		out.append([str(g), int(c[g]), int(b.purse) if g == "coin" else int(b.stock.get(g, 0))])
	return out


## SH1: raise a store house one level, paid from its town's purse and stock. "" or why not.
func raise_store(s: Dictionary) -> String:
	var tid := int(s.get("town", 0))
	if str(s.kind) == "dockhouse":
		if Towns.active != tid:
			call("show_town", tid)
		var said := raise_dockhouse(s)
		live_replan(tid)
		return said
	var C := store_cost(s)
	if C.is_empty() or s.has("site"):
		return "it is at its top level"
	for q in C:
		if int(q[2]) < int(q[1]):
			return "it takes %d %s and the town has %d" % [int(q[1]), str(q[0]), int(q[2])]
	var b := Towns.book(tid)
	for q in C:
		if q[0] == "coin":
			b.purse = int(b.purse) - int(q[1])
		else:
			Stock.take(b, str(q[0]), int(q[1]), "building", true)
		Records.note(tid, str(q[0]), "building", int(q[1]))
	s["level"] = int(s.get("level", 1)) + 1
	_save_services()
	services_changed()
	live_replan(tid)
	return ""


## The boatyard's free upgrade (Adam, 18 Dec 2026): the level 2 look (Z3). No cost, no way back, looks only.
func raise_boatyard(s: Dictionary) -> String:
	if int(s.get("level", 1)) >= 2:
		return "the boatyard already has its level 2 look"
	s["level"] = 2
	_save_services()
	services_changed()
	return ""


## The lighthouse's free upgrade (Adam, 17 Dec 2026): built 12 m tall, raised once to 19.4 m. No cost, no way back.
func raise_lighthouse(s: Dictionary) -> String:
	if int(s.get("level", 1)) >= 2:
		return "the lighthouse is already at its full height"
	s["level"] = 2
	_save_services()
	services_changed()
	return ""


## X1: a town's highest dockhouse level (0 = none).
func dockhouse_level(tid: int) -> int:
	var lv := 0
	for s in services:
		if str(s.kind) == "dockhouse" and not s.has("site") and int(s.get("town", 0)) == tid:
			lv = maxi(lv, int(s.get("level", 1)))
	return lv


## The pier a first click at `first` and a second at `to` would make, and whether it may be built:
## {"why": "" or the reason, "at", "dir", "n", "len", "from": "shore" or "pier", "town", "cost"}.
func pier_plan(first: Vector2, to: Vector2) -> Dictionary:
	Piers.ready()
	var Z: Dictionary = Piers.cfg
	var out := {"why": "", "from": "shore", "town": Towns.active}
	var dock_walk := dock_length() - Piers.head()
	var parent = null
	var wall = null                                          # BW1: the breakwall it starts from
	var lip := 0.0
	var bd := float(Z.start_snap)
	for s in services:
		if str(s.kind) in ["dock", "pier"] and not s.has("site"):
			var dd := Piers.dist(Piers.line_of(s, dock_walk), first)
			if dd <= bd:
				bd = dd
				parent = s
	if parent != null and bd > 0.0 or parent != null and parent.has("lip"):   # BW1: a click on a breakwall means the wall, though a pier starts close by
		var on_wall := breakwalls().at_spot(first, 2.0)
		if not on_wall.is_empty() and (first - (parent.at as Vector2)).dot(parent.get("dir", Vector2.ZERO)) < float(parent.get("lip", 0.0)) + 0.2:
			parent = null
	var at := first
	var dir := Vector2(1, 0)
	var sea := Vector2.ZERO
	if parent != null:
		var j := Piers.join(Piers.line_of(parent, dock_walk), first, to)
		at = j.at
		dir = j.dir
		out.from = "pier"
		out["how"] = str(j.how)
		out.town = int(parent.get("town", 0))
	else:
		var busy := site_busy(first)                         # W1
		if busy != "":
			out.why = busy
			return out
		Breakwall.ready()
		var e := breakwalls().at_spot(first, float(Breakwall.cfg.piers.reach))
		if not e.is_empty() and Breakwall.dist(e[0].pts, first) > float(Breakwall.cfg.width) * 0.5 + 0.3 and (shore_snap(first).ok or not quays().at(first, 0.5).is_empty()):
			e = []                                              # (beside its land end the shore or the quay is meant)
		if not e.is_empty():
			var J := breakwalls().join(e, first, to)
			if J.has("why"):
				out.why = J.why
				return out
			wall = e[0]
			at = J.at
			dir = J.dir
			lip = J.lip
			out.from = "wall"
			out["how"] = str(J.how)
			out["lip"] = lip
			out.town = int(wall.get("town", 0))
			if not bool(e[1].get("to", true)):                    # (it may be built: a lane to the wall can come later)
				out["say"] = breakwalls().words(e[1])
	if parent == null and wall == null:
		var snap := shore_snap(first)
		if not snap.ok:
			out.why = str(Z.words.start)
			return out
		at = snap.at
		sea = snap.dir
		dir = (to - at).normalized() if to.distance_to(at) > 0.5 else sea
	var n := Piers.units((to - at).dot(dir))
	if wall != null:
		n = maxi(n, int(Breakwall.cfg.piers.least_units))
	out["at"] = at
	out["dir"] = dir
	out["n"] = n
	out["len"] = Piers.length(n)
	out["cost"] = Piers.cost(n, parent == null and wall == null)
	var L := {"at": at, "dir": dir, "walk": n * Piers.unit(), "len": Piers.length(n)}
	if land == "island" and not charted_at(at):
		out.why = UnknownSea.no()
		return out
	if parent == null and wall == null and dir.dot(sea) < 0.2:                  # along the shore or inland
		out.why = str(Z.words.land)
		return out
	var side := Vector2(-dir.y, dir.x)
	var d0 := float(Z.shore_allow) if parent == null and wall == null else maxf(0.3, lip)
	while d0 <= float(L.len) + 0.01:                            # no part over land
		var hw := (float(Z.walk_width) if d0 <= float(L.walk) else float(Z.head_width)) * 0.5
		for off in [-hw, 0.0, hw]:
			var q: Vector2 = at + dir * d0 + side * float(off)
			if height(q.x, q.y) > float(Z.land_above):
				out.why = str(Z.words.land)
				return out
		d0 += 1.2
	var mine := Piers.shapes(L, 0.0, 0.5)
	for o in services:
		if str(o.kind) == "breakwall" and o.has("pts") and not o.has("site"):   # BW1: over a breakwall no pier goes, nor back into its own
			var off := Piers.shapes(L, 0.0, lip + 1.8) if o == wall else mine
			if Breakwall.shapes(o.pts, 0.2 if o == wall else float(Z.gap)).any(func(b): return off.any(func(a): return Plots._overlap(a, b))):
				out.why = str(Breakwall.cfg.piers.words.own if o == wall else Breakwall.cfg.piers.words.wall)
				return out
			continue
		if Founding.is_site(o):                                  # (W1: over a quay, pier or breakwall still being built nothing may be laid either)
			continue
		var theirs := []
		var words := str(Z.words.building) % str(Households.cfg.services.get(str(o.kind), {}).get("name", o.kind))
		if str(o.kind) in ["dock", "pier"]:
			theirs = Piers.shapes(Piers.line_of(o, dock_walk), float(Z.gap) if o != parent else 0.0)
			words = str(Z.words.pier) % str(o.kind)
		elif HarbourSite.is_one(o) and str(o.kind) != "slipway":
			theirs = Quay.parts(o.poly) if str(o.kind) == "quay" else Breakwall.shapes(o.pts, float(Z.gap))
		elif Towns.is_well(str(o.kind)) or Towns.is_piazzetta(str(o.kind)):
			continue
		else:
			theirs = [service_shape(o, float(Z.gap))]
		for a in mine:
			for b in theirs:
				if Plots._overlap(a, b):
					out.why = words
					return out
	if land == "island" and SeaLanes.is_set():   # boats must still get out
		var ways := []                                           # every course sailed today, and every dock's own way to the open sea
		for e in boat_ends():
			ways.append([e[0], e[1]])
		for s in services:
			if str(s.kind) == "dock" and not s.has("site"):
				var dl := Piers.line_of(s, dock_walk)
				var berth: Vector2 = (dl.at as Vector2) + (dl.dir as Vector2) * (float(dl.len) + 6.0)
				ways.append([berth, berth + (dl.dir as Vector2) * float(Z.get("open_sea", 150.0))])
		SeaRocks.ignore = true                                   # K1: a rock is never why a pier is refused
		_pier_sig = "-"
		_sync_pier_blocks()
		var open := []                                           # the ways that are open now: only those can be shut by this pier
		for w in ways:
			open.append(SeaLanes.reaches(w[0], w[1]))
		var bays := services.filter(func(s): return s.has("lip") and not s.has("site") and boats_get_in(pier_berth(s), s.dir))   # BW1: nor may it shut the way in to a pier inside a wall
		var polys := _pier_block_polys()
		polys.append_array(Piers.shapes(L, float(Z.course_keep)))
		SeaLanes.set_blocks(polys)
		var shut := bays.any(func(s): return not boats_get_in(pier_berth(s), s.dir))
		if wall != null and not out.has("say"):                  # BW1: a bay with no way in, or one that this pier fills: he is told, and may still have his pier
			var mine_at: Vector2 = at + dir * (float(L.len) + 2.0)
			if not boats_get_in(mine_at, dir):
				out["say"] = str(Breakwall.cfg.piers.words.no_boats)
		for i in ways.size():
			if bool(open[i]) and not SeaLanes.reaches(ways[i][0], ways[i][1]):
				shut = true
		SeaRocks.ignore = false
		_pier_sig = "-"
		_sync_pier_blocks()
		if shut:
			out.why = str(Z.words.course)
			return out
	var b := Towns.book(int(out.town))
	var whose := "the town" if str(b.name) == "" else str(b.name)
	out["short"] = HarbourSite.short_words(out.cost, b.stock, whose)   # W1: only stone or wood is short: it may be begun
	if int(out.cost.wood) > int(b.stock.get("wood", 0)) and not HarbourSite.on():
		out.why = "It needs %d wood and %s has %d." % [int(out.cost.wood), whose, int(b.stock.get("wood", 0))]
	elif int(out.cost.stone) > int(b.stock.get("stone", 0)) and not HarbourSite.on():
		out.why = "It needs %d stone and %s has %d." % [int(out.cost.stone), whose, int(b.stock.get("stone", 0))]
	elif int(out.cost.coin) > int(b.purse):
		out.why = "It costs %d coin and %s has %d." % [int(out.cost.coin), whose, int(b.purse)]
	return out


## Build the pier of this plan: paid for by its town in wood and stone. "" or why not.
func place_pier(plan: Dictionary) -> String:
	if str(plan.why) != "":
		return str(plan.why)
	var tid := int(plan.town)
	var placed := {"kind": "pier", "at": plan.at, "y": 0.0, "dir": plan.dir, "n": int(plan.n), "from": str(plan.from), "town": tid, "level": 1}
	if plan.has("lip"):                                       # BW1
		placed["lip"] = float(plan.lip)
	var pace := HarbourSite.pace("pier", Piers.length(int(plan.n)))
	if pace > 0.0 or str(plan.get("short", "")) != "":           # W1: marked out now, and finished as the materials come (HARB1: and as the masons get on)
		placed["site"] = HarbourSite.begin(plan.cost, pace)
		var said := begin_site(placed)
		note = said
		if game_ui:
			game_ui.toast(said)
		return ""
	var b := Towns.book(tid)
	var c: Dictionary = plan.cost
	Stock.take(b, "wood", int(c.wood), "building")
	Records.note(int(b.id), "wood", "building", int(c.wood))
	if int(c.stone) > 0:
		if Origins.on:
			Origins.spend(b, int(c.stone))
		Stock.take(b, "stone", int(c.stone), "building")
		Records.note(int(b.id), "stone", "building", int(c.stone))
	if int(c.coin) > 0:
		b.purse = int(b.purse) - int(c.coin)
		Records.note(int(b.id), "coin", "building", int(c.coin))
	placed["paid"] = c.duplicate()
	services.append(placed)
	LastActs.did("built: " + str(placed.kind), placed.at)
	_save_services()
	_sync_pier_blocks()
	_built_out(placed)                                         # fishing houses near it land their catch
	return ""


## The docks and piers of each harbour: [[placed thing, ...], ...]. Joined docks and piers are one harbour.
func harbours() -> Array:
	var things := []
	var lines := []
	for s in services:
		if str(s.kind) in ["dock", "pier"] and not s.has("site"):
			things.append(s)
			lines.append(Piers.line_of(s, dock_length() - Piers.head()))
	var g := Piers.groups(lines)
	var by := {}
	for i in things.size():
		if not by.has(g[i]):
			by[g[i]] = []
		by[g[i]].append(things[i])
	return by.values()


## The harbour this dock or pier is part of: {"things", "metres": deck length in all, "piers": how many}.
func harbour_of(s: Dictionary) -> Dictionary:
	for grp in harbours():
		if grp.has(s):
			var m := 0.0
			var np := 0
			for o in grp:
				m += float(Piers.line_of(o, dock_length() - Piers.head()).len)
				np += 1 if str(o.kind) == "pier" else 0
			return {"things": grp, "metres": m, "piers": np}
	return {"things": [s], "metres": 0.0, "piers": 0}


func _pier_block_polys() -> Array:
	var polys := []
	Breakwall.ready()                                         # v1.277: a save with a breakwall asks this before anything else has read its numbers
	for s in services:
		if str(s.kind) == "pier":                                 # (W1: boats keep off one that is still being built too)
			polys.append_array(Piers.shapes(Piers.line_of(s, 0.0), float(Piers.cfg.course_keep)))
		if str(s.kind) == "breakwall" and s.has("pts"):        # L4: boats sail round a breakwall
			polys.append_array(Breakwall.shapes(s.pts, float(Breakwall.cfg.keep)))
		if str(s.kind) == "quay" and s.has("poly"):            # Q1
			Quay.ready()
			polys.append_array(Quay.parts(s.poly, float(Quay.cfg.boats_keep)))
	polys.append_array(SeaRocks.blocks())                     # K1: and round the big rocks at Cala (not in shut-in checks)
	return polys


## K1: every way a boat must keep: the day's courses, and each dock's, pier's and boat ramp's way to the open sea.
func _sea_ways() -> Array:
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
	return ways


## Tell the sea lanes where the piers are, when they have changed.
func _sync_pier_blocks() -> void:
	Piers.ready()
	var _fn := FreezeLog.now()
	var sig := ""
	for s in services:
		if str(s.kind) == "pier":
			sig += "%s,%s,%d;" % [str(s.at), str(s.get("dir", Vector2.ZERO)), int(s.get("n", 1))]
	for s in services:                                        # L4: breakwalls block the way too
		if str(s.kind) == "breakwall" and s.has("pts"):
			sig += "w%s;" % str(s.pts)
		if str(s.kind) == "quay" and s.has("poly"):
			sig += "q%d;" % hash(s.poly)
	if SeaRocks.on and land == "island" and not SeaRocks.ignore:   # K1: rocks in the way of what is built go
		SeaRocks.place()
		SeaRocks.update(services, dock_length() - Piers.head())
		sig += SeaRocks.sig()
	var base_sig := sig.trim_suffix(SeaRocks.sig()) if SeaRocks.sig() != "" else sig
	if sig == _pier_sig or not SeaLanes.is_set():
		return
	_pier_sig = sig
	_fn = FreezeLog.fine(" sea: rocks in the way", _fn)
	SeaLanes.set_blocks(_pier_block_polys() if sig != "" else [])
	_fn = FreezeLog.fine(" sea: blocks", _fn)
	if SeaRocks.on and not SeaRocks.ignore and SeaRocks.sig() != "":
		SeaRocks.open_ways(_sea_ways(), func() -> void: SeaLanes.set_blocks(_pier_block_polys()))
		_pier_sig = base_sig + SeaRocks.sig()                  # rocks taken away for the way out: their new count
		FreezeLog.fine(" sea: ways open", _fn)


## H2: while the Pier tool is picked the water round the town in hand is shaded by depth band, so the player
## sees how far out a pier must go: where only a gozzo can lie, where a tartana can, where any boat can.
## Deeper water (beyond shade.out_to) is left clear. Made when first wanted and when the town changes.
func _depth_shade_show() -> void:
	var want: bool = tool == "place" and place_kind == "pier" and land == "island" and Piers.on and berths_on
	if not want:
		if depth_shade:
			depth_shade.visible = false
		return
	if not _shade.there(_shade_mid(), not soon()):            # (tool stops: it comes in a moment, Ahead looks for it; until then what was shaded last stays: the water there is as deep as it was)
		return
	if depth_shade == null:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		depth_shade = MeshInstance3D.new()
		depth_shade.name = "DepthShade"
		depth_shade.material_override = mat
		depth_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(depth_shade)
		_shade.forget()
	var made := _shade.mesh()
	if made != null:
		depth_shade.mesh = made
		depth_shade.set_meta("drawn", made.get_meta("drawn"))
	depth_shade.visible = true


## Round which spot: the town in hand, or the pointer while it has no place yet.
func _shade_mid() -> Vector2:
	return Towns.book(Towns.active).at if Towns.books.has(Towns.active) and bool(Towns.book(Towns.active).placed) else _hover


## Tool stops: in each picture (Ahead): the shading that was not ready when the tool was taken is shown as soon as it is there; and with another tool in hand it is worked out before it is wanted.
func shade_ahead() -> void:
	if land != "island" or not Piers.on or not berths_on:
		return
	if tool == "place" and place_kind == "pier":
		_depth_shade_show()
	elif Towns.books.has(Towns.active) and bool(Towns.book(Towns.active).placed):
		_shade.there(_shade_mid())


## Give up the first click and start the pier again. False when none was begun.
## W1: what is still being built at a spot, in words ("" = nothing): nothing can start from it yet.
func site_busy(p: Vector2) -> String:
	HarbourSite.ready()
	var s := harbour_site_at(p, float(HarbourSite.cfg.near))
	return "" if s.is_empty() else str(HarbourSite.cfg.words.busy) % str(Households.cfg.services[s.kind].name)


## W1: why a new building may not stand here because of a quay, pier or breakwall still being built ("" = it may): its own ground (`own`), or
## what a dock, ramp or boatyard stretches out towards the sea (`dir`), would lie over it. The spot may be free; it is not once that is finished.
func site_under(kind: String, at: Vector2, dir: Vector2, own: Array) -> String:
	HarbourSite.ready()
	var mine := [own]
	if kind == "dock":
		mine = Piers.shapes(Piers.line_of({"kind": "dock", "at": at, "dir": dir}, dock_length() - Piers.head()), 0.3)
	elif (HarbourSite.cfg.reach as Dictionary).has(kind) and dir != Vector2.ZERO:
		var R: Array = HarbourSite.cfg.reach[kind]
		var d := dir.normalized()
		var side := d.orthogonal() * float(R[2])
		mine = [[at - d * float(R[0]) - side, at - d * float(R[0]) + side, at + d * float(R[1]) + side, at + d * float(R[1]) - side]]
	for s in services:
		if not HarbourSite.is_one(s):
			continue
		var ring := HarbourSiteView.outline(s)
		var yard: Array = s.site.get("yard", [])                 # HARB1: nor over the yard beside it
		for q in mine:
			if not Geometry2D.intersect_polygons(PackedVector2Array(q), ring).is_empty() or not yard.is_empty() and not Geometry2D.intersect_polygons(PackedVector2Array(q), WorksYard.ring(yard)).is_empty():
				return str(HarbourSite.cfg.words.under) % str(Households.cfg.services[s.kind].name)
	for ground in terrace_works():                             # N17
		for q in mine:
			if not Geometry2D.intersect_polygons(PackedVector2Array(q), ground).is_empty():
				return str(HarbourSite.cfg.words.under) % TerraceTool.say("name")
	for ground in stairs().ground():                           # N5
		for q in mine:
			if not Geometry2D.intersect_polygons(PackedVector2Array(q), ground).is_empty():
				return stairs().Own.words("under")
	return ""


## N17: the ground of every terrace that is still being built, as outlines: no lane, plot or building may be planned there before it is finished.
func terrace_works() -> Array:
	var out := []
	for w in (Terraces.walls if Terraces.at_work else []):
		if Terraces.under_way(w):
			out.append_array(Terraces.works_ground(w))
	return out


## W1: the quay, pier or breakwall still being built that a spot is on (or within `near` metres of), or {}.
func harbour_site_at(p: Vector2, near := 0.0) -> Dictionary:
	for s in services:
		if not HarbourSite.is_one(s):
			continue
		match str(s.kind):
			"quay":
				if Quay.away(s.poly, p) <= near:
					return s
			"slipway":                                         # N11
				var ring := RampLaying.outline(s)
				if Geometry2D.is_point_in_polygon(p, ring) or near > 0.0 and PiazzaShape.edge_dist(ring, p) <= near:
					return s
			"breakwall":
				if Breakwall.dist(s.pts, p) <= float(Breakwall.cfg.width) * 0.5 + near:
					return s
			"pier":
				if Piers.dist(Piers.line_of(s, 0.0), p) <= near:
					return s
	return {}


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


## BW1: where the open sea lies for a landing: straight on from it. A pier inside a breakwall looks at the shore: then to whichever side the water is deepest.
func _open_sea(s: Dictionary, berth: Vector2, dir: Vector2) -> Vector2:
	var far := float(Piers.cfg.get("open_sea", 150.0))
	if not s.has("lip"):
		return berth + dir * far
	var best := berth + dir * far
	for turn: float in [0.0, PI, PI * 0.5, -PI * 0.5]:
		var q := berth + dir.rotated(turn) * far
		if height(q.x, q.y) < height(best.x, best.y) - 1.0:
			best = q
	return best


## BW1: the water just off the end of a pier that starts from a breakwall. (Inside a small bay there is none farther off.)
static func pier_berth(s: Dictionary) -> Vector2:
	return (s.at as Vector2) + (s.dir as Vector2) * (Piers.length(int(s.n)) + 2.0)


## BW1: does a boat get from the open sea to a berth off the end of a pier that starts from a breakwall?
func boats_get_in(berth: Vector2, dir: Vector2) -> bool:
	if land != "island":
		return true
	if not SeaLanes.is_set():
		sea_path(berth, berth)
	_sync_pier_blocks()
	if not SeaLanes.reaches(berth, _open_sea({"lip": 1.0}, berth, dir)):
		return false
	return not services.any(func(o): return str(o.kind) == "breakwall" and o.has("pts") and not o.has("site") and Breakwall.dist(o.pts, berth) < 40.0 and SeaLanes.cut_off(berth, Breakwall.shapes(o.pts)))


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


func pier_again() -> bool:
	if tool != "place" or place_kind != "pier" or pier_pts.is_empty():
		return false
	pier_pts = []
	pier_keep = true
	note = "Started again. " + str(Piers.cfg.words.first)
	_draw_preview()
	_status()
	return true


## BW1: where the player points with a pier in hand: on the top of a breakwall, if that is what lies under the pointer; else on the water.
func pier_here() -> Vector2:
	if _ray.size() == 2 and (_ray[1] as Vector3).y < -0.01:
		var up := (float(Breakwall.cfg.get("above_water", 1.5)) - (_ray[0] as Vector3).y) / (_ray[1] as Vector3).y
		var q: Vector3 = (_ray[0] as Vector3) + (_ray[1] as Vector3) * up
		var e := breakwalls().at_spot(Vector2(q.x, q.z), float(Breakwall.cfg.get("width", 4.0)) * 0.5)
		if not e.is_empty():
			return Vector2(q.x, q.z)
	return _hover


func _pier_click() -> void:
	if not Piers.on:
		note = "The Pier tool is switched off (Test tools)."
		_status()
		return
	if pier_pts.is_empty():
		var start := pier_plan(pier_here(), pier_here())
		if not start.has("at"):
			note = str(start.why)
			pier_keep = true
			if game_ui:
				game_ui.toast(note)
		else:
			pier_pts = [pier_here()]
			pier_keep = false
			note = "Now click how far out it goes."
	else:
		var plan := pier_plan(pier_pts[0], _hover)
		var why := place_pier(plan)
		pier_pts = []
		pier_keep = true
		note = why if why != "" else (("Built a pier." + (" " + str(plan.say) if plan.has("say") else "")) if not services[-1].has("site") else note)   # (W1: marked out: place_pier has said so)
		if why != "" and game_ui:
			game_ui.toast(why)
	_draw_preview()
	_status()


## The pier being drawn: its deck outline over the water, white if it may be built and red if not, and
## its length and price in words.
func _pier_preview(mb: MeshBuilder) -> void:
	Piers.ready()
	if _hover_ok and pier_pts.is_empty():
		_dot(mb, pier_here(), 0.9, Color(1, 1, 1, 0.9))
		if not pier_keep:
			note = str(Piers.cfg.words.first)
	elif _hover_ok:
		var plan := pier_plan(pier_pts[0], _hover)
		if plan.has("at"):
			var good := str(plan.why) == ""
			var few := str(plan.get("short", "")) if good else ""      # W1: it may be begun, not finished at once
			var col := Color(1, 1, 1, 0.9) if good else Color(0.95, 0.2, 0.12, 0.9)
			if few != "":
				col = HarbourSite.colour()
			var lift := float(harbour_cfg().deck_above_water) + 0.15
			for sh in Piers.shapes({"at": plan.at, "dir": plan.dir, "walk": int(plan.n) * Piers.unit(), "len": float(plan.len)}):
				for k in 4:
					var a: Vector2 = sh[k]
					var b: Vector2 = sh[(k + 1) % 4]
					var nn := (b - a).orthogonal().normalized() * 0.15
					mb.quad("preview", Vector3(a.x - nn.x, lift, a.y - nn.y), Vector3(a.x + nn.x, lift, a.y + nn.y), Vector3(b.x + nn.x, lift, b.y + nn.y), Vector3(b.x - nn.x, lift, b.y - nn.y), Vector3.UP, col)
			var end_q: Vector2 = (plan.at as Vector2) + (plan.dir as Vector2) * (float(plan.len) + float(harbour_cfg().berths.off))
			var end_deep := -height(end_q.x, end_q.y)
			var who := "a gozzo only"
			Routes.ready()
			if end_deep >= Routes.depth_need("leudo"):
				who = "any boat"
			elif end_deep >= Routes.depth_need("tartana"):
				who = "a tartana"
			var deep_words := (" The water at its end is %s m deep: %s can lie there." % [Routes._m(maxf(0.0, end_deep)), who]) if berths_on and land == "island" else ""
			if good and land == "island":  # M1: how many boats could tie up to it
				deep_words += " " + moorings().room_words({"id": "new", "town": Towns.active, "line": {"at": plan.at, "dir": plan.dir, "walk": int(plan.n) * Piers.unit(), "len": float(plan.len)}, "sides": [1.0, -1.0]})
			deep_words = " " + HarbourSite.time_words("pier", float(plan.len)).strip_edges() + deep_words if good else deep_words      # HARB1
			note = ("Pier: %.1f m (%s). %s%s" % [float(plan.len), Piers.price(plan.cost), few, deep_words]) if few != "" else ("Pier: %.1f m. Click to build: %s.%s" % [float(plan.len), Piers.price(plan.cost), deep_words]) if good else ("Pier: %.1f m (%s). %s" % [float(plan.len), Piers.price(plan.cost), str(plan.why)])
		else:
			note = str(plan.why)
	if game_ui and game_ui.strip_hint:
		game_ui.strip_hint.text = tool_hint()
	_status()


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
