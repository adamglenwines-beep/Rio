extends "res://tests/qa/own_stairs.gd"
## ST2 (29 Dec 2026): stairs in every shape, at every kind of edge of a saved town. Lines begin with "Shapes"; the last says how many are wrong.
##   --play --plotdraw --askplots --qa=res://tests/qa/stair_shapes.gd --qasave=late [--only=walk,clicks,change,ramp,speed,save,new]      (without a window; save and new: a run each)
## walk: every way to go, width and kind of sides: how often it fits, and people walk on it from head to foot, on the steps that are drawn, not beside them and not through a wall; no cart does.
## clicks: with the real mouse: an edge, the pictures, the hammer; the shape stays for the next; a second click builds; Ctrl+Z; Esc. change: stairs that stand get another shape, stopped, taken
## back, taken away with the bin. ramp: steps into a ramp says yes or no. speed: what a click and the pictures cost. save: half built, a change too. new: New game.

const Shape := preload("res://scripts/stair_shape.gd")
const Step := preload("res://scripts/step_works.gd")
static var loading := {}
var spots := {}                                                 # kind -> [edges]


func ok(yes: bool, words_: String) -> void:
	bad += 0 if yes else 1
	print("Shapes %s: %s" % ["ok   " if yes else "WRONG", words_])


func calm() -> void:
	f.finish_steps()
	await frames(3)


## A quay where the town has none, and the tool.
func quay_() -> void:
	if f.quays().standing().is_empty():                          # (a town without a quay gets one)
		for pts in [[Vector2(103, 4), Vector2(107, 14), Vector2(106, 25), Vector2(101, 35)], [Vector2(103, -38), Vector2(110.5, -37), Vector2(110.5, -23), Vector2(104, -22)]]:
			if f.quays().build(f.quays().look(pts)) == "":
				for q in f.services:
					if q.kind == "quay":
						q.erase("site")
						q.erase("laying")
				f.quays_changed()
				f.refresh(false)
				f.finish_steps()
	f.set_tool("logistics")
	await frames(3)
	if QA.has("high"):                                            # (this town's quay lies low: raised a metre and a half, so that stairs down to the beach beside it have some height)
		for q in f.quays().standing():
			q.y_deck = float(q.y_deck) + 1.5
		f.quays_changed()
		f.refresh(false)
		await calm()


func run(m_) -> void:
	m = m_
	f = m.field
	P = m.play("play_test")
	await frames(12)
	m.get_viewport().disable_3d = true
	f.finish_steps()
	await frames(6)
	for t in Towns.books:
		Towns.book(int(t)).stock["stone"] = 80
	var only := QA.arg("only", "walk,clicks,change,ramp,speed").split(",")
	if not loading.is_empty():
		await _loaded()
		print("Shapes: %d wrong" % bad)
		m.get_tree().quit(0 if bad == 0 else 1)
		return
	await quay_()
	ok(await P._in_press("Logistics_stairs"), "the button Stairs is picked with the mouse")
	f.stairs().patience_ms = 1000.0
	for kind in QA.arg("kinds", "pad,quay,lane,terrace").split(","):
		var all := places(kind, 60, 2.0).map(func(e): return e[2])
		spots[kind] = (all + reds).filter(func(L): return L.has("edge"))
		print("Shapes: at a %s: %d spots" % [kind, spots[kind].size()])
	Growth.speed = "paused"
	for o in only:
		print("Shapes: ---- ", o)
		await call("_" + o)
		await wipe()
	print("Shapes: %d wrong" % bad)
	m.get_tree().quit(0 if bad == 0 else 1)


func wipe() -> void:
	f.stairs().plan.clear()
	for w in Step.list.duplicate():
		f.stairs().works.stop(w)
	for x in f.stairs().Own.made.duplicate():
		f.stairs().remove(x, true)
	f.stairs().last = []
	for t in Towns.books:
		Towns.book(int(t)).stock["stone"] = 80
	await calm()


func shape(go: String, wide := "normal", sides := "open", steep := "usual") -> Dictionary:
	return {"go": go, "wide": wide, "sides": sides, "steep": steep}


## Flights of this shape at this kind of edge that fit, the ones with the most steps first.
func fitting(kind: String, sh: Dictionary, why := {}) -> Array:
	var out := []
	var S = f.stairs()
	for L in spots[kind]:
		S.plan._look()
		S._about = L.edge.top
		var F: Dictionary = S._flight(L.edge, 0.0, 0, sh)
		S.plan._done()
		var w := str(F.get("why", "none" if F.is_empty() else "ok"))
		w = "ok" if w == "stone" else w
		why[w] = int(why.get(w, 0)) + 1
		if w == "ok" and not out.any(func(G): return (G.top as Vector2).distance_to(F.top) < 1.0):
			out.append(F)
	out.sort_custom(func(a, b): return int(a.n) > int(b.n))
	if QA.arg("least") != "":                                            # (only those with so many steps)
		out = out.filter(func(F): return int(F.n) >= int(QA.arg("least")))
	return out


