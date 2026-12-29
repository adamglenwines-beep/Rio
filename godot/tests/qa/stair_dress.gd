extends "res://tests/qa/stair_shapes.gd"
## ST4 (29 Dec 2026): pots, a lamp, a shrine and an arch on the player's stairs, at every kind of edge of a saved town. Lines begin with "Dress"; the last says how many are wrong.
##   --play --plotdraw --askplots --qa=res://tests/qa/stair_dress.gd --qasave=late [--only=fits,walk,clicks,change,speed,save,new]      (without a window; save and new: a run each)
## fits: how often each has room, and why not. walk: people walk from head to foot, never through what stands there; no cart. clicks: with the real mouse: an edge, the pictures, the hammer; half
## built; a minute later; Ctrl+Z; stairs that stand get more or lose some. speed: a click, the pictures, one that is drawn. save: half built and whole. new: New game.
const X := preload("res://scripts/stair_extras.gd")
var with_ := ""


func ok(yes: bool, words_: String) -> void:
	bad += 0 if yes else 1
	print("Dress %s: %s" % ["ok   " if yes else "WRONG", words_])


func shape(go: String, wide := "normal", sides := "open", steep := "usual") -> Dictionary:
	return {"go": go, "wide": wide, "sides": sides, "steep": steep, "with": with_}


func same(a: Dictionary, b: Dictionary) -> bool:
	return Shape.alike(a, b)


func _fits() -> void:
	with_ = X.ALL
	for kind in spots:
		for go in Shape.GO:
			var n := {}
			for sides in ["open", "wall"]:
				for F in fitting(kind, shape(go, "normal", sides)):
					var no: Dictionary = f.stairs().extras_for(F.edge, F.shape)
					for k in X.KINDS:
						var w := "%s %s" % [k, no["with " + k] if no["with " + k] != "" else "OK"]
						n[w] = int(n.get(w, 0)) + 1
					if F.has("arch"):
						for e in F.arch.ends:
							n["side " + e.kind] = int(n.get("side " + e.kind, 0)) + 1
			print("Dress: %s %s: %s" % [kind, go, n])


func _walk() -> void:
	Step.at_once()
	for kind in spots:
		for go in Shape.GO:
			for sides in (["wall", "open"] if go != "straight" else Shape.SIDES):
				with_ = X.ALL
				var steep: String = QA.arg("steep") if QA.arg("steep") != "" else "usual"      # (--steep=steep / gentle)
				var all := fitting(kind, shape(go, "normal", sides, steep)).filter(func(F): return F.has("arch"))
				if all.is_empty():
					print("Dress: %s %s %s: no arch fits anywhere" % [kind, go, sides])
					continue
				var F: Dictionary = all[0]
				for G in all:
					if G.arch.ends.any(func(e): return e.kind == "house"):
						F = G
				var tag := "%s %s %s %s with %s, sides %s" % [kind, go, sides, steep, F.shape["with"], F.arch.ends.map(func(e): return e.kind)]
				await walked(kind, F, tag)
				await past(kind, F, tag)


