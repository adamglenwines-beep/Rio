@abstract
extends "res://scripts/field/field_daily.gd"
## The field: drawing (F3). Lanes, walls, piazzas, house feet, yards, building sites, pots, and the colours and lines of a drawn plan.
## Part of PlotField: see field_base.gd.

const KIND_COLOURS := {
	"strip": Color(0.80, 0.68, 0.42),       # along an open lane
	"through": Color(0.36, 0.56, 0.86),     # shallow block: one house right through
	"pair": Color(0.92, 0.55, 0.22),        # medium block: back to back
	"edge": Color(0.40, 0.70, 0.36),        # deep block: round a courtyard
	"cut": Color(0.78, 0.36, 0.40),         # had to be made shallower to fit
	"wedge": Color(0.62, 0.42, 0.80),       # the wedge house in a sharp junction
	"infill": Color(0.25, 0.72, 0.69),      # a new plot in a gap (v1.20)
	"annex": Color(0.85, 0.85, 0.85),       # a piece added to the house beside it (drawn in a paler shade of that house)
}
var palette_changed := Callable()           # supplied by main.gd: the palette was switched (roofs, paving, sea, sky)
var _kit_copies := {}
var yards := []                             # back yards cut into the hill (v1.23): {"poly": [4 Vector2], "y": float}
var cut := PackedByteArray()                # top-down map of ground that is not drawn, CUT_CELL squares over +-CUT_HALF
var dug := PackedByteArray()                # the same map, back yards only
const CUT_CELL := 0.25
var build_house: Callable                   # (spec: Dictionary) -> Node3D, supplied by main.gd
var house_nodes := {}                       # key -> Node3D
var life_count := 0
var building_hook: Callable                  # main.gd: (root, name) builds a piazza-scene building there (B1)
var pad_flights := {}                        # V2: well index -> the first flight of steps its levelled piazza has {out, count, y, r, top}
var paving_hook: Callable                    # main.gd: called with each new piazza paving material
var works_node: Node3D = null                # U1: the scaffolding round houses being made bigger
var _works_sig := ""
var works_ms := 0
var trade_props: Node3D                      # log piles and stone stacks by the trades' doors (A1)
var _lanes_joins := 0                       # W2: the joins the lanes were last drawn with
var water_mi: MeshInstance3D = null
## OS2: the fronts of every osteria house, chosen by ShopFronts: {house id: front}. Worked out town by town in a fixed
## order, so each avoids what the town's earlier osterias already have.
var osteria_looks := {}
## M6: a small marker over each ready house.
var _ready_marks: Node3D = null
var _ready_seen := 0
var marks_held := false                  # N6: Shift is down (plot_field.gd _process reads the key)
## ---- Plan G1 (v1.204): changing suggested plots by hand. Rules and state in plot_edit.gd; this is the
## tool's input, its drawing, and the cheap re-plan after each change.
var edit_mi: MeshInstance3D
var floor_worn := {}                        # PL4: floor material key -> the piazza it belongs to (its worn tracks follow the lanes)
var pad_walls := {}                         # issue 1: service index -> {"segs", "R", "rise": {segment: true}} from _draw_pad
var _pad_cells := {}
var _svc_kept := {}                       # v1.274: how it looks -> [its node, its part of the shared stonework]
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
const FlightStone := preload("res://scripts/flight_stone.gd")
const CutFace := preload("res://scripts/cut_face.gd")
var cut_faces := CutFace.new()         # KA3: earth that closes every cut in the hill
var banks := StepsBank.new(self)       # KA3: the earth beside steps and beside lanes that lie lower than the hill
var soft_foot := SoftFoot.new()          # V10: dirt and weeds at the foot of painted houses
var _feet_sig := 0
var house_drawn := {}                     # A5 (v1.341): house label -> {"spec", "avoid"}: what each standing house was built from
var cart_shade: CartShade = null       # the green / amber / red shading of the ground, shown while the tool is picked
## R4 (v1.176, Adam: "it's just not needed"): no lane across a piazza's paving. A path may start or end at a
## piazza's edge; a stretch that runs over the paving further in than lane.paving.edge metres is added to
## the route's "bad" stretches (shown red, the path not kept) and "paving" is set. Lanes already there (an
## old save's) are not looked at.
var _lane_looks := {}                        # R7: lane -> the surface look of each of its pieces, as last drawn
var _lane_mats := {}
var _lane_mats_of := {}                      # V3: the same, island by island
var zd_line_mi: MeshInstance3D
var zd_fill_mat: StandardMaterial3D
var zd_line_mat: StandardMaterial3D
var _zd_fill_ver := -1
## While drawing: the free ground the shape would get, lightly tinted (houses only come after the tick).
var _zd_prev_key := ""
var _zd_prev_pieces := []
var _zd_spot_at := -1                                          # which of the eight places round the shape
const TownMarks := preload("res://scripts/town_marks.gd")
const Meets := preload("res://scripts/meets.gd")               # KA3
const MeetStone := preload("res://scripts/meet_stone.gd")
var marks := TownMarks.new(self)         # V3: what each island's part of the picture is drawn from
var _f2_doing := ""                      # V3: the step being drawn just now
var _uphill_of := {}                     # V3: island -> what _uphill() found there: {"yards", "cells", "walls"}
var _f2_skipped := {}                    # step -> times skipped
var _f2_ran := {}                        # step -> times drawn
var _f2_uphill_keep := {}                # house id -> {"buried", "doors"} as _uphill left them
var _f2_sig := {}                        # this rebuild's shared pieces of the keys
var _f2_this := []                       # the steps skipped in the latest rebuild
static var _f2_every := -1               # --redrawcheck: how many rebuilds to one that is drawn again as a whole (0 = no check)
var f2_houses := 0                       # houses looked at by the check so far
## A5: every house, held against what it should be now. What a house is built from (house_spec) holds all of it that shows: outline, height,
## wall colour, wealth, stone, roof, doors and other pieces. It was kept when the house was drawn (house_drawn), so nothing has to be built to
## compare. Returns the faults in words.
const SPEC_WORDS := {"footprint": "outline", "pos": "place", "rot": "place", "base_y": "place", "floors": "height", "eaves": "height", "wealth": "wealth",
	"tint": "wall colour", "ground_tint": "wall colour", "trim": "trim", "shutter": "shutters", "stone_tint": "stone", "bare_tint": "stone", "mat_roof": "roof"}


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
	var want := maxi(1, int(Founding.cfg().stone))
	var have_s := int(s.site.stone)
	if have_s > 0:
		var hp := Vector2(4.6, 2.4)
		PropKit.add(root, "townsite_stone", Vector3(hp.x, (height(s.at.x + hp.x, s.at.y + hp.y) if hill else 0.0) - root.position.y, hp.y), 20.0, "Heap1" if have_s * 3 <= want else ("Heap2" if have_s * 3 <= want * 2 else "Heap3"))
	if int(s.site.coin) > 0:
		var cp := Vector2(-3.2, 3.4)
		PropKit.add(root, "townsite_coin", Vector3(cp.x, (height(s.at.x + cp.x, s.at.y + cp.y) if hill else 0.0) - root.position.y, cp.y), -25.0)


## M6: the marks over the houses that are ready to move up. N6: with the picture of the house's trade, and hidden until they are asked for (_look_marks).
func _draw_ready_marks() -> void:
	if _ready_marks != null:
		_ready_marks.queue_free()
		_ready_marks = null
	if Upgrades.ready.is_empty():                             # (a house that moves up by itself is never on this list)
		_ready_seen = 0
		return
	var M: Dictionary = Upgrades.cfg.mark
	_ready_marks = Node3D.new()
	_ready_marks.name = "ReadyMarks"
	_ready_marks.visible = marks_wanted()
	add_child(_ready_marks)
	for h in plots.houses:
		if h.kind == "annex" or not Upgrades.ready.has(house_id(h)):
			continue
		var l := Label3D.new()
		l.text = str(M.text)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.fixed_size = false
		l.pixel_size = float(M.size)
		l.font_size = 64
		l.outline_size = 16
		l.modulate = Color(M.colour[0], M.colour[1], M.colour[2])
		l.position = _v3(h.m, float(h.get("floor_y", 0.0)) + float(int(h.floors)) * 3.0 + 1.5 + float(M.above))
		l.set_meta("house", house_id(h))
		_ready_marks.add_child(l)
		var pic: Texture2D = GameUI.icon(str(GameUI.cfg.icons.jobs.get(str(h.get("use", "home")), ""))) if str(h.get("use", "home")) != "home" else null
		if pic != null:
			var sp := Sprite3D.new()
			sp.texture = pic
			sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			sp.no_depth_test = true
			sp.pixel_size = float(M.picture) / pic.get_height()
			sp.offset = Vector2(0.0, -float(M.picture_down) / sp.pixel_size)
			l.add_child(sp)
	var n := Upgrades.ready.size()
	if n > _ready_seen and game_ui:
		game_ui.toast(str(Upgrades.cfg.words.ready) % [n, " is" if n == 1 else "s are"])
	_ready_seen = n


## N6: do the marks show now? With the Menu's switch on, or while Shift is held and no tool is in hand (with the approve brush Shift means "take back").
func marks_wanted() -> bool:
	return Upgrades.show_marks or marks_held and (tool == "select" or tool == "use")


## N6: Shift and a click at `sp`: the ready house there, by its mark or by the house itself ("" = none).
func ready_at(sp: Vector2) -> String:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _ready_marks == null:
		return ""
	var best := ""
	var near := float(Upgrades.cfg.mark.click_px)
	for l: Label3D in _ready_marks.get_children():
		for down in [0.0, float(Upgrades.cfg.mark.picture_down)]:
			var p: Vector3 = l.global_position - cam.global_basis.y * down
			if not cam.is_position_behind(p) and cam.unproject_position(p).distance_to(sp) < near:
				near = cam.unproject_position(p).distance_to(sp)
				best = str(l.get_meta("house"))
	if best == "":
		var h = house_under(sp)
		if h != null and Upgrades.ready.has(house_id(h)):
			best = house_id(h)
	return best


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


