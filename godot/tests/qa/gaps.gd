extends RefCounted
const QA := preload("res://tests/qa/qa.gd")

## N14, N15: the gaps between houses, filled as Adam does it: the tool, a click on the gap, a click on a picture. Lines begin with "Gaps".
##   --play --plotdraw --askplots --qa=res://tests/qa/gaps.gd --qasave=late        (without a window; about two minutes)
##   --count = only look which gaps there are; --most=N = at most N gaps looked for
## For each filling: paid for; its floors are level ground; what stands there stands on it, clear of the houses, the doors, the steps and the ways in; one can walk in from the lane
## and up every flight; no house has moved. Then: Ctrl+Z (everything back), another filling for the same gap, the Delete tool (half back), saved and loaded, a building placed
## over one, a plot approved over one. And what the pointer and a click cost.
var m
var f
var P
var G
var bad := 0


func say(ok: bool, words: String) -> void:
	bad += 0 if ok else 1
	print("Gaps %s: %s" % ["ok   " if ok else "WRONG", words])


func frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


## The gaps of the town: looked for from many spots beside its houses.
var pieces := []
var parts := {}
func find(most := 400) -> Array:
	var out := []
	var none := 0
	for h in f.plots.houses:
		if str(h.get("kind", "")) == "annex":
			continue
		for k in 10:
			var p: Vector2 = (h.c as Vector2) + Vector2.from_angle(TAU * k / 10.0) * 8.0
			if out.any(func(g): return Geometry2D.is_point_in_polygon(p, g.poly)):
				continue
			var g := {"wait": true}
			while g.has("wait"):
				var stage: int = G.ground._w.get("stage", 99)
				var t0 := Time.get_ticks_usec()
				g = G.ground.look(p, 2.5)
				pieces.append((Time.get_ticks_usec() - t0) / 1000.0)
				var w := "%s -> %s%s" % [stage, G.ground._w.get("stage", 99), " found" if g.has("poly") else ""]
				parts[w] = parts.get(w, []) + [pieces[-1]]
			while g.has("poly") and int(g.todo) > 0:
				var t0 := Time.get_ticks_usec()
				var w := "plan %d" % g.todo
				G.ground.plan(g, false)
				pieces.append((Time.get_ticks_usec() - t0) / 1000.0)
				parts[w] = parts.get(w, []) + [pieces[-1]]
			if g.has("poly"):
				if str(g.why) == "":                                 # (the one he finds under the pointer in the middle of it)
					var again: Dictionary = G.ground.look(spot(g), 1.0e6)
					if again.has("poly"):
						g = again
						G.ground.plan(g)
				g["seen"] = p
				if not out.any(func(o): return bool(o.get("shore", false)) == bool(g.get("shore", false)) and Suits.meet(o.poly, g.poly)):
					out.append(g.duplicate())
			else:
				none += 1
		if out.size() >= most:
			break
	print("Gaps: %d found (%d spots are in none)" % [out.size(), none])
	return out


func spread_of(name: String, a: Array) -> void:
	a.sort()
	if not a.is_empty():
		print("Gaps: ms %s: %d times, half under %.2f, 9 of 10 under %.2f, longest %.2f" % [name, a.size(), a[a.size() / 2], a[int(a.size() * 0.9)], a[-1]])


## A spot inside it, for the pointer.
func spot(g: Dictionary) -> Vector2:
	var best := Vector2.ZERO
	var d := 0.0
	for F in g.floors:
		var tri := Geometry2D.triangulate_polygon(F.poly)
		for i in range(0, tri.size(), 3):
			var p: Vector2 = (F.poly[tri[i]] + F.poly[tri[i + 1]] + F.poly[tri[i + 2]]) / 3.0
			if -PiazzaShape.edge_dist(F.poly, p) > d:
				d = -PiazzaShape.edge_dist(F.poly, p)
				best = p
	return best


