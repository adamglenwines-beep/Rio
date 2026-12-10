class_name ViewFader
extends Node3D
## See-through buildings (v1.21). A building that stands between the camera and what is being
## looked at turns into a faint ghost of itself, so it does not block the view. It still casts
## its shadow, so the light on the street does not change.
##
## What counts as "in the way":
##   - anything between the camera and the spot on the ground in the middle of the screen
##     (only when zoomed in closer than CENTRE_WITHIN, so an overview is left whole)
##   - with `cursor` on (the path-drawing field): anything hiding the ground under the mouse
##   - a building the camera is inside, or right up against, is hidden altogether
## The building being looked at (the one the spot is in) is never ghosted.
##
## Buildings are added with add(): the node, its outline on the ground (world x, z) and the
## height of its walls. main.gd does this for every kit house and code-built house.

const CENTRE_WITHIN := 60.0       # metres: no centre-of-screen fading when zoomed out further than this
const MARGIN := 0.7               # metres either side of the line of sight that count as in the way
const KEEP := 1.5                 # metres short of the spot looked at where the line of sight stops
const ROOF := 2.2                 # metres added to the wall height for the roof
const LINGER := 0.25              # seconds a building stays a ghost after it stops being in the way
const GHOST := Color(1.0, 0.96, 0.88, 0.13)
const GHOST_EDGE := Color(0.25, 0.18, 0.12, 0.5)

var cam: Camera3D
var enabled := false               # v1.55: off by default (Adam, 10 Dec); the button or --fade turns it on
var cursor := false
var instant := false              # no lingering (screenshots)
var fixed_mouse = null            # a pretend mouse position (screenshots)
var items := []
var _mat := StandardMaterial3D.new()
var _edge := StandardMaterial3D.new()


func _ready() -> void:
	name = "ViewFader"
	for m in [_mat, _edge]:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.albedo_color = GHOST
	_edge.albedo_color = GHOST_EDGE


func add(node: Node3D, outline: PackedVector2Array, wall_top: float, base := 0.0) -> void:
	var c := Vector2.ZERO
	for q in outline:
		c += q
	c /= outline.size()
	var r := 0.0
	for q in outline:
		r = maxf(r, c.distance_to(q))
	items.append({"node": node, "poly": outline, "top": wall_top, "base": base, "c": c, "r": r, "state": 0, "last": -10.0,
		"ghost": null, "geoms": [], "casts": []})


func set_enabled(on: bool) -> void:
	enabled = on
	if not on:
		for it in items:
			if is_instance_valid(it.node):
				_set_state(it, 0)


func _process(_dt: float) -> void:
	if cam == null:
		return
	# forget buildings that have been removed
	var k := items.size() - 1
	while k >= 0:
		if not is_instance_valid(items[k].node) or items[k].node.is_queued_for_deletion():
			if items[k].ghost != null and is_instance_valid(items[k].ghost):
				items[k].ghost.queue_free()
			items.remove_at(k)
		k -= 1
	if not enabled:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var p := cam.global_position
	var sights := []
	if float(cam.get("cur_dist")) < CENTRE_WITHIN:
		sights.append(cam.get("cur_target"))
	if cursor:
		var mouse = fixed_mouse if fixed_mouse != null else get_viewport().get_mouse_position()
		if fixed_mouse != null or get_viewport().get_visible_rect().has_point(mouse):
			var g = cam.call("ground_under", mouse)
			if g != null and p.distance_to(g) < 400.0:
				sights.append(g)
	for it in items:
		var want := 0
		var c: Vector2 = it.c
		var p2 := Vector2(p.x, p.z)
		if p.y < float(it.top) + ROOF + 1.0 and p.y > float(it.base) - 1.0 and p2.distance_to(c) < float(it.r) + 1.5 and _near(it.poly, p2, 1.2):
			want = 2
		else:
			for t in sights:
				if _blocks(it, p, t):
					want = 1
					break
		if want != 0:
			it.last = now
		elif it.state != 0 and not instant and now - float(it.last) < LINGER:
			want = it.state
		if want != it.state:
			_set_state(it, want)


## Is point q inside the outline, or within `m` of its edge?
static func _near(poly: PackedVector2Array, q: Vector2, m: float) -> bool:
	if Geometry2D.is_point_in_polygon(q, poly):
		return true
	for i in poly.size():
		if Geometry2D.get_closest_point_to_segment(q, poly[i], poly[(i + 1) % poly.size()]).distance_to(q) < m:
			return true
	return false


## Does this building stand in the line of sight from the camera `p` to the spot `t`?
func _blocks(it: Dictionary, p: Vector3, t: Vector3) -> bool:
	var poly: PackedVector2Array = it.poly
	var t2 := Vector2(t.x, t.z)
	if Geometry2D.is_point_in_polygon(t2, poly):
		return false                                            # it is the building being looked at
	var top: float = float(it.top) + ROOF
	var f0 := 0.0
	if p.y > top:
		if t.y >= top:
			return false
		f0 = (p.y - top) / (p.y - t.y)                          # the sight line is above the roof until here
	var a := Vector2(p.x, p.z).lerp(t2, f0)
	var ln := a.distance_to(t2)
	if ln < KEEP + 0.2:
		return false
	var b := a.lerp(t2, (ln - KEEP) / ln)
	var c: Vector2 = it.c
	if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) > float(it.r) + MARGIN:
		return false
	if Geometry2D.is_point_in_polygon(a, poly) or Geometry2D.is_point_in_polygon(b, poly):
		return true
	for i in poly.size():
		var pts := Geometry2D.get_closest_points_between_segments(a, b, poly[i], poly[(i + 1) % poly.size()])
		if pts[0].distance_to(pts[1]) < MARGIN:
			return true
	return false


func _set_state(it: Dictionary, state: int) -> void:
	if it.geoms.is_empty():
		var stack := [it.node]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is GeometryInstance3D:
				it.geoms.append(n)
				it.casts.append(n.cast_shadow)
			for ch in n.get_children():
				stack.append(ch)
	for i in it.geoms.size():
		var g: GeometryInstance3D = it.geoms[i]
		if is_instance_valid(g):
			g.cast_shadow = it.casts[i] if state == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if state == 1 and it.ghost == null:
		it.ghost = _ghost(it)
		add_child(it.ghost)
	if it.ghost != null:
		it.ghost.visible = state == 1
	it.state = state


## The ghost: the building's outline pulled up to the height of its walls, as a faint film with
## darker edges.
func _ghost(it: Dictionary) -> MeshInstance3D:
	var poly: PackedVector2Array = it.poly
	var n := poly.size()
	var y0: float = float(it.base) + 0.05
	var y1: float = it.top
	var v := PackedVector3Array()
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		v.append_array([Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y),
			Vector3(a.x, y0, a.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)])
	var tri := Geometry2D.triangulate_polygon(poly)
	for i in tri:
		v.append(Vector3(poly[i].x, y1, poly[i].y))
	var lines := PackedVector3Array()
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		lines.append_array([Vector3(a.x, y1, a.y), Vector3(b.x, y1, b.y), Vector3(a.x, y0, a.y), Vector3(a.x, y1, a.y),
			Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y)])
	var mesh := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, _mat)
	var arr2 := []
	arr2.resize(Mesh.ARRAY_MAX)
	arr2[Mesh.ARRAY_VERTEX] = lines
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arr2)
	mesh.surface_set_material(1, _edge)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
