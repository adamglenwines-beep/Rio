@abstract
extends "res://scripts/field/field_piazzas.gd"
## The field: the buildings, drawn (S2, out of field_drawing.gd). Houses and what they are built from, building sites and scaffolding, placed buildings, shop fronts, yards.
## Part of PlotField: see field_base.gd.

var build_house: Callable                   # (spec: Dictionary) -> Node3D, supplied by main.gd
var life_count := 0
var building_hook: Callable                  # main.gd: (root, name) builds a piazza-scene building there (B1)
var works_node: Node3D = null                # U1: the scaffolding round houses being made bigger
var _works_sig := ""
var works_ms := 0
var trade_props: Node3D                      # log piles and stone stacks by the trades' doors (A1)
var water_mi: MeshInstance3D = null
## OS2: the fronts of every osteria house, chosen by ShopFronts: {house id: front}. Worked out town by town in a fixed
## order, so each avoids what the town's earlier osterias already have.
var osteria_looks := {}
var _svc_kept := {}                       # v1.274: how it looks -> [its node, its part of the shared stonework]
var house_drawn := {}                     # A5 (v1.341): house label -> {"spec", "avoid"}: what each standing house was built from


func _draw_water() -> void:
	if water_mi == null:
		if not is_inside_tree():
			return
		water_mi = MeshInstance3D.new()
		water_mi.name = "WaterLine"
		water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(water_mi)
	var mb := MeshBuilder.new()
	if water_shown():
		var w := float(WaterLine.cfg.ribbon)
		var lift := float(WaterLine.cfg.lift)
		for m in water_marks_now():
			var o: Vector2 = (m.out as Vector2) * w
			var a: Vector2 = m.a
			var b: Vector2 = m.b
			mb.quad("preview", Vector3(a.x, float(m.ya) + lift, a.y), Vector3(a.x + o.x, float(m.ya) + lift, a.y + o.y), Vector3(b.x + o.x, float(m.yb) + lift, b.y + o.y), Vector3(b.x, float(m.yb) + lift, b.y), Vector3.UP, WaterLine.colour(int(m.band)))
	water_mi.mesh = mb.commit({"preview": preview_mat})


## S1: small cobbles in the town's own stone, for ramps and landings (the plain "cobble" is grey, and shade turns grey blue).
func town_cobble(s: Dictionary) -> Material:
	return _floor_mat(3, true, "cobbles", false, s) if StoneRun.on("stone") else mats.get("cobble", mats.get("stone", flat_mat))


## Z2/Z3: the boatyard's ramp and two launch rails, laid down the real ground into the water along its +Z.
func _draw_slip(root: Node3D, s: Dictionary, SL: Dictionary) -> void:
	var mb := MeshBuilder.new()
	var timber := Color(0.42, 0.30, 0.19)
	var stone := Color(0.62, 0.58, 0.52)
	var z := float(SL.start)
	var st := float(SL.step)
	while z < float(SL.start) + float(SL.len):
		var wa: Vector3 = root.transform * Vector3(0, 0, z)
		var wb: Vector3 = root.transform * Vector3(0, 0, z + st)
		var ya := maxf(height(wa.x, wa.z), -0.6)
		var yb := maxf(height(wb.x, wb.z), -0.6)
		var ym := (ya + yb) * 0.5
		var tilt := Basis(Vector3.RIGHT, atan2(ya - yb, st))
		mb.box("paved" if StoneRun.on("stone") else "ramp", Vector3(0, ym - 0.1, z + st * 0.5), Vector3(float(SL.ramp_w), 0.22, st + 0.04), tilt, stone if not StoneRun.on("stone") else Color.WHITE)
		for sg in [-1.0, 1.0]:
			mb.box("ramp", Vector3(float(sg) * float(SL.rail_gap) * 0.5, ym + 0.07, z + st * 0.5), Vector3(0.18, 0.14, st + 0.02), tilt, timber)
		mb.box("ramp", Vector3(0, ym + 0.02, z + st * 0.5), Vector3(float(SL.rail_gap) + 0.6, 0.06, 0.16), Basis.IDENTITY, timber.darkened(0.2))
		if yb < -0.5:
			break
		z += st
	var mi := MeshInstance3D.new()
	mi.name = "Slip"
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.95
	m.vertex_color_is_srgb = StoneRun.on("stone")               # S1: the colours were read as light, not as paint: the ramp came out a plain white slab
	mi.mesh = mb.commit({"ramp": m, "paved": town_cobble(s)})
	root.add_child(mi)


## OS2: the walls of a house that face the paving in front of it, best first, for ShopFronts.pick.
func shop_walls(h: Dictionary, pc: Vector2) -> Array:
	var poly: Array = h.get("poly", [])
	var hc: Vector2 = h.get("c", h.m)
	var fy := float(h.get("floor_y", 0.0)) if hill else 0.0
	var walls := []
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		if a.distance_to(b) < 1.0:
			continue
		var m := (a + b) * 0.5
		var n := (b - a).normalized().orthogonal()
		if n.dot(m - hc) < 0.0:
			n = -n
		var face := n.dot((pc - m).normalized())
		if face < 0.35 or not Towns.on_piazza(pc, m + n * 0.3, float(Uses.cfg.get("osteria_house", {}).get("touch_m", 1.5)) + 0.3):
			continue
		var foot := m + n * 0.6
		walls.append({"a": a, "b": b, "n": n, "rise": fy - height(foot.x, foot.y) if hill else 0.0, "face": face})
	walls.sort_custom(func(x, y): return float(x.face) > float(y.face))
	return walls


## OS2: may a piece of radius r stand at `at` on the paving at `pc`? On the paving, clear of the well, of every building
## and stall, of every house and of the lanes.
func shop_free(at: Vector2, r: float, pc: Vector2, own: Dictionary) -> bool:
	var steps := r < 0.0                                     # the foot of a door's steps: not on the paving necessarily, but clear of buildings
	r = absf(r)
	if not steps and not Towns.on_piazza(pc, at, -r * 0.6):
		return false
	var SF: Dictionary = ShopFronts.cfg
	for sv in services:
		if sv.has("house"):
			continue
		var k := str(sv.kind)
		if Towns.has_piazza(k):
			if Towns.is_well(k) and (sv.at as Vector2).distance_to(at) < float(SF.get("well_clear", 2.8)) + r:
				return false
			continue
		var S: Dictionary = Households.cfg.services.get(k, {})
		var hf: Array = S.get("half", [1.0, 1.0])
		if (sv.at as Vector2).distance_to(at) < maxf(float(hf[0]), float(hf[1])) + r * 0.7:
			return false
	for h in plots.houses:
		if ((h.c if h.has("c") else h.m) as Vector2).distance_to(at) > 25.0:
			continue
		for q in [at, at + Vector2(r * 0.7, 0), at - Vector2(r * 0.7, 0), at + Vector2(0, r * 0.7), at - Vector2(0, r * 0.7)]:
			if Plots._inside(h.poly, q):
				return false
	if not steps and plots.lane_dist(at) < plots.half_w + r * 0.5:
		return false
	return true


## OS2: the front for one osteria house (empty if no wall faces its paving).
func shop_front_for(h: Dictionary, sv: Dictionary, used: Dictionary) -> Dictionary:
	var f := osteria_front(h)
	if f.is_empty():
		return {}
	var pc: Vector2 = f.piazza
	var walls := shop_walls(h, pc)
	var lv := households.house_level_peek(house_id(h))
	var res: Dictionary = ShopFronts.pick("osteria", house_id(h), walls, func(at: Vector2, r: float) -> bool: return shop_free(at, r, pc, h), clampi(lv, 1, 5), used, int(sv.get("look_try", 0)))
	res["walls"] = walls
	res["level"] = lv
	return res


## OS2: draw a chosen shop front. Wall pieces stand on the house's floor (on its wall, facing out); pieces on the paving
## stand on the paving's height; stone steps lead up to a door above the paving.
func _draw_shop_front(root: Node3D, s: Dictionary, f: Dictionary, mb: MeshBuilder) -> void:
	root.basis = Basis.IDENTITY
	var o := root.position
	var h: Dictionary = {}
	for hh in plots.houses:
		if hh.kind != "annex" and house_id(hh) == str(s.house):
			h = hh
			break
	var fy := (float(h.get("floor_y", 0.0)) if hill else 0.0) if not h.is_empty() else o.y
	for P in f.pieces:
		var at: Vector2 = P.at
		var n: Vector2 = P.n
		var yaw := rad_to_deg(atan2(n.x, n.y)) + float(P.get("turn", 0.0))
		var y := 0.0
		if str(P.kind) == "wall":
			var ground := height((at + n * 0.6).x, (at + n * 0.6).y) if hill else 0.0
			y = ground if bool(P.get("foot", false)) else maxf(fy, ground) + float(P.get("up", 0.0))   # v1.308: "up" lifts the signboard clear of the arch; a piece against the wall stands on the paving in front of it
		else:
			y = height(at.x, at.y) if hill else 0.0
		var node := PropKit.add(root, str(P.prop), Vector3(at.x - o.x, y - o.y, at.y - o.z), yaw, str(P.variant), P.colours)
		if node:
			node.set_meta("shop_piece", str(P.prop))
		var nst := int(P.get("steps", 0))
		if nst > 0:                                         # stone steps from the paving up to the door
			var D: Dictionary = ShopFronts.cfg.shops.osteria.door
			var run := float(D.step_run)
			var ground0 := height((at + n * (0.3 + nst * run)).x, (at + n * (0.3 + nst * run)).y)
			var rise := (fy - ground0) / float(nst)
			var bas := Basis(Vector3.UP, atan2(n.x, n.y))
			for k in nst:
				var top := fy - rise * k
				var c2 := at + n * (0.3 + run * (k + 0.5))
				var bot := ground0 - 0.3
				mb.box("stone", Vector3(c2.x, (top + bot) * 0.5, c2.y), Vector3(float(P.get("step_w", 2.0)), top - bot, run + 0.02), bas)


## O1: the front of an osteria house none of whose walls faces the piazza: an awning over its door, tables and chairs, pot plants.
func _draw_osteria_front(root: Node3D, s: Dictionary) -> void:
	var dir: Vector2 = (s.get("dir", Vector2(0, 1)) as Vector2).normalized()
	var side := Vector2(-dir.y, dir.x)
	var yaw := rad_to_deg(atan2(dir.x, dir.y))
	root.basis = Basis.IDENTITY
	for P in Uses.cfg.osteria_house.front:
		var off: Vector2 = side * float(P.along) + dir * float(P.out)
		PropKit.add(root, str(P.prop), Vector3(off.x, 0.0, off.y), yaw + float(P.yaw), str(P.get("variant", "")))


