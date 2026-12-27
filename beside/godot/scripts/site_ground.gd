class_name SiteGround
extends RefCounted
## N38 (27 Dec 2026): no hole in the ground where a piazza is. The hill is cut away for a levelled piazza as soon as it is planned (field_drawing.gd _cut_pads), and
## the paving that takes its place is laid only when the town is founded; until then this lays bare levelled earth there, with a bank of earth up to the hill or down to
## it round the edge. And in the boxes view (key B) the paving stays while the buildings are hidden. Numbers: data/levelling.json "site_ground".

const AROUND := 64                     # points round the edge
const SoftFoot := preload("res://scripts/soft_foot.gd")
static var _mat: ShaderMaterial          # trodden earth, browner than a back yard's


static func material() -> ShaderMaterial:
	if _mat == null:
		var c: Array = Levelling.cfg.site_ground.colour
		_mat = SoftFoot.yard_material().duplicate()
		_mat.set_shader_parameter("colour", Color(c[0], c[1], c[2]))
	return _mat


## The earth of one site: at = its middle, y = its level, rim = how far the levelled ground reaches in each direction (angle -> metres), land = the height of the hill as
## it is drawn (Vector2 -> metres), C = the numbers. Returns, for each point round the edge, the height of the hill there and where the bank begins and ends:
## {"foot": the edge of the flat ground, "top": the bank's other end (on the hill), "y": height of that end, "lip", "lip_y": where it begins to go down from there, "up": the hill is higher here}.
static func edge(at: Vector2, y: float, rim: Callable, land: Callable, C: Dictionary) -> Array:
	var out := []
	for k in AROUND:
		var a := TAU * k / AROUND
		var d := Vector2.from_angle(a)
		var r: float = rim.call(a)
		var over := r + float(C.over)
		var g: float = land.call(at + d * over)
		if g > y:
			var back := minf((g - y) * float(C.lean_up), minf(float(C.most_up), r * 0.4))
			var lip := at + d * (r - float(C.lip))                      # (over the ragged edge of the hill, and only then down)
			out.append({"foot": at + d * (r - float(C.lip) - back), "lip": lip, "lip_y": maxf(g, land.call(lip)) + float(C.lies), "top": at + d * over, "y": g + float(C.lies), "up": true})
			continue
		var t := 0.0                                              # (down: out until the bank meets the hill)
		while t < float(C.most_down) and y - t / float(C.lean_down) > float(land.call(at + d * (over + t))):
			t += 0.1
		var e := at + d * (over + t)
		out.append({"foot": at + d * r, "lip": at + d * r, "lip_y": y + float(C.lies), "top": e, "y": minf(float(land.call(e)) + float(C.lies), y + float(C.lies)), "up": false})
	return out


## Draws it below `root`.
static func draw(root: Node3D, at: Vector2, y: float, rim: Callable, land: Callable) -> MeshInstance3D:
	Levelling.ready()
	var C: Dictionary = Levelling.cfg.site_ground
	var E := edge(at, y, rim, land, C)
	var mb := MeshBuilder.new()
	var o := root.position
	var up := y + float(C.lies)
	var soft := float(C.soft)
	var v := func(p: Vector2, h: float) -> Vector3: return Vector3(p.x, h, p.y) - o
	var far := Vector2(soft, 0.0)
	for k in AROUND:
		var a: Dictionary = E[k]
		var b: Dictionary = E[(k + 1) % AROUND]
		var fa: Vector2 = a.foot
		var fb: Vector2 = b.foot
		var ia := fa.move_toward(at, soft)
		var ib := fb.move_toward(at, soft)
		var ua := Vector2.ZERO if a.up else far                    # (the pebbles gather at the foot of a bank that goes up)
		var ub := Vector2.ZERO if b.up else far
		mb.tri("earth", v.call(at, up), v.call(ib, up), v.call(ia, up), Vector3.UP, Color.WHITE, far, far, far)
		mb.quad("earth", v.call(fa, up), v.call(fb, up), v.call(ib, up), v.call(ia, up), Vector3.UP, Color.WHITE, [ua, ub, far, far])
		var p0: Vector3 = v.call(fa, up)
		var p1: Vector3 = v.call(fb, up)
		var q0: Vector3 = v.call(a.top, a.y)
		var q1: Vector3 = v.call(b.top, b.y)
		var l0: Vector3 = v.call(a.lip, a.lip_y)
		var l1: Vector3 = v.call(b.lip, b.lip_y)
		var n := (l1 - p0).cross(l0 - p1)
		n = (n if n.y > 0.0 else -n).normalized()
		mb.quad("earth", l0, l1, p1, p0, n if a.up or b.up else Vector3.UP, Color.WHITE, [far, far, ub, ua])
		n = (q1 - l0).cross(q0 - l1)
		n = (n if n.y > 0.0 else -n).normalized()
		mb.quad("earth", q0, q1, l1, l0, n, Color.WHITE, [far, far, far, far])
		var ra := (a.top as Vector2) + ((a.top as Vector2) - at).normalized() * float(C.beyond)      # (and on under the hill's own ground: its cut edge is ragged, and wider before a terrace wall)
		var rb := (b.top as Vector2) + ((b.top as Vector2) - at).normalized() * float(C.beyond)
		mb.quad("earth", v.call(ra, float(land.call(ra)) - float(C.under)), v.call(rb, float(land.call(rb)) - float(C.under)), q1, q0, n, Color.WHITE, [far, far, far, far])
	var mi := MeshInstance3D.new()
	mi.name = "SiteGround"
	mi.mesh = mb.commit({"earth": material()})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi


## The boxes view: of what is placed (the children of `node`, one for each thing) only the ground is seen: the paving of the piazzas with its walls and stairs, the
## quays, and the earth of a town being built. boxes = false shows again what was hidden here.
static func boxes_view(node: Node3D, boxes: bool) -> void:
	for root in node.get_children():
		if root.is_queued_for_deletion():
			continue
		var kind := str(root.get_meta("svc_kind", ""))
		var i := 0
		for c in root.get_children():
			if c is Node3D:
				var ground := kind == "quay" and i == 0 or Towns.has_piazza(kind) and (c is GeometryInstance3D or c.name == "PiazzaModel")
				if boxes and not ground and (c as Node3D).visible:
					(c as Node3D).visible = false
					c.set_meta("hidden_in_boxes", true)
				elif not boxes and c.has_meta("hidden_in_boxes"):
					(c as Node3D).visible = true
					c.remove_meta("hidden_in_boxes")
			i += 1
