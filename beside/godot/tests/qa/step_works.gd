extends "res://tests/qa/stairs_stop.gd"
## ST1 (28 Dec 2026): stairs and ramps go up stone by stone. With real clicks, at every kind of edge of a saved town. Lines begin with "Works"; the last says how many are wrong.
##   godot --headless --path godot -- --play --plotdraw --askplots --qa=res://tests/qa/step_works.gd --qasave=late [--only=whole,stop,two,speed,beside,gone,ramp,own,save,new]   (save and new: a run each)
## whole: begun, half way, finished: the town is the very same as when they stand at once. stop: Ctrl+Z, Delete, a click. two: at once, and one in the other's way. save: half built.
## speed: 1x, 10x, paused, on the clock. beside: a building, a lane, a plot. gone: its piazza, road or wall is taken away. ramp: every kind of steps. new: New game half way.

const Step := preload("res://scripts/step_works.gd")
var full := 60.0
static var loading := {}                                       # what was before the save: the game starts this script again after a load


func ok(yes: bool, words_: String) -> void:
	bad += 0 if yes else 1
	print("Works %s: %s" % ["ok   " if yes else "WRONG", words_])


func on(s: Dictionary) -> int:
	return int(s.stock.get("stone", 0))


func all_stone() -> int:
	var n := 0
	for t in Towns.books:
		n += int(Towns.book(int(t)).stock.get("stone", 0))
	return n


## So many seconds go by for what is being built, and for nothing else.
func later(secs: float) -> void:
	for w in Step.list:
		w.t0 = float(w.t0) - secs
	await frames(6)


func done() -> void:
	for w in Step.list:
		w.t0 = HarbourSite.now() - Step.secs() - 0.1
	await frames(4)
	await calm()


## What stands in the picture of those being built: [nodes, stones made, how far the first is shown].
func shown() -> Array:
	var N: Dictionary = f.stairs().works._nodes
	var far := -1.0
	for no in N:
		far = N[no].lay._now[0] if N[no].lay != null else -1.0
	return [N.size(), N.values().filter(func(x): return x.lay != null).size(), far, f.stairs().works._over.size()]


func town_words(books := true) -> String:                      # (not the books: what was paid and given back stands in them)
	var o: Dictionary = Words.words(f)
	for k in moves:
		o.erase(k)
	o.erase("preview_mi")                                      # (what lies under the pointer)
	texts = [texts[-1] if not texts.is_empty() else {}, {"hh": var_to_str(f.hh), "trade": var_to_str(f.trade_by), "ys": var_to_str(f.lane_ys), "uses": var_to_str(f.use_counts), "all": str(o), "mine": var_to_str([Ramps.to_save(), f.stairs().Own.to_save()]), "books": var_to_str(Towns.books)}]
	o["walks"] = int(f.walk_facts().walk_key)
	if books:
		o["books"] = hash(var_to_str([Towns.books, Ramps.to_save(), f.stairs().Own.to_save()]))
	var plans := []
	for tid in LiveFish.towns:
		plans.append(LiveFish.towns[tid].get("plan"))
	o["plan"] = hash(var_to_str(plans))
	texts[1]["plan"] = var_to_str(plans)
	return str(o)


## What changes in the drawn town while nothing at all is built: that says nothing here. Asked at the start, six times over, and written down.
var moves := []
func _what_moves() -> void:
	var was := {}
	for i in 6:
		await wipe()
		await frames(40)
		var o: Dictionary = Words.words(f)
		for k in o:
			if was.has(k) and was[k] != o[k] and not k in moves:
				moves.append(k)
		was = o
	print("Works: changes by itself, with nothing built: ", moves)


## Where the last two words of the town differ.
var texts := []
func differ() -> void:
	for k in texts[0]:
		var a: String = texts[0][k]
		var b: String = texts[1][k]
		for i in maxi(a.length(), b.length()):
			if i >= a.length() or i >= b.length() or a[i] != b[i]:
				print("   %s at %d: %s" % [k, i, a.substr(maxi(0, i - 300), 420).replace("\n", " ")])
				print("   %s   now: %s" % [k, b.substr(maxi(0, i - 300), 420).replace("\n", " ")])
				break


func spot_of(e: Array) -> Vector2:
	var L: Dictionary = e[2]
	return (L.land.at if L.has("land") else L.top) + (L.land.out if L.has("land") else L.way) * 0.2


func build_at(e: Array) -> void:
	await tool_of(true, false)
	await P._in_look(spot_of(e), 30.0)
	await P._in_move(P._in_at(spot_of(e)))
	await frames(3)
	await press_at(P._in_at(spot_of(e)))