## A town's construction site (T2): the piazza staked out, the well-shaft begun under a wooden
## tripod, and the stone that has been carried there in a heap.
func _draw_town_site(root: Node3D, s: Dictionary) -> void:
	var o := root.position
	var r := Towns.radius_at(s.at)
	if hill and s.has("pad_y"):                             # N38: bare levelled earth where the hill is cut away, until the paving lies
		SiteGround.draw(root, s.at, float(s.pad_y), func(a: float) -> float: return Towns.rim(s.at, a) + float(Levelling.cfg.margin), func(p: Vector2) -> float: return height_raw(p.x, p.y))
	# F4: the Blender-made site (stakes and rope, the shaft, stone, the coin chest)
	PropKit.ready()
	for k in 16:
		var a0 := TAU * k / 16.0
		var a1 := TAU * (k + 1) / 16.0
		var q0: Vector2 = (s.at as Vector2) + Vector2.from_angle(a0) * r
		var q1: Vector2 = (s.at as Vector2) + Vector2.from_angle(a1) * r
		var dq := (q1 - q0).normalized()
		var yaw := rad_to_deg(atan2(-dq.y, dq.x))
		var y0s := (height(q0.x, q0.y) if hill else 0.0) - root.position.y
		var y1s := (height(q1.x, q1.y) if hill else 0.0) - root.position.y
		PropKit.add(root, "townsite_stake", Vector3(q0.x - o.x, y0s, q0.y - o.z), yaw, "Stake")
		var rope := PropKit.add(root, "townsite_stake", Vector3(q0.x - o.x, y0s, q0.y - o.z), yaw, "Rope")
		if rope:                                              # the rope runs to the next stake, up or down the slope with it
			rope.scale = Vector3(q0.distance_to(q1) / 3.7, 1.0, 1.0)
			rope.rotation.z = atan2(y1s - y0s, q0.distance_to(q1))
	PropKit.add(root, "townsite_shaft", Vector3.ZERO, 0.0)
	var want := maxi(1, int(Founding.needs().stone))
	var have_s := int(s.site.stone)
	if have_s > 0:
		var hp := Vector2(4.6, 2.4)
		PropKit.add(root, "townsite_stone", Vector3(hp.x, (height(s.at.x + hp.x, s.at.y + hp.y) if hill else 0.0) - root.position.y, hp.y), 20.0, "Heap1" if have_s * 3 <= want else ("Heap2" if have_s * 3 <= want * 2 else "Heap3"))
	var L: Dictionary = Founding.cfg().timber                  # START1: the wood of its first store, piled beside the stone
	for i in ceili(int(s.site.get("wood", 0)) / float(L.each)):
		var tp := Vector2(L.at[0], L.at[1]) + Vector2(L.step[0], L.step[1]) * i
		PropKit.add(root, str(L.prop), Vector3(tp.x, (height(s.at.x + tp.x, s.at.y + tp.y) if hill else 0.0) - root.position.y, tp.y), float(L.turn), str(L.piece))
	if int(s.site.coin) > 0:
		var cp := Vector2(-3.2, 3.4)
		PropKit.add(root, "townsite_coin", Vector3(cp.x, (height(s.at.x + cp.x, s.at.y + cp.y) if hill else 0.0) - root.position.y, cp.y), -25.0)


## M4: is this house bare stone (level 1, lime on, Stone origins on)?
func house_bare(h: Dictionary) -> bool:
	return Origins.on and Lime.bare(int(h.get("level", 1)))


## M2: the roof of a house: slate if its town held slate the day it was built, else tiles.
func house_roof(h: Dictionary) -> String:
	var pid := Play.plot_id(h)
	if not Play.roof_of.has(pid):
		Play.roof_of[pid] = Origins.roof_for(Towns.book(int(h.get("town", 0))))
	return str(Play.roof_of[pid])


## M2: the stone a house shows ("" = none: Stone origins is off, or not a game).
func look_stone(h: Dictionary) -> String:
	return house_stone(h) if Origins.on else ""


## M3: the clay a town's pots are made of: the clay bank nearest its first clay digger's house,
## or with no digger the bank nearest its well. {} with no clay bank in the sea.
func town_clay(tid: int) -> Dictionary:
	var from: Vector2 = Towns.book(tid).at
	for h in plots.houses:
		if str(h.get("function", "home")) == "clay_digger" and int(house_town.get(house_id(h), 0)) == tid:
			from = h.m
			break
	var best := {}
	for r in Island.resources("clay"):
		if best.is_empty() or (r.at as Vector2).distance_to(from) < (best.at as Vector2).distance_to(from):
			best = r
	return best


func clay_colour(tid: int) -> Color:
	var c := town_clay(tid)
	if c.is_empty() or not c.has("colour"):
		return Color(0.74, 0.40, 0.26)
	return Color(c.colour[0], c.colour[1], c.colour[2])


## M2: PropKit colours for a placed building: its stone parts tinted, its roof slate or tile.
func building_colours(s: Dictionary) -> Dictionary:
	if not (Origins.on) or not s.has("stone"):
		return {}
	var L: Dictionary = Origins.cfg.looks
	var out := {"_tint": Origins.tint(str(s.stone), float(L.building_mix)), "_slots": L.slots}
	if str(s.get("roof", "tile")) == "slate":
		out["_slate"] = L.roof_slots
	return out


func stages_on() -> bool:
	return bool(Play.cfg.building.on) and not flag("--nostages")


## Start a building site on this house's plot (C1): the finished house is hidden until it is done.
func _start_site(h: Dictionary, key: String, t := 0.0) -> Dictionary:
	var Bc: Dictionary = Play.cfg.building
	var poly: Array = h.poly
	var y0: float = float(h.get("floor_y", 0.0)) if hill else 0.0
	var top := float(h.floors) * float(Bc.floor_height)
	var mid := Vector2.ZERO
	for q in poly:
		mid += q / float(poly.size())
	var root := Node3D.new()
	root.name = "Site"
	sites_node.add_child(root)
	var parts := _kit_site(root, poly, mid, y0, top, h)       # F4: the Blender-made site pieces
	if house_bare(h) and not h.has("cottage"):   # H1: the wall going up is the wall it will have
		Look.level1_site(parts[1], look_stone(h), int(h.get("seed", 0)), float(h.get("floor_y", y0)), y0 + top)
	var site := {"id": house_id(h), "key": key, "t": t, "top": top, "root": root, "walls": parts[1], "poles": parts[2], "rafters": parts[3],
		"courses": parts[4], "lifts": parts[5], "wall_tops": parts[6], "y0": y0}
	sites.append(site)
	_show_site(site)
	return site


## One run of a site-kit piece (each is 2.4 m long from its pivot along +X) from `a` to `b` at
## height `y`, outer face towards `n`; the last piece is squeezed to fit.
func _kit_run(parent: Node3D, id: String, a: Vector2, b: Vector2, n: Vector2, y: float, variant := "") -> void:
	var d := (b - a).normalized()
	if Vector2(-d.y, d.x).dot(n) < 0.0:                       # walk the other way so the piece's +Z is the outside
		var sw := a
		a = b
		b = sw
		d = -d
	var length := a.distance_to(b)
	var count := maxi(1, int(ceil(length / 2.4 - 0.05)))
	for k in count:
		var from := a + d * 2.4 * k
		var piece := PropKit.add(parent, id, Vector3(from.x, y, from.y), rad_to_deg(atan2(-d.y, d.x)), variant)
		if piece and k == count - 1:
			piece.scale = Vector3(clampf((length - 2.4 * k) / 2.4, 0.05, 1.0), 1.0, 1.0)


## The building site of one house from the Blender-made kit (F4; tools/kit/props/BUILDINGS.md):
## a stone footing, wall courses a metre high that appear one by one, scaffolding on the two
## longest walls, a ladder, roof timbers, and a few props by the front. Returns the parts in
## the order _start_site keeps them: [footing, walls, poles, rafters, courses, lifts, wall tops].
func _kit_site(root: Node3D, poly: Array, mid: Vector2, y0: float, top: float, h: Dictionary) -> Array:
	PropKit.ready()
	var foot := Node3D.new()
	var walls := Node3D.new()
	var poles := Node3D.new()
	var rafters := Node3D.new()
	for nd in [foot, walls, poles, rafters]:
		root.add_child(nd)
	var edges := []
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		var d := (b - a).normalized()
		var n := Vector2(d.y, -d.x)
		if n.dot((a + b) * 0.5 - mid) < 0.0:
			n = -n
		edges.append({"a": a - n * 0.22, "b": b - n * 0.22, "n": n, "len": a.distance_to(b)})   # the wall's centre line, just inside the plot's edge
	for e in edges:
		_kit_run(foot, "site_footing", e.a, e.b, e.n, y0)
	var n_courses := maxi(1, int(ceil(top - 0.5)))
	var courses := []
	var tops := Node3D.new()
	walls.add_child(tops)
	for k in n_courses:
		var course := Node3D.new()
		walls.add_child(course)
		for e in edges:
			if k % 2 == 0:
				_kit_run(course, "site_wall", e.a, e.b, e.n, y0 + 0.5 + k)
			else:
				_kit_run(course, "site_wall", e.b, e.a, -e.n, y0 + 0.5 + k)   # alternate courses run the other way, so the same stones do not line up
		courses.append(course)
	for e in edges:
		_kit_run(tops, "site_wall_top", e.a, e.b, e.n, 0.0)
	tops.position.y = y0 + 0.5
	var by_len := edges.duplicate()
	by_len.sort_custom(func(p, q): return float(p.len) > float(q.len))
	var lifts := []
	var lift := 0.0
	while lift < top - 0.6:
		var ln := Node3D.new()
		poles.add_child(ln)
		for e in by_len.slice(0, 2):
			if float(e.len) < 2.4:
				continue
			var fa: Vector2 = (e.a as Vector2) + (e.n as Vector2) * 0.22
			var fb: Vector2 = (e.b as Vector2) + (e.n as Vector2) * 0.22
			var dd := (fb - fa).normalized()
			if Vector2(-dd.y, dd.x).dot(e.n) < 0.0:
				var sw := fa
				fa = fb
				fb = sw
				dd = -dd
			var bays := maxi(1, int(floor(float(e.len) / 2.4)))
			var start := fa + dd * (float(e.len) - bays * 2.4) * 0.5
			for k in bays:
				PropKit.add(ln, "site_scaffold", Vector3(start.x + dd.x * 2.4 * k, y0 + lift, start.y + dd.y * 2.4 * k), rad_to_deg(atan2(-dd.y, dd.x)), "Bay")
			PropKit.add(ln, "site_scaffold", Vector3(start.x + dd.x * 2.4 * (bays - 1), y0 + lift, start.y + dd.y * 2.4 * (bays - 1)), rad_to_deg(atan2(-dd.y, dd.x)), "End")
		lifts.append(ln)
		lift += 2.0
	if not by_len.is_empty():                                 # a ladder against the third-longest wall (or the longest, on a small plot)
		var e: Dictionary = by_len[mini(2, by_len.size() - 1)]
		var at: Vector2 = ((e.a as Vector2) + (e.b as Vector2)) * 0.5 + (e.n as Vector2) * 0.24
		PropKit.add(poles, "site_ladder", Vector3(at.x, y0, at.y), rad_to_deg(atan2((e.n as Vector2).x, (e.n as Vector2).y)))
	if poly.size() == 4:                                      # roof timbers across the top, along the first wall
		var p0: Vector2 = ((poly[0] as Vector2) + (poly[3] as Vector2)) * 0.5
		var p1: Vector2 = ((poly[1] as Vector2) + (poly[2] as Vector2)) * 0.5
		var span := ((poly[0] as Vector2).distance_to(poly[3]) + (poly[1] as Vector2).distance_to(poly[2])) * 0.5
		var dr := (p1 - p0).normalized()
		var count := maxi(1, int(ceil(p0.distance_to(p1) / 2.4 - 0.05)))
		for k in count:
			var from := p0 + dr * 2.4 * k
			var piece := PropKit.add(rafters, "site_rafters", Vector3(from.x, y0 + 0.5 + n_courses + 0.38, from.y), rad_to_deg(atan2(-dr.y, dr.x)))
			if piece:
				piece.scale = Vector3(clampf((p0.distance_to(p1) - 2.4 * k) / 2.4, 0.05, 1.0) if k == count - 1 else 1.0, span / 6.0, span / 6.0)
	var front: Dictionary = by_len[0] if not by_len.is_empty() else {}
	if not front.is_empty():                                  # what the builders left by the longest wall
		var kinds := ["StoneStack", "MortarTub", "TimberStack", "SandHeap", "Wheelbarrow", "TilePile"]
		if BuildLive.on():                                      # (O11: stone, timber and tiles only when they have come: SitePiles)
			kinds = ["MortarTub", "Wheelbarrow", "SandHeap"]
		var seed := int(absf((h.m as Vector2).x * 13.0 + (h.m as Vector2).y * 7.0))
		for k in 2:
			var along := 0.25 + 0.5 * k
			var at2: Vector2 = (front.a as Vector2).lerp(front.b, along) + (front.n as Vector2) * 1.9
			PropKit.add(foot, "site_props", Vector3(at2.x, (height(at2.x, at2.y) if hill else 0.0), at2.y), float((seed * (k + 3)) % 360), kinds[(seed + k * 2) % kinds.size()])
	return [foot, walls, poles, rafters, courses, lifts, tops]