## The way of everybody who goes over them, and round them, keeps clear of all that stands there.
func past(kind: String, F: Dictionary, tag: String) -> void:
	f.stairs().build(F)
	await calm()
	var all: Array = f.stairs().standing()
	if all.size() != 1:
		return
	var G: Dictionary = all[0]
	var as_planned: bool = G.has("arch") and str(G.shape["with"]) == str(F.shape["with"]) and ((G.arch.c as Vector2) - (G.top as Vector2)).distance_to((F.arch.c as Vector2) - (F.top as Vector2)) < 0.05 and (G.top as Vector2).distance_to(F.top) < 0.15
	ok(as_planned, "%s: it stands as it was planned%s" % [tag, "" if as_planned else ": %s, arch %s; planned %s, arch %s; heads %s and %s, %.2f to %.2f and %.2f to %.2f" % [G.shape, G.get("arch", {}), F.shape, F.arch, G.top, F.top, G.y, G.low, F.y, F.low]])
	var feet := X.Arch.feet(G.arch)
	var low := INF                                                 # (room for a head under it, whatever the steepness)
	var e0: Dictionary = X.Arch.strips(G)[0]
	for i in 7:
		var p_: Vector2 = (G.arch.c as Vector2) + (G.arch.way as Vector2) * float(G.arch.t) * (i / 6.0 - 0.5)
		for w: float in e0.ways:
			var across: float = w - ((G.arch.c as Vector2) - (e0.top as Vector2)).dot(G.arch.x)
			low = minf(low, float(G.arch.ys) + float(G.arch.k) * sqrt(maxf(0.0, pow(float(G.arch.R), 2.0) - across * across)) - f.walk_y(p_ + (G.arch.x as Vector2) * across))
	ok(low > 1.95, "%s: %.2f m of room for a head under the arch" % [tag, low])
	var things := []
	for k in ["shrine", "pots"]:
		if X.has(G.shape["with"], k):
			things.append_array(X.places(G, k, f.quays().land_y).filter(func(t): return k != "pots" or not G.sides.any(func(s): return str(G.shape.sides) == "wall" and range(s.pts.size()).any(func(i): var B := X.block(G, s, i); return not B.is_empty() and (B[0] as Vector2).distance_to(t.p) < 0.01))))      # (one on top of a wall is in nobody's way: the wall is there)
	var hit := 0
	var close := INF
	var which := ""
	var foot := Shape.foot(G)
	var tries := 0
	for a: Vector2 in [(G.top as Vector2) - (G.way as Vector2) * 2.0, (G.top as Vector2) - (G.way as Vector2) * 1.0 + (G.way as Vector2).orthogonal() * 3.0]:
		for b: Vector2 in [foot[0] + (foot[1] as Vector2) * 2.0, (foot[0] as Vector2) + (foot[1] as Vector2).orthogonal() * 3.0, (foot[0] as Vector2) - (foot[1] as Vector2).orthogonal() * 3.0, (G.top as Vector2) + (G.way as Vector2) * 1.5 + (G.way as Vector2).orthogonal() * 3.5]:
			if G.parts.any(func(z): return Geometry2D.is_point_in_polygon(b, Shape.strip(z, 0.5, 0.5))) or feet.any(func(z): return Quay.away(z, b) < 0.5):
				continue                                             # (that spot is under the stairs)
			if f.walk_y(b) < -0.4:
				continue                                             # (in the sea beside a quay)
			var p: PackedVector2Array = f.track_way(a, b)
			if p.size() < 2 or p[-1].distance_to(p[-2]) > 2.5:
				continue                                             # (no way leads there: the game then goes straight on, with these or without)
			tries += 1
			for q in Movers._fine(p, 0.2):
				if feet.any(func(z): return Geometry2D.is_point_in_polygon(q, z)):
					hit += 1
					if hit == 1:
						print("Dress: in the side of the arch: from ", _rel(G, a), " to ", _rel(G, b), " at ", _rel(G, q), " height ", f.walk_y(q), " ground ", f.height(q.x, q.y), " head ", G.y, " foot ", G.low, " the way ", Array(p).map(func(c): return [_rel(G, c), snappedf(f.walk_y(c), 0.01)]), " parts ", G.parts.map(func(z): return [_rel(G, z.top), snappedf(z.long, 0.01), snappedf(z.y, 0.01), snappedf(z.low, 0.01)]), " sides ", feet.map(func(z): return Array(z).map(func(c): return _rel(G, c))))
				if not G.parts.any(func(z): return Geometry2D.is_point_in_polygon(q, Shape.strip(z))):
					continue                                             # (who walks past beside them has the edge of the steps between)
				for t in things:
					if absf(f.walk_y(q) - float(t.at.y)) < 1.0:
						var d := (t.p as Vector2).distance_to(q) - (float(t.r) if t.id != "shrine" else 0.2)
						if d < close:
							close = d
							which = "from %s to %s: %s %s, from the head %s, the line at %s, foot %s" % [_rel(G, a), _rel(G, b), t.id, "on a step" if G.parts.any(func(z): return z.n != 0 and Geometry2D.is_point_in_polygon(t.p, Shape.strip(z))) else "on a landing or a block", _rel(G, t.p), _rel(G, q), _rel(G, foot[0])]
	ok(hit == 0 and close > 0.2, "%s: %d ways over and round them: %d looks inside a side of the arch, the nearest thing %.2f m from the line they walk%s" % [tag, tries, hit, close, "" if close > 0.2 else " (" + which + ")"])
	var node: Node = f.get_node_or_null("OwnStairs")
	var lamps := node.find_children("StairLamp", "Node3D", true, false) if node else []
	ok(not X.has(G.shape["with"], "lamp") or lamps.size() == 1 and lamps[0].find_child("DoorLight", true, false) != null and (lamps[0].find_child("DoorLight", true, false) as Node).is_in_group(DoorLamps.GROUP), "%s: its lamp burns with the town's" % tag)
	await wipe()


