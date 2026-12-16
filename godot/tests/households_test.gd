extends SceneTree
## Tests for the household rules (scripts/households.gd). Run from the repo root:
##   godot --headless --path godot -s tests/households_test.gd
## Each test sets up a small town as plain data and checks what the rules make of it.

const H := preload("res://scripts/households.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## A straight lane from x0 to x1 at z, a point every metre; rise = metres climbed per metre along.
func lane(x0: float, x1: float, z := 0.0, rise := 0.0, y0 := 0.0) -> Dictionary:
	var pts := []
	var ys := []
	var n := int(absf(x1 - x0))
	for i in n + 1:
		pts.append(Vector2(lerpf(x0, x1, float(i) / n), z))
		ys.append(y0 + rise * i)
	return {"pts": pts, "ys": ys}


func house(id: String, x: float, z := 4.0, y := 0.0, floors := 1) -> Dictionary:
	return {"id": id, "at": Vector2(x, z), "y": y, "home_floors": floors}


func svc(kind: String, x: float, z := -3.0, y := 0.0) -> Dictionary:
	return {"kind": kind, "at": Vector2(x, z), "y": y}


func fam(list: Array, id: String, floor := 0) -> Dictionary:
	for f in list:
		if f.house == id and f.floor == floor:
			return f
	return {}


func _init() -> void:
	H.ready()
	var water_reach := float(H.cfg.needs.water.reach)

	# 1. in reach and out of reach along a flat lane
	var hh = H.new()
	var town := {"lanes": [lane(0, 400)], "houses": [house("near", 20), house("far", 380)], "services": [svc("fountain", 10)]}
	var r: Array = hh.evaluate(town)
	ok(fam(r, "near").needs.water.met, "a house 10 m along from the fountain has water")
	ok(not fam(r, "far").needs.water.met, "a house 370 m along does not")
	ok(fam(r, "near").needs.water.effort < 40.0, "near effort is small: %s" % fam(r, "near").needs.water.effort)

	# 2. climbing counts: the same metres, one of them uphill
	hh = H.new()
	var flat := lane(0, 60)
	var steep := lane(0, 60, 40.0, 0.3)                       # 18 m of climb over 60 m
	town = {"lanes": [flat, steep],
		"houses": [house("level", 60, 4.0), house("up", 60, 44.0, 18.0)],
		"services": [svc("fountain", 0, -3.0), svc("fountain", 0, 37.0)]}
	r = hh.evaluate(town)
	ok(fam(r, "level").needs.water.met, "60 m on the level is in reach")
	ok(not fam(r, "up").needs.water.met, "60 m with 18 m of climb is not: effort %s against %s" % [fam(r, "up").needs.water.effort, water_reach])
	ok(fam(r, "up").needs.water.effort > fam(r, "level").needs.water.effort + 100.0, "the climb costs much more than the walk")

	# 3. reach follows the lanes, not a straight line
	hh = H.new()
	var a := lane(0, 30, 0.0)
	var b := lane(0, 30, 12.0)                                # 12 m away, never joined
	town = {"lanes": [a, b], "houses": [house("other_lane", 15, 15.0)], "services": [svc("fountain", 15, -3.0)]}
	r = hh.evaluate(town)
	# R3 (v1.175): a door hooks on to every lane network within max_off_lane, so the other lane 15 m from the
	# door is walked to over open ground (at the off-lane rate) and the fountain on it is reached
	ok(fam(r, "other_lane").needs.water.met and float(fam(r, "other_lane").needs.water.effort) >= 15.0 * float(H.cfg.effort.off_lane), "a fountain on a lane that does not join yours is reached over open ground when that lane is within max_off_lane (effort %s)" % str(fam(r, "other_lane").needs.water.effort))
	var hhf = H.new()
	var far_b := lane(0, 30, 40.0)                            # 40 m away: further than max_off_lane
	var townf := {"lanes": [a, far_b], "houses": [house("far_lane", 15, 43.0)], "services": [svc("fountain", 15, -3.0)]}
	var rf: Array = hhf.evaluate(townf)
	ok(not fam(rf, "far_lane").needs.water.met, "a fountain on a lane that does not join yours and is further than max_off_lane is out of reach")
	H.open_piazzas = true
	# 3b. issue 20: the same fountain as a piazza's well (edge_r): a door at the piazza's edge walks straight across
	var hh3 = H.new()
	var pw := svc("well", 15, 6.0, 0.5)
	pw["edge_r"] = 7.0
	var town3 := {"lanes": [a, b], "houses": [house("edge", 15, 15.0, 1.0), house("beyond", 29, 40.0, 1.0)], "services": [pw]}
	var r3: Array = hh3.evaluate(town3)
	ok(fam(r3, "edge").needs.water.met, "a door 9 m from a well with a 7 m piazza reaches it across the piazza: effort %s" % fam(r3, "edge").needs.water.effort)
	ok(fam(r3, "edge").needs.water.effort < 20.0, "and the walk is short")
	ok(not fam(r3, "beyond").needs.water.met or fam(r3, "beyond").needs.water.effort > 30.0, "a house well beyond the edge still goes by the lanes")
	var link := {"pts": [], "ys": []}
	for i in 13:
		link.pts.append(Vector2(30.0, i))
		link.ys.append(0.0)
	town.lanes.append(link)
	r = hh.evaluate(town)
	ok(fam(r, "other_lane").needs.water.met, "join the two lanes and it is in reach")

	# 4. one family per home floor
	hh = H.new()
	town = {"lanes": [lane(0, 50)], "houses": [house("tall", 10, 4.0, 0.0, 3), house("small", 30)], "services": []}
	r = hh.evaluate(town)
	ok(r.size() == 4, "three floors and one floor make four families, got %d" % r.size())

	# 5. wealth is the share of needs met, and the bands
	hh = H.new()
	town = {"lanes": [lane(0, 50)], "houses": [house("h", 10)], "services": []}
	r = hh.evaluate(town)
	ok(fam(r, "h").wealth == 0.0 and fam(r, "h").band == "poor", "nothing in reach: 0%, poor")
	town.services = [svc("fountain", 12)]
	r = hh.evaluate(town)
	ok(is_equal_approx(fam(r, "h").wealth, 0.25) and fam(r, "h").band == "poor", "one need of four: 25%, poor")
	town.services.append(svc("shrine", 14))
	r = hh.evaluate(town)
	ok(is_equal_approx(fam(r, "h").wealth, 0.5) and fam(r, "h").band == "getting_by", "two of four: 50%, getting by")
	town.services.append(svc("wood_store", 16))
	r = hh.evaluate(town)
	ok(is_equal_approx(fam(r, "h").wealth, 0.75) and fam(r, "h").band == "getting_by", "three of four: 75%, getting by")
	ok(H.band_of(0.29) == "poor" and H.band_of(0.30) == "getting_by", "the poor band ends at 30%")
	ok(H.band_of(0.79) == "getting_by" and H.band_of(0.80) == "prosperous", "prosperous starts at 80%")
	var LK: Dictionary = H.cfg.shows.look                    # M5: what each band looks like
	ok(str(LK[H.band_of(0.1)]) == "poor" and str(LK[H.band_of(0.5)]) == "middle" and str(LK[H.band_of(0.9)]) == "rich" and H.cfg.shows.has("wealth_on"), "a house under 30% is drawn poor, 30 to 79% middle, 80% and over rich, and the look has a switch")

	# 6. every need met: the family moves up a level, and is judged by the new level's needs
	ok(fam(r, "h").level == 1, "still level 1 with three needs met")
	town.services.append(svc("market_stall", 18))
	r = hh.evaluate(town)
	ok(fam(r, "h").wealth == 1.0 and fam(r, "h").level == 1, "looking changes nothing: 100% at level 1")
	r = hh.step(town)
	ok(fam(r, "h").level == 2, "a turn at 100% moves the family up to level 2")
	ok(fam(r, "h").of == 6 and fam(r, "h").met == 3, "level 2 has six needs (G7, S5); a second kind of food, the chapel and plain cloth are missing: %d of %d" % [fam(r, "h").met, fam(r, "h").of])
	ok(fam(r, "h").band == "getting_by", "3 of 5 is 60%: getting by")
	r = hh.step(town)
	ok(fam(r, "h").level == 2, "there is no level 3 yet: stays at 2")

	# 7. households never drop a level; they just get poorer
	town.services = []
	r = hh.step(town)
	ok(fam(r, "h").level == 2 and fam(r, "h").wealth == 0.0 and fam(r, "h").band == "poor", "services gone: still level 2, now poor")

	# 8. a house cut off from every lane has nothing in reach
	hh = H.new()
	town = {"lanes": [lane(0, 50)], "houses": [house("lost", 10, 90.0)], "services": [svc("fountain", 10)]}
	r = hh.evaluate(town)
	ok(not fam(r, "lost").needs.water.met and is_inf(fam(r, "lost").needs.water.effort), "a house far from any lane is cut off")

	# 9. a closed lane can be walked round either way
	hh = H.new()
	var ring := {"pts": [], "ys": [], "closed": true}
	for i in 100:
		var t := TAU * i / 100.0
		ring.pts.append(Vector2(cos(t), sin(t)) * 60.0)
		ring.ys.append(0.0)
	town = {"lanes": [ring], "houses": [{"id": "ring", "at": Vector2(60, -30), "y": 0.0, "home_floors": 1}],
		"services": [{"kind": "fountain", "at": Vector2(60, 30), "y": 0.0}]}
	r = hh.evaluate(town)
	ok(fam(r, "ring").needs.water.met, "the short way round a loop counts: effort %s" % fam(r, "ring").needs.water.effort)

	# 11. placing: a fountain needs a spring unless the setting says anywhere; things keep apart
	var sp := [Vector2(10, 10), Vector2(80, 0)]
	var pc: Dictionary = H.place_check("fountain", Vector2(40, 40), sp, [], false)
	ok(not pc.ok, "a fountain far from every spring is refused")
	pc = H.place_check("fountain", Vector2(13, 12), sp, [], false)
	ok(pc.ok and pc.at == Vector2(10, 10), "a click near a spring puts the fountain on it")
	var placed := [{"kind": "fountain", "at": Vector2(10, 10), "y": 0.0}]
	ok(not H.place_check("fountain", Vector2(11, 10), sp, placed, false).ok, "a spring takes one fountain")
	ok(H.place_check("fountain", Vector2(40, 40), sp, placed, true).ok, "with 'anywhere' on, a fountain can go off the springs")
	ok(not H.place_check("shrine", Vector2(11, 11), sp, placed, false).ok, "a shrine on top of the fountain is refused")
	ok(H.place_check("shrine", Vector2(16, 10), sp, placed, false).ok, "a shrine a few metres off is fine, and needs no spring")

	# 12. the town in a few numbers, and what G3 hangs on them (each family its own level: the rule before the ladder)
	H.cfg.ladder.on = false
	hh = H.new()
	town = {"lanes": [lane(0, 400)], "houses": [house("a", 10, 4.0, 0.0, 2), house("b", 390)],
		"services": [svc("fountain", 12), svc("shrine", 14), svc("wood_store", 16), svc("market_stall", 18)]}
	r = hh.step(town)
	var sm: Dictionary = H.summary(r)
	ok(sm.families == 3 and sm.houses == 2, "summary counts three families in two houses")
	ok(sm.house_level["a"] == 2 and sm.house_level["b"] == 1, "house a's families moved up, house b's did not")
	ok(is_equal_approx(sm.house_wealth["a"], 0.5) and sm.house_wealth["b"] == 0.0, "house wealth is the average of its families")
	ok(sm.bands.getting_by == 2 and sm.bands.poor == 1, "two families getting by (level 2 wants more), one poor")
	H.cfg.ladder.on = true
	ok(H.family_floors(1) == 1 and H.family_floors(2) == 2, "one family floor at level 1, two at level 2")
	ok(H.family_arrives(2, 0.0), "the first few families come whatever the town is like")
	ok(not H.family_arrives(50, 0.2) and H.family_arrives(50, 0.6), "later ones come only when needs are being met")
	# growth with a cap: a tall plot holds one family until its household is level 2
	var G = load("res://scripts/growth.gd")
	G.families = 3
	var plan := [{"kind": "strip", "seed": 1, "m": Vector2(0, 0), "floors": 4, "key": "p0"}]
	var grown: Dictionary = G.apply(plan, Vector2.ZERO, func(_h): return 1)
	ok(grown.houses.size() == 1 and grown.houses[0].families == 1 and grown.houses[0].floors == 2, "capped at one family: ground floor and one floor")
	grown = G.apply(plan, Vector2.ZERO, func(_h): return 2)
	ok(grown.houses[0].families == 2 and grown.houses[0].floors == 3, "at level 2 the house takes a second family floor")
	grown = G.apply(plan, Vector2.ZERO)
	ok(grown.houses[0].families == 3, "with no cap the plot fills as before")

	# 10. the report has a line per family and a total
	var text: String = H.report(r)
	ok(text.count("\n") == r.size(), "report: one line per family and one of totals")

	# G5: the church ladder: shrine for level 1, chapel for level 2, church for level 3
	var NN: Dictionary = H.cfg.needs
	ok((NN.faith.from as Array).has("shrine") and not (NN.chapel.from as Array).has("shrine") and not (NN.church.from as Array).has("shrine"), "a shrine serves level 1 only")
	ok((NN.faith.from as Array).has("chapel") and (NN.chapel.from as Array).has("chapel") and not (NN.church.from as Array).has("chapel"), "a chapel serves levels 1 and 2")
	var all_three := true
	for ck in ["church_rustic", "church"]:
		all_three = all_three and (NN.faith.from as Array).has(ck) and (NN.chapel.from as Array).has(ck) and (NN.church.from as Array).has(ck)
	ok(all_three, "a church serves every level")
	ok((H.cfg.levels["1"].needs as Array).has("faith") and (H.cfg.levels["2"].needs as Array).has("chapel") and (H.cfg.levels["3"].needs as Array).has("church"), "each level asks for its own step")
	var ladder_lane := {"pts": [], "ys": []}
	for i in 61:
		ladder_lane.pts.append(Vector2(float(i), 0.0))
		ladder_lane.ys.append(0.0)
	for step in [["shrine", 1, "faith", true], ["shrine", 2, "chapel", false], ["chapel", 2, "chapel", true], ["chapel", 3, "church", false], ["church_rustic", 3, "church", true], ["church", 3, "church", true], ["church", 1, "faith", true]]:
		var hl = H.new()
		hl.levels["x/0"] = int(step[1])
		var ev3: Array = hl.evaluate({"lanes": [ladder_lane], "houses": [{"id": "x", "at": Vector2(20, 4), "y": 0.0, "home_floors": 1, "function": "home"}], "services": [{"kind": step[0], "at": Vector2(30, -3), "y": 0.0}]})
		ok(bool(ev3[0].needs[step[2]].met) == bool(step[3]), "a %s %s a level-%d family's faith" % [str(step[0]).replace("_", " "), "meets" if step[3] else "does not meet", int(step[1])])
	# G7: levels 2 and 3, kinds of food, and paying for the bigger home
	ok(H.cfg.levels["1"].needs == ["water", "food", "fuel", "faith"], "level 1: water, food, fuel, a shrine")
	ok(H.cfg.levels["2"].needs == ["water", "food", "food2", "fuel", "chapel", "cloth"], "level 2: water, two foods, fuel, a chapel and (S5) plain cloth")
	ok(H.cfg.levels["3"].needs == ["water", "food", "food2", "food3", "fuel", "church", "cloth", "clothing", "osteria"], "level 3 (S5): a third food, cloth and clothing, a church, the osteria; no pottery")
	ok(int(H.upgrade_cost(3).get("tiles", 0)) > 0 and not H.upgrade_cost(2).has("tiles"), "moving up to level 3 takes roof tiles (S5)")
	H.set_needs_new(false)
	ok(not (H.cfg.levels["2"].needs as Array).has("cloth") and (H.cfg.levels["3"].needs as Array).has("pottery") and not H.upgrade_cost(3).has("tiles"), "switched off, the needs are as they were before v1.118")
	H.set_needs_new(true)
	ok((H.cfg.levels["2"].needs as Array).has("cloth") and H.needs_new(), "and switched on again they are the new ones")
	ok(not H.upgrade_cost(2).is_empty() and int(H.upgrade_cost(3).stone) > int(H.upgrade_cost(2).stone) and H.upgrade_cost(1).is_empty(), "moving up costs materials, more for level 3")
	var hu = H.new()
	var tu := {"lanes": [ladder_lane], "houses": [{"id": "x", "at": Vector2(20, 4), "y": 0.0, "home_floors": 1, "function": "home"}],
		"services": [{"kind": "fountain", "at": Vector2(22, -3), "y": 0.0}, {"kind": "church", "at": Vector2(30, -3), "y": 0.0}, {"kind": "wood_store", "at": Vector2(26, -3), "y": 0.0}],
		"supply": {"food": {"x/0": "fish"}}}
	var asked := []
	hu.pay_upgrade = func(f: Dictionary, lv: int) -> bool:
		asked.append(lv)
		return false
	var ru: Array = hu.step(tu)
	ok(ru[0].level == 1 and asked == [2], "with every need met the town is asked to pay for level 2; if it cannot, the family waits")
	hu.pay_upgrade = func(_f: Dictionary, _lv: int) -> bool: return true
	ru = hu.step(tu)
	ok(ru[0].level == 2 and not bool(ru[0].needs.food2.met), "paid for, it moves up; at level 2 one kind of food is not enough")
	tu.supply["food2"] = {"x/0": "2 kinds of food"}
	ru = hu.step(tu)
	ok(ru[0].level == 2 and not bool(ru[0].needs.cloth.met), "two kinds of food are not enough for level 3 now: it also wants plain cloth (S5)")
	tu.supply["cloth"] = {"x/0": "the cloth stall"}
	ru = hu.step(tu)
	ok(ru[0].level == 3, "with two kinds of food and cloth (and the church standing in for a chapel) it moves up again")
	ok(ru[0].of == 9 and ru[0].met == 6, "level 3 asks for nine things; a third food, clothing and the osteria are missing (%d of %d)" % [ru[0].met, ru[0].of])
	H.cfg["levels_most"] = 3                                 # H1: first with levels 4 and 5 switched off
	tu.supply["food3"] = {"x/0": "3 kinds"}
	tu.supply["clothing"] = {"x/0": "the clothing stall"}
	tu.supply["osteria"] = {"x/0": "the osteria"}
	ru = hu.step(tu)
	# H1: levels 4 and 5
	var ru3: Array = hu.evaluate(tu)
	ok(ru3[0].level == 3 and ru3[0].wealth == 1.0 and H.family_floors(3) > H.family_floors(2) and H.top_level() == 3, "all nine met at level 3; with levels 4 and 5 switched off that is the top")
	ru = hu.step(tu)
	ok(ru[0].level == 3, "and the family stays at level 3")
	H.cfg["levels_most"] = 99
	ok(H.top_level() == 5 and H.family_floors(4) == 4 and H.family_floors(5) == 5, "five house levels; a level N house holds N families")
	ok(int(H.upgrade_cost(4).tiles) > int(H.upgrade_cost(3).tiles) and int(H.upgrade_cost(5).tiles) > int(H.upgrade_cost(4).tiles) and int(H.upgrade_cost(5).stone) > int(H.upgrade_cost(4).stone), "upgrade costs rise with each level")
	ru = hu.step(tu)
	ok(ru[0].level == 4, "with levels 4 and 5 on, the family moves up to level 4")
	var n4: Dictionary = ru[0].needs
	ok(ru[0].of == 13 and n4.has("oil") and n4.has("pottery") and n4.has("delicacy") and n4.has("piazza"), "level 4 asks for level 3's nine and olive oil, pottery, a delicacy and a piazza with a fountain (%d)" % int(ru[0].of))
	ok(bool(n4.piazza.met), "with no town levels in the game the fountain in reach is piazza enough")
	tu["town_levels"] = {0: 2}
	ok(not bool(hu.evaluate(tu)[0].needs.piazza.met), "in a town at level 2 the well is not yet a fountain on a piazza: not met")
	tu["town_levels"] = {0: int(H.cfg.needs.piazza.town_level)}
	ok(bool(hu.evaluate(tu)[0].needs.piazza.met), "at town level %d it is" % int(H.cfg.needs.piazza.town_level))
	var dl: Dictionary = H.delicacy({"fish": {"x/0": "the fish stall"}, "salted_fish": {"y/0": "the stall"}, "shellfish": {"z/0": "the stall", "y/0": "the stall"}})
	ok(dl.size() == 2 and dl.has("y/0") and dl.has("z/0") and not dl.has("x/0"), "a delicacy is shellfish or salted fish; plain fish is not one")
	tu.supply["delicacy"] = {}
	ok(not bool(hu.evaluate(tu)[0].needs.delicacy.met), "no delicacy today: not met")
	tu.supply["delicacy"] = {"x/0": "shellfish"}
	tu.supply["oil"] = {"x/0": "the oil stall"}
	tu.supply["pottery"] = {"x/0": "the pottery stall"}
	ru = hu.step(tu)
	ok(ru[0].level == 5 and asked.back() != 5, "every level 4 need met: the family moves up to level 5")
	ok(ru[0].of == 14 and not bool(ru[0].needs.luxury.met), "level 5 asks for one thing more, an imported luxury, and it is missing (%d of %d)" % [ru[0].met, ru[0].of])
	tu.supply["luxury"] = {"x/0": "the luxury stall"}
	ru = hu.step(tu)
	ok(ru[0].level == 5 and ru[0].wealth == 1.0, "with the luxury all fourteen are met at level 5: the top")
	# issue 10: the reasons a house card gives for a NO
	ok(H.why_not("water", {"met": true}, {}) == "", "a met need gives no reason")
	ok(H.why_not("water", {"met": false, "effort": INF, "reach": 140}, {"name": "well", "exists": false}).contains("no well"), "no well at all")
	ok(H.why_not("water", {"met": false, "effort": INF, "reach": 140}, {"name": "well", "exists": true}).contains("no lane"), "a well but no lane to it")
	var wc: String = H.why_not("water", {"met": false, "effort": 180, "reach": 140}, {"name": "well", "exists": true, "straight": 40.0})
	ok(wc.contains("180 effort") and wc.contains("limit 140") and wc.contains("climbing"), "180 effort for a well 40 m away: climbing: " + wc)
	ok(H.why_not("water", {"met": false, "effort": 150, "reach": 140}, {"name": "well", "exists": true, "straight": 120.0}).contains("too far"), "150 effort for 120 m: too far")
	ok(H.why_not("food", {"met": false, "effort": 50, "reach": 220}, {"name": "fish stall", "exists": true, "straight": 30.0, "supplied": true, "staffed": true, "left": 0}).contains("sold out"), "in reach but sold out")
	ok(H.why_not("food", {"met": false, "effort": 50, "reach": 220}, {"name": "fish stall", "exists": true, "straight": 30.0, "supplied": true, "staffed": false}).contains("no seller"), "in reach but no seller")
	# overnight 1: the ladder. One house, upgraded from 1 to 3: families 3, 2, 1, one payment a step
	ok(H.ladder(), "the ladder rule is on")
	var hl = H.new()
	var full := {}
	for need in ["food", "food2", "cloth", "food3", "clothing", "osteria"]:
		full[need] = {"x/0": "yes", "x/1": "yes", "x/2": "yes"}
	var tl := {"lanes": [ladder_lane], "houses": [{"id": "x", "at": Vector2(20, 4), "y": 0.0, "home_floors": 1, "function": "home"}],
		"services": [{"kind": "fountain", "at": Vector2(22, -3), "y": 0.0}, {"kind": "church", "at": Vector2(30, -3), "y": 0.0}, {"kind": "wood_store", "at": Vector2(26, -3), "y": 0.0}],
		"supply": full}
	var pays := []
	hl.pay_upgrade = func(_f: Dictionary, lv: int) -> bool:
		pays.append(lv)
		return true
	var rl: Array = hl.step(tl)
	ok(int(hl.house_levels.x) == 2 and pays == [2], "level 1 to 2: paid once: %s" % str(pays))
	tl.houses[0].home_floors = 2                                 # a newcomer moves into the new floor
	rl = hl.evaluate(tl)
	ok(rl.map(func(f): return int(f.level)) == [2, 1], "a level 2 house holds families at 2 and 1: %s" % str(rl.map(func(f): return int(f.level))))
	rl = hl.step(tl)
	tl.houses[0].home_floors = 3
	rl = hl.evaluate(tl)
	ok(int(hl.house_levels.x) == 3 and pays == [2, 3], "level 2 to 3: paid once more, not once per family: %s" % str(pays))
	ok(rl.map(func(f): return int(f.level)) == [3, 2, 1], "a level 3 house holds 3, 2, 1: %s" % str(rl.map(func(f): return int(f.level))))
	(tl.supply.food2 as Dictionary).erase("x/1")                 # the level 2 family (floor 1) goes without a second food
	pays.clear()
	hl.step(tl)
	ok(pays.is_empty() and int(hl.house_levels.x) == 3, "one rung short: the house is not ready, nobody pays")
	tl.supply.food2["x/1"] = "yes"
	tl.houses[0].home_floors = 2                                 # a family leaves
	var before: Array = hl.evaluate(tl).map(func(f): return int(f.level))
	tl.houses[0].home_floors = 3                                 # and a newcomer takes the empty rung
	var after: Array = hl.evaluate(tl).map(func(f): return int(f.level))
	ok(before == [3, 2] and after == [3, 2, 1] and int(hl.house_levels.x) == 3, "a family that leaves is replaced on its rung; the house keeps its level")
	var old = H.new()                                            # an old save: per-family levels, no house level
	old.levels = {"y/0": 1, "y/1": 3}
	ok(old.house_level_of("y") == 3, "an old save's house takes its highest family's level")
	# F1 (speed plan): step() works the families out once when nobody moves up; the answer is what evaluate() gives
	tl.supply.food2.erase("x/1")
	var e1: Array = hl.evaluate(tl)
	var s1: Array = hl.step(tl)
	ok(str(e1) == str(s1), "nobody moves up: step() gives exactly what evaluate() gives (%d families)" % s1.size())
	tl.supply.food2["x/1"] = "yes"
	var s2: Array = hl.step(tl)
	var e2: Array = hl.evaluate(tl)
	ok(str(s2) == str(e2), "after a turn with every rung met: step() gives what evaluate() then gives")
	print("Household tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
