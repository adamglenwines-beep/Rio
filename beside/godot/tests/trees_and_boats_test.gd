extends SceneTree
## U2 (25 Dec 2026): trees and boats' places on the beach keep clear of each other. Adam saw a palm growing up through a boat at Porto Vecchio.
## Here: the piece of ground a boat needs (where she lies and her way down to the water), and how far a trunk stands from it.
## The game itself is counted by tests/qa/trees_and_boats.gd.
##   godot --headless --path . -s tests/trees_and_boats_test.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	HarbourMaster.ready()
	var clear := float(IslandTrees.cfg().clear)
	ok(clear >= 2.0, "a trunk keeps at least 2 m off (%.1f)" % clear)
	for kind in ["gozzo", "tartana", "leudo"]:
		var z := Mooring.size_of(kind)
		for turn in 8:
			var dir := Vector2.from_angle(TAU * turn / 8.0 + 0.2)
			var side := Vector2(-dir.y, dir.x)
			var at := Vector2(30.0, -12.0)
			var launch := 9.0
			var g := IslandTrees.boat_ground(at, dir, launch, z.x, z.y)
			var far := maxf(launch, z.x * 0.5)
			for u: float in [-z.x * 0.5 + 0.1, 0.0, z.x * 0.5 - 0.1, far - 0.1]:
				ok(IslandTrees.off_ground(at + dir * u, g) == 0.0, "%s, turn %d: %.1f m along her is her ground" % [kind, turn, u])
			ok(IslandTrees.off_ground(at + side * z.y * 0.45, g) == 0.0, "%s, turn %d: her side is her ground" % [kind, turn])
			for s: float in [1.0, -1.0]:
				var d := IslandTrees.off_ground(at + side * s * (z.y * 0.5 + 3.0), g)
				ok(absf(d - 3.0) < 0.05, "%s, turn %d: 3 m beside her is 3 m off (%.2f)" % [kind, turn, d])
			var b := IslandTrees.off_ground(at - dir * (z.x * 0.5 + 2.0), g)
			ok(absf(b - 2.0) < 0.05, "%s, turn %d: 2 m behind her stern is 2 m off (%.2f)" % [kind, turn, b])
			ok(IslandTrees.off_ground(at + dir * (far + 1.5), g) > 1.4, "%s, turn %d: in the water before her there is nothing to keep clear" % [kind, turn])
	# a short way down: the boat's own length still counts
	var z := Mooring.size_of("gozzo")
	var g := IslandTrees.boat_ground(Vector2.ZERO, Vector2(0, 1), 0.5, z.x, z.y)
	ok(IslandTrees.off_ground(Vector2(0, z.x * 0.5 - 0.1), g) == 0.0, "her bow is her ground even where the water is close")
	print("Trees and boats tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
