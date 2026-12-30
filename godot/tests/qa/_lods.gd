extends SceneTree
func _init():
	var V = load("res://scripts/decor_view.gd")
	V.own("Flag")
	for k in V._own:
		var s = RenderingServer.mesh_get_surface(V._own[k].get_rid(), 0)
		print(k, " ", s.index_count / 3, " ", s.get("lods", []).map(func(l): return [snappedf(l.edge_length, 0.0001), l.index_data.size() / (2 if s.vertex_count < 65536 else 4) / 3]))
	quit()
