extends RefCounted
## TOP20 (30 Dec 2026): what is really drawn, asset by asset, counted by Godot itself. A saved town stands still at High; everything is hidden, then one asset after the other is shown alone
## and Godot's own totals for that picture are read: things, drawing orders and triangles, seen and for the shadows, with the simpler shapes it picked at that distance. Afterwards the sum is held against its totals
## for the whole picture. One thing Godot counts wrongly itself is put right: of a batch of many copies (MultiMesh) that HAS simpler shapes it counts one copy only (4.8, render_forward_clustered.cpp).
## Needs the PC renderer (a cloud machine will do, no time is measured). It only looks: nothing is kept.
##   godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 1920x1061 -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/top20_count.gd --out=<folder> [--dists=60,22,120] [--nopic]
const QA := preload("res://tests/qa/qa.gd")
const N := preload("res://tests/qa/top20_names.gd")
const SEEN := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE
const SHADE := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW
var rid: RID
var tree: SceneTree
var drawn := 0
var said2 := 0
var kept := {}                                                 # mesh -> what is known of it


func run(m) -> void:
	tree = m.get_tree()
	var vp: Viewport = m.get_viewport()
	rid = vp.get_viewport_rid()
	var out := QA.arg("out")
	DirAccess.make_dir_recursive_absolute(out)
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	vp.disable_3d = true
	for i in 60: await tree.process_frame
	while not m.field._steps.is_empty(): await tree.process_frame
	var Q: Object = load("res://scripts/quality.gd")
	Q.call("ready")
	Q.call("set_level", "high", false)
	var big: int = Towns.ids()[0]
	for t in Towns.ids():
		if Play.families(int(t)) > Play.families(big): big = int(t)
	var well: Vector2 = Towns.book(big).at
	var all_out := {}
	var save := QA.arg("qasave")
	for ds in QA.arg("dists", "60,22,120").split(","):
		var dist := float(ds)
		vp.disable_3d = true
		m.sun_follows = false
		m._set_time(10.0)
		m.cam.set_view({"target": Vector3(well.x, maxf(0.0, m.cam.ground_h(well.x, well.y)), well.y), "yaw": 75.0, "pitch": -36.0, "dist": dist, "fov": 45.0})
		for i in 90: await tree.process_frame                  # (near roofs and grass are made a few a frame)
		RoofTiles.pump(-1.0)
		for i in 10: await tree.process_frame
		vp.disable_3d = false
		var big_totals := {}
		if not QA.has("nopic"):
			for i in 2: await tree.process_frame
			await RenderingServer.frame_post_draw
			big_totals = _totals()
			print("COUNT %s %s full size: %s" % [save, ds, str(big_totals)])
			vp.get_texture().get_image().save_jpg(out + "/%s-%s.jpg" % [save, ds], 0.9)
		# the same picture from a tenth of the dots: Godot chooses its simpler shapes by the size of the window, which stays
		var was := [vp.scaling_3d_mode, vp.scaling_3d_scale, vp.msaa_3d]
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = 0.1
		vp.msaa_3d = Viewport.MSAA_DISABLED
		RenderingServer.directional_shadow_atlas_set_size(1024, true)
		m.env.ssao_enabled = false; m.env.glow_enabled = false
		for u in m.find_children("*", "CanvasLayer", true, false): u.visible = false
		for i in 2: await tree.process_frame
		await RenderingServer.frame_post_draw
		all_out[ds] = _count(m, ds, save, big_totals)
		RenderingServer.directional_shadow_atlas_set_size(8192, true)
		m.env.ssao_enabled = true; m.env.glow_enabled = true
		vp.scaling_3d_mode = was[0]; vp.scaling_3d_scale = was[1]; vp.msaa_3d = was[2]
		var f := FileAccess.open(out + "/count-%s-%s.json" % [save, ds], FileAccess.WRITE)
		f.store_string(JSON.stringify(all_out, " "))
		f.close()
	print("COUNT done")
	await tree.create_timer(0.5).timeout
	OS.kill(OS.get_process_id())