func click_at(q: Vector2) -> void:
	await P._in_look(q, 24.0)
	G.ground.forget()                                          # (two gaps can share an edge: the one looked for, not the one the pointer came through)
	await P._in_click(P._in_at(q))
	await frames(3)
	f.finish_steps()
	await frames(2)


## What stone went out for in every town's book today: what else took some while a gap was filled?
func stone_out() -> Dictionary:
	var out := {}
	for t in Records._open:
		for why in Records._open[t].get("stone", {}):
			out["town %s, %s" % [t, why]] = int(Records._open[t].stone[why])
	return out


func purse() -> Array:
	var b := Towns.book(town)
	return [int(b.purse), int(b.stock.get("stone", 0))]


var town := 0
func fill(g: Dictionary, what: String) -> Dictionary:
	var q := spot(g)
	var all := {}
	for t in Towns.books:
		town = int(t)
		all[town] = purse()
	var stones0: Dictionary = stone_out()
	await click_at(q)
	if f.game_ui.get_node_or_null("GapPanel") == null:
		say(false, "%s: no pictures after the click at %s (%s)" % [what, str(q), f.note])
		return {}
	if absf(float(G.picked.area) - float(g.area)) > 0.5:           # (two gaps share this ground, and the pointer came through the other one: that one is outlined and filled)
		var other: String = G.offers(float(G.picked.area), q)[0]
		print("Gaps: the pointer keeps the gap it came through: %.1f m2, not %.1f: %s instead of %s" % [G.picked.area, g.area, other, what])
		what = other
	if not await P._in_press("Fill_" + what):
		say(false, "%s: its picture is not there: %s, %.1f m2, was %.1f, pointer %s for %s (%s)" % [what, str(f.game_ui.get_node("GapPanel").find_children("Fill_*", "Button", true, false).map(func(b): return [b.name, b.disabled, b.tooltip_text])), G.picked.area, g.area, str(f._hover), str(q), f.note])
		return {}
	await frames(2)
	f.finish_steps()
	await frames(2)
	var own: Dictionary = G.Fills.at(q)
	say(own.get("fill", "") == what, "%s: built (%d m2, %d floors, %d steps, %d things, %d rows)" % ([what, own.area, own.floors.size(), own.steps.size(), own.things.size(), own.rows.size()] if not own.is_empty() else [what, 0, 0, 0, 0, 0]))
	if own.is_empty():
		print("Gaps: last acts: ", str(LastActs.list.slice(-3)))
		print("Gaps: nothing there: %s; pointer %s for %s; %s" % [f.note, str(f._hover), str(q), str(G.Fills.made.map(func(o): return [o.fill, o.at, o.area]))])
		return {}
	var P2: Array = G.Fills.price(what, float(own.area))
	town = int(own.town)                                         # (the town its middle belongs to)
	var stones1: Dictionary = stone_out()
	for k in stones1:
		if stones1[k] != stones0.get(k, 0):
			print("Gaps: stone taken meanwhile: %s %d" % [k, stones1[k] - stones0.get(k, 0)])
	var had: Array = all[town]
	say(had[0] - purse()[0] >= P2[0] and had[1] - purse()[1] >= P2[1] and int(own.coin) == P2[0] and int(own.stone) == P2[1], "%s: %d coin and %d stone paid (%d and %d gone: the town goes on meanwhile)" % [what, P2[0], P2[1], had[0] - purse()[0], had[1] - purse()[1]])
	return own


