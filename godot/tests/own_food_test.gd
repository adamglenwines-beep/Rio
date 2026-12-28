extends SceneTree
## FOOD1 (29 Dec 2026): a family that makes food fetches other kinds too (scripts/own_food.gd): it reaches 2 and 3 kinds, nobody goes hungry, as much is eaten as before, and it buys no more than it gives.
##   godot --headless --path godot -s tests/own_food_test.gd

var n := 0
var bad := 0


func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("FAILED: ", what)


## Makers of four foods, two families each, and eight families without a trade; a stall for each food. asks = how many kinds the makers want. few: only so many crates a landing for the town.
func plan(asks: int, few := 3, foods := ["fish", "shellfish", "lemons", "bread"]) -> Dictionary:
	var P := {"landings": [], "links": [], "shoppers": [], "carriers": {"mule": 0, "cart": 0, "porter": 6}, "places": [], "fallback": {}, "stores": {}, "sellers": {}, "caps": {}, "spots": {}}
	var opts := []
	for g in foods:
		P.places.append("stall:" + g)
		opts.append({"stall": "stall:" + g, "eff": 60.0, "good": g})
	var ask := {}
	for g in foods:
		P.landings.append({"house": g if g == "fish" else g + "#" + g, "at": Vector2.ZERO, "n": few, "own": [g + "/0", g + "/1"], "to": "stall:" + g, "good": g, "park": "house", "row": 0.0, "eff": 50.0,
			"hour": 9.0, "ashore": 9.0})
		for i in 2:
			ask["%s/%d" % [g, i]] = asks
			P.shoppers.append({"fam": "%s/%d" % [g, i], "stall": opts[0].stall, "eff": 60.0, "first": true, "options": opts.duplicate(true)})
	for i in foods.size() * few:
		P.shoppers.append({"fam": "h%d/0" % i, "stall": opts[0].stall, "eff": 60.0, "first": true, "options": opts.duplicate(true)})
	OwnFood.plan(P, ask)
	return P


## Plays it; {"hungry": crates missed, "eaten", "kinds2", "kinds3" (makers who had them on the last days, of how many), "bought": by the makers, "gave", "lost"}.
func lived(P: Dictionary, days := 14) -> Dictionary:
	LiveFish.reset()
	LiveDay.forget()
	var T := LiveFish.blank(0)
	LiveFish.towns = {0: T}
	var R := {"hungry": 0, "eaten": 0, "two": 0, "three": 0, "of": 0, "bought": 0, "gave": 0, "most": 0}
	for d in range(1, days + 1):
		LiveFish.new_day(T, d, P)
		if d > 5:
			R.hungry += (T.hungry as Dictionary).size()
			R.eaten += (T.fed as Dictionary).size()
			for L in P.landings:
				for f in L.own:
					var log_: Array = T.ate_log[f]
					var kinds := {}
					for g in log_:
						kinds[g] = true
					R.of += 1
					R.two += 1 if log_[-1] != log_[-2] else 0
					R.three += 1 if kinds.size() >= 3 else 0
					R.most = maxi(R.most, LiveFish._larder_n(T, f))
		LiveFish.advance(T, 30.0)
		if d > 5:
			for L in T.plan.landings:
				R.gave += (L.get("gave", []) as Array).size()
				for f in P.landings.filter(func(q): return q.house == L.house)[0].own:
					R.bought += 1 if T.shopped.has(f) else 0
	ok(bool(LiveFish.balance(T).ok), "every crate is counted: %s" % str(LiveFish.balance(T)))
	return R


func _init() -> void:
	LiveFish.ready()
	NewTime.ready()
	RealCarry.ready()
	Trades.ready()
	Coin.ready()
	NewTime.on = true
	RealCarry.on = true
	OwnFood.on = false
	var was := lived(plan(3))
	OwnFood.on = true
	print("  before: ", was)
	ok(was.two == 0 and was.bought == 0, "before: it ate only its own and never went to a stall")
	var one := lived(plan(1))
	ok(str(one) == str(was), "a family that asks for one kind lives as before: %s" % str(one))
	var two := lived(plan(2))
	print("  two kinds: ", two)
	ok(two.two >= two.of * 0.9, "asks for 2 kinds: it has them (%d of %d)" % [two.two, two.of])
	var three := lived(plan(3))
	print("  three kinds: ", three)
	ok(three.three >= three.of * 0.8 and three.two >= three.of * 0.8, "asks for 3 kinds: it has them (%d and %d of %d)" % [three.three, three.two, three.of])
	# the fishers bring tuna too, and only two other kinds are sold
	var C := plan(3, 3, ["fish", "tuna", "shellfish", "lemons"])
	for L in C.landings:
		if L.good == "tuna":
			L.own = ["fish/0", "fish/1"]
	for S in C.shoppers:
		if str(S.fam).begins_with("fish/"):
			S.options = S.options.filter(func(o): return o.good != "tuna")
			(S.own.goods as Array).append("tuna")
	C.landings[1]["swap"] = {"fish/0": 3, "fish/1": 3}
	C.shoppers = C.shoppers.filter(func(S): return not str(S.fam).begins_with("tuna/"))
	var crew := lived(C)
	print("  the tuna's crew: ", crew)
	ok(crew.three >= crew.of * 0.85 and crew.hungry == 0, "a family that makes two foods has 3 kinds too (%d of %d)" % [crew.three, crew.of])
	for R in [two, three]:
		ok(R.hungry == 0 and R.eaten == was.eaten, "nobody goes hungry, as much is eaten as before (%d hungry, %d eaten, before %d)" % [R.hungry, R.eaten, was.eaten])
		ok(R.bought <= R.gave + 8, "it buys no more than it sends on: %d bought, %d sent on" % [R.bought, R.gave])
		ok(R.most <= LiveFish.larder_size(), "its larder is no fuller than another's (%d)" % R.most)
	# nothing else is sold here: it keeps its own
	var P := plan(3, 3, ["fish"])
	ok(not P.landings[0].has("swap") and not P.shoppers[0].has("own"), "no other food in reach: it goes on eating its own")
	var alone := lived(P)
	ok(alone.hungry == 0, "and is not hungry")
	# what it makes reaches no stall: it keeps its own
	P = plan(1)
	P.landings[0].to = ""
	OwnFood.plan(P, {"fish/0": 3, "fish/1": 3})
	ok(not P.landings[0].has("swap"), "what nobody fetches it eats itself")
	# hardly anything at the stalls: an empty larder keeps its own crate
	var poor := lived(plan(3, 0))
	ok(poor.hungry == 0, "nothing at the stalls but what they send on themselves: no maker goes hungry (%d)" % poor.hungry)
	# a delicacy counts for as long as the kinds of food do
	var D := Households.delicacy_of({"a/0": ["shellfish", "fish", "bread"], "b/0": ["fish", "fish", "bread"]})
	ok(D.has("a/0") and not D.has("b/0"), "a delicacy at one of the last three sunrises: %s" % str(D))
	print("own_food_test: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
