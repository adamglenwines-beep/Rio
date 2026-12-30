@tool
extends EditorScenePostImport
## DECO2: run by Godot when it takes in decor.glb (named in decor.glb.import). The simpler copies for far away are Godot's own; but it judges by how the faces are lit as well, and so would keep a
## whole lamp post of 2600 triangles up to 60 metres and more. Here each copy is told from where on it may stand in: FROM = how coarse (in metres) it counts; Godot takes it once that is under one
## dot of the screen: 0.013 at about 17 m, 0.035 at about 45 m, 0.085 at about 110 m.
const FROM := [0.013, 0.035, 0.085, 0.16]


func _post_import(scene: Node) -> Object:
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var was := RenderingServer.mesh_get_surface(mi.mesh.get_rid(), 0)
		var lods := {}
		var i := 0
		for l: Dictionary in was.get("lods", []):
			var b: PackedByteArray = l.index_data
			var idx := PackedInt32Array()
			if int(was.vertex_count) <= 65536:
				for k in b.size() / 2:
					idx.append(b.decode_u16(k * 2))
			else:
				idx = b.to_int32_array()
			lods[FROM[i] if i < FROM.size() else FROM[-1] * (i - 2)] = idx
			i += 1
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mi.mesh.surface_get_arrays(0), [], lods)
		m.surface_set_material(0, mi.mesh.surface_get_material(0))
		m.resource_name = mi.mesh.resource_name
		mi.mesh = m
	return scene
