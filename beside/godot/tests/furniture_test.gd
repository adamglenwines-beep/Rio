extends SceneTree
## O16: furniture (scripts/furniture.gd): who wants it, what is made from how much timber, families fetch it at the maker's door, about once a month each; the rent and moving up; the makers rest; saving and loading.
##   godot --headless --path . -s tests/furniture_test.gd

var checks := 0
var fails := 0
var T := {}
var book := {}
var hh: Households
var homes := 12                                            # level 3 houses (one family each that asks for furniture)
var behind := false                                        # the plan of a day is made from the sum of the day before, as in the game
var last_sum := {}
var makers := 1                                            # families of the maker's house
var imported := false                                      # a town without a maker: a boat brings it, it lies in the store house
const STORE := [["store:0", Vector2(20, 10)]]


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func lane() -> Dictionary:
	var pts := []
	var ys := []
	for i in 220:
		pts.append(Vector2(i - 20, 7.0))
		ys.append(0.0)
	return {"pts": PackedVector2Array(pts), "ys": PackedFloat32Array(ys)}


func houses() -> Array:
	var out := [{"id": "m", "at": Vector2.ZERO, "y": 0.0, "level": 1, "home_floors": makers, "function": "furniture_maker", "town": 0}, {"id": "low", "at": Vector2(8, 0), "y": 0.0, "level": 2, "home_floors": 2, "function": "home", "town": 0}]
	if imported:
		out.pop_front()
	for i in homes:
		out.append({"id": "h%02d" % i, "at": Vector2(10 + 6 * i, 14), "y": 0.0, "level": 3, "home_floors": 3, "function": "home", "town": 0})
	return out


## The day's sum, as the field asks for it.
func work() -> Dictionary:
	var town := {"houses": houses(), "services": [{"kind": "store_house", "at": STORE[0][1], "y": 0.0, "town": 0}] if imported else [], "lanes": [lane()], "stock": book.stock, "live": {"furniture": true}, "kept_in": Keeping.carried(book), "limits": Limits.of(book).limits, "reserves": Limits.of(book).reserves,
		"live_stock": {"outside": {}, "on_stalls": {}, "doors": WorksLive.doors(T, true)}}
	var r := Keeping.resting(book)
	if not r.is_empty():
		town["rest"] = r
	return Trades.work(town, hh)


func plan(w: Dictionary) -> Dictionary:
	var P := {"landings": [], "links": [], "shoppers": [], "carriers": {"mule": 0, "cart": 0, "porter": 4}, "places": ["store:0"], "fallback": {}}
	var at := {}
	for h in houses():
		at[h.id] = h.at
	var eff := func(a: Vector2, b: Vector2) -> float: return a.distance_to(b) + 5.0
	GoodsLive.plan(0, w, P, at, {"store:0": STORE[0][1]}, func(_k, i): return "store:%d" % i, eff, func(_h, _g): return "")
	StockLive.plan(T, w, P, book.stock, at.duplicate(), {"store:0": STORE[0][1]}, STORE, [], STORE[0][1], STORE[0][1], eff, func(_h, _g): return "", func(n): return Carrying.queue_most(n))
	WorksLive.lay(T, w, P, STORE, eff, [], at.keys().map(func(k): return [k, at[k], "plot " + k]), {}, book, Limits.of(book).reserves)
	return P


## One day: returns {"w", "got": pieces fetched}.
func day(d: int, step := 0.25) -> Dictionary:
	var w := work()
	LiveFish.new_day(T, d, plan(w if not behind or last_sum.is_empty() else last_sum))
	last_sum = w
	WorksLive.before(null, 0, T, book)
	T.larder = {}                                              # (their food is no matter here)
	for h in houses():
		for f in 3:
			T.shopped["%s/%d" % [h.id, f]] = true
	StockLive.settle(T, book)
	var h2 := 6.0
	while h2 < 30.0:
		h2 += step
		LiveFish.advance(T, minf(h2, 30.0))
	StockLive.follow(T, book)
	var told: Dictionary = LiveFish.close_day(T).goods
	var by: Dictionary = told.get("furniture", {})
	Records.days.get_or_add(0, []).append({"day": d, "goods": {"furniture": {"by": {"bought": int(by.get("bought", 0)), "route_out": 0}}}})
	Keeping.live(book, LiveFish.there(T))
	ok(LiveFish.balance(T).ok, "day %d: every crate is somewhere: %s" % [d, str(LiveFish.balance(T))])
	ok(int(by.get("kept_in", 0)) + int(by.get("made", 0)) + int(by.get("route_in", 0)) == int(by.get("bought", 0)) + int(by.get("kept_out", 0)), "day %d: every piece is accounted for: %s" % [d, str(by)])
	return {"w": w, "got": int(by.get("bought", 0)), "made": int(by.get("made", 0)), "left": int(by.get("kept_out", 0))}


