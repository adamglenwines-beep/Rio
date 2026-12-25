extends SceneTree
## P1 (v1.220): plots suggested only when asked: the rules of an asked stretch.
##   godot --headless --path . -s tests/suggest_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	Suggest.ready()
	Suggest.mode = "asked"
	Suggest.reset()
	var lane := PackedVector2Array([Vector2(0, 0), Vector2(50, 0), Vector2(100, 0)])
	ok(not Suggest.covers(Vector2(20, 3), 0), "nothing asked: no suggestion anywhere")
	ok(not Suggest.near_line(lane), "and the planner may skip the lane")
	# a drag from 10 m to 40 m with the mouse on one side
	var st := Suggest.dragged(lane, Vector2(10, 3), Vector2(40, 3))
	ok(not st.is_empty() and absf((st.pts as PackedVector2Array)[0].x - 10.0) < 0.01 and absf((st.pts as PackedVector2Array)[-1].x - 40.0) < 0.01, "a drag asks for the piece it ran along (%s)" % str(st.get("pts", [])))
	Suggest.add(st, 0)
	ok(Suggest.covers(Vector2(20, 3), 0), "a plot on that side, in the stretch, is suggested")
	ok(not Suggest.covers(Vector2(20, -3), 0), "but not one across the lane")
	ok(not Suggest.covers(Vector2(70, 3), 0), "nor one further along")
	ok(not Suggest.covers(Vector2(20, 12), 0), "nor one far from the lane")
	ok(not Suggest.covers(Vector2(20, 3), 1), "nor in another town")
	ok(Suggest.near_line(lane) and not Suggest.near_line(PackedVector2Array([Vector2(0, 300), Vector2(50, 300)])), "only lanes near an asked stretch are planned")
	ok(Suggest.dragged(lane, Vector2(10, 3), Vector2(11, 3)).is_empty(), "a tiny drag counts as a click")
	# a click: the whole side between the two nearest junctions
	var cl := Suggest.clicked(lane, Vector2(60, -3), [30.0, 80.0])
	ok(absf((cl.pts as PackedVector2Array)[0].x - 30.0) < 0.01 and absf((cl.pts as PackedVector2Array)[-1].x - 80.0) < 0.01 and float(cl.side) == Suggest.side_of(lane, Vector2(60, -3)), "a click takes that side between the junctions at 30 m and 80 m")
	var cl2 := Suggest.clicked(lane, Vector2(60, -3), [])
	ok(absf((cl2.pts as PackedVector2Array)[-1].x - 100.0) < 0.01, "with no junction, to the lane's ends")
	# round a bend: the side keeps to the same hand
	var bend := PackedVector2Array([Vector2(0, 0), Vector2(40, 0), Vector2(40, 40)])
	var bs := Suggest.dragged(bend, Vector2(5, 3), Vector2(37, 30))
	Suggest.add(bs, 2)
	ok(Suggest.covers(Vector2(20, 3), 2) and Suggest.covers(Vector2(37, 20), 2) and not Suggest.covers(Vector2(43, 20), 2), "round a bend the side the mouse was on stays the same hand")
	# saved and loaded
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Suggest.to_save()))
	Suggest.reset()
	ok(not Suggest.covers(Vector2(20, 3), 0), "forgotten after a reset")
	Suggest.from_save(saved, [0, 1])
	ok(Suggest.covers(Vector2(20, 3), 0) and not Suggest.covers(Vector2(20, -3), 0) and Suggest.stretches.size() == 2, "the asked stretches come back from a save")
	# an old save: every town keeps its suggestions until cleared
	Suggest.from_save(null, [0, 1])
	ok(Suggest.covers(Vector2(500, 500), 0) and Suggest.covers(Vector2(500, 500), 1), "an old save keeps everything")
	Suggest.clear(0)
	ok(not Suggest.covers(Vector2(500, 500), 0) and Suggest.covers(Vector2(500, 500), 1), "Clear suggestions ends that, for that town only")
	# along every road: as before
	Suggest.mode = "every"
	ok(Suggest.covers(Vector2(999, 999), 0) and Suggest.near_line(lane), "along every road: everything, as before v1.220")
	ok(Suggest.why_none(2, 0) == "too far from water" and Suggest.why_none(0, 3) == "too steep" and Suggest.why_none(0, 0) == "no room", "the reasons in plain words")
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)