var books0 := {}
func wipe() -> void:
	for w in Step.list.duplicate():
		f.stairs().works.stop(w)
	for x in f.stairs().Own.made.duplicate():
		f.stairs().Own.drop(x)
	for x in Ramps.made.duplicate():
		Ramps.drop(x)
	for t in Towns.books:
		Towns.book(int(t)).stock["stone"] = 60
	if books0.is_empty():
		books0 = Towns.books.duplicate(true)
	for t in books0:                                           # (every try begins with the very same stores)
		var B: Dictionary = Towns.books[t]
		B.clear()
		B.merge(books0[t].duplicate(true))
	f.refresh(false)
	f.finish_steps()
	await calm()


func run(m_) -> void:
	m = m_
	f = m.field
	P = m.play("play_test")
	await frames(12)
	m.get_viewport().disable_3d = true
	PlotField.spread = true
	MoversView.on = true
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	f.finish_steps()
	await frames(6)
	full = Step.secs()
	if not loading.is_empty():
		await _loaded()
		print("Works: %d wrong" % bad)
		m.get_tree().quit(0 if bad == 0 else 1)
		return
	Step.at_once()
	if f.quays().standing().is_empty():
		for pts in [[Vector2(103, 4), Vector2(107, 14), Vector2(106, 25), Vector2(101, 35)], [Vector2(103, -38), Vector2(110.5, -37), Vector2(110.5, -23), Vector2(104, -22)]]:
			if f.quays().build(f.quays().look(pts)) == "":
				for q in f.services:
					if q.kind == "quay":
						q.erase("site")
						q.erase("laying")
				f.quays_changed()
				f.refresh(false)
				f.finish_steps()
	f.stairs().patience_ms = 1000.0
	await wipe()
	await tool_of(true, false)
	var A := {}
	for kind in KINDS:
		A[kind] = places(kind, 3)
		if A[kind].is_empty():
			print("Works: no place at %s" % KINDS[kind])
	await wipe()
	await _what_moves()
	var only := QA.arg("only", "whole,stop,two,speed,beside,gone,ramp,own").split(",")
	for part in ["whole", "stop", "two", "speed", "beside", "gone", "ramp", "own", "save", "new"]:
		if part in only:
			await call("_" + part, A)
			if part != "new":
				await wipe()
	print("Works: %d wrong" % bad)
	m.get_tree().quit(0 if bad == 0 else 1)


## Once at once, once stone by stone, both to the end: the same town?
func same_town(what: String, act: Callable) -> void:
	Step.at_once()
	var a := ""
	var tries := 0
	while tries < 6:                                           # (at once, again and again, until it gives twice the same: loads under way in the save are booked in the first tries, ways are remembered as they are asked for)
		await act.call()
		await calm()
		await frames(20)
		await calm()
		var again := town_words()
		await wipe()
		tries += 1
		if again == a:
			break
		a = again
	print("Works: %s: at once it gives the same town twice after %d tries" % [what, tries])
	Step.cfg()["secs"] = full
	var before_walks := int(f.walk_facts().walk_key)
	var version := Ramps.version
	await act.call()
	await frames(8)
	ok(Step.list.size() == 1 and Ramps.version == version and not f.town_behind(), "%s: begun, and nothing in the town is worked out for it (%s)" % [what, str(f.note)])
	if Step.list.is_empty():
		return
	ok(shown()[0] == 1 and shown()[1] == 1, "%s: pegs and stones are there: %s" % [what, str(shown())])
	await later(full * 0.5)
	ok(absf(float(shown()[2]) - 0.5) < 0.05 and Step.list.size() == 1, "%s: half way half of it lies: %s" % [what, str(shown())])
	ok(int(f.walk_facts().walk_key) == before_walks, "%s: nobody walks there yet" % what)
	await done()
	await frames(20)
	await calm()
	ok(Step.list.is_empty() and shown()[0] == 0 and shown()[3] == 0, "%s: finished (%s), no pegs left: %s" % [what, str(f.note), str(shown())])
	var b := town_words()
	ok(a == b, "%s: the same town as when it stands at once" % what)
	if a != b:
		differ()
		print("   at once: ", a)
		print("   stones : ", b)


