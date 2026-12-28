extends SceneTree
## N10 (Adam, 27 Dec 2026): the outcrop behind the houses at Porto Vecchio is gone, and the ground there can be built on; the big cliff beside it stays.
##   godot --headless --path godot --script res://tests/porto_vecchio_ground_test.gd
## The ground: tools/island/ease_ground.py; the rock: tools/cliffs/take_out.py (where: data/cliff_look.json, solid.cover.none).

var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func _initialize() -> void:
	var look: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cliff_look.json"))
	var most := float(JSON.parse_string(FileAccess.get_file_as_string("res://data/plots.json")).slope.inland.too_steep)
	PlotField.land = "island"
	Island.ready()
	var n := Island.n
	var half := (n - 1) * 0.5
	var rock := Cliffs.rock_map("capraia", n)
	ok(rock.size() >= n * n, "the island has a map of its rock")
	for q in (look.solid.cover.none as Dictionary).capraia:
		var under := 0
		var c := Vector2(q[0], q[1])
		for z in range(int(c.y - q[2]), int(c.y + q[2]) + 1):
			for x in range(int(c.x - q[2]), int(c.x + q[2]) + 1):
				if Vector2(x, z).distance_to(c) < float(q[2]) - 1.0:
					under += int(rock[int(z + half) * n + int(x + half)] > 0)
		ok(under == 0, "no rock lies within %.1f m of %s any more (%d spots do)" % [q[2], c, under])
	var worst := 0.0
	var at := Vector2.ZERO
	for z in range(-62, -45):
		for x in range(52, 63):                                    # (nearer the big cliff the hill climbs steeply, as it did)
			var s := Vector2(Island.parts(x + 1.0, z).x - Island.parts(x - 1.0, z).x, Island.parts(x, z + 1.0).x - Island.parts(x, z - 1.0).x).length() * 0.5
			if s > worst:
				worst = s
				at = Vector2(x, z)
	ok(worst <= most, "the ground where it stood is not too steep to build on (%.2f at %s, the most is %.2f)" % [worst, at, most])
	var big := 0
	for z in range(-60, -40):
		for x in range(24, 45):
			big += int(rock[int(z + half) * n + int(x + half)] > 120)
	ok(big > 150, "the big cliff beside it stands (%d spots under it)" % big)
	print("Porto Vecchio ground tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)
