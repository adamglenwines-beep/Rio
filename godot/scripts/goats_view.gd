class_name GoatsView
extends Node3D
## GOAT1 (30 Dec 2026): draws the goats of every pen. One mesh (kit/people/goat.res), a pen's goats in one MultiMesh; their legs, necks and tails move on the card (shaders/goat.gdshader).
## What they do is scripts/goat_herd.gd. Nothing is worked out for a pen that is far off or not in the picture; when it comes into view the goats are where the hour has them. All stand still in a
## pause. Off: "on" in data/goats.json, or --nogoats. Numbers: data/goats.json `look`.

const OwnPlot := preload("res://scripts/own_plot.gd")
const GapView := preload("res://scripts/gap_view.gd")

static var _mat: ShaderMaterial
static var _tops := {}                    # a rock's model -> [how far it reaches, how high its top is]

var f                                     # the town (PlotField)
var pens := {}                            # the pen's spot -> {"s", "mark", "herd": GoatHerd, "mi": MultiMeshInstance3D, "mid": Vector3, "r", "seen", "hour"}
var us := 0.0                             # microseconds a picture, over the last ones (for the timing)
var _known := -1
var _look := 0.0
var _busy := []                           # the pens in the picture, the nearest first
var _clock := 0.0


var _of                                   # the land they are on (main_land.gd): it knows its field only later


func _init(of) -> void:
	_of = of
	name = "Goats"


static func on() -> bool:
	Goats.ready()
	return bool(Goats.cfg.on) and not "--nogoats" in OS.get_cmdline_user_args()


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/goat.gdshader")
		var L: Dictionary = Goats.cfg.look
		for k in ["first", "second"]:
			_mat.set_shader_parameter(k, PackedColorArray((L[k] as Array).map(func(c): return Color(c[0], c[1], c[2]).linear_to_srgb())))
	return _mat


## A new game or another one loaded.
func clear() -> void:
	for k in pens:
		(pens[k].mi as Node).queue_free()
	pens = {}
	_busy = []
	_known = -1
	_look = 0.0


func _process(delta: float) -> void:
	if Goats.list.is_empty() and pens.is_empty():
		return
	var t := Time.get_ticks_usec()
	_all(delta)
	us = lerpf(us, Time.get_ticks_usec() - t, 0.03)
	FreezeLog.part("goats", t)


func _all(delta: float) -> void:
	f = _of.field
	var cam := get_viewport().get_camera_3d()
	if f == null or cam == null or not on():
		return
	_look -= delta
	if _look <= 0.0 or _known != Goats.version:
		_look = 0.25
		_who(cam)
	if _busy.is_empty():
		return
	var dt := minf(delta, 0.1) * Sea.going()                    # they stand still in a pause, with the water
	_clock = fposmod(_clock + dt, 3600.0)
	material().set_shader_parameter("clock", _clock)
	var hour: float = f.live_hour()
	var fast := GameClock.times()
	for P in _busy:
		var H: GoatHerd = P.herd
		if absf(hour - float(P.hour)) > 0.75:                      # (not looked at for a while, or the time has jumped)
			H.settle(hour)
			P.fresh = true
		P.hour = hour
		if dt > 0.0 or P.fresh:
			H.step(dt, hour, fast)
			_put(P)
			P.fresh = false


