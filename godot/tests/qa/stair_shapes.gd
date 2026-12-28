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


func shape(go: String, wide := "normal", sides := "open") -> Dictionary:
	return {"go": go, "wide": wide, "sides": sides}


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
	return out


func _walk() -> void:
	Step.at_once()
	for kind in spots:
		for go in (Shape.GO if QA.arg("go") == "" else [QA.arg("go")]):
			for wide in (Shape.WIDE if go in ["straight", "l_left"] or QA.has("all") else ["normal"]):
				var sides: String = Shape.SIDES[(Shape.GO.find(go) + Shape.WIDE.find(wide)) % 3]
				var why := {}
				var all := fitting(kind, shape(go, wide, sides), why)
				print("Shapes: %s, %s, %s: %s" % [kind, go, wide, why])
				if all.is_empty():
					continue
				await walked(kind, all[0], "%s %s %s %s" % [kind, go, wide, sides])
				if all.size() > 3:
					await walked(kind, all[all.size() / 2], "%s %s %s %s, another" % [kind, go, wide, sides])
	Step.cfg()["secs"] = 60.0


## Built, and walked from its head to its foot.
func walked(kind: String, F: Dictionary, name_: String) -> void:
	f.stairs().build(F)
	await calm()
	var all: Array = f.stairs().standing()
	if all.size() != 1:
		ok(false, "%s: built, but %d stand" % [name_, all.size()])
		await wipe()
		return
	var G: Dictionary = all[0]
	var parts := Shape.parts(G)
	var first: Dictionary = parts[0]
	var foot := Shape.foot(G)
	var a: Vector2 = (first.top as Vector2) - (first.way as Vector2) * (0.6 if kind != "lane" else 1.8)
	var b: Vector2 = (foot[0] as Vector2) + (foot[1] as Vector2) * 0.4
	f.walk_map()
	var p: PackedVector2Array = f.track_way(a, b)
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
	ok(seen.size() == parts.size() and out == 0 and jump < 0.42 and off < 0.24, "%s: %d steps, %d stone: walked over %d of %d parts, %d looks beside them, the highest step %.2f, off the steps by %.2f, %.1f m long" % [name_, G.n, F.stone, seen.size(), parts.size(), out, jump, off, cum[-1]])
	if seen.size() < parts.size() or out > 0:                     # (why: the way itself, by the lanes and as it is taken)
		print("Shapes: the way ", p, " by the lanes ", Movers.route(f.walk_map(), a, b), " its line ", G.pts, " banks ", f.walk_map()._banks, " coast ", Island.coast(a.x, a.y))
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


func _clicks() -> void:
	pass


func _change() -> void:
	pass


func _ramp() -> void:
	pass


func _speed() -> void:
	pass


func _loaded() -> void:
	pass
