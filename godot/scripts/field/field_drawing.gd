@abstract
extends "res://scripts/field/field_buildings.gd"
## The field: what is drawn over the town (F3). The outlines and colours of a plan, the plots, the preview of what is being drawn, drawn plots, the reach view,
## the marks over houses, and the drawing of only what changed, with its check (F2).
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
## M6: a small marker over each ready house.
var _ready_marks: Node3D = null
var _ready_seen := 0
var _ready_lack := ""                   # WHY2: what is missing for every one of them (ready_words)
var _ready_told := ""                   # and what it said was missing the last time
var marks_held := false                  # N6: Shift is down (plot_field.gd _process reads the key)
## ---- Plan G1 (v1.204): changing suggested plots by hand. Rules and state in plot_edit.gd; this is the
## tool's input, its drawing, and the cheap re-plan after each change.
var edit_mi: MeshInstance3D
var cart_shade: CartShade = null       # the green / amber / red shading of the ground, shown while the tool is picked
var zd_line_mi: MeshInstance3D
var zd_fill_mat: StandardMaterial3D
var zd_line_mat: StandardMaterial3D
var _zd_fill_ver := -1
## While drawing: the free ground the shape would get, lightly tinted (houses only come after the tick).
var _zd_prev_key := ""
var _zd_prev_pieces := []
var _zd_spot_at := -1                                          # which of the eight places round the shape
var _f2_doing := ""                      # V3: the step being drawn just now
var _f2_skipped := {}                    # step -> times skipped
var _f2_ran := {}                        # step -> times drawn
var _f2_uphill_keep := {}                # house id -> {"buried", "doors"} as _uphill left them
var _f2_this := []                       # the steps skipped in the latest rebuild
static var _f2_every := -1               # --redrawcheck: how many rebuilds to one that is drawn again as a whole (0 = no check)
var f2_houses := 0                       # houses looked at by the check so far
## A5: every house, held against what it should be now. What a house is built from (house_spec) holds all of it that shows: outline, height,
## wall colour, wealth, stone, roof, doors and other pieces. It was kept when the house was drawn (house_drawn), so nothing has to be built to
## compare. Returns the faults in words.
const SPEC_WORDS := {"footprint": "outline", "pos": "place", "rot": "place", "base_y": "place", "floors": "height", "eaves": "height", "wealth": "wealth",
	"tint": "wall colour", "ground_tint": "wall colour", "trim": "trim", "shutter": "shutters", "stone_tint": "stone", "bare_tint": "stone", "mat_roof": "roof"}


## M6: the marks over the houses that are ready to move up. N6: with the picture of the house's trade, and hidden until they are asked for (_look_marks).
func _draw_ready_marks() -> void:
	if _ready_marks != null:
		_ready_marks.queue_free()
		_ready_marks = null
	if Upgrades.ready.is_empty():                             # (a house that moves up by itself is never on this list)
		_ready_seen = 0
		_ready_told = ""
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
		var said := ready_words()                               # WHY2: that something is missing is said once, not for every house (players learnt to ignore it)
		var none := str(_ready_lack)
		if none == "" or none != _ready_told:
			game_ui.toast(said)
		_ready_told = none
	_ready_seen = n