## Which pens there are, and which of them are in the picture and near enough.
func _who(cam: Camera3D) -> void:
	if _known != Goats.version:
		_known = Goats.version
		var keep := {}
		for s in Goats.list:
			keep[s.at] = true
			var mark := hash([s.at, s.own_plot.poly, Goats.goats_of(s)])
			if pens.has(s.at) and pens[s.at].mark == mark:
				pens[s.at].s = s
				continue
			if pens.has(s.at):
				(pens[s.at].mi as Node).queue_free()
				pens.erase(s.at)
			var P := _make(s, mark)
			if not P.is_empty():
				pens[s.at] = P
		for k in pens.keys():
			if not keep.has(k):
				(pens[k].mi as Node).queue_free()
				pens.erase(k)
	var L: Dictionary = Goats.cfg.look
	_busy = []
	for k in pens:
		var P: Dictionary = pens[k]
		P["d"] = cam.global_position.distance_to(P.mid) - float(P.r)
		var seen: bool = P.d < float(L.far) and (P.d < 5.0 or _in_picture(cam, P.mid, float(P.r) + 2.0))
		(P.mi as MultiMeshInstance3D).visible = seen
		if seen:
			_busy.append(P)
			(P.mi as MultiMeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if P.d < float(L.shadow) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_busy.sort_custom(func(a, b): return a.d < b.d)
	for P in _busy.slice(int(L.at_once)):
		(P.mi as MultiMeshInstance3D).visible = not P.fresh          # (those stand where they stood)
	_busy = _busy.slice(0, int(L.at_once))


static func _in_picture(cam: Camera3D, at: Vector3, r: float) -> bool:
	return cam.get_frustum().all(func(p: Plane): return p.distance_to(at) < r)


func _make(s: Dictionary, mark: int) -> Dictionary:
	var pen := facts(s)
	if pen.is_empty():                                         # (its ground is not there yet: asked again with the next look)
		_known = -1
		return {}
	var n := Goats.goats_of(s)
	var H := GoatHerd.new(pen, n, absi(hash([snappedf(s.at.x, 0.1), snappedf(s.at.y, 0.1), "goats"])), func(p: Vector2) -> float: return PlotField.height(p.x, p.y))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = load("res://kit/people/goat.res")
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = material()
	mi.visible = false
	var box := Quay.box_of(PackedVector2Array(s.own_plot.poly))
	var mid := Goats.middle(s)
	var y := PlotField.height(mid.x, mid.y)
	mi.position = Vector3(mid.x, y, mid.y)
	var r := box.size.length() * 0.5
	mi.custom_aabb = AABB(Vector3(-r, -r - 2.0, -r), Vector3(r, r + 2.0, r) * 2.0)
	add_child(mi)
	return {"s": s, "mark": mark, "herd": H, "mi": mi, "mid": mi.position, "r": r, "hour": -99.0, "fresh": true, "d": 0.0}


## A pen as GoatHerd asks for it: its plot, the shed's floor, and what stands there.
static func facts(s: Dictionary) -> Dictionary:
	var m := OwnPlot.of(s)
	if m.is_empty() or (m.floors as Array).is_empty():
		return {}
	return laid_out(m, PackedVector2Array(s.own_plot.poly), s.at, PlotField.svc_yaw(s), s.own_plot.gate)


## The same from its parts (m: its floors and things), so that a plan can be asked too before it is built.
static func laid_out(m: Dictionary, poly: PackedVector2Array, at: Vector2, yaw: float, gate: Array) -> Dictionary:
	var F: Dictionary = m.floors[0]
	var h := PlotField.svc_half(Goats.KIND)
	var face := Vector2(sin(yaw), cos(yaw))
	var t := face.orthogonal()
	var x := t * float(h[0])
	var z := face * float(h[1])
	var solid := []
	var rocks := []
	for e in m.things:
		if str(e.p) == "goat_rock":
			var T := top_of(str(e.v))
			rocks.append({"at": e.at, "r": float(T[0]) * float(e.s), "top": float(e.y) + float(T[1]) * float(e.s)})
		else:
			solid.append(OwnPlot.round_of(e, 0.0))
	return {"poly": poly, "floor": {"poly": F.poly, "y": float(F.y)}, "shed": PackedVector2Array([at + z - x, at + z + x, at - z + x, at - z - x]), "solid": solid, "rocks": rocks, "rock": Terraces.on_rock,
		"gate": gate}


## [how far a rock reaches from its middle, how high one stands on it], from its model.
static func top_of(variant: String) -> Array:
	if _tops.has(variant):
		return _tops[variant]
	var r := 0.6
	var ys := []
	for piece in GapView.pieces("goat_rock", variant, {}):
		var v: PackedVector3Array = (piece[0] as Mesh).get_faces()
		for i in v.size():
			var q: Vector3 = (piece[1] as Transform3D) * v[i]
			if q.y > 0.0:
				r = maxf(r, Vector2(q.x, q.z).length() * 0.9)
			if Vector2(q.x, q.z).length() < 0.42:
				ys.append(q.y)
	ys.sort()
	_tops[variant] = [r, ys[int(ys.size() * 0.75)] if not ys.is_empty() else 0.6]
	return _tops[variant]


func _put(P: Dictionary) -> void:
	var mm: MultiMesh = (P.mi as MultiMeshInstance3D).multimesh
	var o: Vector3 = P.mid
	var i := 0
	for g in (P.herd as GoatHerd).goats:
		var s: float = g.size
		var c := cos(g.yaw)
		var n := sin(g.yaw)
		var up: Vector2 = g.slope
		# (its body follows the ground under it, its legs stay upright: so all four hooves are on the hill)
		mm.set_instance_transform(i, Transform3D(Vector3(c, up.x * c - up.y * n, -n) * s, Vector3(0, s, 0), Vector3(n, up.x * n + up.y * c, c) * s, Vector3(g.at.x - o.x, float(g.y) - o.y, g.at.y - o.z)))
		mm.set_instance_custom_data(i, Color(g.phase, g.walk, g.head, float(g.coat) + 0.9 * clampf(g.lie, 0.0, 1.0)))
		i += 1