func _show_site(s: Dictionary) -> void:
	var Bc: Dictionary = Play.cfg.building
	var f := float(s.t) / maxf(0.1, float(Bc.seconds))
	(s.walls as Node3D).visible = f > float(Bc.footing)
	(s.poles as Node3D).visible = f > float(Bc.footing)
	# F4: the kit's walls rise a course (one metre) at a time
	var up := float(s.top) * clampf((f - float(Bc.footing)) / (float(Bc.walls) - float(Bc.footing)), 0.0, 1.0)
	var shown := 0
	for k in (s.courses as Array).size():
		(s.courses[k] as Node3D).visible = float(k) < up
		shown += 1 if float(k) < up else 0
	(s.wall_tops as Node3D).position.y = float(s.y0) + 0.5 + shown
	(s.wall_tops as Node3D).visible = shown > 0 and f <= float(Bc.walls)
	for k in (s.lifts as Array).size():
		(s.lifts[k] as Node3D).visible = up + 1.5 > 2.0 * k
	(s.rafters as Node3D).visible = f > float(Bc.walls)


func _build_sites(delta: float) -> void:
	for i in range(sites.size() - 1, -1, -1):
		var s: Dictionary = sites[i]
		s.t = float(s.t) + delta * GameClock.times()
		var o := BuildLive.home(s.id)                           # O11 step 6: ground and frame at once, the walls rise with the stone and wood that has come
		if not o.is_empty():
			var B: Dictionary = Play.cfg.building
			var came := BuildLive.share(str(o.key))
			s.t = float(s.t) if came >= 1.0 else minf(float(s.t), maxf(float(o.t), float(B.seconds) * lerpf(float(B.footing), float(B.walls), came)))
			o["t"] = float(s.t)
		if float(s.t) >= float(Play.cfg.building.seconds) or not stages_on() or flag("--sitesdone"):   # --sitesdone: for pictures
			if not o.is_empty() and BuildLive.supplied(str(o.key)):
				BuildLive.used(str(o.key))
			(s.root as Node).queue_free()
			if house_nodes.has(s.key):
				(house_nodes[s.key] as Node3D).visible = true
			sites.remove_at(i)
			_front_finished()
		else:
			_show_site(s)
			if house_nodes.has(s.key):
				(house_nodes[s.key] as Node3D).visible = false


## KA7: a house has been finished: where it holds back the hill behind a piazza, that piazza's wall gives way to it now.
func _front_finished() -> void:
	var was := fronts_sig()
	fronts_changed()
	if fronts_sig() == was or _f2_sig.is_empty():
		return
	_steps.append_array([[fit_fronts, "the uphill map"], [func():
		if not _f2_skip("buildings", _f2_key_buildings()):
			await services_changed(), "buildings"]])


## KA7: the houses are drawn: the hill is cut away up to those that hold it back (which of them are finished is known only now).
func fit_fronts() -> void:
	fronts_changed()
	if fronts_sig(SOON) != _cut_fronts and not cut.is_empty():
		await _cut_out()                                         # (O4: the cut alone. Yards and walls below the ground do not go by it)


## For pictures (--stagedemo): the three newest houses shown part built, at three stages.
func stage_demo() -> void:
	var last := []
	for h in plots.houses:
		if h.kind != "annex" and house_nodes.has(h.key):
			last.append(h)
	var marks := [0.1, 0.5, 0.9]
	for k in mini(3, last.size()):
		var h: Dictionary = last[last.size() - 1 - k]
		_start_site(h, h.key, float(marks[k]) * float(Play.cfg.building.seconds))
		(house_nodes[h.key] as Node3D).visible = false


## V2: the town's clay colour as PropKit slots for a pot there ({} when the rule is off).
func pot_slots(at: Vector2) -> Dictionary:
	return Dressing.clay_slots(clay_colour(owner_town(at)))


## Is this placed thing a building by itself: no site, no piazza, nothing of the harbour?
func stands_plain(s: Dictionary) -> bool:
	return not (s.has("site") or s.has("house") or Towns.has_piazza(str(s.kind)) or Towns.is_second(str(s.kind)) or str(s.kind) in ["breakwall", "quay"] or Households.cfg.services[s.kind].has("harbour"))


## A building placed just now stands there at once; the town, and all that is drawn, follows (refresh_soon). services_changed() takes this first look away again.
func show_now(s: Dictionary) -> void:
	var _fn := FreezeLog.now()
	var own := MeshBuilder.new()
	_breathe = Callable()
	_draw_service.call(s, services.size() - 1, own)             # (in one go: only a piazza is drawn in parts)
	var mi := MeshInstance3D.new()
	mi.mesh = own.commit(_stonework_mats())
	stonework_mi.add_child(mi)
	FreezeLog.fine("click: shown at once", _fn)


## What the buildings' bases, pads and footings are made of.
func _stonework_mats() -> Dictionary:
	var stone_mat: Material = mats.get("stone", flat_mat)
	if not mats.has("hut_roof"):
		var hr := StandardMaterial3D.new()
		hr.vertex_color_use_as_albedo = true
		hr.roughness = 0.9
		hr.cull_mode = BaseMaterial3D.CULL_DISABLED
		if ResourceLoader.exists("res://textures/roof_tiles_c.jpg"):
			hr.albedo_texture = load("res://textures/roof_tiles_c.jpg")
		# R3: the spring hut's tiles in the tiled roofs' colour
		hr.albedo_color = RoofTiles.model_tint(hr, Color.WHITE)
		mats["hut_roof"] = hr
	return {"stone": stone_mat, "cobble": mats.get("cobble", stone_mat), "hut_roof": mats["hut_roof"], "rubble": mats.get("rubble", stone_mat)}


## Redraw the services, the springs and the reach view after anything about them changed.
func services_changed() -> void:
	Households.ready()
	var me := pace.begin("buildings")
	if StoneRun.on("stone") and hill and _lanes_open() != _lanes_joins:   # W2: a ramp's way opens a lane's edge
		var since := pace.drops()
		await _draw_lanes()
		if pace.lost("buildings", me, since):                 # V3: the town has changed again while the lanes waited
			return
	var C: Dictionary = Households.cfg
	var met: Meets = meets() if hill else null
	var mb := MeshBuilder.new()
	well_looks = _well_looks()
	osteria_looks = _osteria_looks()
	# v1.274: a plain building or stall that looks as it did keeps its drawing; only the ones that changed are made again
	var stocks := {}
	var greens := {}
	for st in trade.get("stalls", []):
		if st.has("twin") and str(st.good) == Gardens.good():    # VEG1: is its crate of vegetables there?
			greens[int(st.service)] = "|v" if int(st.stock) > 0 else ""
			continue
		stocks[int(st.service)] = int(st.stock)
	var all := str(hash([pads_still(), hill, Palette.idx, str(mats.get("service_stone", "")), BeachHaul.on()]))
	var piazzas := "%s|%d" % [all, ramps().made_key()]             # (R1: a piazza's stairs may have become a ramp) (N5c: and nothing else that stands is drawn anew for that)
	var was := _svc_kept
	var now := {}
	var keep := {}
	var fresh := []                                          # V3: the new ones wait out of sight until all are made
	for si in services.size():
		var s: Dictionary = services[si]
		var plain := stands_plain(s)
		var key := ""
		var begun := HarbourSite.is_one(s)                      # W1: one still being built is drawn again only when more of it stands
		if begun:
			key = "begun|%s|%d|%s" % [all, si, harbour_sites().key(s)]
			if was.has(key) and not _f2_checking and is_instance_valid(was[key][0]):
				now[key] = was[key]
				keep[was[key][0]] = true
				harbour_sites().say(was[key][0], s)                # (how far it is changes each day)
				continue
		if plain:
			var left := int(stocks.get(si, 0))
			key = "%s|%d|%d|%s|%s" % [all, si, (left if C.services[s.kind].get("props", []).any(func(p): return p.has("from_stock") and not p.has("good")) else (0 if left <= 0 else (1 if left < 8 else 2))), str(hash([s, building_colours(s)])), str(clay_colour(int(s.get("town", 0))))] + str(greens.get(si, ""))
			if was.has(key) and not _f2_checking and is_instance_valid(was[key][0]):
				now[key] = was[key]
				keep[was[key][0]] = true
				mb.merge(was[key][1])
				continue
		elif not s.has("site") and Towns.has_piazza(str(s.kind)) and not s.has("house"):   # V3: a well and its paving too, until something on its island moves, grows or is built
			var M: Dictionary = marks.by.get(isle_at(s.at), {})
			key = "piazza|%s|%d|%d|%s|%d" % [piazzas, si, int(well_looks.get(si if Towns.is_well(str(s.kind)) else Towns.well_of(int(s.get("town", 0)), services), 1)), str(hash(s)),
				hash([M.get("geo", 0), met.edge_key(met.number(s.at)) if met != null else M.get("ways", 0), M.get("places", 0), _f2_sig.get("look", ""), show_houses, Households.cfg.services.hash(),
				services.map(func(q: Dictionary): return q.get("poly", 0)), ramps().drawn_key(), pad_fronts(s), pad_stairs(s)])]   # (N5c: with its flights of steps)
			if was.has(key) and not _f2_checking and not Pace.old and not M.is_empty() and is_instance_valid(was[key][0]):
				now[key] = was[key]
				keep[was[key][0]] = true
				continue
		var own := MeshBuilder.new()
		var _fn := FreezeLog.now()
		_breathe = func() -> bool: return pace.over() and await pace.gone("buildings", me)
		var root: Node3D = await _draw_service(s, si, own)
		if root == null:                                         # (N5c: not wanted any more, in the middle of a piazza)
			for r in fresh:
				r.queue_free()
			return
		FreezeLog.fine("  drawn: " + str(s.kind), _fn)
		keep[root] = true
		mb.merge(own)
		if key != "":
			now[key] = [root, own]
		if root.visible:
			fresh.append(root)
			root.visible = false
		if pace.over() and await pace.gone("buildings", me):
			for r in fresh:
				r.queue_free()
			return
	for r in fresh:
		r.visible = true
	_breathe = Callable()
	floor_tracks_refresh()                                    # LOOK3: a stall more or less: other ways are trodden
	stairs().seen_new()                                       # N5c: the piazza or the quay has his new steps now
	_svc_kept = now
	for c in services_node.get_children():
		if not keep.has(c):
			c.queue_free()
	SiteGround.boxes_view(services_node, view == "boxes")       # (N38: what was drawn anew too)
	kiln_smoke_update()
	# springs: a blue ring where the land has water
	var rings := MeshBuilder.new()                          # N25: apart from the stonework, so only they go with their layer
	var free := Color(0.25, 0.62, 1.0, 0.9)
	for q in springs():
		var used := false
		for s in services:
			used = used or (s.at as Vector2).distance_to(q) < 0.5
		if used or not charted_at(q):                          # X3: no spring marked on an uncharted island
			continue
		var cen := Vector3(q.x, (height(q.x, q.y) if hill else 0.0) + 0.25, q.y)
		for k in 16:
			var a0 := TAU * k / 16.0
			var a1 := TAU * (k + 1) / 16.0
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			rings.quad("preview", cen + d0 * 1.5, cen + d1 * 1.5, cen + d1 * 1.05, cen + d0 * 1.05, Vector3.UP, free)
		rings.box("preview", cen, Vector3(0.5, 0.12, 0.5), Basis(Vector3.UP, PI / 4), free)
	stonework_mi.mesh = mb.commit(_stonework_mats())
	for c in stonework_mi.get_children():                     # (show_now)
		c.queue_free()
	springs_mi.mesh = rings.commit({"preview": preview_mat})
	springs_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var _fn2 := FreezeLog.now()
	_draw_reach()
	FreezeLog.fine("  the reach view", _fn2)
	_status()


