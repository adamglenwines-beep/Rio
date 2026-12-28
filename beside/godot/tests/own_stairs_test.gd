extends SceneTree
## N5: the stairs the player places himself: the list and what is saved of it, their price, the way down from an edge, and strips of ground that meet. No town is needed.
##   godot --headless --path godot -s tests/own_stairs_test.gd
const Own := preload("res://scripts/own_stairs.gd")
var checks := 0
var failed := 0


func ok(what: String, good: bool, more := "") -> void:
	checks += 1
	if not good:
		failed += 1
		print("  FAILED: %s %s" % [what, more])


func _init() -> void:
	Own.ready()
	ok("one step costs a stone", Own.stone_for(1) == 1)
	ok("four steps cost one, five cost two", Own.stone_for(4) == 1 and Own.stone_for(5) == 2)
	for k in ["none", "flat", "deep", "sea", "stone", "steps", "way", "building", "door", "plot", "pier", "ramp", "road", "steep", "works"]:
		ok("a word for " + k, Own.words(k).length() > 5)
	# the way down is square to the edge, out of the ring, and evened over a corner
	var ring := PackedVector2Array([Vector2(0, 0), Vector2(0, 10), Vector2(10, 10), Vector2(10, 0)])
	var e := Own.on_edge(ring, true, Vector2(10.4, 5), 1.0, 1.0)
	var e2 := Own.on_edge(ring, true, Vector2(10.4, 5), 1.0, -1.0)
	ok("the nearest spot of the edge", (e[0] as Vector2).is_equal_approx(Vector2(10, 5)) and absf(e[2] - 0.4) < 0.01, str(e))
	ok("one side or the other", (e[1] as Vector2).is_equal_approx(-(e2[1] as Vector2)) and absf(absf(e[1].x) - 1.0) < 0.01, str(e))
	var c := Own.on_edge(ring, true, Vector2(10.2, 10.2), 1.0, 1.0)
	ok("at a corner half way between both", absf(absf(c[1].x) - absf(c[1].y)) < 0.05, str(c))
	ok("no edge, no spot", Own.on_edge(PackedVector2Array(), true, Vector2.ZERO, 1.0, 1.0).is_empty())
	# strips
	var a := Own.strip(Vector2.ZERO, Vector2(0, 1), 3.0, 0.9)
	ok("a flight beside it does not meet it", not Own.meet(a, Own.strip(Vector2(2.0, 0), Vector2(0, 1), 3.0, 0.9)))
	ok("with half a metre kept free it does", Own.meet(Own.strip(Vector2.ZERO, Vector2(0, 1), 3.0, 0.9, 0.5), Own.strip(Vector2(2.0, 0), Vector2(0, 1), 3.0, 0.9)))
	# the list
	var v := Ramps.version
	var m := {"on": "lane", "at": Vector2(1.25, 2.5), "in": Vector2(0, 1), "stone": 3, "parts": {"0": 3}, "town": 0}
	var t := {"on": "terrace", "at": Vector2(4, 4), "in": Vector2(1, 0), "out": Vector2(0, 1), "stone": 5, "parts": {}, "town": 1, "ramp": {"at": Vector2(4, 4.5), "long": 6.5, "turn": 1}}
	Own.add(m)
	Own.add(t)
	ok("each change tells the ways", Ramps.version == v + 2)
	var kept = JSON.parse_string(JSON.stringify(Own.to_save()))
	Own.from_save(kept)
	ok("saved and loaded: both", Own.made.size() == 2)
	ok("... the same spots", Own.made[0].at == Vector2(1.25, 2.5) and Own.made[1].out == Vector2(0, 1) and int(Own.made[0].stone) == 3)
	ok("... and the ramp", (Own.made[1].ramp.at as Vector2).is_equal_approx(Vector2(4, 4.5)) and float(Own.made[1].ramp.long) == 6.5)
	Own.drop(Own.made[0])
	ok("one taken away, the other stays", Own.made.size() == 1 and Own.made[0].on == "terrace")
	Own.reset()
	ok("a new game has none", Own.made.is_empty())
	print("own_stairs_test: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
