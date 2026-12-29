extends SceneTree
## Tests for PAIR1: who sets out together does not walk in one another (scripts/abreast.gd), and the boat's two on their way down to it (BeachHaul.beside). Run from the repo root:
##   godot --headless --path godot -s tests/abreast_test.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## The places of everybody, door by door.
static func _all(lists: Array, far: Callable, N: Dictionary) -> Dictionary:
	var out := {}
	var D := Abreast.doors(lists)
	for door in D:
		out.merge(Abreast.places(D[door], far, N))
	return out


func _ld(who: String, id: String, from: String, left := 9.0) -> Dictionary:
	return {"who": who, "carrier": id, "from": from, "left": left}


func _init() -> void:
	# every place in a group is clear of every other, also where there is no room to the side
	for wide in [0.65, 0.0]:
		for a in 10:
			for b in a:
				var p := Abreast.spot(a, 0.9, wide)
				var q := Abreast.spot(b, 0.9, wide)
				ok(Vector2(p[0], p[1]).distance_to(Vector2(q[0], q[1])) >= 0.44, "places %d and %d are clear of one another (%.2f m of room)" % [a, b, wide])
	ok(Abreast.spot(0, 0.9, 0.65) == [0.0, 0.0], "the first walks as he would alone")
	# who is in a group
	var N: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/live_view.json"))
	var far := func(hour: float) -> float: return hour * 40.0
	var L := [_ld("child", "c2:zone:1:1", "land:zone:1:1"), _ld("person", "p1:zone:1:1", "land:zone:1:1"), _ld("person", "p1:zone:2:1", "home:zone:2:1"), _ld("mule", "mule:0:1", "land:zone:1:1")]
	var P := _all([L, []], far, N)
	ok(P[["p1:zone:1:1", 9.0]] == 0 and P[["p1:zone:2:1", 9.0]] == 0 and P[["c2:zone:1:1", 9.0]] == 2, "a man and his child: he as if alone, the child beside him, half a step behind")
	L.reverse()
	ok(_all([[], L], far, N) == P, "the same places whatever the order of the list")
	ok(_all([[_ld("person", "p1:a", "home:a", 9.0), _ld("person", "p1:a#wood", "home:a", 9.5)]], far, N).values() == [0, 0], "who sets out much later walks as if alone")
	var M := _all([[_ld("person", "p1:zone:1:4", "store:3"), _ld("child", "c2:zone:2:1", "store:3"), _ld("person", "p1:zone:2:1", "store:3"), _ld("person", "p1:zone:3:1", "store:3")]], far, N)
	var him := Abreast.spot(M[["p1:zone:2:1", 9.0]], 0.9, 0.65)
	var his := Abreast.spot(M[["c2:zone:2:1", 9.0]], 0.9, 0.65)
	ok(Vector2(him[0] - his[0], him[1] - his[1]).length() < 1.2, "men of other houses at the same door do not come between a man and his child: %s, %s" % [him, his])
	# whoever leaves one door within a few steps of others, in any number, is clear of them all
	for seed_ in 60:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_
		var all := []
		for i in rng.randi_range(2, 8):
			var child := rng.randf() < 0.4
			all.append(_ld("child" if child else "person", "%s:a:%d" % ["c2" if child else "p1", i], "home:a/%d" % (i % 3), 9.0 + rng.randi_range(0, 4) * 0.0194))
		var Q := _all([all], far, N)
		for i in all.size():
			for j in i:
				var at := []
				for e in [all[i], all[j]]:
					var s := Abreast.spot(int(Q.get([e.carrier, e.left], 0)), 0.9, 0.65)
					at.append(Vector2((e.left - 9.0) * 40.0 + s[0], s[1]))
				ok((at[0] as Vector2).distance_to(at[1]) >= 0.59, "a crowd from one door (%d): %s and %s are %.2f m apart" % [seed_, all[i].carrier, all[j].carrier, (at[0] as Vector2).distance_to(at[1])])
	# the boat's two on their way down to it
	BeachHaul.ready()
	for room in [INF, 0.3, 0.1, 0.0]:
		for ahead in [-2.0, -0.6, -0.14, 0.0, 0.14, 0.6, 2.0]:
			var man := BeachHaul.beside(1.0, 20.0, 30.0, 30.0 + ahead, room, room)
			var boy := BeachHaul.beside(-1.0, 20.0, 30.0 + ahead, 30.0, room, room)
			ok(Vector2(man[0] - boy[0], man[1] - boy[1] - ahead).length() >= 0.5, "clear of one another, %.1f m of room, the child %.2f m ahead" % [room, ahead])
	ok(BeachHaul.beside(1.0, 0.0, 9.0, 9.0, INF, INF)[0] == 0.0, "at the boat each stands where he always did")
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
