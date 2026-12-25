extends SceneTree
## T1: writes a rig's mesh, its numbers and a hull to a file for preview.py, which draws them without Godot's renderer.
##   godot --headless --path godot -s $PWD/tools/kit/props/big_boats/rig/preview/dump.gd -- --boat=tartana --out=/tmp/x

func _init() -> void:
	var id := "tartana"
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--boat="):
			id = a.trim_prefix("--boat=")
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var D: Dictionary = BigBoats.numbers()[id]
	var t0 := Time.get_ticks_usec()
	var m := BigRig.make(D)
	print("%s: %s triangles near, further, far; near: %s; %d corners; made in %.1f ms" % [id, m.get_meta("lighter"), m.get_meta("count"), m.surface_get_array_len(0), (Time.get_ticks_usec() - t0) / 1000.0])
	var g := BigRig.new()
	g._make(D.rig, D.sail)
	var f := FileAccess.open("%s/%s.rig" % [out, id], FileAccess.WRITE)
	f.store_32(g.v.size())
	for a in [g.v.to_byte_array(), g.n.to_byte_array(), g.uv.to_byte_array(), g.uv2.to_byte_array(), g.c0.to_byte_array(), g.c1.to_byte_array(), g.c2.to_byte_array()]:
		f.store_buffer(a)
	for k in 3:
		f.store_32(g.idx[k].size())
		f.store_buffer((g.idx[k] as PackedInt32Array).to_byte_array())
	f.close()
	var mat := BigRig.paint(D, BigBoats.cfg.look)
	var t := ""
	for p in mat.shader.get_shader_uniform_list():
		var v = mat.get_shader_parameter(p.name)
		var a := []
		if v is Color:
			v = v.srgb_to_linear()
			a = [v.r, v.g, v.b]
		elif v is Vector2:
			a = [v.x, v.y]
		elif v is Vector3:
			a = [v.x, v.y, v.z]
		elif v is Vector4:
			a = [v.x, v.y, v.z, v.w]
		elif v is float or v is int:
			a = [v]
		if not a.is_empty():
			t += "%s %d %s\n" % [p.name, a.size(), " ".join(a.map(func(x): return str(x)))]
	FileAccess.open("%s/%s.uni" % [out, id], FileAccess.WRITE).store_string(t)
	# the hull: the new one, or the old model's while there is none
	var h := FileAccess.open("%s/%s.hull" % [out, id], FileAccess.WRITE)
	if ResourceLoader.exists("res://kit/props/bigboats/%s.res" % id):
		_tris(h, (load("res://kit/props/bigboats/%s.res" % id) as Resource).get_meta("hull"), 0, Transform3D.IDENTITY, Color(0, 0, 0, 0))
	else:
		var was: Node3D = (load("res://kit/props/boats/%s.glb" % id) as PackedScene).instantiate()
		var hull := was.get_node("Afloat/Afloat_boat") as MeshInstance3D
		for s in hull.mesh.get_surface_count():
			var c := (hull.mesh.surface_get_material(s) as StandardMaterial3D).albedo_color
			_tris(h, hull.mesh, s, Transform3D(Basis.from_scale(Vector3.ONE * BoatSizes.scale(id))), c)
		was.free()
		var a := BigRig.v3(D.rig.mast_foot)
		var b := BigRig.v3(D.rig.mast_head)
		var cy := CylinderMesh.new()
		cy.height = a.distance_to(b)
		cy.bottom_radius = D.rig.mast_thick[0]
		cy.top_radius = D.rig.mast_thick[1]
		cy.radial_segments = 12
		_tris(h, cy, 0, Transform3D(Basis(Vector3.RIGHT, atan2(b.z - a.z, b.y - a.y)), (a + b) / 2.0), Color(0.5, 0.36, 0.22))
		a = BigRig.v3(D.rig.bowsprit[0])
		b = BigRig.v3(D.rig.bowsprit[1])
		cy.height = a.distance_to(b)
		cy.bottom_radius = D.rig.bowsprit_thick[0]
		cy.top_radius = D.rig.bowsprit_thick[1]
		_tris(h, cy, 0, Transform3D(Basis(Vector3.RIGHT, atan2(b.z - a.z, b.y - a.y)), (a + b) / 2.0), Color(0.5, 0.36, 0.22))
	h.close()
	quit()


## each corner: place, normal, colour (r, g, b, 1), or the picture's (u, v, trim, 0)
func _tris(h: FileAccess, m: Mesh, s: int, t: Transform3D, c: Color) -> void:
	var A := m.surface_get_arrays(s)
	var v: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = A[Mesh.ARRAY_NORMAL]
	var l := c.srgb_to_linear()
	for i in (A[Mesh.ARRAY_INDEX] as PackedInt32Array):
		var p := t * v[i]
		var q := (t.basis * n[i]).normalized()
		var e := [l.r, l.g, l.b, 1.0]
		if c.a == 0.0:
			e = [A[Mesh.ARRAY_TEX_UV][i].x, A[Mesh.ARRAY_TEX_UV][i].y, A[Mesh.ARRAY_TEX_UV2][i].x, 0.0]
		for x in [p.x, p.y, p.z, q.x, q.y, q.z] + e:
			h.store_float(x)