## One placed thing, drawn: its node, with its part of the shared stonework put in `mb`.
func _breath() -> bool:
	return _breathe.is_valid() and await _breathe.call()


var _breathe := Callable()                  # N5c: a piazza is much to draw (0.07 s here): asked between its parts whether to wait for the next picture; true = give up


func _draw_service(s: Dictionary, si: int, mb: MeshBuilder) -> Node3D:
	var C: Dictionary = Households.cfg
	var stone := Color(0.70, 0.67, 0.61)
	var S: Dictionary = C.services[s.kind]
	var yaw := svc_yaw(s)                                   # R8: NAN = square to the map, as before
	var rb := Basis.IDENTITY if is_nan(yaw) else Basis(Vector3.UP, yaw)
	var root := Node3D.new()
	root.name = s.kind
	root.position = Vector3(s.at.x, s.y, s.at.y)
	root.set_meta("svc_kind", str(s.kind))
	root.set_meta("svc_at", s.at)                          # so a click on the drawn building finds it (service_under)
	services_node.add_child(root)
	if S.has("smoke"):                  # smoke and fire glow, shown on days it burns (kiln_smoke.gd)
		root.add_child(KilnSmoke.make(str(S.smoke)))
	if HarbourSite.is_one(s):                              # W1: a quay, pier or breakwall still being built
		harbour_sites().draw(root, s)
		return root
	if s.has("site"):                                      # a town being founded (T2)
		_draw_town_site(root, s)
		return root
	if s.has("house"):                                     # O1: an osteria house's tables on the piazza, not the building
		if osteria_looks.has(str(s.house)):   # OS2: the front the game chose for this house
			_draw_shop_front(root, s, osteria_looks[str(s.house)], mb)
		else:
			_draw_osteria_front(root, s)
		return root
	if Towns.is_well(str(s.kind)):                         # a town's well and its piazza (W1)
		return root if await _draw_well(root, s, int(well_looks.get(si, 1))) else null
	if Towns.is_piazzetta(str(s.kind)) or Towns.is_second(str(s.kind)):   # B1: paving and walls as its town's piazza has them, and no well; B4: a second well has one
		var pw := Towns.well_of(int(s.get("town", 0)), services)
		return root if await _draw_well(root, s, int(well_looks.get(pw, 1)), Towns.is_second(str(s.kind))) else null
	if s.has("pools"):                                     # O14
		SaltLook.draw(root, s)
		return root
	if str(s.kind) == "quay":                              # Q1
		if HarbourSite.still_laid(s):                         # K-quay: its last stones are still going in
			harbour_sites().draw_last(root, s)
		else:
			quays().draw(root, s)
		return root
	if str(s.kind) == "breakwall":                         # L4: a placeholder of plain grey boxes, sea bed to above the water
		_draw_breakwall(root, s)
		return root
	if S.has("harbour"):                                   # a dock, slipway or dockhouse (B1)
		_draw_harbour(root, s)
		return root
	if Stands.has(s):                                      # N26: the terrace it stands on
		StandView.draw(self, root, s)
	if S.has("building"):                                  # a piazza-scene building (B1): built by main.gd, on a stone footing
		var hf: Array = S.half
		if int(s.get("turn", 0)) % 2 == 1 and is_nan(yaw):  # issue 14: turned a quarter
			hf = [hf[1], hf[0]]
		root.rotation.y = int(s.get("turn", 0)) * PI * 0.5 if is_nan(yaw) else yaw   # (N26: away from a lane one turned by hand stood unturned on its turned footing)
		var deep := 0.5 if Stands.has(s) else maxf(3.04, float(s.y) - float(s.get("base_low", s.y)) + 0.9)   # follow-on A: down to the low side of a slope
		mb.box("rubble" if s.has("base_low") else "stone", root.position + Vector3(0, -deep * 0.5 + 0.02, 0), Vector3(float(hf[0]) * 2.0 + 0.3, deep, float(hf[1]) * 2.0 + 0.3), rb, Color.WHITE if s.has("base_low") else stone)
		if s.has("over_water"):                            # X4: down to the sea bed
			var bfb := float(s.over_water.bed) - 0.6
			var wc2: Array = WaterBuild.cfg.get("footing_colour", [0.6, 0.56, 0.5])
			mb.box("stone", Vector3(root.position.x, (bfb + float(s.y)) * 0.5, root.position.z), Vector3(float(hf[0]) * 2.0 + 0.6, float(s.y) - bfb, float(hf[1]) * 2.0 + 0.6), rb, Color(wc2[0], wc2[1], wc2[2]))
		if building_hook.is_valid():
			building_hook.call(root, str(S.building))
		for pr0 in S.get("props", []):                       # overnight 7: a code-built building's own props (the olive press's mill)
			if pr0.has("prop"):
				var o0 := Vector3(float(pr0.at[0]), float(pr0.at[1]), float(pr0.at[2]))
				var placed0 := PropKit.add(root, str(pr0.prop), o0, float(pr0.get("yaw", 0)), str(pr0.get("variant", "")))
				if placed0 and hill:                            # set on the ground where it stands
					var wp := root.to_global(o0)
					placed0.position.y = height(wp.x, wp.z) - root.global_position.y + float(pr0.at[1])
		return root
	var pad: float = float(S.get("pad", C.services.pad))   # a model with its own stone foot (the lime kiln) asks for a smaller pad, tucked under it
	var on_paving: bool = Towns.is_stall(str(s.kind)) or s.has("on_quay") and not S.has("pad_material")   # G9: a stall stands straight on the piazza's cobbles (KA9: and so does what stands on a quay)
	if not bool(S.get("own_base", false)) and not on_paving:   # F4: a kit building stands on its own stone base
		var pm := str(S.get("pad_material", C.services.get("pad_material", "stone")))
		mb.box(pm, root.position + Vector3(0, -0.4, 0), Vector3(pad * 2.0, 0.86, pad * 2.0), rb, stone if pm == "stone" else Color.WHITE)   # G9: cobbled, not a white box
	if s.has("base_low") or (bool(S.get("terrace", false)) and float(s.get("y", 0.0)) - float(s.get("low", s.get("y", 0.0))) > 1.0):   # G7: the terrace under a church on a slope; follow-on A: under any building on a slope
		var tl := float(s.get("base_low", s.get("low", 0.0))) - 0.8
		var tt := float(s.y) - 0.08
		var th := int(s.get("turn", 0)) % 2 if is_nan(yaw) else 0
		var tz := Vector3(float(S.get("half", [pad, pad])[th]) * 2.0 + float(S.get("base_margin", 1.2)), tt - tl, float(S.get("half", [pad, pad])[1 - th]) * 2.0 + float(S.get("base_margin", 1.2)))
		if s.has("dir") and bool(S.get("own_base", false)):   # CT2: under a trade post, which looks at its dock: turned with it (it lay square to the map, a bare grey slab), of rough stone and paved
			var tb := Basis(Vector3.UP, atan2((s.dir as Vector2).x, (s.dir as Vector2).y)) if is_nan(yaw) else rb
			mb.box("rubble", Vector3(root.position.x, (tl + tt) * 0.5, root.position.z), tz, tb, Color.WHITE)
			mb.box("cobble", Vector3(root.position.x, tt, root.position.z), Vector3(tz.x - 0.1, 0.1, tz.z - 0.1), tb, Color.WHITE)
		else:
			mb.box("rubble" if s.has("base_low") else "stone", Vector3(root.position.x, (tl + tt) * 0.5, root.position.z), tz, rb, Color.WHITE if s.has("base_low") else stone)
	if s.has("over_water"):                                # X4: a stone footing from the sea bed up to the floor
		var hw: Array = S.get("half", [pad, pad])
		if int(s.get("turn", 0)) % 2 == 1 and is_nan(yaw):
			hw = [hw[1], hw[0]]
		var fb := float(s.over_water.bed) - 0.6
		var ft := float(s.y) - 0.04
		var wc: Array = WaterBuild.cfg.get("footing_colour", [0.6, 0.56, 0.5])
		mb.box("stone", Vector3(root.position.x, (fb + ft) * 0.5, root.position.z), Vector3(float(hw[0]) * 2.0 + 0.8, ft - fb, float(hw[1]) * 2.0 + 0.8), rb, Color(wc[0], wc[1], wc[2]))
	if s.has("dir") and bool(S.get("own_base", false)):    # G3: turned to face where it was told to (the osteria faces its well)
		root.rotation.y = atan2((s.dir as Vector2).x, (s.dir as Vector2).y)
	if not is_nan(yaw):                                     # R8: door to the lane, plus any quarter turns by hand
		root.rotation.y = yaw
	elif int(s.get("turn", 0)) != 0 and not S.has("sit"):   # issue 14: turned by the player when placed
		root.rotation.y += int(s.turn) * PI * 0.5
	elif bool(S.get("face_downhill", false)) and hill:      # the lime kiln: its stoking mouth on the downhill side (a quarter turn at a time), unless the player turned it
		root.rotation.y += snappedf(float(Sit.place(s.at, {"half": [1.5, 1.5]}, height).yaw), PI * 0.5)
	if Towns.is_stall(str(s.kind)) and hill:   # K5: level on sloping paving, with longer legs
		var LG: Dictionary = C.services.stall_legs
		var lg := Sit.legs(s.at, LG.feet, height)
		root.position.y = float(lg.y)
		for li in (LG.feet as Array).size():
			var gap := float(lg.gaps[li])
			if gap > float(LG.least):
				mb.box("stone", Vector3(s.at.x + float(LG.feet[li][0]), float(lg.y) - (gap + float(LG.into)) * 0.5 + 0.02, s.at.y + float(LG.feet[li][1])), Vector3(float(LG.thick), gap + float(LG.into) + 0.04, float(LG.thick)), Basis.IDENTITY, Color(LG.colour[0], LG.colour[1], LG.colour[2]))
	if S.has("sit") and hill:                              # K5: a model with a deep base of its own, set into the slope and facing downhill
		var sit := Sit.place(s.at, S.sit, height)
		root.position.y = float(sit.y)
		root.rotation.y = float(sit.yaw)
	for pr in S.props:
		if pr.has("only_outpost") and str(s.get("outpost", {}).get("kind", "")) != str(pr.only_outpost):   # K5: the day's stone or logs, by the camp's kind
			continue
		if pr.has("hut"):                                   # a plain stone store with a tiled roof (A2 stand-in): [wide, wall height, deep, roof rise]
			var hz: Array = pr.hut
			var hw := float(hz[0]) * 0.5
			var hd := float(hz[2]) * 0.5
			var wh := float(hz[1])
			var rr := float(hz[3])
			var o := root.position
			var wall := Color(0.80, 0.74, 0.64)
			var hut_tiles := RoofTiles.pale_of(Color(0.78, 0.42, 0.27))   # RC1
			var bc := building_colours(s)                        # M2: of its own stone, under slate or tiles
			if not bc.is_empty():
				wall = wall * (bc._tint as Color)
				if bc.has("_slate"):
					hut_tiles = Origins.colour("slate") * 1.3
			mb.box("stone", o + Vector3(0, wh * 0.5, 0), Vector3(hw * 2.0, wh, hd * 2.0), rb, wall)
			mb.box("stone", o + rb * Vector3(0, 0.95, hd + 0.03), Vector3(1.2, 1.9, 0.08), rb, Color(0.20, 0.14, 0.10))
			for sx in [-1.0, 1.0]:                             # gable ends
				mb.tri("stone", o + rb * Vector3(sx * hw, wh, -hd), o + rb * Vector3(sx * hw, wh, hd), o + rb * Vector3(sx * hw, wh + rr, 0), rb * Vector3(sx, 0, 0), wall)
			var ov := 0.25
			for sz2 in [-1.0, 1.0]:                            # two roof slopes, ridge along x
				var nrm := rb * Vector3(0, hd, sz2 * rr).normalized()
				var e0 := o + rb * Vector3(-hw - ov, wh - rr * ov / hd, sz2 * (hd + ov))
				var e1 := o + rb * Vector3(hw + ov, wh - rr * ov / hd, sz2 * (hd + ov))
				var r0 := o + rb * Vector3(-hw - ov, wh + rr, 0)
				var r1 := o + rb * Vector3(hw + ov, wh + rr, 0)
				mb.quad("hut_roof", e0, e1, r1, r0, nrm, hut_tiles)
			continue
		if pr.has("pillar"):
			var sz: Array = pr.pillar
			mb.box("stone", root.position + Vector3(0, float(sz[1]) * 0.5, 0), Vector3(sz[0], sz[1], sz[2]), rb, stone)
			continue
		var off := Vector3(pr.at[0], pr.at[1], pr.at[2])
		if pr.has("kit"):
			var lk := PlaceRules.look_of(s)                       # SHR1: the look he picked for it
			var part := Kit.add(root, str(lk.get("kit", pr.kit)), str(lk.get("node", pr.node)), Transform3D(Basis(Vector3.UP, deg_to_rad(float(pr.get("yaw", 0)))), off), _service_km())
			if part != null and part.layers == 1:
				SunReach.twin(part)                              # V4: one piece for its shadow, once he is high up
		else:
			var variant: String = pr.get("variant", "")
			var stock := 0
			for st in trade.get("stalls", []):
				if int(st.service) == si and str(pr.get("good", st.good)) == str(st.good) and not (st.has("twin") and not pr.has("good") and str(st.good) == Gardens.good()):      # (VEG1: a prop of the stall's second good looks at that one; the others not at the vegetables)
					stock = int(st.stock)
			if stock < int(pr.get("from_stock", 0)):       # G1: a tray that is only on the table when there is that much to sell
				continue
			if pr.has("variant_by_stock"):                 # empty, half or full by the fish it holds (v1.59)
				variant = pr.variant_by_stock[clampi(0 if stock <= 0 else (1 if stock < 8 else 2), 0, (pr.variant_by_stock as Array).size() - 1)]
				if flag("--fullstalls"):                       # for pictures: every stall shown full
					variant = pr.variant_by_stock[(pr.variant_by_stock as Array).size() - 1]
			var pcols := building_colours(s)
			if bool(pr.get("clay", false)):     # M3: the pots are the colour of the town's clay
				pcols = pcols.duplicate()
				pcols["Terracotta"] = clay_colour(owner_town(s.at))
			var pname: String = str(pr.prop)
			if pr.has("variant_by_level"):                  # Z2/Z3: the boatyard's look by its level
				var vbl: Array = pr.variant_by_level
				variant = str(vbl[clampi(int(s.get("level", 2 if flag("--boatyard2") else 1)) - 1, 0, vbl.size() - 1)])
			if pr.has("prop_by_level"):                     # the lighthouse: 12 m, then 19.4 m after its free upgrade
				var pbl: Array = pr.prop_by_level
				pname = str(pbl[clampi(int(s.get("level", 1)) - 1, 0, pbl.size() - 1)])
			PropKit.add(root, pname, off, float(pr.get("yaw", 0)), variant, pcols, float(pr.get("scale", 1.0)))
	return root


