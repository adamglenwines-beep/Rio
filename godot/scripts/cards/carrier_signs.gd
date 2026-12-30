class_name CarrierSigns
extends Control
## IDLE1: while Logistics is open: a small picture over everybody who stands still, where he stands (a mule at its stable, a cart in its shed, a porter at home, a boat at its berth; who is kept for a building, there), and in its
## corner the mark that says why. Never words; a number where several stand alike. Drawn only: what it shows is CarrierList.all.

var list                                   # CarrierList
var signs := []                            # [{"at": Vector3, "pic", "why", "n", "i": the how many-th at this spot, "of": how many there}]
var shown := 0                             # how many stood on the screen in the last picture (for tests)


func _init() -> void:
	name = "CarrierSigns"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func tell(all: Array) -> void:
	var S: Dictionary = CarriersNow.cfg.signs
	var by := {}
	var at_spot := {}
	for c in all:
		if c.out or not c.at is Vector2 or list.only != "" and c.kind != list.only:
			continue
		var spot := str((c.at as Vector2).snappedf(0.5))
		var k := "%s|%s|%s" % [spot, c.pic if c.kind == "boat" else c.kind, c.why]
		if by.has(k):
			by[k].n += 1
			continue
		var y := maxf(0.0, PlotField.height(c.at.x, c.at.y)) + float(S.boat if c.kind == "boat" else S.above)
		by[k] = {"at": Vector3(c.at.x, y, c.at.y), "pic": str(c.pic) if c.kind == "boat" else str(c.kind), "why": str(c.why), "n": 1, "spot": spot, "i": int(at_spot.get(spot, 0))}
		at_spot[spot] = int(at_spot.get(spot, 0)) + 1
	signs = by.values()
	for s in signs:
		s["of"] = int(at_spot[s.spot])


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	shown = 0
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	var S: Dictionary = CarriersNow.cfg.signs
	var px := float(S.size)
	var bd := float(S.badge)
	var see := Rect2(Vector2.ZERO, size)
	for s in signs:
		if cam.is_position_behind(s.at) or cam.global_position.distance_to(s.at) > float(S.far):
			continue
		var p := cam.unproject_position(s.at)
		p.x += (float(s.i) - float(int(s.of) - 1) * 0.5) * (px + float(S.gap))
		if not see.grow(-px * 0.5).has_point(p):
			continue
		shown += 1
		var ink := CardKit.col(CarrierList._ink(s.why))
		draw_circle(p, px * 0.5, Color(CardKit.col("glass"), 0.88), true, -1.0, true)
		draw_arc(p, px * 0.5, 0.0, TAU, 40, ink, 2.0, true)
		var t := CardKit.pic(s.pic)
		if t != null:
			draw_texture_rect(t, Rect2(p - Vector2.ONE * (px * 0.5 - 4.0), Vector2.ONE * (px - 8.0)), false)
		var q := p + Vector2(px * 0.36, -px * 0.36)
		draw_circle(q, bd * 0.5, Color(CardKit.col("glass"), 1.0), true, -1.0, true)
		draw_texture_rect(CardKit.mark(str(CarriersNow.cfg.reasons[s.why].mark), CarrierList._ink(s.why), int(bd) - 5), Rect2(q - Vector2.ONE * (bd - 5.0) * 0.5, Vector2.ONE * (bd - 5.0)), false)
		if int(s.n) > 1:
			var f := CardKit.font("800")
			var r := Rect2(p + Vector2(px * 0.12, px * 0.14), Vector2(18, 18))
			draw_circle(r.get_center(), 9.5, Color(CardKit.col("glass"), 1.0), true, -1.0, true)
			draw_string(f, r.position + Vector2(-6, 14.5), str(int(s.n)), HORIZONTAL_ALIGNMENT_CENTER, 30, 15, CardKit.col("ink"))
