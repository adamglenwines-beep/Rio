class_name PlotField
extends Node3D
## The path-drawing test field (v1.18): draws the lanes, yards and houses that scripts/plots.gd
## works out, and turns mouse clicks and buttons into calls on it. All the rules are in
## plots.gd and data/plots.json; this file only draws and listens.
##
## Mouse: a click (press and release without dragging) adds a point; the camera is turned with
## the middle button or Q/E (v1.21). Double-click, right-click or Enter finishes the path; Backspace takes back the last
## point; Esc gives up the path being drawn.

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

var plots := Plots.new()
var mats := {}
var build_house: Callable                   # (spec: Dictionary) -> Node3D, supplied by main.gd
var cam: Camera3D
var tool := "draw"                          # draw / delete
var drawing := []                           # the points clicked so far (Vector2)
var show_houses := true
var house_nodes := {}                       # key -> Node3D
var lanes_mi := MeshInstance3D.new()
var yards_mi := MeshInstance3D.new()
var plots_mi := MeshInstance3D.new()
var preview_mi := MeshInstance3D.new()
var preview_mat := StandardMaterial3D.new()
var flat_mat := StandardMaterial3D.new()
var status: Label
var draw_btn: Button
var delete_btn: Button
var view_btn: Button
var fill_btn: Button
var _press := Vector2.ZERO
var _press_button := 0
var _double := false
var _hover := Vector2.ZERO
var _hover_ok := false


func _ready() -> void:
	name = "Field"
	for mi in [yards_mi, lanes_mi, plots_mi, preview_mi]:
		add_child(mi)
	preview_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	preview_mat.vertex_color_use_as_albedo = true
	preview_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	preview_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	flat_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flat_mat.vertex_color_use_as_albedo = true
	preview_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ui()
	refresh()


# ---------------------------------------------------------------- drawing what plots.gd worked out

func refresh() -> void:
	var t0 := Time.get_ticks_msec()
	plots.generate()
	var t1 := Time.get_ticks_msec()
	_draw_lanes()
	_draw_yards()
	_draw_plots()
	var t2 := Time.get_ticks_msec()
	_sync_houses()
	if OS.get_cmdline_user_args().has("--timing"):
		print("Plots: rules %d ms, ground %d ms, houses %d ms; " % [t1 - t0, t2 - t1, Time.get_ticks_msec() - t2], plots.summary(), " yard rows ", plots.yard_rows.size())
	_draw_preview()
	_status()


func _v3(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)


func _draw_lanes() -> void:
	var mb := MeshBuilder.new()
	var hw := plots.half_w
	var pale := Color(0.80, 0.76, 0.69)
	for pi in plots.lines.size():
		var ln: Dictionary = plots.lines[pi]
		var pts: PackedVector2Array = ln.pts
		var nrm: PackedVector2Array = ln.nrm
		var others := ~plots.path_bit(pi)
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var na := nrm[i]
			var nb := nrm[i + 1]
			mb.quad("cobble_warm", _v3(a - na * hw, 0.05), _v3(a + na * hw, 0.05), _v3(b + nb * hw, 0.05), _v3(b - nb * hw, 0.05), Vector3.UP)
			# a pale stone band down each edge, left out where another lane joins
			for side: float in [1.0, -1.0]:
				if plots.lane_at((a + b) * 0.5 + (na + nb) * (0.5 * side * (hw + 0.15))) & others != 0:
					continue
				var o0 := a + na * (side * hw)
				var o1 := b + nb * (side * hw)
				var i0 := a + na * (side * (hw - 0.26))
				var i1 := b + nb * (side * (hw - 0.26))
				mb.quad("stone", _v3(o0, 0.064), _v3(o1, 0.064), _v3(i1, 0.064), _v3(i0, 0.064), Vector3.UP, pale)
	lanes_mi.mesh = mb.commit(mats)


func _draw_yards() -> void:
	var mb := MeshBuilder.new()
	for r in plots.yard_rows:
		mb.quad("cobble", Vector3(r[0], 0.03, r[2]), Vector3(r[1], 0.03, r[2]), Vector3(r[1], 0.03, r[3]), Vector3(r[0], 0.03, r[3]), Vector3.UP)
	for w in plots.wedges:
		mb.tri("cobble", _v3(w[0], 0.036), _v3(w[1], 0.036), _v3(w[2], 0.036), Vector3.UP)
		mb.tri("cobble", _v3(w[0], 0.036), _v3(w[2], 0.036), _v3(w[3], 0.036), Vector3.UP)
	yards_mi.mesh = mb.commit(mats)