func _edit_outline(mb: MeshBuilder, poly: Array, half: float, y: float, col: Color) -> void:
	for k in poly.size():
		var a: Vector2 = poly[k]
		var b: Vector2 = poly[(k + 1) % poly.size()]
		if a.distance_to(b) < 0.01:
			continue
		var n := Vector2(-(b - a).y, (b - a).x).normalized() * half
		mb.quad("preview", _g3(a - n, y), _g3(a + n, y), _g3(b + n, y), _g3(b - n, y), Vector3.UP, col)


func _edit_col(name: String) -> Color:
	var a: Array = PlotEdit.cfg.colours[name]
	return Color(a[0], a[1], a[2], a[3])


## The picked plots in yellow, the corners of a single one as handles, the dragged shape in white or red,
## and (while the tool is on) the ground left bare.
func _draw_edit() -> void:
	if edit_mi == null:
		if not is_inside_tree():
			return
		edit_mi = MeshInstance3D.new()
		edit_mi.name = "PlotEdit"
		edit_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(edit_mi)
	var mb := MeshBuilder.new()
	if tool == "edit" and PlotEdit.on():
		for id in PlotEdit.bare:
			_edit_outline(mb, PlotEdit.bare[id].poly, 0.07 if str(id) != PlotEdit.picked_bare else 0.16, 0.12, _edit_col("bare") if str(id) != PlotEdit.picked_bare else _edit_col("picked"))
		var mine := edit_picked()
		for h in mine:
			var q: Array = h.poly
			for k in range(1, q.size() - 1):
				mb.tri("preview", _g3(q[0], 0.11), _g3(q[k], 0.11), _g3(q[k + 1], 0.11), Vector3.UP, _edit_col("picked_fill"))
			_edit_outline(mb, q, 0.14, 0.13, _edit_col("picked"))
		if mine.size() == 1:
			for q in mine[0].poly:
				_dot(mb, q, 0.55, _edit_col("handle"))
		if not edit_last_ok.is_empty():
			_edit_outline(mb, edit_last_ok, 0.1, 0.16, _edit_col("ok"))
		if not edit_ghost.is_empty() and edit_ghost_why != "":
			_edit_outline(mb, edit_ghost, 0.1, 0.17, _edit_col("bad"))
	if tool == "suggest" and not ask_preview.is_empty():          # P1: the stretch being asked for lights up on its side
		var pts: PackedVector2Array = ask_preview.pts
		var sd := float(ask_preview.side)
		for k in pts.size() - 1:
			var d := (pts[k + 1] - pts[k]).normalized()
			var n := Vector2(-d.y, d.x) * (1.0 if Suggest.side_of(pts, pts[k] + Vector2(-d.y, d.x)) == sd else -1.0)
			var a0 := pts[k] + n * 1.6
			var b0 := pts[k + 1] + n * 1.6
			var a1 := pts[k] + n * 4.5
			var b1 := pts[k + 1] + n * 4.5
			mb.quad("preview", _g3(a0, 0.15), _g3(b0, 0.15), _g3(b1, 0.15), _g3(a1, 0.15), Vector3.UP, _edit_col("ok"))
	edit_mi.mesh = mb.commit({"preview": preview_mat})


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


func _piazzetta_preview(mb: MeshBuilder) -> void:
	_piazzetta_draw(mb)
	if game_ui and game_ui.strip_hint:                        # B5: the panel's words follow the pointer
		game_ui.strip_hint.text = tool_hint()


func _piazzetta_draw(mb: MeshBuilder) -> void:
	for q in pz_pts:
		_dot(mb, q, 0.8, Color(1.0, 0.85, 0.2, 0.95))
	if not _hover_ok or pz_pts.is_empty():
		if _hover_ok:
			_dot(mb, _hover, 0.9, Color(1, 1, 1, 0.9))
			if not pz_keep:                                     # B5: the last answer (built, refused, started again) stays until the next click
				note = "Piazzetta: click one corner."
		return
	if pz_pts.size() == 1:
		var side := PackedVector2Array([pz_pts[0], _hover])
		_ribbon(mb, side, 0.25, 0.15, Color(1, 1, 1, 0.8))
		note = "Piazzetta: %.0f m. Click the other end of this side." % (pz_pts[0] as Vector2).distance_to(_hover)
		return
	var poly := piazzetta_rect(pz_pts[0], pz_pts[1], _hover)
	if poly.size() != 4:
		return
	var plan := piazzetta_plan(poly)
	var good := str(plan.why) == ""
	var col := Color(1, 1, 1, 0.85) if good else Color(0.95, 0.2, 0.12, 0.9)
	var ring := poly.duplicate()
	ring.append(poly[0])
	_ribbon(mb, ring, 0.25, 0.15, col)
	note = ("Piazzetta: %.0f by %.0f m (%d m²). Click to build: %s." % [poly[0].distance_to(poly[1]), poly[1].distance_to(poly[2]), int(round(float(plan.get("area", 0.0)))), PlotField.piazzetta_price(plan)]) if good else str(plan.why)
	_status()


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
var _cut_fronts := 0                       # how they stood when the hill was last cut away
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


## S2: a lane across a levelled piazza at its height is not drawn from its point i to the next: the piazza's own floor is walked on there.
func _pad_floor(L: Dictionary, ys: PackedFloat32Array, i: int) -> bool:
	var mc := ((L.pts[i] as Vector2) + (L.pts[i + 1] as Vector2)) * 0.5
	var out: Vector2 = (L.nrm[i] as Vector2) * plots.half_w
	return absf(ys[i] - _pad_at(mc)) < 0.15 and (_on_pad(mc + out) or _on_pad(mc - out))


## L1: the hill is not drawn where it stands above a levelled piazza (the cut on the uphill side).
var _left := PackedInt32Array()            # KA3: single squares left over between two cuts (see _cut_pads)
var _left_key := 0
var _cutting := PackedByteArray()          # O4: `cut` while it is being worked out again, over several pictures
const SOON := 2                            # O4: pad_fronts(): the houses that will stand complete once the drawing is done
var _stood := {}                           # O4: house -> its outline and floor as it stood when the houses were last drawn
var _cut_done := 0                         # O4: what the hill was last cut from, as one number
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
	for st in trade.get("stalls", []):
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
			key = "%s|%d|%d|%s|%s" % [all, si, (left if C.services[s.kind].get("props", []).any(func(p): return p.has("from_stock")) else (0 if left <= 0 else (1 if left < 8 else 2))), str(hash([s, building_colours(s)])), str(clay_colour(int(s.get("town", 0))))]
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
		mb.box("rubble" if s.has("base_low") else "stone", Vector3(root.position.x, (tl + tt) * 0.5, root.position.z), Vector3(float(S.get("half", [pad, pad])[th]) * 2.0 + float(S.get("base_margin", 1.2)), tt - tl, float(S.get("half", [pad, pad])[1 - th]) * 2.0 + float(S.get("base_margin", 1.2))), rb, Color.WHITE if s.has("base_low") else stone)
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
			var part := Kit.add(root, pr.kit, pr.node, Transform3D(Basis(Vector3.UP, deg_to_rad(float(pr.get("yaw", 0)))), off), _service_km())
			if part != null and part.layers == 1:
				SunReach.twin(part)                              # V4: one piece for its shadow, once he is high up
		else:
			var variant: String = pr.get("variant", "")
			var stock := 0
			for st in trade.get("stalls", []):
				if int(st.service) == si:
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


## The reach view: over each house a row of markers, one per need, bright when a service is in
## reach of its door and smaller and red when not. Also counts the families for the status line.
func _draw_reach() -> void:
	Households.ready()
	var V: Dictionary = Households.cfg.view
	reach_note = ""
	if reach_view == "off" and services.is_empty():
		reach_mi.mesh = null
		return
	var town := households_town()
	var eff := households.house_efforts(town)
	var counts := Households.reach_counts(town, eff, V.needs)
	for need in V.needs:
		if need == "food":
			reach_note += "\nfood (fish): %d of %d families fed" % [(trade.get("fed", {}) as Dictionary).size(), counts[need][1]]
		else:
			reach_note += "\n%s in reach: %d of %d families" % [need, counts[need][0], counts[need][1]]
	if reach_view == "off":
		reach_mi.mesh = null
		return
	var show: Array = V.needs if reach_view == "all" else [reach_view]
	var mb := MeshBuilder.new()
	var size: float = float(V.size)
	var dark := Color(V.unmet[0], V.unmet[1], V.unmet[2])
	for h in plots.houses:
		if h.kind == "annex":
			continue
		var id := house_id(h)
		var top: float = (float(h.get("floor_y", 0.0)) if hill else 0.0) + float(h.floors) * 3.0 + float(V.above_roof)
		for k in show.size():
			var need: String = show[k]
			var yes: bool = eff[need][id] <= float(Households.cfg.needs[need].reach)
			if need == "food":                      # fed, not merely near a stall (v1.59)
				yes = trade.get("fed", {}).has("%s/0" % id)
			if need == "fuel" and wood_rules():
				yes = trade.get("supplied", {}).get("fuel", {}).has("%s/0" % id)
			var c: Array = V.colours[need]
			var at := Vector3(h.m.x + (k - (show.size() - 1) * 0.5) * size * 1.25, top, h.m.y)
			var sz := size if yes else size * float(V.unmet_size)
			mb.box("flat", at, Vector3(sz, sz, sz), Basis(Vector3.UP, PI / 4) * Basis(Vector3.RIGHT, PI / 4), Color(c[0], c[1], c[2]) if yes else dark)
	reach_mi.mesh = mb.commit({"flat": flat_mat})
	reach_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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
		var key := hash([marks.by[isle].geo, marks.by[isle].ways, marks.by[isle].places, _f2_sig.look])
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
func _stone_yards(H: Dictionary, mine: Array) -> void:
	var standing := {}
	for yd in yards:
		standing[isle_name(yd.poly[0])] = true
	lane_stone.only_yards(standing)
	var isles := {isle_name(mine[0].poly[0]): mine}
	for nm in isles:
		var works := []                                        # [line, bottoms, tops, face, with caps]
		for yd in isles[nm]:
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