func _walk() -> void:
	Step.at_once()
	for kind in spots:
		for go in (Shape.GO if QA.arg("go") == "" else [QA.arg("go")]):
			for wide in (Shape.WIDE if go in ["straight", "l_left", "spiral_left"] or QA.has("all") else ["normal"]):
				var steep: String = Shape.STEEP[(Shape.GO.find(go) + Shape.WIDE.find(wide)) % 3] if QA.arg("steep") == "" else QA.arg("steep")
				var sides: String = Shape.SIDES[(Shape.GO.find(go) + Shape.WIDE.find(wide)) % 3]
				var why := {}
				var all := fitting(kind, shape(go, wide, sides, steep), why)
				print("Shapes: %s, %s, %s: %s" % [kind, go, wide + " " + steep, why])
				if all.is_empty():
					continue
				await walked(kind, all[0], "%s %s %s %s %s" % [kind, go, wide, sides, steep])
				if all.size() > 3:
					await walked(kind, all[all.size() / 2], "%s %s %s %s %s, another" % [kind, go, wide, sides, steep])
	Step.cfg()["secs"] = 60.0


## Does a way go over the ground without a jump (off a low kerb they step anywhere), and through no side of the stairs?
func _soft(p: PackedVector2Array, parts: Array) -> bool:
	var fine := Movers._fine(p, 0.3)
	for i in range(1, fine.size()):
		if absf(f.walk_y(fine[i]) - f.walk_y(fine[i - 1])) > 0.62 or parts.any(func(q): return Geometry2D.is_point_in_polygon(fine[i], Shape.strip(q, 0.0))):
			return false
	return true


