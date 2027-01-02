extends SceneTree
## F1 (v1.211): a fishing family feeds its own families first, quietly, on top of its catch; the chain
## screen shows only what is left over, and what is carried matches it. Run from the repo root:
##   godot --headless --path godot -s tests/quiet_own_test.gd

const T := preload("res://scripts/trades.gd")
const H := preload("res://scripts/households.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func lane(x0: float, x1: float) -> Dictionary:
	var pts := []
	var ys := []
	for i in int(absf(x1 - x0)) + 1:
		pts.append(Vector2(x0 + i, 0.0))
		ys.append(0.0)
	return {"pts": pts, "ys": ys}


func house(id: String, x: float, function := "home", floors := 1) -> Dictionary:
	return {"id": id, "at": Vector2(x, 4.0), "y": 0.0, "home_floors": floors, "function": function}


func svc(kind: String, x: float) -> Dictionary:
	return {"kind": kind, "at": Vector2(x, -3.0), "y": 0.0}


func _initialize() -> void:
	T.ready()
	H.ready()
	T.quiet_own_off = false
	var F: Dictionary = T.cfg.trades.fishing
	var feeds := int(F.feeds)
	var hh = H.new()
	ok(bool(F.get("own_quiet", false)), "the fishing trade is marked own_quiet in data/trades.json")
	ok(feeds == 5, "a gozzo's catch is 5 fish (trades.json feeds = %d)" % feeds)

	# 1. one fishing family and no stall: it is fed, and all 5 of its fish are left over
	var town := {"lanes": [lane(0, 900)], "houses": [house("fish", 10, "fishing"), house("a", 20)], "services": []}
	var w: Dictionary = T.work(town, hh)
	var G: Dictionary = w.goods.fish
	ok(w.fed.has("fish/0"), "the fishing family is fed by its own catch")
	ok(int(G.own_quiet) == 1 and int(G.own) == 1, "its own share is counted apart (1 family)")
	ok(int(G.caught) - int(G.own) == feeds, "left over once it has eaten: %d (caught %d, eaten at home %d)" % [feeds, int(G.caught), int(G.own)])
	ok(int(w.no_stall) == feeds, "with no stall, all %d wait at the house (%d)" % [feeds, int(w.no_stall)])

	# 2. a stall, a seller and more homes than the catch: 5 are carried and 5 are sold
	town.services = [svc("fish_stall", 30)]
	town.houses = [house("fish", 10, "fishing")]
	for i in feeds + 2:
		town.houses.append(house("h%d" % i, 30 + i * 8))
	w = T.work(town, hh)
	ok(int(w.carried) == feeds and int(w.sold) == feeds and int(w.left) == 0, "one gozzo: %d carried to the stall and %d sold (carried %d, sold %d)" % [feeds, feeds, int(w.carried), int(w.sold)])
	var fed_homes := 0
	for i in feeds + 2:
		if w.fed.has("h%d/0" % i):
			fed_homes += 1
	ok(fed_homes == feeds, "5 other families eat fish, and the fishing family besides (%d)" % fed_homes)
	ok(str(w.supplied.food.get("fish/0", "")) == str(F.own), "the fishing family's food is '%s', not the stall's" % str(F.own))
	var made_sum := 0
	for mk in w.makers:
		made_sum += int(mk.made) if str(mk.good) == "fish" else 0
	ok(made_sum == int(w.goods.fish.caught), "DEMO-NUMBERS1: the makers' list adds up to the day's made, the own share with it (%d, caught %d)" % [made_sum, int(w.goods.fish.caught)])
	town.merge({"direct": true, "live": {"fish": true}}, true)       # DEMO-NUMBERS1: the neighbours take all the spare catch at the door
	var w2: Dictionary = T.work(town, hh)
	var trip0: Array = w2.trips.filter(func(tr): return str(tr.id) == "fish" and str(tr.good) == "fish")
	ok(int(w2.goods.fish.get("door", 0)) == feeds and trip0.size() == 1 and int(trip0[0].n) == 0,
		"DEMO-NUMBERS1: all %d sold at the door, yet the live fish keeps its trip (n 0) for the family's own meal: door %d, trips %s" % [feeds, int(w2.goods.fish.get("door", 0)), trip0])
	town.erase("direct")
	town.erase("live")

	# 3. the same at every level: a house of N fishing families feeds its N quietly and leaves N x 5
	for n in [2, 3, 4]:
		town.houses[0] = house("fish", 10, "fishing", n)
		town.houses = town.houses.slice(0, 1)
		for i in n * feeds + 2:
			town.houses.append(house("h%d" % i, 30 + i * 3))
		w = T.work(town, hh)
		G = w.goods.fish
		var own_fed := 0
		for f in n:
			if w.fed.has("fish/%d" % f) and str(w.supplied.food.get("fish/%d" % f, "")) == str(F.own):
				own_fed += 1
		ok(own_fed == n and int(G.own_quiet) == n, "%d families in the house: all %d fed by their own catch" % [n, n])
		ok(int(G.caught) - int(G.own) == n * feeds and int(w.carried) == n * feeds, "%d families: %d left over and %d carried" % [n, n * feeds, int(w.carried)])
		ok(int(w.sold) == n * feeds, "%d families: every one of the %d is sold to another family; none is bought back by the crews (sold %d)" % [n, n * feeds, int(w.sold)])

	# 4. a beached boat (no slipway or dock) leaves its smaller catch whole too
	town.houses = [house("fish", 10, "fishing")]
	town.houses[0]["near"] = {"landing": false}
	town.services = []
	w = T.work(town, hh)
	ok(int(w.goods.fish.caught) - int(w.goods.fish.own) == int(F.feeds_no_dock), "a beached boat leaves %d (trades.json feeds_no_dock)" % int(F.feeds_no_dock))

	# 5. the other food trades are as they were: their own share comes out of what they make
	for tr in T.cfg.trades:
		if not tr in ["fishing", "cheesemaker"] and T.cfg.trades[tr] is Dictionary:     # (GOAT1: a pen's family too: all that the goats give is on its way to the stall)
			ok(not bool(T.cfg.trades[tr].get("own_quiet", false)), "%s is not marked own_quiet" % tr)

	# 6. the off switch: the family's share comes out of the 5 again
	T.quiet_own_off = true
	town.houses = [house("fish", 10, "fishing"), house("a", 20)]
	w = T.work(town, hh)
	ok(int(w.goods.fish.caught) == feeds and int(w.no_stall) == feeds - 1 and not w.goods.fish.has("own_quiet"), "with --noquietown: %d caught, %d left over, as before" % [feeds, feeds - 1])
	T.quiet_own_off = false

	# 7. the chain screen: what is left over, and the same number carried
	GameUI.ready()
	Records.ready()
	Records.on = true
	Coin.reset()
	var home := Towns.open_book(Vector2(0, 0), "First", true)
	Records.reset()
	Records.today = 1
	Records.days = {home: [{"day": 1, "idle": [], "users": [],
		"makers": [{"good": "fish", "key": "fish", "job": "Fisher", "n": 1, "made": 5, "at": Vector2(1, 1)}],
		"goods": {"fish": {"made": 6, "used": 6, "in": 0, "out": 0, "lost": 0, "stock": 0, "start": 0, "by": {"made": 6, "eaten": 1, "bought": 5}, "wanted": 6, "got": 6}}}]}
	var m := Chain.build(null, [home], "fish")
	ok(int(m.sources[0].made) == 5 and int(m.sources[0].carried) == 5 and bool(m.sources[0].carried_ok), "the fish chain of one gozzo: +%s made and %s carried" % [Chain.num(float(m.sources[0].made)), Chain.num(float(m.sources[0].carried))])
	ok(str(m.sources[0].also) == "", "the screen says nothing of the fishers' own share ('%s')" % str(m.sources[0].also))
	T.quiet_own_off = true
	ok(str(Chain.build(null, [home], "fish").sources[0].also).contains("own homes"), "with --noquietown the 'kept at the makers' own homes' line is back")
	T.quiet_own_off = false
	ok(int(m.market[0].supply) == 6 and int(m.market[0].demand) == 6, "taken 6, wanted 6: the same number as the Production screen's, the fishing family's own meal with it (NUM1)")

	print("Quiet own tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
