extends SceneTree
## KA4 (26 Dec 2026): small scraps of ground beside a quay are paved, a bank or an open piece of ground is not.
## And on the island: a street drawn behind a quay that stands gets the gap between them paved in the same rebuild; the steps and the ramps down on
## to a quay stay as they are when its outline is mended.
##   godot --headless --path . -s tests/quay_gaps_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func box(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])


## things: [[outline, name], ...]; up: Vector2 -> height.
func world(things: Array, up: Callable) -> Dictionary:
	var each := things.map(func(t): return [t[0], t[1], Quay.box_of(t[0])])
	var rings := []
	for t in things:
		if not str(t[1]) in ["slipway", "pier"]:
			Quay.laid_on(rings, Geometry2D.offset_polygon(t[0], float(Quay.cfg.gaps.mouth) * 0.5, Geometry2D.JOIN_ROUND)[0])
	return {"ground": up, "walls": func(_box: Rect2) -> Dictionary: return {"rings": rings, "each": each},
		"stop": func(p: Vector2) -> String:
			for t in things:
				if Geometry2D.is_point_in_polygon(p, t[0]):
					return str(t[1])
			return ""}


func _in_the_field() -> void:
	Households.ready()
	Growth.ready()
	Towns.ready()
	Levelling.ready()
	LaneStone.ready()
	PlotField.hill = true
	PlotField.land = "island"
	ok(Island.ready(), "the island is there")
	var f := PlotField.new()
	f.spread = true                                            # (as when the player finishes a street: the drawing would follow in later frames)
	f._frames_up = 10
	var grown := 0
	var steps := 0
	var turned := 0
	for spot: Vector2 in [Vector2(60.4, -151.4), Vector2(103.4, -33.4), Vector2(101.7, -60.0), Vector2(68.4, -143.4), Vector2(96.7, 24.0), Vector2(98.0, 12.0), Vector2(85.9, 50.0), Vector2(99.9, 0.2), Vector2(104, -45), Vector2(64, -148), Vector2(56,-156)]:
		f.plots.clear()
		f.services = []
		f._planned = []
		f.quays_changed()
		Ramps.reset()
		f.plots.generate()
		var sn: Dictionary = f.shore_snap(spot)
		if not sn.has("dir"):
			continue
		var t: Vector2 = (sn.dir as Vector2).orthogonal()
		var L := Quay.line([sn.at - t * 9.0 + sn.dir * 1.5, sn.at + sn.dir * 2.0, sn.at + t * 9.0 + sn.dir * 1.0], [false, false])
		var P: Dictionary = f.quays().look(L.pts, L.turns)
		if not P.has("poly") or (P.poly as Array).size() < 3:
			continue
		var far := 0.0
		for q in P.poly:
			far = maxf(far, (sn.at as Vector2).distance_to(q))
		var s := {"kind": "quay", "at": sn.at, "y": 0.0, "y_deck": QuayTool.deck(), "dir": sn.dir, "pts": P.pts.duplicate(), "turns": P.turns.duplicate(), "poly": P.poly.duplicate(), "far": far, "area": P.area, "town": 0, "level": 1}
		f.services = [s]
		f.refresh(true, true)
		var a0 := float(s.area)
		var was := PackedVector2Array(s.poly)
		var a: Vector2 = sn.at - sn.dir * 5.0
		f.plots.add_path([a - t * 12.0 + sn.dir * 2.0, a - t * 3.0, a + t * 5.0 - sn.dir * 1.5, a + t * 13.0 + sn.dir * 1.0], false)
		f.refresh(true, true)
		if float(s.area) > a0 + 0.5:
			grown += 1
			for q in Geometry2D.clip_polygons(PackedVector2Array(s.poly), was):
				if Quay.size(q) > 0.5:
					var c := Vector2.ZERO
					for i in Geometry2D.triangulate_polygon(q).slice(0, 3):
						c += q[i] / 3.0
					ok(absf(PlotField.height(c.x, c.y) - float(s.y_deck)) < 0.01, "and the ground there is the quay's from then on")
					break
		var again := float(s.area)
		f.refresh(true, true)
		ok(absf(float(s.area) - again) < 0.05, "one rebuild was enough at %s (%.2f, then %.2f m2)" % [spot, again, s.area])
		for w in f.quays().ways(s):
			if str(w.kind) != "steps":
				continue
			steps += 1
			# as its outline is mended: its place and way are written down, and hold
			s["held"] = f.quays()._to_hold(s)
			f.quays()._ways = {}
			ok(f.quays().ways(s).any(func(v): return str(v.kind) == "steps" and (v.top as Vector2).distance_to(w.top) < 0.001 and (v["in"] as Vector2).distance_to(w["in"]) < 0.001), "steps stay where they are at %s" % spot)
			# a ramp in their place, on a quay with room for it either way, that goes along the wall where the free choice goes straight out (or the other way about)
			var front := PackedVector2Array(s.pts)
			var beyond := front.duplicate()
			beyond.reverse()
			for q in Geometry2D.merge_polygons(PackedVector2Array(s.poly), Quay._facing(front + PackedVector2Array(Array(beyond).map(func(e): return e + sn.dir * 9.0)))):
				if Quay.size(q) > Quay.size(s.poly):
					s.poly = Array(q)
			s.far = float(s.far) + 9.0
			s.at = (s.at as Vector2) + sn.dir * 9.0
			s.pts = Array(front).map(func(e): return e + sn.dir * 9.0)
			Ramps.add({"of": "quay", "at": w.top})
			f.quays()._ways = {}
			var free: Array = f.quays().ways(s).filter(func(v): return str(v.kind) == "slope")
			if free.is_empty() or float(w.ys[0]) < float(s.y_deck):
				Ramps.reset()
				continue
			var r: Dictionary = free[0]
			for turn: int in [0, 1, -1]:
				var v := {}
				for long: float in [float(r.long), float(r.y - r.low) * 4.2, float(r.y - r.low) * 4.8]:
					if turn != int(r.turn) and not v.has("o"):
						v = Ramps.again([r.top, r["in"], r.y], turn, 1.6, long, float(r.low), {"poly": PackedVector2Array(s.poly), "solid": []})
				if not v.has("o"):
					continue
				s["held"] = [{"top": v.top, "in": v["in"], "turn": turn, "clear": v.clear, "long": v.long}]
				f.quays()._ways = {}
				var now: Array = f.quays().ways(s).filter(func(x): return str(x.kind) == "slope")
				if not now.is_empty() and int(now[0].turn) == turn:
					turned += 1
					var kept: Array = f.quays()._to_hold(s).filter(func(x): return x.has("turn"))
					ok(kept.size() == 1 and int(kept[0].turn) == turn and (kept[0].top as Vector2).is_equal_approx(v.top), "and it is written down the same again")
			Ramps.reset()
			break
	ok(grown >= 2, "a street behind a quay that stands: the gap is paved in the same rebuild (%d of 3)" % grown)
	ok(steps > 0 and turned > 0, "a ramp that stood another way than it would be laid now keeps it (%d flights, %d ways)" % [steps, turned])
	f.free()