## A spot as seen from the head of the stairs: [to the side, out].
func _rel(F: Dictionary, p: Vector2) -> Vector2:
	var d := p - (F.top as Vector2)
	return Vector2(d.dot((F.way as Vector2).orthogonal()), d.dot(F.way)).snapped(Vector2(0.01, 0.01))


func _clicks() -> void:
	Step.cfg()["secs"] = 60.0
	for q: Array in [["pad", "straight", "wall", ["arch", "pots"]], ["pad", "l_left", "wall", ["shrine", "lamp"]], ["lane", "right", "open", ["pots", "lamp"]], ["terrace", "left", "wall", X.KINDS], ["terrace", "u_right", "wall", ["shrine", "arch"]], ["quay", "straight", "open", ["arch"]]]:
		with_ = ",".join(X.KINDS.filter(func(k): return k in q[3]))
		var kind: String = q[0]
		if not spots.has(kind):
			continue
		var sh := shape(q[1], "normal", q[2])
		var F := {}
		for G in fitting(kind, sh):
			var L := look_at_spot((G.top as Vector2) + (G.way as Vector2) * 0.15)
			if str(G.shape["with"]) == with_ and L.has("edge") and L.on == kind and (L.edge.top as Vector2).distance_to(G.top) < 1.2 and str(L.get("why", "")) in ["", "deep", "sea", "hill"]:
				F = G
				break
		var tag := "%s %s %s" % [kind, q[1], with_]
		if F.is_empty():
			print("Dress: no place to click for ", tag)
			continue
		plan().clear()
		await click_edge(F)
		if not plan().open():
			ok(false, "%s: a click at the edge opens nothing: %s" % [tag, f.note])
			continue
		town = int(plan().now.F.get("town", 0))
		var had := stone_()
		await known()
		await press("Stairs_go_%s" % q[1])
		await press("Stairs_sides_%s" % q[2])
		await known()
		var bare: int = plan().price()
		for k in q[3]:
			await press("Stairs_with_%s" % k)
			await known()
		ok(same(plan().now.sh, sh), "%s: picked with the pictures: %s, what fits %s" % [tag, plan().now.sh, plan().fits])
		var n: int = plan().price()
		ok(n - bare == (int(X.cfg.stone.arch) if "arch" in q[3] else 0), "%s: %d stone, %d without them" % [tag, n, bare])
		if q[1] == "straight":                                        # what cannot stand there is grey and says why
			var b: Button = plan().t.f.game_ui.find_child("Stairs_with_shrine", true, false)
			ok(b != null and b.disabled and b.tooltip_text.contains(f.stairs().Own.words("no_wall")), "%s: the shrine is grey: %s" % [tag, b.tooltip_text.replace("\n", " / ") if b else "no button"])
		await press("Stairs_with_%s" % q[3][0])                          # off, and on again
		ok(not X.has(plan().now.sh["with"], q[3][0]), "%s: %s off again" % [tag, q[3][0]])
		await press("Stairs_with_%s" % q[3][0])
		await press("Stairs_build")
		ok(Step.list.size() == 1 and stone_() == had - n, "%s: the hammer: begun, %d stone paid" % [tag, had - stone_()])
		await frames(6)
		for w in Step.list:
			w.t0 -= 33.0
		await frames(4)
		var N: Dictionary = f.stairs().works._nodes.values()[0]
		var up := QuayLaying.turned(N.root).filter(func(x): return x.visible).size()
		ok(int(N.stage) == 2 and N.root.find_children("ArchMass", "", true, false).size() == (1 if "arch" in q[3] else 0), "%s: half built: %d of %d things with a turn are seen" % [tag, up, N.things.size()])
		await ready_all()
		var made: Array = f.stairs().Own.made
		ok(made.size() == 1 and same(f.stairs().shape_of(made[0]), sh), "%s: a minute later they stand" % tag)
		if made.size() != 1:
			await wipe()
			continue
		# one of them taken off stairs that stand, and put there again
		await click_on(f.stairs().standing()[0])
		await known()
		ok(plan().open() and plan().picked("with", q[3][0]) and not plan().changed(), "%s: a click on them shows what they have" % tag)
		await press("Stairs_with_%s" % q[3][0])
		ok(plan().changed() and plan().price() <= 0, "%s: %s off: a change for %d stone" % [tag, q[3][0], plan().price()])
		await press("Stairs_build")
		await ready_all()
		ok(made.size() == 1 and not X.has(f.stairs().shape_of(made[0]).get("with", ""), q[3][0]) and f.stairs().standing().size() == 1, "%s: gone, the stairs stay" % tag)
		await m.play("drawn_plots")._pd_keyc(KEY_Z, true)
		await calm()
		ok(made.size() == 1 and same(f.stairs().shape_of(made[0]), sh), "%s: Ctrl+Z brings it back" % tag)
		await click_on(f.stairs().standing()[0])
		await press("Stairs_bin")
		await calm()
		ok(made.is_empty() and f.stairs().standing().is_empty(), "%s: the bin takes all of it away" % tag)
		await wipe()