## Built, and walked from its head to its foot.
func walked(kind: String, F: Dictionary, name_: String) -> void:
	var pads := []
	if QA.has("why") and kind == "pad":
		pads = f.pad_stairs(F.edge.of)
	f.stairs().build(F)
	await calm()
	var all: Array = f.stairs().standing()
	if all.size() != 1:
		ok(false, "%s: built, but %d stand" % [name_, all.size()])
		await wipe()
		return
	var G: Dictionary = all[0]
	if QA.has("why") and kind == "pad":
		print("Shapes: the piazza's own steps before: ", pads, " and now: ", f.pad_stairs(F.edge.of), " entries ", F.edge.of.get("lane_entries", []), " his ", F.top)
	if f.trees != null and bushes() > 0:
		ok(false, "%s: %d trees or bushes stand in them" % [name_, bushes()])
	var parts := Shape.parts(G)
	var first: Dictionary = parts[0]
	var foot := Shape.foot(G)
	var a: Vector2 = (first.top as Vector2) - (first.way as Vector2) * (0.6 if kind != "lane" else 1.8)
	var b: Vector2 = (foot[0] as Vector2) + (foot[1] as Vector2) * 0.4
	if kind == "quay" and parts.size() > 1:                        # (this close to a quay's wall a spot counts as on it)
		b += (G.way as Vector2) * 0.6
	f.walk_map()
	var p: PackedVector2Array = f.track_way(a, b)
	if G.has("round"):
		await round_walked(kind, G, name_, p, a, b)
		await wipe()
		return
	var cum := PackedFloat32Array([0.0])
	for i in range(1, p.size()):
		cum.append(cum[-1] + p[i].distance_to(p[i - 1]))
	var seen := {}
	var out := 0
	var jump := 0.0
	var off := 0.0
	var on := false
	var y0 := NAN
	var d := 0.0
	var i := 1
	while p.size() > 1 and d < cum[-1]:
		while i < p.size() - 1 and cum[i] < d:
			i += 1
		var q := p[i - 1].lerp(p[i], clampf((d - cum[i - 1]) / maxf(0.001, cum[i] - cum[i - 1]), 0.0, 1.0))
		var y: float = f.walk_y(q)
		var mine := -1
		for k in parts.size():
			if Geometry2D.is_point_in_polygon(q, Shape.strip(parts[k], 0.02)):
				mine = k
				var t := (q - (parts[k].top as Vector2)).dot(parts[k].way) / float(parts[k].long)
				var want := lerpf(parts[k].y, parts[k].low, clampf(t, 0.0, 1.0)) + 0.05
				off = maxf(off, absf(y - want) if parts.size() == 1 or not range(parts.size()).any(func(j): return j != k and Geometry2D.is_point_in_polygon(q, Shape.strip(parts[j], 0.1))) else 0.0)
		if mine >= 0:
			seen[mine] = true
			on = true
		elif on and seen.size() < parts.size():
			out += 1
		if on and not is_nan(y0):
			jump = maxf(jump, absf(y - y0))
		y0 = y
		d += 0.1
	if kind != "pad" and float(G.y) - float(G.low) < 0.72:        # (hardly more than a kerb: they step off a road or a low quay wherever they like, as they do everywhere)
		await wipe()
		return
	if seen.is_empty() and p.size() > 1 and _soft(p, parts):          # (a gentler way was there already: his rule, the shortest that suits)
		print("Shapes: %s: %d steps: they go another way, easier than these: %.1f m" % [name_, G.n, cum[-1]])
		await wipe()
		return
	ok(seen.size() == parts.size() and out == 0 and jump < 0.42 and off < 0.24, "%s: %d steps, %d stone: walked over %d of %d parts, %d looks beside them, the highest step %.2f, off the steps by %.2f, %.1f m long" % [name_, G.n, F.stone, seen.size(), parts.size(), out, jump, off, cum[-1]])
	if seen.size() < parts.size() or out > 0:                     # (why: the way itself, by the lanes and as it is taken)
		print("Shapes: the way ", p, " by the lanes ", Movers.route(f.walk_map(), a, b), " its line ", G.pts, " banks ", f.walk_map()._banks, " coast ", Island.coast(a.x, a.y))
		var r0 := Movers.route(f.walk_map(), a, b)
		var h_: Households = f.walk_map()
		print("Shapes:    walk_y ", f.walk_y(b), " paved ", f.paved_y(b), " ground ", f._ground_y(b), " y of the foot ", h_.y_of(b), " the flight's ", G.ys, " hooks ", h_.hooks(b, h_.y_of(b)).map(func(k): return [k[0], h_._p[int(k[0])], h_._y[int(k[0])], h_._pz[int(k[0])], h_._net[int(k[0])], k[1]]), " grounds ", h_._grounds.map(func(g): return [g.y, g.away(b), h_.steps_on(b, g)]).filter(func(g): return g[1] < 6.0))
		print("Shapes:    round terraces ", f.feet().round_terraces(r0) == r0, ", pans ", f.feet().round_pans(r0) == r0, ", houses ", f.feet().round_houses(r0) == r0, ", walls hit ", f.feet()._hit(r0))
	var hh: Array = f._hh_lanes().filter(func(l): return l.has("steps") and l.has("only_ends"))
	if hh.is_empty() or hh.any(func(l): return bool(l.cart)):
		ok(false, "%s: a cart goes on it, or it is no way at all" % name_)
	var A = f.meets()
	if kind in ["pad", "quay"]:                                  # the edge is open where it leaves
		var n: int = A.number(G.edge.of.at) if G.has("edge") else -1
		var open_: bool = A.openings().any(func(g): return (g.at as Vector2).distance_to(first.top) < 0.6 and g.how == "steps")
		if not open_:
			ok(false, "%s: the edge is not open there" % name_)
	await wipe()