## What shows a plot's use from the lane (v1.29): a striped awning over each shop front and a
## hanging sign; a sign board over a workshop arch.
func _draw_dressing() -> void:
	var mb := MeshBuilder.new()
	if show_houses:
		var P: Dictionary = plots.cfg.palette
		var cream := Color(0.93, 0.90, 0.82)
		for h in plots.houses:
			if h.use == "home" or not house_nodes.has(h.key) or not (house_nodes[h.key] as Node).has_meta("info"):
				continue
			var info: Dictionary = house_nodes[h.key].get_meta("info")
			if (info.walls as Array).is_empty():
				continue
			var w := _wall(h, 0)
			var out: Vector2 = w.out
			var dir: Vector2 = w.dir
			var out3 := Vector3(out.x, 0, out.y)
			var dir3 := Vector3(dir.x, 0, dir.y)
			var basis := Basis(dir3, Vector3.UP, out3)
			var fy: float = h.get("floor_y", 0.0)
			var sc: Array = P.shutters[h.shutter]
			var stripe := Color(sc[0], sc[1], sc[2]).lerp(Color(0.75, 0.2, 0.15), 0.35 if int(h.seed) % 3 == 0 else 0.0)
			var first := true
			_dbg.append("%s %.0f,%.1f,%.0f,%.0f" % [h.use, h.m.x, fy + 2.0, h.m.y, rad_to_deg(atan2(out.x, out.y))])
			var sign := func(at2: Vector2, edge: Color, up := 3.25) -> void:
				var sp := _v3(at2 + out * 0.42, fy + up)
				mb.box("stone", sp + out3 * -0.2 + Vector3(0, 0.26, 0), Vector3(0.03, 0.03, 0.7), basis, Color(0.1, 0.1, 0.1))
				mb.box("wood", sp, Vector3(0.05, 0.42, 0.6), basis, edge.darkened(0.25))
				mb.box("wood", sp, Vector3(0.07, 0.3, 0.46), basis, cream)
			var fronts: Array = info.walls[0].bays
			if fronts.any(func(b): return b.has("lost")) and not fronts.any(func(b): return b.ground in ["shop", "boat"]):
				for bay in fronts:                            # KA6: no wide door, for want of ground under it: the trade hangs out its sign beside the house door
					if bay.ground in ["door", "archdoor"]:
						var side := 1.0 if int(bay.i) + 1 < fronts.size() else -1.0
						for lamp in (info.walls[0].node as Node).get_children():      # on the side where no lamp hangs, low enough to clear a balcony
							if lamp is MeshInstance3D and (lamp as MeshInstance3D).mesh == Kit.mesh("walllamp", "Lamp"):
								side = -signf((lamp as Node3D).position.x - float(bay.u))
						sign.call((w.p as Vector2) + dir * (float(bay.u) + side * (float(bay.w) * 0.5 - 0.08)), stripe, float(DoorSteps.cfg.wide.sign_up))
						break
			for bay in fronts:
				var at: Vector2 = (w.p as Vector2) + dir * float(bay.u)
				if bay.ground == "shop":
					var bw: float = float(bay.w) - 0.3
					var n := 7
					for k in n:
						var u0 := -bw * 0.5 + bw * k / n
						var u1 := -bw * 0.5 + bw * (k + 1) / n
						var c := stripe if k % 2 == 0 else cream
						var a0 := _v3(at + dir * u0 + out * 0.08, fy + 2.82)
						var a1 := _v3(at + dir * u1 + out * 0.08, fy + 2.82)
						var b0 := _v3(at + dir * u0 + out * 1.0, fy + 2.42)
						var b1 := _v3(at + dir * u1 + out * 1.0, fy + 2.42)
						mb.quad("cloth", a0, a1, b1, b0, (out3 * 0.4 + Vector3.UP).normalized(), c)
						mb.quad("cloth", b0, b1, b1 + Vector3(0, -0.2, 0), b0 + Vector3(0, -0.2, 0), out3, c.darkened(0.08))
					if first:                                 # one hanging sign per shop, by its first shop bay
						sign.call(at + dir * (float(bay.w) * 0.5), stripe)
						first = false
				elif bay.ground == "boat" and h.use == "workshop":
					mb.box("wood", _v3(at + out * 0.1, fy + 2.9), Vector3(1.5, 0.34, 0.05), basis, Color(0.30, 0.24, 0.18))
					mb.box("wood", _v3(at + out * 0.115, fy + 2.9), Vector3(1.36, 0.22, 0.05), basis, cream.darkened(0.12))
	dress_mi.mesh = mb.commit(mats)