func _change() -> void:                                         # another shape that has no room for them: they wait, and come back
	for kind in spots:
		with_ = "shrine"
		var all := fitting(kind, shape("l_left", "normal", "wall")).filter(func(F): return X.has(F.shape["with"], "shrine"))
		if all.is_empty():
			continue
		plan().clear()
		plan().pick["with"] = "shrine"
		plan().begin(all[0])
		await known()
		plan().choose("go", "straight")
		var gone := not X.has(plan().now.sh["with"], "shrine")
		if str(plan().now.sh.go) != "straight":
			continue
		plan().choose("go", "l_left")
		ok(gone and X.has(plan().now.sh["with"], "shrine"), "%s: straight has no shrine, back on a landing it is there again" % kind)
		plan().close()


func _speed() -> void:
	f.stairs().patience_ms = float(f.stairs().Own.cfg.patience)
	for w: String in ["", X.ALL]:
		with_ = w
		var looks_ := []
		var clicks_ := []
		var steps := []
		var draws := []
		for kind in spots:
			for F in fitting(kind, shape("straight", "normal", "wall")).slice(0, 5) + fitting(kind, shape("left", "normal", "wall")).slice(0, 5):
				plan().clear()
				plan().pick = shape("straight", "normal", "wall")
				look_at_spot((F.top as Vector2) + (F.way as Vector2) * 0.15)
				f.stairs()._ghost_for = 0
				var t0 := Time.get_ticks_usec()
				f._draw_preview()
				looks_.append((Time.get_ticks_usec() - t0) / 1000.0)
				t0 = Time.get_ticks_usec()
				f.stairs().click()
				clicks_.append((Time.get_ticks_usec() - t0) / 1000.0)
				for i in 14:
					t0 = Time.get_ticks_usec()
					if not plan().open() or plan().step():
						break
					steps.append((Time.get_ticks_usec() - t0) / 1000.0)
				plan().close()
				var n := Node3D.new()
				f.add_child(n)
				t0 = Time.get_ticks_usec()
				f.stairs()._draw_one(n, F, false)
				draws.append((Time.get_ticks_usec() - t0) / 1000.0)
				n.queue_free()
			await frames(1)
		for q in [["under the pointer", looks_], ["the click that opens the pictures", clicks_], ["one look at what fits", steps], ["the stones made", draws]]:
			var a: Array = q[1]
			a.sort()
			if not a.is_empty():
				print("Dress: cloud ms, with %s: %s: half under %.2f, 9 of 10 under %.2f, longest %.2f (%d)" % [w if w != "" else "nothing", q[0], a[a.size() / 2], a[int(a.size() * 0.9)], a[-1], a.size()])


