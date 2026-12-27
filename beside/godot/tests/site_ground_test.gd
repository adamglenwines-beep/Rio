extends SceneTree
## N38 (27 Dec 2026): the bare earth of a piazza that is being built closes the ground, and the boxes view hides buildings, not paving (scripts/site_ground.gd).
##   godot --headless --path godot --script res://tests/site_ground_test.gd

var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func _initialize() -> void:
	Levelling.ready()
	Towns.ready()
	var C: Dictionary = Levelling.cfg.site_ground
	var at := Vector2(5, -3)
	var rim := func(a: float) -> float: return 7.0 + sin(a * 3.0)
	var hill := func(p: Vector2) -> float: return 1.0 + (p.x - at.x) * 0.2                      # the site is half cut into this slope and half built out over it
	var E := SiteGround.edge(at, 1.0, rim, hill, C)
	ok(E.size() == SiteGround.AROUND, "it goes all the way round")
	var ups := 0
	var short := 0
	var off := 0
	var in_front := 0
	for k in E.size():
		var e: Dictionary = E[k]
		var a := TAU * k / E.size()
		ups += int(e.up)
		short += int((e.top as Vector2).distance_to(at) < float(rim.call(a)) + float(C.over) - 0.001)
		off += int(absf(float(e.y) - float(hill.call(e.top))) > 0.15)
		in_front += int((e.foot as Vector2).distance_to(at) > float(rim.call(a)) + 0.001 or (e.foot as Vector2).distance_to(at) < 3.0)
	ok(ups > 20 and ups < 44, "a bank up to the hill on one side and down to it on the other (%d of %d up)" % [ups, E.size()])
	ok(short == 0, "the earth reaches past the edge of the hole everywhere (%d places do not)" % short)
	ok(off == 0, "and its bank ends on the hill (%d places do not)" % off)
	ok(in_front == 0, "the flat ground ends at the edge of the site or a little inside it (%d places do not)" % in_front)
	var all := Node3D.new()
	get_root().add_child(all)
	var seen := {}
	for kind in ["fountain", "quay", "osteria"]:
		var one := Node3D.new()
		one.set_meta("svc_kind", kind)
		all.add_child(one)
		seen[kind] = [MeshInstance3D.new(), Node3D.new()]
		for c in seen[kind]:
			one.add_child(c)
	(seen.fountain[1] as Node3D).name = "Shed"
	var gone := Node3D.new()                                       # something that was hidden before stays hidden after
	gone.visible = false
	all.get_child(0).add_child(gone)
	ok(Towns.has_piazza("fountain") and not Towns.has_piazza("osteria"), "a town has a piazza, an osteria none")
	SiteGround.boxes_view(all, true)
	ok(seen.fountain[0].visible and not seen.fountain[1].visible, "in the boxes view a piazza's paving is seen and what stands on it is not")
	ok(seen.quay[0].visible and not seen.quay[1].visible, "the same for a quay")
	ok(not seen.osteria[0].visible and not seen.osteria[1].visible, "a building is not seen at all")
	SiteGround.boxes_view(all, true)
	SiteGround.boxes_view(all, false)
	var back := true
	for kind in seen:
		back = back and seen[kind][0].visible and seen[kind][1].visible
	ok(back and not gone.visible, "and all is as it was when the buildings are shown again")
	print("Site ground tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)
