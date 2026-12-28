extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## Which drawn things cover a spot: --spot=x,z,radius: every mesh whose own triangles come within the radius, with its material and height.

func run(m) -> void:
	QA.prep(m, 11.5)
	for i in 5:
		await m.get_tree().process_frame
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--spot="):
			continue
		var b: PackedStringArray = a.trim_prefix("--spot=").split(",")
		var at := Vector2(float(b[0]), float(b[1]))
		var r := float(b[2])
		print("QA spot %s ground %.2f" % [str(at), PlotField.height(at.x, at.y)])
		var todo: Array = [m]
		while not todo.is_empty():
			var n: Node = todo.pop_back()
			todo.append_array(n.get_children())
			if not (n is MeshInstance3D) or not (n as Node3D).is_visible_in_tree() or n.mesh == null:
				continue
			var mi: MeshInstance3D = n
			var g: Transform3D = mi.global_transform
			var bb: AABB = g * mi.mesh.get_aabb()
			if at.x < bb.position.x - r or at.x > bb.end.x + r or at.y < bb.position.z - r or at.y > bb.end.z + r:
				continue
			for si in mi.mesh.get_surface_count():
				var arr: Array = mi.mesh.surface_get_arrays(si)
				if arr.is_empty() or arr[0] == null:
					continue
				var v: PackedVector3Array = arr[0]
				var ix = arr[Mesh.ARRAY_INDEX]
				var cnt: int = ix.size() if ix != null else v.size()
				var hit := 0
				var ex := ""
				for k in range(0, cnt - 2, 3):
					var p: Vector3 = g * ((v[ix[k]] + v[ix[k + 1]] + v[ix[k + 2]]) / 3.0 if ix != null else (v[k] + v[k + 1] + v[k + 2]) / 3.0)
					if Vector2(p.x, p.z).distance_to(at) < r:
						hit += 1
						if hit <= 2:
							ex += " %.2v" % p
				if hit > 0:
					var mat = mi.material_override if mi.material_override else mi.mesh.surface_get_material(si)
					var ms := str(mat)
					for k in m.mats:
						if m.mats[k] == mat:
							ms = "mats." + str(k)
					if mat is StandardMaterial3D:
						ms += " " + str(mat.albedo_color) + (" " + mat.albedo_texture.resource_path if mat.albedo_texture else "")
					print("QA   %s surf %d: %d tris%s | %s" % [str(m.get_path_to(mi)).right(60), si, hit, ex, ms])
	print("QA who: done")
	m.get_tree().quit()