func right(own: Dictionary) -> void:
	var what: String = own.fill
	var off := 0.0
	for F in own.floors:
		for p in F.poly:
			var q: Vector2 = p.lerp(Quay.box_of(F.poly).get_center(), 0.05)
			if Geometry2D.is_point_in_polygon(q, F.poly) and PiazzaShape.edge_dist(F.poly, q) < -0.06:
				off = maxf(off, absf(PlotField.height(q.x, q.y) - float(F.y)))
	say(off < 0.02, "%s: its floors are level ground (%.3f m off)" % [what, off])
	var out := 0
	var hit := 0
	var shut := 0
	for t in own.things:
		var q: PackedVector2Array = G._round(t, -0.02)
		if not own.floors.any(func(F): return q[0].is_finite() and Array(q).all(func(p): return PiazzaShape.edge_dist(F.poly, p) < 0.01)):
			out += 1
		if f.plots.houses.any(func(h): return (h.m as Vector2).distance_to(t.at) < 30.0 and Suits.meet(q, PackedVector2Array(h.poly))):
			hit += 1
		for o in own.open:
			if (o[1] as Vector2).distance_to(t.at) < 0.55:
				shut += 1
	for D in f.door_steps.doors():
		if int(D.upf) == 0 and (D.at as Vector2).distance_to(own.at) < 30.0:
			var before: Vector2 = D.at + D.out * 0.8
			for t in own.things:
				if Suits.meet(G._round(t, 0.0), Suits.box(before, D.out, Vector2(float(D.half) * 2.0, 0.9))):
					shut += 1
	say(out == 0 and hit == 0 and shut == 0, "%s: %d things off its ground, %d in a house, %d in a way or before a door" % [what, out, hit, shut])
	# in from the lane, over every floor
	var reached := {}
	for o in own.open:
		reached[int(o[3])] = true
	var steps := 0
	for k in 6:
		for s in own.steps:
			var a := -1
			var b := -1
			for i in own.floors.size():
				if Geometry2D.is_point_in_polygon(s[0] - s[1] * 0.3, own.floors[i].poly):
					a = i
				if Geometry2D.is_point_in_polygon(s[0] + s[1] * (int(s[2]) * 0.3 + 0.2), own.floors[i].poly):
					b = i
			if a >= 0 and b >= 0 and (reached.has(a) or reached.has(b)):
				reached[a] = true
				reached[b] = true
	for s in own.steps:                                          # people go up them, tread by tread
		var was := INF
		var most := 0.0
		for i in 40:
			var p: Vector2 = s[0] - s[1] * 0.3 + s[1] * (int(s[2]) * 0.3 + 0.6) * i / 39.0
			var y: float = f.walk_y(p)
			if not is_inf(was):
				most = maxf(most, absf(y - was))
			was = y
		if most > 0.3:
			steps += 1
	print("Gaps: %s: ways in %d, floors one can walk to %d of %d, flights that jump %d" % [what, own.open.size(), reached.size(), own.floors.size(), steps])
	say(steps == 0, "%s: its steps can be walked" % what)
	reach.append([reached.size(), own.floors.size()])


## Adam, 28 Dec 2026: nothing of a gap near the sea: not its ground, its walls (half a metre further out) or what stands there.
func dry(list: Array, word: String) -> void:
	var S: Dictionary = G.Fills.cfg.sea
	var worst := INF
	var low := INF
	var wet := 0
	var near := 0
	for g in list:
		var pts := []
		for F in (g.get("floors", []) if g.get("why", "") == "" and not g.get("floors", []).is_empty() else [{"poly": g.poly}]):
			for q in Geometry2D.offset_polygon(F.poly, 0.5):
				for e in G.Ground._edge_points(q, 0.7):
					pts.append(e[0])
		for t in g.get("things", []):
			pts.append(t.at)
		var it := false
		G.ground._w = {"mid": pts[0]}
		var quay: Callable = G.ground._quay_here()
		for p in pts:
			var d := Island.coast(p.x, p.y)
			if d < float(S.shore):
				it = true
				worst = minf(worst, d)
				low = minf(low, PlotField.height_raw(p.x, p.y))
				if G.Ground.by_the_sea(p, S, quay):
					wet += 1
		near += 1 if it else 0
	G.ground.forget()
	say(wet == 0, "%s: %d of %d within %.0f m of the coast, nearest %.1f m from it, lowest ground %.1f m over the sea; %d spots too close" % [word, near, list.size(), S.shore, worst, low, wet])


