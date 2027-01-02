extends RefCounted
## YARD1: buildings on plots of four corners (the chapel, the store house, the cottage with its cistern), built as Adam does it: the Build menu, the picture button over the tool bar, four clicks
## on the ground. Lines begin with "Plots4"; the last one counts what was wrong.
##   --play --plotdraw --askplots --qa=res://tests/qa/own_plots.gd        (without a window; it begins a new town of its own)
##   --kinds=chapel,cistern (also store_yard, DEMO-STORE) and --sizes=S,M,L,steep: only these. --tries=N: places looked at for each (400). --lanes=N: lanes drawn across each plot (5)
##   --here: with --qasave=<slot>: in that town instead of a new one
##   --save=<slot>, and then --qasave=<slot> --loaded: is all of it there again after a load?
##   --out=<dir>: pictures too (PC renderer); --tool: also of the tool in hand; --near: also close by; --hour=11, --round=25: the hour, and from which side
##   Each of these alone: --clicks: what a click costs in real play, beside the same building without a plot (with --qasave=<slot> in that town). --find: only say where such plots fit. --tune=<kind> --wide= --deep= --most=: plans only
const QA := preload("res://tests/qa/qa.gd")
var m
var f
var P
var O                                        # the tool
var R                                        # its rules
var bad := 0


func say(ok: bool, words: String) -> void:
	bad += 0 if ok else 1
	print("Plots4 %s: %s" % ["ok   " if ok else "WRONG", words])


func frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


static func dot(p: Vector2) -> Dictionary:
	return {"p": p, "ring": "", "s": 0.0, "corner": false, "kind": ""}


## Places where a plot of about this size fits: beside lanes, and out in the country round each town.
func find(kind: String, wide: float, deep: float, tries: int, seed_ := 1, crooked := true) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var out := []
	var why := {}
	var ms := []
	for i in tries:
		var o: Vector2
		var n: Vector2
		if i % 3 != 2:
			var L: Dictionary = f.plots.lines[rng.randi() % f.plots.lines.size()]
			if L.pts.size() < 8:
				continue
			var k := rng.randi_range(2, L.pts.size() - 3)
			n = (L.nrm[k] as Vector2) * (1.0 if rng.randf() < 0.5 else -1.0)
			o = (L.pts[k] as Vector2) + n * (f.plots.half_w + 0.01)
		else:
			var T: Dictionary = Towns.book(int(Towns.books.keys()[rng.randi() % Towns.books.size()])) if Towns.books is Dictionary else Towns.books[rng.randi() % Towns.books.size()]
			if T.get("at") == null:
				continue
			o = (T.at as Vector2) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(20.0, 110.0)
			n = Vector2.from_angle(rng.randf() * TAU)
			if PlotField.height(o.x, o.y) < 1.5:
				continue
		var t := n.orthogonal()
		var w := wide * rng.randf_range(0.9, 1.1)
		var d := deep * rng.randf_range(0.9, 1.1)
		var j := func() -> Vector2: return Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * (0.12 * wide if crooked else 0.0)
		var C := [dot(o - t * w * 0.5), dot(o + t * w * 0.5), dot(o + t * w * 0.5 + n * d + j.call()), dot(o - t * w * 0.5 + n * d + j.call())]
		var t0 := Time.get_ticks_usec()
		var G: Dictionary = R.plan(kind, C)
		ms.append((Time.get_ticks_usec() - t0) / 1000.0)
		why[G.why] = int(why.get(G.why, 0)) + 1
		if G.why == "":
			G["C"] = C
			var lo := INF
			var hi := -INF
			for p in G.poly:
				lo = minf(lo, PlotField.height(p.x, p.y))
				hi = maxf(hi, PlotField.height(p.x, p.y))
			G["fall"] = hi - lo
			G["lane"] = float(f.plots.nearest(G.gate.at).dist) - f.plots.half_w
			out.append(G)
	ms.sort()
	print("Plots4: %s about %d x %d: %d fit of %d; %s; ms: half under %.1f, longest %.1f" % [kind, wide, deep, out.size(), ms.size(), str(why), ms[ms.size() / 2], ms[-1]])
	return out


