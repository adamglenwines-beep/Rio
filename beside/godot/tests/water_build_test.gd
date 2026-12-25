extends SceneTree
## X4: building out over the water, limited by depth.
##   godot --headless --path godot --script res://tests/water_build_test.gd

var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func _initialize() -> void:
	WaterBuild.ready()
	WaterBuild.on = true
	var C: Dictionary = WaterBuild.cfg
	var maxd := float(C.max_depth)
	ok(not bool(WaterBuild.check("store_house", 1.5, 3.0, 0.8).over), "on dry ground it is an ordinary building")
	ok(not bool(WaterBuild.check("chapel", -1.0, 2.0, 0.8).over), "a chapel cannot stand over the water (not in the list)")
	var a := WaterBuild.check("store_house", -1.0, 1.0, 0.8)
	ok(bool(a.over) and str(a.why) == "" and is_equal_approx(float(a.depth), 1.0), "a store house with one side on the shore over 1 m of water can be built")
	ok(float(a.floor) >= float(C.floor_least), "its floor stands at least %.1f m above the sea" % float(C.floor_least))
	var b := WaterBuild.check("store_house", -2.5, 1.0, 0.8)
	ok(str(b.why) == "" and int(b.stone) > int(a.stone), "deeper water costs more stone (%d at 1 m, %d at 2.5 m)" % [int(a.stone), int(b.stone)])
	var c := WaterBuild.check("store_house", -(maxd + 0.5), 1.0, 0.8)
	ok(str(c.why).contains("too deep"), "deeper than %.1f m is refused: %s" % [maxd, str(c.why)])
	var d := WaterBuild.check("store_house", -1.0, -0.2, 0.8)
	ok(str(d.why).contains("shore"), "a building all out in the water (no side on land) is refused")
	ok(WaterBuild.stone(-2.0, 1.2) == int(ceil(3.2 * float(C.stone_per_m) - 0.0001)), "the footing costs %d stone a metre from the sea bed to the floor" % int(C.stone_per_m))
	WaterBuild.on = false
	ok(not bool(WaterBuild.check("store_house", -1.0, 1.0, 0.8).over), "Building over water off: the old rule (too close to the water)")
	WaterBuild.on = true
	print("Water building tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
