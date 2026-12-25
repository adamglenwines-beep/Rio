extends SceneTree
## v1.278: makes kit/people/walkers.res: the people, mules and carts that walk the lanes (scripts/movers_view.gd), as
## plain meshes, one per moment of the walk, so each can be drawn by the hundred in one go with no skeleton to move.
## Run: godot --headless --path godot -s res://tools/bake_walkers.gd -- <path to Horse.fbx>
## People: kit/people/test/villager.glb (our own, on the Universal Animation Library's skeleton and walk: Quaternius, CC0).
## The mule: the Horse of Quaternius' Farm Animals pack (CC0), made smaller, greyer, with long ears and a pack.
## A corner's UV.x says what it is, for the colour each walker gets: 1 shirt, 2 trousers or skirt, 3 cap or sash, 4 skin,
## 5 the mule's coat, 0 its own colour. Colours are linear.

const FRAMES := 12
var out := {}

func _initialize() -> void:
	_go()


func _go() -> void:
	await process_frame
	var man: Node3D = (load("res://kit/people/test/villager.glb") as PackedScene).instantiate()
	root.add_child(man)
	var P: AnimationPlayer = man.find_child("AnimationPlayer", true, false)
	_people(man, P, false)
	_people(man, P, true)
	var doc := FBXDocument.new()
	var st := FBXState.new()
	doc.append_from_file(OS.get_cmdline_user_args()[0], st)
	var horse: Node3D = doc.generate_scene(st)
	root.add_child(horse)
	_mules(horse, horse.find_child("AnimationPlayer", true, false))
	var r := Resource.new()
	r.set_meta("walkers", out)
	print("saved ", ResourceSaver.save(r, "res://kit/people/walkers.res", ResourceSaver.FLAG_COMPRESS))
	for k in out:
		print(k, " stride %.2f m, %d triangles a frame, box %s" % [out[k].stride, (out[k].frames[0] as Mesh).surface_get_array_len(0) / 3, (out[k].frames[0] as Mesh).get_aabb()])
	quit()


## Every triangle corner of a skinned mesh as it stands now: [place, normal, colour], in the model's own space.
func _posed(rootn: Node3D, mi: MeshInstance3D) -> Array:
	var sk: Skeleton3D = mi.get_node(mi.skeleton)
	var skin := mi.skin
	var to := rootn.global_transform.affine_inverse() * sk.global_transform
	var bones := []
	for b in skin.get_bind_count():
		var bi := skin.get_bind_bone(b)
		if bi < 0:
			bi = sk.find_bone(skin.get_bind_name(b))
		bones.append(to * sk.get_bone_global_pose(bi) * skin.get_bind_pose(b))
	var res := []
	for s in mi.mesh.get_surface_count():
		var A := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = A[Mesh.ARRAY_NORMAL]
		var w: PackedFloat32Array = A[Mesh.ARRAY_WEIGHTS]
		var bo: PackedInt32Array = A[Mesh.ARRAY_BONES]
		var per := w.size() / v.size()
		var pv := []
		var pn := []
		for i in v.size():
			var q := Vector3.ZERO
			var m := Vector3.ZERO
			for k in per:
				var wt := w[i * per + k]
				if wt > 0.0:
					q += (bones[bo[i * per + k]] as Transform3D) * v[i] * wt
					m += (bones[bo[i * per + k]] as Transform3D).basis * n[i] * wt
			pv.append(q)
			pn.append(m.normalized())
		for i in (A[Mesh.ARRAY_INDEX] as PackedInt32Array):
			res.append([pv[i], pn[i], A[Mesh.ARRAY_COLOR][i], s])
	return res


func _mesh(corners: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	for q in corners:
		v.append(q[0])
		n.append(q[1])
		c.append(q[2])
		u.append(Vector2(q[3], 0))
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_NORMAL] = n
	A[Mesh.ARRAY_COLOR] = c
	A[Mesh.ARRAY_TEX_UV] = u
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	return m


func _person_part(c: Color) -> int:
	var look := {"b4a789": 1, "0b0d12": 2, "570402": 3, "4b0302": 3, "72371e": 4, "080708": 0, "030201": 0}
	var best := 0
	var bd := 9.0
	for k in look:
		var o := Color(k)
		var d := Vector3(c.r - o.r, c.g - o.g, c.b - o.b).length()
		if d < bd:
			bd = d
			best = look[k]
	return best


