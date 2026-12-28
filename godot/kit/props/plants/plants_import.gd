@tool
extends EditorScenePostImport
## AS1: run by Godot when it takes in a .glb of this folder (named in its .import file). Each piece lies there as three surfaces: near, farther, far. They become one
## surface with Godot's own table of lighter versions, so that it swaps them by itself and a piece is one draw call. PropKit gives them the one material of the pack
## (plants.tres; not here, because its picture may not have been taken in yet when this runs).
## The numbers: how coarse (in metres) each lighter version is. Godot takes it once that is under one dot of the screen: 0.018 at about 25 m, 0.043 at about 60 m.
const COARSE := [0.018, 0.043]


func _post_import(scene: Node) -> Object:
	var mat := StandardMaterial3D.new()
	mat.resource_name = "Plants"
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var from := mi.mesh
		var all := []
		var lods := {}
		var first := PackedInt32Array()
		var n := 0
		for s in from.get_surface_count():
			var a := from.surface_get_arrays(s)
			var idx := PackedInt32Array()
			for i: int in a[Mesh.ARRAY_INDEX]:
				idx.append(i + n)
			n += (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			if s == 0:
				first = idx
				all = [a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_TEX_UV], a[Mesh.ARRAY_COLOR]]
			else:
				all[0].append_array(a[Mesh.ARRAY_VERTEX])
				all[1].append_array(a[Mesh.ARRAY_NORMAL])
				all[2].append_array(a[Mesh.ARRAY_TEX_UV])
				all[3].append_array(a[Mesh.ARRAY_COLOR])
				lods[COARSE[s - 1]] = idx
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = all[0]
		b[Mesh.ARRAY_NORMAL] = all[1]
		b[Mesh.ARRAY_TEX_UV] = all[2]
		b[Mesh.ARRAY_COLOR] = all[3]
		b[Mesh.ARRAY_INDEX] = first
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], lods)
		m.surface_set_material(0, mat)
		m.surface_set_name(0, "Plants")
		m.resource_name = from.resource_name
		mi.mesh = m
	return scene
