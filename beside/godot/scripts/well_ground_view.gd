class_name WellGroundView
extends Control
## COT2 (30 Dec 2026): shows on the ground itself how far the wells reach while the plots are in hand (grey with thin lines = no well in reach), and while a cistern is in hand where it goes
## (green, a full disc) and where its homes would be too far from the market (yellow, a half disc: the colours and discs of the fertility view). WellGround has the sums, shaders/field.gdshader
## paints. Drawing only. Made when the first of those tools is picked; with any other tool in hand it does nothing.

var field: PlotField
var ground: WellGround
var _mat: ShaderMaterial
var _tex: ImageTexture
var _version := -1
var _on := 0.0
var _what := ""                           # what is on the ground now
var _grid := 0.0
var _legend: PanelContainer
var _rows := {}
var _at := Vector2(INF, INF)
var _here: Label                          # the walk to the well from under the pointer


func setup(f: PlotField) -> void:
	field = f
	ground = WellGround.new(f)
	name = "WellGround"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_make_legend()
	f.game_ui.add_child(self)
	f.game_ui.move_child(self, 0)


## What is asked for now. The layer that shows what grows where goes first: he has turned it on himself.
func _asked() -> String:
	return "" if field.fertility_view != null and field.fertility_view.shown != "" else field.well_shown()


func _process(dt: float) -> void:
	var want := _asked()
	if want == "" and _on == 0.0:
		_legend.visible = false
		return
	var G := WellGround.C()
	if want != "":
		ground.look(Time.get_ticks_usec() + int(float(G.ms) * 1000.0))
		if _version != ground.version:
			_give()
	var ready := want != "" and _version > 0
	_show_legend(want if ready else "")
	if _mat == null:
		return
	var to := 1.0 if ready and (want == _what or _on == 0.0) else 0.0
	if to > 0.0 and _what != want:
		_what = want
		_mat.set_shader_parameter("well_what", 1.0 if want == "cistern" else 0.0)
	var was := _on
	_on = move_toward(_on, to, 1.0 if dt == 0.0 else 1.0 / maxf(float(G.fade) * 60.0, 1.0))
	if _on != was:
		_mat.set_shader_parameter("well_on", _on)
	if field.cam != null and "cur_dist" in field.cam:
		var g := _apart(float(G.from_far[0]))
		var d := _apart(float(G.from_far[1]))
		if g + d * 100.0 != _grid:
			_grid = g + d * 100.0
			_mat.set_shader_parameter("well_line", Vector3(float(G.line[0]) * g, float(G.line[1]) * g, float(G.line[2])))
			_mat.set_shader_parameter("well_sign", Vector3(float(G.sign[0]) * d, float(G.sign[1]) * d, float(G.sign[2])))
	if want == "plots" and _legend.visible:                    # the walk from where the pointer rests, a metre at a time. (Not among the words under the tools: that panel would grow and shrink under the pointer.)
		if not field._hover_ok:
			_here.text = ""
			_at = Vector2(INF, INF)
		elif field._hover.distance_to(_at) > 1.0:
			_at = field._hover
			_here.text = _say(_at)


## From further off everything stands twice, four, eight times as far apart, and is as much bigger.
func _apart(from: float) -> float:
	return pow(2.0, clampf(ceilf(log(maxf(1.0, float(field.cam.cur_dist) / from)) / log(2.0) - 0.001), 0.0, 3.0))


## The graphics card gets the picture when there is a new one.
func _give() -> void:
	if field.terrace_view == null or field.terrace_view.mats.is_empty() or ground.picture.is_empty():
		return
	var G := WellGround.C()
	if _mat == null:
		_mat = field.terrace_view.mats[0]
		for k in ["dry", "good", "far"]:
			_mat.set_shader_parameter("well_" + k, Vector4(G[k][0], G[k][1], G[k][2], G[k][3]))
		_mat.set_shader_parameter("well_dim", float(G.dry_dim))
	var M := ground.picture
	_tex = ImageTexture.create_from_image(Image.create_from_data(M.w, M.h, false, Image.FORMAT_RGBA8, M.bytes))
	_mat.set_shader_parameter("well_map", _tex)
	_mat.set_shader_parameter("well_box", Vector4(M.box.position.x, M.box.position.y, M.box.size.x, M.box.size.y))
	_version = ground.version


func _exit_tree() -> void:
	if _mat != null:
		_mat.set_shader_parameter("well_on", 0.0)


## How far it is to the well from a spot, in the legend.
func _say(at: Vector2) -> String:
	if PlotField.height(at.x, at.y) < float(WellGround.C().sea):
		return ""
	var S := ground.spot(at)
	var W: Dictionary = WellGround.C().words
	return "" if not bool(S.wells) else str(W.no_lane) if is_inf(float(S.well)) else str(W.here) % [roundi(float(S.well)), roundi(WaterLine.reach())]


# ---------------------------------------------------------------- the legend: a patch of each look, with its words

func _make_legend() -> void:
	_legend = PanelContainer.new()
	_legend.name = "WellLegend"
	_legend.add_theme_stylebox_override("panel", GameUI.panel_style())
	_legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legend.visible = false
	add_child(_legend)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_legend.add_child(v)
	for k in ["dry", "good", "far"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var p := Control.new()
		p.custom_minimum_size = Vector2(34, 24)
		p.clip_contents = true
		p.draw.connect(_patch.bind(p, k))
		row.add_child(p)
		var l := GameUI.style_label(Label.new(), "text")
		l.text = str(WellGround.C().words[k])
		row.add_child(l)
		v.add_child(row)
		_rows[k] = row
	_here = GameUI.style_label(Label.new(), "quiet")
	_here.custom_minimum_size = Vector2(170, 0)
	v.add_child(_here)
	for n in _legend.find_children("*", "Control", true, false):   # (only to be looked at: a click goes through it to the ground)
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


static func _patch(p: Control, k: String) -> void:
	var c: Array = WellGround.C()[k]
	var r := Rect2(Vector2.ZERO, p.size)
	p.draw_rect(r, Color(c[0], c[1], c[2]))
	if k == "dry":
		for x in range(-24, 40, 8):
			p.draw_line(Vector2(x, 24), Vector2(x + 24, 0), Color(0.08, 0.08, 0.1, 0.8), 1.5, true)
		return
	var at := r.get_center()
	var pale := Color(0.95, 0.92, 0.82)
	if k == "good":
		p.draw_circle(at, 7.0, pale, true, -1.0, true)
	else:
		p.draw_arc(at, 6.3, 0.0, TAU, 24, pale, 1.4, true)
		p.draw_colored_polygon(PackedVector2Array(range(0, 13).map(func(i): return at + Vector2.from_angle(PI * 0.5 + PI * i / 12.0) * 6.6)), pale)


## At the left, under the goal card.
func _show_legend(what: String) -> void:
	_legend.visible = what != ""
	if what == "":
		return
	_rows.dry.visible = what == "plots"
	_here.visible = what == "plots"
	_rows.good.visible = what == "cistern"
	_rows.far.visible = what == "cistern"
	_legend.reset_size()
	var top := get_viewport_rect().size.y * 0.4
	var goal: Control = field.game_ui.get("goal_card")
	if goal != null and goal.visible:
		top = maxf(top, goal.get_global_rect().end.y + 10.0)
	_legend.position = Vector2(10, top)