func words(G: Dictionary) -> String:
	var by := {}
	for t in G.things:
		by[t.p] = int(by.get(t.p, 0)) + 1
	return "%d m2 at %s, falls %.1f m, gate %.1f m from a lane, %d floors %s, %d flights, %d rows, %d coin %d stone%s; %s" % [G.area, str((G.at as Vector2).round()), G.fall, G.lane, G.floors.size(),
		str(G.floors.map(func(F): return F.y)), G.steps.size(), G.rows.size(), G.coin, G.stone, (", " + str(G.house.model) + (" tight" if G.house.tight else "")) if G.has("house") else "", str(by)]


const WELL := Vector2(66, -66)
## Open country with five lanes along the hill, one above the other, and nothing beside them yet (as tests/qa/stands.gd --lanes).
func country() -> void:
	f.set_tool("select")
	f.new_game()
	f.place_service("fountain", WELL)
	rich()
	f.refresh()
	f.finish_steps()
	for k in int(QA.arg("lanes", "5")):
		var at := WELL + Vector2(-30, -18 - k * 26)
		var line := [at]
		for i in 16:
			var g := Vector2(PlotField.height(at.x + 3, at.y) - PlotField.height(at.x - 3, at.y), PlotField.height(at.x, at.y + 3) - PlotField.height(at.x, at.y - 3))
			var e := g.orthogonal().normalized()
			at += (e if e.x > 0.0 else -e) * 6.0
			line.append(at)
		f.set_tool("draw")
		f.drawing = line
		f.finish_path()
		f.finish_steps()
	f.set_tool("select")


func rich() -> void:
	for t in Towns.books:
		var b: Dictionary = t if t is Dictionary else Towns.book(int(t))
		b.stock["stone"] = 900
		b.stock["wood"] = 400
		b.stock["lime"] = 100
		b.purse = 9000


## The building picked in the Build menu, with its plot.
func tool(kind: String) -> void:
	f.place_kind = kind
	f.set_tool("place")
	O.pick(kind, true)


## Four clicks on the ground, as the mouse would.
func clicks(C: Array) -> void:
	for c in C:
		f._hover = c.p
		f._hover_ok = true
		f._update_ghost()
		f._draw_preview()
		f._click()


## A picture of the tool in use: three corners set, the pointer at the fourth.
func in_hand(G: Dictionary, file: String) -> void:
	m.sun_follows = false
	m._set_time(11.0)
	see(G, 14.0 + sqrt(float(G.area)) * 1.5, 45.0, 20.0)
	clicks(G.C.slice(0, 3))
	f._hover = G.C[3].p
	f._update_ghost()
	f._draw_preview()
	f.game_ui.update()
	await frames(30)
	m.get_viewport().disable_3d = false
	f._hover = G.C[3].p
	f._hover_ok = true
	f._update_ghost()
	O.finish()
	f._draw_preview()
	await QA.snap(m, file)
	m.get_viewport().disable_3d = true
	O.again()