## The pointer and a click on such ground: only the seaside pictures open (since 30 Dec 2026; before that none did).
func at_the_shore() -> void:
	var S: Dictionary = G.Fills.cfg.sea
	var tried := 0
	var right_ := 0
	for h in f.plots.houses:
		if tried == 4:
			break
		for k in 16:
			var p: Vector2 = (h.c as Vector2) + Vector2.from_angle(TAU * k / 16.0) * 6.5
			var d := Island.coast(p.x, p.y)
			if d < 1.0 or d > 4.5 or not f.quays().at(p, 8.0).is_empty():
				continue
			G.ground.forget()
			var there: Dictionary = G.ground.look(p, 1.0e6)
			if not there.get("shore", false) or not Geometry2D.is_point_in_polygon(p, there.poly):      # (a house, a lane or a deck is there)
				continue
			await P._in_look(p, 24.0)
			await P._in_move(P._in_at(p))
			await frames(30)
			if not (f._hover as Vector2).distance_to(p) < 0.8 or f.game_ui == null:
				continue
			tried += 1
			var said: String = f.note
			await P._in_click(P._in_at(p))
			await frames(3)
			var panel: Node = f.game_ui.get_node_or_null("GapPanel")
			var pics: Array = panel.find_children("Fill_*", "Button", true, false).map(func(b): return str(b.name).trim_prefix("Fill_")) if panel != null else []
			G.close()
			if pics.size() == 3 and pics[-1] == "flat" and pics.all(func(k2): return str(G.Fills.cfg.fills[k2].get("where", "inland")) in ["shore", "both"]) or str(G.ground.look(p, 1.0e6).get("why", "")) == "steep":
				right_ += 1
			else:
				print("Gaps: at the shore: '%s', then '%s'" % [said, f.note])
			break
	say(tried > 0 and right_ == tried, "%d of %d clicks beside the sea open the seaside pictures, and only those" % [right_, tried])


