class_name HiddenThings
extends RefCounted
## HI1 (28 Dec 2026): what stands behind a house or behind a hill is left out before the graphics card hears of it. Each house carries a plain
## blocker (its walls as upright sheets, a little inside the real ones); the hills are their own far, lower shape, sunk a little so that ground dug
## away never lies behind them. Godot asks these blockers before each picture, on the processor. Shadows are not touched: what is hidden still
## throws its own. Off until it has been timed on Adam's PC (data/less_painting.json, "hidden"); the start word --hidethings puts it on.

static var _on := -1                                           # -1 = not asked yet
static var _houses: Array[OccluderInstance3D] = []            # the houses' blockers
static var _eye := Vector3.INF


static func on() -> bool:
	if _on < 0:
		LessPainting.ready()
		_on = 1 if LessPainting.on and (bool(LessPainting.cfg.hidden.on) or "--hidethings" in OS.get_cmdline_user_args()) else 0
	return _on == 1


## Before every picture in which the eye has moved: a house it stands in, or right beside, hides nothing.
static func _before() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var cam := tree.root.get_camera_3d() if tree != null else null
	if cam == null or cam.global_position == _eye:
		return
	_eye = cam.global_position
	var by := float(LessPainting.cfg.hidden.beside)
	for i in range(_houses.size() - 1, -1, -1):
		var o := _houses[i]
		if not is_instance_valid(o):
			_houses.remove_at(i)
		elif o.is_inside_tree():
			var box: AABB = o.get_meta("box")
			var yes := not box.grow(by).has_point(o.global_transform.affine_inverse() * _eye)
			if o.visible != yes:
				o.visible = yes


## Leaving out put on or off for this picture; the blockers stay.
static func use(vp: Viewport, yes: bool) -> void:
	vp.use_occlusion_culling = yes and on()


## A house's blocker, made with the house: it comes, moves, hides and goes with it. pts: its corners; high: its walls' height.
static func house(root: Node3D, pts: Array, high: float) -> void:
	if not on():
		return
	var C: Dictionary = LessPainting.cfg.hidden
	var inside := float(C.inside)
	var foot := float(C.foot)
	var top := high - float(C.under_eaves)
	var small := Geometry2D.offset_polygon(PackedVector2Array(pts), -inside)
	if small.size() != 1 or top < foot + 1.0:
		return                                                 # (too thin to hide anything)
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	var p: PackedVector2Array = small[0]
	for i in p.size():
		v.append(Vector3(p[i].x, foot, p[i].y))
		v.append(Vector3(p[i].x, top, p[i].y))
		var j := (i + 1) % p.size()
		ix.append_array([i * 2, i * 2 + 1, j * 2 + 1, i * 2, j * 2 + 1, j * 2])
	for t in Geometry2D.triangulate_polygon(p):                # (a lid, for looking down on it)
		ix.append(t * 2 + 1)
	var o := _blocker(root, v, ix)
	var box := AABB(v[0], Vector3.ZERO)
	for q in v:
		box = box.expand(q)
	o.set_meta("box", box)
	_houses.append(o)
	_eye = Vector3.INF
	if not RenderingServer.frame_pre_draw.is_connected(_before):
		RenderingServer.frame_pre_draw.connect(_before)


## The hills: the far shape of an island's ground.
static func hills(island: Node3D) -> void:
	if not on() or island == null:
		return
	var down := Vector3(0.0, float(LessPainting.cfg.hidden.hills_down), 0.0)
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	var all := island.find_children("*", "MeshInstance3D", true, false)
	if island is MeshInstance3D:
		all.append(island)
	for m: MeshInstance3D in all:
		for s in m.mesh.get_surface_count() if m.mesh != null else 0:
			var a := m.mesh.surface_get_arrays(s)
			var at := v.size()
			for q: Vector3 in a[Mesh.ARRAY_VERTEX]:
				v.append(m.global_transform * q - down)
			if a[Mesh.ARRAY_INDEX] == null:
				continue
			for k: int in a[Mesh.ARRAY_INDEX]:
				ix.append(at + k)
	if not ix.is_empty():
		_blocker(island.get_parent(), v, ix)


static func _blocker(under: Node, v: PackedVector3Array, ix: PackedInt32Array) -> OccluderInstance3D:
	var s := ArrayOccluder3D.new()
	s.set_arrays(v, ix)
	var o := OccluderInstance3D.new()
	o.name = "Hides"
	o.occluder = s
	under.add_child(o)
	return o
