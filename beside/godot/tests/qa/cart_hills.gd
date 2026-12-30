extends RefCounted
## BAKE1 (29 Dec 2026): in a real town, with all that stands in it: the map for the Cart road rules, begun with the ready-made hills, against one worked out for the whole of every island as it stands.
## Looked at after opening, with a new terrace, that one higher and lower, a piazza higher, the terrace gone, and saved and loaded. How long after opening the hills and the squares are there.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=<slot> --qa=res://tests/qa/cart_hills.gd      (--nohills: with the sums, to compare the times)
## Prints one line a look and "Cart hills: N looked at, M wrong".

const Walls := preload("res://tests/qa/player_terraces.gd")
const SLOT := "cart_hills_test"
static var kept := {}                    # (the script is started again after the load)
var m
var f: PlotField
var seen := 0
var bad := 0


func _frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


## Every island: the map as the game has it, beside the whole island worked out by the sums with everything that stands on it.
func _look(what: String) -> void:
	var words := []
	for i in Island.isles.size():
		var M := CartRoads.map(i)
		var n: int = M.n
		var c := CartRoads._bare(i)
		var halves := [Rect2i(0, 0, n, n / 2), Rect2i(0, n / 2, n, n - n / 2)]      # (two, so that it does not go the short way of the bare hill)
		for r in halves:
			CartRoads._shown(i, c, r)
		for r in halves:
			CartRoads._work_out(i, c, r, CartRoads._raised(i, c, r))
		var other := 0
		var off := 0.0
		for q in n * n:
			other += int(M.cls[q] != c.cls[q])
			off = maxf(off, maxf(absf(M.hs[q] - c.hs[q]), absf(M.slope[q] - c.slope[q])))
		seen += 1
		var wrong: bool = other > 0 or off > 0.0001 or M.h != c.h
		bad += int(wrong)
		words.append("%s %d things built, %d classes other, %.7f off%s" % [Island.isles[i].name, M.built.size(), other, off, " WRONG" if wrong else ""])
	print("Cart hills, %s: %s" % [what, "; ".join(words)])


func run(main) -> void:
	m = main
	f = m.field
	m.get_viewport().disable_3d = true
	Play.cfg["autosave"] = false
	PlotField.spread = true                                   # as in play
	if kept.is_empty():
		var t0 := Time.get_ticks_msec()
		var first := 0
		while Time.get_ticks_msec() - t0 < 60000 and CartRoads._maps.is_empty() and CartRoads._jobs.is_empty():
			await _frames(1)
		first = Time.get_ticks_msec()
		while not range(Island.isles.size()).all(func(i): return CartRoads.there(i)):
			await _frames(1)
		var hills := Time.get_ticks_msec() - first
		while CartShade._known.size() < Island.isles.size() and Time.get_ticks_msec() - t0 < 90000:
			await _frames(1)
		print("Cart hills: begun %d ms after the town was there; the hills there after %d ms more, the squares of the shading after %d" % [first - t0, hills, Time.get_ticks_msec() - first])
	_look("saved and loaded" if not kept.is_empty() else "opened")
	if not kept.is_empty():
		print("Cart hills: %d looked at, %d wrong" % [seen + int(kept.seen), bad + int(kept.bad)])
		m.get_tree().quit(1 if bad + int(kept.bad) > 0 else 0)
		return
	var w := {}
	for s in f.services:                                      # a wall somewhere round the town
		for k in 24:
			w = Walls.build(f, (s.at as Vector2) + Vector2.from_angle(TAU * k / 12.0) * (24.0 if k < 12 else 40.0), 18.0)
			if not w.is_empty():
				break
		if not w.is_empty():
			break
	if w.is_empty():
		print("Cart hills: FAIL: no place for a terrace")
		bad += 1
	else:
		await _frames(5)
		_look("a new terrace")
		for high in Terraces.heights():
			var plan := Terraces.at_height(w, high, Callable())
			if high == Terraces.high_of(w) or not plan.ok:
				continue
			var n := Terraces.begin_again(w, plan, {"laying": {"was": 0.5, "t0": HarbourSite.now(), "secs": 1e6, "far_end": false}})
			Terraces.grow(n, 0.5)
			await _frames(3)
			_look("half way to %.1f m" % high)
			w = Terraces.finish(n).wall
			await _frames(3)
			_look("%.1f m high" % high)
	for s in f.services:
		if s.has("pad_y") and Towns.has_piazza(str(s.kind)):
			Towns.book(int(s.get("town", 0))).stock["stone"] = 9999
			if f.nudge_piazza(s, true) == "" or f.nudge_piazza(s, false) == "":
				await _frames(5)
				_look("a piazza at another height")
				break
	if not w.is_empty():
		f.save_game(SLOT)                                      # (one to come back to, with the new terrace)
		Terraces.remove(w.id)
		await _frames(3)
		_look("the terrace taken away")
	kept = {"seen": seen, "bad": bad}
	f.load_game(SLOT)