## While the town grows (v1.34): the plots nobody has built on yet, as pale outlines.
func _draw_empty() -> void:
	var mb := MeshBuilder.new()
	var plain := Color(1.0, 0.97, 0.88, 0.55)
	Play.ready()
	var yes: Array = Play.cfg.approve.colour
	var zd := zd_on()
	for h in _empty:
		if zd and (h.has("zone") or (h.has("of_pid") and str(h.of_pid).begins_with("zone:"))) and not Play.is_approved(h):
			continue                                            # plot drawing: a planned house is drawn with its zone
		var q: Array = h.poly
		var cc: Vector2 = h.c
		var col := plain
		var own: Dictionary = _usable[int(h.owner)] if h.kind == "annex" and h.has("owner") and int(h.owner) < _usable.size() else h
		if Play.is_approved(own):                        # approved, waiting for a family: filled
			col = Color(yes[0], yes[1], yes[2], 0.95)
			for k in range(1, q.size() - 1):
				mb.tri("preview", _g3(q[0], 0.08), _g3(q[k], 0.08), _g3(q[k + 1], 0.08), Vector3.UP, Color(yes[0], yes[1], yes[2], float(yes[3])))
		for k in q.size():
			var a: Vector2 = (q[k] as Vector2) + (cc - q[k]).normalized() * 0.25
			var b: Vector2 = (q[(k + 1) % q.size()] as Vector2) + (cc - q[(k + 1) % q.size()]).normalized() * 0.25
			_ground_line(mb, a, b, 0.07, 0.1, col)
	empty_mi.mesh = mb.commit({"preview": preview_mat})
	empty_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	empty_mi.visible = show_houses or view == "boxes"
	_draw_edit()                                              # plan G1: the picked plots follow
	_draw_water()                                           # W1: the marking follows the plan


## Log piles and stone stacks by the doors of woodcutters and quarry families (A1).
func _draw_trade_props() -> void:
	if trade_props == null:
		trade_props = Node3D.new()
		trade_props.name = "TradeProps"
		add_child(trade_props)
	for c in trade_props.get_children():
		c.queue_free()
	trade_props.visible = show_houses and view != "boxes"
	presses().draw(trade_props)                               # O2
	var P: Dictionary = Trades.cfg.get("props", {})
	for h in plots.houses:
		var use := str(h.get("use", "home"))
		if h.kind == "annex" or not P.has(use):
			continue
		var along: Vector2 = ((h.b as Vector2) - (h.a as Vector2)).normalized()
		var outv := Vector2(-along.y, along.x)
		if outv.dot((h.m as Vector2) - (h.a as Vector2)) > 0.0:
			outv = -outv                                        # away from the house, towards the lane
		var p: Vector2 = (h.a as Vector2) + along * float(P[use].along) + outv * float(P[use].out)
		var low := INF
		if door_steps.on_steps(p, 0.3):                        # X1X2 (25 Dec 2026): his goods stand at the other end of the wall where the steps to a door are
			var q: Vector2 = (h.b as Vector2) - along * float(P[use].along) + outv * float(P[use].out)
			if not door_steps.on_steps(q, 0.3) and not _before_a_door(h, q):
				p = q
			else:                                              # KA6: with a wide door's step at one end and the house door at the other: in front of the step
				var o := p + outv * float(DoorSteps.cfg.wide.goods_out)
				if not door_steps.on_steps(o, 0.3):
					p = o
					low = door_ground(o)
		var y := minf(float(h.get("floor_y", 0.0)), low) if hill else 0.0
		if bool(P[use].get("face", false)):                    # G3: a piece made to stand flat against the wall, looking out (the cellar door)
			PropKit.add(trade_props, str(P[use].prop), Vector3(p.x, y, p.y), rad_to_deg(atan2(outv.x, outv.y)))
			continue
		PropKit.add(trade_props, str(P[use].prop), Vector3(p.x, y, p.y), rad_to_deg(atan2(along.x, along.y)) + 90.0)


## KA6: is this spot right in front of the house's own door?
func _before_a_door(h: Dictionary, p: Vector2) -> bool:
	if not house_nodes.has(h.key) or not (house_nodes[h.key] as Node).has_meta("info"):
		return false
	var w := _wall(h, 0)
	var u := (p - (w.p as Vector2)).dot(w.dir)
	return (house_nodes[h.key].get_meta("info").walls[0].bays as Array).any(func(b): return b.ground in ["door", "archdoor"] and absf(float(b.u) - u) < 1.0)


## How high the walls are that the scaffolding goes round. A cottage is a fixed model of one to three low storeys, whatever its level: by its level it got four floors, far over its roof.
func _works_top(h: Dictionary) -> float:
	if h.has("cottage"):
		return float(Cottages.cfg.models[str(h.cottage)].floors[clampi(int(h.get("level", 1)), 1, 2) - 1]) * float(Cottages.cfg.storey_m)
	return float(h.floors) * float(BuildingWorks.cfg.storey_m)


## U1: scaffolding round each house being made bigger, on its walls open to the air (not a wall it shares).
func _draw_works() -> void:
	var sig := str(BuildingWorks.version) + "/" + str(BuildingWorks.list.keys()) + "/" + str(show_houses)
	if not BuildingWorks.list.is_empty():                       # and the houses as they stand: right after a load they do not have their floors yet
		for h in plots.houses:
			if str(h.get("kind", "")) != "annex" and BuildingWorks.has(house_id(h)):
				sig += "/%d" % hash([h.poly, h.get("faces", []), h.floors, h.get("floor_y", 0.0)])
	if sig == _works_sig:
		return
	_works_sig = sig
	var me := pace.begin("works")
	var t0 := Time.get_ticks_usec()
	var old := works_node
	if BuildingWorks.list.is_empty() or not show_houses:
		works_node = null
		if old != null:
			old.queue_free()
		return
	var node := Node3D.new()                                  # (put up beside the old one, unseen, a few houses in each picture)
	node.name = "BuildingWorks"
	node.visible = false
	add_child(node)
	var W: Dictionary = BuildingWorks.cfg
	var bay := float(W.bay_m)
	for h in plots.houses:
		if str(h.get("kind", "")) == "annex" or not BuildingWorks.has(house_id(h)):
			continue
		if pace.over() and await pace.gone("works", me):
			node.queue_free()
			_works_sig = ""
			return
		var poly: Array = h.poly
		var faces: Array = h.get("faces", [])
		var y0 := float(h.get("floor_y", height((h.m as Vector2).x, (h.m as Vector2).y)))
		var top := _works_top(h)
		var c: Vector2 = h.c
		for e in poly.size():
			if e < faces.size() and str(faces[e]) == "party":
				continue                                          # a wall shared with the neighbour: no scaffolding there
			var a: Vector2 = poly[e]
			var b: Vector2 = poly[(e + 1) % poly.size()]
			var len := a.distance_to(b)
			if len < bay * 0.8:
				continue
			var d := (b - a).normalized()
			var out := Vector2(-d.y, d.x)
			if out.dot((a + b) * 0.5 - c) < 0.0:
				out = -out
			var bays := maxi(1, int(floor(len / bay)))
			var start := a + d * (len - bays * bay) * 0.5 + out * float(W.off_m)
			var lift := 0.0
			while lift < top - 0.5:
				for k in bays:
					PropKit.add(node, "site_scaffold", Vector3(start.x + d.x * bay * k, y0 + lift, start.y + d.y * bay * k), rad_to_deg(atan2(-d.y, d.x)), "Bay")
				PropKit.add(node, "site_scaffold", Vector3(start.x + d.x * bay * (bays - 1), y0 + lift, start.y + d.y * bay * (bays - 1)), rad_to_deg(atan2(-d.y, d.x)), "End")
				lift += float(W.lift_m)
	if old != null:
		old.queue_free()
	works_node = node
	node.visible = true
	works_ms = int((Time.get_ticks_usec() - t0) / 1000)


## Things in the yards (v1.32). yard_life.gd decides what stands where; here it is given a
## height and drawn. Walls that look onto a lane or a neighbour get nothing.
func _draw_life() -> void:
	var me := pace.begin("life")
	life_mi.mesh = null
	life_count = 0
	var of_isle := {}                                         # V3: island -> its things
	for isle in marks.by:
		of_isle[isle] = []
	if show_houses:
		var stretches := []
		for h in plots.houses:
			if pace.over() and await pace.gone("life", me):
				return
			if h.has("cottage"):                                  # v1.217: its yard has its own things
				continue
			for i in (h.faces as Array).size():
				if h.faces[i] == "lane" or h.faces[i] == "party":
					continue
				var w := _wall(h, i)
				if str(h.get("use", "home")) == PressYard.USE and presses().beside(h, w):   # O2: the mill has this wall
					continue
				if float(w.len) < 2.0:
					continue
				stretches.append({"p": w.p, "dir": w.dir, "out": w.out, "len": w.len, "use": h.get("use", "home"), "seed": int(h.seed) * 7 + i})
		var level_ok := Callable()
		if hill:
			level_ok = func(p: Vector2) -> bool: return cut_at(p) and not gaps().covers(p)      # (N14, N15: a filled gap has its own things)
		var _fn := FreezeLog.now()
		var lost := [false]                                       # FPS2
		var things: Array = await YardLife.plan(plots, stretches, level_ok, func() -> bool:
			lost[0] = lost[0] or pace.over() and await pace.gone("life", me)
			return lost[0])
		if lost[0]:
			return
		_fn = FreezeLog.fine("  yard things planned", _fn)
		life_count = things.size()
		for t in things:
			var isle := isle_at(t.at)
			if of_isle.has(isle):
				of_isle[isle].append(t)
	for isle in of_isle:
		if pace.over() and await pace.gone("life", me):
			return
		var M: Dictionary = marks.by[isle]                       # (what is planned is asked itself: which of two equally good spots gets the well can hang on another island's yards)
		var key := hash([of_isle[isle], M.places, _f2_sig.land, (_uphill_of.get(isle, {}) as Dictionary).get("yards", [])])
		if marks.same("life", isle, key):
			continue
		var mb := MeshBuilder.new()
		var into := Node3D.new()
		var rng := RandomNumberGenerator.new()
		var y_at := func(p: Vector2) -> float:
			if not hill:
				return 0.03
			if cut_at(p):                                     # a back yard: its floor is the nearest house's floor
				var best := 1e9
				var fy := 0.0
				for yd in yards:
					var m: Vector2 = ((yd.poly[0] as Vector2) + yd.poly[2]) * 0.5
					if m.distance_to(p) < best:
						best = m.distance_to(p)
						fy = yd.y
				return fy + 0.02
			return _ground_y(p) + 0.03
		for t in of_isle[isle]:
			if pace.over() and await pace.gone("life", me):
				into.free()
				return
			rng.seed = int(t.seed)
			var at: Vector2 = t.at
			var dir: Vector2 = t.dir
			var out: Vector2 = t.out
			var y: float = y_at.call(at + out * 0.5)
			var dir3 := Vector3(dir.x, 0, dir.y)
			var out3 := Vector3(out.x, 0, out.y)
			if t.kind == "pots":
				var half: float = float(t.along) * 0.5 - 0.2
				Props.pot_row(mb, rng, _v3(at - dir * half + out * 0.3, y), _v3(at + dir * half + out * 0.3, y), rng.randi_range(3, 6), out3)
			elif t.kind == "jar":
				Props.jar(mb, _v3(at + out * 0.5, y), rng.randf_range(0.8, 1.05))
				if rng.randf() < 0.5:
					Props.pot(mb, rng, _v3(at + out * 0.4 + dir * 0.6, y), rng.randf_range(0.7, 1.2))
			elif t.kind == "washing":
				var hgt: float = YardLife.cfg.washing.height
				var to: Vector2 = t.to
				Props.washing_line(mb, rng, _v3(at + out * 0.05, y + hgt), _v3(to, y + hgt))
				if t.pole:
					mb.box("wood", _v3(to, y + hgt * 0.5 + 0.1), Vector3(0.09, hgt + 0.2, 0.09), Basis.IDENTITY, Color(0.36, 0.29, 0.22))
			else:
				var size := PropKit.size(t.prop, t.variant)
				var deep := size.x if absf(float(t.turn)) > 45.0 else size.z
				var c := at if t.kind == "well" else at + out * (0.15 + deep * 0.5)
				if YardLife.cfg.things.get(t.kind, {}).get("pivot", "") == "wall":      # plant groups (v1.46): made to stand against a wall, facing out
					HousePlants._put(into, "yard", t.prop, t.variant, _v3(at + out * 0.04, y), HousePlants.colours(int(t.seed)), rad_to_deg(atan2(out.x, out.y)))
				elif String(t.prop).begins_with("pot_") or String(t.prop).begins_with("urn_") or String(t.prop).begins_with("bowl_"):
					HousePlants._put(into, "yard", t.prop, t.variant, _v3(c, y), HousePlants.colours(int(t.seed)), rng.randf() * 360.0)
				else:
					PropKit.add(into, t.prop, _v3(c, y), rad_to_deg(atan2(-dir.y, dir.x)) + float(t.turn), t.variant)
			_dbg.append("%s %.0f,%.1f,%.0f,%.0f" % [t.kind, at.x, y + 1.0, at.y, rad_to_deg(atan2(out.x, out.y))])
		var mi := MeshInstance3D.new()
		mi.mesh = mb.commit(mats)
		TownMarks.hang(life_mi, isle, mi)
		TownMarks.hang(life_props, isle, into)
		marks.done("life", isle, key)
	marks.sweep("life", life_mi)
	marks.sweep("life", life_props)