## The plots as flat coloured slabs (shown when the houses are switched off).
func _draw_plots() -> void:
	var mb := MeshBuilder.new()
	for h in plots.houses:
		var col: Color = KIND_COLOURS.get(h.kind, Color.WHITE)
		if h.kind == "annex" and h.has("owner"):
			col = (KIND_COLOURS.get(plots.houses[h.owner].kind, Color.WHITE) as Color).lightened(0.45)
		var q: Array = h.poly
		var cc: Vector2 = h.c
		var top := []
		var cnt := q.size()
		for k in cnt:
			top.append(_v3((q[k] as Vector2) + (cc - q[k]).normalized() * 0.12, 0.4))
		for k in range(1, cnt - 1):
			mb.tri("flat", top[0], top[k], top[k + 1], Vector3.UP, col)
		for k in cnt:
			var t0: Vector3 = top[k]
			var t1: Vector3 = top[(k + 1) % cnt]
			var nn := (t1 - t0).cross(Vector3.UP).normalized()
			mb.quad("flat", t0, t1, Vector3(t1.x, 0, t1.z), Vector3(t0.x, 0, t0.z), nn, col.darkened(0.25))
		# a dark bar along the front, so it is clear which way the house faces
		var dir := _v3(h.dir)
		var back := _v3(h.back)
		mb.box("flat", _v3((h.a + h.b) * 0.5, 0.42) + back * 0.4, Vector3(float(h.w) - 0.8, 0.08, 0.3), Basis(dir, Vector3.UP, dir.cross(Vector3.UP)), col.darkened(0.55))
	plots_mi.mesh = mb.commit({"flat": flat_mat})
	plots_mi.visible = not show_houses


func _sync_houses() -> void:
	var P: Dictionary = plots.cfg.palette
	var col := func(c: Array) -> Color:
		return Color(c[0], c[1], c[2])
	var want := {}
	for h in plots.houses:
		want[h.key] = h
	for key in house_nodes.keys():
		if not want.has(key) or not show_houses:
			house_nodes[key].queue_free()
			house_nodes.erase(key)
	if not show_houses:
		return
	for key in want:
		if house_nodes.has(key):
			continue
		var h: Dictionary = want[key]
		var spec := {
			"name": "P" + key, "pos": _v3(h.m), "rot": rad_to_deg(h.yaw), "footprint": h.local, "terrace": true, "eaves": h.eaves,
			"floors": h.floors, "wealth": h.wealth, "seed": h.seed,
			"tint": col.call(P.tints[h.tint]), "trim": col.call(P.trims[h.trim]), "shutter": col.call(P.shutters[h.shutter]),
			"faces": h.faces, "walls": h.walls,
		}
		house_nodes[key] = build_house.call(spec)


func _ribbon(mb: MeshBuilder, pts: PackedVector2Array, half: float, y: float, col: Color) -> void:
	for i in pts.size() - 1:
		var t := (pts[i + 1] - pts[i]).normalized()
		var n := Vector2(-t.y, t.x) * half
		mb.quad("preview", _v3(pts[i] - n, y), _v3(pts[i] + n, y), _v3(pts[i + 1] + n, y), _v3(pts[i + 1] - n, y), Vector3.UP, col)


func _dot(mb: MeshBuilder, p: Vector2, r: float, col: Color) -> void:
	mb.box("preview", _v3(p, 0.14), Vector3(r, 0.06, r), Basis(Vector3.UP, PI / 4), col)


## The path being drawn, the spot under the mouse, and (in delete mode) the lane that a click
## would remove.
func _draw_preview() -> void:
	var mb := MeshBuilder.new()
	var hw := plots.half_w
	if tool == "draw":
		var pts := drawing.duplicate()
		var closing := false
		if _hover_ok:
			var sn := plots.snap(_hover, drawing)
			closing = sn.kind == "close"
			if not closing:
				pts.append(sn.point)
			_dot(mb, sn.point, 1.5 if sn.kind != "free" else 0.9,
				Color(1.0, 0.85, 0.2, 0.95) if sn.kind != "free" else Color(1, 1, 1, 0.9))
		if pts.size() >= 2:
			_ribbon(mb, Plots.smooth(pts, closing, 0.5), hw, 0.1, Color(1, 1, 1, 0.45))
		for p in drawing:
			_dot(mb, p, 0.8, Color(0.15, 0.15, 0.15, 0.9))
	elif tool == "delete" and _hover_ok:
		var n := plots.nearest(_hover)
		if n.path >= 0 and n.dist < 3.0:
			_ribbon(mb, plots.lines[n.path].pts, hw, 0.1, Color(0.95, 0.15, 0.1, 0.6))
	preview_mi.mesh = mb.commit({"preview": preview_mat})


# ---------------------------------------------------------------- mouse and keys

func _ground_under(pos: Vector2) -> bool:
	var o := cam.project_ray_origin(pos)
	var d := cam.project_ray_normal(pos)
	if d.y > -0.02:
		_hover_ok = false
		return false
	var t := -o.y / d.y
	var p := o + d * t
	_hover = Vector2(p.x, p.z)
	_hover_ok = absf(p.x) < 380.0 and absf(p.z) < 380.0
	return _hover_ok


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		if e.button_mask == 0:
			_ground_under(e.position)
			_draw_preview()
	elif e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		if e.pressed:
			_press = e.position
			_press_button = e.button_index
			_double = e.double_click
		elif e.button_index == _press_button and e.position.distance_to(_press) < 6.0:
			_ground_under(e.position)
			if e.button_index == MOUSE_BUTTON_RIGHT:
				finish_path()
			elif _double:
				finish_path()
			else:
				_click()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ENTER, KEY_KP_ENTER:
				finish_path()
			KEY_BACKSPACE:
				undo_point()
			KEY_ESCAPE:
				cancel_path()
			KEY_Z:
				if e.ctrl_pressed or e.meta_pressed:
					undo_point()


