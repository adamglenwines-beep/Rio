extends SceneTree
## Y9 (26 Dec 2026): the man of the tossed rope from bones (toss_bones.res) beside the man from finished points he was made of (toss.res), worked out as the shaders do it. Since he has new legs, trousers,
## boots and a new shirt (26 Dec 2026, tools/kit/people/legs) the two are no longer the same all over, so:
##   what must not have moved is measured against the old man: his head, his hands, his arms, his fists on the rope, how low his boots stand;
##   his clothes have rules of their own: no leg ever pressed flat, trousers down to the boot, shirt over the trousers all round, sleeve and neck close to him.
##   godot --headless --path godot -s tests/toss_bones_test.gd
var checks := 0
var failed := 0
var P: Dictionary                      # the old way
var B: Dictionary                      # from bones
var S := []                            # each surface: {rest, who, share, cloth, folds, wide, count, first, one: point -> one of its corners}
var tex: PackedFloat32Array
var old: PackedFloat32Array
var wide := 0


func ok(good: bool, what: String) -> void:
	checks += 1
	if not good:
		failed += 1
		print("FAILED: ", what)


func _initialize() -> void:
	RopeToss.ready()
	ok(TossShow.bones(), "without a start word he is drawn from bones")
	TossShow.ready()
	P = TossShow.way(false)
	B = TossShow.way(true)
	for k in ["count", "seconds", "hands", "axes", "opens", "middle", "marks", "coil", "post", "lead"]:
		ok(str(P[k]) == str(B[k]), "both have the same %s" % k)
	var im := (B.bones as ImageTexture).get_image().duplicate()
	im.convert(Image.FORMAT_RGBAF)
	wide = im.get_width()
	tex = im.get_data().to_float32_array()
	var om := (P.places as ImageTexture).get_image().duplicate()
	om.convert(Image.FORMAT_RGBAF)
	old = om.get_data().to_float32_array()
	var mesh := B.mesh as ArrayMesh
	var corners := 0
	var shares := true
	for s in mesh.get_surface_count():
		var A := mesh.surface_get_arrays(s)
		var F: Dictionary = B.folds[s]
		var D := {"rest": A[Mesh.ARRAY_VERTEX], "who": A[Mesh.ARRAY_CUSTOM0], "share": A[Mesh.ARRAY_CUSTOM1], "cloth": PackedInt32Array(), "folds": (F.folds as ImageTexture).get_image().get_data(),
			"wide": (F.folds as ImageTexture).get_width() * 4, "count": int(F.fold_count), "first": int(F.fold_first), "one": {}}
		for v: Vector2 in A[Mesh.ARRAY_TEX_UV2]:
			D.cloth.append(int(v.y))
		for i in D.rest.size():
			D.one[int(F.point[i])] = i
			var sum := 0
			for k in 4:
				sum += D.share[i * 4 + k]
				shares = shares and D.who[i * 4 + k] < int(B.bone_count)
			shares = shares and sum == 255
		S.append(D)
		corners += A[Mesh.ARRAY_INDEX].size()
	ok(S.size() == 2, "him, and his clothes with a picture of their own")
	ok(shares, "every corner hangs on bones there are, and its shares are 255 parts of 255")
	var T: Dictionary = RopeToss.cfg.bones
	print("Toss from bones: %d triangles, were %d" % [corners / 3, (P.mesh as ArrayMesh).surface_get_array_index_len(0) / 3])
	ok(corners / 3 <= int(T.triangles), "not more than %s triangles" % T.triangles)
	_same(T.off)
	_clothes(T.clothes)
	_fists(T.off)
	var mb := func(l: Array) -> float: return l.reduce(func(s, x): return s + (x as ImageTexture).get_image().get_data_size(), 0) / 1e6
	var was: float = mb.call([P.places, P.turns])
	var now: float = mb.call([B.bones, B.folds[0].folds, B.folds[1].folds])
	print("Toss from bones: pictures of the movement %.2f MB, were %.2f MB (%.1f %%)" % [now, was, now / was * 100.0])
	ok(now < was * 0.3, "under a third of the memory")
	print("%d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)


## His skin, his face and his cap beside the old way, at every moment and half way between some (there an arm would grow short). What lies under shirt and sleeve is left out: it is never seen.
func _same(L: Dictionary) -> void:
	var D: Dictionary = S[0]
	var groups := {"head": [], "hands": [], "arms": []}
	for p: int in D.one:
		var v: Vector3 = D.rest[D.one[p]]
		if v.y > 1.5:
			groups.head.append(p)
		elif absf(v.x) > 0.2 and v.y < 0.95:
			groups.hands.append(p)
		elif absf(v.x) > 0.2 and v.y < 1.18:
			groups.arms.append(p)
	var off := {"head": PackedFloat32Array(), "hands": PackedFloat32Array(), "arms": PackedFloat32Array()}
	var low := 0.0                                                            # his soles: the lowest of him, both ways
	var low_at := 0.0
	var n := int(P.count)
	for j in n * 2 - 1:
		var c := float(P.seconds) * j / (2.0 * (n - 1))
		if j % 2 == 1 and j % 8 != 1:
			continue
		var m := BeachHaulShow.moment(_clip(), c)
		var bones := _bones(c)
		for g: String in groups:
			for p: int in groups[g]:
				off[g].append(_was(p, m).distance_to(_place(0, D.one[p], bones)))
		if j % 4 == 0:
			var a := INF
			var b := INF
			for p in int(P.points):
				a = minf(a, _was(p, m).y)
			for x in _part("sole_l") + _part("sole_r"):
				b = minf(b, _place(1, x, bones).y)
			if absf(a - b) > absf(low):
				low = b - a
				low_at = c
	for g: String in off:
		var l: PackedFloat32Array = off[g]
		l.sort()
		print("Toss from bones: his %s (%d points): largest %.1f mm from where they were, 99%% under %.1f, half under %.1f" % [g, groups[g].size(), l[-1] * 1000.0, l[int(l.size() * 0.99)] * 1000.0, l[l.size() / 2] * 1000.0])
		ok(groups[g].size() > 60 and l[-1] * 1000.0 < float(L[g][0]) and l[int(l.size() * 0.99)] * 1000.0 < float(L[g][1]), "his %s are where they were (%s)" % [g, L[g]])
	_feet(L)
	print("Toss from bones: his soles are at most %.1f mm higher or lower than they were (at %.2f s)" % [low * 1000.0, low_at])
	ok(absf(low) * 1000.0 < float(L.soles), "his boots stand on the boards as before")


## Where his feet stand: the old shoe's points that lie in each new boot at one moment must stay in it at every other (from the middle of the one to the middle of the other stays the same, seen from the foot).
func _feet(L: Dictionary) -> void:
	var most := 0.0
	var when := 0.0
	for q in ["l", "r"]:
		var boot := _part("sole_" + q) + _part("upper_" + q)
		var m := BeachHaulShow.moment(_clip(), 5.0)
		var bones := _bones(5.0)
		var now := boot.map(func(x): return _place(1, x, bones))
		var shoe := range(int(P.points)).filter(func(p): return now.any(func(v: Vector3): return v.distance_squared_to(_was(p, m)) < 0.0004))
		ok(shoe.size() > 30, "the old shoe lies in the new boot (%s)" % q)
		var foot: int = S[1].who[boot[0] * 4]                                 # (the bone the boot hangs on: a foot that turns takes the way between the two middles with it)
		var apart: Vector3 = (bones.bones[foot] as Transform3D).basis.inverse() * (_mean(now) - _mean(shoe.map(func(p): return _was(p, m))))
		for j in 95:
			var c := float(P.seconds) * j / 94.0
			m = BeachHaulShow.moment(_clip(), c)
			bones = _bones(c)
			var d := (_mean(boot.map(func(x): return _place(1, x, bones))) - _mean(shoe.map(func(p): return _was(p, m))) - (bones.bones[foot] as Transform3D).basis * apart).length()
			if d > most:
				most = d
				when = c
	print("Toss from bones: his feet are at most %.1f mm from where they stood (at %.2f s)" % [most * 1000.0, when])
	ok(most * 1000.0 < float(L.feet), "his feet stand where they stood")


## The rules of his clothes, at 95 moments of the movement.
func _clothes(L: Dictionary) -> void:
	var D: Dictionary = S[1]
	var bands := {}                                                           # his trousers in slices of 4 cm, each leg by itself
	for x in _part("trousers"):
		var v: Vector3 = D.rest[x]
		if v.y > 0.18 and v.y < 0.80:
			var k := "%s %.2f" % ["left" if v.x > 0.0 else "right", snappedf(v.y, 0.04)]
			if not bands.has(k):
				bands[k] = []
			bands[k].append(x)
	var hem := _lowest("shirt", 0.004)
	var waist := _part("trousers").filter(func(x): return D.rest[x].y > 0.70)
	var thin := [INF, "", 0.0]
	var gap := {"cuff": [0.0, 0.0], "hem": [0.0, 0.0], "sleeve": [0.0, 0.0], "neck": [0.0, 0.0]}
	var skin := {}
	for q in ["l", "r"]:
		var e := _middle_of(_part("edge_" + q))
		skin[q] = S[0].one.values().filter(func(x): return S[0].rest[x].distance_to(e) < 0.14)
	var neck: Array = S[0].one.values().filter(func(x): return S[0].rest[x].y > 1.35 and S[0].rest[x].y < 1.56 and absf(S[0].rest[x].x) < 0.13)
	for j in 95:
		var c := float(P.seconds) * j / 94.0
		var bones := _bones(c)
		for k: String in bands:
			var l: Array = bands[k]
			var under := k.get_slice(" ", 0) + " %.2f" % (float(k.get_slice(" ", 1)) - 0.04)
			var over := k.get_slice(" ", 0) + " %.2f" % (float(k.get_slice(" ", 1)) + 0.04)
			if not bands.has(under) or not bands.has(over):
				continue
			var at := func(x): return D.rest[x]
			var now := func(x): return _place(1, x, bones)
			var a := _thick(l.map(at), (_mean(bands[over].map(at)) - _mean(bands[under].map(at))).normalized())
			var b := _thick(l.map(now), (_mean(bands[over].map(now)) - _mean(bands[under].map(now))).normalized())
			if b / a < thin[0]:
				thin = [b / a, k, c]
		for q in ["l", "r"]:
			_wider(gap.cuff, _lowest("cuff_" + q, 0.012), _part("upper_" + q), 1, bones, c)
			_wider(gap.sleeve, _part("edge_" + q), skin[q], 0, bones, c)
		_wider(gap.hem, hem, waist, 1, bones, c)
		_wider(gap.neck, _part("neckband"), neck, 0, bones, c)
	print("Toss from bones: a leg is never under %.2f of its thickness (%s m, at %.2f s); farthest from the boot: %.0f mm (trouser end, %.2f s), from the trousers: %.0f mm (shirt, %.2f s), from his arm: %.0f mm (sleeve, %.2f s), from his neck: %.0f mm (%.2f s)" % [thin[0], thin[1], thin[2],
		gap.cuff[0] * 1000.0, gap.cuff[1], gap.hem[0] * 1000.0, gap.hem[1], gap.sleeve[0] * 1000.0, gap.sleeve[1], gap.neck[0] * 1000.0, gap.neck[1]])
	ok(thin[0] > float(L.thin), "no leg is pressed flat (%s)" % L.thin)
	for k: String in gap:
		ok(gap[k][0] > 0.0 and gap[k][0] * 1000.0 < float(L[k]), "%s: closed at every moment (%s mm)" % [k, L[k]])


## The farthest any of these points of his clothes is from the nearest of those (of his clothes: s = 1, of himself: s = 0).
func _wider(most: Array, these: Array, those: Array, s: int, bones: Dictionary, c: float) -> void:
	var to := those.map(func(x): return _place(s, x, bones))
	for x in these:
		var v := _place(1, x, bones)
		var d := INF
		for t: Vector3 in to:
			d = minf(d, v.distance_squared_to(t))
		if sqrt(d) > most[0]:
			most[0] = sqrt(d)
			most[1] = c


func _middle_of(l: Array) -> Vector3:
	return l.reduce(func(s, x): return s + S[1].rest[x], Vector3.ZERO) / l.size()


## How thick a slice of a leg is: the mean way from its points to its middle, looked at from 13 sides round the leg (which runs along `on`); the thinnest counts, for a flat leg is still wide.
func _thick(l: Array, on: Vector3) -> float:
	var mid := _mean(l)
	var a := on.cross(Vector3.RIGHT if absf(on.x) < 0.8 else Vector3.BACK).normalized()
	var least := INF
	for k in 13:
		var way := a.rotated(on, PI * k / 13.0)
		least = minf(least, l.reduce(func(s, v): return s + absf((v - mid).dot(way)), 0.0) / l.size())
	return least


func _mean(l: Array) -> Vector3:
	return l.reduce(func(s, v): return s + v, Vector3.ZERO) / l.size()


## One corner for each point of a piece of his clothes.
func _part(what: String) -> Array:
	for p: Array in B.folds[1].parts:
		if p[0] == what:
			return range(int(p[1]), int(p[1]) + int(p[2])).filter(func(x): return S[1].one.has(x)).map(func(x): return S[1].one[x])
	ok(false, "there is a piece %s" % what)
	return []


func _lowest(what: String, within: float) -> Array:
	var l := _part(what)
	var y: float = l.reduce(func(s, x): return minf(s, S[1].rest[x].y), INF)
	return l.filter(func(x): return S[1].rest[x].y < y + within)


func _clip() -> Dictionary:
	return {"count": P.count, "seconds": P.seconds, "row": 0}


## Where the old way has a point.
func _was(p: int, m: Array) -> Vector3:
	var v := Vector3.ZERO
	for q in 4:
		var o := (int(m[0][q]) * int(P.points) + p) * 4
		v += Vector3(old[o], old[o + 1], old[o + 2]) * float(m[1][q])
	return v


## The rope runs where his hands are said to be (parts.hands). While a fist is shut, that place must keep its place among the points of the fist: how far it is from where the old way has it.
func _fists(L: Dictionary) -> void:
	var one: Dictionary = S[0].one
	var far := 0.0
	var when := 0.0
	var n := 0
	for j in 454:
		var c := float(P.seconds) * j / 453.0
		var m := BeachHaulShow.moment(_clip(), c)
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
			for p: int in near:
				a += _was(p, m) / near.size()
				b += _place(0, one[p], bones) / near.size()
			n += 1
			if a.distance_to(b) > far:
				far = a.distance_to(b)
				when = c
	print("Toss from bones: his shut fists are at most %.1f mm from where they were (at %.2f s; %d looks)" % [far * 1000.0, when, n])
	ok(n > 100 and far * 1000.0 < float(L.fist), "his fists stay on the rope")


var _of := {}                          # the points of each fist, found once, at a moment when it is shut


func _near(h: int, hand: Vector3, m: Array, one: Dictionary) -> Array:
	if not _of.has(h):
		var l := []
		for p: int in one:
			l.append([_was(p, m).distance_to(hand), p])
		l.sort()
		_of[h] = l.slice(0, 40).map(func(x): return x[1])
	return _of[h]


func _texel(x: int, y: int) -> Vector4:
	var o := (y * wide + x) * 4
	return Vector4(tex[o], tex[o + 1], tex[o + 2], tex[o + 3])


## All bones at a second, blended as the card does it between two rows: how to get from the rest to there, and how much of each fold of each surface.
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
	var much := []
	for D: Dictionary in S:
		var l := PackedFloat32Array()
		for k in int(D.count):
			var x := int(B.bone_count) * 2 + (int(D.first) + k >> 2)
			l.append(_texel(x, y + 1).lerp(_texel(x, y + 2), row - y)[k & 3])
		much.append(l)
	return {"bones": out, "much": much}


## Where a corner of a surface is.
func _place(s: int, i: int, at: Dictionary) -> Vector3:
	var D: Dictionary = S[s]
	var v: Vector3 = D.rest[i]
	if D.cloth[i] >= 0:
		var o: int = D.cloth[i] * int(D.wide)
		for k in int(D.count):
			v += Vector3(D.folds[o + k * 8] - 128, D.folds[o + k * 8 + 1] - 128, D.folds[o + k * 8 + 2] - 128) / 127.0 * float(at.much[s][k])
	var out := Vector3.ZERO
	for k in 4:
		var h: int = D.share[i * 4 + k]
		if h > 0:
			out += (at.bones[D.who[i * 4 + k]] as Transform3D) * v * (h / 255.0)
	return out
