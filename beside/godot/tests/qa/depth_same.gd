extends "res://tests/qa/stops.gd"
## Tool stops (29 Dec 2026): the water shaded while the Pier tool is in hand, worked out on another processor, against every spot asked in one go as before: the same squares and colours round every town?
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/depth_same.gd
## Ends "Depth of the water: PASS" or "FAIL".


## As it was made before (v1.550).
func _before(mid: Vector2) -> Array:
	var Z: Dictionary = f.harbour_cfg().berths.shade
	var t_need := Routes.depth_need("tartana")
	var l_need := Routes.depth_need("leudo")
	var cols := [Color(Z.gozzo[0], Z.gozzo[1], Z.gozzo[2], Z.gozzo[3]), Color(Z.tartana[0], Z.tartana[1], Z.tartana[2], Z.tartana[3]), Color(Z.any[0], Z.any[1], Z.any[2], Z.any[3])]
	var cell := float(Z.cell)
	var half := float(Z.get("around", 280.0))
	var lift := float(Z.lift)
	var verts := PackedVector3Array()
	var colours := PackedColorArray()
	var drawn := [0, 0, 0]
	var nn := int(half * 2.0 / cell)
	for j in nn:
		for i in nn:
			var q := mid + Vector2((i + 0.5) * cell - half, (j + 0.5) * cell - half)
			var deep: float = -f.height(q.x, q.y)
			if deep < float(f.harbour_cfg().berths.least_depth) or deep > float(Z.out_to):
				continue
			var band := 0 if deep < t_need else (1 if deep < l_need else 2)
			drawn[band] += 1
			var hc := cell * 0.5
			var v := [Vector3(q.x - hc, lift, q.y - hc), Vector3(q.x + hc, lift, q.y - hc), Vector3(q.x + hc, lift, q.y + hc), Vector3(q.x - hc, lift, q.y + hc)]
			for t in [0, 1, 2, 0, 2, 3]:
				verts.append(v[t])
				colours.append(cols[band])
	return [verts, colours, drawn]


func run(main) -> void:
	m = main; f = m.field
	m.get_viewport().disable_3d = true
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	PlotField.spread = true
	for i in 30: await m.get_tree().process_frame
	var bad := 0
	for way in ["cold", "ready", "levelled"]:
		for t in Towns.books:
			if not Towns.books[t].placed: continue
			f.set_tool("select")
			Towns.active = t
			if way == "levelled":                             # (a pad put into the shallow water: those squares must go)
				var at: Vector2 = Towns.books[t].at
				var spot := at
				for d in range(0, 260, 3):
					for a in 16:
						var q := at + Vector2.from_angle(TAU * a / 16.0) * d
						if spot == at and f.height(q.x, q.y) < -1.0 and f.height(q.x, q.y) > -3.0:
							spot = q
				Levelling.pads.append({"at": spot, "r": 9.0, "y": 1.0})
				Levelling.pads_new()
			elif way == "ready":
				for i in 400: await m.get_tree().process_frame
			f.place_kind = "pier"
			var c := cpu()
			f.set_tool("place")
			var click := cpu() - c
			var n := 0
			var most := 0.0
			while n < 2000 and (f.depth_shade == null or not f.depth_shade.visible or not f._shade.there(f._shade_mid())):
				c = cpu()
				await m.get_tree().process_frame
				most = maxf(most, cpu() - c)
				n += 1
			for i in 3:
				c = cpu()
				await m.get_tree().process_frame
				most = maxf(most, cpu() - c)
			c = cpu()
			var A := _before(f._shade_mid())
			var once := cpu() - c
			var same: bool = f.depth_shade != null and f.depth_shade.mesh.get_surface_count() > 0 and f.depth_shade.get_meta("drawn") == A[2]
			if same:
				var B: Array = f.depth_shade.mesh.surface_get_arrays(0)
				same = B[Mesh.ARRAY_VERTEX] == A[0] and B[Mesh.ARRAY_COLOR].size() == A[1].size()
				for i in range(0, A[1].size(), 6):
					same = same and absf(B[Mesh.ARRAY_COLOR][i].r - A[1][i].r) < 0.005 and absf(B[Mesh.ARRAY_COLOR][i].b - A[1][i].b) < 0.005
			if way == "levelled" and Levelling.pads[-1].y != 1.0:
				same = false
			bad += int(not same)
			print("Depth of the water: %s, town %s, %s | click %.0f ms, longest after %.0f, there after %d pictures, squares %s; in one go %.0f ms" % [way, str(t), "the same" if same else "OTHER", click, most, n, str(A[2]), once])
	print("Depth of the water: ", "PASS" if bad == 0 else "FAIL")
	m.get_tree().quit()
