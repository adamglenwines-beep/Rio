extends SceneTree
## E2: people who carry have it in their hands. Run: godot --headless --path godot -s res://tests/hand_loads_test.gd
## Who has what by the rules (Movers.carries), a load of its own for every good, and that each load is really held: the hands
## are at it in every moment of the walk.
var n := 0
var bad := 0


func check(ok: bool, what: String) -> void:
	n += 1
	print(("ok    " if ok else "FAIL: ") + what)
	if not ok:
		bad += 1


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	Movers.ready()
	Movers.cfg.per_trip.people = 3
	_rules()
	_goods()
	_held()
	_drawn()
	_seen_in_the_game()
	print("Hand load tests: %d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)


## A trip of 20 m, 10 seconds each way with a stop of 8, from second 100.
func _trip(more: Dictionary) -> Dictionary:
	var t := {"kind": "people", "path": PackedVector2Array([Vector2.ZERO, Vector2(10, 0), Vector2(20, 0)]), "cum": PackedFloat32Array([0, 10, 20]), "len": 20.0, "speed": 2.0, "start": 100.0, "stay": 8.0, "end": 128.0}
	t.merge(more)
	return t


func _at(t: Dictionary, now: float) -> Array:
	return Movers.carries(t, Movers.where(t, now), now)


func _rules() -> void:
	var porter := _trip({"why": "store", "good": "bread", "n": 2})
	check(_at(porter, 101.0) == ["bread", 2] and _at(porter, 109.9) == ["bread", 2], "a porter has the load the whole way out")
	check(_at(porter, 113.0) == ["bread", 2] and _at(porter, 115.0) == [], "and puts it down half way through the stop")
	check(_at(porter, 119.0) == [] and _at(porter, 127.0) == [], "and walks back with empty hands")
	var site := _trip({"why": "site", "looks": "wood", "n": 6})
	check(_at(site, 105.0) == ["wood", 6] and _at(site, 125.0) == [], "material for a building site is seen on the way there")
	var seller := _trip({})
	check(range(100, 128, 3).all(func(s): return _at(seller, float(s)) == []), "a seller walking to the stall has empty hands the whole time")
	check(range(100, 128, 3).all(func(s): return _at(_trip({"why": "boat"}), float(s)) == []), "so has somebody whose load the rules do not name")
	var water := _trip({"why": "water"})
	check(_at(water, 105.0) == ["water_empty", 1], "who fetches water has an empty bucket on the way to the well")
	check(_at(water, 116.0) == ["water", 1] and _at(water, 125.0) == ["water", 1], "and a full one from half way through the stop, all the way home")
	Gather.ready()
	var picker := _trip({"why": "gather", "good": "lemons", "n": 4, "beat": 0.0, "id": "x"})
	check(_at(picker, 105.0) == [] and _at(picker, 110.5) == [], "a picker sets out with nothing, and has nothing until the first lemon")
	check(_at(picker, 114.5) == ["lemons", 2] and _at(picker, 125.0) == ["lemons", 4], "then what is picked so far, and all of it on the way home")


func _goods() -> void:
	HandLoads.hands_ready()
	var C: Dictionary = HandLoads.hand_cfg
	var goods := {}
	for g in JSON.parse_string(FileAccess.get_file_as_string("res://data/cargo.json")).goods:
		goods[g] = true
	for g in JSON.parse_string(FileAccess.get_file_as_string("res://data/cart_loads.json")).goods:
		goods[g] = true
	for g in JSON.parse_string(FileAccess.get_file_as_string("res://data/trades.json")).goods:
		if g != "about":
			goods[g] = true
	goods["water"] = true
	var none := goods.keys().filter(func(g): return not C.goods.has(g))
	check(none.is_empty(), "%d goods, each with a load of its own (none for: %s)" % [goods.size(), str(none)])
	check(HandLoads.pieces("fish", 1).size() == 1 and HandLoads.pieces("fish", 2).size() == 2 and HandLoads.pieces("fish", 3).size() == 3, "one, two or three crates of fish are one, two or three in the arms")
	check(HandLoads.pieces("grain", 0).is_empty(), "no load: no pieces")
	check([1, 2, 3].map(func(k): return HandLoads.pieces("furniture", k).size()) == [1, 2, 3], "one, two or three pieces of furniture: a chair; a table with one or two stools on it")


## In every moment of the walk, for the man and the woman: the hands (the corners the shader puts there) are at the load.
func _held() -> void:
	var H := HandLoads.new()
	root.add_child(H)
	check(not H.holds.is_empty() and H.holds.has("man") and H.holds.has("woman"), "kit/people/holds.res has the man and the woman")
	var P: Dictionary = (load("res://kit/people/people.res") as Resource).get_meta("people")
	var names: PackedStringArray = H.holds.holds
	for who in ["man", "woman"]:
		var one: Dictionary = H.holds[who]
		check((one.chest as Array).size() == P[who].frames.size(), "%s: the chest's place for each of the %d moments" % [who, P[who].frames.size()])
		for level in ["frames", "far"]:
			var A: Array = (P[who][level][16] as ArrayMesh).surface_get_arrays(0)
			var stand: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
			var part: PackedVector2Array = A[Mesh.ARRAY_TEX_UV2]
			var img: Image = one[level]
			var rows := img.get_height() / 3 / names.size()
			check(rows * img.get_width() >= stand.size() and (rows - 1) * img.get_width() < stand.size(), "%s %s: a place for each of its %d corners" % [who, level, stand.size()])
			for h in names.size():
				# where the corners of the hands are, on the chest (hands: bare skin lower than 0.92 m while standing, the arms down)
				var hands := {-1: [], 1: []}
				var strays := 0
				for i in stand.size():
					var q := img.get_pixel(i % img.get_width(), i / img.get_width() + h * 3 * rows)
					if q.a <= 0.0:
						continue
					if stand[i].y < 0.35 * float(one.tall):
						strays += 1
					if int(part[i].x + 0.5) == 4 and stand[i].y < 0.485 * float(one.tall) and q.a > 0.99:
						hands[-1 if stand[i].x < 0.0 else 1].append(Vector3(q.r, q.g, q.b))
				check(strays == 0, "%s %s, %s: only arms and shoulders are moved, no leg or skirt" % [who, level, names[h]])
				var right := _middle(hands[-1])
				var left := _middle(hands[1])
				check(hands[-1].size() > 5 and (hands[1].size() > 5) == (names[h] in ["front", "push"]), "%s %s, %s: %s" % [who, level, names[h], "both hands hold it" if names[h] in ["front", "push"] else "the right hand holds it, the left one swings"])
				var worst := 0.0
				var goods := (HandLoads.hand_cfg.goods as Dictionary).keys().filter(func(g): return HandLoads.way(g) == names[h])
				var off := ""
				for g in goods:
					for lev in [1, 2, 3]:
						var box := AABB()
						for q in H._worked_out(g, lev).parts:
							var b := (q[1] as Transform3D) * (q[0] as MultiMesh).mesh.get_aabb()
							box = b if box.size == Vector3.ZERO else box.merge(b)
						for f in 17:
							for on_: float in [0.0, 0.5]:
								# the hands as the shader has them, seen from the load
								var a: Transform3D = one.chest[f]
								var z: Transform3D = one.chest[(f + 1) % 16 if f < 16 else 16]
								var to_load := H.spot(who, f, on_, names[h]).affine_inverse()
								for p in [right] + ([left] if names[h] in ["front", "push"] else []):
									var seen: Vector3 = to_load * ((a * (p as Vector3)).lerp(z * (p as Vector3), on_))
									var d := _outside(box, seen)
									if d > worst:
										worst = d
										off = "%s %d in moment %d" % [g, lev, f]
				check(worst < 0.05, "%s %s, %s: the hand is at the load in every moment, for all %d goods (at most %.0f mm from it: %s)" % [who, level, names[h], goods.size(), worst * 1000.0, off])
	H.free()


func _middle(L: Array) -> Vector3:
	var s := Vector3.ZERO
	for p in L:
		s += p
	return s / maxi(1, L.size())


## How far a point is from a box (0 inside).
func _outside(b: AABB, p: Vector3) -> float:
	return p.distance_to(p.clamp(b.position, b.end))


func _drawn() -> void:
	var H := HandLoads.new()
	root.add_child(H)
	var here := Transform3D(Basis.IDENTITY, Vector3(5, 1, 5))
	H.clear()
	check(H.carry(here, "man", 3, 0.4, "", 0, false) == 0 and H.carry(here, "man", 3, 0.4, "fish", 0, false) == 0, "empty hands: no hold, the figure is drawn as it always was")
	var names: PackedStringArray = H.holds.holds
	check(H.carry(here, "man", 3, 0.4, "fish", 2, false) == names.find("front") + 1 and H.carry(here, "woman", 3, 0.4, "grain", 2, false) == names.find("shoulder") + 1 and H.carry(here, "woman", 3, 0.4, "water", 1, false) == names.find("hang") + 1, "fish in both arms, grain on the shoulder, water hanging from the hand")
	check(H.carry(here, "man", 3, 0.4, "something new", 1, true) == names.find("front") + 1, "a good nobody has described yet is a crate")
	H.done()
	check(H.seen == {"fish": 1, "grain": 1, "water": 1, "something new": 1}, "four people seen carrying")
	check((H._simple[0] as MultiMeshInstance3D).multimesh.visible_instance_count == 1 and (H._simple[1] as MultiMeshInstance3D).multimesh.visible_instance_count == 3, "the far one is one simple shape; the three near ones throw their shadow with one")
	check((H._simple[0] as MultiMeshInstance3D).multimesh.mesh.get_faces().size() / 3 == 28, "of 28 triangles")
	check(_inside_out(HandLoads.bucket(true)) + _inside_out(HandLoads.bucket(false)) + _inside_out(HandLoads.pole()) + _inside_out(HandLoads.simple_shape()) == 0,
		"every triangle of the bucket, the pole and the simple shape faces the way its light is worked out for")
	H.clear()
	H.done()
	check(H.seen.is_empty() and H.get_children().all(func(c): return not (c is Node3D) or not (c as Node3D).visible), "nobody about: nothing drawn")
	H.free()
	HandLoads.hand_cfg.on = false
	H = HandLoads.new()
	root.add_child(H)
	check(H.carry(here, "man", 3, 0.4, "fish", 2, false) == 0 and H.seen.is_empty(), "switched off in hand_loads.json: empty hands")
	HandLoads.hand_cfg.on = true
	H.free()


## Triangles that are seen from the back where their normal points out: the light would fall on them from the wrong side.
func _inside_out(mesh: ArrayMesh) -> int:
	var many := 0
	for s in mesh.get_surface_count():
		var A := mesh.surface_get_arrays(s)
		var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
		var N: PackedVector3Array = A[Mesh.ARRAY_NORMAL]
		for i in range(0, V.size(), 3):
			many += int((V[i + 2] - V[i]).cross(V[i + 1] - V[i]).dot(N[i] + N[i + 1] + N[i + 2]) <= 0.0)
	return many


## The game's own view of the people: a fisher with two crates is drawn with them, and when nobody is left (a new game) nobody stays
## standing about, with or without a load (they did until v1.339).
func _seen_in_the_game() -> void:
	var was := MoversView.on
	MoversView.on = false                                     # (the live carriers are drawn whether or not the others are)
	var V := MoversView.new()
	V.field = PlotField.new()
	root.add_child(V)
	var there := func() -> Array:
		var n_ := [0, 0]
		for kind in ["man", "man_far"]:
			for mi in V._mm[kind]:
				n_[0] += mi.multimesh.visible_instance_count if mi.visible else 0
		for c in V.hands.get_children():
			n_[1] += c.multimesh.visible_instance_count if c is MultiMeshInstance3D and c.visible else 0
		return n_ if V.visible else [0, 0]
	V.hands.wait = true
	V.guests = [{"kind": "people", "who": "man", "tall": 1.0, "aside": 0.0, "step": 0.0, "look": Color(0.1, 0.2, 0.3, 0.0), "good": "fish", "n": 2, "w": Movers.where(_trip({}), 105.0)}]
	V._process(0.0)
	var one: Array = there.call()
	check(one[0] == 1 and one[1] > 0 and V.hands.seen == {"fish": 1}, "in the game: one fisher, with his fish (%s)" % str(one))
	V.guests = []
	V._process(0.0)
	check(there.call() == [0, 0], "and when nobody is left, nobody stays standing and no load hangs in the air (%s)" % str(there.call()))
	for p in V.field.get_property_list():                     # (what a field makes for itself and only hangs up in a real game)
		var x = V.field.get(p.name) if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE else null
		if x is Node and (x as Node).get_parent() == null:
			(x as Node).free()
	V.field.free()
	V.free()
	MoversView.on = was
