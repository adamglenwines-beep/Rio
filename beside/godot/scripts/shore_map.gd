class_name ShoreMap
extends RefCounted
## Where the water meets the land (v1.39). Looks at the shapes that stand in the water (ground,
## rocks, quay, pier legs, hulls), finds the line where each one crosses the water's surface, and
## makes a top-down map of the distance from every spot to the nearest such line, in metres.
## The water shader reads the map for shallow-to-deep colour and foam. Nothing here knows which
## ground it is looking at, so it keeps working when the terrain changes.
## No drawing: it only reads meshes and returns a picture.

## root: every MeshInstance3D under it is looked at, except `skip` nodes and surfaces whose
## material is in skip_mats. origin: the map's corner with the smallest x and z. size: squares
## across and down. cell: metres per square. Returns {tex, rect} for the shader, and `ms`.
static func build(root: Node, water_y: float, origin: Vector2, size: Vector2i, cell: float, skip: Array = [], skip_mats: Array = []) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var w := size.x
	var h := size.y
	var far := 1.0e6
	var d := PackedFloat32Array()
	d.resize(w * h)
	d.fill(far)
	var area := Rect2(origin, Vector2(w, h) * cell)
	var segs := 0
	var stack: Array = [root]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n in skip:
			continue
		for c in n.get_children():
			stack.append(c)
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var xf := mi.global_transform
		var box := xf * mi.get_aabb()
		if box.position.y > water_y or box.end.y < water_y:
			continue
		if not area.intersects(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)):
			continue
		var plain := xf.is_equal_approx(Transform3D.IDENTITY)
		for s in mi.mesh.get_surface_count():
			var m: Material = mi.get_active_material(s)
			if m in skip_mats:
				continue
			var arr := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if not plain:
				v = xf * v
			var idx = arr[Mesh.ARRAY_INDEX]
			var has_idx: bool = idx != null and idx.size() > 0
			var count: int = idx.size() if has_idx else v.size()
			var i := 0
			while i + 2 < count:
				var a: Vector3 = v[idx[i]] if has_idx else v[i]
				var b: Vector3 = v[idx[i + 1]] if has_idx else v[i + 1]
				var c: Vector3 = v[idx[i + 2]] if has_idx else v[i + 2]
				i += 3
				var ua := a.y > water_y
				var ub := b.y > water_y
				var uc := c.y > water_y
				if ua == ub and ub == uc:
					continue
				# the two edges that cross the surface give the ends of a short line
				var p: Vector3
				var q: Vector3
				if ua == ub:
					p = _cross(a, c, water_y)
					q = _cross(b, c, water_y)
				elif ua == uc:
					p = _cross(a, b, water_y)
					q = _cross(c, b, water_y)
				else:
					p = _cross(b, a, water_y)
					q = _cross(c, a, water_y)
				segs += 1
				_stamp(d, w, h, origin, cell, Vector2(p.x, p.z), Vector2(q.x, q.z))
	# spread the distances outward (two sweeps; good to a few percent, plenty for foam and colour)
	var diag := cell * 1.41421
	for y in h:
		var row := y * w
		for x in w:
			var k := row + x
			var best := d[k]
			if x > 0:
				best = minf(best, d[k - 1] + cell)
			if y > 0:
				best = minf(best, d[k - w] + cell)
				if x > 0:
					best = minf(best, d[k - w - 1] + diag)
				if x < w - 1:
					best = minf(best, d[k - w + 1] + diag)
			d[k] = best
	for y in range(h - 1, -1, -1):
		var row := y * w
		for x in range(w - 1, -1, -1):
			var k := row + x
			var best := d[k]
			if x < w - 1:
				best = minf(best, d[k + 1] + cell)
			if y < h - 1:
				best = minf(best, d[k + w] + cell)
				if x < w - 1:
					best = minf(best, d[k + w + 1] + diag)
				if x > 0:
					best = minf(best, d[k + w - 1] + diag)
			d[k] = minf(best, 1000.0)
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RF, d.to_byte_array())
	img.convert(Image.FORMAT_RH)        # half floats: the browser renderer can smooth these
	return {"tex": ImageTexture.create_from_image(img), "img": img, "rect": Vector4(origin.x, origin.y, 1.0 / (w * cell), 1.0 / (h * cell)),
		"ms": Time.get_ticks_msec() - t0, "lines": segs}


static func _cross(a: Vector3, b: Vector3, y: float) -> Vector3:
	return a.lerp(b, clampf((y - a.y) / (b.y - a.y), 0.0, 1.0))


## Write the true distance to one short line into the squares round it.
static func _stamp(d: PackedFloat32Array, w: int, h: int, origin: Vector2, cell: float, p: Vector2, q: Vector2) -> void:
	var x0 := maxi(int(floor((minf(p.x, q.x) - origin.x) / cell - 2.0)), 0)
	var x1 := mini(int(ceil((maxf(p.x, q.x) - origin.x) / cell + 2.0)), w - 1)
	var y0 := maxi(int(floor((minf(p.y, q.y) - origin.y) / cell - 2.0)), 0)
	var y1 := mini(int(ceil((maxf(p.y, q.y) - origin.y) / cell + 2.0)), h - 1)
	var pq := q - p
	var l2 := pq.length_squared()
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var at := origin + Vector2(x + 0.5, y + 0.5) * cell
			var t := 0.0 if l2 < 1e-9 else clampf((at - p).dot(pq) / l2, 0.0, 1.0)
			var dist := at.distance_to(p + pq * t)
			var k := y * w + x
			if dist < d[k]:
				d[k] = dist
