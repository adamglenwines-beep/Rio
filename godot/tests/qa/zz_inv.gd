extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
var m
func run(main) -> void:
	m = main
	m.get_viewport().disable_3d = true
	for i in 30: await m.get_tree().process_frame
	var f = m.field
	f.refresh(); f.finish_steps()
	for i in 30: await m.get_tree().process_frame
	var by := {}
	var st := [f]
	while not st.is_empty():
		var n = st.pop_back()
		for c in n.get_children(): st.append(c)
		var keys := []
		if n is MeshInstance3D and n.mesh:
			for i in n.mesh.get_surface_count():
				var mt = n.get_active_material(i)
				var w := str(mt)
				if mt is ShaderMaterial: w = mt.shader.resource_path.get_file() if mt.shader.resource_path != "" else "code:" + mt.shader.code.left(60).replace("\n"," ")
				elif mt: w = "std " + mt.resource_name + " " + (mt.albedo_texture.resource_path.get_file() if mt is BaseMaterial3D and mt.albedo_texture else "")
				keys.append(["MESH", w, 1])
		elif n is MultiMeshInstance3D and n.multimesh:
			keys.append(["MM", n.name.rstrip("0123456789"), n.multimesh.instance_count])
		if keys.is_empty(): continue
		var top = n
		var path := ""
		while top != f:
			path = str(top.name).rstrip("0123456789@") + "/" + path
			top = top.get_parent()
		path = "/".join(Array(path.split("/")).slice(0,4))
		for k in keys:
			var kk := "%s | %s | %s" % [path, k[0], k[1]]
			by[kk] = by.get(kk, 0) + k[2]
	var l := by.keys(); l.sort()
	for k in l: print("INV ", k, " = ", by[k])
	print("INV lanes ", f.plots.lines.size(), " mats ", f.mats.keys())
	m.get_tree().quit()