## All there is to know about one that stands.
func right(kind: String, s: Dictionary, about: String) -> void:
	var m_: Dictionary = O.OwnPlot.of(s)
	say(not m_.is_empty() and s.has("own_plot"), "%s: it stands, with its ground (%s)" % [kind, about])
	if m_.is_empty():
		return
	var off := 0.0
	for F in m_.floors:
		for p in F.poly:
			var q: Vector2 = p.lerp(Quay.box_of(F.poly).get_center(), 0.05)
			if Geometry2D.is_point_in_polygon(q, F.poly) and PiazzaShape.edge_dist(F.poly, q) < -0.06:
				off = maxf(off, absf(PlotField.height(q.x, q.y) - float(F.y)))
	say(off < 0.02, "%s: its floors are level ground (%.3f m off); the building stands at %.2f" % [kind, off, float(s.y)])
	var out := 0
	var hit := 0
	var solid: Array = [PackedVector2Array(PlotField.service_solid(s))]
	for h in f.cottages_of(s):
		solid.append(PackedVector2Array(h.poly))
	for t in m_.things:
		var q: PackedVector2Array = O.OwnPlot.round_of(t, -0.03)
		if not Suits._within(q, Geometry2D.offset_polygon(s.own_plot.poly, 0.05)[0]):
			out += 1
		if not str(t.p).begins_with("tree:") and solid.any(func(o): return Suits.meet(q, o)):
			hit += 1
	say(out == 0 and hit == 0, "%s: %d things off the plot, %d in a building" % [kind, out, hit])
	# every flight, tread by tread, and from the gate to the first floor: no jump
	var ways := []
	var T: Dictionary = O.Fills.cfg.ground.steps
	for q in m_.steps:
		ways.append([(q[0] as Vector2) - (q[1] as Vector2) * 0.4, (q[0] as Vector2) + (q[1] as Vector2) * (int(q[2]) * float(T.tread) + 0.3)])
	var g: Array = s.own_plot.gate
	ways.append([g[0] + g[1] * 0.6, g[0] - g[1] * 0.3])
	var most := 0.0
	for w in ways:
		var was := INF
		for i in 60:
			var p: Vector2 = (w[0] as Vector2).lerp(w[1], i / 59.0)
			var y: float = f.walk_y(p)
			if not is_inf(was):
				most = maxf(most, absf(y - was))
			was = y
	say(most < 0.36, "%s: in at the gate and on its %d flights the highest step is %.2f m" % [kind, m_.steps.size(), most])


## Seen from the side of its gate, a little to one side.
func see(G: Dictionary, d: float, pitch: float, round_ := 0.0) -> void:
	var mid := Quay.box_of(G.poly).get_center()
	var o: Vector2 = G.gate.out
	QA.look(m, Vector3(mid.x, float(G.y) + 1.0, mid.y), rad_to_deg(atan2(o.x, o.y)) + round_, -pitch, d)