func _people(man: Node3D, P: AnimationPlayer, woman: bool) -> void:
	var mi: MeshInstance3D = man.find_child("Villager", true, false)
	var sk: Skeleton3D = mi.get_node(mi.skeleton)
	var frames := []
	var reach := [1e9, -1e9]
	for f in FRAMES + 1:                                      # the last one stands still
		P.play("Walk" if f < FRAMES else "Idle")
		P.seek(P.current_animation_length * (float(f) / FRAMES if f < FRAMES else 0.0), true)
		var at := func(b: String) -> Vector3: return (man.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b))).origin
		if f < FRAMES:
			reach = [minf(reach[0], at.call("foot_l").z), maxf(reach[1], at.call("foot_l").z)]
		var cs := []
		var all := _posed(man, mi)
		for i in all.size():
			var q: Array = all[i]
			var part := _person_part(q[2])
			var y: float = q[0].y
			var three := i - i % 3
			if woman and _person_part(all[three][2]) == 2 and maxf(all[three][0].y, maxf(all[three + 1][0].y, all[three + 2][0].y)) < 0.9:
				continue                                         # under the skirt (whole triangles only)
			if woman and part == 3 and y > 1.5:                  # a headscarf: the cap let down round the neck
				q[0] = Vector3(q[0].x * 1.06, q[0].y - 0.015, q[0].z * 1.06)
			if woman and part == 4 and y < 1.0 and y > 0.5:                  # her hands beside the skirt, not in it
				q[0] = Vector3(q[0].x + signf(q[0].x) * 0.07 * smoothstep(1.0, 0.85, y), y, q[0].z)
			cs.append([q[0], q[1], q[2], part])
		if woman:
			var hip: Vector3 = at.call("pelvis")
			var l: Vector3 = at.call("foot_l")
			var r: Vector3 = at.call("foot_r")
			var mid := (l + r) * 0.5
			var spread := absf(l.z - r.z) * 0.5 + 0.17
			var rings := [[hip + Vector3(0, 0.09, 0), 0.15, 0.125], [hip + Vector3(0, -0.08, 0), 0.205, 0.17],
				[Vector3(lerpf(hip.x, mid.x, 0.5), hip.y * 0.52, lerpf(hip.z, mid.z, 0.5)), 0.235, lerpf(0.17, spread, 0.6)], [Vector3(mid.x, 0.17, mid.z), 0.265, maxf(0.24, spread)]]
			_tube(cs, rings, Color(0.2, 0.2, 0.2), 2)
			var head: Vector3 = at.call("Head")
			_tube(cs, [[head + Vector3(0, 0.02, -0.035), 0.105, 0.085], [head + Vector3(0, -0.1, -0.06), 0.14, 0.07]], Color(0.4, 0.1, 0.1), 3)
		frames.append(_mesh(cs))
	out["woman" if woman else "man"] = {"frames": frames, "stride": (reach[1] - reach[0]) * 2.0}


## A skin round some rings ([middle, half width, half depth], going down), ten-sided.
func _tube(cs: Array, rings: Array, col: Color, part: int, sides := 10) -> void:
	for i in rings.size() - 1:
		for k in sides:
			var p := []
			for j in [i, i + 1]:
				for a in [TAU * k / sides, TAU * (k + 1) / sides]:
					p.append([(rings[j][0] as Vector3) + Vector3(cos(a) * rings[j][1], 0, sin(a) * rings[j][2]), Vector3(cos(a), 0.15, sin(a)).normalized()])
			for t in [[0, 2, 1], [1, 2, 3]]:
				_tri(cs, p[t[0]][0], p[t[1]][0], p[t[2]][0], p[t[0]][1], p[t[1]][1], p[t[2]][1], col, part)


## One triangle, wound so that it faces the way its normals point.
func _tri(cs: Array, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, col: Color, part: int) -> void:
	if (b - a).cross(c - a).dot(na + nb + nc) > 0.0:
		var q := b
		b = c
		c = q
		var m := nb
		nb = nc
		nc = m
	cs.append([a, na, col, part])
	cs.append([b, nb, col, part])
	cs.append([c, nc, col, part])