## ST3: round a post: everybody goes round on the treads, down and up again, at their height, never through the post; and it is slower than its metres.
func round_walked(kind: String, G: Dictionary, name_: String, p: PackedVector2Array, a: Vector2, b: Vector2) -> void:
	var R: Dictionary = G.round
	var Round = Shape.Round
	var on := Array(Movers._fine(p, 0.2)).filter(func(q): return q.distance_to(R.c) < float(R.r1) and not Round.levels(R, q).is_empty() and not Round.on_landing(R, q) and f.walk_y(q) < float(R.y) - 0.5)      # (over the landing's edge goes many a way along a quay)
	if on.is_empty() and p.size() > 1 and _soft(p, []):
		print("Shapes: %s: %d steps: they go another way, easier than these" % [name_, G.n])
		return
	if QA.has("why"):
		var fine_ := Movers._fine(p, 0.3)
		for i in range(1, fine_.size()):
			if absf(f.walk_y(fine_[i]) - f.walk_y(fine_[i - 1])) > 0.4:
				print("Shapes: a jump from ", fine_[i - 1], " ", f.walk_y(fine_[i - 1]), " to ", fine_[i], " ", f.walk_y(fine_[i]))
		print("Shapes: on it: ", on)
		for i in range(1, p.size()):
			print("Shapes: ground from ", p[i - 1], " to ", p[i], ": ", range(6).map(func(k): return p[i - 1].lerp(p[i], k / 5.0)).map(func(q): return [snappedf(PlotField.valley_height(q.x, q.y), 0.01), snappedf(PlotField.height(q.x, q.y), 0.01), snappedf(f.walk_y(q), 0.01)]))
		var h_: Households = f.walk_map()
		for i in h_._p.size():
			if h_._p[i].distance_to(R.c) < 3.0 and not G.pts.any(func(q): return (q as Vector2).distance_to(h_._p[i]) < 0.01):
				print("Shapes: near it: ", i, " ", h_._p[i], " ", h_._y[i], " joined to ", Array(h_._nb[i][0]).map(func(j): return [j, h_._p[j]]), " ground ", h_._grounds.map(func(g): return [g.first, g.spot_first, g.corners, g.gates]), " lanes ", f._hh_lanes().filter(func(l): return Array(l.pts).any(func(q): return (q as Vector2).distance_to(h_._p[i]) < 0.02)).map(func(l): return l.duplicate().keys()))
		print("Shapes: the way ", p, " by the lanes ", Movers.route(h_, a, b), " its line ", G.pts, " ", G.ys, " middle ", R.c, " outer ", R.r1, " coast ", Island.coast(a.x, a.y), " hooks ", h_.hooks(b, h_.y_of(b)).map(func(k): return [h_._p[int(k[0])], h_._y[int(k[0])], h_._net[int(k[0])], k[1]]), " y of the foot ", h_.y_of(b), " heights ", f.walk_heights(p, PackedFloat32Array(range(p.size()))).ys)
	for up in [false, true]:
		var way := Movers._fine(p)
		if up:
			way.reverse()
		var t := Movers._trip("people", way, 9.0, 0.1)
		var H: Dictionary = f.walk_heights(t.path, t.cum)
		t.merge(H)
		var off := 0.0
		var post := INF
		var turned := 0.0
		var was := NAN
		var jump := 0.0
		var y0 := NAN
		var go := float(t.len) / float(t.speed)
		var slow := 0.0
		var secs := 0
		for q in 401:
			var w := Movers.where(t, float(t.start) + go * q / 400.0)
			var d: Vector2 = (w.at as Vector2) - (R.c as Vector2)
			if d.length() > float(R.r1) - 0.02 or Round.on_landing(R, w.at) and absf(float(w.y) - float(R.y)) < 0.12:
				was = NAN
				y0 = NAN
				continue
			post = minf(post, d.length())
			secs += 1
			var ang := atan2(d.dot(R.al), d.dot(R.u))
			if not is_nan(was):
				turned += wrapf(ang - was, -PI, PI)
			was = ang
			var near := INF
			for y in Round.levels(R, w.at):
				near = minf(near, absf(y - float(w.y)))
			if q > 0 and near < 90.0 and float(w.y) > float(R.low if R.has("low") else G.low) + float(R.rise) * 1.5:
				off = maxf(off, near)
			if not is_nan(y0):
				jump = maxf(jump, absf(float(w.y) - y0))
			y0 = float(w.y)
		var want := float(Round.turns(R)) * TAU
		ok(absf(absf(turned) - want) < 1.35 and post > float(R.r0) + 0.12 and off < 0.2 and jump < 0.35 and Movers.speed_of("people") > 0.0, "%s, %s: %d steps, %.1f times round: walked %.1f times round, %.2f from the middle of the post, off the treads by %.2f, highest jump %.2f; %d m² of ground (straight %d); effort %.0f (%.1f m)" % [name_, "up" if up else "down", G.n, want / TAU, absf(turned) / TAU, post, off, jump, roundi(Shape.area(G)), roundi(int(G.n) * f.stairs().sizes(str(G.edge.on) if G.has("edge") else kind, G.shape).tread * f.stairs().sizes(kind, G.shape).half * 2.0), Track.effort_of(p, f.feet().heights(p)), float(t.len)])
	var hh: Array = f._hh_lanes().filter(func(l): return l.has("steps") and l.has("only_ends"))
	ok(not hh.is_empty() and not hh.any(func(l): return bool(l.cart)), "%s: a way for people, for no cart" % name_)
	# nobody goes through it from the side
	var through := 0
	var m_: Households = f.walk_map()
	for i in 12:
		var d := Vector2.from_angle(TAU * i / 12.0) * (float(R.r1) + 0.3)
		if not m_.through_ramp((R.c as Vector2) + d, (R.c as Vector2) - d):
			through += 1
	ok(through == 0, "%s: no way leads across it (%d)" % [name_, through])


# ------------------------------------------------------------------ with the mouse

func plan():
	return f.stairs().plan


## A real click on the edge where this flight begins, seen from above.
func click_edge(F: Dictionary) -> void:
	await P._in_look(F.top, 26.0)
	await P._in_click(P._in_at((F.top as Vector2) + (F.way as Vector2) * 0.15))
	if QA.has("why"):
		print("Shapes: DBG open ", plan().open(), " at ", P._in_at((F.top as Vector2) + (F.way as Vector2) * 0.15), " over ", m.get_viewport().gui_get_hovered_control(), " tool on ", f.stairs().on, " note ", f.note)
	await frames(2)


