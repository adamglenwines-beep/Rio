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
	var L := [_ld("child", "c2:zone:1:1", "land:zone:1:1"), _ld("person", "p1:zone:1:1", "land:zone:1:1"), _ld("person", "p1:zone:2:1", "home:zone:2:1"), _ld("mule", "mule:0:1", "land:zone:1:1")]
	var P := Abreast.places([L, []])
	ok(P.size() == 2 and P[["p1:zone:1:1", 9.0]] == 0 and P[["c2:zone:1:1", 9.0]] == 2, "a man and his child: the child beside him, half a step behind")
	L.reverse()
	ok(Abreast.places([[], L]) == P, "the same places whatever the order of the list")
	var S := Abreast.places([[_ld("shopper", "p2:zone:4:7/0", "home:zone:4:7/0"), _ld("shopper", "p2:zone:4:7/1", "home:zone:4:7/1"), _ld("shopper", "p2:zone:4:7/2", "home:zone:4:7/2")]])
	ok(S.size() == 3 and S.values().has(0) and S.values().has(1) and S.values().has(2), "three families of one house: three places")
	ok(Abreast.places([[_ld("person", "p1:a", "home:a", 9.0), _ld("person", "p1:a#wood", "home:a", 9.5)]]).is_empty(), "who sets out later is not in the group")
	var kids := Abreast.places([[_ld("child", "c2:a", "home:a"), _ld("child", "c2:a:1", "home:a"), _ld("person", "p1:a", "home:a"), _ld("person", "p1:a:1", "home:a")]])
	ok(kids[["p1:a", 9.0]] == 0 and kids[["p1:a:1", 9.0]] == 2 and [kids[["c2:a", 9.0]], kids[["c2:a:1", 9.0]]] == [1, 3], "two and their two children: four places")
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
