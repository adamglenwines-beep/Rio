extends SceneTree
## HELP1 v2 (3 Jan 2027): the rules of the four hints that never came up in a played game (hints.gd: homes, far, steps, grow), on a made-up town of a few houses. With a real town and a real window: tests/qa/hints_later.gd.
##   godot --headless --path godot -s tests/hints_later_test.gd
var bad := 0
var n := 0


func check(yes: bool, what: String) -> void:
	print("%s %s" % ["ok:   " if yes else "WRONG:", what])
	n += 1
	bad += 0 if yes else 1


class Ramps0:
	func is_ramp(_li: int, _i: int) -> bool:
		return false


class Stairs0:
	var at := Vector2.INF                                       # a flight of his own stands here
	func over(a: Vector2, b: Vector2) -> bool:
		return a.distance_to(at) < 1.1 and b.distance_to(at) < 1.1


class Town:                                                    # as much of the field as the rules ask
	var tool := "select"
	var land := "island"
	var picker = null
	var picked = null
	var game_ui = null
	var place_kind := ""
	var drawing := []
	var plots := {"paths": [1], "houses": [], "lines": []}
	var services := []
	var fams_by := {}
	var house_town := {}
	var lane_ys := []
	var prices := {}
	var flat := {}                                              # ways a cart can take
	var _stairs := Stairs0.new()
	var _ramps := Ramps0.new()
	func house_id(h: Dictionary) -> String: return str(h.id)
	func service_order() -> Array: return ["shrine", "wood_store", "fish_stall"]
	func town_has_carts(_t: int) -> bool: return true
	func late(_a: Vector2, _b: Vector2) -> bool: return false
	func _cart_way(a: Vector2, b: Vector2) -> bool: return flat.has([a, b])
	func track_way(a: Vector2, b: Vector2) -> PackedVector2Array: return PackedVector2Array([a, b])      # (two points only, as across an open stretch)
	func live_spot(key: String, _T: Dictionary): return {"store:0": Vector2(0, 0), "stall:1": Vector2(40, 0), "stall:2": Vector2(0, 40)}.get(key)
	func ramps(): return _ramps
	func stairs(): return _stairs
	func upgrade_price(id: String, _level: int) -> Dictionary: return prices[id]


func house(id: String, at: Vector2, use := "home") -> Dictionary:
	return {"id": id, "m": at, "use": use, "kind": "row", "town": 0, "floors": 2, "near": {"woods": 5.0}}


func at_all(H: Dictionary) -> Array:
	return (H.get("at", {}) as Dictionary).get("maps", []).map(func(e): return e[0])


