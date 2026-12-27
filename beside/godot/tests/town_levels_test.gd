extends SceneTree
## Tests for town levels, development points and perks (scripts/towns.gd, G8). Run from the repo root:
##   godot --headless --path godot -s tests/town_levels_test.gd

const T := preload("res://scripts/towns.gd")
const C := preload("res://scripts/coin.gd")
const R := preload("res://scripts/trades.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	T.ready()
	C.ready()
	var L: Array = T.cfg.town_levels.levels
	T.cfg.piazza.counts = false                               # L2: the older checks run with piazza size switched off
	ok(L.size() == 6 and (T.cfg.levels as Array).size() == 5, "six town levels (H1); the well has five looks")
	ok(T.level_name(1) == "Landing" and T.level_name(5) == "Borgo", "from Landing to Borgo")
	# the ladder
	var shrine := {"shrine": true}
	ok(T.level_for({"families": 0}, {}) == 1, "a new town is a Landing")
	ok(T.level_for({"families": int(L[1].families)}, {}) == 1, "enough families but no shrine: still a Landing")
	ok(T.level_for({"families": int(L[1].families) - 1}, shrine) == 1, "a shrine but too few families: still a Landing")
	ok(T.level_for({"families": int(L[1].families)}, shrine) == 2, "families and a shrine make a Hamlet")
	var chapel := {"shrine": true, "chapel": true}
	ok(T.level_for({"families": int(L[2].families), "l2": int(L[2].level2) - 1}, chapel) == 2, "a Village needs families at house level 2")
	ok(T.level_for({"families": int(L[2].families), "l2": int(L[2].level2)}, chapel) == 3, "with them, and a chapel, it is a Village")
	ok(T.level_for({"families": int(L[2].families), "l2": int(L[2].level2)}, {"church": true}) == 3, "a church counts as the chapel and the shrine")
	var all := {"shrine": true, "chapel": true, "church_rustic": true, "dock": true}
	ok(T.level_for({"families": int(L[3].families), "l2": int(L[3].level2), "l3": int(L[3].level3)}, all) == 4, "a Parish")
	ok(T.level_for({"portoro": 9, "families": int(L[4].families), "l2": int(L[4].families), "l3": int(L[4].level3), "l4": int(L[4].level4)}, all) == 5, "a Borgo (H1: it asks for families at house level 4)")
	ok(T.level_for({"families": int(L[4].families), "l2": int(L[4].families), "l3": int(L[4].level3), "l4": int(L[4].level4) - 1}, all) == 4, "without them it stays a Parish")
	# X2: the Borgo's fountain is of Portoro
	var borgo := {"families": int(L[4].families), "l2": int(L[4].families), "l3": int(L[4].level3), "l4": int(L[4].level4)}
	ok(int(L[4].portoro) > 0 and T.level_for(borgo, all) == 4 and T.level_for(borgo.merged({"portoro": int(L[4].portoro) - 1}), all) == 4, "X2: without enough Portoro a town stays a Parish")
	ok(str(T.level_missing(5, borgo.merged({"portoro": 1}), all)).contains("Portoro for the fountain (now 1)"), "and the missing line says how much Portoro it has")
	ok(T.level_for(borgo.merged({"portoro": int(L[4].portoro)}), all) == 5, "with it, a Borgo")
	ok(T.level_portoro(3, 5) == int(L[4].portoro) and T.level_portoro(5, 6) == 0 and T.level_portoro(1, 4) == 0, "the Portoro is used up on reaching the Borgo, and only then")
	Origins.cfg.luxury.on = false
	ok(T.level_for(borgo, all) == 5 and T.level_portoro(3, 5) == 0, "'Portoro for the fountain and church' off: a Borgo as before")
	Origins.cfg.luxury.on = true
	var all6 := all.merged({"trade_post": true})
	ok(T.level_for({"portoro": 9, "families": int(L[5].families), "l2": 100, "l3": 100, "l4": int(L[5].level4), "l5": int(L[5].level5)}, all6) == 6, "a Città: families at house level 4 and 5, and a trade post")
	ok(T.level_for({"portoro": 9, "families": int(L[5].families), "l2": 100, "l3": 100, "l4": int(L[5].level4), "l5": int(L[5].level5) - 1}, all6) == 5, "one level-5 family short: still a Borgo")
	ok(T.level_for({"portoro": 9, "families": 100, "l2": 100, "l3": 100, "l4": 100}, {"dock": true, "church": true}) == 5, "a church and a dock carry a big town all the way")
	ok(T.level_for({"families": 100, "l2": 0, "l3": 0}, all) == 2, "a level cannot be skipped: no level-2 families, no Village")
	var miss: Array = T.level_missing(3, {"families": 6, "l2": 1}, shrine)
	ok(miss.size() == 3, "what is missing is listed: families, level-2 families, a chapel (%s)" % str(miss))
	# points and perks
	T.reset_books()
	var b: Dictionary = T.book(0)
	ok(int(b.level) == 1 and int(b.points) == 0 and (b.perks as Array).is_empty(), "a new book: level 1, no points, no perks")
	ok(T.raise(b, {"families": int(L[1].families)}, shrine) == 1 and int(b.level) == 2 and int(b.points) == 1, "a new level gives one development point")
	ok(T.raise(b, {"families": int(L[1].families)}, shrine) == 0 and int(b.points) == 1, "the same level again gives nothing")
	ok(T.raise(b, {"families": 1}, {}) == 0 and int(b.level) == 2, "a town never drops a level")
	ok(T.raise(b, {"families": int(L[3].families), "l2": int(L[3].level2), "l3": int(L[3].level3)}, all) == 2 and int(b.points) == 3, "two levels at once give two points")
	ok(T.take_perk(b, "no_such") != "", "an unknown perk is refused")
	var stone0 := C.cost_stone("chapel")
	ok(T.take_perk(b, "stonemasons") == "" and int(b.points) == 2, "a perk costs a point")
	ok(T.take_perk(b, "stonemasons") != "" and int(b.points) == 2, "the same perk twice is refused")
	ok(C.cost_stone("chapel") == int(ceil(stone0 * 0.75)) and C.cost_stone("chapel") < stone0, "stonemasons: the chapel's stone %d -> %d" % [stone0, C.cost_stone("chapel")])
	ok(T.yields(0).is_empty(), "no yield perk yet")
	ok(T.take_perk(b, "good_nets") == "" and int(T.yields(0).get("fishing", 0)) == 1 and int(T.yields(0).get("shellfish", 0)) == 1, "good nets: one more family fed by each fishing and shellfish house")
	ok(T.take_perk(b, "seasoned_timber") == "" and int(b.points) == 0, "the last point is spent")
	ok(T.take_perk(b, "word_abroad") != "", "no points, no perk")
	var trimmed: Dictionary = T.trim({"stone": 1, "wood": 2}, 0)
	ok(int(trimmed.wood) == 1 and int(trimmed.stone) == 1, "seasoned timber: a home's wood 2 -> 1")
	ok(int(T.trim({"wood": 0}, 0).wood) == 0, "a cost never goes below nothing")
	ok(is_equal_approx(T.effect("arrival_wait_factor", 0), 1.0) and is_equal_approx(T.effect("town_upkeep_factor", 0), 1.0), "perks not taken change nothing")
	# perks are a town's own
	var id2 := T.open_book(Vector2(0, 0), "First", true)
	var id3 := T.open_book(Vector2(50, 50), "Second", true)
	ok(id3 != id2 and (T.book(id3).perks as Array).is_empty() and T.yields(id3).is_empty(), "a second town starts with no perks of its own")
	T.active = id3
	ok(C.cost_stone("chapel") == stone0, "and pays the full stone")
	T.active = 0
	# upkeep and the yield in a day's work
	T.book(0).points = 1
	var n := 20
	var up0 := C.upkeep_town(n)
	T.book(0).kept = []
	C.rent_day([], 0)
	ok(T.take_perk(T.book(0), "thrifty_council") == "", "thrifty council taken")
	var fams := []
	for i in n:
		fams.append({"band": "poor"})
	C.rent_day(fams, 0)
	ok(int(T.book(0).last_upkeep) == int(floor(up0 * 0.75)), "thrifty council: running %d families costs %d, not %d" % [n, int(T.book(0).last_upkeep), up0])
	var txt := T.level_lines(T.book(0), {"families": 30, "l2": 12, "l3": 6}, all)
	ok(txt.contains("Parish") and txt.contains("Borgo") and txt.contains("Stonemasons"), "the panel names the level, the next one and the perks held")
	# L2: piazza size counts from Village up
	T.cfg.piazza.counts = true
	var base_area: int = T.area_of(float(T.cfg.piazza_radius))
	var vil := {"families": int(L[2].families), "l2": int(L[2].level2)}
	var chapel2 := {"shrine": true, "chapel": true}
	ok(not L[1].has("piazza") and int(L[2].piazza) > 0 and int(L[3].piazza) > int(L[2].piazza) and int(L[4].piazza) > int(L[3].piazza), "the Hamlet asks for no piazza; Village, Parish and Borgo each ask for a bigger one")
	ok(T.level_for(vil, chapel2) == 2, "with piazza size on, a town with no piazza counted stays a Hamlet")
	ok(T.level_for(vil.merged({"piazza_area": base_area, "piazza_front": 0.1}), chapel2) == 2, "a big enough piazza with almost nothing built round it does not count")
	ok(T.level_for(vil.merged({"piazza_area": base_area, "piazza_front": float(T.cfg.piazza.front_share)}), chapel2) == 3, "the first piazza (%d m²) with buildings round enough of its edge makes a Village" % base_area)
	var par := {"families": int(L[3].families), "l2": int(L[3].level2), "l3": int(L[3].level3), "piazza_front": 1.0}
	var all2 := {"shrine": true, "chapel": true, "church_rustic": true, "dock": true}
	ok(base_area < int(L[3].piazza) and T.level_for(par.merged({"piazza_area": base_area}), all2) == 3, "the first piazza is too small for a Parish")
	var n1: Dictionary = T.next_size(float(T.cfg.piazza_radius))
	ok(T.area_of(float(n1.r)) >= int(L[3].piazza) and T.level_for(par.merged({"piazza_area": T.area_of(float(n1.r))}), all2) == 4, "enlarged once (%d m²) it is big enough" % T.area_of(float(n1.r)))
	var miss2: Array = T.level_missing(4, par.merged({"piazza_area": base_area}), all2)
	ok(miss2.size() == 1 and str(miss2[0]).contains("piazza of %d" % int(L[3].piazza)) and str(miss2[0]).contains("now %d" % base_area), "what is missing names the piazza wanted and the one there is: %s" % str(miss2))
	var sizes: Array = T.cfg.piazza.sizes
	ok(T.area_of(float(sizes[-1].r)) >= int(L[4].piazza) and T.next_size(float(sizes[-1].r)).is_empty() and int(sizes[1].stone) > int(sizes[0].stone), "the largest size is enough for a Borgo, there is none beyond it, and each step costs more")
	var lines2 := T.level_lines({"level": 3}, par.merged({"piazza_area": base_area}), all2)
	ok(lines2.contains("Piazza: %d m²" % base_area), "the town panel shows the piazza's size")
	# how much of the edge is built on
	var wat := Vector2(100, 50)
	var rr := float(T.cfg.piazza_radius)
	var round_pts := []
	for k in 40:
		round_pts.append(wat + Vector2(cos(TAU * k / 40.0), sin(TAU * k / 40.0)) * (rr + 4.0))
	ok(is_equal_approx(T.fronted(wat, rr, round_pts), 1.0), "houses all round: the whole edge is fronted")
	ok(is_equal_approx(T.fronted(wat, rr, round_pts.slice(0, 20)), 0.5), "houses round half of it: half")
	ok(T.fronted(wat, rr, [wat + Vector2(rr + float(T.cfg.piazza.front_within) + 5.0, 0)]) == 0.0 and T.fronted(wat, rr, [wat + Vector2(2, 0)]) == 0.0, "a house far off, or a thing in the middle of the piazza, fronts nothing")
	# an enlarged piazza is bigger for every rule
	T.set_radii([{"kind": "fountain", "at": wat, "piazza_r": float(n1.r)}])
	ok(is_equal_approx(T.radius_at(wat), float(n1.r)) and is_equal_approx(T.radius_at(Vector2(0, 0)), rr), "an enlarged well's piazza has its new radius; others keep the usual one")
	ok(T.town_at(wat + Vector2(rr + 1.0, 0), [{"kind": "fountain", "at": wat}]) == 0, "a spot just past the old rim is now on the piazza (a stall may stand there)")
	T.set_radii([])
	ok(T.town_at(wat + Vector2(rr + 1.0, 0), [{"kind": "fountain", "at": wat}]) == -1, "and is not when the piazza has its first size")
	T.cfg.piazza.counts = false
	ok(T.level_for(vil, chapel2) == 3, "switched off, town levels ignore the piazza again")
	T.cfg.piazza.counts = true
	print("Town level tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