func _whole(A: Dictionary) -> void:
	if not A.pad.is_empty():                                   # (once for nothing: what is worked out for the first time after a load is known then)
		await build_at(A.pad[0])
		await calm()
		await wipe()
	for kind in KINDS:
		if not A[kind].is_empty():
			var had := all_stone()
			await same_town("stairs at %s" % KINDS[kind], func(): await build_at(A[kind][0]))
			ok(all_stone() < had, "stairs at %s: paid, %d of %d stone left" % [KINDS[kind], all_stone(), had])
			await wipe()


func _stop(A: Dictionary) -> void:
	Step.cfg()["secs"] = full
	for kind in KINDS:
		if A[kind].is_empty():
			continue
		var had := all_stone()
		var keep: int = f.plots.keep_out.size()
		await tool_of(true, false)
		await P._in_look(spot_of(A[kind][0]), 30.0)                # (which boats lie in sight is part of the words: from the same place before and after)
		await frames(6)
		var words0 := town_words(false)
		await build_at(A[kind][0])
		var paid := had - all_stone()
		await later(full * 0.4)
		await P.game.play("drawn_plots")._pd_keyc(KEY_Z, true)
		await frames(3)
		var same := town_words(false) == words0
		if not same:
			differ()
		ok(paid > 0 and Step.list.is_empty() and all_stone() == had and shown()[0] == 0 and f.plots.keep_out.size() == keep and same, "%s: Ctrl+Z half way gives all %d stone back, its ground is free, the town as before" % [kind, paid])
		for how in ["Delete", "a click"]:
			had = all_stone()
			await build_at(A[kind][0])
			paid = had - all_stone()
			await later(full * 0.4)
			if Step.list.is_empty():
				ok(false, "%s: not begun (%s)" % [kind, str(f.note)])
				continue
			var F: Dictionary = Step.list[0].F
			if how == "Delete":
				f.set_tool("delete")
				await frames(3)
			var mid: Vector2 = (F.top as Vector2) + (F.way as Vector2) * float(F.long) * 0.5
			var sp := on_screen(mid, (float(F.y) + float(F.low)) * 0.5)
			await P._in_move(sp)
			await frames(3)
			if how != "Delete":
				print("Works: under the pointer: ", f.note)
			await press_at(sp)
			await frames(3)
			ok(Step.list.is_empty() and all_stone() == had - paid + roundi(paid * 0.5) and shown()[0] == 0, "%s: %s half way gives half of %d stone back: %d (%s)" % [kind, how, paid, all_stone() - had + paid, str(f.note)])
			await wipe()


func _two(A: Dictionary) -> void:
	Step.cfg()["secs"] = full
	var es := []
	for kind in KINDS:
		if not A[kind].is_empty():
			es.append(A[kind][0])
	if es.size() < 2:
		return
	await build_at(es[0])
	await later(full * 0.3)
	await build_at(es[1])
	ok(Step.list.size() == 2 and shown()[0] == 2, "two at once: %s" % str(shown()))
	var near: Dictionary = look_at_spot(spot_of(es[0]) + (es[0][1] as Vector2).orthogonal() * 1.2)
	ok(near.is_empty() or near.has("own") or near.has("why") or not f.stairs().Own.meet(f.stairs().shapes(near)[0], f.stairs().shapes(Step.list[0].F)[0]), "no second one across the first: %s" % str(near.get("why", "beside it, clear of it")))
	await later(full * 0.75)
	await calm()
	ok(Step.list.size() == 1 and f.stairs().Own.made.size() == 1, "the first is finished, the second goes on: %s" % str(shown()))
	await done()
	ok(Step.list.is_empty() and f.stairs().Own.made.size() == 2, "both stand")
	await wipe()
	await build_at(es[0])
	await build_at(es[1])
	await done()
	ok(Step.list.is_empty() and f.stairs().Own.made.size() == 2 and f.stairs().standing().size() == 2, "two that end in the same moment: both stand")
	await P.game.play("drawn_plots")._pd_keyc(KEY_Z, true)
	await frames(3)
	await calm()
	ok(f.stairs().Own.made.size() == 1, "Ctrl+Z just after the end takes the last one back")


func _save(A: Dictionary) -> void:
	Step.cfg()["secs"] = full
	for kind in KINDS:
		if not A[kind].is_empty():
			await build_at(A[kind][0])
	await tool_of(false, true)
	ramp_at = {}
	find_ramp()
	if not ramp_at.is_empty():
		var sp: Vector2 = await look_at_steps(ramp_at.w)
		await P._in_move(sp)
		await press_at(sp)
	var n := Step.list.size()
	await later(full * 0.4)
	var was := JSON.stringify(Step.to_save())
	print("Works: a save holds %d half built, %.1f KB" % [n, was.length() / 1024.0])
	var share: float = Step.share(Step.list[0])
	f.save_game("st1_check")
	SaveGame.settle()
	loading = {"n": n, "share": share, "was": was, "bad": bad}
	f.load_game("st1_check")
	await m.get_tree().create_timer(200.0).timeout              # (the game starts this script again)