var reach := []
func run(m_) -> void:
	m = m_
	f = m.field
	P = m.play("play_test")
	G = f.gaps()
	await frames(12)
	m.get_viewport().disable_3d = true
	f.finish_steps()
	await frames(6)
	for t in Towns.books:
		Towns.book(int(t)).stock["stone"] = 400
		Towns.book(int(t)).purse = 5000
	f.set_tool("gaps")
	await frames(3)
	var all := find(int(QA.arg("most", "400")))
	spread_of("one look of the pointer (a part of it, or all from what is known)", pieces)
	if QA.has("list"):
		for w in parts:
			spread_of("  part " + w, parts[w])
	var small := all.filter(func(g): return not g.get("shore", false) and str(g.why) == "" and float(g.area) <= 15.0)
	var large := all.filter(func(g): return not g.get("shore", false) and str(g.why) == "" and float(g.area) > 15.0)
	print("Gaps: %d small, %d larger, %d too steep; floors of the larger ones: %s; without a way in: %d" % [small.size(), large.size(), all.filter(func(g): return str(g.why) == "steep").size(),
		str(large.map(func(g): return g.floors.size())), all.filter(func(g): return str(g.why) == "" and g.open.is_empty()).size()])
	print("Gaps: m2: ", all.map(func(g): return roundi(g.area)))
	if QA.has("list"):
		for g in all:
			print("Gap at %.1f,%.1f %d m2, floors %s, steps %d, open %d %s" % [spot(g).x if str(g.why) == "" else g.seen.x, spot(g).y if str(g.why) == "" else g.seen.y, g.area, str(g.floors.map(func(F): return F.y)), g.steps.size(), g.get("open", []).size(), g.why])
	var by_sea := all.filter(func(g): return g.get("shore", false))      # (a gap of its own on the shore: tests/qa/shore_fill.gd plays those)
	print("Gaps: %d of them on the shore" % by_sea.size())
	dry(all.filter(func(g): return not g.get("shore", false)), "found")
	if QA.has("count"):
		m.get_tree().quit()
		return
	large.sort_custom(func(a, b): return a.floors.size() * 100 + a.area > b.floors.size() * 100 + b.area)
	small.sort_custom(func(a, b): return a.area > b.area)
	var floors := {}
	for h in f.plots.houses:
		floors[f.house_id(h)] = h.floor_y
	f.set_tool("select")
	await frames(3)
	await P._in_press("Tool_place")                          # DEMO-ICONS1: Fill a gap is a tab of the Build row
	await frames(3)
	if not await P._in_press("Tool_gaps"):
		print("Gaps: the button is pressed by its key")
		f.set_tool("gaps")
	await frames(3)
	say(f.tool == "gaps", "the tool is picked")
	var built := []
	var times := []
	for what in ["pots", "gear", "lemon", "court", "lemons", "vegetables"]:
		var from: Array = small if G.Fills.cfg.fills[what].size == "small" else large
		if from.is_empty():
			say(false, "%s: no gap for it here" % what)
			continue
		var g: Dictionary = from.pop_front()
		var own := await fill(g, what)
		if own.is_empty():
			continue
		right(own)
		built.append(own)
	dry(built, "filled")
	await at_the_shore()
	var moved := 0
	for h in f.plots.houses:
		if absf(float(floors.get(f.house_id(h), h.floor_y)) - float(h.floor_y)) > 0.001:
			moved += 1
	say(moved == 0, "houses whose floor moved: %d" % moved)
	if built.size() < 6:
		m.get_tree().quit(1)
		return
	# Ctrl+Z
	var L: Dictionary = built.pop_back()
	var had := purse()
	var z := InputEventKey.new()
	z.keycode = KEY_Z
	z.ctrl_pressed = true
	z.pressed = true
	Input.parse_input_event(z)
	await frames(3)
	say(not G.Fills.made.has(L), "Ctrl+Z was heard")
	f.finish_steps()
	await frames(3)
	say(G.Fills.at(spot(L)).is_empty() and purse()[0] - had[0] == int(L.coin) and purse()[1] - had[1] == int(L.stone), "taken back: all %d coin and %d stone" % [L.coin, L.stone])
	# another filling for the same gap
	var one: Dictionary = built[3]
	await click_at(spot(one))
	var other := "vegetables" if one.fill != "vegetables" else "court"
	say(await P._in_press("Fill_" + other), "another picture pressed for the court")
	f.finish_steps()
	await frames(3)
	var now: Dictionary = G.Fills.at(spot(one))
	say(now.get("fill", "") == other and G.Fills.made.size() == built.size(), "the court is a %s now (%d filled gaps)" % [now.get("fill", "nothing"), G.Fills.made.size()])
	if not now.is_empty():
		right(now)
		built[3] = now
	# the bin
	town = int(built[0].town)
	had = purse()
	await click_at(spot(built[0]))
	say(await P._in_press("Bin"), "the bin pressed")
	f.finish_steps()
	await frames(3)
	say(G.Fills.at(spot(built[0])).is_empty() and purse()[0] - had[0] == int(floor(int(built[0].coin) * 0.5)), "taken away: half comes back")
	built.pop_front()
	# saved and loaded
	var save: Array = JSON.parse_string(JSON.stringify(G.Fills.to_save()))
	var was: String = JSON.stringify(save)
	G.Fills.from_save(save)
	f.refresh(false)
	f.finish_steps()
	var again: String = JSON.stringify(JSON.parse_string(JSON.stringify(G.Fills.to_save())))
	for i in mini(was.length(), again.length()):
		if was[i] != again[i]:
			print("Gaps: differs: %s | %s" % [was.substr(maxi(0, i - 60), 100), again.substr(maxi(0, i - 60), 100)])
			break
	say(again == was and G.Fills.made.size() == built.size(), "saved and loaded: the same (%.1f kB)" % (was.length() / 1024.0))
	# a click's cost, and what every click pays that changes the ground (a ramp's too): a new look at the town
	var plain := []
	var after := []
	var own_ms := []
	for q in large.slice(0, 6):
		var t0 := Time.get_ticks_usec()
		f.refresh(false)
		plain.append((Time.get_ticks_usec() - t0) / 1000.0)
		f.finish_steps()
		await frames(2)
		var g: Dictionary = G.ground.look(spot(q), 1.0e6)
		if not g.has("poly"):
			continue
		G.ground.plan(g)
		t0 = Time.get_ticks_usec()
		G.furnish(G.Fills.cfg.fills.court, g, G.surroundings(g.at), 1)
		own_ms.append((Time.get_ticks_usec() - t0) / 1000.0)
		t0 = Time.get_ticks_usec()
		if QA.has("fine"):
			FreezeLog.fine_on = true
			FreezeLog.fine_parts = {}
		G.build("court", g)
		times.append((Time.get_ticks_usec() - t0) / 1000.0)
		if QA.has("fine"):
			var parts_: Dictionary = FreezeLog.fine_parts
			var names := parts_.keys()
			names.sort_custom(func(a, b): return parts_[a] > parts_[b])
			print("Gaps: ms of the click by part: ", names.slice(0, 14).map(func(n): return "%s %.0f" % [n, parts_[n] / 1000.0]))
		for i in 60:
			t0 = Time.get_ticks_usec()
			await m.get_tree().process_frame
			after.append((Time.get_ticks_usec() - t0) / 1000.0)
	for k2 in 2:
		var t0 := Time.get_ticks_usec()
		G.view.draw()
		print("Gaps: ms the drawing of %d filled gaps when nothing changed: %.1f" % [G.Fills.made.size(), (Time.get_ticks_usec() - t0) / 1000.0])
	for own_ in G.Fills.made.slice(-3):
		var t0 := Time.get_ticks_usec()
		var e: Array = G.view._edges(own_)
		var t1 := Time.get_ticks_usec()
		G.view._floor(own_, e).free()
		var t2 := Time.get_ticks_usec()
		print("Gaps: ms one of %d m2: its edges %.1f, its stones and paving %.1f" % [own_.area, (t1 - t0) / 1000.0, (t2 - t1) / 1000.0])
	spread_of("a new look at the town, nothing changed", plain)
	spread_of("choosing what stands there", own_ms)
	spread_of("a click that fills one", times)
	spread_of("the pictures after it", after)
	if OS.get_cmdline_user_args().has("--clicks"):
		m.get_tree().quit()
		return
	# the Delete tool, a building over one, a plot over one
	f.set_tool("delete")
	var n: int = G.Fills.made.size()
	await click_at(spot(G.Fills.made[-1]))
	say(G.Fills.made.size() == n - 1, "the Delete tool takes one away")
	f.set_tool("select")
	var tried := 0
	for own in G.Fills.made.duplicate():
		n = G.Fills.made.size()
		var why: String = f.place_service("shrine", spot(own))
		f.finish_steps()
		tried += 1
		if why == "":
			say(not G.Fills.made.has(own) and G.Fills.made.size() == n - 1, "a building placed over one: it gave way (%s)" % f.note)
			break
		elif G.Fills.made.size() != n:
			say(false, "a building that was refused (%s) took one away" % why)
			break
	print("Gaps: a building was tried on %d" % tried)
	if not G.Fills.made.is_empty():
		var own: Dictionary = G.Fills.made[0]
		n = G.Fills.made.size()
		var at := spot(own)
		f.note = ""
		Play.fixed["test"] = {"poly": Array(Suits.box(at, Vector2.DOWN, Vector2(1.5, 1.5)))}
		G.tidy()
		Play.fixed.erase("test")
		say(G.Fills.made.size() == n - 1, "a plot approved over one: it gives way (%s)" % f.note)
	f.refresh(false)
	f.finish_steps()
	print("Gaps: %d wrong" % bad)
	m.get_tree().quit(0 if bad == 0 else 1)
