class_name StoreArcs
extends CanvasLayer
## UI4 (28 Dec 2026): what the store house's card draws in the town while it is open: the arcs of the good that is picked (blue comes in, gold goes out, red = no way there) with how far it is, a ring round the store,
## and over it the tag with what is still wanted and what is on its way. Made and freed by the card (store_card.gd): with the card closed there is nothing here.

var f
var at := Vector2.ZERO
var ends := []                          # [{"at", "side": "from" / "to", "why", "metres"}]
var rows := []                          # [[good, requested, on the way], ...]
var taken := 470.0                      # how much of the screen the card and the box beside it take at the right
var _face: Control
var _tag: PanelContainer
var _said := ""
var _far := {}


func _init(field, at_: Vector2) -> void:
	f = field
	at = at_
	layer = 0
	name = "StoreArcs"
	process_priority = 60
	_face = Control.new()
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_draw_all)
	add_child(_face)
	_tag = PanelContainer.new()
	_tag.name = "StoreTag"
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag.add_theme_stylebox_override("panel", CardKit.box_style("glass", "edge", 1, 10))
	_tag.visible = false
	add_child(_tag)


## How far it is by the lanes, in metres. -1: that way is not found yet, the card asks again when it is (when_known).
func metres(p: Dictionary) -> int:
	var k := str(p.name)
	if not _far.has(k):
		if f.late(p.at, at):
			return -1
		var w: PackedVector2Array = f.track_way(p.at, at)
		var d := 0.0
		for i in range(1, w.size()):
			d += w[i].distance_to(w[i - 1])
		_far[k] = int(round(d if w.size() > 1 else (p.at as Vector2).distance_to(at)))
	return _far[k]


func say(R: Array) -> void:
	rows = R
	if str(R) == _said:
		return
	_said = str(R)
	for c in _tag.get_children():
		_tag.remove_child(c)
		c.queue_free()
	_tag.visible = not R.is_empty()
	var v := CardKit.column(_tag, 2)
	for r in R:
		var h := CardKit.row(v, 6)
		h.name = "Tag_" + str(r[0])
		CardKit.picture(h, str(r[0]), 34)
		for i in [1, 2]:
			if int(r[i]) > 0:
				CardKit.label(h, CardKit.say("store.requested" if i == 1 else "store.on_way"), 18, "500", "quiet")
				CardKit.label(h, str(int(r[i])), 20, "800", "wait" if i == 1 else "good")
	_tag.reset_size()


func _px(p: Vector2, up := 0.0) -> Vector2:
	var cam: Camera3D = f.cam
	var q := Vector3(p.x, maxf(0.0, f.lane_y_at(p)) + up, p.y)
	return Vector2.INF if cam == null or cam.is_position_behind(q) else cam.unproject_position(q)


func _process(_d: float) -> void:
	_face.queue_redraw()
	if _tag.visible:
		var p := _px(at, float(CardKit.cfg.store.tag_up))
		var see := _face.size
		_tag.modulate.a = 0.0 if p == Vector2.INF else 1.0
		if p != Vector2.INF:
			_tag.position = Vector2(clampf(p.x - _tag.size.x * 0.5, 8.0, see.x - _tag.size.x - taken), clampf(p.y - _tag.size.y, 70.0, maxf(70.0, see.y - _tag.size.y - 8.0))).round()


func _draw_all() -> void:
	var a := _px(at, 1.0)
	if a == Vector2.INF:
		return
	_ring(a, CardKit.col("gold"), 1.5)
	var font := CardKit.font("700")
	for e in ends:
		var b := _px(e.at, 1.0)
		if b == Vector2.INF:
			continue
		var c := CardKit.col("bad" if str(e.why) != "" else "blue" if e.side == "from" else "gold")
		var top := (a + b) * 0.5 - Vector2(0.0, 40.0 + a.distance_to(b) * 0.38)
		var pts := PackedVector2Array()
		for i in 33:
			var t := i / 32.0
			pts.append(a.lerp(top, t).lerp(top.lerp(b, t), t))
		_face.draw_polyline(pts, Color(CardKit.col("glass"), 0.4), 9.0, true)
		_face.draw_polyline(pts, c, 4.0, true)
		_ring(b, c, 1.0)
		if int(e.metres) < 0:
			continue
		var words := CardKit.say("store.why." + str(e.why)) if str(e.why) != "" else CardKit.say("store.metres") % int(e.metres)
		var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var r := Rect2(b + Vector2(-w * 0.5 - 10.0, -58.0), Vector2(w + 20.0, 28.0))
		_face.draw_rect(r, Color(CardKit.col("glass"), 0.88))
		_face.draw_string(font, r.position + Vector2(10.0, 20.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, c)


func _ring(p: Vector2, c: Color, k: float) -> void:
	var pts := PackedVector2Array()
	for i in 41:
		pts.append(p + Vector2(cos(TAU * i / 40.0) * 34.0, sin(TAU * i / 40.0) * 21.0) * k)
	_face.draw_colored_polygon(pts.slice(0, 40), Color(c, 0.16))
	_face.draw_polyline(pts, c, 3.0, true)
