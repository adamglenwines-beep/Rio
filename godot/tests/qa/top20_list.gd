extends RefCounted
## TOP20: a plain list of everything that could be drawn (headless is enough): for finding good names for the assets.
func run(m) -> void:
	var tree: SceneTree = m.get_tree()
	Growth.speed = "paused"
	for i in 90: await tree.process_frame
	var f := FileAccess.open(preload("res://tests/qa/qa.gd").arg("out"), FileAccess.WRITE)
	for g in tree.root.find_children("*", "GeometryInstance3D", true, false):
		var me: Mesh = null
		var n := 1
		if g is MultiMeshInstance3D and g.multimesh != null:
			me = g.multimesh.mesh
			n = g.multimesh.visible_instance_count if g.multimesh.visible_instance_count >= 0 else g.multimesh.instance_count
		elif g is MeshInstance3D: me = g.mesh
		var tris := 0
		var mats := []
		var lods := 0
		if me != null:
			for s in me.get_surface_count():
				var d := RenderingServer.mesh_get_surface(me.get_rid(), s)
				tris += int(d.get("index_count", 0)) / 3 if int(d.get("index_count", 0)) > 0 else int(d.get("vertex_count", 0)) / 3
				lods = maxi(lods, (d.get("lods", []) as Array).size())
				var ma: Material = g.material_override if g.material_override != null else (g.get_surface_override_material(s) if g is MeshInstance3D and g.get_surface_override_material(s) != null else me.surface_get_material(s))
				if ma != null: mats.append(ma.resource_path if ma.resource_path != "" else ((ma as ShaderMaterial).shader.resource_path if ma is ShaderMaterial and ma.shader != null else ma.resource_name))
		var scr := ""
		var p: Node = g
		while p != null and scr == "":
			if p.get_script() != null: scr = p.get_script().resource_path.get_file()
			p = p.get_parent()
		f.store_line("\t".join([str(m.get_parent().get_path_to(g)), g.get_class(), me.resource_path if me else "-", me.resource_name if me else "", str(tris), str(lods), str(n), str(g.is_visible_in_tree()), "%.0f" % g.visibility_range_end, str(g.lod_bias), str(g.cast_shadow), scr, "|".join(mats)] + preload("res://tests/qa/top20_names.gd").name_of(g)))
	f.close()
	print("listed")
	tree.quit()
