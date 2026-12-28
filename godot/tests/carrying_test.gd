extends SceneTree
## C1 as it is since O11 step 8: what a stable and a shed hold, what a good weighs, which mules belong to one building; and that the day's plan of a town does not depend on who carries.
##   godot --headless --path godot --script res://tests/carrying_test.gd

const T := preload("res://scripts/trades.gd")
const H := preload("res://scripts/households.gd")
var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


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
	Carrying.ready()
	var hh = H.new()
	ok(Carrying.is_stable("mule_stable") and Carrying.stable_mules("small_mule_stable") == 1 and Carrying.carts(2) == 2 * int(Carrying.cfg.carts_per_shed), "stables and sheds")
	ok(Carrying.weight("stone") > Carrying.weight("fish") and Carrying.queue_most(4) == 4 * int(Carrying.cfg.queue_days), "stone weighs more than fish; so many days' making may lie at a maker's")
	# mules given to one building (mules plan C1): only while a mule roams free
	var book := {}
	ok(Carrying.lock(book, "mule", "s:1", 1, 3) == 1 and Carrying.lock(book, "mule", "s:1", 1, 3) == 2 and Carrying.lock(book, "mule", "h:2", 1, 3) == 1, "lock two to one building and one to another")
	ok(Carrying.lock(book, "mule", "h:2", 1, 3) == 1 and Carrying.locked_count(book) == 3, "with none left roaming, no more can be locked")
	ok(Carrying.lock(book, "mule", "s:1", -1, 3) == 1 and Carrying.lock(book, "mule", "h:2", -1, 3) == 0 and not Carrying.locks(book).has("h:2") and Carrying.locks(book, "cart").is_empty(), "- frees one; at none the lock is gone")
	book = {"locks": {"mule": {"s:1": 2, "s:gone": 1}}}
	Carrying.drop_locks(book, "mule", {"s:1": true}, 1)
	ok(Carrying.locks(book) == {"s:1": 1}, "a lock on a building taken away is dropped, and locks shrink with the stables: %s" % str(Carrying.locks(book)))
	# the day is a plan: what is made and sold is the same with many carriers and with none
	var hs := [house("q", 20, "quarry", 3), house("f", 40, "fishing", 3), house("p1", 160), house("p2", 166), house("p3", 172)]
	var town := {"lanes": [lane(0, 400)], "houses": hs, "services": [svc("store_house", 60), svc("fish_stall", 150)], "stock": {}}
	var words := []
	for c in [{"mules": 0, "queue": {}}, {"mules": 6, "carts": 2, "queue": {}}]:
		var w: Dictionary = T.work(town.merged({"carry": c}), hh)
		ok(int(w.carry.mules) == int(c.mules) and int(w.carry.porters) == 2, "who there is: %s" % str(w.carry))
		w.erase("carry")
		words.append(var_to_str(w))
	var free: Dictionary = T.work(town, hh)
	ok(not free.has("carry") and int(free.made.stone) > 0, "%d stone made" % int(free.made.stone))
	ok(words[0] == words[1] and words[0] == var_to_str(free), "carriers change nothing of what is made, sold and wanted")
	print("Carrying tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
