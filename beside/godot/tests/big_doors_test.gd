extends SceneTree
## KA6 (27 Dec 2026): wide doors stand on the ground (scripts/facade.gd, `hang`). Run from the repo root:
##   godot --headless --path godot -s tests/big_doors_test.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## Everything of a front but the ground floor of the bays in `but`: windows, shutters, flower boxes, balconies, washing.
func rest(R: Dictionary, but: Array) -> String:
	var gh := Kit.dim("ground_h")
	var out := []
	for pl in R.placements:
		var bay := but.any(func(i): return absf(float(R.bays[i].u) - float(pl.u)) < float(R.bays[i].w) * 0.5 + 0.01)
		if not bay or float(pl.v) >= gh - 0.01:
			out.append(str(pl))
	return "\n".join(PackedStringArray(out))


func _init() -> void:
	Kit.ready()
	var moved := 0
	var gone := 0
	for seed_ in 60:
		for length: float in [4.8, 6.6, 7.2, 9.6]:
			for kind in ["workshop", "shop"]:
				var run := {"length": length, "floors": 3, "faces": "lane", "wealth": ["poor", "middle", "rich"][seed_ % 3], "seed": seed_ * 31 + 5, "ground_pots": false, "door_at": "first" if seed_ % 2 == 0 else "last", kind: true}
				var g := "boat" if kind == "workshop" else "shop"
				var was := Facade.compose(run)
				ok(was.bays.all(func(b): return not b.has("was")), "no fall in the ground: nothing changes")
				var low: Array = [[0.0, length * 0.5]] if seed_ % 4 < 2 else [[length * 0.5, length]]
				if seed_ % 5 == 0:
					low = [[0.0, length]]
				run["hang"] = low
				var now := Facade.compose(run)
				var changed := []
				for i in now.bays.size():
					var b: Dictionary = now.bays[i]
					if b.has("was"):
						changed.append(i)
						ok(b.was == was.bays[i].ground, "it remembers what the bay was")
					else:
						ok(b.ground == was.bays[i].ground, "a bay that has nothing to do with it stays")
					if b.ground == g:
						ok(float(b.u) + 0.98 <= float(low[0][0]) or float(b.u) - 0.98 >= float(low[0][1]), "a wide door stands where the ground is right")
						moved += int(b.has("was"))
					if b.has("lost"):
						gone += 1
						ok(b.ground == "window", "a window where no place is right")
						ok(low[0][1] - low[0][0] == length or not now.bays.any(func(o): return o.nominal == 2.4 and o.ground in ["window", "plain"] and not o.has("was") and (float(o.u) + 1.0 <= float(low[0][0]) or float(o.u) - 1.0 >= float(low[0][1]))), "gone only where no other bay would do")
				ok(rest(was, changed) == rest(now, changed), "the rest of the front is as it was (seed %d, %.1f m)" % [seed_, length])
				ok(was.bays.filter(func(b): return b.ground in ["door", "archdoor"]).size() == now.bays.filter(func(b): return b.ground in ["door", "archdoor"]).size(), "the house door stays")
	ok(moved > 20 and gone > 20, "both happen: %d moved, %d gone" % [moved, gone])
	print("Big doors: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