func run(m_) -> void:
	m = m_
	f = m.field
	O = f.own_plots()
	R = O.rules
	await frames(12)
	m.get_viewport().disable_3d = true                          # (nothing to see until the pictures)
	f.finish_steps()
	await frames(6)
	var kinds := QA.arg("kinds", "cistern,chapel,store_house").split(",")
	var tries := int(QA.arg("tries", "400"))
	var out := QA.arg("out", "")
	if QA.has("find"):
		rich()
		for kind in kinds:
			for S: Array in [[9.0, 13.0], [13.0, 16.0], [18.0, 19.0], [25.0, 24.0]]:
				var L := find(kind, S[0], S[1], tries)
				L.sort_custom(func(a, b): return a.fall < b.fall)
				for k in ([0, L.size() / 2, L.size() - 1] if L.size() > 2 else range(L.size())):
					print("   ", words(L[k]))
		m.get_tree().quit()
		return
	if QA.has("loaded"):
		loaded()
		print("Plots4 done, %d wrong" % bad)
		m.get_tree().quit(1 if bad > 0 else 0)
		return
	if (QA.has("clicks") or QA.has("here")) and QA.arg("qasave") != "":
		rich()
	else:
		country()
	await frames(4)
	if QA.arg("tune") != "":                                     # what gets in where: many plans of one kind, looked at by part (with --partsay)
		var L := find(QA.arg("tune"), float(QA.arg("wide", "15")), float(QA.arg("deep", "18")), tries)
		for G in L.slice(0, int(QA.arg("most", "8"))):
			print("Plots4: ", words(G))
			var t0 := Time.get_ticks_usec()
			R.plan(QA.arg("tune"), G.C)
			print("Plots4: %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
		m.get_tree().quit()
		return
	if QA.has("clicks"):
		await clicks_cost(kinds, tries)
		print("Plots4 done, %d wrong" % bad)
		m.get_tree().quit(1 if bad > 0 else 0)
		return
	var built := []
	for kind in kinds:
		for S: Array in [[10.0, 14.5, 0.0, "S"], [14.0, 17.0, 0.5, "M"], [22.0, 23.0, 0.3, "L"], [15.0, 18.0, 1.0, "steep"]].filter(func(S): return QA.arg("sizes") == "" or S[3] in QA.arg("sizes").split(",")):
			var more := 3.0 if kind == "cistern" else 0.0              # (a cottage with its yard and its cistern is wider)
			var L := find(kind, S[0] + more, S[1] + more, tries, built.size() + 1).filter(func(G): return G.lane < 1.0 and not built.any(func(b): return Suits.meet(b[1].poly, G.poly)))
			if L.is_empty():
				print("Plots4: %s %s: no place for it on this land" % [kind, S[3]])
				continue
			L.sort_custom(func(a, b): return a.fall < b.fall)
			var G: Dictionary = L[int((L.size() - 1) * float(S[2]))]
			tool(kind)
			var b0: Dictionary = Towns.book(int(G.town))
			var had := [int(b0.purse), int(b0.stock.get("stone", 0))]
			var n: int = f.services.size()
			var ms := 0.0
			if QA.has("tool"):
				await in_hand(G, "%s/tool-%s-%s.png" % [out, kind, S[3]])
			for g in [G] + L:                                          # (the corners catch the lane's edge: a plot that only just fitted may be too small then)
				clicks(g.C.slice(0, 3))
				f._hover = g.C[3].p
				f._update_ghost()
				O.finish()
				G = O.now
				G["C"] = O.pts + [g.C[3]]
				FreezeLog.fine_on = QA.has("fine")
				FreezeLog.fine_parts = {}
				var t0 := Time.get_ticks_usec()
				f._click()
				ms = (Time.get_ticks_usec() - t0) / 1000.0
				if f.services.size() == n + 1:
					break
				O.again()
			if f.services.size() != n + 1:
				say(O.refused in [O.OwnPlot.words("small"), O.OwnPlot.words("steep")] and L.size() < 4, "%s %s: four clicks built nothing: '%s'" % [kind, S[3], O.refused])
				continue
			if QA.has("fine"):
				var parts_: Dictionary = FreezeLog.fine_parts
				var names := parts_.keys()
				names.sort_custom(func(a, b): return parts_[a] > parts_[b])
				print("Plots4: ms of the last click by part: ", names.slice(0, 16).map(func(n_): return "%s %.0f" % [n_, parts_[n_] / 1000.0]))
			var s: Dictionary = f.services[-1]
			G["fall"] = 0.0
			G["lane"] = 0.0
			var all: Dictionary = O.price(G)
			var gone := [had[0] - int(b0.purse), had[1] - int(b0.stock.get("stone", 0))]
			say(gone[0] == int(all.coin) and gone[1] == int(all.get("stone", 0)), "%s %s: %d coin and %d stone paid (asked %s); the last click took %.0f ms" % [kind, S[3], gone[0], gone[1], str(all), ms])
			f.finish_steps()
			await frames(3)
			f.finish_steps()
			right(kind, s, words(G))
			if StoreRules.is_kind(kind):                                # DEMO-STORE: its size and space follow the plot
				var yard := StoreRules.yard_space(kind, float(s.own_plot.area))
				say(StoreRules.yard_of(s) == yard and yard > 0 and StoreRules.space_of(s) == StoreRules.inside_of(s) + yard, "%s %s: %s, %d spaces, %d of them outside (%d m2)" % [kind, S[3],
					StoreRules.size_of(kind, float(s.own_plot.area)), StoreRules.space_of(s), yard, roundi(float(s.own_plot.area))])
			built.append([kind, G, s, S[3]])
			if QA.has("fine"):                                          # what drawing its ground costs, by part
				var V = f.gaps().view
				var own_: Dictionary = O.OwnPlot.of(s)
				var t1 := Time.get_ticks_usec()
				var edges: Array = V._edges.call(own_)
				var t2 := Time.get_ticks_usec()
				var node: Node3D = V._floor.call(own_, edges)
				var t3 := Time.get_ticks_usec()
				V._tiles = {}
				V._things()
				print("Plots4: drawn: %d pieces of edge %.0f ms, floor and walls %.0f ms, things %.0f ms" % [edges.size(), (t2 - t1) / 1000.0, (t3 - t2) / 1000.0, (Time.get_ticks_usec() - t3) / 1000.0])
				node.free()
	f.set_tool("select")
	if out != "":                                               # (a family for each cottage, so that it stands in the pictures)
		Play.waiting_by[0] = 40
	f.refresh(false)
	f.finish_steps()
	await frames(20)
	f.finish_steps()
	if out != "":
		await pictures(built, out)
	elif not built.is_empty():
		await rules(built)
	print("Plots4 done, %d wrong" % bad)
	m.get_tree().quit(1 if bad > 0 else 0)


func pictures(built: Array, out: String) -> void:
	m.get_viewport().disable_3d = false
	f._hover_ok = false
	QA.prep(m, float(QA.arg("hour", "11")))
	f._draw_preview()
	for b in built:
		var big := sqrt(float(b[1].area))
		see(b[1], 12.0 + big * 1.35, 38.0, float(QA.arg("round", "25")))
		await QA.snap(m, "%s/%s-%s.jpg" % [out, b[0], b[3]])
		if QA.has("near"):
			see(b[1], 6.0 + big * 0.9, 24.0, -30.0)
			await QA.snap(m, "%s/%s-%s-near.jpg" % [out, b[0], b[3]])
		print("Plots4: a picture of %s %s" % [b[0], b[3]])


## What the rest of the game makes of them.
func rules(built: Array) -> void:
	var over := 0                                                # a lane drawn right across one goes round it
	var none := 0
	for b in built:
		var P: PackedVector2Array = Geometry2D.offset_polygon(b[2].own_plot.poly, -0.8)[0]      # (a lane that joins another right beside one may touch its edge, as it may a house's)
		var mid: Vector2 = b[2].at
		for way: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
			var from := mid - way * 34.0
			var to := mid + way * 34.0
			if PlotField.height(from.x, from.y) < 0.5 or PlotField.height(to.x, to.y) < 0.5:
				continue
			var r: Dictionary = f.route_round([from, to])
			if not (r.bad as Array).is_empty():
				none += 1
				continue
			var line: PackedVector2Array = Plots.smooth(r.pts, false, 0.5)
			for q in Geometry2D.intersect_polyline_with_polygon(line, P):
				if (q[0] as Vector2).distance_to(q[-1]) > 0.4:
					over += 1
	say(over == 0, "lanes drawn across them: %d lead through a plot (%d find no way at all)" % [over, none])
	var inside := 0                                              # nor does a shape for houses take any of it
	for b in built:
		var P: PackedVector2Array = b[2].own_plot.poly
		var box := Quay.box_of(P).grow(6.0)
		for piece in PlotDraw.cut(PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]), f.zd_obstacles()):
			for q in Geometry2D.intersect_polygons(piece.poly, P):
				if not Geometry2D.is_polygon_clockwise(q) and Suits.size_of(q) > 0.3 and (piece.holes as Array).all(func(h): return Geometry2D.intersect_polygons(h, q).is_empty()):
					inside += 1
	say(inside == 0, "shapes for house plots drawn over them take none of their ground (%d do)" % inside)
	var got := 0
	for b in built:                                              # nothing else is built on one, and the tool that fills gaps leaves it alone
		var free := Vector2.INF
		for F in O.OwnPlot.of(b[2]).floors:
			var q := Quay.box_of(F.poly).get_center()
			if Geometry2D.is_point_in_polygon(q, F.poly) and q.distance_to(b[2].at) > 6.5:
				free = q
		if free == Vector2.INF:
			continue
		for kind in ["store_house", "shrine"]:
			f.place_kind = kind
			if f.place_service(kind, free, true, true) == "":
				got += 1
		f._hover = free
		f._hover_ok = true
		f.gaps().ground.forget()
		if not f.gaps().look(true).is_empty():
			got += 1
	say(got == 0, "other buildings on their ground: %d" % got)
	# a family for the cottage: it draws from its own cistern and from no other
	Play.waiting_by[0] = int(Play.waiting_by.get(0, 0)) + f.services.filter(func(s): return s.has("own_plot") and str(s.kind) == "cistern").size()
	f.refresh(false)
	f.finish_steps()
	await frames(2)
	for b in built.filter(func(b): return b[0] == "cistern"):
		var s: Dictionary = b[2]
		var L: Array = f.cottages_of(s)
		say(L.size() == 1 and not (s.own_plot as Dictionary).has("house"), "%s %s: %d cottage on its ground" % [b[0], b[3], L.size()])
		if L.is_empty():
			continue
		var id := str(L[0].pid)
		var w: Dictionary = f.households.water_from.get(id, {})
		say(int(Play.homes.get(id, 0)) == 1 and str(w.get("by", "")) == "cistern" and (w.get("at", Vector2.INF) as Vector2).distance_to(s.at) < 0.1, "a family moved in (%d) and draws from %s" % [int(Play.homes.get(id, 0)), str(w)])
		say(f.house_capped(id, 2), "the cottage stops at level 2")
		var h: Array = f.plots.houses.filter(func(o): return str(o.get("pid", "")) == id)
		say(h.size() == 1 and absf(float(h[0].floor_y) - float(h[0].cot_y)) < 0.01 and absf(float(h[0].cot_y) - PlotField.height(h[0].m.x, h[0].m.y)) < 0.02, "it stands on level ground, at %.2f" % (float(h[0].cot_y) if h.size() == 1 else NAN))
		say(f.cannot_remove(f.services.find(s)) != "", "it cannot be deleted while they live there: '%s'" % f.cannot_remove(f.services.find(s)))
	for k in f.households.cistern_fed:
		print("Plots4: the cistern at %s feeds %s" % [k, str(f.households.cistern_fed[k])])
	if QA.arg("save") != "":
		SaveGame.save(f, QA.arg("save"))
		print("Plots4: saved as %s: %s" % [QA.arg("save"), SaveGame.last_note])
	# deleted: the ground goes too, and half of what it cost comes back; Ctrl+Z: all of it
	for b in [built[0], built[built.size() / 2]]:
		var s: Dictionary = b[2]
		if f.cannot_remove(f.services.find(s)) != "":
			continue
		var m_: Dictionary = O.OwnPlot.of(s)
		var T: Dictionary = Towns.book(int(s.town))
		var had := [int(T.purse), int(T.stock.get("stone", 0)), O.Fills.made.size()]
		var q: Vector2 = Quay.box_of(m_.floors[0].poly).get_center()
		say(f.placed_at(q) == f.services.find(s), "%s %s: a click anywhere on its ground means it" % [b[0], b[3]])
		f.remove_service(s.at, s)
		f.finish_steps()
		var level := PlotField.height(q.x, q.y)
		say(O.OwnPlot.of(s).is_empty() and O.Fills.made.size() == had[2] - 1 and int(T.purse) - had[0] == floori(Coin.cost(b[0]) * float(Coin.cfg.refund_share)) + floori(int(m_.coin) * 0.5) and absf(level - PlotField.height_raw(q.x, q.y)) < 0.01,
			"%s %s deleted: %d coin and %d stone came back, the ground is as it was" % [b[0], b[3], int(T.purse) - had[0], int(T.stock.get("stone", 0)) - had[1]])
		tool(b[0])                                               # and once more, then Ctrl+Z
		had = [int(T.purse), int(T.stock.get("stone", 0)), O.Fills.made.size(), f.services.size()]
		var C: Array = b[1].C if b[1].has("C") else []
		if C.is_empty():
			C = Array(b[1].poly).slice(0, 4).map(func(p): return dot(p))
		clicks(C)
		f.finish_steps()
		if f.services.size() == had[3] + 1:
			say(O.take_back() and f.services.size() == had[3] and int(T.purse) == had[0] and int(T.stock.get("stone", 0)) == had[1] and O.Fills.made.size() == had[2], "%s: Ctrl+Z gives everything back (%d coin, %d stone)" % [b[0], int(T.purse) - had[0], int(T.stock.get("stone", 0)) - had[1]])
			f.finish_steps()
		else:
			print("Plots4: %s could not be built a second time there: %s" % [b[0], O.refused])
		f.set_tool("select")


