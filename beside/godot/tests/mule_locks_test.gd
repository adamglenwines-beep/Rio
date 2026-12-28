extends SceneTree
## Tests for the mules plan C1 (v1.191): a mule locked to one building carries only that building's goods.
##   godot --headless --path godot -s tests/mule_locks_test.gd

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
	return {"id": id, "at": Vector2(x, 4.0), "y": 0.0, "home_floors": floors, "function": function, "near": {"woods": 5.0}}


func svc(kind: String, x: float) -> Dictionary:
	return {"kind": kind, "at": Vector2(x, -3.0), "y": 0.0}


func fish_from_store(w: Dictionary) -> int:
	var n := 0
	for st in w.stalls:
		if str(st.good) == "fish":
			n += int(st.get("from_store", 0))
	return n


func _init() -> void:
	T.ready()
	H.ready()
	Carrying.ready()
	var hh = H.new()
	var mw := float(Carrying.cfg.mule_work)

	# the rules of the tally
	var t := Carrying.start(0, 3, 0, {"s:1": 1})
	ok(is_equal_approx(float(t.mule), 2.0 * mw) and is_equal_approx(float(t.locked["s:1"]), mw), "3 mules, 1 locked: 2 roam, 1 waits at its building")
	var took := Carrying.move(t, 4, "fish", 0.0, [], -1.0, ["s:1"])
	ok(took == 4 and is_equal_approx(float(t.mule), 2.0 * mw) and float(t.locked["s:1"]) < mw and int(t.lock_did["s:1"]) == 4, "its building's load goes by the locked mule, not a roaming one")
	t = Carrying.start(0, 1, 0, {"s:1": 1})
	ok(Carrying.move(t, 4, "fish", 0.0, [], -1.0, ["s:2"]) == 0 and int(t.waiting) == 4, "a locked mule carries nothing for another building, even when idle")
	ok(Carrying.move(t, 4, "fish", 0.0, [], -1.0, ["h:9", "s:1"]) == 4, "it carries a load that ends at its building as well as one that starts there")
	t = Carrying.start(0, 2, 0, {"s:1": 5})
	ok(is_equal_approx(float(t.mule), 0.0) and int(t.lock_n["s:1"]) == 2, "no more mules are locked than the town has")
	ok(is_equal_approx(Carrying.left(Carrying.start(0, 2, 0, {"s:1": 1})), mw), "a locked mule's spare work is not counted as the town's")
	ok(is_equal_approx(Carrying.locked_left(Carrying.start(0, 2, 0, {"s:1": 1})), mw), "but it is counted with the mules (for 'X of Y busy')")

	# locking from a card: only while a mule roams free
	var book := {}
	ok(Carrying.lock(book, "s:1", 1, 3) == 1 and Carrying.lock(book, "s:1", 1, 3) == 2 and Carrying.lock(book, "h:2", 1, 3) == 1, "lock two to one building and one to another")
	ok(Carrying.lock(book, "h:2", 1, 3) == 1 and Carrying.locked_count(book) == 3, "with none left roaming, no more can be locked")
	ok(Carrying.lock(book, "s:1", -1, 3) == 1 and Carrying.lock(book, "h:2", -1, 3) == 0 and not book.mule_locks.has("h:2"), "- frees one; at none the lock is gone")
	book = {"mule_locks": {"s:1": 2, "s:gone": 1}}
	var live := Carrying.locks_live(book, {"s:1": true}, 1)
	ok(live == {"s:1": 1} and not book.mule_locks.has("s:gone"), "a lock on a building taken away is dropped, and locks shrink with the stables")

	# Adam's case: wood takes the day's carrying first, so fish waits in the store house
	var hs := []
	for i in 14:
		hs.append(house("w%d" % i, 500 + i * 6, "woodcutter", 3))   # far from the store: heavy, long hauls, and first in the day
	hs.append(house("fisher", 20, "fishing", 2))
	for i in 4:
		hs.append(house("b%d" % i, 150 + i * 5))               # buyers by the fish stall; they are the porters too
	var store := svc("store_house", 24)
	var stall := svc("fish_stall", 160)
	var sv := [store, stall, svc("wood_store", 30)]
	var base := {"lanes": [lane(0, 900)], "houses": hs, "services": sv, "stock": {}}
	Carrying.cfg.order.on = false                             # C2 (v1.193) cures this shortage by itself; the lock is tested without it
	var free: Dictionary = T.work(base, hh)
	var want := fish_from_store(free)
	ok(want > 0, "with carrying free the store house passes fish to the stall (%d)" % want)
	var w0: Dictionary = T.work(base.merged({"carry": {"mules": 3, "queue": {}}}, true), hh)
	var waits := false
	for y in w0.why:
		waits = waits or (str(y.reason) == "no_carrier" and str(y.good) == "fish")
	ok(fish_from_store(w0) < want and waits, "with 3 roaming mules the wood takes the carrying: %d of %d fish reach the stall and the rest waits for a carrier" % [fish_from_store(w0), want])
	var key := Carrying.key_service(store.at)
	var w1: Dictionary = T.work(base.merged({"carry": {"mules": 3, "queue": {}, "locks": {key: 1}}}, true), hh)
	var waits1 := false
	for y in w1.why:
		waits1 = waits1 or (str(y.reason) == "no_carrier" and str(y.good) == "fish")
	ok(fish_from_store(w1) == want and not waits1, "one mule locked to the store house: all %d fish reach the stall (%d did)" % [want, fish_from_store(w1)])
	ok(int(w1.carry.lock_did.get(key, 0)) > 0 and int(w1.carry.goods.fish.get("locked", 0)) > 0, "and the tally says the locked mule carried them")
	ok(Carrying.words(w1.carry).contains("locked to a building"), "the stable's card says a mule is locked")

	# switched off: the lock is ignored
	Carrying.cfg["locks"] = false
	var w2: Dictionary = T.work(base.merged({"carry": {"mules": 3, "queue": {}, "locks": {key: 1}}}, true), hh)
	ok(fish_from_store(w2) == fish_from_store(w0), "switched off: as with no lock")
	Carrying.cfg["locks"] = true
	Carrying.cfg.order.on = true
	var w3: Dictionary = T.work(base.merged({"carry": {"mules": 3, "queue": {}}}, true), hh)
	ok(fish_from_store(w3) == want, "with the carrying order on (C2), the fish reaches the stall with no lock at all (%d of %d)" % [fish_from_store(w3), want])
	print("Mule lock tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