func fresh(wood: int) -> void:
	last_sum = {}
	LiveFish.reset()
	LiveDay.forget()
	T = LiveFish.blank(0)
	LiveFish.towns[0] = T
	T["salt_book"] = {"salt": 0, "room": 0}
	book = {"id": 0, "stock": {"wood": wood}, "carry": {}}
	Records.days = {0: [{"day": 0, "goods": {}}]}


func _init() -> void:
	for C in [Coin, Trades, Records, NewTime, RealCarry, LiveFish, Households]:
		C.ready()
	RealCarry.on = true
	NewTime.on = true
	hh = Households.new()
	# 1. who wants it
	for l in 5:
		ok((Households.cfg.levels[str(l + 1)].needs as Array).has("furniture") == (l >= 2), "level %d %s furniture" % [l + 1, "wants" if l >= 2 else "does not want"])
	ok(Furniture.a_day("furniture", 12) == 3 and Furniture.a_day("furniture", 13) == 4, "twelve families want three pieces a day")
	# 2. a town of twelve such families and one maker with timber enough
	fresh(400)
	var got := []
	var made := 0
	for d in range(1, 25):
		var r := day(d)
		got.append(r.got)
		made += int(r.made)
		ok(int(r.made) <= 3, "day %d: never more than three pieces a sunrise (%d)" % [d, int(r.made)])
	print("  fetched day by day: ", got, "  made ", made, "  timber used ", 400 - int(book.stock.wood))
	var later: Array = got.slice(8)
	var sum := 0
	for n in later:
		sum += n
	ok(sum >= 44 and sum <= 48, "about three pieces a day are fetched by twelve families: %d in 16 days" % sum)
	ok(absi(400 - int(book.stock.wood) - made * 2) <= 12, "two timber a piece (%d for %d)" % [400 - int(book.stock.wood), made])
	var w := work()
	GoodsLive.join(T, w)
	ok((w.supplied.furniture as Dictionary).size() == homes and not w.supplied.furniture.has("low/0") and not w.supplied.furniture.has("h00/1"), "each family that asks has one, and nobody else: %s" % str(w.supplied.furniture.keys()))
	# 3. the walk: seen going out empty and coming home with it
	var seen := {}
	fresh(400)
	day(1)
	LiveFish.new_day(T, 2, plan(work()))
	for h in houses():
		T.shopped["%s/0" % h.id] = true
	var h2 := 6.0
	while h2 < 30.0:
		h2 += 0.02
		LiveFish.advance(T, h2)
		for ld in T.loads:
			if ld.has("piece"):
				seen[str(ld.leg) + str(ld.n)] = true
	ok(seen.has("out0") and seen.has("home1"), "a grown-up goes there and carries one home: %s" % str(seen))
	# 4. no timber: nothing is made, nobody has any; a little timber: only what it is enough for
	fresh(0)
	ok(int(day(1).made) == 0 and int(day(2).made) == 0, "no timber, no furniture")
	fresh(15)
	var few := int(day(1).made) + int(day(2).made) + int(day(3).made)
	ok(few == 6 and int(book.stock.wood) + LiveFish.there(T).get("wood", 0) == 3, "fifteen timber: six pieces; none is kept back for building (LIM1) (%d, %d)" % [few, int(book.stock.wood)])
	fresh(15)
	book["reserves"] = {"wood": 8}
	few = int(day(1).made) + int(day(2).made) + int(day(3).made)
	ok(few == 3 and int(book.stock.wood) >= 8, "with the player's own \"Keep back\" of 8: three pieces, and 8 timber stay (%d, %d)" % [few, int(book.stock.wood)])
	# 4b. LIM1: how much timber there is changes nothing: they make until 20 lie there, then rest and say so, and begin again when some were taken
	homes = 2
	for wood in [50, 400]:
		fresh(wood)
		var lies := 0
		var first := -1
		var said := ""
		for d in range(1, 30):
			var r := day(d)
			lies = maxi(lies, int(r.left))
			if first < 0 and int(r.left) >= 20:
				first = d
			for y in r.w.why:
				if str(y.get("good", "")) == "furniture" and str(y.reason) == "enough":
					said = str(y.words)
			ok(int(r.made) == mini(3, 20 - int(Records.days[0][d - 1].get("left", 0))), "%d timber, day %d: three pieces, or what is missing to 20 (%d)" % [wood, d, int(r.made)])
			Records.days[0][-1]["left"] = int(r.left)
			book.stock.wood = maxi(int(book.stock.wood), 50)
		ok(lies == 20 and first > 0, "%d timber: they stop at 20, not one more (%d lie there at the most, 20 on day %d)" % [wood, lies, first])
		ok(said == "Resting: the town holds 20 furniture, enough", "and the card says so: %s" % said)
	# 4c. LIM1: in the game the sum is a day behind the crates, and a house can have several families: still never one more than 20, and no timber is lost
	behind = true
	makers = 5
	fresh(400)
	var all_made := 0
	var most_there := 0
	var bad := []
	for d in range(1, 13):
		var r := day(d)
		all_made += int(r.made)
		bad.append_array((r.w.why as Array).filter(func(y): return str(y.good) == "furniture" and str(y.words).contains("enough") and int(y.held) < 20))
		most_there = maxi(most_there, int(r.left))
	ok(most_there == 20, "five families in one house, the sum a day behind: 20 lie there at the most (%d)" % most_there)
	ok(bad.is_empty(), "nobody says that there is enough while fewer than 20 lie there: %s" % str(bad))
	var used := 400 - int(LiveFish.there(T).get("wood", 0))      # (in the store, at his door and on the way)
	ok(used == all_made * 2, "%d timber for %d pieces, two each" % [used, all_made])
	var before := int(LiveFish.there(T).get("furniture", 0))
	book["limits"] = {"furniture": 30}
	day(13)
	ok(int(LiveFish.there(T).get("furniture", 0)) > maxi(20, before - 3), "+ : they go on the same day (%d, then %d)" % [before, int(LiveFish.there(T).get("furniture", 0))])
	behind = false
	makers = 1
	homes = 12
	# 5. the makers rest at the town's limit
	homes = 1
	fresh(400)
	book["limits"] = {"furniture": 4}
	var most := 0
	for d in range(1, 16):
		most = maxi(most, int(day(d).left))
	ok(most == 4, "with a limit of 4 no more than that lies there: %d" % most)
	book.limits = {"furniture": -1}                           # (taken off by the player)
	for d in range(16, 40):
		most = maxi(most, int(day(d).left))
	ok(most <= 9, "with the limit taken off they rest by themselves: %d lie there" % most)
	homes = 12
	# 6. rent, wealth and moving up
	var town := {"houses": [{"id": "x", "at": Vector2.ZERO, "level": 3, "home_floors": 1, "town": 0}], "services": [], "supply": {}}
	for need in Households.cfg.levels["3"].needs:
		town.supply[need] = {"x/0": "there"}
	hh.house_levels["x"] = 3
	var full: Dictionary = hh.evaluate(town)[0]
	town.supply.furniture = {}
	var without: Dictionary = hh.evaluate(town)[0]
	ok(full.wealth == without.wealth and full.band == without.band and int(without.of) == Households.cfg.levels["3"].needs.size() - 1, "a family without it is no poorer")
	ok(Coin.rent([full]) == 2 and Coin.rent([without]) == 1, "it pays a little less rent: %d, not %d" % [Coin.rent([without]), Coin.rent([full])])
	ok(int(hh.step(town)[0].level) == 3, "without it the house stays at level 3")
	town.supply.furniture = {"x/0": "there"}
	ok(int(hh.step(town)[0].level) == 4, "with it the house moves up to level 4")
	# 7. a town without a maker: what a boat brought into its store house is fetched there
	imported = true
	fresh(0)
	LiveFish._put(T, "store:0", [[5, 0, "furniture"]])
	T.count.caught = int(T.count.caught) + 5
	LiveFish._tell_n(T, "route_in", "furniture", 5)
	var came := int(day(1).got) + int(day(2).got)
	ok(came == 5, "five pieces lie in the store house: five families fetch them there (%d)" % came)
	imported = false
	# two makers, all pieces at the far one: they stay there for the families, whatever boat comes
	fresh(0)
	LiveFish._put(T, "land:m2#furniture", [[9, 0, "furniture"]])
	var two := {"landings": [{"house": "m#furniture", "good": "furniture"}, {"house": "m2#furniture", "good": "furniture"}]}
	Furniture.plan(T, {"fetch": {"furniture": [[5.0, "m", "h00", [0, 1, 2, 3, 4, 5, 6]], [50.0, "m2", "h00", [0, 1, 2, 3, 4, 5, 6]]]}}, two, func(_k, i): return "store:%d" % i)
	ok(int(two.landings[1].keep) == 7 and int(two.landings[0].keep) == 0, "seven families are due: seven of the nine at the second maker's stay (%d, %d)" % [int(two.landings[0].keep), int(two.landings[1].keep)])
	# 8. a save in the middle of the day: the same goes on as if it had not been saved
	var ends := []
	for save in [false, true]:
		fresh(200)
		day(1)
		LiveFish.new_day(T, 2, plan(work()))
		for h in houses():
			T.shopped["%s/0" % h.id] = true
		LiveFish.advance(T, 14.0)
		if save:
			LiveFish.from_save(str_to_var(var_to_str(LiveFish.to_save())))
			T = LiveFish.towns[0]
		LiveFish.advance(T, 30.0)
		ends.append(var_to_str([T.pieces, T.places, T.count]))
	ok(ends[0] == ends[1], "saved and loaded in the middle of a day: the same end")
	# 9. second round (28 Dec 2026): a family that finds no food all day (nothing on its stall, its larder empty) never went for furniture, though pieces lay ready. From the afternoon on it goes all the same;
	# when food comes while its grown-up is away it is bought when he is home, and he is never out twice at once
	Trades.cfg.trades.furniture_maker.uses["stock_from"] = 0   # (only the fetching is judged)
	for food_at in [-1.0, 15.3, 9.0]:
		fresh(0)
		LiveFish._put(T, "land:m#furniture", [[3, 0, "furniture"]])
		T.count.caught = int(T.count.caught) + 3
		var P := plan(work())
		P.places.append("stall:9")
		P.shoppers.append({"fam": "h03/0", "stall": "stall:9", "eff": 40.0, "first": true, "options": [{"stall": "stall:9", "eff": 40.0, "good": "fish"}]})
		LiveFish.new_day(T, 1, P)
		T.larder = {"h03/0": []}
		for h in houses():
			if h.id != "h03":
				T.shopped["%s/0" % h.id] = true
				(T.get_or_add("pieces", {}) as Dictionary).get_or_add("furniture", {})["%s/0" % h.id] = 1
		LiveDay.forget()
		var twice := false
		var went := -1.0
		var bought := false
		var laid := false
		var h3 := 6.0
		while h3 < 23.0:
			h3 += 0.1
			if food_at > 0.0 and h3 >= food_at and not laid:
				LiveFish._put(T, "stall:9", [[1, 1]])
				laid = true
				LiveDay.touched(T)
			LiveFish.advance(T, h3)
			var mine: Array = T.loads.filter(func(ld): return str(ld.get("fam", "")) == "h03/0")
			twice = twice or mine.size() > 1
			if went < 0.0 and mine.any(func(ld): return ld.has("piece")):
				went = h3
			bought = bought or mine.any(func(ld): return not ld.has("piece"))
		ok(T.get("pieces", {}).get("furniture", {}).has("h03/0"), "food %s: the family has its piece (it went at %.1f)" % ["never comes" if food_at < 0.0 else "comes at %.1f" % food_at, went])
		ok(bought == (food_at > 0.0) and not twice, "and its food if there is any (%s), one walk at a time" % str(bought))
		if food_at == 9.0:
			ok(went < 13.0, "a family that has its food goes at noon as before (%.1f)" % went)
	print("%s: %d checks, %d failed" % ["furniture_test", checks, fails])
	quit(1 if fails > 0 else 0)