func _box(cs: Array, at: Vector3, size: Vector3, col: Color, turn := Basis.IDENTITY, taper := 1.0) -> void:
	var h := size * 0.5
	for ax in 3:
		for sg in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[ax] = sg
			var u := Vector3.ZERO
			u[(ax + 1) % 3] = 1.0
			var w := Vector3.ZERO
			w[(ax + 2) % 3] = 1.0
			var q := []
			for e in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var l: Vector3 = (n + u * e[0] + w * e[1]) * h
				if l.y < 0.0:
					l.x *= taper
					l.z *= taper
				q.append(at + turn * l)
			var nn := turn * n
			_tri(cs, q[0], q[1], q[2], nn, nn, nn, col, 0)
			_tri(cs, q[0], q[2], q[3], nn, nn, nn, col, 0)


func _wheel(cs: Array, at: Vector3, r: float, ang: float) -> void:
	var wood := Color(0.13, 0.07, 0.035)
	var iron := Color(0.03, 0.03, 0.035)
	var n := 14
	for k in n:
		var a := ang + TAU * k / n
		_box(cs, at + Vector3(0, sin(a), cos(a)) * r * 0.94, Vector3(0.07, r * 0.12, TAU * r / n * 1.02), iron if k % 2 == 0 else wood.darkened(0.2), Basis(Vector3.RIGHT, -a + PI * 0.5) )
	for k in 4:
		_box(cs, at, Vector3(0.035, r * 1.8, 0.05), wood, Basis(Vector3.RIGHT, ang + PI * k / 4.0))
	_box(cs, at, Vector3(0.2, 0.17, 0.17), wood)