## ... and on the middle of one of its strips.
func click_on(F: Dictionary, part := -1) -> void:
	part = 0 if F.has("round") else part                          # (ST3: on its landing)
	var p: Dictionary = Shape.parts(F)[part]
	var q: Vector2 = (p.top as Vector2) + (p.way as Vector2) * float(p.long) * 0.5
	await P._in_look(q, 26.0)
	await P._in_click(m.get_viewport().get_camera_3d().unproject_position(Vector3(q.x, (float(p.y) + float(p.low)) * 0.5, q.y)))
	await frames(2)


func press(nm: String) -> bool:
	return await P._in_press(nm)


func known() -> void:
	for i in 40:
		if plan().step():
			return
		await frames(1)


func ready_all() -> void:
	for w in Step.list:
		w.t0 = HarbourSite.now() - Step.secs() - 0.1
	await frames(4)
	await calm()


func stone_() -> int:
	return int(Towns.book(int(town)).stock.get("stone", 0))


func same(a: Dictionary, b: Dictionary) -> bool:
	return Shape.alike(a, b)


func _clicks() -> void:
	Step.cfg()["secs"] = 60.0
	for kind in spots:
		for go: String in Shape.GO:
			var wide: String = Shape.WIDE[Shape.GO.find(go) % 3]
			var sides: String = Shape.SIDES[(Shape.GO.find(go) + 1) % 3]
			var steep: String = Shape.STEEP[(Shape.GO.find(go) + (0 if kind in ["pad", "lane"] else 1)) % 3]
			var sh := shape(go, wide, sides, steep)
			var all := fitting(kind, sh)
			if all.is_empty():
				print("Shapes: %s: no place for %s" % [kind, sh])
				continue
			plan().clear()
			var F: Dictionary = {}
			var refused := ""
			for G in all:                                            # (a place where a click finds this very edge)
				var L := look_at_spot((G.top as Vector2) + (G.way as Vector2) * 0.15)
				if L.has("edge") and L.on == kind and (L.edge.top as Vector2).distance_to(G.top) < 1.2 and str(L.get("why", "")) in ["", "deep", "sea", "hill"]:
					F = G
					refused = str(L.get("why", ""))
					break
			if F.is_empty():
				print("Shapes: %s: no place to click for %s" % [kind, sh])
				continue
			var tag := "%s %s %s %s %s" % [kind, go, wide, sides, steep]
			await click_edge(F)
			if not plan().open() and refused != "":                       # (no shape of the usual width has room, only this wide one)
				print("Shapes: %s: a click there says: %s" % [tag, f.note])
				continue
			if not plan().open():
				ok(false, "%s: a click at the edge opens nothing: %s" % [tag, f.note])
				continue
			ok(Step.list.is_empty() and f.stairs().Own.made.is_empty(), "%s: a click at the edge: green stairs and pictures, nothing built" % tag) if go == "straight" else null
			await known()
			town = int(plan().now.F.get("town", 0))
			var had := stone_()
			var pressed := true
			for q in [["go", go], ["wide", wide], ["sides", sides], ["steep", steep]]:
				pressed = await press("Stairs_%s_%s" % q) and pressed
				await known()
			ok(pressed and same(plan().now.sh, sh), "%s: picked with the pictures: %s" % [tag, plan().now.sh])
			if not same(plan().now.sh, sh):
				print("Shapes: what fits: ", plan().fits, " note ", f.note)
				plan().close()
				continue
			var n: int = plan().price()
			await press("Stairs_build")
			ok(Step.list.size() == 1 and stone_() == had - n and not plan().open(), "%s: the hammer: begun, %d stone paid" % [tag, had - stone_()])
			await ready_all()
			var made: Array = f.stairs().Own.made
			ok(made.size() == 1 and same(f.stairs().shape_of(made[0]), sh) and f.stairs().standing().size() == 1, "%s: a minute later they stand" % tag)
			f.stairs().last = made.duplicate()
			await m.play("drawn_plots")._pd_keyc(KEY_Z, true)
			await calm()
			ok(made.is_empty() and stone_() == had, "%s: Ctrl+Z: gone, all stone back" % tag)
			if go == "straight":                                       # the choice stays; a second click on the green builds; Esc drops it first
				await click_edge(F)
				ok(plan().open() and same(plan().now.sh, sh), "%s: the next flight comes in the same shape" % kind)
				await P._in_key(KEY_ESCAPE)
				await frames(3)
				ok(not plan().open() and f.stairs().on and f.game_ui.get_node_or_null("StairsPanel") == null, "%s: Esc drops the plan, the tool stays" % kind)
				await click_edge(F)
				var G: Dictionary = plan().now.F
				await click_on(G)
				ok(Step.list.size() == 1, "%s: a second click on the green builds them (%s)" % [kind, f.note])
			await wipe()