## WHY2: "ready" says that the families have what their level asks for. Whether the town can pay for it is another matter: how many of them it can, or what is missing for even one.
func ready_words() -> String:
	WhyGo.ready()
	var W: Dictionary = WhyGo.cfg.materials
	var n := Upgrades.ready.size()
	var left := {}                                             # town -> [purse, stock], less what the ones before it take
	var can := 0
	var least := []
	for id in Upgrades.ready:
		var P := upgrade_price(str(id), int(Upgrades.ready[id].level))
		var tid := int(house_town.get(id, 0))
		if not left.has(tid):
			left[tid] = [int(Towns.book(tid).purse), (Towns.book(tid).stock as Dictionary).duplicate()]
		var goods := WhyGo.lacking(P.cost, left[tid][1], int(P.coin), int(left[tid][0]))
		if goods.is_empty() and (str(P.short) == "" or can > 0):
			can += 1
			left[tid][0] -= int(P.coin)
			for g in P.cost:
				left[tid][1][g] = int(left[tid][1].get(g, 0)) - int(P.cost[g])
		elif not goods.is_empty() and (least.is_empty() or goods.size() < least.size()):
			least = goods
	_ready_lack = ",".join(least) if can == 0 else ""
	if can >= n or can == 0 and least.is_empty():
		return str(Upgrades.cfg.words.ready) % [n, " is" if n == 1 else "s are"]
	if can == 0:
		return str(W.ready) % [n, "" if n == 1 else "s", WhyGo.names(least), "is" if least.size() == 1 else "are"]
	return str(W.ready_some) % [n, "" if n == 1 else "s", can]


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
	var show: Array = (V.needs if reach_view == "all" else [reach_view]).filter(func(n): return not Households.drops(str(n)))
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
	for key in _houses_aside:
		(_houses_aside[key][0] as Node).queue_free()
	_houses_aside = {}
	house_nodes.clear()
	house_drawn.clear()
	_sync_houses()
	if palette_changed.is_valid():
		palette_changed.call()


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
	own_plots().preview(mb)                                   # YARD1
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
	decor().preview()                                         # DECO1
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
		if can_turn(str(_ghost.kind)) or _ghost.has("face"):    # the front: a short green bar on the side it faces (turn 0 = towards +z; DEMO-ENTRY)
			var fwd := Vector2(0, 1).rotated(-int(_ghost.turn) * PI * 0.5)
			var reach := float(svc_half(str(_ghost.kind))[(int(_ghost.turn) + 1) % 2])
			if _ghost.has("face"):                               # R8: the door's side, whichever way it was turned
				fwd = door_dir(str(_ghost.kind), svc_yaw(_ghost))
				var dd: Array = Households.cfg.services[str(_ghost.kind)].get("door", [0, 1])
				reach = float(svc_half(str(_ghost.kind))[0 if absf(float(dd[0])) > 0.5 else 1])
			var fc: Vector2 = (_ghost.at as Vector2) + fwd * (reach + 0.6)
			var side := Vector2(-fwd.y, fwd.x) * 1.2
			mb.quad("ghost", on_it.call(fc - side, lift), on_it.call(fc + side, lift), on_it.call(fc + side + fwd * 0.5, lift), on_it.call(fc - side + fwd * 0.5, lift), Vector3.UP, PlotDraw.colour("front"))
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
	cart_shade.visible = true
	cart_shade.lay(not soon())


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
	var was = _zd_ys.get(q)                                     # PLOT1: with ten shapes planned, their outlines took 70 ms at every move of the pointer
	if was != null:
		return was
	var y := height(q.x, q.y)
	for o in [Vector2(0.35, 0), Vector2(-0.35, 0), Vector2(0, 0.35), Vector2(0, -0.35)]:
		y = maxf(y, height(q.x + o.x, q.y + o.y))
	if _zd_ys.size() > 30000:
		_zd_ys.clear()
	_zd_ys[q] = y
	return y


var _zd_ys := {}                 # spot -> what _zd_y said, until the ground changes (a levelled place, a terrace)
var _zd_ys_of := 0
func _zd_ys_check() -> void:
	var now := hash([Levelling.pads, Terraces.walls, services.size()])
	if now != _zd_ys_of:
		_zd_ys_of = now
		_zd_ys = {}


