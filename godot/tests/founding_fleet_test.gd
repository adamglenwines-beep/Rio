extends SceneTree
## UI6: a new town founded with several boats, any mix (scripts/voyages.gd: share_out, more_of, mixes, waits). Run from the repo root:
##   godot --headless --path godot -s tests/founding_fleet_test.gd

var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func _init() -> void:
	Voyages.ready()
	RealCarry.ready()
	RealCarry.on = true                                        # (stone takes 2, as in play)
	var B: Dictionary = Voyages.cfg.boats
	B.gozzo.hold = 24
	B.tartana.hold = 72
	B.leudo.hold = 144
	var three := {"gozzo": 12, "tartana": 6, "leudo": 0}
	# the approved pictures: 12 stone, 50 coin, 3 families, 12 family-days of food, 8 wood = 36 spaces: 3 gozzi (seats) or 1 tartana
	var take := {"stone": 12, "coin": 50, "food": 12, "wood": 8}
	ok(Voyages.units(take) == 36, "36 spaces (%d)" % Voyages.units(take))
	ok(Voyages.more_of("gozzo", {}, take, 3) == 3 and Voyages.more_of("tartana", {}, take, 3) == 1, "3 gozzi or 1 tartana")
	ok(Voyages.more_of("gozzo", {"gozzo": 1}, take, 3) == 2, "with one gozzo, 2 are short")
	var M := Voyages.mixes(take, 3, three)
	ok(M.size() == 2 and M[0].get("tartana", 0) == 1 and M[0].get("gozzo", 0) == 0 and M[1].gozzo == 3, "the mixes: %s" % [M])
	# the other one: 4 families, 24 food, 14 wood: 4 gozzi, or 1 tartana + 1 gozzo
	var more := {"stone": 12, "coin": 50, "food": 24, "wood": 14}
	M = Voyages.mixes(more, 4, three)
	ok(Voyages.units(more) == 46 and M.any(func(m): return m.tartana == 1 and m.get("gozzo", 0) == 1) and M.any(func(m): return m.tartana == 0 and m.gozzo == 4), "46 spaces: %s" % [M])
	# what fits in one gozzo: stone and coin first, then a family; no space is left for food
	var S := Voyages.share_out({"gozzo": 1}, take, 3)
	ok(S.aboard.stone == 12 and S.aboard.coin == 50 and S.aboard.settlers == 1 and S.aboard.food == 0 and S.left.settlers == 2 and S.left.wood == 8, "one gozzo: %s" % [S])
	# nothing is lost and no boat has too much, whatever the mix
	var r := RandomNumberGenerator.new()
	r.seed = 6
	for i in 400:
		var t := {"stone": r.randi_range(0, 60), "coin": r.randi_range(0, 90), "food": r.randi_range(0, 60), "wood": r.randi_range(0, 60)}
		var fam := r.randi_range(0, 9)
		var boats := {"gozzo": r.randi_range(0, 4), "tartana": r.randi_range(0, 2), "leudo": r.randi_range(0, 1)}
		S = Voyages.share_out(boats, t, fam)
		var sum := {"settlers": 0}
		for p in S.parts:
			ok(Voyages.units(p.cargo) <= int(B[p.boat].hold) and p.settlers <= int(B[p.boat].seats), "a boat with too much: %s" % [p])
			sum.settlers += p.settlers
			for g in p.cargo:
				sum[g] = int(sum.get(g, 0)) + int(p.cargo[g])
		t["settlers"] = fam
		for g in t:
			ok(int(sum.get(g, 0)) == S.aboard[g] and S.aboard[g] + S.left[g] == t[g], "%s of %s: %s" % [g, t, S])
		t.erase("settlers")
		for m in Voyages.mixes(t, fam, {"gozzo": 12, "tartana": 6, "leudo": 3}):
			ok(Voyages.fits(m, t, fam), "a mix that is too small: %s for %s and %d" % [m, t, fam])
	# none leaves before all are loaded; the second a little after the first
	Voyages.list = [{"id": 1, "fleet": 1, "gone": 0.0, "secs": 100.0}, {"id": 2, "fleet": 1, "gone": -5.0, "secs": 100.0, "loading": {"stone": 4}}, {"id": 3, "gone": 0.0, "secs": 100.0}]
	Voyages.go(10.0)
	ok(Voyages.list[0].gone == 0.0 and Voyages.list[1].gone == -5.0 and Voyages.list[2].gone == 10.0, "the fleet waits for its last load, another boat does not")
	Voyages.list[1].erase("loading")
	Voyages.go(100.0)
	ok(Voyages.landed().map(func(v): return v.id) == [1, 3] and Voyages.list.size() == 1, "the first is there, the second still on its way")
	print("Founding fleet: %d checks, %s" % [checks, "all passed" if failed == 0 else "%d FAILED" % failed])
	quit(1 if failed > 0 else 0)
