class_name InUseShape
extends RefCounted


static func key_of(mesh: Mesh) -> String:
	if not mesh is ArrayMesh:
		return ""
	var w := ""
	for s in mesh.get_surface_count():
		w += "%d.%d " % [(mesh as ArrayMesh).surface_get_array_len(s), (mesh as ArrayMesh).surface_get_array_index_len(s)]
	return w + str((mesh.get_aabb().size * 100.0).round())