func _mules(horse: Node3D, P: AnimationPlayer) -> void:
	var mi: MeshInstance3D = horse.find_child("Horse", true, false)
	var walk := ""
	var idle := ""
	for a in P.get_animation_list():
		if a.ends_with("|WalkSlow"):
			walk = a
		if a.ends_with("|Idle"):
			idle = a
	var fit := Transform3D.IDENTITY
	var feet := []
	var stands := []
	for f in FRAMES + 1:
		P.play(walk if f < FRAMES else idle)
		P.seek(P.current_animation_length * (float(f) / FRAMES if f < FRAMES else 0.0), true)
		var cs := _posed(horse, mi)
		if f == 0:                                              # how big it is and which way it looks: 1.55 m to the top of the head, nose to +z
			var bb := AABB(cs[0][0], Vector3.ZERO)
			for q in cs:
				bb = bb.expand(q[0])
			var turn := Basis.IDENTITY if bb.size.z >= bb.size.x else Basis(Vector3.UP, PI * 0.5)
			var top := Vector3.ZERO                             # the head is the highest part
			for q in cs:
				if q[0].y > bb.end.y - bb.size.y * 0.06:
					top = q[0]
			if (turn * (top - bb.get_center())).z < 0.0:
				turn = Basis(Vector3.UP, PI) * turn
			var k := 1.62 / bb.size.y
			fit = Transform3D(turn.scaled(Vector3(k, k, k)), Vector3.ZERO)
			fit.origin = -(fit * Vector3(bb.get_center().x, bb.position.y, bb.get_center().z))
			print("horse box ", bb, " scaled by ", k)
		var mine := []
		var low := 1e9
		for q in cs:
			low = minf(low, (fit * (q[0] as Vector3)).y)
		for q in cs:
			mine.append([fit * (q[0] as Vector3) - Vector3(0, low, 0), (fit.basis * (q[1] as Vector3)).normalized(), Color(0.02, 0.017, 0.015), 5 if int(q[3]) == 0 else 0])
		var ear := Vector3.ZERO                                 # a mule's long ears, from the top of the head
		for q in mine:
			if q[0].z > 0.5 and q[0].y > ear.y:
				ear = q[0]
		var coat := []
		for sg in [-1.0, 1.0]:
			_box(coat, Vector3(sg * 0.055, ear.y + 0.07, ear.z - 0.03), Vector3(0.05, 0.27, 0.045), Color(0.02, 0.017, 0.015), Basis(Vector3.FORWARD, sg * 0.28) * Basis(Vector3.RIGHT, -0.25), 0.8)
		for q in coat:
			q[3] = 5
		mine.append_array(coat)
		stands.append(mine)
		if f < FRAMES:                                          # how far the front feet reach, for the length of a stride
			var sk: Skeleton3D = mi.get_node(mi.skeleton)
			feet.append((fit * horse.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(sk.find_bone("FrontFoot.L"))).origin.z)
	var stride := (float(feet.max()) - float(feet.min())) * 2.0
	stride = clampf(stride, 0.9, 1.8)
	var bb2 := AABB(stands[FRAMES][0][0], Vector3.ZERO)
	for q in stands[FRAMES]:
		bb2 = bb2.expand(q[0])
	print("mule box ", bb2, " stride ", stride)
	var packs := []
	var carts := []
	for f in FRAMES + 1:
		var back := 0.0                                         # the back's height and half width amidships in this moment
		var wide := 0.0
		for q in stands[f]:
			if absf(q[0].z - BACK_Z) < 0.2 and absf(q[0].x) < 0.12:
				back = maxf(back, q[0].y)
			if absf(q[0].z - BACK_Z) < 0.25 and q[0].y > 0.7:
				wide = maxf(wide, absf(q[0].x))
		var pk: Array = stands[f].duplicate()
		_box(pk, Vector3(0, back + 0.01, BACK_Z), Vector3(wide * 1.7, 0.07, 0.6), Color(0.30, 0.05, 0.03))
		_box(pk, Vector3(0, back + 0.07, BACK_Z), Vector3(wide * 1.1, 0.09, 0.42), Color(0.13, 0.07, 0.035))
		for sg in [-1.0, 1.0]:
			_box(pk, Vector3(sg * (wide + 0.15), back - 0.2, BACK_Z), Vector3(0.3, 0.46, 0.56), Color(0.33, 0.21, 0.09), Basis.IDENTITY, 0.78)
			_box(pk, Vector3(sg * (wide + 0.15), back + 0.04, BACK_Z), Vector3(0.25, 0.06, 0.5), Color(0.45, 0.36, 0.12))
		packs.append(_mesh(pk))
		var ct := []
		for q in stands[f]:
			ct.append([(q[0] as Vector3) + Vector3(0, 0, 1.15), q[1], q[2], q[3]])
		var wood := Color(0.20, 0.11, 0.055)
		var r := 0.58
		var turned := (TAU / 16.0 * 4.0) * f / FRAMES if f < FRAMES else 0.0   # (four alike spokes' worth a stride: it runs on without a jump)
		for sg in [-1.0, 1.0]:
			_wheel(ct, Vector3(sg * 0.66, r, -0.95), r, turned)
			_box(ct, Vector3(sg * 0.40, 0.80, 0.55), Vector3(0.06, 0.07, 2.2), wood)              # the shafts
			_box(ct, Vector3(sg * 0.53, 0.97, -0.95), Vector3(0.05, 0.32, 1.7), wood)              # the sides
		_box(ct, Vector3(0, r, -0.95), Vector3(1.3, 0.08, 0.08), wood.darkened(0.4))
		_box(ct, Vector3(0, 0.80, -0.95), Vector3(1.08, 0.06, 1.7), wood)
		_box(ct, Vector3(0, 0.97, -1.78), Vector3(1.08, 0.32, 0.05), wood)
		_box(ct, Vector3(0, 0.97, -0.12), Vector3(1.08, 0.32, 0.05), wood)
		_box(ct, Vector3(-0.22, 1.05, -0.62), Vector3(0.5, 0.42, 0.6), Color(0.33, 0.21, 0.09))    # its load: crates and sacks
		_box(ct, Vector3(0.26, 1.02, -0.75), Vector3(0.42, 0.36, 0.7), Color(0.45, 0.38, 0.25))
		_box(ct, Vector3(0.02, 1.0, -1.38), Vector3(0.85, 0.34, 0.5), Color(0.40, 0.31, 0.19))
		_box(ct, Vector3(0, back + 0.02, 1.15 + 0.12), Vector3(wide * 2.1, 0.06, 0.2), Color(0.06, 0.03, 0.015))
		carts.append(_mesh(ct))
	out["mule"] = {"frames": packs, "stride": stride}
	out["cart"] = {"frames": carts, "stride": stride}

const BACK_Z := -0.12
