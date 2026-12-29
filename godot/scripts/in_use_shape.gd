class_name InUseShape
extends RefCounted
## X4 (25 Dec 2026): the simple shape of a whole building, for the white line round it (track_view.gd draws that line eight times over, so it must not carry
## every roof tile, shutter and flower). Nothing is read back from the graphics card here; that would hold the picture up.
## - a building model or a loose thing: its simple shape from kit/outlines.res (made by tools/bake_outlines.gd);
## - a flat piece of a house's wall (a window with its frame, a shutter, a flower box): a plain box as big as it is;
## - anything else (a roof with its near tiles, a chimney, a flight of steps): the thing itself, "whole".
## Numbers: data/track.json -> clear.in_use.

const CORNERS := [0, 2, 1, 1, 2, 3, 4, 5, 6, 5, 7, 6, 0, 1, 4, 1, 5, 4, 2, 6, 3, 3, 6, 7, 0, 4, 2, 2, 4, 6, 1, 3, 5, 3, 7, 5]   # the twelve triangles of a box

static var _shapes := {}
static var _box_idx := PackedInt32Array()     # the corners of many boxes one after the other, as far as they were needed


## What a model is known by: how many corners each of its surfaces has, and its size. A model that was changed is not found, and then drawn whole.
static func key_of(mesh: Mesh) -> String:
	if not mesh is ArrayMesh:
		return ""
	var w := ""
	for s in mesh.get_surface_count():
		w += "%d.%d " % [(mesh as ArrayMesh).surface_get_array_len(s), (mesh as ArrayMesh).surface_get_array_index_len(s)]
	return w + str((mesh.get_aabb().size * 100.0).round())


static func ready() -> void:
	if _shapes.is_empty():
		_shapes = (load("res://kit/outlines.res") as Resource).get_meta("shapes")


## {"at", "idx": the simple shapes together, in the building's own measure; "whole": [[mesh, where, the piece itself]]}. C = track.json clear.in_use.
static func of(root: Node3D, C: Dictionary) -> Dictionary:
	ready()
	var box := PackedVector3Array()
	var at := PackedVector3Array()
	var idx := PackedInt32Array()
	var whole := []
	var thin := float(C.thin)
	var leave: Array = C.leave
	var in_root := {}                                           # node -> where it stands in the building
	in_root[root] = Transform3D.IDENTITY
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or mi.layers == SunReach.SHEET or str(mi.name) == "Panes" or (not mi.visible and str(mi.name) != "RoofTilesFar") or leave.any(func(w): return str(mi.name).begins_with(w)):
			continue
		var T := _where(mi, in_root, root)
		var known = _shapes.get(key_of(mi.mesh))
		if known != null:
			var first := at.size()
			at.append_array(T * (known.at as PackedVector3Array))
			for i: int in known.idx:
				idx.append(first + i)
			continue
		var b := mi.mesh.get_aabb()
		var s := b.size * T.basis.get_scale()
		var least := minf(s.x, minf(s.y, s.z))
		var deep := s.x + s.y + s.z - least - maxf(s.x, maxf(s.y, s.z))
		if least > thin or deep > float(C.flat) or (deep > float(C.arm[0]) and deep < float(C.arm[1]) and least < float(C.arm[2])):   # (a gutter's pipe that reaches out from the wall is no box, nor is wide paving)
			whole.append([mi.mesh, T, mi])
			continue
		var p := b.position
		var e := b.end
		box.append_array(T * PackedVector3Array([p, Vector3(e.x, p.y, p.z), Vector3(p.x, e.y, p.z), Vector3(e.x, e.y, p.z),
			Vector3(p.x, p.y, e.z), Vector3(e.x, p.y, e.z), Vector3(p.x, e.y, e.z), e]))
	var n := box.size()
	while _box_idx.size() < n / 8 * 36:
		var f := _box_idx.size() / 36 * 8
		for c in CORNERS:
			_box_idx.append(f + c)
	var all := _box_idx.slice(0, n / 8 * 36)                    # the boxes first: their corners need no counting on
	if n == 0:
		all = idx
	else:
		for i in idx:
			all.append(n + i)
	box.append_array(at)
	return {"at": box, "idx": all, "whole": whole}


static func _where(n: Node, in_root: Dictionary, root: Node3D) -> Transform3D:
	if not in_root.has(n):
		if n is Node3D and ((n as Node3D).top_level or not n.get_parent() is Node3D):   # (O12: it stands in the world by itself, under a plain node: its place was added twice, and the line lay out at sea)
			in_root[n] = (root.global_transform if root.is_inside_tree() else root.transform).affine_inverse() * (n as Node3D).transform
		else:
			var T := _where(n.get_parent(), in_root, root)
			in_root[n] = T * (n as Node3D).transform if n is Node3D else T
	return in_root[n]