func _loaded() -> void:
	var n: int = loading.n
	var share: float = loading.share
	var was: String = loading.was
	bad = loading.bad
	loading = {}
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path("st1_check")))
	await calm()
	ok(Step.list.size() == n and absf(Step.share(Step.list[0]) - share) < 0.02, "loaded half way: %d of %d go on from %.0f%% (%.0f%% before)" % [Step.list.size(), n, Step.share(Step.list[0]) * 100.0, share * 100.0])
	var now_ := JSON.stringify(Step.to_save())
	var same: bool = absi(now_.length() - was.length()) < 20     # (the last figure of a number may be rounded)
	ok(same, "the very same list")
	for i in (0 if same else mini(was.length(), now_.length())):
		if was[i] != now_[i]:
			print("   was ", was.substr(maxi(0, i - 90), 200), "\n   now ", now_.substr(maxi(0, i - 90), 200))
			break
	await frames(20)
	ok(shown()[0] == n and shown()[1] == n, "all are drawn again: %s" % str(shown()))
	await done()
	var ramps_ := f.stairs().Own.made.filter(func(x): return x.has("ramp")).size() + Ramps.made.size() as int
	ok(Step.list.is_empty() and f.stairs().Own.made.size() + Ramps.made.size() == n, "and are finished: %d stairs, %d ramps" % [f.stairs().Own.made.size(), ramps_])


func _speed(A: Dictionary) -> void:
	Step.cfg()["secs"] = full
	var e: Array = A.pad[0] if not A.pad.is_empty() else A.lane[0]
	Engine.max_fps = 60
	for sp in [["fastest", 0], ["slow", 0]]:
		await build_at(e)
		var t0 := Time.get_ticks_msec()
		await m.get_tree().create_timer(1.5).timeout
		var stood: float = Step.share(Step.list[0])
		Growth.speed = sp[0]
		var c0 := HarbourSite.now()
		t0 = Time.get_ticks_msec()
		while not Step.list.is_empty() and Time.get_ticks_msec() - t0 < 90000:
			await m.get_tree().process_frame
		var real := (Time.get_ticks_msec() - t0) / 1000.0
		print("Works: speed %s: finished after %.1f s on the clock, %.1f s of the game" % [sp[0], real, HarbourSite.now() - c0])
		ok(stood == 0.0 and absf(HarbourSite.now() - c0 - full) < 8.0, "paused it stands still; at '%s' it takes its minute of the game's time" % sp[0])
		Growth.speed = "paused"
		await calm()
		await wipe()


func _beside(A: Dictionary) -> void:
	Step.cfg()["secs"] = full
	for kind in KINDS:
		if A[kind].is_empty():
			continue
		await build_at(A[kind][0])
		var F: Dictionary = Step.list[0].F
		var mid: Vector2 = (F.top as Vector2) + (F.way as Vector2) * float(F.long) * 0.5
		var why: String = f.site_under("store", mid, Vector2.ZERO, [mid + Vector2(-2, -2), mid + Vector2(2, -2), mid + Vector2(2, 2), mid + Vector2(-2, 2)])
		ok(why == f.stairs().Own.words("under"), "%s: no building on it: %s" % [kind, why])
		ok(f._ramp_ground().any(func(q): return Geometry2D.is_point_in_polygon(mid, PackedVector2Array(q))) and f.plots.keep_out.any(func(q): return Geometry2D.is_point_in_polygon(mid, q)), "%s: no plot is laid on it" % kind)
		var s := (F.way as Vector2).orthogonal() * 9.0
		var r: Dictionary = f._route_round([mid - s, mid + s])
		var strip: PackedVector2Array = f.stairs().shapes(F)[0]
		var pts: Array = r.get("pts", [])
		var cross := (r.get("bad", []) as Array).is_empty() and range(maxi(0, pts.size() - 1)).any(func(i): return not Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([pts[i], pts[i + 1]]), strip).is_empty())
		ok(not cross, "%s: a lane drawn across goes round it or is refused (%s)" % [kind, "goes round" if (r.get("bad", []) as Array).is_empty() else "refused"])
		f.refresh(true)                                            # a house or a lane beside it meanwhile: the town is planned anew
		await calm()
		await frames(6)
		await calm()
		ok(Step.list.size() == 1, "%s: planned anew half way, it goes on" % kind)
		await done()
		ok(f.stairs().standing().size() == 1, "%s: and stands in the end" % kind)
		await wipe()


