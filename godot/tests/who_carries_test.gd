extends SceneTree
## O11 step 1 (28 Dec 2026): one place decides who carries (scripts/who_carries.gd), and the live rules look only where something has changed (scripts/live_day.gd): a town that is looked at
## everywhere at every moment, and one whose kept knowledge is thrown away again and again, live through the very same days.
##   godot --headless --path godot -s tests/who_carries_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## Two store houses, three stalls, boats and gardens, thirty families, porters, a roaming mule, two mules given away, a cart, a cap, a salting house. Seeded.
func plan(rng: RandomNumberGenerator) -> Dictionary:
	var landings := []
	for i in 6:
		var good: String = ["fish", "fish", "lemons", "bread", "fish", "tuna"][i]
		landings.append({"house": "f%d" % i, "at": Vector2(i, 0), "n": rng.randi_range(3, 20), "own": ["f%d/0" % i], "to": ["store:0", "store:5", "stall:1"][i % 3], "eff": rng.randf_range(20, 200),
			"hour": rng.randf_range(7.0, 11.0), "good": good, "mules": 1 if i == 4 else 0})
	landings.append({"house": "boat:1", "at": Vector2(9, 9), "n": 14, "own": [], "to": "store:0", "eff": 90.0, "hour": 8.0, "good": "lemons", "crew": "porters"})
	landings.append({"house": "rod#r", "at": Vector2(9, 1), "n": 2, "own": [], "to": "stall:1", "eff": 90.0, "hour": 9.5, "good": "fish", "crew": "rod"})
	var links := []
	for s in ["store:0", "store:5"]:
		for g in [["stall:1", "fish"], ["stall:2", "lemons"], ["stall:3", "bread"], ["stall:1", "tuna"], ["stall:2", "bread"]]:
			links.append({"from": s, "to": g[0], "goods": [g[1]], "eff": rng.randf_range(30, 160), "cart": rng.randf() < 0.4, "mules": 2 if s == "store:5" else 0})
	for i in 4:                                              # O11: firewood, pottery and wine: several families a house, one house keeps some for its neighbours
		var good: String = ["fuel", "fuel", "pottery", "wine"][i]
		landings.append({"house": "g%d#%s" % [i, good], "at": Vector2(i, 5), "n": rng.randi_range(4, 30), "own": ["g%d/0" % i, "g%d/1" % i], "fams": 2, "to": ["store:0", "store:5"][i % 2], "eff": rng.randf_range(20, 200),
			"hour": rng.randf_range(6.5, 8.5), "good": good, "keep": 3 if i == 1 else 0, "cart": i == 0})
	var buys := {}
	for g in [["stall:7", "fuel"], ["stall:8", "pottery"], ["stall:9", "wine"]]:
		for s in ["store:0", "store:5"]:
			links.append({"from": s, "to": g[0], "goods": [g[1]], "eff": rng.randf_range(30, 160), "cart": rng.randf() < 0.4, "mules": 2 if s == "store:5" else 0})
		buys[g[1]] = range(30).map(func(i): return [float(i), "h%d" % i, 1, [g[0]] if g[1] != "fuel" or i % 3 > 0 else ["land:g1#fuel", g[0]]])
	for i in 3:                                               # O11 step 4: goods of the stock: stone and clay to the store houses, fibre from there to a stall that is filled up to two crates (a crate serves 20 families)
		landings.append({"house": "s%d#%s" % [i, ["stone", "clay", "fibre"][i]], "at": Vector2(i, 12), "n": rng.randi_range(2, 14), "own": [], "fams": 2, "to": ["store:0", "store:5"][i % 2], "eff": rng.randf_range(30, 300), "hour": rng.randf_range(6.5, 9.5),
			"good": ["stone", "clay", "fibre"][i], "keep": 0, "stock": true, "door_most": 20})
	links.append({"from": "store:0", "to": "stall:9", "goods": ["fibre"], "eff": rng.randf_range(30, 160), "cart": false, "mules": 0, "fill": 2})
	buys["fibre"] = range(30).map(func(i): return [float(i), "h%d" % i, 1, ["stall:9"]])
	var spots := {}                                            # O11 step 5: a potter, a tailor and a kiln with a door of their own: supplied, used up at an hour, fetched by themselves when nobody comes; and the kiln's lime
	var works := []
	for i in 3:
		var k := "in:%d" % i
		spots[k] = Vector2(i, 20)
		var takes: Dictionary = [{"clay": 1}, {"fibre": 1}, {"stone": 1}][i]
		works.append({"key": k, "spot": spots[k], "kind": "lime_kiln" if i == 2 else "shop", "id": "g%d" % (i + 2), "takes": takes, "n": 1 if i == 2 else 2, "hour": 9.0 + 0.3 * i, "lands": ["works:k#lime"] if i == 2 else ["g%d#%s" % [i + 2, "pottery" if i == 0 else "wine"]]})
		for s in ["store:0", "store:5"]:
			links.append({"from": s, "to": k, "goods": takes.keys(), "eff": rng.randf_range(30, 400), "cart": false, "mules": 2 if s == "store:5" else 0, "fill": 4, "why": "workshops", "own": ["p1:x%d" % i], "keep_back": 2 if i == 0 else 0})
	works[2].merge({"makes": 3, "good": "lime"})
	landings.append({"house": "works:k#lime", "at": Vector2(2, 20), "n": 3, "own": [], "fams": 1, "to": "store:0", "eff": 90.0, "hour": 9.6, "ashore": 9.6, "good": "lime", "keep": 0, "stock": true, "crew": "works", "fetch": ["p1:x2"]})
	var shoppers := []
	for i in 30:
		var o := []
		for g in [["stall:1", "fish"], ["stall:2", "lemons"], ["stall:3", "bread"], ["stall:1", "tuna"]]:
			if rng.randf() < 0.8:
				o.append({"stall": g[0], "good": g[1], "eff": rng.randf_range(20, 120)})
		if not o.is_empty():
			shoppers.append({"fam": "h%d/0" % i, "stall": o[0].stall, "eff": o[0].eff, "first": rng.randf() < 0.7, "options": o})
	return {"works": works, "works_most": {"lime": 20}, "spots": spots, "landings": landings, "links": links, "shoppers": shoppers, "carriers": {"mule": 1, "cart": 1, "porter": 4}, "places": ["in:0", "in:1", "in:2", "store:0", "store:5", "stall:1", "stall:2", "stall:3", "salt:4", "stall:7", "stall:8", "stall:9"], "fallback": {}, "buys": buys,
		"caps": {"stall:2|lemons": {"market": "", "good": "lemons", "most": 9}},
		"salting": {"houses": [{"key": "salt:4", "at": "a", "ways": {"stall:1": 60.0, "store:0": 80.0, "land:f0": 100.0}, "store": "store:0", "eff": 60.0}], "sellers": {"stall:1": "h3"}}}