func _init() -> void:
	Hints.ready()
	WhyGo.ready()
	GameUI.ready()
	Households.ready()
	Trades.ready()
	Towns.on = true
	Towns.reset_books()
	Play.ready()
	LiveFish.ready()
	var f := Town.new()
	f.plots.houses = [house("a", Vector2(1, 1)), house("b", Vector2(20, 1)), house("c", Vector2(60, 1))]
	for h in f.plots.houses:
		f.house_town[h.id] = 0
	_far(f)
	_grow(f)
	_steps(f)
	_homes(f)
	print("Hints later test: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)


func fam(id: String, needs: Dictionary) -> Dictionary:
	return {"house": id, "needs": needs}


func _far(f) -> void:
	var near := {"met": true, "effort": 50.0, "reach": 180.0}
	var long := {"met": false, "effort": 181.0, "reach": 180.0}
	var none := {"met": false, "effort": INF, "reach": 180.0}
	f.fams_by = {0: [fam("a", {"faith": near}), fam("b", {"faith": none}), fam("c", {"faith": near})]}
	check(Hints._far(f, 0).is_empty(), "far: near enough, or no way at all: nothing is said")
	f.fams_by = {0: [fam("a", {"faith": near, "fuel": long}), fam("b", {"faith": long}), fam("c", {"faith": long})]}
	var H := Hints._far(f, 0)
	check(at_all(H) == [Vector2(20, 1), Vector2(60, 1)], "far: every house that has too far to go to the same thing may be shown, not only the first: %s" % str(at_all(H)))
	check(str(H.get("pic")) == "shrine" and Hints.words("far", H).contains(WhyGo.place_name("shrine")), "far: of two things the one that most lack: '%s'" % Hints.words("far", H))
	f.services = [{"kind": "shrine", "at": Vector2(40, 1), "town": 0}]
	check(Hints._far(f, 0).get("step") == "steep", "far: 20 m off, but 181 to walk: it is the climb, as the goal box says: '%s'" % Hints.words("far", Hints._far(f, 0)))
	f.services[0].at = Vector2(200, 1)
	check(Hints._far(f, 0).get("step") == "spot", "far: 140 m and more off: too far")
	f.services = []


func _grow(f) -> void:
	var book := Towns.book(0)
	book["stock"] = {"wood": 2, "stone": 2}
	book["purse"] = 20
	var price := {"cost": {"wood": 2, "stone": 2}, "coin": 15, "short": ""}
	f.prices = {"a": price, "b": price.merged({"cost": {"wood": 2, "stone": 2, "lime": 1}}, true), "c": price}
	Upgrades.ready = {"a": {"level": 2, "n": 1}, "b": {"level": 2, "n": 1}, "c": {"level": 2, "n": 1}}
	check(at_all(Hints._grow(f, 0)) == [Vector2(1, 1), Vector2(60, 1)], "grow: every house that is ready and can be paid, not the one that lacks lime: %s" % str(at_all(Hints._grow(f, 0))))
	book.purse = 14
	check(Hints._grow(f, 0).is_empty(), "grow: the builders' coin is missing: nothing is said")
	book.purse = 20
	f.prices.a = price.merged({"short": "needs a free gozzo"}, true)
	f.prices.c = f.prices.a
	check(Hints._grow(f, 0).is_empty(), "grow: a fishing house without its boat: nothing is said")
	Upgrades.ready = {}


func _steps(f) -> void:
	var pts := PackedVector2Array()
	var ys := PackedFloat32Array()
	for x in 41:                                                # a lane that climbs on steps from 25 to 30 m
		pts.append(Vector2(x, 0))
		ys.append(clampf(x - 25.0, 0.0, 5.0) * 0.5)
	f.plots.lines = [{"pts": pts, "cart": false}]
	f.lane_ys = [ys]
	LiveFish.towns = {0: {"plan": {"spots": {"heap": Vector2.ZERO}, "links": [{"from": "store:0", "to": "stall:1", "eff": 60.0, "cart": false, "goods": ["fish"]}], "landings": []}}}
	check(at_all(Hints._steps(f, 0)) == [Vector2(25, 0)], "steps: from a store house to a stall, where they begin: %s" % str(at_all(Hints._steps(f, 0))))
	f.flat = {[Vector2(0, 0), Vector2(40, 0)]: true}
	check(Hints._steps(f, 0).is_empty(), "steps: a cart can go another way: nothing is said")
	f.flat = {}
	f.plots.lines[0].cart = true
	check(Hints._steps(f, 0).is_empty(), "steps: no steps on that way (only too steep): nothing is said of steps")
	LiveFish.towns[0].plan.links = []
	LiveFish.towns[0].plan.landings = [{"house": "a", "at": Vector2(0, 0), "to": "stall:2", "eff": 50.0}]
	f._stairs.at = Vector2(0, 20)
	var S := at_all(Hints._steps(f, 0))
	check(S.size() == 1 and (S[0] as Vector2).distance_to(Vector2(0, 20)) <= 1.0, "steps: from a boat's landing, over stairs he has put there himself: %s" % str(S))
	LiveFish.towns = {}


## The town wants wood and has none; the goal box knows who could bring it, a family with another work too.
func _homes(f) -> void:
	Play.homes = {}
	Play.arrived = 1
	var lack := {"need": {"wood": [0, 2]}, "waits": false, "go": {"do": "work", "use": "woodcutter", "tid": 0}}
	for h in f.plots.houses:
		h.use = "fishing"
	f.tool = "use"
	var row := {"id": "homes", "go": {"do": "use", "use": "woodcutter", "at": Vector2(20, 1)}}
	var got: Dictionary = Hints.needs(f, [row], lack).get("homes", {})
	check(got.get("at", {}).get("map") == Vector2(20, 1) and str(got.get("pic")) == "wood", "homes: nobody free, so the family whose work can be changed: %s" % str(got))
	check(not Hints.needs(f, [], lack.merged({"waits": true}, true)).has("homes"), "homes: somebody cuts wood already: nothing is said")
