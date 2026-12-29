extends SceneTree
## ST1: stairs and ramps being built: the list, how far each is, what is saved. No town is needed.
##   godot --headless --path godot -s tests/step_works_test.gd
const Works := preload("res://scripts/step_works.gd")
const Own := preload("res://scripts/own_stairs.gd")
const Laying := preload("res://scripts/step_laying.gd")
var checks := 0
var failed := 0


func ok(what: String, good: bool, more := "") -> void:
	checks += 1
	if not good:
		failed += 1
		print("  FAILED: %s %s" % [what, more])


func _init() -> void:
	Coin.ready()
	Play.ready()
	Works.reset()
	ok("one takes a minute of the game", Works.secs() == 60.0)
	for k in ["begun", "ramp", "done", "own", "is", "stopped", "wait"]:
		ok("a word for " + k, Works.words(k).length() > 5)
	var m := {"on": "lane", "at": Vector2(1.25, 2.5), "in": Vector2(0, 1), "stone": 3, "parts": {"0": 3}, "town": 0}
	var F := {"top": Vector2(1.25, 2.5), "way": Vector2(0, 1), "long": 2.0, "half": 0.9, "y": 5.0, "low": 4.0, "n": 5}
	var a := Works.begin({"what": "stairs", "m": m, "F": F})
	ok("just begun", Works.share(a) < 0.001 and is_same(Works.of_mark(m), a) and Works.of_mark({}).is_empty())
	a.t0 = float(a.t0) - 30.0
	ok("half way after half a minute", absf(Works.share(a) - 0.5) < 0.001, str(Works.share(a)))
	var mine := {"on": "quay", "at": Vector2(9, 9), "in": Vector2(1, 0), "stone": 2, "parts": {}, "town": 0}
	Own.reset()
	Own.add(mine)
	var b := Works.begin({"what": "ramp", "m": {"of": "own", "at": Vector2(9, 9)}, "F": {"of": "own", "at": Vector2(9, 9)}, "own": mine, "r": {"o": Vector2(9, 9), "long": 6.5}, "run": [], "how": {}, "said": "x"})
	ok("the ramp of these steps", is_same(Works.of_steps({"of": "own", "m": mine}), b) and Works.of_steps({"of": "own", "m": m}).is_empty() and a.no != b.no)
	b.t0 = float(b.t0) - 90.0
	ok("never more than all of it", Works.share(b) == 1.0)
	# saved as the game writes it, and read again
	var kept = JSON.parse_string(JSON.stringify([Own.to_save(), Works.to_save()]))
	var t0: float = a.t0
	Own.from_save(kept[0])
	Works.from_save(kept[1])
	ok("both are there again", Works.list.size() == 2)
	ok("as far as they were", absf(float(Works.list[0].t0) - t0) < 0.001 and absf(Works.share(Works.list[0]) - 0.5) < 0.001)
	ok("the same stairs", (Works.list[0].m.at as Vector2).is_equal_approx(m.at) and (Works.list[0].F.top as Vector2).is_equal_approx(F.top) and int(Works.list[0].m.stone) == 3, str(Works.list[0]))
	ok("the ramp knows its steps", is_same(Works.list[1].own, Own.made[0]) and absf(float(Works.list[1].r.long) - 6.5) < 0.001)
	var v := Works.version
	Works.drop(Works.list[0])
	ok("one taken away, the other stays", Works.list.size() == 1 and Works.list[0].what == "ramp" and Works.version > v)
	Works.from_save(null)
	ok("an older save has none", Works.list.is_empty())
	Works.reset()
	Own.reset()
	print("step_works_test: %d checks, %d failed" % [checks, failed])
	quit(0 if failed == 0 else 1)