## Four days. how: "" as in the game, "all" = looked at everywhere before each moment, "lost" = what is kept is thrown away before each moment.
func days(how: String, seed_: int) -> String:
	LiveFish.reset()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var T := LiveFish.blank(4)
	LiveFish.towns[0] = T
	T["salt_book"] = {"salt": 40, "room": 60}
	var said := PackedStringArray()
	for d in 4:
		LiveFish.new_day(T, 5 + d, plan(rng))
		var h := 6.0
		while h < 30.0:
			h += 0.05
			if how == "all":
				LiveDay.touched(T)
			elif how == "lost":
				LiveDay.forget()
			LiveFish.advance(T, h)
			said.append(str([T.loads.map(func(l): return [l.id, l.carrier, l.from, l.to, l.items, l.left, l.arrive]), T.get("returns", []).size()]))
		if d == 1:                                               # (a store house is taken away in the night)
			LiveFish.place_gone(5, 0)
		said.append(str([T.places, T.larder, T.count, T.stuck, T.busy, T.waiting]))
		ok(LiveFish.balance(T).ok, "%s: every crate is somewhere: %s" % [how, str(LiveFish.balance(T))])
	return "\n".join(said)


func _init() -> void:
	Trades.ready()
	Records.ready()
	NewTime.ready()
	RealCarry.ready()
	RealCarry.on = true
	RealCarry.apply()
	Salting.rule()
	# 1. the rule
	var T := LiveFish.blank(1)
	T.plan = {"carriers": {"porter": 2, "mule": 1, "cart": 1}, "links": [], "landings": []}
	var way := WhoCarries.of_link(T, {"from": "store:0", "to": "stall:1", "goods": ["fish"], "cart": true})
	var who := func(n: int, coming: bool, t := 10.0) -> String: return str(WhoCarries.pick(T, way, n, coming, t).get("id", "-"))
	ok(who.call(3, false) == "porter:0" and who.call(12, true) == "mule:town:0" and who.call(36, true) == "cart:0", "a full load each: 3 the porter, 12 the mule, 36 the cart")
	ok(who.call(2, true) == "-" and who.call(2, false) == "porter:0" and who.call(2, true, 17.5) == "porter:0", "part full only when nothing more is coming, or at last call")
	WhoCarries.goes(T, "porter:0", 11.0)
	ok(who.call(3, false) == "porter:1" and who.call(3, false, 11.0) == "porter:0", "the next one goes while the first is out, and he again when he is back")
	WhoCarries.goes(T, "porter:0", 20.0)
	WhoCarries.goes(T, "porter:1", 20.0)
	ok(who.call(5, false) == "mule:town:0" and who.call(3, false) == "-" and who.call(3, false, 17.5) == "mule:town:0", "with the porters out the mule takes 5 of its 12, but not 3 (O11 step 3: from a third of its load on; it waited for them before)")
	WhoCarries.new_day(T)
	ok(WhoCarries.is_free(T, "porter:1", 0.0), "the hours of a new day begin again")
	ok(LiveFish.load_of("child", "stone") == 0 and LiveFish.load_of("person", "stone") == 1 and LiveFish.load_of("mule", "stone") == 6, "stone takes two places: no child carries it")
	var stone := WhoCarries.of_landing(T, {"house": "q", "good": "stone", "to": "store:0"})
	ok(str(WhoCarries.pick(T, stone, 5, false, 10.0).get("id", "-")) == "p1:q" and int(stone[1].room) == 0, "and not from a landing either")
	ok(WhoCarries.may(T, "fish", "store:0>stall:1", "mule") == WhoCarries.ALLOW, "everybody may (until O12)")
	# 2. looking only where something has changed is enough
	for s in 6:
		var a := days("", s)
		ok(a.length() > 10000, "a town with something to carry")
		ok(a == days("all", s), "seed %d: looked at everywhere at every moment: the same" % s)
		ok(a == days("lost", s), "seed %d: with nothing kept from one moment to the next: the same" % s)
	# 3. a copy has its own, and is forgotten when it is done with
	LiveFish.reset()
	ok(LiveDay._kept.is_empty(), "nothing is kept for a new game")
	var A := LiveFish.blank(1)
	var B := A.duplicate(true)
	ok(LiveDay.of(A) != LiveDay.of(B) and LiveDay.of(A) == LiveDay.of(A), "two towns that look the same are two")
	LiveDay.forget(B)
	ok(LiveDay.kept(B) == null and LiveDay.kept(A) != null, "one of them is forgotten")
	# 4. nobody else says who is out
	var writes := RegEx.create_from_string("\\bT\\.busy(\\[[^\\]]*\\])?\\s*[-+*/]?=(?!=)|\\.busy\\.(erase|clear|merge|assign|get_or_add)\\(|\\[\"busy\"\\]\\s*=(?!=)")
	var wrong := []
	for dir in ["res://scripts/", "res://scripts/field/"]:
		for file in DirAccess.get_files_at(dir):
			if file.get_extension() != "gd" or file == "who_carries.gd":
				continue
			for line in FileAccess.get_file_as_string(dir + file).split("\n"):
				if writes.search(line) != null and not line.strip_edges().begins_with("#"):
					wrong.append("%s: %s" % [file, line.strip_edges()])
	ok(wrong.is_empty(), "nobody else writes who is out: %s" % str(wrong))
	ok(writes.search("\tT.busy[id] = 3.0") != null and writes.search("\tT[\"busy\"] = {}") != null, "and such a line would be found")
	print("who_carries_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