## Lightly tinted ground over a zone, in metre squares that follow the ground, cut exactly at its edge.
func _zd_tint(mb: MeshBuilder, poly: PackedVector2Array, holes: Array, col: Color, lift: float) -> void:
	var bb := PlotDraw._bb(poly)
	var s := 1.0
	var x0 := floorf(bb.position.x)
	var z0 := floorf(bb.position.y)
	var nx := int(ceil((bb.end.x - x0) / s))
	var nz := int(ceil((bb.end.y - z0) / s))
	var ys := {}                                                # PLOT1: a corner's height is asked for once, not by each of its squares
	var g3 := func(q: Vector2) -> Vector3:
		if not ys.has(q):
			ys[q] = height(q.x, q.y) + lift
		return Vector3(q.x, ys[q], q.y)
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
					mb.tri("zfill", g3.call(pp[tri[t]]), g3.call(pp[tri[t + 1]]), g3.call(pp[tri[t + 2]]), Vector3.UP, col)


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
			if singles().pulling(int(zid)):                        # PLOT1: it is drawn as it would be now
				continue
			if tool == "zone":
				_zd_tint(mb, z.poly, z.holes, PlotDraw.colour("picked_tint" if int(zid) == PlotDraw.picked else "tint"), 0.1)
			for pid in z.houses:
				if tool == "zone" and show_houses and singles().one(int(zid)) and bool(z.houses[pid].get("road", true)):
					continue                                             # (PLOT1: the house itself stands there; without a lane its yellow front is still wanted)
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
		var yw := NAN                                            # PLOT1: the height where the last piece ended, so that it is not asked for twice
		for j in k:
			var p0 := a + t * (L * j / k)
			var p1 := a + t * (L * (j + 1) / k)
			var mid := run + L * (j + 0.5) / k
			if on > 0.0 and fmod(mid, on + gap) > on:
				yw = NAN
				continue
			var y0 := _zd_y(p0) + lift if is_nan(yw) else yw
			var y1 := _zd_y(p1) + lift
			yw = y1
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
	_zd_ys_check()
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
		singles().draw(mb, mpp)                                  # PLOT1
		if not d.is_empty() and not (singles().on() and not singles().corners().is_empty()):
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
			if singles().pulling(int(zid)):
				continue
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
		life.append(g + "|%s|%s|%s" % [str(h.get("use", "")), str(h.get("seed", 0)), str(h.get("plain_key", h.get("key", "")))])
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
		"land": "%s|%s|%s|%s" % [str(hill), str(maps_rect()), str(Palette.idx), str(StoneRun.on("hill")) + str(walls_near)]}   # (tool stops: what the hill, the lanes and the yards go by: they are the same whether the houses or the boxes are shown)
	_f2_sig["look"] = "%s|%s|%s" % [str(show_houses), view, _f2_sig.land]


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
	return "%s|%s|%s|%s|%d" % [_f2_sig.geo, _f2_sig.lanes, _f2_sig.places, _f2_sig.land + str(ramps().made_key()) + "/" + str(_lane_edges_key()), laid]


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
	return "%s|%s|%s|%s" % [str(hash([plots.lines, lane_ys, fronts])), str(hash(pads_still())), _f2_sig.land, str(hash(Play.cfg.get("lane_surface", {}))) + str(ramps().made_key()) + "/" + str(_lane_edges_key())]


## KA3: all that lies beside the lanes' edges, as one number.
func _lane_edges_key() -> int:
	if not hill:
		return 0
	var met: Meets = meets()
	return hash(range(plots.lines.size()).map(func(li: int) -> int: return met.edge_key(met.number(li))))


func _f2_key_yards() -> String:
	return "%s|%s|%s|%s|%s" % [_f2_key_uphill(false), str(hash(yards)), str(hash(plots.wedges)), str(hash(_lane_looks)), _f2_sig.life]


## The things in the yards. Tool stops: in the boxes view they wait unseen, as the houses do.
func _life_step() -> void:
	life_mi.visible = show_houses
	life_props.visible = show_houses
	if show_houses and not _f2_skip("life", _f2_key_life()):
		await _draw_life()


func _f2_key_life() -> String:
	return "%s|%s|%s|%s|%s|%s" % [_f2_sig.life, _f2_sig.lanes, _f2_sig.places, _f2_sig.land, str(hash(yards)), str(_cut_still if _cut_still != 0 else hash(cut))]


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
	return "%s|%s|%s|%s|%s|%s" % [str(hash(shapes)), _f2_sig.lanes, _f2_sig.places, _f2_sig.land, str(_cut_still if _cut_still != 0 else hash(cut)), str(hash(yards)) + str(ramps().drawn_key()) + str(hash(presses().rounds()))]   # (O2: a mill in the open; R2: a ramp down to open ground)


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
	for t in houses_stale() + spots_stale():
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