const CottageKit := preload("res://scripts/cottage_kit.gd")   # MOCK-UP
var _houses_aside := {}                          # tool stops: key -> [the house, what it was built from]: the houses while the boxes are shown. To take 80 of them away and build them again was a stop at every press


func _sync_houses() -> void:
	var me := pace.begin("houses")
	var want := {}
	var words := PackedStringArray()                           # FPS2: a few houses in each picture; they get their words all in the same moment, at the end
	var all: Array = plots.houses
	for h in all:
		if pace.over() and await pace.gone("houses", me):
			return
		if h.has("cottage"):                                    # v1.217: a fixed model: only its level changes it
			words.append("%s l%d y%.2f k%s" % [str(h.pid), clampi(int(h.get("level", 1)), 1, 2), float(h.cot_y), str(CottageKit.on)])
			continue
		var key: String = h.get_or_add("plain_key", h.key)    # (tool stops: the same houses drawn a second time: the label begins anew, or all of them would be built again)
		if hill:
			key = "%s@%.2f%s%s%s" % [key, h.floor_y, h.door_at, str(h.buried), str(h.doors)]
			key += " %s" % str(h.use)                          # A2 (v1.341): whole words here and below: by its first letter, woodcutter to
		key += " w:%s" % str(h.wealth)                       # winemaker looked like no change, and the house kept its old colour
		key += "f%d" % int(h.get("floors", 1))                 # U1: drawn again when it grows a storey
		var hang := no_wide_door(h)                              # KA6: drawn again when the ground under its wide door has become another
		if not hang.is_empty():
			key += " g%s" % str(hang)
		if look_stone(h) != "" and _on_a_base(h):                # D7: drawn again when so much of its base comes to show that its foot goes
			key += "B"
		key += " t:%s" % str(h.use)
		if Origins.on:                                    # M2: rebuilt when its stone or roof shows differently
			key += " m:%s %s%s" % [look_stone(h), house_roof(h), " b" if house_bare(h) else ""]
		var ps := pot_slots(h.m)                              # V2: rebuilt when its pots change colour
		if not ps.is_empty():
			key += "p" + (ps.Terracotta as Color).to_html(false)
		words.append(key)
	for i in all.size():
		all[i].key = words[i]
		want[words[i]] = all[i]
	if hill and show_houses and _bases_sig != _bases_key():          # H2
		_draw_bases()
	if not show_houses and pace.over() and await pace.gone("houses", me):
		return
	if show_houses and not _houses_aside.is_empty():                  # tool stops: back from the boxes: the houses that are as they were stand again at once
		for key in _houses_aside:
			if house_nodes.has(key):
				(_houses_aside[key][0] as Node).queue_free()
				continue
			house_nodes[key] = _houses_aside[key][0]
			(house_nodes[key] as Node3D).visible = true
			if _houses_aside[key][1] != null:
				house_drawn[key] = _houses_aside[key][1]
			if want.has(key):
				if not want[key].has("cottage"):
					window_facts(want[key], key)
				_house_stage(want[key], key)
		_houses_aside = {}
	var fresh := {}                                            # key -> [the house, its spec, avoid]: built unseen, a few in each picture; what stood there stands until all are ready
	for key in want if show_houses else {}:
		if house_nodes.has(key):
			continue
		if not fresh.is_empty() and pace.over() and await pace.gone("houses", me):
			for k in fresh:
				(fresh[k][0] as Node).queue_free()
				if fresh[k][3] == null:                        # (as it was: the shades are given out in this order again)
					(want[k] as Dictionary).erase("shade")
				else:
					want[k]["shade"] = fresh[k][3]
			return
		var h: Dictionary = want[key]
		var shade = h.get("shade")
		if h.has("cottage"):
			fresh[key] = [_cottage_node(h), {}, -1, shade]
		else:
			var avoid := _neighbour_shade(h, key, want)
			var spec := house_spec(h, key, avoid)
			var kept := spec.duplicate(true)
			fresh[key] = [build_house.call(spec), kept, avoid, shade]
		(fresh[key][0] as Node3D).visible = false
	for key in house_nodes.keys():
		if not want.has(key) or not show_houses:
			if want.has(key) and not Pace.old and not _houses_aside.has(key):      # (only the boxes are shown: it waits unseen)
				_houses_aside[key] = [house_nodes[key], house_drawn.get(key)]
				(house_nodes[key] as Node3D).visible = false
			else:
				house_nodes[key].queue_free()
			house_nodes.erase(key)
			house_drawn.erase(key)
	_drop_sites()
	if not show_houses:
		return
	for key in fresh:
		var h: Dictionary = want[key]
		house_nodes[key] = fresh[key][0]
		(fresh[key][0] as Node3D).visible = true
		if not h.has("cottage"):
			house_drawn[key] = {"spec": fresh[key][1], "avoid": fresh[key][2]}   # A5: what this house was built from
			window_facts(h, key)
		_house_stage(h, key)
	_stage_new = false
	_stood = {}                                                # O4 (pad_fronts)
	for h in plots.houses:
		if house_nodes.has(h.key):
			_stood[_uphill_id(h)] = hash([h.poly, h.floor_y])


## V11 (26 Dec 2026): tell a house's windows who lives behind them: the room, the lamps' hours, or nobody (then they stay dark). Costs nothing when
## it is as it was.
func window_facts(h: Dictionary, key: String) -> void:
	var own: Dictionary = plots.houses[h.owner] if str(h.get("kind", "")) == "annex" and h.has("owner") else h
	var n := (fam_by_house.get(house_id(own), []) as Array).size()
	WindowRooms.dress(house_nodes[key], {"seed": int(h.seed), "use": str(h.get("use", "home")), "wealth": str(h.get("wealth", "middle")), "families": maxi(1, n), "lived": n > 0})


func window_facts_all() -> void:
	for h in plots.houses:
		if house_nodes.has(h.key) and not h.has("cottage"):
			window_facts(h, h.key)


## A3 (v1.342): the scaffold of a house that is gone goes with it (before, it stood on by itself until its time was up).
func _drop_sites() -> void:
	if sites.is_empty():
		return
	var ids := {}
	for h in plots.houses:
		ids[house_id(h)] = true
	for i in range(sites.size() - 1, -1, -1):
		if not ids.has(sites[i].id):
			(sites[i].root as Node).queue_free()
			sites.remove_at(i)


## V1: the shade the nearest neighbour of the same trade shows, for this house not to take as well (-1 = there is none).
func _neighbour_shade(h: Dictionary, key: String, want: Dictionary) -> int:
	var avoid := -1
	var near_d := float(Trades.cfg.colours.neighbour_m)
	for k in want:
		var o: Dictionary = want[k]
		if k != key and o.get("use", "") == h.use and o.has("shade") and (o.m as Vector2).distance_to(h.m) < near_d:
			near_d = (o.m as Vector2).distance_to(h.m)
			avoid = int(o.shade)
	return avoid