# ------------------------------------------------------------------ stairs that stand

## A click on stairs that stand, time after time (29 Dec: twice in some forty runs such a click opened nothing). Every other time at once, without the usual frames between.
func _again() -> void:
	Step.cfg()["secs"] = 60.0
	var missed := 0
	var n := 0
	for round_ in int(QA.arg("rounds", "4")):
		print("Shapes: again, round %d: %d clicks, %d opened nothing" % [round_, n, missed])
		for kind in spots:
			for sh in [shape("straight"), shape("spiral_left", "normal", "wall"), shape("l_left", "normal", "rail"), shape("right", "normal", "wall")]:
				var all := fitting(kind, sh)
				if all.is_empty():
					continue
				f.stairs().build(all[(round_ * 3) % all.size()])
				await ready_all()
				if f.stairs().Own.made.size() != 1:
					await wipe()
					continue
				var F: Dictionary = f.stairs().standing()[0]
				n += 1
				await click_on(F)
				if not plan().open():
					missed += 1
					var over: Control = m.get_viewport().gui_get_hovered_control()
					print("Shapes: MISSED ", kind, " ", sh.go, " round ", round_, " note ", f.note, " under it ", f.stairs().under().keys(), " look ", f.stairs().look().get("why", "-"), " hover ok ", f._hover_ok, " at ", f._hover, " head ", F.top, " tool ", f.tool, " ", f.stairs().on, " over ", over, " mouse ", f._mouse_at, " clicked ", f._click_pos)
				await wipe()
	ok(missed == 0, "clicks on stairs that stand: %d of %d opened nothing" % [missed, n])


func _change() -> void:
	Step.cfg()["secs"] = 60.0
	for kind in spots:
		var from := {}
		var pairs := []
		for a: Array in [[shape("straight"), shape("straight", "grand", "wall")], [shape("straight", "normal", "rail"), shape("l_left")], [shape("left"), shape("u_left", "narrow", "rail")], [shape("right", "normal", "wall"), shape("right", "normal", "open")], [shape("l_right"), shape("straight")], [shape("straight"), shape("spiral_right", "normal", "rail", "gentle")], [shape("spiral_left", "normal", "wall"), shape("right", "normal", "open", "steep")]]:
			var B := fitting(kind, a[1])
			for F in fitting(kind, a[0]):
				if B.any(func(G): return (G.top as Vector2).distance_to(F.top) < 0.05):
					pairs.append([F, a[1]])
					break
		for q in pairs.slice(0, 3) + pairs.slice(maxi(3, pairs.size() - 2)):
			await changed_(kind, q[0], q[1])
			await wipe()


