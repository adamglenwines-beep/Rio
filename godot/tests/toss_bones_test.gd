extends SceneTree
## Y9 (26 Dec 2026): the man of the tossed rope from bones (toss_bones.res) beside the same man from finished points (toss.res): every point of him at every moment, worked out as the shaders do it.
##   godot --headless --path godot -s tests/toss_bones_test.gd
var checks := 0
var failed := 0
var P: Dictionary                      # the old way
var B: Dictionary                      # from bones
var rest: PackedVector3Array
var who: PackedByteArray
var share: PackedByteArray
var cloth := PackedInt32Array()        # each corner's row in "folds", -1 = skin
var tex: PackedFloat32Array
var folds: PackedByteArray
var old: PackedFloat32Array
var wide := 0


func ok(good: bool, what: String) -> void:
	checks += 1
	if not good:
		failed += 1
		print("FAILED: ", what)


func _initialize() -> void:
	RopeToss.ready()
	ok(not TossShow.bones(), "without the start word the game keeps the old way")
	TossShow.ready()
	P = TossShow.way(false)
	B = TossShow.way(true)
	for k in ["count", "seconds", "hands", "axes", "opens", "middle", "marks", "coil", "post", "lead"]:
		ok(str(P[k]) == str(B[k]), "both have the same %s" % k)
	var A := (B.mesh as ArrayMesh).surface_get_arrays(0)
	var A0 := (P.mesh as ArrayMesh).surface_get_arrays(0)
	ok(A[Mesh.ARRAY_INDEX] == A0[Mesh.ARRAY_INDEX] and A[Mesh.ARRAY_TEX_UV] == A0[Mesh.ARRAY_TEX_UV], "the same triangles with the same picture")
	rest = A[Mesh.ARRAY_VERTEX]
	who = A[Mesh.ARRAY_CUSTOM0]
	share = A[Mesh.ARRAY_CUSTOM1]
	for v: Vector2 in A[Mesh.ARRAY_TEX_UV2]:
		cloth.append(int(v.y))
	var im := (B.bones as ImageTexture).get_image().duplicate()
	im.convert(Image.FORMAT_RGBAF)
	wide = im.get_width()
	tex = im.get_data().to_float32_array()
	folds = (B.folds as ImageTexture).get_image().get_data()
	var om := (P.places as ImageTexture).get_image().duplicate()
	om.convert(Image.FORMAT_RGBAF)
	old = om.get_data().to_float32_array()
	var one := {}                                                             # one corner for each point
	for i in rest.size():
		one[int(B.point[i])] = i
		var sum := 0
		for k in 4:
			sum += share[i * 4 + k]
			ok(who[i * 4 + k] < int(B.bone_count), "a bone there is") if who[i * 4 + k] >= int(B.bone_count) else null
		if sum != 255:
			ok(false, "the shares of point %d are %d parts of 255" % [i, sum])
	var before := {}
	for v: Vector2 in A0[Mesh.ARRAY_TEX_UV2]:
		before[int(v.y + 0.5)] = true
	ok(one.size() == before.size() and before.has_all(one.keys()), "every point of the old way is there")
	# what the two say between moments as well: half way between is where an arm would grow short
	var all := PackedFloat32Array()
	var skin := PackedFloat32Array()
	var worst := {}
	var n := int(P.count)
	for j in n * 2 - 1:
		var c := float(P.seconds) * j / (2.0 * (n - 1))
		if j % 2 == 1 and j % 8 != 1:
			continue
		var top := 0.0
		var m := BeachHaulShow.moment(TossShow_clip(), c)
		var bones := _bones(c)
		for p: int in one:
			var i: int = one[p]
			var v := Vector3.ZERO
			for q in 4:
				var o := (int(m[0][q]) * int(P.points) + p) * 4
				v += Vector3(old[o], old[o + 1], old[o + 2]) * float(m[1][q])
			var d := v.distance_to(_place(i, bones))
			all.append(d)
			if cloth[i] < 0:
				skin.append(d)
			top = maxf(top, d)
		worst[c] = top
	all.sort()
	skin.sort()
	var at := worst.keys()
	at.sort_custom(func(a, b): return worst[a] > worst[b])
	print("Toss from bones: largest %.1f mm, 99.9%% under %.1f, 99%% under %.1f, half under %.1f; skin 99%% under %.1f; worst seconds: %s" % [all[-1] * 1000.0, all[int(all.size() * 0.999)] * 1000.0, all[int(all.size() * 0.99)] * 1000.0,
		all[all.size() / 2] * 1000.0, skin[int(skin.size() * 0.99)] * 1000.0, ", ".join(at.slice(0, 8).map(func(c): return "%.2f (%.0f)" % [c, worst[c] * 1000.0]))])
	var L: Dictionary = RopeToss.cfg.bones.off
	ok(all[-1] * 1000.0 < float(L.largest), "no point is farther off than %s mm" % L.largest)
	ok(all[int(all.size() * 0.99)] * 1000.0 < float(L.most), "99 of 100 points are within %s mm" % L.most)
	_fists(one)
	var mb := func(R: Dictionary, k: Array) -> float: return k.reduce(func(s, x): return s + (R[x] as ImageTexture).get_image().get_data_size(), 0) / 1e6
	var was: float = mb.call(P, ["places", "turns"])
	var now: float = mb.call(B, ["bones", "folds"])
	print("Toss from bones: pictures %.2f MB, were %.2f MB (%.1f %%)" % [now, was, now / was * 100.0])
	ok(now < was * 0.1, "under a tenth of the memory")
	print("%d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)


func TossShow_clip() -> Dictionary:
	return {"count": P.count, "seconds": P.seconds, "row": 0}


## The rope runs where his hands are said to be (parts.hands). While a fist is shut, that place must keep its place among the points of the fist: how far it is from where the old way has it.
func _fists(one: Dictionary) -> void:
	var clip := TossShow_clip()
	var far := 0.0
	var when := 0.0
	var n := 0
	for j in 454:
		var c := float(P.seconds) * j / 453.0
		var m := BeachHaulShow.moment(clip, c)
		var H := TossShow.hands(c, Vector3(0, 1.4, 40))
		var bones := {}
		for h in 2:
			if c < float(P.marks.take) + 0.1 or float(H[h][2]) < 0.99:
				continue
			if bones.is_empty():
				bones = _bones(c)
			var hand := Vector3.ZERO
			for q in 4:
				hand += (P.hands[int(m[0][q]) * 2 + h] as Vector3) * float(m[1][q])
			# the 40 points round the rope: the middle of them, both ways
			var near := _near(h, hand, m, one)
			var a := Vector3.ZERO
			var b := Vector3.ZERO
			for p in near:
				for q in 4:
					var o := (int(m[0][q]) * int(P.points) + int(p)) * 4
					a += Vector3(old[o], old[o + 1], old[o + 2]) * float(m[1][q]) / near.size()
				b += _place(one[p], bones) / near.size()
			n += 1
			if a.distance_to(b) > far:
				far = a.distance_to(b)
				when = c
	print("Toss from bones: his shut fists are at most %.1f mm from where they were (at %.2f s; %d looks)" % [far * 1000.0, when, n])
	ok(n > 100 and far * 1000.0 < float(RopeToss.cfg.bones.off.fist), "his fists stay on the rope")


var _of := {}                          # the points of each fist, found once, at a moment when it is shut


func _near(h: int, hand: Vector3, m: Array, one: Dictionary) -> Array:
	if not _of.has(h):
		var l := []
		for p: int in one:
			if cloth[one[p]] < 0:
				var o := (int(m[0][1]) * int(P.points) + p) * 4
				l.append([Vector3(old[o], old[o + 1], old[o + 2]).distance_to(hand), p])
		l.sort()
		_of[h] = l.slice(0, 40).map(func(x): return x[1])
	return _of[h]


func _texel(x: int, y: int) -> Vector4:
	var o := (y * wide + x) * 4
	return Vector4(tex[o], tex[o + 1], tex[o + 2], tex[o + 3])


## All bones at a second, blended as the card does it between two rows: [turn, how to get from the rest to there], and how much of each fold.
func _bones(c: float) -> Dictionary:
	var row := TossShow.row_at(B.times, c)
	var y := mini(int(row), int(B.rows) - 2)
	var out := []
	for b in int(B.bone_count):
		var q := _texel(b * 2, y + 1).lerp(_texel(b * 2, y + 2), row - y).normalized()
		var at := _texel(b * 2 + 1, y + 1).lerp(_texel(b * 2 + 1, y + 2), row - y)
		var mid := _texel(b * 2 + 1, 0)
		var turn := Basis(Quaternion(q.x, q.y, q.z, q.w))
		out.append(Transform3D(turn, Vector3(at.x, at.y, at.z) + B.about - turn * Vector3(mid.x, mid.y, mid.z)))
	var much := PackedFloat32Array()
	for k in int(B.fold_count):
		much.append(_texel(int(B.bone_count) * 2 + (k >> 2), y + 1).lerp(_texel(int(B.bone_count) * 2 + (k >> 2), y + 2), row - y)[k & 3])
	return {"bones": out, "much": much}


func _place(i: int, S: Dictionary) -> Vector3:
	var v := rest[i]
	if cloth[i] >= 0:
		var o := cloth[i] * maxi(int(B.fold_count) * 2, 1) * 4
		for k in int(B.fold_count):
			v += Vector3(folds[o + k * 8] - 128, folds[o + k * 8 + 1] - 128, folds[o + k * 8 + 2] - 128) / 127.0 * float(S.much[k])
	var out := Vector3.ZERO
	for k in 4:
		var s := share[i * 4 + k]
		if s > 0:
			out += (S.bones[who[i * 4 + k]] as Transform3D) * v * (s / 255.0)
	return out
