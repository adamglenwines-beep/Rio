extends SceneTree
## Tests for the cargo shown on boats' decks (scripts/cargo.gd, K4). Run from the repo root:
##   godot --headless --path godot -s tests/cargo_test.gd

const C := preload("res://scripts/cargo.gd")
const PK := preload("res://scripts/prop_kit.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	C.ready()
	PK.ready()
	for model in C.cfg.boats:
		var B: Dictionary = C.cfg.boats[model]
		var n := (B.places as Array).size()
		ok(PK.pieces.has(model), "%s is a boat of the kit" % model)
		ok(C.pieces(model, {}).is_empty() and C.pieces(model, {"stone": 0}).is_empty(), "%s: an empty boat shows nothing" % model)
		ok(C.pieces(model, {"stone": 1}).size() == 1, "%s: any load shows at least one piece" % model)
		ok(C.pieces(model, {"stone": int(B.hold)}).size() == n and C.pieces(model, {"stone": 999}).size() == n, "%s: a full hold fills every place, and no more" % model)
		ok(C.pieces(model, {"stone": int(B.hold) / 2}).size() == int(ceil(n * float(int(B.hold) / 2) / float(B.hold))), "%s: half a hold fills about half the places" % model)
		var mixed: Array = C.pieces(model, {"stone": int(B.hold) / 2, "wood": int(B.hold) / 4, "coin": 1})
		var kinds := {}
		for p in mixed:
			kinds[p.good] = int(kinds.get(p.good, 0)) + 1
		ok(kinds.size() == 3 and int(kinds.stone) >= int(kinds.wood) and int(kinds.wood) >= int(kinds.coin), "%s: a mixed load shows each good, most of the biggest" % model)
		var seen := {}
		var half_w: float = PK.size(model).x * 0.5
		var half_l: float = PK.size(model).z * 0.5
		for p in C.pieces(model, {"stone": 999}):
			seen[str(p.at)] = true
			ok(absf(p.at.x) < half_w - 0.3 and absf(p.at.z) < half_l - 0.5 and p.at.y >= (-0.16 if SailGozzo.has(model) else 0.0), "%s: the place %s is inside the hull" % [model, str(p.at)])   # T4: the new gozzo's floor lies under the waterline (tests/sail_gozzo_test.gd holds each piece against the hull itself)
		ok(seen.size() == n, "%s: no two pieces share a place" % model)
		ok(C.signature(model, {"stone": 3}) != C.signature(model, {"wood": 3}) and C.signature(model, {"stone": 3}) == C.signature(model, {"stone": 3}), "%s: the signature follows the load" % model)
	for g in C.cfg.goods:
		ok(PK.pieces.has(str(C.cfg.goods[g].prop)), "the prop for %s exists" % g)
		if C.cfg.goods[g].has("variant"):
			ok(str(C.cfg.goods[g].variant) in PK.variants(str(C.cfg.goods[g].prop)), "and its variant %s" % str(C.cfg.goods[g].variant))
	ok(PK.pieces.has(str(C.cfg.default.prop)), "the default prop exists")
	ok(C.pieces("gozzo_vela", {"amber": 2})[0].prop == str(C.cfg.default.prop), "an unknown good shows as the default crate")
	print("Cargo tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