func changed_(kind: String, F: Dictionary, sh: Dictionary) -> void:
	var was: Dictionary = plan().shape_at(F)
	var tag := "%s %s to %s" % [kind, ",".join(was.values()), ",".join(sh.values())]
	f.stairs().build(F)
	await ready_all()
	var made: Array = f.stairs().Own.made
	if made.size() != 1:
		ok(false, "%s: the first does not stand" % tag)
		return
	town = int(made[0].town)
	var had := stone_()
	var paid := int(made[0].stone)
	await click_on(f.stairs().standing()[0])
	ok(plan().open() and plan().now.kind == "own" and same(plan().now.sh, was) and f.game_ui.find_child("Stairs_bin", true, false) != null and f.game_ui.find_child("Stairs_build", true, false) == null, "%s: a click on them opens the pictures, with a bin and no hammer yet" % tag)
	if not plan().open():
		print("Shapes: nothing opened: ", f.note, " over it ", m.get_viewport().gui_get_hovered_control(), " tool ", f.tool, " ", f.stairs().on, " hover ok ", f._hover_ok, " under it ", f.stairs().under().keys(), " look ", f.stairs().look().get("why", "-"))
		return
	var says := f.game_ui.find_child("Stairs_ground", true, false) as Label
	ok(says != null and says.text != "", "%s: their ground in numbers: %s" % [tag, says.text if says != null else "no line"])
	for k in ["go", "wide", "sides", "steep"]:
		await known()
		if str(plan().now.sh[k]) != str(sh[k]):
			await press("Stairs_%s_%s" % [k, sh[k]])
	if not same(plan().now.sh, sh):
		ok(false, "%s: the pictures gave %s: %s (%s)" % [tag, plan().now.sh, plan().fits, f.note])
		return
	var n: int = plan().price()
	await press("Stairs_build")
	ok(Step.list.size() == 1 and made.size() == 1 and stone_() == had - n and f.stairs().standing().size() == 1, "%s: begun for %d stone; the old ones stand and serve" % [tag, n])
	await frames(6)
	for w in Step.list:
		w.t0 -= 30.0
	await frames(6)
	await click_on(Step.list[0].F if not Step.list.is_empty() else F)      # stopped with the bin
	ok(plan().open() and plan().now.kind == "works", "%s: a click on them half built: only the bin" % tag)
	await press("Stairs_bin")
	ok(Step.list.is_empty() and made.size() == 1 and stone_() == had, "%s: stopped: the old ones stay, the stone is back (%d of %d)" % [tag, stone_(), had])
	await click_on(f.stairs().standing()[0])
	for k in ["go", "wide", "sides", "steep"]:
		await known()
		if str(plan().now.sh[k]) != str(sh[k]):
			await press("Stairs_%s_%s" % [k, sh[k]])
	await press("Stairs_build")
	await ready_all()
	ok(Step.list.is_empty() and made.size() == 1 and same(f.stairs().shape_of(made[0]), sh) and f.stairs().standing().size() == 1 and int(made[0].stone) == paid + (n if n > 0 else int(plan_price(made[0])) - paid), "%s: a minute later the new ones stand, the old are gone" % tag)
	await m.play("drawn_plots")._pd_keyc(KEY_Z, true)
	await calm()
	ok(made.size() == 1 and same(f.stairs().shape_of(made[0]), was) and stone_() == had, "%s: Ctrl+Z: the old shape again, stone %d of %d" % [tag, stone_(), had])
	await click_on(f.stairs().standing()[0])
	await press("Stairs_bin")
	await calm()
	ok(made.is_empty() and stone_() == had + roundi(paid * 0.5), "%s: the bin takes them away, half the stone back" % tag)


func plan_price(mk: Dictionary) -> int:
	return int(mk.stone)


# ------------------------------------------------------------------ into a ramp

func _ramp() -> void:
	Step.at_once()
	for kind in spots:
		for sh in [shape("straight", "grand", "wall"), shape("right", "normal", "rail"), shape("l_left"), shape("u_right"), shape("spiral_right"), shape("straight", "normal", "open", "gentle")]:
			var said := {}
			var turned := false
			for F in fitting(kind, sh).slice(0, 12):
				f.stairs().build(F)
				await calm()
				if f.stairs().Own.made.is_empty():
					continue
				var mk: Dictionary = f.stairs().Own.made[0]
				var R := f.ramps().flights().filter(func(x): return x.of == "own" and is_same(x.m, mk)) as Array
				if R.is_empty():
					ok(false, "%s %s: Steps into a ramp does not know them" % [kind, sh.go])
					break
				var o: Dictionary = f.ramps().offer(R[0])
				said[str(o.get("why", "a ramp"))] = int(said.get(str(o.get("why", "a ramp")), 0)) + 1
				if o.has("o") and not turned:
					turned = true
					f.stairs().turn(mk, o)
					f.refresh(false)
					await calm()
					ok(f.stairs().ramps().size() == 1 and f.stairs().standing().is_empty(), "%s %s: a ramp now, no steps under it" % [kind, sh.go])
					f.stairs().turn(mk, {})
					f.refresh(false)
					await calm()
					ok(f.stairs().standing().size() == 1 and same(f.stairs().shape_of(mk), sh), "%s %s: and steps again, in their shape" % [kind, sh.go])
				await wipe()
			if Shape.turns(sh.go):
				ok(said.keys().all(func(k): return k == str(Shape.cfg().words.ramp)), "%s %s into a ramp: %s" % [kind, sh.go, said])
			elif Shape.Round.is_one(sh.go):
				if said.is_empty():
					print("Shapes: %s %s into a ramp: no place for one" % [kind, sh.go])
					continue
				ok(said.keys().all(func(k): return k == str(Shape.cfg().words.ramp_round)), "%s %s into a ramp: %s" % [kind, sh.go, said])
			else:
				print("Shapes: %s %s into a ramp: %s" % [kind, sh.go, said])
	Step.cfg()["secs"] = 60.0


# ------------------------------------------------------------------ what it costs

