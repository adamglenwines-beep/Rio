class_name LightSign
extends Button
## LH1 (30 Dec 2026): a small sign over a lighthouse that nobody keeps: a dark lamp, a family that is missing, and few words. It stands over one lighthouse at a time, the nearest to the middle of the picture,
## and a click opens that lighthouse's card. Its words and sizes: lighthouse.json "sign"; its look is WhySign's (why_sign.gd).

var ui                                                         # GameUI
var at = null                                                  # the lighthouse it stands over


func _init() -> void:
	name = "LightSign"
	visible = false
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pressed.connect(func() -> void:
		if at != null:
			ui.field._fill_service_popup(at))


## Twice a second, from the bar.
func look() -> void:
	LighthouseView.ready()
	WhyGo.ready()
	at = null
	var near := INF
	var mid := get_viewport_rect().size * 0.5
	for s in ui.field.services:
		if str(s.kind) != "lighthouse" or s.has("site") or Lighthouse.burns(s):
			continue
		var p := _at_screen(s)
		if p != Vector2.INF and p.distance_to(mid) < near:
			near = p.distance_to(mid)
			at = s
	if at != null and get_child_count() == 0:
		_fill()
	if at == null:
		visible = false


func _process(_delta: float) -> void:
	if at == null:
		return
	var p := _at_screen(at) if not (WhyGo.cfg.sign.not_with as Array).has(str(ui.field.tool)) else Vector2.INF
	visible = p != Vector2.INF
	if visible:
		position = (p - Vector2(size.x * 0.5, size.y + float(WhyGo.cfg.sign.tail))).round()


## Over the top of its tower on the screen; INF = it cannot be seen.
func _at_screen(s: Dictionary) -> Vector2:
	var S: Dictionary = LighthouseView.cfg.sign
	var cam: Camera3D = ui.field.cam
	var tops: Array = LighthouseView.cfg.lamp_at
	var p: Vector3 = ui.field._g3(s.at, float(tops[clampi(int(s.get("level", 1)), 1, tops.size()) - 1]) + float(S.above))
	if cam == null or cam.is_position_behind(p) or cam.global_position.distance_to(p) > float(S.far):
		return Vector2.INF
	var q := cam.unproject_position(p)
	return q if Rect2(Vector2.ZERO, get_viewport_rect().size).grow_individual(-60.0, -110.0, -60.0, -120.0).has_point(q) else Vector2.INF


func _fill() -> void:
	var S: Dictionary = LighthouseView.cfg.sign
	for s in ["normal", "hover", "pressed"]:
		add_theme_stylebox_override(s, CardKit.box_style("glass", "gold", 2))
	var r := CardKit.row(self, 8)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	CardKit.picture(r, CardKit.mark("light", "quiet", int(S.pic)), int(S.pic))
	CardKit.picture(r, "families", int(S.pic), 0.5)
	CardKit.label(r, str(S.dark), int(S.text), "800", "wait")
	for c in r.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip_text = str(S.tip)
	size = r.get_combined_minimum_size() + Vector2(24, 14)
	queue_redraw()


func _draw() -> void:
	var t := float(WhyGo.cfg.sign.tail)
	draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.5 - 8.0, size.y), Vector2(size.x * 0.5 + 8.0, size.y), Vector2(size.x * 0.5, size.y + t)]), CardKit.col("gold"))