func _gone(A: Dictionary) -> void:
	Step.cfg()["secs"] = full
	for kind in ["lane", "terrace", "pad"]:
		if A[kind].is_empty():
			continue
		await build_at(A[kind][-1])
		if Step.list.is_empty():
			print("Works: not begun at a %s: %s" % [kind, str(f.note)])
			continue
		await later(full * 0.4)
		var mark: Dictionary = Step.list[0].m
		var had := all_stone()
		if kind == "terrace":
			for w in Terraces.walls.duplicate():
				if Own_near(w, mark.at):
					Terraces.remove(w.id)
		elif kind == "lane":
			f.plots.remove_path(f.plots.paths.find(f.plots.paths[int(f.plots.nearest_sample(mark.at - mark["in"])[0])]))
		else:
			var s: Dictionary = f.stairs()._pad_near(mark)
			var y0: float = Step.list[0].F.y
			var why: String = f.nudge_piazza(s, true)
			f.refresh(true)
			await calm()
			await frames(8)
			await calm()
			print("Works: the piazza raised half way (%s): from %.2f to %.2f, %d being built" % [why, y0, Step.list[0].F.y if not Step.list.is_empty() else NAN, Step.list.size()])
			ok(Step.list.is_empty() or why != "" or float(Step.list[0].F.y) > y0 + 0.05 and shown()[1] == 1, "the piazza raised half way: they go with it")
			if Step.list.is_empty():
				continue
			had = all_stone()
			if not f.remove_service(s.at):
				print("Works: this piazza may not be taken away: ", f.note)
				f.services.erase(s)
		f.refresh(true)
		await calm()
		await frames(8)
		await calm()
		ok(Step.list.is_empty() and shown()[0] == 0 and all_stone() >= had, "its %s gone half way: it goes too (%s), %d stone back" % [kind, str(f.note), all_stone() - had])


func _ramp(_A: Dictionary) -> void:
	await tool_of(false, true)
	var by := {}
	for F in f.ramps().flights():
		var o: Dictionary = f.ramps().offer(F) if not F.has("ramp") else {"why": "a ramp"}
		if not o.has("why") and not by.has(F.of):
			by[F.of] = F
	var lanes := 0
	for li in f.plots.lines.size():
		var pts: PackedVector2Array = f.plots.lines[li].pts
		var i := 0
		while i < pts.size() - 1:
			if Ramps._slope(pts, f.lane_ys[li], i) > f.STEP_GRADE and not bool(f.plots.lines[li].get("cart", false)):
				var st := Ramps.stretch(pts, f.lane_ys[li], i, f.STEP_GRADE)
				lanes += 1
				var F := {"of": "lane", "at": pts[(st[0] + st[1]) / 2], "a": pts[st[0]], "b": pts[st[1]], "li": li, "from": st[0], "to": st[1]}
				if not by.has("lane") and not f.ramps().offer(F).has("why"):
					by["lane"] = F
				i = int(st[1])
			i += 1
	print("Works: steps that can be a ramp: %s (%d lots of steps in lanes)" % [str(by.keys()), lanes])
	for of in by:
		var F: Dictionary = by[of]
		var at := Vector2.ZERO
		if of == "lane":
			at = F.at
		else:
			for q in F.shapes[0][0]:
				at += q / F.shapes[0][0].size()
		var act := func():
			await tool_of(false, true)
			await P._in_look(at, 34.0)
			var sp := on_screen(at, f.lane_ys[F.li][(int(F.from) + int(F.to)) / 2] if of == "lane" else (float(F.shapes[0][1]) + float(F.shapes[0][2])) * 0.5)
			await P._in_move(sp)
			await frames(3)
			await press_at(sp)
		await same_town("a ramp: %s" % of, act)
		await wipe()
		# given up half way: the steps stay
		var words0 := town_words(false)
		await act.call()
		await later(full * 0.4)
		var n := Step.list.size()
		await act.call()
		await frames(4)
		ok(n == 1 and Step.list.is_empty() and shown()[0] == 0 and town_words(false) == words0, "a ramp: %s: a second click stops it, the steps stay (%s)" % [of, str(f.note)])
		await wipe()


