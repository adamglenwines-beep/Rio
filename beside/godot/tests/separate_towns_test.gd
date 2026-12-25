extends SceneTree
## Tests for F1 (weekend run): towns truly separate. Each town has its own purse, stock, goals
## and arrivals; a plot keeps the town it was approved for. Run from the repo root:
##   godot --headless --path godot -s tests/separate_towns_test.gd

const T := preload("res://scripts/towns.gd")
const C := preload("res://scripts/coin.gd")
const P := preload("res://scripts/play.gd")
const F := preload("res://scripts/founding.gd")
const TR := preload("res://scripts/trades.gd")
const H := preload("res://scripts/households.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func plot(x: float, seed: int) -> Dictionary:
	var m := Vector2(x, 0)
	return {"kind": "house", "m": m, "c": m + Vector2(0, 4), "poly": [m + Vector2(-3, 0), m + Vector2(3, 0), m + Vector2(3, 8), m + Vector2(-3, 8)], "floors": 3, "seed": seed, "key": "k%d" % seed}


func fam(band: String, needs := {}) -> Dictionary:
	return {"band": band, "needs": needs}


func _init() -> void:
	C.reset()
	P.reset()
	TR.ready()
	# --- books
	ok(T.ids() == [0] and C.purse == int(C.cfg.start), "a new game: one book, with the starting purse")
	var a := T.open_book(Vector2(0, 0), "Alba", true)
	ok(a == 0 and str(T.book(0).name) == "Alba" and int(T.book(0).purse) == int(C.cfg.start), "the first well takes book 0 and keeps the purse")
	var b := T.open_book(Vector2(200, 0), "Bruna", false, a)
	ok(b != a and not bool(T.book(b).founded) and int(T.book(b).purse) == 0, "a later well gets a new, empty book, not founded yet")
	ok(T.ids() == [0] and T.ids(false).size() == 2, "a town being founded is not yet counted among the towns")
	F.found(T.book(b), 2)
	ok(T.ids().size() == 2, "founded: two towns")
	# --- separate purses
	var p0 := int(T.book(a).purse)
	T.book(b).purse = 100
	ok(C.pay("shrine", b) and int(T.book(b).purse) == 100 - C.cost("shrine") and int(T.book(a).purse) == p0, "paying from one town's purse leaves the other's alone")
	T.book(b).purse = 0
	ok(C.cannot_afford("shrine", b) != "" and C.cannot_afford("shrine", a) == "", "a poor town cannot buy with its rich neighbour's coin")
	# --- separate stock
	T.book(a).stock["stone"] = 9
	ok(C.cannot_afford("chapel", b) != "", "one town's stone does not count for the other")
	TR.day({"made": {"stone": 4}, "stores": [1]}, b)
	ok(int(T.book(b).stock.get("stone", 0)) == 4 and int(T.book(a).stock.stone) == 9, "what a town's quarries cut goes into its own stock")
	T.active = b
	ok(int(TR.stock.get("stone", 0)) == 4 and C.purse == 0, "the plain names read the town that is shown")
	T.active = a
	ok(int(TR.stock.get("stone", 0)) == 9, "and follow when another town is shown")
	# --- separate rent and upkeep
	T.book(a).purse = 10
	T.book(b).purse = 10
	T.book(a).kept = ["shrine"]
	T.book(b).kept = []
	C.rent_day([fam("prosperous"), fam("prosperous"), fam("getting_by")], a)
	C.rent_day([fam("poor")], b)
	ok(int(T.book(a).last_rent) == 2 * int(C.cfg.rent.prosperous) + int(C.cfg.rent.getting_by) and int(T.book(b).last_rent) == int(C.cfg.rent.poor), "each town collects rent from its own families")
	ok(int(T.book(a).last_upkeep) == C.upkeep(["shrine"]) + C.upkeep_town(3) and int(T.book(b).last_upkeep) == C.upkeep_town(1), "and pays upkeep for its own buildings")
	ok(int(T.book(a).purse) == 10 + int(T.book(a).last_rent) - int(T.book(a).last_upkeep) and int(T.book(b).purse) == 10 + int(T.book(b).last_rent), "each purse moves by its own sums")
	ok(int(T.book(a).rent_days) == 1 and int(T.book(b).rent_days) == 1, "each book counts its rent days")
	# --- separate goals
	ok(C.goals_of(a) == C.cfg.goals and C.goals_of(b) == C.cfg.goals_later and C.cfg.goals_later.size() >= 3, "the first town has the first list of goals, a later town its own list")
	var many := []
	for i in int(C.cfg.goals_later[0].families):
		many.append(fam("poor"))
	var pb := int(T.book(b).purse)
	var got := C.check_goals(many, b)
	ok(got.size() == 1 and int(T.book(b).goal) == 1 and int(T.book(a).goal) == 0, "reaching a goal in one town moves only that town's list on")
	ok(int(T.book(b).purse) == pb + int(C.cfg.goals_later[0].reward), "and its reward goes to that town's purse")
	# --- plots keep their town; arrivals are per town
	var plan := []
	for i in 4:
		plan.append(plot(10.0 + i * 8.0, i + 1))
	for i in 4:
		plan.append(plot(190.0 + i * 8.0, i + 11))
	var who := func(h: Dictionary) -> int: return b if (h.m as Vector2).x > 100.0 else a
	for h in plan:
		P.brush(plan, h.c, 1.0, true, who)
	ok(P.plot_town(plan[0]) == a and P.plot_town(plan[5]) == b, "an approved plot remembers the town it was approved for")
	P.origins = {b: Vector2(200, 0)}
	var r := P.settle(plan, Vector2.ZERO, func(_h): return 1, {a: 3, b: 1})
	ok(P.families(a) == 3 and P.families(b) == 1, "families who come to a town settle on that town's plots")
	ok(int(P.room_by[a]) == 1 and int(P.room_by[b]) == 3, "each town has its own free places")
	r = P.settle(plan, Vector2.ZERO, func(_h): return 1, {a: 3})
	ok(P.families(a) == 4 and int(P.waiting_by[a]) == 2 and P.families(b) == 1, "a full town's families wait; they do not spill into the other town")
	var town_before := {}
	for h in r.houses:
		town_before[P.plot_id(h)] = int(h.town)
	# a third town is founded right beside the first: nothing of the first town changes hands
	var c := T.open_book(Vector2(30, 0), "Cala", false, a)
	F.found(T.book(c), 0)
	P.origins[c] = Vector2(30, 0)
	r = P.settle(plan, Vector2.ZERO, func(_h): return 1, {})
	var moved := 0
	for h in r.houses:
		if int(h.town) != int(town_before[P.plot_id(h)]):
			moved += 1
	ok(moved == 0 and P.families(a) == 4 and P.families(c) == 0, "founding a new town next door leaves every house in the town it joined")
	# --- arrivals: each town's own pace from its own needs
	ok(P.arrival_seconds(10, 1.0, "slow") < P.arrival_seconds(10, 0.0, "slow"), "a well-served town draws families faster than a badly served one")
	# --- the towns' days are separate and can be put together for drawing
	H.ready()
	var hh := H.new()
	var lanes := [{"pts": [Vector2(0, 0), Vector2(40, 0)], "ys": [0.0, 0.0], "closed": false}, {"pts": [Vector2(200, 0), Vector2(240, 0)], "ys": [0.0, 0.0], "closed": false}]
	var h1 := [{"id": "f1", "at": Vector2(5, 2), "y": 0.0, "home_floors": 1, "function": "fishing", "town": a, "near": {}}, {"id": "s1", "at": Vector2(12, 2), "y": 0.0, "home_floors": 1, "function": "home", "town": a}, {"id": "e1", "at": Vector2(20, 2), "y": 0.0, "home_floors": 1, "function": "home", "town": a}]
	var h2 := [{"id": "e2", "at": Vector2(210, 2), "y": 0.0, "home_floors": 1, "function": "home", "town": b}, {"id": "s2", "at": Vector2(220, 2), "y": 0.0, "home_floors": 1, "function": "home", "town": b}]
	var sv1 := [{"kind": "fish_stall", "at": Vector2(10, -2), "y": 0.0, "town": a}]
	var sv2 := [{"kind": "fish_stall", "at": Vector2(215, -2), "y": 0.0, "town": b}]
	var w1: Dictionary = TR.work({"lanes": lanes, "houses": h1, "services": sv1}, hh)
	var w2: Dictionary = TR.work({"lanes": lanes, "houses": h2, "services": sv2}, hh)
	ok(w1.fed.has("e1/0") and not w2.fed.has("e2/0") and int(w2.stalls[0].stock) == 0, "fish caught in one town feeds that town only: the other town's stall stays empty")
	var all: Dictionary = TR.merge([[w1, [0]], [w2, [1]]])
	ok(all.stalls.size() == 2 and int(all.stalls[0].service) == 0 and int(all.stalls[1].service) == 1, "put together, each stall points at its own place in the full list")
	ok(all.fed.has("f1/0") and all.fed.has("e1/0") and not all.fed.has("e2/0") and int(all.caught) == int(w1.caught), "and the island's totals are the towns' added up")
	# households: a service of one town does not serve the other's houses
	var fams: Array = hh.evaluate({"lanes": [{"pts": [Vector2(0, 0), Vector2(20, 0), Vector2(40, 0), Vector2(60, 0)], "ys": [0.0, 0.0, 0.0, 0.0], "closed": false}], "houses": [{"id": "x", "at": Vector2(5, 2), "y": 0.0, "home_floors": 1, "town": a}, {"id": "y", "at": Vector2(50, 2), "y": 0.0, "home_floors": 1, "town": b}],
		"services": [{"kind": "shrine", "at": Vector2(30, -2), "y": 0.0, "town": a}]})
	ok(bool(fams[0].needs.faith.met) and not bool(fams[1].needs.faith.met), "a shrine serves its own town's families, not the neighbours' (even with a lane between)")
	fams = hh.evaluate({"lanes": [{"pts": [Vector2(0, 0), Vector2(20, 0), Vector2(40, 0), Vector2(60, 0)], "ys": [0.0, 0.0, 0.0, 0.0], "closed": false}], "houses": [{"id": "x", "at": Vector2(5, 2), "y": 0.0, "home_floors": 1, "town": a}],
		"services": [{"kind": "shrine", "at": Vector2(30, -2), "y": 0.0, "town": b}]})
	ok(not bool(fams[0].needs.faith.met), "even when the other town has no houses yet")
	# --- names and the switch
	ok(T.name_for(Vector2(1, 1), [{"at": Vector2(0, 0), "label": "Porto"}], 2) == "Porto" and T.name_for(Vector2(500, 0), [{"at": Vector2(0, 0), "label": "Porto"}], 2) == "Town 2", "a town takes the name of the place it stands at, or a number")
	T.active = a
	var seen := {}
	for i in T.ids().size():
		seen[T.next_active()] = true
	ok(seen.size() == T.ids().size() and T.active == a, "the switch goes round every town and back")
	ok(T.nearest_id(Vector2(190, 0), [{"kind": "fountain", "at": Vector2(0, 0), "town": a}, {"kind": "fountain", "at": Vector2(200, 0), "town": b}]) == b, "the camera's town is the one whose well is nearest")
	C.reset()
	P.reset()
	print("Separate towns tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
