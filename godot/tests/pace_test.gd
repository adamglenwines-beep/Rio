extends SceneTree
## V3 (25 Dec 2026), shorter freezes: work done in pieces ends as it would in one go, or gives up without a trace; the marks of the towns; a drawn shape
## is planned the quick way as it was the long way; an autosave written beside the game is the same as one by hand.
## (That the whole town drawn by the marks is the town drawn afresh: tests/qa/marks.gd, which needs a window.)
##   godot --headless --path godot -s tests/pace_test.gd
const Pace := preload("res://scripts/pace.gd")
const TownMarks := preload("res://scripts/town_marks.gd")
const P := preload("res://scripts/play.gd")
const Pl := preload("res://scripts/plots.gd")
const D := preload("res://scripts/plot_draw.gd")
var n := 0
var bad := 0
var shown := []                          # what the work has "put in the picture"


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


func _init() -> void:
	_pieces()
	_marks()
	_plans()
	_saves()
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)


# ---------------------------------------------------------------- pieces

func _work(pace, upto: int) -> void:
	var me: int = pace.begin("sum")
	var mine := []
	for i in upto:
		if pace.over() and await pace.gone("sum", me):
			return
		OS.delay_usec(200)
		mine.append(i * i)
	shown = mine


func _pieces() -> void:
	var all := range(40).map(func(i): return i * i)
	var pace = Pace.new()
	_work(pace, 40)
	ok(shown == all, "asked outside a frame it is done at once")
	shown = []
	pace.share(Time.get_ticks_usec() + 1000, _work.bind(pace, 40))
	ok(shown.is_empty(), "in a frame's share it stops when its time is up, and shows nothing yet")
	var shares := 1
	while shown.is_empty() and shares < 100:
		pace.share(Time.get_ticks_usec() + 1000)
		shares += 1
	ok(shown == all and shares > 3, "piece by piece it comes to the same (%d shares)" % shares)
	pace.share(Time.get_ticks_usec() + 1000)
	ok(shown == all, "a share with nothing waiting does nothing")
	shown = []
	pace.share(Time.get_ticks_usec() + 1000, _work.bind(pace, 40))
	pace.share(Time.get_ticks_usec() + 1000, _work.bind(pace, 20))   # begun again for something else
	for i in 60:
		pace.share(Time.get_ticks_usec() + 1000)
	ok(shown == all.slice(0, 20), "begun again, the first one gives up")
	shown = []
	pace.share(Time.get_ticks_usec() + 1000, _work.bind(pace, 40))
	pace.drop()
	for i in 60:
		pace.share(Time.get_ticks_usec() + 1000)
	ok(shown.is_empty(), "dropped, it leaves nothing")
	pace.share(Time.get_ticks_usec() + 1000, _work.bind(pace, 40))
	pace.share(0)
	ok(shown == all, "whoever cannot wait gets the rest in one go")
	shown = []
	Pace.old = true
	pace.share(Time.get_ticks_usec() + 1000, _work.bind(pace, 40))
	Pace.old = false
	ok(shown == all, "--wholetown: all in one go, as before")


# ---------------------------------------------------------------- marks

func _marks() -> void:
	Households.ready()
	Towns.ready()
	Uses.ready()
	P.ready()
	var f := PlotField.new()
	var tm = TownMarks.new(f)
	ok(not tm.same("lanes", 0, 5), "what was never drawn is drawn")
	tm.done("lanes", 0, 5)
	ok(tm.same("lanes", 0, 5), "drawn from the same it stays")
	ok(not tm.same("lanes", 0, 6) and not tm.same("lanes", 1, 5) and not tm.same("yards", 0, 5), "another reason, island or step does not")
	f._f2_checking = true
	ok(not tm.same("lanes", 0, 5), "the picture check draws it all")
	f._f2_checking = false
	var top := Node3D.new()
	for k in 2:
		TownMarks.hang(top, k, Node3D.new())
	var first := top.get_child(0)
	var other := top.get_child(1)
	TownMarks.hang(top, 0, Node3D.new())
	ok(first.is_queued_for_deletion() and not first.visible and not other.is_queued_for_deletion(), "a new piece takes the old one's place, the other island's stays")
	tm.done("lanes", 1, 7)
	tm.by = {1: {}}
	tm.sweep("lanes", top)
	ok(top.get_children().filter(func(c): return not c.is_queued_for_deletion()) == [other], "an island with nothing left has no piece either")
	ok(not tm.same("lanes", 0, 5) and tm.same("lanes", 1, 7), "nor a mark")
	tm.forget("lanes")
	ok(not tm.same("lanes", 1, 7), "forgotten: drawn again")
	top.free()
	f.free()