func _count(m, ds: String, save: String, big_totals: Dictionary) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var cam: Camera3D = m.get_viewport().get_camera_3d()
	var planes := cam.get_frustum()
	var eye := cam.global_position
	var parts := {}                                            # "asset|kind|file" -> the things
	var n_all := 0
	for g in tree.root.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree(): continue
		var a: Array = N.name_of(g)
		(parts.get_or_add("|".join(a), []) as Array).append(g)
		n_all += 1
	_draw()
	var whole := _totals()
	for k in parts: _show(parts[k], false)
	_draw()
	var rest := _totals()
	var rows := []
	var sum := {"seen": [0, 0, 0], "shade": [0, 0, 0]}
	var not_fitting := 0
	var said := Time.get_ticks_msec()
	var done := 0
	for k in parts:
		var L: Array = parts[k]
		done += 1
		if Time.get_ticks_msec() - said > 15000:
			said = Time.get_ticks_msec(); print("COUNT ... %d of %d parts, %d pictures, %.0f s" % [done, parts.size(), drawn, (said - t0) / 1000.0])
		_show(L, true)
		_draw()
		var T := _totals()
		var more_seen := 0
		var more_shade := 0
		var batches := []
		if T.seen[0] + T.shade[0] > 0:
			for g in L:
				if g is MultiMeshInstance3D and _copies(g) > 1 and _mesh(N.mesh_of(g)).lods: batches.append(g)
		if not batches.is_empty():
			_show(L, false)
			for q in _drawn_ones(batches):
				var g: MultiMeshInstance3D = q[0]
				var n := _copies(g)
				var K := _mesh(g.multimesh.mesh)
				var S := _shape(g, K, eye)                     # [triangles of the surfaces with simpler shapes, of those without]
				var one: int = S[0] + S[1] * n                 # what Godot says for one time it is drawn
				for w in [0, 1]:
					var got: int = q[1].seen[2] if w == 0 else q[1].shade[2]
					if got == 0 or one == 0: continue
					var times := roundi(float(got) / one)
					if times * one != got:
						not_fitting += 1
						if not_fitting < 12: print("COUNT ... does not fit: %s, %d copies, by the sum %d, by Godot %d, bias %.2f" % [k, n, one, got, g.lod_bias])
					var add: int = got * (n - 1) if S[1] == 0 else times * S[0] * (n - 1)      # (every surface with simpler shapes: Godot's own number, times the copies)
					if w == 0: more_seen += add
					else: more_shade += add
		_show(L, false)
		for i in 3:
			sum.seen[i] += T.seen[i]; sum.shade[i] += T.shade[i]
		var seen := 0; var copies := 0; var full := 0; var mem := {}; var full_all := 0
		for g in L:
			var me := N.mesh_of(g)
			if me == null: continue
			var K := _mesh(me)
			mem[me] = K.bytes
			full_all = maxi(full_all, K.tris)
			if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
			if _in_sight(g, planes, eye):
				seen += 1; copies += _copies(g); full += K.tris * _copies(g)
		var bytes := 0
		for x in mem: bytes += mem[x]
		var a: PackedStringArray = k.split("|")
		rows.append({"asset": a[0], "kind": a[1], "file": a[2], "nodes": L.size(), "nodes_in_view": seen, "copies": copies, "tris_seen": T.seen[2] + more_seen, "tris_shade": T.shade[2] + more_shade,
			"tris_seen_engine": T.seen[2], "tris_shade_engine": T.shade[2], "full_tris": full, "biggest_shape": full_all, "surfaces_seen": T.seen[0], "surfaces_shade": T.shade[0], "calls_seen": T.seen[1], "calls_shade": T.shade[1],
			"mesh_bytes": bytes, "meshes": mem.size()})
	for k in parts: _show(parts[k], true)
	_draw()
	var after := _totals()
	rows.sort_custom(func(x, y): return x.tris_seen * 2 + x.tris_shade > y.tris_seen * 2 + y.tris_shade)
	print("COUNT %s %s: %d things in %d parts; whole %s; everything hidden %s; the parts added up %s; shown again %s; batches whose shape did not fit the sum: %d; %.0f s" % [save, ds, n_all, parts.size(), str(whole), str(rest), str(sum), str(after), not_fitting,
		(Time.get_ticks_msec() - t0) / 1000.0])
	return {"full_size": big_totals, "whole": whole, "hidden": rest, "sum": sum, "after": after, "not_fitting": not_fitting, "things": n_all, "rows": rows}