func _init() -> void:
	Quay.ready()
	var deck := 1.2
	var flat := func(_p: Vector2) -> float: return 1.0
	var pts := [Vector2(0, 0), Vector2(20, 0)]
	var quay := PackedVector2Array([Vector2(0, 0), Vector2(20, 0), Vector2(20, 6), Vector2(12, 6), Vector2(10, 3), Vector2(8, 6), Vector2(0, 6)])   # a V in its back: 6 m2
	var lane := box(-2, 6.02, 24, 3)
	var more := func(things: Array, up: Callable, poly := quay) -> float: return Quay.size(Quay.gaps_filled(poly, pts, deck, world(things, up))) - Quay.size(poly)
	var got: float = more.call([[lane, "lane"]], flat)
	ok(absf(got - 6.4) < 0.5, "a V between the paving and a lane is paved, up to the lane (%.2f m2)" % got)
	ok(float(more.call([[lane, "lane"]], func(_p: Vector2) -> float: return deck + 2.6)) > 6.0, "also where the ground in it stands 2.6 m over the deck")
	ok(float(more.call([[lane, "lane"]], func(_p: Vector2) -> float: return deck + 3.4)) == 0.0, "not where it stands 3.4 m over it: that is a bank")
	ok(float(more.call([[box(-2, 6.02, 24, 3), "house"]], func(_p: Vector2) -> float: return deck + 1.0)) == 0.0, "a house's wall is not dug bare")
	ok(float(more.call([[box(-2, 6.02, 24, 3), "house"]], flat)) > 6.0, "on level ground it is paved up to the house")
	ok(float(more.call([], flat)) == 0.0, "with nothing behind it nothing is paved")
	var deep := PackedVector2Array([Vector2(0, 0), Vector2(20, 0), Vector2(20, 9), Vector2(16, 9), Vector2(16, 3), Vector2(4, 3), Vector2(4, 9), Vector2(0, 9)])
	ok(float(more.call([[box(-2, 9.05, 24, 3), "lane"]], flat, deep)) < 0.6, "72 m2 of open ground stay, corners and all")
	ok(float(more.call([[lane, "lane"], [box(9.5, 4.6, 1, 1), "shrine"]], flat)) == 0.0, "nor where something stands in it")
	var with_pier: float = more.call([[box(-2, 6.02, 11.8, 3), "lane"], [box(10.2, 6.02, 11.8, 3), "lane"]], flat)
	ok(with_pier > 5.5 and with_pier < 10.0, "an opening of 0.4 m counts as shut (%.2f m2)" % with_pier)
	ok(float(more.call([[box(-2, 6.02, 9.0, 3), "lane"], [box(13, 6.02, 9.0, 3), "lane"]], flat)) < 0.3, "one of 6 m does not")
	# beside the end of its edge, as by his piazza's stairs
	var plain := box(0, 0, 20, 6)
	var hole: float = more.call([[lane, "lane"], [box(-3.4, -1, 2, 8), "steps"], [box(-1.5, -1.0, 1.6, 0.9), "lane"]], flat, plain)
	ok(hole > 7.5 and hole < 9.5, "the hole between its end, the steps and the lane (%.2f m2)" % hole)
	var sea: float = more.call([[lane, "lane"], [box(-3.4, -1, 2, 8), "steps"], [box(-1.5, -1.0, 1.6, 0.9), "lane"]], func(p: Vector2) -> float: return 1.0 if p.x > 0.0 else -1.6, plain)
	ok(sea < 0.1, "deep water between them is not filled up")
	var wade: float = more.call([[lane, "lane"], [box(-3.4, -1, 2, 8), "steps"], [box(-1.5, -1.0, 1.6, 0.9), "lane"]], func(p: Vector2) -> float: return 1.0 if p.x > 0.0 else -0.6, plain)
	ok(wade > 7.5 and wade < 9.5, "N29: a narrow gap with the sea's edge in it is (%.2f m2)" % wade)
	# the sea's side of a corner stays as it was drawn
	var bent := [Vector2(0, 0), Vector2(10, 0), Vector2(10.6, -4)]
	var L := PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10.6, -4), Vector2(18, -4), Vector2(18, 6), Vector2(0, 6)])
	ok(Quay.gaps_filled(L, bent, deck, world([[lane, "lane"]], flat)).has(Vector2(10, 0)), "the corner in the edge along the water is still there")
	var twice := Quay.gaps_filled(quay, pts, deck, world([[lane, "lane"]], flat))
	ok(Quay.gaps_filled(twice, pts, deck, world([[lane, "lane"]], flat)) == twice, "a second look adds nothing")
	ok(pts.all(func(q): return twice.has(q)) and not Geometry2D.triangulate_polygon(twice).is_empty(), "its edge is where it was, and it can be paved")
	_in_the_field()
	print("Quay gaps tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
