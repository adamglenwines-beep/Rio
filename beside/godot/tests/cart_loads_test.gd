extends SceneTree
## v1.339: what the carts carry is seen in them. Run: godot --headless --path godot -s res://tests/cart_loads_test.gd
var bad := 0


func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "WRONG ") + what)
	if not ok:
		bad += 1


func _initialize() -> void:
	var CL = load("res://scripts/cart_loads.gd")
	CL.ready_()
	check([CL.level(0, 36), CL.level(1, 36), CL.level(12, 36), CL.level(18, 36), CL.level(24, 36), CL.level(30, 36), CL.level(36, 36), CL.level(90, 36)] == [0, 1, 1, 2, 2, 3, 3, 3], "levels: empty, small, medium, full")
	check(CL.level(12, 36, "stone") == 2, "stone takes two places")
	var goods := {}
	for g in JSON.parse_string(FileAccess.get_file_as_string("res://data/cargo.json")).goods:
		goods[g] = true
	for g in JSON.parse_string(FileAccess.get_file_as_string("res://data/trades.json")).goods:
		if g != "about":
			goods[g] = true
	var made: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/works.json"))
	for w in made.get("works", {}):
		if made.works[w] is Dictionary:
			for g in made.works[w].get("makes", {}):
				goods[g] = true
			for g in made.works[w].get("takes", {}):
				goods[g] = true
	var none := goods.keys().filter(func(g): return not CL.cfg.goods.has(g))
	check(none.is_empty(), "%d goods, each with a load of its own (none for: %s)" % [goods.size(), str(none)])
	var looks := {}
	var B: Dictionary = CL.cfg.bed
	for g in CL.cfg.goods:
		looks[str(CL.cfg.goods[g].parts)] = g
		var was := 0.0
		for lv in [1, 2, 3]:
			var P: Array = CL.plan(g, lv)
			var much := 0.0
			for q in P:
				var t: Transform3D = q[1]
				much += t.basis.determinant()
				if absf(t.origin.x) > float(B.half) or t.origin.z > float(B.front) or t.origin.z < float(B.back) or t.origin.y < float(B.floor) - 0.001:
					check(false, "%s %d: a piece outside the cart at %s" % [g, lv, str(t.origin)])
			if much <= was:
				check(false, "%s: level %d is no more than the one before" % [g, lv])
			was = much
		check(CL.plan(g, 0).is_empty(), "%s: empty shows nothing; 3 sizes, each more than the last" % g)
	check(looks.size() == CL.cfg.goods.size(), "no two goods look the same")
	print("cart_loads_test: %s" % ("all well" if bad == 0 else "%d wrong" % bad))
	quit(1 if bad else 0)