func _click() -> void:
	if not _hover_ok:
		return
	if tool == "draw":
		var sn := plots.snap(_hover, drawing)
		if sn.kind == "close":
			plots.add_path(drawing, true)
			drawing = []
			refresh()
			return
		if not drawing.is_empty() and (drawing[-1] as Vector2).distance_to(sn.point) < float(plots.cfg.lane.min_point_gap):
			return                                    # a second click on the same spot
		drawing.append(sn.point)
		# ending on an existing lane finishes the path there (a junction)
		if drawing.size() >= 2 and sn.kind != "free":
			finish_path()
			return
		_draw_preview()
		_status()
	elif tool == "delete":
		var n := plots.nearest(_hover)
		if n.path >= 0 and n.dist < 3.0:
			plots.remove_path(n.path)
			refresh()


func finish_path() -> void:
	if drawing.size() >= 2:
		plots.add_path(drawing, false)
	drawing = []
	refresh()


func undo_point() -> void:
	if not drawing.is_empty():
		drawing.pop_back()
		_draw_preview()
		_status()


func cancel_path() -> void:
	drawing = []
	_draw_preview()
	_status()


func set_tool(t: String) -> void:
	tool = t
	drawing = []
	draw_btn.text = " ● Draw paths " if tool == "draw" else " Draw paths "
	delete_btn.text = " ● Delete a path " if tool == "delete" else " Delete a path "
	_draw_preview()
	_status()


func load_example(name: String) -> void:
	drawing = []
	if plots.load_example(name):
		refresh()


# ---------------------------------------------------------------- buttons and the status line

func _button(parent: Control, text: String, tip: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "PlotUI"
	add_child(layer)
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -272
	panel.offset_right = -12
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.offset_top = 12
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.08, 0.08, 0.72)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	layer.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var head := Label.new()
	head.text = "Paths and plots"
	box.add_child(head)
	draw_btn = _button(box, " ● Draw paths ", "Click on the ground to add points; the lane curves gently through them", func(): set_tool("draw"))
	_button(box, " Finish path  (Enter) ", "End the path at its last point. A double-click or a right-click does the same.", finish_path)
	_button(box, " Undo last point  (Backspace) ", "Take back the last point of the path being drawn", undo_point)
	delete_btn = _button(box, " Delete a path ", "Then click a lane to remove it. The blocks beside it are planned again.", func(): set_tool("delete"))
	_button(box, " Clear everything ", "Remove every path", func():
		drawing = []
		plots.clear()
		refresh())
	view_btn = _button(box, " Showing: houses ", "Switch between the kit houses and flat coloured plots (to judge the plot shapes on their own)", func():
		show_houses = not show_houses
		view_btn.text = " Showing: houses " if show_houses else " Showing: plots only "
		refresh())
	fill_btn = _button(box, " Gap filling: on " if Plots.fill_on else " Gap filling: off ", "v1.20: houses stretch back to meet a lane or a neighbour, leftover corners are added to the house beside them or become a new plot, and slivers are paved. Off = the v1.19 plots.", func():
		Plots.fill_on = not Plots.fill_on
		fill_btn.text = " Gap filling: on " if Plots.fill_on else " Gap filling: off "
		refresh())
	var ex := Label.new()
	ex.text = "Ready-made layouts"
	box.add_child(ex)
	for e in plots.cfg.examples:
		_button(box, " %s " % e.short, e.label + ". Replaces what is drawn.", func(): load_example(e.name))
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(236, 0)
	status.add_theme_font_size_override("font_size", 13)
	box.add_child(status)


func _status() -> void:
	var s := plots.summary()
	var t := ""
	if tool == "draw":
		if drawing.is_empty():
			t = "Click the ground to start a path. Click on a lane to branch off it."
		else:
			t = "%d point%s. Keep clicking; finish with Enter, a double-click or a right-click (Esc gives it up). Click the first point to close a loop, or an existing lane to join it." % [drawing.size(), "" if drawing.size() == 1 else "s"]
	else:
		t = "Click a lane to delete it."
	t += "\n\n%d path%s, %d m of lane\n%d houses, %d closed block%s" % [s.paths, "" if s.paths == 1 else "s", int(round(s.length)), s.houses, s.blocks, "" if s.blocks == 1 else "s"]
	if not show_houses:
		t += "\n\nPlot colours\ntan: along an open lane (%d)\nblue: runs through a shallow block (%d)\norange: back to back (%d)\ngreen: round a courtyard (%d)\nred: cut shallower to fit (%d)\npurple: wedge house (%d)\nteal: new plot in a gap (%d)\npale: piece added to the house beside it (%d)\n%d houses stretched back" % [s.strip, s.through, s.pair, s.edge, s.cut, s.wedge, s.infill, s.annex, s.stretched]
	status.text = t