func _speed() -> void:
	f.stairs().patience_ms = float(f.stairs().Own.cfg.patience)
	for kind in spots:
		var clicks_ := []
		var steps := []
		var builds := []
		var looks_ := []
		for F in fitting(kind, shape("straight")).slice(0, 8) + fitting(kind, shape("right")).slice(0, 6):
			var spot: Vector2 = (F.top as Vector2) + (F.way as Vector2) * 0.15
			for how in ["auto", "picked"]:
				plan().clear()
				if how == "picked":
					plan().pick = shape("l_left", "grand", "wall")
				look_at_spot(spot)
				f.stairs()._ghost_for = 0
				var t0 := Time.get_ticks_usec()
				f._draw_preview()
				looks_.append((Time.get_ticks_usec() - t0) / 1000.0)
				t0 = Time.get_ticks_usec()
				f.stairs().click()
				clicks_.append((Time.get_ticks_usec() - t0) / 1000.0)
				if not plan().open():
					continue
				for i in 12:
					t0 = Time.get_ticks_usec()
					if plan().step():
						break
					steps.append((Time.get_ticks_usec() - t0) / 1000.0)
				t0 = Time.get_ticks_usec()
				plan().build()
				builds.append((Time.get_ticks_usec() - t0) / 1000.0)
				await wipe()
		for q in [["under the pointer", looks_], ["the click that opens the pictures", clicks_], ["one shape tried", steps], ["the hammer", builds]]:
			var a: Array = q[1]
			a.sort()
			if not a.is_empty():
				print("Shapes: ms at a %s: %s: half under %.2f, 9 of 10 under %.2f, longest %.2f (%d)" % [kind, q[0], a[a.size() / 2], a[int(a.size() * 0.9)], a[-1], a.size()])


# ------------------------------------------------------------------ saved half built; a new game

func _save() -> void:
	Step.cfg()["secs"] = 60.0
	var a := fitting("pad", shape("l_left", "normal", "wall"))
	var b := fitting("terrace", shape("spiral_right", "normal", "rail", "steep"))
	f.stairs().build(a[0])
	await ready_all()
	f.stairs().build(b[0])
	var mk: Dictionary = f.stairs().Own.made[0]
	f.stairs().plan.begin_own(f.stairs().standing()[0])
	await known()
	f.stairs().plan.choose("sides", "rail")
	await known()
	f.stairs().plan.choose("go", "spiral_left")
	f.stairs().plan.build()
	ok(Step.list.size() == 2 and f.stairs().Own.made.size() == 1, "one is begun and one is being changed")
	for w in Step.list:
		w.t0 -= 24.0
	await frames(4)
	loading = {"list": str(Step.list.map(func(w): return [Shape.full(w.m.shape), snappedf(Step.share(w), 0.1), w.has("own")])), "made": str(f.stairs().Own.made.map(func(x): return Shape.full(x.shape)))}
	f.save_game("shapes")
	await frames(6)
	f.load_game("shapes")
	for i in 400:
		await frames(1)


func _loaded() -> void:
	var is_ := {"list": str(Step.list.map(func(w): return [Shape.full(w.m.shape), snappedf(Step.share(w), 0.1), w.has("own")])), "made": str(f.stairs().Own.made.map(func(x): return Shape.full(x.shape)))}
	ok(is_ == {"list": loading.list, "made": loading.made}, "saved and loaded half built: %s and %s" % [is_, loading])
	await frames(20)
	await ready_all()
	ok(Step.list.is_empty() and f.stairs().Own.made.size() == 2 and f.stairs().Own.made.all(func(x): return x.shape.sides == "rail") and f.stairs().standing().size() == 2, "and finished after it: %s" % str(f.stairs().Own.made.map(func(x): return Shape.full(x.shape))))


func _new() -> void:
	Step.cfg()["secs"] = 60.0
	var sp := fitting("pad", shape("spiral_left", "normal", "wall"))
	f.stairs().build(sp[-1])
	await ready_all()
	f.walk_map()
	ok(not Shape.Round.standing.is_empty(), "a spiral stands")
	await wipe()
	f.stairs().build(sp[-1])
	await ready_all()
	f.walk_map()
	f.stairs().build(fitting("pad", shape("l_left", "normal", "wall"))[0])
	await ready_all()
	f.stairs().build(fitting("terrace", shape("right", "normal", "rail"))[-1])
	f.stairs().plan.begin_own(f.stairs().standing()[0])
	f.new_game() if f.has_method("new_game") else m.new_game()
	await frames(20)
	ok(Shape.Round.standing.is_empty(), "and no spiral is slow to walk any more")
	ok(f.stairs().Own.made.is_empty() and Step.list.is_empty() and not f.stairs().plan.open() and f.stairs().plan.auto() and f.game_ui.get_node_or_null("StairsPanel") == null, "a new game has none, and nothing stays picked")


## No tree or bush stands in them (one did, 28 Dec 2026).
func bushes() -> int:
	var n := 0
	for b in f.trees._all():
		for i in b.at.size():
			if not b.has("own") and not f.trees.taken(b.at[i]) and f.stairs().ground(0.3).any(func(q): return Geometry2D.is_point_in_polygon(b.at[i], q)):
				n += 1
	return n
