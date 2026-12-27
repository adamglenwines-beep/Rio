extends SceneTree
## X3: the unexplored sea chart. Only the home island is known at the start; an exploring boat
## charts an island on the day it gets there and is home again after as many days back.
##   godot --headless --path godot --script res://tests/chart_test.gd

var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func _initialize() -> void:
	Chart.ready()
	Chart.on = true
	Chart.reset("capraia")
	ok(Chart.known("capraia") and not Chart.known("giannutri") and not Chart.known("palmaria"), "a new game knows only the home island")
	var P := int(Chart.cfg.provisions)
	ok(Chart.cannot("capraia", "gozzo", 3, 50, true).contains("already"), "the home island needs no exploring")
	ok(Chart.cannot("giannutri", "gozzo", 3, 50, false).contains("dock"), "an exploring boat sails from a dock")
	ok(Chart.cannot("giannutri", "gozzo", 0, 50, true).contains("no gozzo"), "the town must own the boat")
	ok(Chart.cannot("giannutri", "gozzo", 3, P - 1, true).contains("coin"), "provisions cost %d coin" % P)
	ok(Chart.cannot("giannutri", "gozzo", 3, 50, true) == "", "with a dock, a gozzo and coin it can go")
	ok(Chart.cannot("giannutri", "gozzo", -1, 50, true) == "", "with boats free, any town can send one")
	var t := Chart.send(0, "giannutri", "gozzo", 2, Vector2.ZERO, Vector2(500, 0))
	ok(Chart.going("giannutri") and Chart.cannot("giannutri", "gozzo", 3, 50, true).contains("already on its way"), "one trip at a time to an island")
	ok(int(Chart.boats_away(0).get("gozzo", 0)) == 1 and Chart.boats_away(1).is_empty(), "the gozzo is away from its own town only")
	var d1 := Chart.day()
	ok(d1.charted.is_empty() and not Chart.known("giannutri"), "day 1: still at sea")
	var v0 := Chart.version
	var d2 := Chart.day()
	ok(d2.charted == ["giannutri"] and Chart.known("giannutri") and Chart.version > v0, "day 2: it gets there and the island is charted")
	ok(Chart.boats_away(0).size() == 1, "the boat is still away, sailing home")
	Chart.day()
	var d4 := Chart.day()
	ok(d4.home.size() == 1 and Chart.trips.is_empty() and Chart.boats_away(0).is_empty(), "day 4: home again, the boat free")
	var w: Dictionary = Chart.at(t, 0.0)
	ok(w.has("at") and w.has("heading"), "an exploring boat has a place on the water")
	ok(not Chart.see("giannutri") and Chart.see("palmaria"), "see() says whether the island was new")
	Chart.reset("capraia")
	ok(not Chart.known("palmaria"), "a new game forgets the chart")
	Chart.on = false
	ok(Chart.known("palmaria") and Chart.known("giannutri"), "Sea chart off: every island is known")
	Chart.on = true
	# N33: Tab goes round the charted islands only
	var Cam := load("res://scripts/orbit_camera.gd")
	var seen := [true, false, true, false]
	var open := func(i: int) -> bool: return seen[i]
	ok(Cam.next_isle(0, 1, 4, open) == 2 and Cam.next_isle(2, 1, 4, open) == 0 and Cam.next_isle(0, -1, 4, open) == 2, "N33: Tab and Shift+Tab pass over islands that are not charted")
	ok(Cam.next_isle(0, 1, 4, func(i: int) -> bool: return i == 0) == 0, "N33: with one charted island they stay there")
	print("Chart tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
