extends SceneTree
## Tests for coin and goals (scripts/coin.gd). Run from the repo root:
##   godot --headless --path godot -s tests/coin_test.gd

const C := preload("res://scripts/coin.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## `n` families of one band; `met` = the needs they have.
func fams(n: int, band: String, met := []) -> Array:
	var out := []
	for i in n:
		var needs := {}
		for need in ["water", "food", "fuel", "faith"]:
			needs[need] = {"met": met.has(need)}
		out.append({"house": "h%d" % i, "floor": 0, "band": band, "needs": needs})
	return out


func _init() -> void:
	C.ready()
	C.reset()
	var start := int(C.cfg.start)
	ok(C.purse == start and C.goal == 0, "a new game starts with the starting purse and the first goal")

	# 1. paying for things
	var price := C.cost("fountain")
	ok(price > 0 and C.pay("fountain") and C.purse == start - price, "a fountain costs its price")
	C.purse = price - 1
	ok(not C.pay("fountain") and C.purse == price - 1, "too little coin: nothing is bought, nothing is paid")
	ok(C.cannot_afford("fountain") != "" , "and the reason is given")
	C.purse = 0
	var back := C.refund("fountain")
	ok(back == int(floor(price * float(C.cfg.refund_share))) and C.purse == back, "taking it away gives part back")

	# 2. rent by band: richer pays more
	var R: Dictionary = C.cfg.rent
	ok(C.rent(fams(3, "poor")) == 3 * int(R.poor), "poor rent")
	ok(C.rent(fams(3, "prosperous")) > C.rent(fams(3, "getting_by")) and C.rent(fams(3, "getting_by")) > C.rent(fams(3, "poor")), "richer families pay more")

	# 3. rent days
	C.reset()
	ok(C.tick(float(R.every_seconds) * 0.5, fams(4, "getting_by")) == -1 and C.purse == start, "no rent before rent day")
	ok(C.tick(float(R.every_seconds) * 0.6, fams(4, "getting_by")) == 4 * int(R.getting_by), "rent day brings each family's rent")
	ok(C.purse == start + 4 * int(R.getting_by) - C.upkeep_town(4) and C.rent_days == 1, "into the purse, less what the town costs to run")

	# 4. the goal ladder
	C.reset()
	var G: Array = C.cfg.goals
	var g0 := int(G[0].families)
	ok(not C.goal_state(G[0], fams(g0 - 1, "poor")).done and C.goal_state(G[0], fams(g0, "poor")).done, "goal 1 is reached at its number of families")
	ok(C.check_goals(fams(g0 - 1, "poor")).is_empty() and C.goal == 0, "not yet")
	var reached: Array = C.check_goals(fams(g0, "poor"))
	ok(reached.size() == 1 and C.goal == 1 and C.purse == start + int(G[0].reward), "reaching it pays the reward and shows the next")
	var g1 := int(G[1].families)
	ok(not C.goal_state(G[1], fams(g1, "poor", ["water"])).done, "goal 2 wants both needs, not one")
	ok(C.goal_state(G[1], fams(g1, "getting_by", ["water", "food"])).done, "goal 2 with water and faith")
	var g2 := int(G[2].families)
	var mixed := fams(g2 / 2, "prosperous") + fams(g2 - g2 / 2, "getting_by")
	ok(C.goal_state(G[2], mixed).done, "goal 3: enough families, half prosperous")
	ok(not C.goal_state(G[2], fams(g2, "getting_by")).done, "goal 3 needs the prosperous half")
	ok(not C.goal_state(G[2], fams(4, "prosperous")).done, "and the number of families")
	C.goal = 1
	ok(C.check_goals(mixed.map(func(f): 
		for need in f.needs:
			f.needs[need].met = true
		return f)).size() == 2 and C.goal == G.size(), "two goals can fall at once; then the ladder is done")
	ok("Every goal" in C.panel(mixed), "the panel says so")

	print("Coin tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