## [things (surfaces), drawing orders, triangles], as Godot counted them in the last picture.
func _totals() -> Dictionary:
	var o := {}
	for x in [["seen", SEEN], ["shade", SHADE]]:
		o[x[0]] = [RenderingServer.viewport_get_render_info(rid, x[1], RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME), RenderingServer.viewport_get_render_info(rid, x[1], RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			RenderingServer.viewport_get_render_info(rid, x[1], RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)]
	return o


func _draw() -> void:
	drawn += 1
	RenderingServer.force_draw(false)
	if Time.get_ticks_msec() - said2 > 60000:
		said2 = Time.get_ticks_msec(); print("COUNT ... picture %d at %d s" % [drawn, said2 / 1000])


func _show(L: Array, yes: bool) -> void:
	for g in L: RenderingServer.instance_set_visible(g.get_instance(), yes)


## Which of these are drawn at all, each with its own totals: halved again and again, so that whole rows of things out of sight cost one picture.
func _drawn_ones(L: Array) -> Array:
	var got := []
	var todo := [L]
	while not todo.is_empty():
		var X: Array = todo.pop_back()
		_show(X, true)
		_draw()
		var T := _totals()
		_show(X, false)
		if T.seen[2] + T.shade[2] == 0: continue
		if X.size() == 1: got.append([X[0], T]); continue
		todo.append(X.slice(0, X.size() / 2)); todo.append(X.slice(X.size() / 2))
	return got


func _copies(g) -> int:
	if not g is MultiMeshInstance3D: return 1
	return g.multimesh.visible_instance_count if g.multimesh.visible_instance_count >= 0 else g.multimesh.instance_count


## surfaces: [triangles, [[edge length, triangles], ...]]; what it all weighs in the card's memory (points and lists, no pictures).
func _mesh(me: Mesh) -> Dictionary:
	if kept.has(me): return kept[me]
	var K := {"tris": 0, "lods": false, "bytes": 0, "s": []}
	for s in me.get_surface_count():
		var d := RenderingServer.mesh_get_surface(me.get_rid(), s)
		var ic := int(d.get("index_count", 0))
		var tris := (ic if ic > 0 else int(d.get("vertex_count", 0))) / 3
		var lo := []
		for l in d.get("lods", []):
			var idx: PackedByteArray = l.index_data
			lo.append([float(l.edge_length), idx.size() / (2 if int(d.vertex_count) <= 65536 else 4) / 3])
			K.bytes += idx.size()
		for w in ["vertex_data", "attribute_data", "skin_data", "index_data"]: K.bytes += (d.get(w, PackedByteArray()) as PackedByteArray).size()
		K.tris += tris
		K.lods = K.lods or not lo.is_empty()
		K.s.append([tris, lo])
	kept[me] = K
	return K


func _shape(g: GeometryInstance3D, K: Dictionary, eye: Vector3) -> Array:
	var b := g.global_transform * g.get_aabb()
	var far := (b.position - eye).max(Vector3.ZERO).max(eye - b.end).length()
	var sc := g.global_basis.get_scale().abs()
	var big := maxf(sc.x, maxf(sc.y, sc.z))
	var vp := g.get_viewport()
	var limit := vp.mesh_lod_threshold / float(vp.get_visible_rect().size.x)
	var cam := vp.get_camera_3d()
	var mul := 2.0 / cam.get_camera_projection().x.x           # (Projection.get_lod_multiplier: how wide the view is at 1 m)
	var o := [0, 0]
	for s in K.s:
		if s[1].is_empty(): o[1] += s[0]; continue
		var t: int = s[0]
		for l in s[1]:
			if l[0] * big * g.lod_bias / maxf(far * mul, 0.000001) > limit: break
			t = l[1]
		o[0] += t
	return o


func _in_sight(g: GeometryInstance3D, planes: Array, eye: Vector3) -> bool:
	var b := g.global_transform * g.get_aabb()
	var d := eye.distance_to(b.get_center())
	if g.visibility_range_end > 0.0 and d > g.visibility_range_end or g.visibility_range_begin > 0.0 and d < g.visibility_range_begin: return false
	for p: Plane in planes:
		if p.distance_to(b.get_support(-p.normal)) > 0.0: return false
	return true