func _save() -> void:
	Step.cfg()["secs"] = 60.0
	with_ = X.ALL
	var a := fitting("pad", shape("l_left", "normal", "wall")).filter(func(F): return F.has("arch"))
	var b := fitting("terrace", shape("left", "normal", "wall")).filter(func(F): return F.has("arch"))
	f.stairs().build(a[0])
	await ready_all()
	f.stairs().build(b[0])
	await frames(6)
	for w in Step.list:
		w.t0 -= 24.0
	await frames(4)
	loading = {"it": JSON.stringify(told_(), "", true)}
	f.save_game("dress")
	await frames(6)
	f.load_game("dress")
	for i in 400:
		await frames(1)


func told_() -> Array:
	return [Step.list.map(func(w): return [w.m.shape, (w.F.arch.c as Vector2).snapped(Vector2(0.01, 0.01)), snappedf(Step.share(w), 0.1)]), f.stairs().on_ground().map(func(F): return [F.shape, (F.arch.c as Vector2).snapped(Vector2(0.01, 0.01)), X.places(F, "pots", f.quays().land_y).size()])]


func _loaded() -> void:
	ok(JSON.stringify(told_(), "", true) == loading.it, "saved and loaded half built: %s and %s" % [told_(), loading.it])
	await frames(20)
	await ready_all()
	ok(Step.list.is_empty() and f.stairs().standing().size() == 2 and f.stairs().standing().all(func(F): return F.has("arch")), "and finished after it")


func _new() -> void:
	with_ = X.ALL
	Step.at_once()
	f.stairs().build(fitting("terrace", shape("left", "normal", "wall"))[0])
	await calm()
	f.stairs().plan.pick["with"] = "arch"
	f.new_game() if f.has_method("new_game") else m.new_game()
	await frames(20)
	ok(f.stairs().Own.made.is_empty() and Step.list.is_empty() and f.stairs().plan.auto() and f.stairs().plan.want == "" and f.find_children("ArchMass", "", true, false).is_empty(), "a new game has none, and nothing stays picked")


func _ramp() -> void:                                            # with pots and a lamp: a ramp, and steps again with both; with an arch: never
	with_ = "pots,lamp"
	await super()
	Step.at_once()
	with_ = "arch"
	for kind in spots:
		var all := fitting(kind, shape("straight", "grand", "wall")).filter(func(F): return F.has("arch"))
		if all.is_empty():
			continue
		f.stairs().build(all[0])
		await calm()
		var R := f.ramps().flights().filter(func(x): return x.of == "own") as Array
		var o: Dictionary = f.ramps().offer(R[0]) if not R.is_empty() else {}
		ok(str(o.get("why", "")) == str(Shape.cfg().words.ramp_arch), "%s: with an arch no ramp: %s" % [kind, o.get("why", "it offers one")])
		await wipe()


## The wall of a house beside the stairs: found where it is blank, refused at a window or a door. Every wall of the town is asked, half a metre before it, at each of its bays and between them.
func _houses() -> void:
	var t: float = X.cfg.arch.thick if not X.cfg.is_empty() else 0.9
	var n := {"blank": 0, "open": 0, "wrong": 0}
	for h in f.plots.houses:
		var node: Node = f.house_nodes.get(h.key)
		if node == null or not node.has_meta("info"):
			continue
		var walls: Array = node.get_meta("info").walls
		for i in mini(walls.size(), (h.local as Array).size()):
			var w: Dictionary = f._wall(h, i)
			var u := t
			while u < float(w.len) - t:
				var p: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * u + (w.out as Vector2) * 0.5
				if not f.plots.houses.any(func(o): return not is_same(o, h) and (o.c as Vector2).distance_to(p) < 9.0):       # (else that one's wall may be nearer)
					var g: float = f.stairs()._house_beside(p, -(w.out as Vector2), t, 4.0)
					var near := INF
					for bay in walls[i].bays:
						if str(bay.ground) != "plain" or (bay.get("upper", []) as Array).any(func(k): return str(k) != "plain"):
							near = minf(near, absf(float(bay.u) - u))
					n["blank" if g > 0.0 else "open"] += 1
					if g == 0.0 or g > 0.0 and near < t * 0.5 + float(X.cfg.arch.window) * 0.5 + 0.3 or g < 0.0 and near > 2.2:
						n.wrong += 1
				u += 0.5
	ok(n.wrong == 0 and n.blank > 0 and n.open > 0, "the walls of houses by themselves: %s" % n)