## What a house is built from: its shape, height, walls, doors and colours as they should be now (the spec for facade.gd). `avoid`: the shade
## its neighbour of the same trade has. In one place, so that the picture check (--redrawcheck) can compare it with how the house was drawn.
func house_spec(h: Dictionary, key: String, avoid := -1) -> Dictionary:
	var P: Dictionary = plots.cfg.palette
	var col := func(c: Array) -> Color:
		return Color(c[0], c[1], c[2])
	var spec := {
		"name": "P" + key, "pos": _v3(h.m), "rot": rad_to_deg(h.yaw), "footprint": h.local, "terrace": true, "eaves": h.eaves,
		"floors": h.floors, "wealth": h.wealth, "seed": h.seed,
		"tint": col.call(P.tints[h.tint]), "trim": col.call(P.trims[h.trim]), "shutter": col.call(P.shutters[h.shutter]),
		"faces": h.faces, "walls": h.walls, "shop": h.use == "shop", "pot_slots": pot_slots(h.m),
	}
	var look := Palette.look(int(h.tint), int(P.tints.size()), int(h.seed))   # the active palette (v1.37)
	for k in look:
		spec[k] = look[k]
	# trade colours (v1.59): the function sets the wall colour
	var tc := Trades.colour(h.use, int(h.seed), avoid)
	h["shade"] = int(tc.get("shade", -1))
	if tc.has("tint"):
		spec["tint"] = tc.tint
		if house_bare(h) and str(h.use) != "home":
			spec["shutter"] = (tc.tint as Color).darkened(0.12)   # V1: a bare stone house shows its trade on its shutters
	var ls := look_stone(h)                              # M2: its own stone, and slate if the town had it
	if ls != "":
		spec["stone_tint"] = Origins.tint(ls, float(Origins.cfg.looks.trim_mix))
		var wt := Origins.tint(ls, float(Origins.cfg.looks.get("wall_mix", 0.0)))   # the plaster leans a little to the local stone
		spec["tint"] = (spec.tint as Color) * wt
		if spec.has("ground_tint"):
			spec["ground_tint"] = (spec.ground_tint as Color) * wt
		if house_roof(h) == "slate" and mats.has("roof_slate"):
			spec["mat_roof"] = "roof_slate"
		if house_bare(h):                                 # M4: level 1 is rough stone, no plaster
			spec["bare_tint"] = Look.level1_tint(ls, Origins.tint(ls, 1.0) * float(Lime.cfg.bare_shade))   # H1: the wall's own colour, apart from the quarry's stone
			Look.level1_spec(spec, _base_most(h) if hill else 0.0)
		else:                                                # D7: painted walls on the same stone, with no grey band between
			spec["foot_stone"] = ls
			if _on_a_base(h):
				spec["plinth"] = false
	if Uses.cfg.uses[h.use].ground == "workshop":
		var ww: Dictionary = (h.walls as Dictionary).duplicate(true)
		var w0: Dictionary = ww.get(0, {})
		w0["workshop"] = true
		ww[0] = w0
		spec.walls = ww
	if hill:
		spec.pos = _v3(h.m, h.floor_y)
		spec["base_y"] = h.floor_y
		var walls: Dictionary = (spec.walls as Dictionary).duplicate(true)
		for wi in (h.local as Array).size():                 # no pots standing on ground that is not there
			var wd: Dictionary = walls.get(wi, {})
			wd["ground_pots"] = false
			walls[wi] = wd
		var hang := no_wide_door(h)
		if not hang.is_empty():
			walls[0]["hang"] = hang
		if h.door_at != "":
			walls[0]["door_at"] = h.door_at
		for wi in h.buried:
			walls[wi]["bury"] = h.buried[wi]
		for wi in h.doors:
			if h.doors[wi] == "none":
				walls[wi]["door"] = false
			elif "@" in (h.doors[wi] as String):            # "u<metres along>@<floor>": a door on an upper floor (v1.43)
				var dv: String = h.doors[wi]
				walls[wi]["door_u"] = float(dv.get_slice("@", 0).substr(1))
				walls[wi]["door_floor"] = int(dv.get_slice("@", 1))
				walls[wi]["door"] = true
			elif not (walls[wi].has("door") and walls[wi].door == false):
				walls[wi]["door_at"] = h.doors[wi]
		spec.walls = walls
	return spec


## KA6: the ground before a door in a house's front: the piazza's where the house stands at one, even when a higher lane passes close by; else as
## for every door (_pave_y).
func door_ground(p: Vector2) -> float:
	var ap := apron_y(p)                                       # (KA7)
	if is_finite(ap):
		return ap
	for P in Levelling.pads:
		if not P.has("cut") and (P.at as Vector2).distance_squared_to(p) <= float(P.r) * float(P.r) and height(p.x, p.y) == float(P.y):
			var ns := plots.nearest_sample(p)
			var on_lane: bool = ns[0] >= 0 and ns[0] < lane_ys.size() and ns[2] < plots.half_w + 0.2
			return maxf(float(P.y), lane_ys[ns[0]][ns[1]]) if on_lane else float(P.y)
	return _pave_y(p)


## KA6: where along a house's front no wide door may stand: [[from, to], ...] in metres from the wall's start, where the ground lies more than one low
## step under the floor (door_steps.json low_up_to), or stands over it (wide.over). Only for trades that have a wide door.
var _hang_kept := {}                       # a house front's middle -> [how all stood, the answer]


func no_wide_door(h: Dictionary) -> Array:
	if not hill or str(Uses.cfg.uses[str(h.get("use", "home"))].get("ground", "")) == "":
		return []
	var sig := hash([h.m, h.floor_y, h.poly, _f2_sig.get("geo", ""), _f2_sig.get("lanes", ""), _f2_sig.get("places", "")])
	if _hang_kept.has(h.m) and _hang_kept[h.m][0] == sig and not _f2_sig.is_empty():
		return _hang_kept[h.m][1]
	DoorSteps.ready()
	var W: Dictionary = DoorSteps.cfg.wide
	var w := _wall(h, 0)
	var n := maxi(1, ceili(float(w.len) / float(W.every)))
	var each := float(w.len) / n
	var good := []
	for k in n + 1:
		var d: float = float(h.floor_y) - door_ground((w.p as Vector2) + (w.dir as Vector2) * k * each + (w.out as Vector2) * float(W.before))
		good.append(d <= float(DoorSteps.cfg.low_up_to) and d >= -float(W.over))
	var out := []
	for k in n:
		if good[k] and good[k + 1]:
			continue
		if not out.is_empty() and out[-1][1] == snappedf(k * each, 0.01):
			out[-1][1] = snappedf((k + 1) * each, 0.01)
		else:
			out.append([snappedf(k * each, 0.01), snappedf((k + 1) * each, 0.01)])
	_hang_kept[h.m] = [sig, out]
	return out


## A new family's house goes up in stages (C1): the finished one is hidden until then.
func _house_stage(h: Dictionary, key: String) -> void:
	if stages_on():
		var hid := house_id(h)
		var site = _site_for(hid)
		var under := BuildLive.home(hid) if site == null else {}   # O11 step 6: still going up when the game was saved
		if site == null and (_stage_new and not _built.has(hid) or not under.is_empty()):
			var hs := h
			if h.has("cottage"):                                  # v1.217: the site is the house's walls, not its whole yard
				var CM: Dictionary = Cottages.cfg.models[str(h.cottage)]
				hs = h.duplicate()
				hs["poly"] = Cottages.rect(h.cot_at, float(h.cot_yaw), CM.walls)
				hs["floors"] = int(CM.floors[0])
			site = _start_site(hs, key, float(under.get("t", 0.0)))
		if site != null:
			site.key = key
			(house_nodes[key] as Node3D).visible = false
	_built[house_id(h)] = true


## The model on its level yard: a rubble base that fills the low side, trodden earth on top, steps down.
func _cottage_node(h: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Cottage"
	var at: Vector2 = h.cot_at
	var yaw := float(h.cot_yaw)
	var CM: Dictionary = Cottages.cfg.models[str(h.cottage)]
	root.position = _v3(at, float(h.cot_y))
	root.rotation.y = yaw
	add_child(root)
	var model := PropKit.add(root, "cottage_%s_%d" % [str(h.cottage), clampi(int(h.get("level", 1)), 1, 2)], Vector3.ZERO)
	CottageKit.draw(self, h, root, model)                      # MOCK-UP
	var tight := bool(h.get("cot_tight", false))
	if tight:                                                  # no room for the loose things on a tight yard
		var loose := model.find_child("Props", true, false) as Node3D
		if loose != null:
			loose.visible = false
	if h.has("own_ground"):                                     # YARD1: on a plot of four corners: its ground, walls and steps are made with that (scripts/gap_view.gd)
		return root
	var r: Array = Cottages.yard_of({"model": str(h.cottage), "tight": tight})
	var w := float(r[1]) - float(r[0])
	var d := float(r[3]) - float(r[2])
	var mid := Vector3((float(r[0]) + float(r[1])) * 0.5, 0.0, (float(r[2]) + float(r[3])) * 0.5)
	var deep := maxf(0.4, float(h.cot_y) - float(h.cot_low)) + 0.7
	var mb := MeshBuilder.new()
	mb.box("rubble", mid + Vector3(0, -deep * 0.5 - 0.02, 0), Vector3(w, deep, d), Basis.IDENTITY, Color.WHITE)
	mb.box("yard_earth", mid + Vector3(0, -0.02, 0), Vector3(w - 0.5, 0.05, d - 0.5), Basis.IDENTITY, Color.WHITE)
	var gap_y := func(x: float, z: float) -> float:             # how far the ground lies below the yard there
		var q := Cottages.spot(at, yaw, x, z)
		return float(h.cot_y) - height(q.x, q.y)
	var sx := float(CM.steps_at)
	var zf := float(r[3])
	if float(gap_y.call(sx, zf + 0.4)) > 0.25:                  # a flight along the front of the base, down to the ground
		var riser := 0.19
		for k in 18:
			var x := sx - 0.3 * (k + 0.5)
			var top := -riser * k
			var g := -float(gap_y.call(x, zf + 0.5))
			if top <= g + 0.06 or x < float(r[0]) - 3.0:
				break
			mb.box("stone", Vector3(x, (top + g) * 0.5 - 0.15, zf + 0.5), Vector3(0.32, top - g + 0.3, 1.0), Basis.IDENTITY, Color(0.80, 0.77, 0.71).darkened(0.03 * (k % 3)))
	for seg in [[float(r[0]), sx - 0.1], [sx + 1.0, float(r[1])]]:   # a low wall where the yard ends in a drop
		var x0 := float(seg[0])
		while x0 < float(seg[1]) - 0.05:
			var x1 := minf(x0 + 1.2, float(seg[1]))
			if float(gap_y.call((x0 + x1) * 0.5, zf + 0.3)) > 0.7:
				mb.box("rubble", Vector3((x0 + x1) * 0.5, 0.2, zf - 0.17), Vector3(x1 - x0, 0.44, 0.34), Basis.IDENTITY, Color.WHITE)
				mb.box("stone", Vector3((x0 + x1) * 0.5, 0.45, zf - 0.17), Vector3(x1 - x0 - 0.02, 0.08, 0.42), Basis.IDENTITY, Color(0.80, 0.77, 0.71))
			x0 = x1
	# where the hill stands above the yard: a retaining wall along that side
	var c0 := [Vector2(r[0], r[3]), Vector2(r[1], r[3]), Vector2(r[1], r[2]), Vector2(r[0], r[2])]
	for e in 4:
		var p: Vector2 = c0[e]
		var q: Vector2 = c0[(e + 1) % 4]
		var dir := (q - p).normalized()
		var out := Vector2(dir.y, -dir.x)
		if out.dot((p + q) * 0.5 - Vector2(mid.x, mid.z)) < 0.0:
			out = -out
		var bas := Basis(Vector3(dir.x, 0, dir.y), Vector3.UP, Vector3(dir.x, 0, dir.y).cross(Vector3.UP))
		var parts := maxi(1, int(ceil(p.distance_to(q) / 0.9)))
		var long := p.distance_to(q) / parts
		for k in parts:
			var m := p + dir * long * (k + 0.5)
			var o1 := m + out * 0.5
			var up := -float(gap_y.call(o1.x, o1.y))
			if up < 0.12:
				continue
			var th := up + 0.22
			mb.box("rubble", Vector3(m.x, th * 0.5 - 0.1, m.y) + Vector3(out.x, 0, out.y) * 0.12, Vector3(long + 0.02, th + 0.2, 0.4), bas, Color.WHITE)
			mb.box("stone", Vector3(m.x, th + 0.03, m.y) + Vector3(out.x, 0, out.y) * 0.12, Vector3(long - 0.02, 0.08, 0.48), bas, Color(0.80, 0.77, 0.71))
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit(mats)
	root.add_child(mi)
	return root
