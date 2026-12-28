extends SceneTree
## O4 (28 Dec 2026), shorter and fewer freezes: what is now made only where something changed, or a little in each picture, is what it was when it was made
## all at once: the earth that closes the cuts in the hill (cut_face.gd) and the trades' day (trades.gd work_apart). And a job given up leaves no trace.
## (That the whole town is drawn the same: tests/qa/marks.gd, which needs a window. How long the game stands still: tests/qa/frozen_minutes.gd.)
##   godot --headless --path godot -s tests/less_frozen_test.gd
const Pace := preload("res://scripts/pace.gd")
const CutFace := preload("res://scripts/cut_face.gd")
const T := preload("res://scripts/trades.gd")
const WIDE := 480                        # squares side by side in the little map (three pieces of land each way)
var n := 0
var bad := 0
var got: Variant = null


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


func _init() -> void:
	_faces()
	_trades()
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)


# ---------------------------------------------------------------- the earth round the cuts

func _land(p: Vector2) -> float:
	return 6.0 + sin(p.x * 0.7) + 0.3 * p.y / 10.0


## The squares of a cut: x, y, how many to the right and down.
func _cells(r: Rect2i) -> PackedInt32Array:
	var out := PackedInt32Array()
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			out.append(y * WIDE + x)
	return out


func _map(cuts: Dictionary) -> PackedByteArray:
	var map := PackedByteArray()
	map.resize(WIDE * WIDE)
	for k in cuts:
		for c in _cells(cuts[k][0]):
			map[c] = 255
	return map


func _make(f, cuts: Dictionary, pace) -> void:
	got = null
	var me: int = pace.begin("cut")
	f.begin()
	for k in cuts:
		if not f.has(k):
			f.say(k, _cells(cuts[k][0]), cuts[k][1], WIDE)
	var done: bool = await f.make(_map(cuts), WIDE, _land, 0, pace, me)
	if done:
		f.put(null)
	got = done


## Everything that hangs there, as one number, in whatever order it was made.
func _word(f) -> int:
	var sum := 0
	for c in f.root.get_children():
		if not c.is_queued_for_deletion():
			sum += hash(var_to_str(c.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]))
	return sum


func _fresh(cuts: Dictionary) -> int:
	var f = CutFace.new()
	_make(f, cuts, Pace.new())
	var w := _word(f)
	f.root.free()
	return w


func _faces() -> void:
	var one := {11: [Rect2i(20, 20, 40, 30), 3.0], 12: [Rect2i(150, 40, 30, 30), 4.0], 13: [Rect2i(350, 350, 20, 60), 2.0]}      # (the second lies across the edge of a piece of land)
	var two := one.duplicate()
	two[14] = [Rect2i(200, 60, 12, 12), 3.5]
	var pace = Pace.new()
	var f = CutFace.new()
	_make(f, one, pace)
	ok(got == true and f.made == 3 and _word(f) != 0, "each piece of land with a cut gets its earth (%d)" % f.made)
	var w1 := _word(f)
	_make(f, one, pace)
	ok(_word(f) == w1, "asked again with nothing new it stays")
	_make(f, two, pace)
	ok(f.made == 1, "one more cut: only that piece of land is made (%d)" % f.made)
	ok(_word(f) == _fresh(two) and _word(f) != w1, "and all of it is as if made from nothing")
	_make(f, one, pace)
	ok(_word(f) == w1, "the cut taken away: as it was before")

	var slow = Pace.new()                                      # a little in each picture
	var g = CutFace.new()
	slow.share(Time.get_ticks_usec() + 300, _make.bind(g, two, slow))
	ok(got == null and g.root.get_child_count() == 0, "in a picture's share it stops half-way, and nothing of it is seen yet")
	var shares := 1
	while got == null and shares < 5000:
		slow.share(Time.get_ticks_usec() + 300)
		shares += 1
	ok(got == true and _word(g) == _fresh(two), "piece by piece it comes to the same (%d shares)" % shares)
	var three := one.duplicate()
	three.erase(11)                                            # (what cuts goes by its content: another shape has another number)
	three[21] = [Rect2i(20, 20, 40, 34), 2.5]
	slow.share(Time.get_ticks_usec() + 300, _make.bind(g, three, slow))
	slow.drop()
	ok(got == false and _word(g) == _fresh(two), "given up: what stands stays")
	_make(g, three, slow)
	ok(_word(g) == _fresh(three), "and the next time it is right all the same")
	g.forget()
	_make(g, three, slow)
	ok(g.made == 3 and _word(g) == _fresh(three), "forgotten (a new game): all of it is made anew, the same")
	f.root.free()
	g.root.free()


# ---------------------------------------------------------------- the trades' day

func _day(town: Dictionary, hh, pace) -> void:
	got = await T.work_apart(town, hh, pace, pace.begin("trades"))


func _trades() -> void:
	T.ready()
	Households.ready()
	Carrying.ready()
	var hh := Households.new()
	var pts := []
	var ys := []
	for i in 401:
		pts.append(Vector2(i, 0.0))
		ys.append(0.0)
	var houses := []
	for i in 10:
		houses.append({"id": "w%d" % i, "at": Vector2(20 + i * 6, 4.0), "y": 0.0, "home_floors": 3, "function": "woodcutter", "near": {"woods": 5.0}})
	houses.append({"id": "fisher", "at": Vector2(200, 4.0), "y": 0.0, "home_floors": 2, "function": "fishing", "near": {"woods": 5.0}})
	for i in 4:
		houses.append({"id": "b%d" % i, "at": Vector2(300 + i * 5, 4.0), "y": 0.0, "home_floors": 1, "function": "home", "near": {"woods": 5.0}})
	var services := []
	for x in [["store_house", 204.0], ["fish_stall", 320.0], ["wood_store", 390.0]]:
		services.append({"kind": x[0], "at": Vector2(x[1], -3.0), "y": 0.0})
	var ordered := 0
	for mules in [0, 1, 60]:
		for want in [0.0, 500.0]:
			var town := {"lanes": [{"pts": pts, "ys": ys}], "houses": houses, "services": services, "stock": {}, "carry": {"mules": mules, "queue": {}, "site_want": want}}
			var before := var_to_str(town)
			var whole: Dictionary = T.work(town, hh)
			ok(var_to_str(town) == before and var_to_str(T.work(town, hh)) == var_to_str(whole), "the trades' day changes nothing of what it is asked with, and is the same when asked again")
			ordered += int(T._by_phases(town, T._work(town, hh, {})))
			var pace = Pace.new()
			got = null
			pace.share(Time.get_ticks_usec() + 1, _day.bind(town, hh, pace))
			var shares := 1
			while got == null and shares < 50:
				pace.share(Time.get_ticks_usec() + 1)
				shares += 1
			ok(got != null and var_to_str(got) == var_to_str(whole), "mules %d, sites want %.0f: the same day's work in %d shares" % [mules, want, shares])
	ok(ordered > 0, "and some of those days went by what comes first (%d)" % ordered)
