extends SceneTree
## House card run HC1: tests for the facts behind the new house card (scripts/house_facts.gd). Run from the repo root:
##   godot --headless --path godot -s tests/house_facts_test.gd
## Each test sets up a small town as plain data, lets the household rules judge it, and checks what the card would say.

const H := preload("res://scripts/households.gd")
const F := preload("res://scripts/house_facts.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func lane(x0: float, x1: float, z := 0.0) -> Dictionary:
	var pts := []
	var ys := []
	var n := int(absf(x1 - x0))
	for i in n + 1:
		pts.append(Vector2(lerpf(x0, x1, float(i) / n), z))
		ys.append(0.0)
	return {"pts": pts, "ys": ys}


func house(id: String, x: float, floors := 1) -> Dictionary:
	return {"id": id, "at": Vector2(x, 4.0), "y": 0.0, "home_floors": floors}


func svc(kind: String, x: float) -> Dictionary:
	return {"kind": kind, "at": Vector2(x, -3.0), "y": 0.0}


func of_house(list: Array, id: String) -> Array:
	return list.filter(func(f): return f.house == id)


func row(facts: Dictionary, need: String) -> Dictionary:
	for r in facts.needs:
		if r.need == need:
			return r
	return {}


## What the field would hand over for a level 1 house, with nothing special.
func plain(fams: Array, extra := {}) -> Dictionary:
	var names := {}
	var ctx := {}
	var served := {"water": "well", "faith": "shrine", "food": "fish stall", "fuel": "wood stall"}
	for fam in fams:
		for need in fam.needs:
			names[need] = need
			ctx[need] = {"name": served.get(need, need), "exists": true, "straight": 10.0, "supplied": need in ["food", "fuel"], "staffed": true, "left": 0}
	var inp := {"use_name": "fishing house", "level": 1, "top": 4, "fams": fams, "ctx": ctx, "names": names, "served": served,
		"stored": ["food", "food2", "food3", "fuel"], "rent": {"poor": 0, "getting_by": 1, "prosperous": 2}, "people": {"adults": 2, "children": 2},
		"walks": [], "next_needs": [], "costs": [], "fleet": [], "ready": false, "gives": {"families": 1, "boats": {"gozzo": 1}, "goods": {"fish": 5}}}
	inp.merge(extra, true)
	return inp


func _init() -> void:
	H.ready()
	GameUI.ready()
	Track.ready()
	var W: Dictionary = GameUI.cfg.house_card.new.words
	var reach := float(H.cfg.needs.water.reach)

	# 1. a house in reach of the well and the shrine, fed and warm: every mark green, nothing blocks but "not ready"
	var hh = H.new()
	var town := {"lanes": [lane(0, 600)], "houses": [house("near", 20), house("far", reach + 60.0)], "services": [svc("fountain", 10), svc("shrine", 12)],
		"supply": {"food": {"near/0": "its own catch", "far/0": "the fish stall"}, "fuel": {"near/0": "the wood stall", "far/0": "the wood stall"}}}
	var fams: Array = hh.evaluate(town)
	var near: Dictionary = F.build(plain(of_house(fams, "near"), {"ready": true}))
	ok(near.title == "Fishing house" and near.level_words == str(W.level_of) % [1, 4], "the header: the function's name and 'Level 1 of 4' (%s, %s)" % [near.title, near.level_words])
	ok(near.needs.size() == 4, "a level 1 family has four rows: water, food, fuel, faith (%d)" % near.needs.size())
	ok(near.needs.all(func(r): return r.mark == "green"), "every need met: every mark is green")
	ok(row(near, "water").home.kind == "reach" and str(row(near, "water").home.words).contains(str(roundi(reach))), "water says how far and the limit: '%s'" % row(near, "water").home.words)
	ok(row(near, "fuel").home.words == str(W.from) % "the wood stall", "fuel says where it came from: '%s'" % row(near, "fuel").home.words)
	ok(near.upgrade.blocked == false and near.upgrade.line == "", "ready and nothing short: the upgrade is not blocked")
	ok(near.upgrade.gives == "+1 family, +1 gozzo, +5 fish a day", "what the upgrade gives, in real numbers: '%s'" % near.upgrade.gives)
	ok(near.tax.n == 2 and near.tax.words == str(W.tax_day) % 2, "tax: a prosperous family pays 2 a day ('%s')" % near.tax.words)
	ok(near.people.n == 4 and near.people.adults == 2 and near.people.children == 2, "population: one family is 4, 2 adults and 2 children")

	# 2. a house too far from the well: water red, with the distance and the limit; the upgrade blocked, and says why
	var far: Dictionary = F.build(plain(of_house(fams, "far"), {"ready": false,
		"walks": [{"key": "well", "name": "", "effort": float(of_house(fams, "far")[0].needs.water.effort), "limit": reach}]}))
	var wr := row(far, "water")
	ok(wr.mark == "red" and wr.today == str(W.not_met), "too far from the well: water is red, 'Not met'")
	ok(str(wr.home.words).contains(str(roundi(float(wr.home.effort)))) and str(wr.home.words).contains(str(roundi(reach))), "its right hand column gives the distance and the limit: '%s'" % wr.home.words)
	ok(far.upgrade.blocked and str(far.upgrade.line).contains(str(W.block_need) % "water"), "the upgrade is blocked and the line says water is not met: '%s'" % far.upgrade.line)
	ok(far.walks[0].band == "too_far" and str(far.walks[0].words).ends_with(str(W.pace.too_far)), "the walk to the well is 'too far': '%s'" % far.walks[0].words)
	ok(str(wr.hover) != "" and near.needs.all(func(r): return str(r.hover) != ""), "every row has a hover box in words")

	# 3. a house with two families (level 2): the lowest floor in full, the other as a short line; people 8
	var h2 = H.new()
	h2.house_levels = {"two": 2}
	var t2 := {"lanes": [lane(0, 100)], "houses": [house("two", 20, 2)], "services": [svc("fountain", 10), svc("shrine", 12)],
		"supply": {"food": {"two/0": "the fish stall", "two/1": "the fish stall"}, "fuel": {"two/0": "the wood stall"}}}
	var f2: Array = of_house(h2.evaluate(t2), "two")
	var two: Dictionary = F.build(plain(f2, {"level": 2}))
	ok(f2.size() == 2, "a house of two home floors holds two families (%d)" % f2.size())
	ok(two.people.n == 8 and two.people.adults == 4 and two.people.children == 4, "two families: 8 people, 4 adults and 4 children (%d)" % two.people.n)
	ok(two.lower.size() == 1 and int(two.lower[0].floor) == 2, "the second family is a short line under the table (floor %s)" % str(two.lower))
	ok(two.lower[0].missing.has("fuel") and str(two.upgrade.line).contains(str(W.block_need) % "fuel"), "its missing fuel is named there and blocks the upgrade: '%s'" % two.upgrade.line)
	ok(two.tax.n == Coin.rent(f2), "tax is the rent the two families pay (%d)" % two.tax.n)

	# 4. a fishing house with no free gozzo: the boat is a cost tile, red, and one of the reasons
	var boat: Dictionary = F.build(plain(of_house(fams, "near"), {"ready": true,
		"costs": [{"key": "coin", "name": "coin", "need": 15, "have": 410}, {"key": "wood", "name": "wood", "need": 10, "have": 36}, {"key": "boat", "name": "free gozzo", "need": 1, "have": 0}],
		"fleet": [{"key": "free", "met": false, "words": "Needs a free gozzo (the town has 0 free)"}]}))
	var tile: Dictionary = boat.upgrade.costs[2]
	ok(boat.upgrade.costs.size() == 3 and tile.key == "boat" and not tile.ok and tile.have_words == str(W.have) % 0, "the boat is a cost tile: '%s', '%s', short" % [tile.words, tile.have_words])
	ok(boat.upgrade.costs[0].ok and boat.upgrade.costs[1].ok, "coin and wood are held: their tiles are not short")
	ok(boat.upgrade.blocked and str(boat.upgrade.line).contains(str(W.block_fleet.free)), "no free gozzo blocks the upgrade, in words: '%s'" % boat.upgrade.line)
	var both: Dictionary = F.build(plain(of_house(fams, "far"), {"ready": false, "fleet": [{"key": "free", "met": false, "words": "x"}]}))
	ok(str(both.upgrade.line) == str(W.blocked) % ("%s, %s, %s %s" % [str(W.block_need) % "water", str(W.block_need) % "faith", str(W.and_word), str(W.block_fleet.free)]), "every reason is joined in one line: '%s'" % both.upgrade.line)

	# 5. the food row: fresh (one place), a spare (two places), the spare eaten (amber), hungry (red)
	var one: Dictionary = F.build(plain(of_house(fams, "near"), {"larder": {"places": 1, "filled": 0, "ate": "fish", "spare_gone": false, "hungry": false}}))
	ok(row(one, "food").mark == "green" and row(one, "food").today == str(W.fed_fresh) and row(one, "food").sub == str(W.last_ate) % "fish", "new time off: fed, green, 'Last ate: fish'")
	ok(row(one, "food").home.kind == "larder" and int(row(one, "food").home.places) == 1 and row(one, "food").home.words == str(W.larder_fresh), "its larder is one place: '%s'" % row(one, "food").home.words)
	var oc: Dictionary = row(F.build(plain(of_house(fams, "near"), {"larder": {"places": 1, "filled": 0, "ate": "fish", "spare_gone": false, "hungry": false, "own": "fish"}})), "food")
	ok(str(oc.sub) == str(W.last_ate_own) % "fish" and str(row(one, "food").sub) == str(W.last_ate) % "fish", "N4: a fishing family has eaten of its own catch: '%s'" % oc.sub)
	var sp: Dictionary = F.build(plain(of_house(fams, "near"), {"new_time": true, "larder": {"places": 2, "filled": 1, "ate": "lemons", "spare_gone": false, "hungry": false}}))
	ok(row(sp, "food").mark == "green" and row(sp, "food").today == str(W.fed_spare) and int(row(sp, "food").home.filled) == 1, "new time on, a crate left: green, 'Fed, with a spare', one square filled")
	ok(sp.tax.words == str(W.tax_week) % 2, "with the new time the tax reads 'a week' ('%s')" % sp.tax.words)
	var am: Dictionary = F.build(plain(of_house(fams, "near"), {"new_time": true, "larder": {"places": 2, "filled": 0, "ate": "fish", "spare_gone": true, "hungry": false}}))
	ok(row(am, "food").mark == "amber" and row(am, "food").today == str(W.fed_spare_gone) and row(am, "food").home.words == str(W.larder_empty), "the spare eaten: amber, 'Fed, nothing spare', 'Larder empty'")
	ok(not am.upgrade.reasons.has(str(W.block_need) % "food"), "amber does not block the upgrade")
	var hf: Array = of_house(fams, "near").duplicate(true)
	hf[0].needs.food.met = false
	var hu: Dictionary = F.build(plain(hf, {"new_time": true, "larder": {"places": 2, "filled": 0, "ate": "", "spare_gone": false, "hungry": true}}))
	ok(row(hu, "food").mark == "red" and row(hu, "food").today == str(W.hungry) and row(hu, "food").sub == str(W.last_ate_none), "hungry: red, 'Hungry', 'Has not eaten yet'")

	# 6. what level 2 adds, and the walks' bands (the tracking arrows' limits, not copied numbers)
	var nx: Dictionary = F.build(plain(of_house(fams, "near"), {"next_needs": [{"need": "food2", "name": "two kinds of food", "state": "none_market"},
		{"need": "chapel", "name": "chapel", "state": "none_reach"}, {"need": "cloth", "name": "plain cloth", "state": "in_reach"}],
		"walks": [{"key": "work", "name": "the slipway", "effort": float(Track.cfg.pace.slow) - 1.0, "limit": -1.0},
			{"key": "piazza", "name": "", "effort": float(Track.cfg.pace.slow) + 1.0, "limit": -1.0},
			{"key": "well", "name": "", "effort": float(Track.cfg.pace.very_slow) + 1.0, "limit": 9999.0}]}))
	ok(nx.next.needs.size() == 3 and nx.next.needs[0].words == str(W.next_state.none_market) and nx.next.needs[1].words == str(W.next_state.none_reach) and nx.next.needs[2].ok, "level 2's added needs, each with whether the town has it")
	ok(nx.walks[0].band == "quick" and nx.walks[1].band == "slow" and nx.walks[2].band == "very_slow", "the walks' bands follow track.json pace (%s, %s, %s)" % [nx.walks[0].band, nx.walks[1].band, nx.walks[2].band])
	var need_now: Array = H.cfg.levels["1"].needs
	var added: Array = (H.cfg.levels["2"].needs as Array).filter(func(n): return not need_now.has(n))
	ok(added.size() >= 1, "households.json gives the needs level 2 adds (%s)" % str(added))

	# 7. at the top; an upgrade under way
	var topf: Dictionary = F.build(plain(of_house(fams, "near"), {"level": 4, "top": 4, "at_top_words": "Top."}))
	ok(topf.upgrade.at_top and topf.next.is_empty() and not topf.upgrade.has("costs"), "at the top level there is no next level and no cost")
	var wk: Dictionary = F.build(plain(of_house(fams, "near"), {"works": {"rows": [{"name": "wood", "came": 4, "need": 10}], "hours_left": 30, "words": "x", "level": 2}}))
	ok(wk.works.rows[0].words == str(W.works_row) % ["Wood", 4, 10], "an upgrade under way: '%s'" % wk.works.rows[0].words)
	ok(wk.works.time == str(W.works_time) % 30, "and the building time left: '%s'" % wk.works.time)
	var wk2: Dictionary = F.build(plain(of_house(fams, "near"), {"works": {"rows": [{"name": "wood", "came": 4, "need": 10}], "hours_left": 30, "words": "x", "level": 2, "supplied": false}}))
	ok(wk2.works.time == str(W.works_wait), "while goods are still coming it says the building has not started: '%s'" % wk2.works.time)

	# 8. the card's text can be read on its panels (contrast by numbers, as for the other panels)
	var C: Dictionary = GameUI.cfg.house_card.new.colours
	var lum := func(c: Array) -> float:
		var l := 0.0
		var k := [0.2126, 0.7152, 0.0722]
		for i in 3:
			var v := float(c[i])
			l += k[i] * (v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4))
		return l
	var con := func(a: Array, b: Array) -> float:
		var la: float = lum.call(a)
		var lb: float = lum.call(b)
		return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)
	for pair in [["text", "panel"], ["text", "box"], ["text", "box_alt"], ["quiet", "panel"], ["quiet", "box"], ["green", "box"], ["amber", "box"], ["red", "box"], ["red", "tile_short"],
			["head_text", "head"], ["head_text", "table_head"], ["button_text", "button"], ["hover_text", "hover_bg"], ["green", "panel"], ["red", "panel"], ["amber", "panel"]]:
		ok(con.call(C[pair[0]], C[pair[1]]) >= 4.5, "%s on %s can be read: contrast %.1f (4.5 or more)" % [pair[0], pair[1], con.call(C[pair[0]], C[pair[1]])])

	print("House facts tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