func _draw_backyards(mb: MeshBuilder, mine: Array) -> void:
	if not hill or mine.is_empty():
		return
	var H: Dictionary = plots.cfg.hill
	var thick: float = H.wall_thick
	var cap := Color(0.74, 0.71, 0.65)
	var stone: bool = StoneRun.on("stone")
	if stone:
		_stone_yards(H, mine)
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
	var me := pace.begin("bases")
	var sig := _bases_key()
	for isle in marks.by:                                     # V3: island by island, and only where something changed
		var M: Dictionary = marks.by[isle]
		var key := hash([M.geo, M.ways, M.places, _f2_sig.look, M.houses.map(func(h: Dictionary) -> Array: return [look_stone(h), int(h.get("seed", 0))]), (_uphill_of.get(isle, {}) as Dictionary).get("yards", [])])
		if marks.same("bases", isle, key):
			continue
		var piece := Node3D.new()
		if hill and show_houses and not await _kit_bases(piece, M.houses, me):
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


## U1: scaffolding round each house being made bigger, on its walls open to the air (not a wall it shares).
func _draw_works() -> void:
	var sig := str(BuildingWorks.version) + "/" + str(BuildingWorks.list.keys()) + "/" + str(show_houses)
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
		var top := float(h.floors) * float(W.storey_m)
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
		var things := YardLife.plan(plots, stretches, level_ok)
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
		var key := hash([of_isle[isle], M.places, _f2_sig.look, (_uphill_of.get(isle, {}) as Dictionary).get("yards", [])])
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
		var key := hash([M.ways, M.places, _f2_sig.look, LS, M.lanes.map(func(li: int) -> Array: return by_lane.get(li, [])), M.wedges, M.houses.map(func(h: Dictionary) -> Array: return h.poly),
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
		var key := hash([M.geo, M.ways, M.places, _f2_sig.look, mine, M.wedges, M.lanes.map(func(li: int) -> Array: return [li, _lane_looks.get(li, [])]), StoneRun.on("stone"), SoftFoot.on()])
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
		_draw_backyards(mb, mine)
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


## The plots as flat coloured slabs (shown when the houses are switched off).
## R10 (v1.182): the outline of a house together with the pieces added to it (its annexes), as one shape; the
## house's own outline if it has none or they cannot be joined. `annexes` gets the pieces that were joined.
func whole_outline(h: Dictionary, annexes: Array = []) -> Array:
	var hi := plots.houses.find(h)
	var shape := PackedVector2Array(h.poly)
	if Geometry2D.is_polygon_clockwise(shape):
		shape.reverse()
	for o in plots.houses:
		if o.kind != "annex" or not o.has("owner") or int(o.owner) != hi:
			continue
		var grown := Geometry2D.offset_polygon(PackedVector2Array(o.poly), 0.06, Geometry2D.JOIN_MITER)   # so the shared wall overlaps and the two join
		if grown.is_empty():
			continue
		var one := []
		for m in Geometry2D.merge_polygons(shape, grown[0]):
			if not Geometry2D.is_polygon_clockwise(m):
				one.append(m)
		if one.size() == 1:
			shape = one[0]
			annexes.append(o)
	return Array(shape)


func _draw_plots() -> void:
	if show_houses and not Pace.old:                          # V3: nobody sees the slabs under the houses, so they are not made
		plots_mi.mesh = null
		plots_mi.visible = false
		SiteGround.boxes_view(services_node, view == "boxes")   # N38: the paving stays, the buildings go
		return
	var mb := MeshBuilder.new()
	var in_whole := {}                                         # R10: annexes already drawn as part of their house's box
	if view == "boxes":
		for h in plots.houses:
			if h.kind == "annex":
				continue
			var parts := []
			var outline := whole_outline(h, parts)
			if parts.is_empty():
				continue
			var inset := Geometry2D.offset_polygon(PackedVector2Array(outline), -0.12, Geometry2D.JOIN_MITER)
			if inset.size() != 1:
				continue
			var tri := Geometry2D.triangulate_polygon(inset[0])
			if tri.is_empty():
				continue
			var colw := box_colour(h)
			var fyw: float = h.get("floor_y", 0.0)
			var loww: float = float(h.get("low_y", 0.0))
			for o in parts:
				loww = minf(loww, float(o.get("low_y", loww)))
				in_whole[o] = true
			in_whole[h] = true
			loww = (minf(0.0, loww - 0.2) if not hill else loww - 0.2)
			var topy := fyw + float(Uses.cfg.boxes.base) + float(Uses.cfg.boxes.per_floor) * float(h.get("floors", 1))
			var ring: PackedVector2Array = inset[0]
			for k in range(0, tri.size(), 3):
				mb.tri("flat", _v3(ring[tri[k]], topy), _v3(ring[tri[k + 1]], topy), _v3(ring[tri[k + 2]], topy), Vector3.UP, colw)
			for k in ring.size():
				var w0 := _v3(ring[k], topy)
				var w1 := _v3(ring[(k + 1) % ring.size()], topy)
				var wn := (w1 - w0).cross(Vector3.UP).normalized()
				if Geometry2D.is_point_in_polygon(Vector2(w0.x + w1.x, w0.z + w1.z) * 0.5 + Vector2(wn.x, wn.z) * 0.05, ring):
					wn = -wn                                             # (the joined shape is not convex: test which side is outside)
				mb.quad("flat", w0, w1, Vector3(w1.x, loww, w1.z), Vector3(w0.x, loww, w0.z), wn, colw.darkened(0.25))
			mb.box("flat", _v3((h.a + h.b) * 0.5, topy + 0.02) + _v3(h.back) * 0.4, Vector3(float(h.w) - 0.8, 0.08, 0.3), Basis(_v3(h.dir), Vector3.UP, _v3(h.dir).cross(Vector3.UP)), colw.darkened(0.55))
	for h in plots.houses:
		if in_whole.has(h):
			continue
		var col: Color = KIND_COLOURS.get(h.kind, Color.WHITE)
		if h.kind == "annex" and h.has("owner"):
			col = (KIND_COLOURS.get(plots.houses[h.owner].kind, Color.WHITE) as Color).lightened(0.45)
		var own: Dictionary = plots.houses[h.owner] if (h.kind == "annex" and h.has("owner")) else h
		if view in ["uses", "boxes"]:                        # coloured by use (v1.29); boxes view (v1.57)
			col = box_colour(own)
			if h.kind == "annex" and view == "uses":
				col = col.lightened(0.3)
		var q: Array = h.poly
		var cc: Vector2 = h.c
		var top := []
		var cnt := q.size()
		var fy: float = h.get("floor_y", 0.0)
		var low: float = minf(0.0, float(h.get("low_y", 0.0)) - 0.2) if not hill else float(h.get("low_y", 0.0)) - 0.2
		var up := 0.4
		if view == "boxes":                                  # a low box, a little taller for each storey
			up = float(Uses.cfg.boxes.base) + float(Uses.cfg.boxes.per_floor) * float(h.get("floors", 1))
		for k in cnt:
			top.append(_v3((q[k] as Vector2) + (cc - q[k]).normalized() * 0.12, fy + up))
		for k in range(1, cnt - 1):
			mb.tri("flat", top[0], top[k], top[k + 1], Vector3.UP, col)
		for k in cnt:
			var t0: Vector3 = top[k]
			var t1: Vector3 = top[(k + 1) % cnt]
			var nn := (t1 - t0).cross(Vector3.UP).normalized()
			mb.quad("flat", t0, t1, Vector3(t1.x, low, t1.z), Vector3(t0.x, low, t0.z), nn, col.darkened(0.25))
		# a dark bar along the front, so it is clear which way the house faces
		var dir := _v3(h.dir)
		var back := _v3(h.back)
		mb.box("flat", _v3((h.a + h.b) * 0.5, fy + up + 0.02) + back * 0.4, Vector3(float(h.w) - 0.8, 0.08, 0.3), Basis(dir, Vector3.UP, dir.cross(Vector3.UP)), col.darkened(0.55))
	if view == "boxes":                                      # placed services as boxes too, in their own colours
		for sv in services:
			var bc: Array = Households.cfg.services[sv.kind].get("box", [0.8, 0.8, 0.8])
			var pad := float(Households.cfg.services.pad)
			var hgt := float(Uses.cfg.boxes.service)
			mb.box("flat", Vector3(sv.at.x, float(sv.y) + hgt * 0.5, sv.at.y), Vector3(pad * 2.0, hgt, pad * 2.0), Basis.IDENTITY, Color(bc[0], bc[1], bc[2]))
			mb.box("flat", Vector3(sv.at.x, float(sv.y) + hgt + 0.04, sv.at.y), Vector3(pad * 1.2, 0.08, pad * 1.2), Basis(Vector3.UP, PI / 4), Color(bc[0], bc[1], bc[2]).darkened(0.45))
	plots_mi.mesh = mb.commit({"flat": flat_mat})
	plots_mi.visible = not show_houses
	SiteGround.boxes_view(services_node, view == "boxes")   # N38: the paving stays, the buildings go


## The colour of a house in the boxes and uses views: its function's colour (data/uses.json).
func box_colour(h: Dictionary) -> Color:
	var uc: Array = Uses.cfg.uses[h.get("use", "home")].colour
	return Color(uc[0], uc[1], uc[2])


func _view_labels() -> void:
	view_btn.text = {"houses": " Showing: houses ", "boxes": " Showing: boxes ", "plots": " Showing: plots only ", "uses": " Showing: uses "}[view]
	boxes_btn.text = " » Boxes view: on  (B) " if view == "boxes" else " Boxes view: off  (B) "


## The palette changed: build every house again in its new colours (the plan is kept).
func repaint() -> void:
	for key in house_nodes.keys():
		house_nodes[key].queue_free()
	house_nodes.clear()
	house_drawn.clear()
	_sync_houses()
	if palette_changed.is_valid():
		palette_changed.call()


func _sync_houses() -> void:
	var me := pace.begin("houses")
	var want := {}
	for h in plots.houses:
		if h.has("cottage"):                                    # v1.217: a fixed model: only its level changes it
			h.key = "%s l%d y%.2f" % [str(h.pid), clampi(int(h.get("level", 1)), 1, 2), float(h.cot_y)]
			want[h.key] = h
			continue
		if hill:
			h.key = "%s@%.2f%s%s%s" % [h.key, h.floor_y, h.door_at, str(h.buried), str(h.doors)]
			h.key += " %s" % str(h.use)                          # A2 (v1.341): whole words here and below: by its first letter, woodcutter to
		h.key += " w:%s" % str(h.wealth)                       # winemaker looked like no change, and the house kept its old colour
		h.key += "f%d" % int(h.get("floors", 1))                 # U1: drawn again when it grows a storey
		var hang := no_wide_door(h)                              # KA6: drawn again when the ground under its wide door has become another
		if not hang.is_empty():
			h.key += " g%s" % str(hang)
		if look_stone(h) != "" and _on_a_base(h):                # D7: drawn again when so much of its base comes to show that its foot goes
			h.key += "B"
		h.key += " t:%s" % str(h.use)
		if Origins.on:                                    # M2: rebuilt when its stone or roof shows differently
			h.key += " m:%s %s%s" % [look_stone(h), house_roof(h), " b" if house_bare(h) else ""]
		var ps := pot_slots(h.m)                              # V2: rebuilt when its pots change colour
		if not ps.is_empty():
			h.key += "p" + (ps.Terracotta as Color).to_html(false)
		want[h.key] = h
	if hill and show_houses and _bases_sig != _bases_key():          # H2
		_draw_bases()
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
	var tight := bool(h.get("cot_tight", false))
	if tight:                                                  # no room for the loose things on a tight yard
		var loose := model.find_child("Props", true, false) as Node3D
		if loose != null:
			loose.visible = false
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


func _ribbon(mb: MeshBuilder, pts: PackedVector2Array, half: float, y: float, col: Color) -> void:
	for i in pts.size() - 1:
		var t := (pts[i + 1] - pts[i]).normalized()
		var n := Vector2(-t.y, t.x) * half
		var y0 := maxf(height(pts[i].x, pts[i].y), 0.0) + y       # (KA3: never under water)
		var y1 := maxf(height(pts[i + 1].x, pts[i + 1].y), 0.0) + y
		mb.quad("preview", _v3(pts[i] - n, y0), _v3(pts[i] + n, y0), _v3(pts[i + 1] + n, y1), _v3(pts[i + 1] - n, y1), Vector3.UP, col)


func _dot(mb: MeshBuilder, p: Vector2, r: float, col: Color) -> void:
	mb.box("preview", _g3(p, 0.14), Vector3(r, 0.06, r), Basis(Vector3.UP, PI / 4), col)


var _road_said := ""
## The path being drawn, the spot under the mouse, and (in delete mode) the lane that a click
## would remove.
func _draw_preview() -> void:
	if tool == "draw" and not drawing.is_empty():           # plan Q1
		FreezeLog.cause("a lane being drawn")
	_depth_shade_show()                                       # H2
	var mb := MeshBuilder.new()
	var hw := plots.half_w
	if _laid.size() > 1:                                      # (just finished: until the lane itself is drawn)
		_ribbon(mb, Plots.smooth(_laid, false, 0.5), hw, 0.14, roads().ROAD)
	if tool == "place" and Towns.is_piazzetta(place_kind):     # B1: the square as it will be, white if it may be built, red if not
		_piazzetta_preview(mb)
	if tool == "place" and place_kind == "breakwall":          # L4: the breakwall as it will be
		_wall_preview(mb)
	if tool == "place" and place_kind == "quay":               # Q1
		quays().preview(mb)
	if tool == "terrace":                                      # K7: the height line under the pointer, or the wall and its flat ground as they will be
		terraces().preview(mb)
	if terraces().picked > 0 and picker != null and picker.visible and Terraces.some:   # K7: the wall whose card is open
		var tw := Terraces.wall(terraces().picked)
		if not tw.is_empty():
			terraces().mark(mb, tw, Color(1.0, 0.9, 0.2, 0.95))
	if tool == "logistics":                                    # R1: the steps under the pointer, and the ramp they would become
		ramps().preview(mb)
		stairs().preview(mb)                                     # N5
	gaps().preview(mb)                                        # N14, N15
	if tool == "place" and place_kind == "pier":               # H1: the pier as it will be
		_pier_preview(mb)
	if tool == "draw":
		var pts := drawing.duplicate()
		var closing := false
		var R := {}                                             # KA3: where it goes from here: the same answer as the click will get (scripts/road_tool.gd)
		var rt = roads()
		if _hover_ok:
			R = rt.to(_hover)
			closing = R.kind == "close"
			if not closing:
				pts = R.pts
			_dot(mb, R.point, 1.5 if R.kind != "free" else 0.9,
				Color(0.95, 0.2, 0.15, 0.95) if R.has("refuse") else (Color(1.0, 0.85, 0.2, 0.95) if R.kind != "free" else Color(1, 1, 1, 0.9)))
			if drawing.is_empty():
				rt.start(mb, R)
		else:
			rt.says = ""
		for s in services:                                      # plan P2: while a road is drawn, a model piazza's entrances show
			for E in piazza_entrances(s):
				var side := Vector2(-(E.out as Vector2).y, (E.out as Vector2).x) * float(E.width) * 0.5
				var ecol := Color(0.3, 0.9, 0.35, 0.95) if bool(E.level) else Color(1.0, 0.85, 0.2, 0.95)
				if cart_mode and not bool(E.level):
					ecol = Color(0.6, 0.6, 0.6, 0.6)
				for k in 5:
					_dot(mb, (E.foot as Vector2) + side * (k / 2.0 - 1.0), 0.55, ecol)
				_dot(mb, (E.foot as Vector2) + (E.out as Vector2) * 1.6, 0.9, ecol)
		if cart_mode:                                           # carts plan D1: the cart roads already there, marked while the tool is picked
			for li in mini(plots.lines.size(), plots.paths.size()):
				if bool(plots.paths[li].get("cart", false)):
					_ribbon(mb, plots.lines[li].pts, 0.35, 0.3, Color(1.0, 0.95, 0.55, 0.9))
			if _hover_ok and drawing.is_empty():
				note = cart_refusal([], _hover)
		if pts.size() >= 2:
			var rr := route_round(pts, closing)                     # R2: the preview is the lane as it will really run
			rt.preview(mb, rr.pts, closing, R)                      # KA3: at the heights it will have, with its opening
			if cart_mode:
				note = "" if (rr.bad as Array).is_empty() else _route_why(rr)   # the reason stays in the panel while the stretch is red
				if note == "":
					var cl := CartRoads.check_line(rr.pts)
					note = "Cart road so far: %.0f m, steepest climb 1 m in %.0f m. Enter or a right-click finishes." % [_path_len(rr.pts), 1.0 / maxf(float(cl.climb), 0.02)]
			if not (rr.bad as Array).is_empty():
				rt.says = _route_why(rr)
			for bad in rr.bad:                                      # no way round: red, and the path cannot be finished
				_ribbon(mb, PackedVector2Array([bad[0], bad[1]]), hw, 0.16, Color(0.95, 0.15, 0.1, 0.75))
		for p in drawing:
			_dot(mb, p, 0.8, Color(0.15, 0.15, 0.15, 0.9))
		if game_ui and game_ui.strip_hint and (cart_mode or rt.says != _road_said):
			_road_said = rt.says
			game_ui.strip_hint.text = tool_hint()
	elif (tool == "approve" or tool == "paint") and _hover_ok:
		var r := float(Play.cfg.approve.radius)
		var ring := Color(0.45, 0.95, 0.45, 0.9) if brush_add else Color(0.95, 0.35, 0.25, 0.9)
		if tool == "paint":                                    # the ring takes the function's colour
			var fc: Array = Uses.cfg.uses[brush_use].colour
			ring = Color(fc[0], fc[1], fc[2], 0.95)
		for k in 24:
			var a0 := TAU * k / 24.0
			var a1 := TAU * (k + 1) / 24.0
			var p0 := _hover + Vector2(cos(a0), sin(a0)) * r
			var p1 := _hover + Vector2(cos(a1), sin(a1)) * r
			var q0 := _hover + Vector2(cos(a0), sin(a0)) * (r - 0.3)
			var q1 := _hover + Vector2(cos(a1), sin(a1)) * (r - 0.3)
			mb.quad("preview", _g3(p0, 0.2), _g3(p1, 0.2), _g3(q1, 0.2), _g3(q0, 0.2), Vector3.UP, ring)
	elif tool == "place" and not _ghost.is_empty():           # issue 14: the building's footprint where a click would put it
		var ok := str(_ghost.why) == ""
		var gc: Array = (Play.cfg.get("place", {}) as Dictionary).get("ok_colour" if ok else "no_colour", [0.4, 0.95, 0.45, 0.5] if ok else [0.95, 0.3, 0.25, 0.5])
		var col := Color(gc[0], gc[1], gc[2], gc[3])
		var sq := service_solid(_ghost) if _ghost.has("own_stand") else service_shape(_ghost)
		if _ghost.has("own_stand"):                                 # N26: the terrace it would stand on, and where the hill is cut
			StandView.ghost(mb, _ghost, ok, col)
		var lift := 0.25
		var two_ghost := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, cc: Color) -> void:
			mb.quad("ghost", a, b, c, d, Vector3.UP, cc)
			mb.quad("ghost", d, c, b, a, Vector3.UP, cc)
		if _ghost.has("dir") and str(_ghost.kind) == "dockhouse":   # H3: over the water, at the deck's height
			var dy := float(harbour_cfg().deck_above_water) + 0.15
			for k in 4:
				var a2: Vector2 = sq[k]
				var b2: Vector2 = sq[(k + 1) % 4]
				var n2 := (b2 - a2).orthogonal().normalized() * 0.18
				mb.quad("ghost", Vector3(a2.x - n2.x, dy, a2.y - n2.y), Vector3(a2.x + n2.x, dy, a2.y + n2.y), Vector3(b2.x + n2.x, dy, b2.y + n2.y), Vector3(b2.x - n2.x, dy, b2.y - n2.y), Vector3.UP, Color(col.r, col.g, col.b, 0.95))
			mb.quad("ghost", Vector3(sq[0].x, dy, sq[0].y), Vector3(sq[1].x, dy, sq[1].y), Vector3(sq[2].x, dy, sq[2].y), Vector3(sq[3].x, dy, sq[3].y), Vector3.UP, col)
			mb.quad("ghost", Vector3(sq[3].x, dy, sq[3].y), Vector3(sq[2].x, dy, sq[2].y), Vector3(sq[1].x, dy, sq[1].y), Vector3(sq[0].x, dy, sq[0].y), Vector3.UP, col)
			sq = []
		var flat := float(_ghost.get("deck_y", NAN))              # KA9: on a quay it lies flat at the paving's height, also where a corner is off the quay
		var on_it := func(p: Vector2, dy: float) -> Vector3:
			return _g3(p, dy) if is_nan(flat) else Vector3(p.x, flat + dy, p.y)
		for k in sq.size():
			var a: Vector2 = sq[k]
			var b: Vector2 = sq[(k + 1) % sq.size()]
			var nn := Vector2(-(b - a).y, (b - a).x).normalized() * 0.18
			mb.quad("ghost", on_it.call(a - nn, lift), on_it.call(a + nn, lift), on_it.call(b + nn, lift), on_it.call(b - nn, lift), Vector3.UP, Color(col.r, col.g, col.b, 0.95))
		if sq.size() == 4:
			mb.quad("ghost", on_it.call(sq[0], lift - 0.05), on_it.call(sq[1], lift - 0.05), on_it.call(sq[2], lift - 0.05), on_it.call(sq[3], lift - 0.05), Vector3.UP, col)
			mb.quad("ghost", on_it.call(sq[3], lift - 0.05), on_it.call(sq[2], lift - 0.05), on_it.call(sq[1], lift - 0.05), on_it.call(sq[0], lift - 0.05), Vector3.UP, col)
		if _ghost.has("ramp"):                                  # W2: the ramp itself where it would stand, and the way to what it joins
			var rd: Vector2 = _ghost.ramp[1]
			var rs := rd.orthogonal() * float(harbour_cfg().slipway.solid_half)
			var ry := float(harbour_cfg().deck_above_water) + 0.12
			var r0: Vector2 = _ghost.ramp[0]
			var r1 := r0 + rd * 7.0
			two_ghost.call(_v3(r0 - rs, ry), _v3(r0 + rs, ry), _v3(r1 + rs, ry - 2.1), _v3(r1 - rs, ry - 2.1), col)
			var way: Dictionary = _ghost.joins
			if not way.is_empty():
				var wl: PackedVector2Array = way.line
				for k in wl.size() - 1:
					var n0 := (wl[k + 1] - wl[maxi(k - 1, 0)]).normalized().orthogonal() * float(RampJoin.cfg().half)
					var n1 := (wl[mini(k + 2, wl.size() - 1)] - wl[k]).normalized().orthogonal() * float(RampJoin.cfg().half)
					two_ghost.call(_v3(wl[k] - n0, way.ys[k] + 0.2), _v3(wl[k] + n0, way.ys[k] + 0.2), _v3(wl[k + 1] + n1, way.ys[k + 1] + 0.2), _v3(wl[k + 1] - n1, way.ys[k + 1] + 0.2), col)
		if can_turn(str(_ghost.kind)) or _ghost.has("face"):    # the front: a short white bar on the side it faces (turn 0 = towards +z)
			var fwd := Vector2(0, 1).rotated(-int(_ghost.turn) * PI * 0.5)
			var reach := float(svc_half(str(_ghost.kind))[(int(_ghost.turn) + 1) % 2])
			if _ghost.has("face"):                               # R8: the door's side, whichever way it was turned
				fwd = door_dir(str(_ghost.kind), svc_yaw(_ghost))
				var dd: Array = Households.cfg.services[str(_ghost.kind)].get("door", [0, 1])
				reach = float(svc_half(str(_ghost.kind))[0 if absf(float(dd[0])) > 0.5 else 1])
			var fc: Vector2 = (_ghost.at as Vector2) + fwd * (reach + 0.6)
			var side := Vector2(-fwd.y, fwd.x) * 1.2
			mb.quad("ghost", on_it.call(fc - side, lift), on_it.call(fc + side, lift), on_it.call(fc + side + fwd * 0.5, lift), on_it.call(fc - side + fwd * 0.5, lift), Vector3.UP, Color(1, 1, 1, 0.9))
	elif tool == "delete" and _hover_ok:
		var n := plots.nearest(_hover)
		if n.path >= 0 and n.dist < 3.0:
			_ribbon(mb, plots.lines[n.path].pts, hw, 0.1, Color(0.95, 0.15, 0.1, 0.6))
		elif Terraces.some:                                     # K7
			var tw := Terraces.wall_at(_hover)
			if not tw.is_empty():
				terraces().mark(mb, tw, Color(0.95, 0.15, 0.1, 0.9))
		for sp in SaltPans.list:                                # O14
			if SaltPans.covers(sp, _hover):
				salts().mark(mb, sp, Color(0.95, 0.15, 0.1, 0.9))
	if press_house != null and tool == "place":                # O2
		_press_preview(mb)
	var ph = picked_house()
	if ph != null:                                           # the house whose function is being chosen: a bright outline
		var q: Array = whole_outline(ph)   # R10: round the house and its annexes together
		var lift: float = float(ph.get("floor_y", 0.0)) + (0.5 if show_houses else float(Uses.cfg.boxes.base) + float(Uses.cfg.boxes.per_floor) * float(ph.get("floors", 1)) + 0.1)
		for k in q.size():
			var a: Vector2 = q[k]
			var b: Vector2 = q[(k + 1) % q.size()]
			var n := Vector2(-(b - a).y, (b - a).x).normalized() * 0.22
			mb.quad("preview", _v3(a - n, lift), _v3(a + n, lift), _v3(b + n, lift), _v3(b - n, lift), Vector3.UP, Color(1.0, 0.9, 0.2, 0.95))
		mb.box("preview", _v3(ph.c, lift + float(ph.floors) * 3.0 + 4.0 if show_houses else lift + 1.2), Vector3(1.1, 1.1, 1.1), Basis(Vector3.UP, PI / 4) * Basis(Vector3.RIGHT, PI / 4), Color(1.0, 0.9, 0.2, 0.95))
	preview_mi.mesh = mb.commit({"preview": preview_mat, "ghost": ghost_mat})


## O2: the house under the pointer coloured in, as it will be: in the press's colour, or red when it cannot be one.
func _press_preview(mb: MeshBuilder) -> void:
	var H: Dictionary = PressYard.cfg.hover
	var h: Dictionary = press_house[0]
	var no: Array = H.no
	var c := Trades.key_colour(PressYard.USE) if str(press_house[1]) == "" else Color(no[0], no[1], no[2])
	var q: Array = whole_outline(h)
	var y0 := float(h.get("floor_y", 0.0)) - 0.2
	var y1 := y0 + 0.4 + (float(h.get("floors", 1)) * 3.0 if show_houses else float(Uses.cfg.boxes.base) + float(Uses.cfg.boxes.per_floor) * float(h.get("floors", 1)))
	for k in q.size():
		var a: Vector2 = q[k]
		var b: Vector2 = q[(k + 1) % q.size()]
		var n := Vector2(-(b - a).y, (b - a).x).normalized()
		if n.dot((a + b) * 0.5 - (h.c as Vector2)) < 0.0:
			n = -n
		var o := n * 0.12
		mb.quad("ghost", _v3(a + o, y0), _v3(b + o, y0), _v3(b + o, y1), _v3(a + o, y1), Vector3(n.x, 0, n.y), Color(c, float(H.fill)))
		mb.quad("ghost", _v3(a - n * 0.1, y1), _v3(b - n * 0.1, y1), _v3(b + n * 0.3, y1), _v3(a + n * 0.3, y1), Vector3.UP, Color(c, float(H.edge)))


## D1: the ground shaded by the hillside rule while the Cart road tool is picked (scripts/cart_shade.gd): made when first wanted, brought up to date each time.
func _cart_shade_show() -> void:
	if not (cart_mode and tool == "draw" and land == "island" and CartRoads.on):
		if cart_shade:
			cart_shade.visible = false
		return
	if cart_shade == null:
		cart_shade = CartShade.new()
		cart_shade.name = "CartShade"
		add_child(cart_shade)
	cart_shade.lay()
	cart_shade.visible = true


func _no_paving(r: Dictionary, closed: bool) -> Dictionary:
	var P: Dictionary = plots.cfg.lane.get("paving", {})
	if (r.pts as Array).size() < 2:
		return r
	var line := Plots.smooth(r.pts, closed, 0.5)
	for s in services:
		if not Towns.has_piazza(str(s.kind)) or s.has("site"):
			continue
		var inner := PackedVector2Array(Towns.piazza(s.at, -float(P.get("edge", 1.0))))
		if inner.size() < 3:
			continue
		for piece in Geometry2D.intersect_polyline_with_polygon(line, inner):
			var ln := 0.0
			for i in piece.size() - 1:
				ln += piece[i].distance_to(piece[i + 1])
			if ln >= float(P.get("least", 1.0)):
				(r.bad as Array).append([piece[0], piece[piece.size() - 1]])
				r["paving"] = true
	for s in services:                                         # KA3: nor over a quay, one that is being laid as well
		if str(s.kind) != "quay" or not s.has("poly"):
			continue
		for inner in Geometry2D.offset_polygon(PackedVector2Array(s.poly), -float(P.get("edge", 1.0))):
			for piece in Geometry2D.intersect_polyline_with_polygon(line, inner):
				var ln := 0.0
				for i in piece.size() - 1:
					ln += piece[i].distance_to(piece[i + 1])
				if ln >= float(P.get("least", 1.0)):
					(r.bad as Array).append([piece[0], piece[piece.size() - 1]])
					r["quay"] = true
	return r


func _zd_mats() -> void:
	if zd_fill_mat != null:
		return
	zd_fill_mat = StandardMaterial3D.new()
	zd_fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	zd_fill_mat.vertex_color_use_as_albedo = true
	zd_fill_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	zd_fill_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	zd_line_mat = zd_fill_mat.duplicate()
	zd_line_mat.no_depth_test = true                           # the outline lies on the ground and never sinks into a terrace
	zd_line_mat.render_priority = 10
	zd_fill_mi = MeshInstance3D.new()
	zd_fill_mi.name = "PlotDrawFill"
	zd_fill_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(zd_fill_mi)
	zd_line_mi = MeshInstance3D.new()
	zd_line_mi.name = "PlotDrawLines"
	zd_line_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(zd_line_mi)


func _zd_draw_all() -> void:
	_zd_fill_ver = -1
	_zd_draw_fill()
	_zd_draw_lines()


## The highest ground round a spot (so a line never dips under a terrace edge).
func _zd_y(q: Vector2) -> float:
	var y := height(q.x, q.y)
	for o in [Vector2(0.35, 0), Vector2(-0.35, 0), Vector2(0, 0.35), Vector2(0, -0.35)]:
		y = maxf(y, height(q.x + o.x, q.y + o.y))
	return y


## Lightly tinted ground over a zone, in metre squares that follow the ground, cut exactly at its edge.
func _zd_tint(mb: MeshBuilder, poly: PackedVector2Array, holes: Array, col: Color, lift: float) -> void:
	var bb := PlotDraw._bb(poly)
	var s := 1.0
	var x0 := floorf(bb.position.x)
	var z0 := floorf(bb.position.y)
	var nx := int(ceil((bb.end.x - x0) / s))
	var nz := int(ceil((bb.end.y - z0) / s))
	for i in nx:
		for j in nz:
			var a := Vector2(x0 + i * s, z0 + j * s)
			var cell := PackedVector2Array([a, a + Vector2(s, 0), a + Vector2(s, s), a + Vector2(0, s)])
			var c := a + Vector2(s, s) * 0.5
			var skip := false
			for h in holes:
				if Geometry2D.is_point_in_polygon(c, h):
					skip = true
			if skip:
				continue
			var all_in := true
			for q in cell:
				if not Geometry2D.is_point_in_polygon(q, poly):
					all_in = false
					break
			var parts := [cell] if all_in else Geometry2D.intersect_polygons(cell, poly)
			for part in parts:
				var pp: PackedVector2Array = part
				if pp.size() < 3 or Geometry2D.is_polygon_clockwise(pp) != Geometry2D.is_polygon_clockwise(cell):
					continue
				var tri := Geometry2D.triangulate_polygon(pp)
				for t in range(0, tri.size(), 3):
					mb.tri("zfill", _g3(pp[tri[t]], lift), _g3(pp[tri[t + 1]], lift), _g3(pp[tri[t + 2]], lift), Vector3.UP, col)


## The zones' ground (and, from D2, their planned houses): drawn again only when something changed.
func _zd_draw_fill() -> void:
	if not is_inside_tree():
		return
	_zd_mats()
	if _zd_fill_ver == PlotDraw.version:
		return
	_zd_fill_ver = PlotDraw.version
	var mb := MeshBuilder.new()
	if zd_on():
		for zid in PlotDraw.zones:
			var z: Dictionary = PlotDraw.zones[zid]
			if tool == "zone":
				_zd_tint(mb, z.poly, z.holes, PlotDraw.colour("picked_tint" if int(zid) == PlotDraw.picked else "tint"), 0.1)
			for pid in z.houses:
				_zd_house(mb, z.houses[pid])
	zd_fill_mi.mesh = mb.commit({"zfill": zd_fill_mat})
	zd_fill_mi.visible = zd_on() and (tool == "zone" or not PlotDraw.zones.is_empty())
	zd_fill_mi.visible = zd_fill_mi.visible and (show_houses or view == "boxes")


## D2: a planned house as a plain plot: filled, a thin edge, and its front marked (blue while no lane or
## piazza reaches it, D4). No stripes, no line down the middle.
func _zd_house(mb: MeshBuilder, h: Dictionary) -> void:
	var q: Array = h.poly
	var cc: Vector2 = h.c
	var fill := PlotDraw.colour("plot")
	for k in range(1, q.size() - 1):
		mb.tri("zfill", _g3(q[0], 0.13), _g3(q[k], 0.13), _g3(q[k + 1], 0.13), Vector3.UP, fill)
	for x in h.get("annexes", []):
		var xq: Array = x.poly
		for k in range(1, xq.size() - 1):
			mb.tri("zfill", _g3(xq[0], 0.13), _g3(xq[k], 0.13), _g3(xq[k + 1], 0.13), Vector3.UP, Color(fill, fill.a * 0.7))
	var edge := PlotDraw.colour("plot_edge")
	for k in q.size():
		var a: Vector2 = (q[k] as Vector2) + (cc - q[k]).normalized() * 0.12
		var b: Vector2 = (q[(k + 1) % q.size()] as Vector2) + (cc - q[(k + 1) % q.size()]).normalized() * 0.12
		var n := Vector2(-(b - a).y, (b - a).x).normalized() * 0.06
		mb.quad("zfill", _g3(a - n, 0.15), _g3(a + n, 0.15), _g3(b + n, 0.15), _g3(b - n, 0.15), Vector3.UP, edge)
	if q.size() >= 2:                                         # the front: a broad bar just inside its first side
		var a: Vector2 = q[0]
		var b: Vector2 = q[1]
		var inn := Vector2(-(b - a).y, (b - a).x).normalized()
		if inn.dot(cc - (a + b) * 0.5) < 0.0:
			inn = -inn
		var t := (b - a).normalized() * 0.3
		var col := PlotDraw.colour("front_noroad" if not bool(h.get("road", true)) else "front")
		mb.quad("zfill", _g3(a + t + inn * 0.15, 0.17), _g3(b - t + inn * 0.15, 0.17), _g3(b - t + inn * 0.65, 0.17), _g3(a + t + inn * 0.65, 0.17), Vector3.UP, col)


## A line on the ground, `w` metres wide, dashed (`on` and `gap` metres) or not.
func _zd_line(mb: MeshBuilder, pts: PackedVector2Array, w: float, col: Color, on := 0.0, gap := 0.0, lift := 0.15, closed := false) -> void:
	var q := pts.duplicate()
	if closed and q.size() > 2:
		q.append(q[0])
	var run := 0.0
	var step := maxf(0.4, w * 2.0)
	for i in q.size() - 1:
		var a := q[i]
		var b := q[i + 1]
		var L := a.distance_to(b)
		if L < 0.01:
			continue
		var t := (b - a) / L
		var n := Vector2(-t.y, t.x) * (w * 0.5)
		var k := int(ceil(L / step))
		for j in k:
			var p0 := a + t * (L * j / k)
			var p1 := a + t * (L * (j + 1) / k)
			var mid := run + L * (j + 0.5) / k
			if on > 0.0 and fmod(mid, on + gap) > on:
				continue
			var y0 := _zd_y(p0) + lift
			var y1 := _zd_y(p1) + lift
			mb.quad("zline", _v3(p0 - n, y0), _v3(p0 + n, y0), _v3(p1 + n, y1), _v3(p1 - n, y1), Vector3.UP, col)
		run += L


func _zd_disc(mb: MeshBuilder, p: Vector2, r: float, col: Color, lift := 0.2) -> void:
	var y := _zd_y(p) + lift
	var c := _v3(p, y)
	var m := 14
	for k in m:
		var a := TAU * k / m
		var b := TAU * (k + 1) / m
		mb.tri("zline", c, _v3(p + Vector2(cos(a), sin(a)) * r, y), _v3(p + Vector2(cos(b), sin(b)) * r, y), Vector3.UP, col)


## The outline being drawn (dashed, with the line to the pointer), the picked zone's outline and dots, and
## where the pointer snaps. Widths in screen points, so they look the same at every zoom.
func _zd_draw_lines() -> void:
	if not is_inside_tree():
		return
	_zd_mats()
	_zd_draw_fill()
	var mb := MeshBuilder.new()
	if zd_on() and tool == "zone":
		var rings := zd_rings()
		var focus: Vector2 = _hover
		var d := PlotDraw.drawing
		if not d.is_empty():
			focus = d[-1].p
		elif PlotDraw.picked >= 0 and PlotDraw.zones.has(PlotDraw.picked):
			focus = PlotDraw.zones[PlotDraw.picked].at
		var mpp := 1.0 / _zd_ppm(focus)
		var lc := PlotDraw.colour("line" if PlotDraw.snap_on else "line_off")
		var dark := Color(0.17, 0.13, 0.09, 0.85)
		if not d.is_empty():
			var o := PlotDraw.outline(d, rings, false)
			_zd_line(mb, o, mpp * 5.0, dark, 0.0, 0.0, 0.14)
			_zd_line(mb, o, mpp * 3.0, lc, mpp * 11.0, mpp * 7.0, 0.16)
			if not zd_hover.is_empty() and zd_drag < 0:
				var to := PlotDraw.link(d[-1], zd_hover, rings)
				_zd_line(mb, to, mpp * 2.0, Color(lc, 0.75), mpp * 8.0, mpp * 7.0, 0.16)
				if d.size() >= 2:
					var back := PlotDraw.link(zd_hover, d[0], rings)
					_zd_line(mb, back, mpp * 1.5, Color(lc, 0.4), mpp * 6.0, mpp * 9.0, 0.16)
				var shape := PlotDraw.outline(d + [zd_hover], rings)
				if shape.size() >= 3:
					_zd_preview_tint(mb, shape)
		for zid in PlotDraw.zones:
			var z: Dictionary = PlotDraw.zones[zid]
			var mine := int(zid) == PlotDraw.picked
			_zd_line(mb, z.poly, mpp * (3.0 if mine else 2.0), Color(1, 1, 1, 0.95 if mine else 0.55), mpp * 11.0, mpp * 7.0, 0.15, true)
		for i in _zd_dots().size():
			var p: Vector2 = _zd_dots()[i].p
			var first := i == 0 and not d.is_empty()
			_zd_disc(mb, p, mpp * 7.0, dark, 0.2)
			_zd_disc(mb, p, mpp * 5.0, PlotDraw.colour("dot_first" if first else "dot"), 0.22)
		if not zd_hover.is_empty():
			var snapped := str(zd_hover.ring) != ""
			_zd_disc(mb, zd_hover.p, mpp * (6.0 if snapped else 3.5), dark, 0.24)
			_zd_disc(mb, zd_hover.p, mpp * (4.0 if snapped else 2.0), PlotDraw.colour("snap") if snapped else Color.WHITE, 0.26)
	zd_line_mi.mesh = mb.commit({"zline": zd_line_mat})
	zd_line_mi.visible = zd_on() and tool == "zone"
	if game_ui:
		game_ui.zone_buttons_place()


func _zd_preview_tint(mb: MeshBuilder, shape: PackedVector2Array) -> void:
	var key := str(shape) + _zd_key()
	if key != _zd_prev_key:
		_zd_prev_key = key
		_zd_prev_pieces = PlotDraw.cut(shape, zd_obstacles())
	for pc in _zd_prev_pieces:
		var tri := Geometry2D.triangulate_polygon(pc.poly)
		var col := PlotDraw.colour("tint")
		for t in range(0, tri.size(), 3):
			var a: Vector2 = pc.poly[tri[t]]
			var b: Vector2 = pc.poly[tri[t + 1]]
			var c: Vector2 = pc.poly[tri[t + 2]]
			mb.tri("zline", _v3(a, _zd_y(a) + 0.12), _v3(b, _zd_y(b) + 0.12), _v3(c, _zd_y(c) + 0.12), Vector3.UP, Color(col, col.a * 0.7))


func _zd_spot_draw(sc: PackedVector2Array, bb: Rect2, mouse: Vector2) -> Vector2:
	var vs := get_viewport().get_visible_rect().size
	var g := bb.grow(75.0)
	var cands := [g.position, Vector2(g.get_center().x, g.position.y), Vector2(g.end.x, g.position.y), Vector2(g.end.x, g.get_center().y),
		g.end, Vector2(g.get_center().x, g.end.y), Vector2(g.position.x, g.end.y), Vector2(g.position.x, g.get_center().y)]
	var n := sc.size()
	var mid := (sc[0] + sc[n - 1]) * 0.5
	var c := Vector2.ZERO
	for q in sc:
		c += q / float(n)
	var drawn := (sc[0] - sc[n - 1]).orthogonal().normalized()   # from the open side to the drawn side
	if drawn.dot(c - mid) < 0.0:
		drawn = -drawn
	var from := float(PlotDraw.cfg.buttons_from_px)
	var best := -1
	var bs := -INF
	for i in cands.size():
		var cc := Vector2(clampf(cands[i].x, 100.0, vs.x - 100.0), clampf(cands[i].y, 70.0, vs.y - 190.0))
		cands[i] = cc
		var d := INF
		for k in n:
			d = minf(d, Geometry2D.get_closest_point_to_segment(cc, sc[k], sc[(k + 1) % n]).distance_to(cc))
		if Geometry2D.is_point_in_polygon(cc, sc):
			d = 0.0
		var dm := cc.distance_to(mouse)
		var behind := drawn.dot(cc - mid)
		if i == _zd_spot_at and _zd_spot_shown.x > -1e4 and d >= from and behind > 0.0:
			return cc                                                # it stands well where it is
		var score := behind if d >= from and dm >= float(PlotDraw.cfg.buttons_mouse_px) else minf(d, dm) - 1e5
		if score > bs:
			bs = score
			best = i
	_zd_spot_at = best
	return cands[best]


func _f2_begin() -> void:
	_f2_this = []
	var geo := PackedStringArray()
	var life := PackedStringArray()
	var shape := 0                                            # O4: the same without the number of storeys
	for h in plots.houses:
		var g := "%s|%s|%s|%s|%s|%s|%s|%s|%s" % [house_id(h), str(h.get("kind", "")), str(h.get("poly", [])), str(h.get("floor_y", 0.0)), str(h.get("faces", [])), str(h.get("local", [])), str(h.get("yaw", 0.0)), str(h.has("cottage")), str(h.get("floors", 0))]
		geo.append(g)
		shape = hash([shape, g.left(g.rfind("|"))])
		life.append(g + "|%s|%s|%s" % [str(h.get("use", "")), str(h.get("seed", 0)), str(h.get("key", ""))])
	if OS.get_cmdline_user_args().has("--f2why"):
		var cur := {}
		for g in geo:
			cur[g.get_slice("|", 0) + g.get_slice("|", 1)] = g
		var was: Dictionary = get_meta("f2_geo", {})
		for k in cur:
			if was.has(k) and was[k] != cur[k]:
				var a: PackedStringArray = str(was[k]).split("|")
				var b: PackedStringArray = str(cur[k]).split("|")
				for i in mini(a.size(), b.size()):
					if a[i] != b[i]:
						print("F2 geo: house %s field %d: %s -> %s" % [k, i, a[i].left(60), b[i].left(60)])
			elif not was.has(k) and not was.is_empty():
				print("F2 geo: new house " + k)
		set_meta("f2_geo", cur)
		var svs := []
		for sv in services:
			svs.append(var_to_str(sv).md5_text())
		var was_s: Array = get_meta("f2_svc", [])
		for i in mini(svs.size(), was_s.size()):
			if svs[i] != was_s[i]:
				print("F2 svc: %s changed: %s" % [str(services[i].kind), var_to_str(services[i]).left(200)])
		set_meta("f2_svc", svs)
	var places := []                                          # where each placed thing stands and how big (not its day's state)
	for sv in services:
		places.append([str(sv.kind), sv.at, sv.get("y", 0.0), sv.get("pad_y", 0.0), sv.get("turn", 0), sv.get("dir", null), sv.get("size", null), sv.has("site"), sv.get("house", null), sv.get("pts", null), sv.get("off", null),
			sv.get("piazza_r", 0.0), sv.get("piazza_poly", null)])       # G3: a piazza made bigger: the hill is cut away under the new paving at once (its grass lay over it until the level changed)
	places.append_array(gaps().marks())                       # N14, N15: filled gaps
	marks.gather(geo, life, places)                           # V3: the same for each island by itself
	_f2_sig = {"geo": "\n".join(geo).md5_text(), "shape": shape, "life": "\n".join(life).md5_text(), "places": str(hash(places)),
		"lanes": str(hash(plots.paths)) + str(hash(lane_ys)), "svc": str(hash(services_still())) + str(services.filter(HarbourSite.is_one).map(harbour_sites().key)),
		"look": "%s|%s|%s|%s|%s|%s" % [str(show_houses), view, str(hill), str(maps_rect()), str(Palette.idx), str(StoneRun.on("hill")) + str(walls_near)]}


## FS1: the ground round placed buildings, worked out before anything is drawn (scripts/place_ground.gd); what is drawn from the places then knows of it.
func _place_ground() -> void:
	var since := pace.drops()
	await gaps().round.work()
	if since != pace.drops() or _f2_sig.is_empty():
		return
	var by := {}
	for m in gaps().round.marks():
		(by.get_or_add(PlotField.isle_at(m[1]), []) as Array).append(m)
	if by.is_empty():
		return
	_f2_sig["places"] = str(hash([_f2_sig.places, by]))
	for k in by:
		marks._isle(k).places = hash([marks.by[k].places, by[k]])


func _f2_skip(step: String, key: String) -> bool:
	if not _f2_read:
		_f2_read = true
		Play.ready()
		f2_on = bool(Play.cfg.get("redraw_skip", {}).get("on", true))
	if not f2_on or _f2_checking or OS.get_cmdline_user_args().has("--noredrawskip"):
		_f2_keys[step] = key
		_f2_ran[step] = int(_f2_ran.get(step, 0)) + 1
		return false
	if OS.get_cmdline_user_args().has("--f2why") and _f2_keys.has(step) and _f2_keys[step] != key:
		var o: PackedStringArray = str(_f2_keys[step]).split("|")
		var nw: PackedStringArray = key.split("|")
		var diff := []
		for i in mini(o.size(), nw.size()):
			if o[i] != nw[i]:
				diff.append(i)
		print("F2: %s drawn again: parts %s of its key changed" % [step, str(diff)])
	if _f2_keys.get(step, "") == key:
		_f2_skipped[step] = int(_f2_skipped.get(step, 0)) + 1
		_f2_this.append(step)
		return true
	_f2_keys[step] = key
	_f2_doing = step                                          # (V3: forgotten again if the step is cut off in the middle)
	_f2_ran[step] = int(_f2_ran.get(step, 0)) + 1
	return false


func _f2_key_uphill(all := true) -> String:
	var laid := hash(Levelling.pads.filter(func(q): return q.has("begun"))) if all else 0   # W1: the hill is not drawn under what is laid of a quay
	return "%s|%s|%s|%s|%d" % [_f2_sig.geo, _f2_sig.lanes, _f2_sig.places, _f2_sig.look + str(ramps().made_key()) + "/" + str(_lane_edges_key()), laid]


func _f2_keep_uphill() -> void:
	_f2_uphill_keep = {}
	for h in plots.houses:
		_f2_uphill_keep[house_id(h) + "|" + str(h.get("kind", "")) + "|" + str(h.c)] = {"buried": (h.get("buried", {}) as Dictionary).duplicate(true), "doors": (h.get("doors", {}) as Dictionary).duplicate(true)}


func _f2_restore_uphill() -> void:
	for h in plots.houses:
		var k: String = house_id(h) + "|" + str(h.get("kind", "")) + "|" + str(h.c)
		var kept: Dictionary = _f2_uphill_keep.get(k, {"buried": {}, "doors": {}})
		h["buried"] = (kept.buried as Dictionary).duplicate(true)
		h["doors"] = (kept.doors as Dictionary).duplicate(true)


func _f2_key_lanes() -> String:
	var fronts := []
	for h in plots.houses:
		if str(h.get("kind", "")) != "annex" and h.has("path"):
			fronts.append([int(h.path), h.m, int(h.get("level", 1))])
	if StoneRun.on("stone"):                                   # S2: what lies beside a lane decides where its edging and walls run
		fronts.append([plots.wedges, plots.houses.map(func(h): return h.poly), true])
		if not gaps().Fills.all().is_empty():                  # N14, N15: nothing grows at a lane's edge on the floor of a filled gap
			fronts.append(gaps().Fills.all().map(func(g): return [g.floors, g.steps]))      # (FS1: all of them: what is strewn beside a flight of steps looks further than a lane's edge)
	return "%s|%s|%s|%s" % [str(hash([plots.lines, lane_ys, fronts])), str(hash(pads_still())), _f2_sig.look, str(hash(Play.cfg.get("lane_surface", {}))) + str(ramps().made_key()) + "/" + str(_lane_edges_key())]


## KA3: all that lies beside the lanes' edges, as one number.
func _lane_edges_key() -> int:
	if not hill:
		return 0
	var met: Meets = meets()
	return hash(range(plots.lines.size()).map(func(li: int) -> int: return met.edge_key(met.number(li))))


func _f2_key_yards() -> String:
	return "%s|%s|%s|%s|%s" % [_f2_key_uphill(false), str(hash(yards)), str(hash(plots.wedges)), str(hash(_lane_looks)), _f2_sig.life]


func _f2_key_life() -> String:
	return "%s|%s|%s|%s|%s|%s" % [_f2_sig.life, _f2_sig.lanes, _f2_sig.places, _f2_sig.look, str(hash(yards)), str(_cut_still if _cut_still != 0 else hash(cut))]


func _f2_key_buildings() -> String:
	var stalls := []                                          # what a stall shows: empty, a little (from 1), some (from 5), full (from 8)
	for st in trade.get("stalls", []):
		var n := int(st.get("stock", 0))
		stalls.append([int(st.get("service", -1)), 0 if n <= 0 else (1 if n < 5 else (2 if n < 8 else 3))])
	var levels := []
	for tid in Towns.ids():
		levels.append([tid, Towns.book(tid).get("level", 0)])
	return "%s|%s|%s|%s|%s|%s|%s" % [_f2_sig.svc, _f2_sig.look, str(_well_looks()), str(hash(stalls)), _f2_sig.lanes, str(hash(Chart.seen)), str(hash(levels)) + str(Ramps.version) + "/" + str(fronts_sig())]


func _f2_key_ground() -> String:
	# v1.273: the trodden ground, plants and trees follow the shapes on the ground, not who lives there or how high a house is
	var shapes := []
	for h in plots.houses:
		shapes.append([str(h.kind), h.poly])
	return "%s|%s|%s|%s|%s|%s" % [str(hash(shapes)), _f2_sig.lanes, _f2_sig.places, _f2_sig.look, str(_cut_still if _cut_still != 0 else hash(cut)), str(hash(yards)) + str(ramps().drawn_key()) + str(hash(presses().rounds()))]   # (O2: a mill in the open; R2: a ramp down to open ground)


## A digest of what a node draws: its meshes' points and colours, and every child's place.
func _f2_digest(n: Node) -> String:
	var parts := PackedStringArray()
	var walk := func(self_fn: Callable, x: Node) -> void:
		if x is MeshInstance3D and (x as MeshInstance3D).mesh != null:
			var m: Mesh = (x as MeshInstance3D).mesh
			parts.append(m.resource_path if m.resource_path != "" else _f2_mesh(m))   # (a model from a file never changes)
		if x is MultiMeshInstance3D and (x as MultiMeshInstance3D).multimesh != null:
			var mm: MultiMesh = (x as MultiMeshInstance3D).multimesh
			parts.append("%d/%d/%d" % [mm.instance_count, mm.visible_instance_count, hash(mm.buffer)])   # (without a window Godot keeps no places: 0 here)
		if x is Node3D and x != n:                             # (not its name: Godot renames a new node while the old one is still going)
			parts.append(x.get_class() + str((x as Node3D).transform) + str((x as Node3D).visible) + x.scene_file_path)
		for c in x.get_children():
			if not c.is_queued_for_deletion():
				self_fn.call(self_fn, c)
	walk.call(walk, n)
	parts.sort()                                              # (the order things hang in does not matter)
	return "\n".join(parts).md5_text()


## A mesh made in code: its points, colours and picture places, as one number for each surface.
func _f2_mesh(m: Mesh) -> String:
	var out := ""
	for i in m.get_surface_count():
		var d := RenderingServer.mesh_get_surface(m.get_rid(), i)
		out += "%d/%d/%d " % [int(d.get("vertex_count", 0)), hash(d.get("vertex_data", 0)), hash(d.get("attribute_data", 0))]
	return out


func _f2_outputs() -> Dictionary:
	var gc := get_parent().get_node_or_null("GroundCover") if get_parent() else null
	var out := {
		"lanes": _f2_digest(lanes_mi),
		"yards": _f2_digest(yards_mi),
		"life": _f2_digest(life_mi) + _f2_digest(life_props),
		"buildings": _f2_digest(services_node),
	}
	if gc != null:
		out["ground_plants"] = _f2_digest(gc)
		out["ground_wear"] = str(hash(gc.get("_wear")))
	var tr := get_parent().get_node_or_null("IslandTrees") if get_parent() else null
	if tr != null:
		out["ground_trees"] = _f2_digest(tr)
	out["uphill_yards"] = str(hash(yards))
	out["uphill_cut"] = str(hash(cut)) + "/" + str(hash(dug))
	out["uphill_houses"] = str(hash(plots.houses.map(func(h): return [h.get("buried", {}), h.get("doors", {})])))
	return out


static func f2_every() -> int:
	if _f2_every < 0:
		_f2_every = 0
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--redrawcheck"):
				_f2_every = maxi(1, int(a.trim_prefix("--redrawcheck").trim_prefix("=")))
	return _f2_every


## Is this rebuild one that is drawn again as a whole?
func _f2_whole() -> bool:
	return f2_every() > 0 and _f2_no % f2_every() == 0


func houses_stale() -> Array:
	var out := []
	if not show_houses:
		return out
	var want := {}
	for h in plots.houses:
		want[h.key] = h
	for key in house_nodes:
		if not want.has(key):
			out.append("a house that is gone still stands (%s)" % str(key).left(60))
	for key in want:
		var h: Dictionary = want[key]
		f2_houses += 1
		var at := "%d, %d" % [roundi(h.m.x), roundi(h.m.y)]
		if not house_nodes.has(key):
			out.append("the house at %s is not drawn" % at)
			continue
		if not (house_nodes[key] as Node3D).visible and _site_for(house_id(h)) == null:
			out.append("the house at %s is hidden, with no building site" % at)
		if h.has("cottage"):                                    # (a ready-made model: its label holds all that it is made of)
			continue
		var was: Dictionary = house_drawn[key].spec
		var now := house_spec(h.duplicate(), key, int(house_drawn[key].avoid))
		if str(was) != str(now):
			var what := {}
			for k in now:
				if str(was.get(k)) != str(now[k]):
					what[SPEC_WORDS.get(k, "pieces")] = true
			for k in was:
				if not now.has(k):
					what[SPEC_WORDS.get(k, "pieces")] = true
			out.append("the house at %s (%s) shows an old %s" % [at, str(h.use), ", ".join(what.keys())])
	return out


## --redrawcheck: after a rebuild, look at the houses, then draw every step again with nothing skipped and compare.
func _f2_check() -> void:
	if _f2_checking or f2_every() == 0:
		return
	for t in houses_stale():
		f2_faults.append(t)
		print("Redraw check: %s (rebuild %d, %s)" % [t, FreezeLog._redraws, str(get_meta("f2_label", ""))])
	if not _f2_whole():
		return
	_f2_checking = true
	if terrace_view != null:
		var walls := walls_near
		terrace_view.all_now()                                # K7: a wall pulled down draws the town again before its own ground, plants and trees have followed, some pictures later
		if walls_near != walls:                               # N26: (and the earth that closes the cuts beside it, which on_new_ground() has put last in the row)
			var all := pace.whole(0)
			_cut_out()
			pace.whole(all)
	var a := _f2_outputs()                                    # at once, in the same rebuild (nodes on their way out are not counted)
	var till := pace.whole(0)                                 # (V3: all of it now, not in pieces)
	_uphill()
	_draw_lanes()
	_draw_yards()
	_draw_life()
	services_changed()
	if after_refresh.is_valid():
		after_refresh.call()
	var b := _f2_outputs()
	_f2_checking = false
	pace.whole(till)
	for k in a:
		if str(a[k]) != str(b.get(k, "")):
			f2_faults.append("%s differs after rebuild %d" % [k, FreezeLog._redraws])
			print("Redraw check: %s DIFFERS (rebuild %d, %s; skipped this time: %s)" % [k, FreezeLog._redraws, str(get_meta("f2_label", "")), str(_f2_this)])
	_f2_keep_uphill()
