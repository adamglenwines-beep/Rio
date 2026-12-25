extends SceneTree
## Plan H3: the dockhouse on a pier (scripts/piers.gd, scripts/plot_field.gd's static parts).
##   godot --headless --path . -s tests/dockhouse_test.gd
var n := 0
var bad := 0

func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)

func _init() -> void:
	Piers.ready()
	var H: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/harbour.json"))
	var Z: Dictionary = H.dockhouse
	ok(bool(Z.on_pier) and Z.size.size() == Z.levels.size(), "the rule is on, with a size for each of the %d levels" % Z.levels.size())
	for k in range(1, Z.size.size()):
		ok(float(Z.size[k][0]) * float(Z.size[k][1]) > float(Z.size[k - 1][0]) * float(Z.size[k - 1][1]) - 12.0, "level %d is not much smaller than level %d" % [k + 1, k])
	# a pier of 3 bays and its head, running out along +x
	var L := {"at": Vector2.ZERO, "dir": Vector2(1, 0), "walk": 7.2, "len": 12.0}
	var J := Piers.joints(L)
	ok(J.size() == 1 + 3 * 2 + 2, "a pier of 3 bays has 9 places for a dockhouse: its end, 6 bay sides, 2 head sides (%d)" % J.size())
	ok((J[0][0] as Vector2).is_equal_approx(Vector2(12.0, 0)) and (J[0][1] as Vector2).is_equal_approx(Vector2(1, 0)), "at the end it runs straight on")
	ok((J[1][0] as Vector2).is_equal_approx(Vector2(1.2, 1.2)) and (J[1][1] as Vector2).is_equal_approx(Vector2(0, 1)), "at a bay's side it runs out at a right angle from the deck's edge")
	ok((J[-1][0] as Vector2).is_equal_approx(Vector2(9.6, -2.4)) and (J[-1][1] as Vector2).is_equal_approx(Vector2(0, -1)), "and from the head's side, from the head's wider edge")
	# its footprint
	var h := {"kind": "dockhouse", "at": Vector2(12.0, 0), "dir": Vector2(1, 0), "level": 1}
	var r := PlotField.dockhouse_rect(h)
	ok((r[0] as Vector2).is_equal_approx(Vector2(12.0, -3.35)) and (r[2] as Vector2).is_equal_approx(Vector2(19.8, 3.35)), "level 1 covers 6.7 m by 7.8 m out from where it joins (%s)" % str(r))
	h.level = 4
	ok(is_equal_approx((PlotField.dockhouse_rect(h)[2] as Vector2).x, 12.0 + 15.2), "level 4 runs 15.2 m out")
	ok(PlotField.service_shape(h).size() == 4 and (PlotField.service_shape(h)[0] as Vector2).is_equal_approx(PlotField.dockhouse_rect(h)[0]), "its shape for every other rule is that footprint")
	ok(is_equal_approx((PlotField.dockhouse_rect(h, 0.0, 0.3)[0] as Vector2).x, 12.3), "trimmed, it does not count as touching the deck it stands against")
	# berths: a dockhouse takes the berths it covers
	var B: Dictionary = H.berths
	var deep := func(_q: Vector2) -> float: return 5.0
	var free := Piers.berth_depths([L], [L], B, deep).size()
	var at_end := {"at": Vector2(12.0, 0), "dir": Vector2(1, 0), "walk": 7.8, "len": 7.8, "walk_w": 6.7, "head_w": 6.7}
	var with_end := Piers.berth_depths([L], [L, at_end], B, deep).size()
	ok(with_end == free - 1, "a dockhouse on the end takes the head's berth: %d, was %d" % [with_end, free])
	var at_side := {"at": Vector2(1.2, 1.2), "dir": Vector2(0, 1), "walk": 7.8, "len": 7.8, "walk_w": 6.7, "head_w": 6.7}
	var with_side := Piers.berth_depths([L], [L, at_side], B, deep).size()
	ok(with_side < free and with_side >= free - 2, "one on a side takes the berth or two it covers: %d, was %d" % [with_side, free])
	ok(Piers.dist(at_end, Vector2(15.0, 3.0)) == 0.0 and Piers.dist(at_end, Vector2(15.0, 4.35)) > 0.9, "a line may have a width of its own")
	var sh := Piers.shapes(at_end)
	ok(is_equal_approx(absf((sh[0][0] as Vector2).y), 3.35), "and its shapes use it")
	ok(Piers.shapes(L)[0].size() == 4 and is_equal_approx(absf((Piers.shapes(L)[0][0] as Vector2).y), 1.2), "a pier's own shapes are unchanged")
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)