## His own stairs made into a ramp, stone by stone (looser rules for the ground: this town has only hillsides); while stairs are still being built, they cannot be made into one.
func _own(A: Dictionary) -> void:
	var G: Dictionary = Ramps.cfg.open
	var strict := G.duplicate()
	G.merge({"tilt": 3.0, "uneven": 3.0, "before": 4.0, "buried": 6.0, "wall_most": 12.0, "wet": -9.0}, true)
	for kind in QA.arg("own", "quay,lane,terrace").split(","):
		var e := []
		await tool_of(true, false)
		for x in places(kind, 60, 2.0):
			var L: Dictionary = x[2]
			var like := {"on": kind, "at": L.land.at if L.has("land") else L.top, "in": L.way}
			if L.has("land"):
				like["out"] = L.land.out
			if f.stairs()._ramp_of(like, {}, []).has("o"):
				e = x
				break
		if e.is_empty():
			print("Works: his own at a %s: no room for a ramp anywhere" % kind)
			continue
		var stand := func():
			var was := Step.secs()
			Step.at_once()
			await build_at(e)
			await calm()
			Step.cfg()["secs"] = was
		var act := func():
			if f.stairs().Own.made.is_empty():
				await stand.call()
			await tool_of(false, true)
			var F: Dictionary = f.stairs().Own.made[0] if f.stairs().standing().is_empty() else f.stairs().standing()[0]
			var mid: Vector2 = (F.top as Vector2) + (F.way as Vector2) * float(F.long) * 0.5
			await P._in_look(mid, 30.0)
			var sp := on_screen(mid, (float(F.y) + float(F.low)) * 0.5)
			await P._in_move(sp)
			await frames(3)
			await press_at(sp)
		Step.at_once()
		await act.call()
		await calm()
		await frames(20)
		await calm()
		var a := town_words()
		var made: int = f.stairs().Own.made.filter(func(x): return x.has("ramp")).size()
		await wipe()
		Step.cfg()["secs"] = full
		await act.call()
		await frames(8)
		ok(made == 1 and Step.list.size() == 1 and shown()[1] == 1 and not f.stairs().Own.made[0].has("ramp"), "his own at a %s: begun, the steps stay meanwhile (%s)" % [kind, str(f.note)])
		await later(full * 0.3)
		print("Works: on the way: %d in the making (%s)" % [Step.list.size(), str(f.note)])
		await done()
		print("Works: at the end: %s, %s" % [str(f.note), str(f.stairs().Own.made).left(300)])
		await frames(20)
		await calm()
		var b := town_words()
		if b != a:
			differ()
		ok(Step.list.is_empty() and f.stairs().Own.made.size() == 1 and f.stairs().Own.made[0].has("ramp") and b == a, "his own at a %s: a ramp in the end, the town as when it stands at once" % kind)
		await wipe()
		Step.cfg()["secs"] = full
		await stand.call()
		await act.call()
		await later(full * 0.4)
		var had := all_stone()
		f.stairs().remove(f.stairs().Own.made[0], false)
		await calm()
		await frames(8)
		ok(Step.list.is_empty() and f.stairs().Own.made.is_empty() and shown()[0] == 0 and all_stone() >= had, "his own at a %s: the steps taken away while it is made: both gone" % kind)
		await wipe()
		await build_at(e)
		var F2: Dictionary = Step.list[0].F
		await tool_of(false, true)
		var mid2: Vector2 = (F2.top as Vector2) + (F2.way as Vector2) * float(F2.long) * 0.5
		await P._in_move(on_screen(mid2, (float(F2.y) + float(F2.low)) * 0.5))
		await press_at(on_screen(mid2, (float(F2.y) + float(F2.low)) * 0.5))
		await frames(3)
		ok(Step.list.size() == 1 and Step.list[0].what == "stairs", "stairs still being built are not made into a ramp yet (%s)" % str(f.note))
		await wipe()
	G.merge(strict, true)


func _new(A: Dictionary) -> void:
	Step.cfg()["secs"] = full
	for kind in KINDS:
		if not A[kind].is_empty():
			await build_at(A[kind][0])
	await later(full * 0.4)
	var n := Step.list.size()
	f.new_game()
	await frames(30)
	var left: int = f.get_children().filter(func(c): return str(c.name).begins_with("OwnStairs") and not c.is_queued_for_deletion()).size()
	ok(n > 1 and Step.list.is_empty() and shown() == [0, 0, -1.0, 0] and left == 0 and f.stairs().Own.made.is_empty(), "New game with %d half built: nothing of them is left (%d)" % [n, left])
