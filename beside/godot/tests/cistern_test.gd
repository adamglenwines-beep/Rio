extends SceneTree
## Plan W2: cisterns (scripts/cisterns.gd; the walking measure is households.gd's own).
##   godot --headless --path . -s tests/cistern_test.gd
const H := preload("res://scripts/households.gd")
const CI := preload("res://scripts/cisterns.gd")
const W := preload("res://scripts/water_line.gd")
var n := 0
var bad := 0

func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)

func lane(x0: float, x1: float) -> Dictionary:
	var pts := []
	var ys := []
	var k := int(absf(x1 - x0))
	for i in k + 1:
		pts.append(Vector2(lerpf(x0, x1, float(i) / k), 0.0))
		ys.append(0.0)
	return {"pts": pts, "ys": ys}

## Everything a level 3 family wants besides water, standing at x (so only the water differs).
func rest(x: float) -> Array:
	var out := []
	for k in ["market_stall", "wood_store", "church", "cloth_stall", "clothing_stall", "osteria", "oil_stall", "pottery_stall"]:
		out.append({"kind": k, "at": Vector2(x, -3), "y": 0.0})
	return out

func _init() -> void:
	H.ready()
	CI.ready()
	var reach := float(H.cfg.needs.water.reach)
	ok(CI.on() and CI.serves() == 8 and CI.level_most() == 2, "the data: cisterns on, one feeds 8 houses, its houses stop at level 2")
	ok(CI.reach() == reach, "a cistern's reach is the well's own (%.0f effort) while the data says 0" % reach)
	ok(not (H.cfg.needs.water.from as Array).has("cistern"), "a cistern is not a well: the water need's own list does not hold it")
	var S: Dictionary = H.cfg.services.cistern
	ok(not bool(S.needs_spring) and bool(S.whole) and S.has("too_steep"), "the building: no spring needed, a whole building, with its own steepest ground")
	# --- the sharing
	var asks := []
	for i in 10:
		asks.append({"id": "a%d" % i, "e": [10.0 + 5.0 * i], "rank": 0})
	var got := CI.share(asks, 1)
	ok(got.from.size() == 8 and not got.from.has("a8") and not got.from.has("a9") and got.full.has("a8") and got.full.has("a9") and got.count == [8], "ten houses round one cistern: the eight nearest are fed, the two furthest are told it is full")
	asks = [{"id": "p", "e": [5.0], "rank": 1}]
	for i in 8:
		asks.append({"id": "h%d" % i, "e": [100.0 + i], "rank": 0})
	got = CI.share(asks, 1)
	ok(not got.from.has("p") and got.full.has("p") and got.from.size() == 8, "houses that stand come before a suggested plot, even a nearer one")
	asks = [{"id": "h", "e": [50.0, 20.0], "rank": 0}, {"id": "far", "e": [reach + 1.0, INF], "rank": 0}]
	got = CI.share(asks, 2)
	ok(int(got.from.h) == 1 and not got.from.has("far") and not got.full.has("far"), "a house draws from the nearer of two cisterns; one beyond the reach of both gets nothing and is not told 'full'")
	asks = []
	for i in 8:
		asks.append({"id": "n%d" % i, "e": [10.0 + i, 60.0], "rank": 0})
	asks.append({"id": "ninth", "e": [30.0, 70.0], "rank": 0})
	got = CI.share(asks, 2)
	ok(int(got.from.ninth) == 1 and got.count == [8, 1], "the ninth house goes to a second cistern when one is in reach")
	asks = []
	for i in 20:
		asks.append({"id": "m%d" % i, "e": [10.0 + i], "rank": 2})
	got = CI.share(asks, 1)
	ok(got.from.size() == 20 and got.count == [0], "spots that only ask (the lane marking) take no place: all in reach of a cistern with room are in")
	# --- along a lane: a well at 0, a cistern at 400
	var hh = H.new()
	var houses := [{"id": "well", "at": Vector2(50, 2), "y": 0.0, "home_floors": 1}]
	for i in 9:
		houses.append({"id": "c%d" % i, "at": Vector2(360.0 + 10.0 * i, 2), "y": 0.0, "home_floors": 1})
	houses.append({"id": "far", "at": Vector2(590, 2), "y": 0.0, "home_floors": 1})
	var svs := [{"kind": "fountain", "at": Vector2(0, -2), "y": 0.0}, {"kind": "cistern", "at": Vector2(400, -3), "y": 0.0}]
	svs.append_array(rest(40.0))
	svs.append_array(rest(400.0))
	var town := {"lanes": [lane(0, 600)], "houses": houses, "services": svs}
	var eff: Dictionary = hh.house_efforts(town, ["water"]).water
	var fed := 0
	var full := []
	for i in 9:
		if str(hh.water_from.get("c%d" % i, {}).get("by", "")) == "cistern":
			fed += 1
			ok(float(eff["c%d" % i]) <= reach, "house c%d is fed: its water effort is the walk to the cistern (%.0f)" % [i, float(eff["c%d" % i])])
		else:
			full.append("c%d" % i)
	ok(fed == 8 and full.size() == 1 and (full[0] == "c0" or full[0] == "c8"), "nine houses by one cistern: eight are fed and the ninth, the furthest (%s), is not" % str(full))
	ok(str(hh.water_from[full[0]].by) == "full" and float(eff[full[0]]) > reach, "the ninth has no water (its effort is still the well's, %.0f)" % float(eff[full[0]]))
	ok(str(hh.water_from.well.by) == "well" and float(eff.well) <= reach, "the house by the well is a well house")
	ok(not hh.water_from.has("far") and float(eff.far) > reach, "a house beyond the cistern's reach has no water and no cistern")
	ok((hh.cistern_fed[str(Vector2(400, -3))] as Array).size() == 8, "the cistern knows its eight houses")
	var fams: Array = hh.evaluate(town)
	var ninth: Dictionary = fams.filter(func(f): return f.house == full[0])[0]
	ok(H.why_not("water", ninth.needs.water, {"name": "well", "exists": true, "straight": 400.0}) == "this cistern is full", "the ninth house's card says 'this cistern is full'")
	var one: Dictionary = fams.filter(func(f): return f.house == "c4")[0]
	ok(bool(one.needs.water.met) and str(one.needs.water.by) == "cistern", "a cistern house counts as having water")
	# a house in reach of both is a well house
	var both = H.new()
	var t2 := {"lanes": [lane(0, 600)], "houses": [{"id": "b", "at": Vector2(100, 2), "y": 0.0, "home_floors": 1}], "services": [{"kind": "fountain", "at": Vector2(0, -2), "y": 0.0}, {"kind": "cistern", "at": Vector2(110, -3), "y": 0.0}]}
	both.house_efforts(t2, ["water"])
	ok(str(both.water_from.b.by) == "well" and both.cistern_fed.is_empty(), "a house in reach of a well and a cistern is a well house, and takes no place at the cistern")
	# --- levels: the same house by the cistern and by the well
	var supply := {"food2": {}, "food3": {}}
	for h in houses:
		supply.food2["%s/0" % h.id] = "x"
		supply.food3["%s/0" % h.id] = "x"
	town["supply"] = supply
	var seen := {}
	for day in 8:
		hh.step(town)
		seen[day] = [hh.house_level_of("c4"), hh.house_level_of("well")]
	ok(hh.house_level_of("c4") == 2, "a cistern house rises to level 2 and no further (day by day: %s)" % str(seen))
	ok(hh.house_level_of("well") >= 3, "the same house beside the well goes on to level %d" % hh.house_level_of("well"))
	ok(hh.house_level_of(full[0]) == 1 and hh.house_level_of("far") == 1, "a house with no water stays at level 1")
	ok(CI.capped("cistern", 2) and not CI.capped("cistern", 1) and not CI.capped("well", 2) and not CI.capped("full", 2), "the cap holds a cistern house at level 2 only")
	# COT2: a cottage stops there too when a well reaches it, and is not offered the next level
	var by_well: Dictionary = houses.filter(func(h): return h.id == "well")[0].duplicate()
	by_well.id = "cot:1"
	var cot = H.new()
	var asked := []
	cot.pay_upgrade = func(_fam: Dictionary, level: int) -> bool:
		asked.append(level)
		return true
	var ct := town.duplicate()
	ct["houses"] = [by_well]
	ct["supply"] = {"food2": {"cot:1/0": "x", "cot:1/1": "x"}, "food3": {"cot:1/0": "x", "cot:1/1": "x"}}
	for day in 8:
		cot.step(ct)
	ok(str(cot.water_from["cot:1"].by) == "well" and cot.house_level_of("cot:1") == 2 and asked == [2], "a cottage beside a well rises to level 2 and no further, and nothing is asked for more (asked %s)" % str(asked))
	CI.off = true
	ok(cot.water_capped("cot:1", 2) and not cot.water_capped("cot:1", 1) and not cot.water_capped("well", 2), "a cottage is held with the cisterns switched off too, another house by a well is not")
	CI.off = false
	# switched off: a cistern feeds nobody
	CI.off = true
	var off = H.new()
	var eoff: Dictionary = off.house_efforts(town, ["water"]).water
	ok(not CI.on() and float(eoff.c4) > reach and off.cistern_fed.is_empty() and not CI.capped("cistern", 2), "switched off (--nocisterns), a cistern feeds nobody and holds nobody")
	CI.off = false
	# no cistern anywhere: nothing changes
	var plain := {"lanes": [lane(0, 600)], "houses": houses, "services": svs.filter(func(s): return s.kind != "cistern")}
	var a: Dictionary = H.new().house_efforts(plain, ["water"]).water
	CI.off = true
	var b: Dictionary = H.new().house_efforts(plain, ["water"]).water
	CI.off = false
	ok(str(a) == str(b), "a town with no cistern is measured exactly as before, switch on or off")
	# towns: a cistern feeds its own town only
	var tw = H.new()
	var th := [{"id": "x", "at": Vector2(380, 2), "y": 0.0, "home_floors": 1, "town": 0}, {"id": "y", "at": Vector2(420, 2), "y": 0.0, "home_floors": 1, "town": 1}]
	var ts := [{"kind": "fountain", "at": Vector2(0, -2), "y": 0.0, "town": 0}, {"kind": "fountain", "at": Vector2(900, -2), "y": 0.0, "town": 1}, {"kind": "cistern", "at": Vector2(400, -3), "y": 0.0, "town": 1}]
	tw.house_efforts({"lanes": [lane(0, 900)], "houses": th, "services": ts}, ["water"])
	ok(not tw.water_from.has("x") and str(tw.water_from.y.by) == "cistern", "a cistern feeds houses of its own town only")
	# the water line: ground a cistern serves is in reach while it has room
	var wl = H.new()
	var spots := []
	for i in 12:
		spots.append({"id": "s%d" % i, "at": Vector2(345.0 + 10.0 * i, 2), "y": 0.0, "spot": true})
	var e2: Dictionary = wl.house_efforts({"lanes": [lane(0, 600)], "houses": spots, "services": svs}, ["water"]).water
	var inn := 0
	for i in 12:
		if W.in_reach(float(e2["s%d" % i])):
			inn += 1
	ok(inn == 8, "round an empty cistern the water line lets eight suggested plots through (%d of 12)" % inn)
	var mixed := []
	for i in 6:
		mixed.append({"id": "h%d" % i, "at": Vector2(450.0 + 10.0 * i, 2), "y": 0.0})
	mixed.append_array(spots)
	e2 = wl.house_efforts({"lanes": [lane(0, 600)], "houses": mixed, "services": svs}, ["water"]).water
	inn = 0
	for i in 12:
		if W.in_reach(float(e2["s%d" % i])):
			inn += 1
	ok(inn == 2, "with six houses on it already, only two more plots are let through (%d)" % inn)
	# --- cost and words
	Coin.ready()
	Lime.on = true
	ok(Coin.cost("cistern") == 25 and Coin.cost_stone("cistern") == 4 and Coin.cost_lime("cistern") == 2 and Coin.upkeep(["cistern"]) == 1, "the price: 25 coin, 4 stone, 2 lime, 1 coin upkeep a rent day (%s)" % Coin.price("cistern"))
	ok(Coin.price("cistern") == "25 coin + 4 stone + 2 lime", "the price in words")
	Lime.on = false
	ok(Coin.cost_lime("cistern") == 0, "with lime switched off it asks for none")
	Lime.on = true
	ok(Coin.cost_lime("fountain") == 0 and Coin.cost_lime("chapel") == 0, "nothing else asks for lime")
	ok(CI.card(0).contains("it can take 8") and CI.card(3).contains("3 of 8") and CI.card(3).contains("5 more") and CI.card(8).contains("full") and CI.card(3).contains("level 2"), "the cistern's card: '%s'" % CI.card(3))
	ok(CI.say("capped", {"n": 2}) == "rainwater only: this home cannot go past level 2; it would need a well in reach", "the cap in plain words")
	print("Cistern test: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