# ---------------------------------------------------------------- plans

func _plan(pl, poly: PackedVector2Array) -> Array:
	pl.zone_only = true
	pl.zone_slack = 0.3
	pl.zones = [{"poly": poly, "holes": [], "face": {}}]
	pl.fixed = P.fixed_list() + D.fixed_extra(P.fixed)
	pl.generate()
	return pl.houses.filter(func(h): return not h.has("pid") and not h.has("of_pid") and not bool(h.get("fixed_plot", false)))


func _plans() -> void:
	P.reset()
	D.ready()
	D.reset()
	var pl = Pl.new()
	pl.paths.clear()
	pl.add_path([Vector2(0, 0), Vector2(45, 4), Vector2(90, 0)], false)
	pl.add_path([Vector2(45, 4), Vector2(50, 40), Vector2(44, 80)], false)
	pl.add_path([Vector2(0, 38), Vector2(50, 40), Vector2(96, 44)], false)
	pl.keep_out = [PackedVector2Array([Vector2(20, -14), Vector2(28, -14), Vector2(28, -4), Vector2(20, -4)])]
	var rng := RandomNumberGenerator.new()
	rng.seed = 331
	var made := 0
	var shapes := 0
	var differ := 0
	for i in 26:
		var a := Vector2(rng.randf_range(0, 90), rng.randf_range(-12, 74))
		var w := rng.randf_range(12, 34)
		var d := rng.randf_range(9, 18)
		var ax := Vector2.from_angle(rng.randf_range(-0.3, 0.3))
		var poly := PackedVector2Array([a, a + ax * w, a + ax * w + ax.orthogonal() * -d, a + ax.orthogonal() * -d])
		var quick := _plan(pl, poly).map(func(h): return h.duplicate(true))
		Pace.old = true
		var long := _plan(pl, poly)
		Pace.old = false
		var box := Rect2(a, Vector2.ZERO)
		for q in poly:
			box = box.expand(q)
		# (pockets are filled wherever they are found, the long way: those out of the shape belong to no shape and were thrown away)
		var near := func(h) -> bool: return box.grow(1.0).has_point(h.c)
		var x: Array = quick.filter(near).map(func(h): return [h.poly, h.get("kind"), h.get("yaw"), h.get("faces"), h.get("owner", -1) >= 0])
		var y: Array = long.filter(near).map(func(h): return [h.poly, h.get("kind"), h.get("yaw"), h.get("faces"), h.get("owner", -1) >= 0])
		if var_to_str(x) != var_to_str(y):
			differ += 1
			print("  shape %d: %d houses the quick way, %d the long way" % [i, x.size(), y.size()])
		if quick.is_empty():
			continue
		shapes += 1
		var zid := D.add_zone([], {"poly": poly, "holes": [], "at": box.get_center()}, 0)
		for h in quick:                                        # they stay, and the next shape is planned round them
			if h.kind == "annex":
				continue
			made += 1
			var pid := D.new_pid(zid)
			h["pid"] = pid
			h["zone"] = zid
			h["hand"] = true
			h["annexes"] = []
			D.zones[zid].houses[pid] = h
		D.zones[zid]["had"] = true
	ok(differ == 0, "a drawn shape gets the same houses the quick way (%d of 26 differ)" % differ)
	ok(shapes >= 8 and made >= 25, "and it was tried on enough: %d shapes with %d houses" % [shapes, made])


# ---------------------------------------------------------------- saves

func _saves() -> void:
	var f := PlotField.new()
	SaveGame.collect(f)                                       # (the first time it also opens the town's book)
	var d: Dictionary = SaveGame.collect(f)
	var c: Dictionary = SaveGame.collect(f, true)
	for x in [d, c]:                                           # (the hour it was written)
		x.erase("when")
	ok(var_to_str(SaveGame._clean(c)) == var_to_str(d), "what is copied for the autosave is what a save by hand holds")
	SaveGame._write("user://pace_test.txt", c)
	ok(str_to_var(FileAccess.get_file_as_string("user://pace_test.txt")) is Dictionary, "and it can be read back")
	DirAccess.remove_absolute("user://pace_test.txt")
	SaveGame.save_aside(f, "pace_test")
	var p := SaveGame.path("pace_test")                        # (whoever asks for the file waits until it is written)
	ok(SaveGame._writing == -1 and FileAccess.file_exists(p) and str_to_var(FileAccess.get_file_as_string(p)) is Dictionary, "whoever asks for the file finds it whole")
	DirAccess.remove_absolute(p)
	f.free()