## A town with such plots, saved by another run and loaded (--qasave=<slot> --loaded).
func loaded() -> void:
	var L: Array = f.services.filter(func(s): return s.has("own_plot"))
	say(L.size() == O.Fills.made.filter(func(m_): return m_.has("of")).size() and not L.is_empty(), "loaded: %d buildings on plots, each with its ground" % L.size())
	for s in L:
		right(str(s.kind), s, "loaded, at %s" % str((s.at as Vector2).round()))
		if str(s.kind) == "cistern":
			say(f.cottages_of(s).size() == 1, "loaded: its cottage stands")


## What a click costs in real play, where the town follows a little in each picture: the click itself, and the longest pictures after it. Then the same building on the same spot without a plot.
func clicks_cost(kinds: Array, tries: int) -> void:
	for kind in kinds:
		var L := find(kind, 20.0, 21.0, tries, 77).filter(func(G): return G.lane < 1.0 or kind == "cistern")
		PlotField.spread = true
		tool(kind)
		await frames(60)                                           # (its models are fetched meanwhile)
		for g in L.slice(0, 30):
			clicks(g.C.slice(0, 3))
			f._hover = g.C[3].p
			var t1 := Time.get_ticks_usec()
			f._update_ghost()
			f._draw_preview()
			var first := (Time.get_ticks_usec() - t1) / 1000.0
			var longest: int = (await _longest(60))[0]
			if O.now.get("why", "?") != "":
				O.again()
				continue
			var at: Vector2 = O.now.at
			var a: Array = await _one_click()
			say(a[2], "%s, %d m2: pulling the corner %.1f ms at once and at most %d ms in a picture after it; the click %.0f ms; the longest pictures then %s ms" % [kind, g.area, first, longest, a[0], str(a[1])])
			O.take_back()
			await _longest(400)
			f.finish_steps()
			O.pick(kind, false)
			f._hover = at
			f._hover_ok = true
			f._update_ghost()
			a = await _one_click()
			print("Plots4:   without a plot, on the same spot: %s; the click %.0f ms; the longest pictures then %s ms" % ["built" if a[2] else "it cannot stand there", a[0], str(a[1])])
			if a[2]:                                                  # (taken away while things are on their way to it: nobody may stumble over that)
				say(f.remove_service(f.services[-1].at, f.services[-1]), "%s without a plot: taken away again" % kind)
				await _longest(400)
			break
		PlotField.spread = false
		f.finish_steps()


## [ms of the click, the five longest pictures of the next 400, was it built?]
func _one_click() -> Array:
	var n: int = f.services.size()
	var t := Time.get_ticks_usec()
	f._click()
	var ms := (Time.get_ticks_usec() - t) / 1000.0
	return [ms, await _longest(400), f.services.size() == n + 1]


func _longest(n: int) -> Array:
	var all := []
	for i in n:
		var t := Time.get_ticks_usec()
		await m.get_tree().process_frame
		all.append(roundi((Time.get_ticks_usec() - t) / 1000.0))
	all.sort()
	all.reverse()
	return all.slice(0, 5)
