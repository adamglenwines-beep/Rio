@abstract
extends "res://scripts/field/field_shore.gd"
## The field: the harbour (F3). What is built at the shore: docks, dockhouses, piers and quays, where they fit, what they cost and how they are drawn. Breakwalls and boat ramps: field_shore.gd.
## Part of PlotField: see field_base.gd.

## Metres from a house to the sea (INF if there is none within trades.json -> boats.search),
## found by looking outward in rings for ground under the water. Kept per plan.
var _shore_at := {}
var _shore_pads := 0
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
