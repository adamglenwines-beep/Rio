class_name WhySign
extends Button
## WHY2 (30 Dec 2026): three first-time players out of three waited for families that could not come: a home needs stone and wood, and nothing said so where they looked, at the free plots. So one small sign stands over
## the free plots themselves: pictures of what is missing for the next home, and how much. A click goes to what mends it. When somebody already makes all of it, it is calmer: the next home only waits.
## It stands over one free plot at a time, one that can be seen, and only while something is missing. Words, sizes and colours: why.json "sign". It reads TownBar's facts (field_screens.bar_facts "homes") and changes nothing.

var ui                                                         # GameUI
var F := {}                                                    # {"words", "go", "need": {good that is missing: [how many there are, how many it takes]}, "waits": bool}; {} = no sign
var at = null                                                  # the plot it stands over (map metres)
var _was := ""


func _init() -> void:
	name = "WhySign"
	visible = false
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pressed.connect(func() -> void: ui._why_go(F.get("go", {}), ""))


## Twice a second, from the bar.
func tell(homes: Dictionary) -> void:
	F = homes if not (homes.get("need", {}) as Dictionary).is_empty() else {}
	if F.is_empty():
		visible = false
		at = null
		_was = ""
		return
	var now := str([F.need, F.waits])
	if now != _was:
		_was = now
		_fill()
	if at != null and (_at_screen(at) == Vector2.INF or not _free().any(func(h): return (h.m as Vector2).distance_to(at) < 0.5)):
		at = null
	if at == null:                                             # the one nearest the middle of the picture
		var near := INF
		var mid := get_viewport_rect().size * 0.5
		for h in _free():
			var p := _at_screen(h.m)
			if p != Vector2.INF and p.distance_to(mid) < near:
				near = p.distance_to(mid)
				at = h.m


## Every picture, while there is something to say: it stays over its plot.
func _process(_delta: float) -> void:
	if F.is_empty():
		return
	var p := _at_screen(at) if at != null and _may() else Vector2.INF
	visible = p != Vector2.INF
	if visible:
		position = (p - Vector2(size.x * 0.5, size.y + float(WhyGo.cfg.sign.tail))).round()


## Not while ground is being marked out (its round buttons stand there) or a building is in hand, and not over the sea chart.
func _may() -> bool:
	return not (WhyGo.cfg.sign.not_with as Array).has(str(ui.field.tool)) and not (ui.zone_layer != null and ui.zone_layer.visible and ui.zone_layer.get_children().any(func(c): return c.visible))


func _free() -> Array:
	return (ui.field._empty as Array).filter(func(h): return str(h.get("kind", "")) != "annex" and h.has("m") and Play.is_approved(h) and (not Towns.on or int(h.get("town", 0)) == Towns.active))


## Where that plot is on the screen; INF = it cannot be seen.
func _at_screen(m: Vector2) -> Vector2:
	var S: Dictionary = WhyGo.cfg.sign
	var cam: Camera3D = ui.field.cam
	var p: Vector3 = ui.field._g3(m, float(S.above))
	if cam == null or cam.is_position_behind(p) or cam.global_position.distance_to(p) > float(S.far):
		return Vector2.INF
	var q := cam.unproject_position(p)
	return q if Rect2(Vector2.ZERO, get_viewport_rect().size).grow_individual(-60.0, -110.0, -60.0, -120.0).has_point(q) else Vector2.INF


func _fill() -> void:
	WhyGo.ready()
	var S: Dictionary = WhyGo.cfg.sign
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var calm := bool(F.waits)
	var edge := "edge" if calm else "gold"
	for s in ["normal", "hover", "pressed"]:
		add_theme_stylebox_override(s, CardKit.box_style("glass", "gold" if s == "hover" else edge, 1 if calm else 2))
	var r := CardKit.row(self, 8)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	CardKit.label(r, str(S.waits if calm else S.none), int(S.text), "500" if calm else "800", "ink" if calm else "wait")
	for g in F.need:
		CardKit.picture(r, str(g), int(S.pic))
		CardKit.label(r, "%d/%d" % [int(F.need[g][0]), int(F.need[g][1])], int(S.text) + 2, "800", "ink" if calm else "wait")
	for c in r.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip_text = str(WhyGo.cfg.words.tip)
	size = r.get_combined_minimum_size() + Vector2(24, 14)
	queue_redraw()


## A small point down to the plot.
func _draw() -> void:
	var c := CardKit.col("edge" if bool(F.get("waits", true)) else "gold")
	var t := float(WhyGo.cfg.sign.tail)
	draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.5 - 8.0, size.y), Vector2(size.x * 0.5 + 8.0, size.y), Vector2(size.x * 0.5, size.y + t)]), c)
