extends RefCounted
## N5 (28 Dec 2026): stairs the player places himself, a button in Logistics. He points at the edge of raised ground (a piazza, a quay, a road, a terrace)
## and sees the flight as it will be, green with its price or red with the reason; a click builds it, a click on one of his takes it away.
## The list of them is scripts/own_stairs.gd, numbers and words data/stairs.json. Used by preload, without a class_name.
##
## One owner for each flight. On a piazza his are among the piazza's own (PlotField._flight_tops), on a quay among the quay's (QuayTool._find_ways): they are
## drawn, walked on and made into ramps by the same code as those the game makes by itself. Those from a road or a terrace belong to nobody yet: they are
## here (on_ground), drawn from the same stones (scripts/flight_stone.gd), and walked as a short lane of steps. Where his stand the game makes none of its own.
##
## A new kind of raised ground (N26: terraces under placed buildings) needs one more entry in _edges() and one in _resolve().

const Own := preload("res://scripts/own_stairs.gd")
const WORLD := 19.0                         # how far round a spot what stands there is gathered: the longest flight and half a square (metres)
const RampGround := preload("res://scripts/ramp_ground.gd")
const RampStone := preload("res://scripts/ramp_stone.gd")
const FlightStone := preload("res://scripts/flight_stone.gd")
const Works := preload("res://scripts/step_works.gd")
const WorksView := preload("res://scripts/step_works_view.gd")
const Shape := preload("res://scripts/stair_shape.gd")
const ShapedStone := preload("res://scripts/shaped_stone.gd")
const Plan := preload("res://scripts/stair_plan.gd")
const Extras := preload("res://scripts/stair_extras.gd")
const Joins := preload("res://scripts/stair_joins.gd")

var f: PlotField
var on := false                             # the tool is picked (in the Logistics row)
var last := []                              # what Ctrl+Z takes back: the marks built since the tool was picked
var _ghost := {}                            # what the last look gave, and what for
var _ghost_for := 0
var _ground := []
var _ground_for := 0
var _shown := ""
var works: WorksView                       # ST1: those that are being built
var plan: Plan                             # ST2: the shape he picks, and the stairs he is choosing it for
var joins: Joins                           # TERR1: roads that end at stairs
var _root: Node3D = null


func _init(field: PlotField) -> void:
	f = field
	Own.ready()
	works = WorksView.new(field)
	plan = Plan.new(self)
	joins = Joins.new(self)
	preload("res://scripts/stair_extras_view.gd").mats = field.mats
	patience_ms = float(Own.cfg.patience)


# ------------------------------------------------------------------ what stands

## His flights at a piazza, as PlotField._flight_tops gives them: [[head, way], ...].
func tops(s: Dictionary) -> Array:
	var out := []
	for m in Own.made:
		if m.on == "pad" and not shaped(m) and _pad_near(m) == s:
			var e := _pad_top(s, m)
			if not e.is_empty():
				out.append(e)
	return out


func _pad_near(m: Dictionary) -> Dictionary:
	return f.ramps()._pad_of(m)


## Where a flight of his begins on the edge as it is now, or [] where the piazza stands too low there or its edge has moved away.
func _pad_top(s: Dictionary, m: Dictionary) -> Array:
	var way: Vector2 = m["in"]
	var top: Vector2 = f.ramps()._edge_at(s, m.at, way)
	if is_inf(top.x) or top.distance_to(m.at) > float(Own.cfg.moved) + 4.0:
		return []
	return [top, way] if float(s.pad_y) - f.quays().land_y(top + way * 1.3) >= float(Own.cfg.least) - 0.02 else []


## ST2: is this one of the shapes the game had not before (scripts/stair_shape.gd)? Those are nobody's part, at a piazza and a quay too: they are among on_ground(), drawn and walked here.
static func shaped(m: Dictionary) -> bool:
	return m.has("shape")


## Where his shaped ones leave a piazza, for without() and for the key of its flights: [[head, way], ...].
func shaped_tops(s: Dictionary) -> Array:
	var out := []
	for m in Own.made:
		if m.on == "pad" and shaped(m) and _pad_near(m) == s:
			out.append([m.at, m.out])
	return out


## The game's own flights that keep clear of his: list = [[head, way], ...] of a piazza.
func without(list: Array, his: Array) -> Array:
	return list if his.is_empty() else list.filter(func(t): return not his.any(func(h): return (h[0] as Vector2).distance_to(t[0]) < float(Ramps.cfg.open.pin)))


## His flights from a quay's edge down to the ground beside it, as QuayTool._find_ways lists its ways.
func of_quay(s: Dictionary) -> Array:
	var out := []
	for m in Own.made:
		if m.on != "quay" or m.has("ramp") or shaped(m):
			continue
		var F := _at_quay(s, m)
		if not F.is_empty() and not F.has("why"):
			F["own"] = m
			F.merge({"in": F.way, "off": 0.0, "how": [Own.cfg.rise, Own.cfg.tread, Own.cfg.half, 0.5]})
			out.append(F)
	return out


func _at_quay(s: Dictionary, m: Dictionary) -> Dictionary:
	if Quay.away(s.poly, m.at) > float(Own.cfg.moved):
		return {}
	var e := Own.on_edge(QuayStone.outward(PackedVector2Array(s.poly)), true, m.at, float(Own.cfg.smooth), -1.0)
	return _down(e[0], m["in"], float(s.y_deck), f.quays().land_y) if not e.is_empty() else {}


func _on_land(m: Dictionary) -> Dictionary:
	return _land_from(edge_of(m) if shaped(m) else _resolve(m), m)


## His flight as it is from this edge.
func _land_from(E: Dictionary, m: Dictionary) -> Dictionary:
	if E.is_empty():
		return {}
	if m.has("now"):
		var out: Vector2 = m.get("out", m["in"])
		return _shape_at(E, out, m.now) if not plain(E.on, m.now) else _turned(E.top, out, out.orthogonal() * Shape.hand(str(m.now.go)), E.y, f.quays().land_y, E.on)
	if shaped(m):
		return _shape_at(E, m.out, m.shape)
	return _down(E.top, m["in"], E.y, f.quays().land_y) if not m.has("out") else _turned(E.top, m.out, m["in"], E.y, f.quays().land_y, E.on)


# ------------------------------------------------------------------ the terrace they lean on is made higher or lower (TH1)
# They go up and down with it, step by step as the masons pass. Where his shape no longer reaches the ground they go another way, as wide and with the same sides (mark "now"), and back to
# his own as soon as that fits again. Only where no way is left do they go, with half their stone; the terrace's plan says both beforehand (terrace_plan.gd words()).

var _edges_were := {}                      # the head of one of his at a terrace -> [the edge's height, its spot]
var _grew_for := -1

## In every picture (terrace_view.gd): has the ground of a terrace moved since the last one?
func grew() -> void:
	if _grew_for == Terraces.version:
		return
	_grew_for = Terraces.version
	var being: Array = Works.list.filter(func(w): return w.what == "stairs").map(func(w): return w.m)
	var were := _edges_were
	_edges_were = {}
	var moved := false
	var gone := false                                              # (the terrace was pulled down, or taken back)
	for m in Own.made + being:
		if m.on != "terrace":
			continue
		var E := edge_of(m)
		var is_ := [snappedf(E.y, 0.01), E.top] if not E.is_empty() else []
		_edges_were[m.at] = is_
		if were.get(m.at, is_) == is_ and not is_.is_empty():
			continue
		moved = true
		gone = gone or is_.is_empty()
		if m.has("ramp"):
			_stands(m)                                                  # (a ramp that no longer fits is steps again)
		refit(m)
	if gone:
		tidy()
	if moved:
		draw()
		works.tidy()


## Does one of his at a terrace need another way to go, or can it have its own again? True = something changed.
func refit(m: Dictionary) -> bool:
	if m.on != "terrace" or m.has("ramp"):
		return false
	var was: Dictionary = m.get("now", {})
	var heads := []
	for F in _ground:
		if F.own.at == m.at:
			heads.append_array(Shape.parts(F).map(func(p): return p.top))
	m.erase("now")
	var E := edge_of(m)
	if not E.is_empty() and _land_from(E, m).has("why"):
		var to := _other_way(E, m, heads, Works.of_mark(m))
		if not to.is_empty():
			m["now"] = to
	if was.hash() == (m.get("now", {}) as Dictionary).hash():
		return false
	Ramps.version += 1
	return true


## A shape for this flight of his at an edge where his own does not reach the ground: {} = there is none.
func _other_way(E: Dictionary, m: Dictionary, heads: Array, being: Dictionary) -> Dictionary:
	var e := E.duplicate()
	e["way"] = m.get("out", m["in"])
	e["of"] = {}                                                   # (the masons are still at this very wall)
	var his := shape_of(m)
	var side := "right" if str(his.go).ends_with("right") else "left"
	var gos: Array = Shape.GO.filter(func(g): return str(g).ends_with(side)) + Shape.GO.filter(func(g): return not str(g).ends_with(side))
	var round_: Callable = func(g): return Shape.Round.is_one(g)      # (ST3: round a post only where his went round one, or nothing else fits)
	gos = gos.filter(round_) + gos.filter(func(g): return not round_.call(g)) if round_.call(str(his.go)) else gos.filter(func(g): return not round_.call(g)) + gos.filter(round_)
	var kept := [plan.skip, works.but, _rec_kept]
	plan.skip = plan.skip + heads
	works.but = being
	_near_for = 0                                                  # (what was gathered before counts that one as in the way)
	_rec_kept = f.meets()
	_about = e.top
	var out := {}
	for wide in ([his.wide, "normal", "narrow"] if his.wide == "grand" else [his.wide, "narrow"]):
		for go: String in gos:
			var F := _flight(e, 0.0, 0, Shape.full({"go": go, "wide": wide, "sides": his.sides, "steep": his.get("steep", "usual"), "with": his.get("with", "")})) if out.is_empty() else {}
			if not F.is_empty() and str(F.get("why", "stone")) == "stone":
				out = (F.get("shape", F.get("look")) as Dictionary).duplicate()
	plan.skip = kept[0]
	works.but = kept[1]
	_near_for = 0
	_rec_kept = kept[2]
	return out


## If the terrace `old` were as this plan of its height says: [how many of his flights there would go another way, how many could not stay].
func if_as(plan_: Dictionary, old: Dictionary) -> Array:
	var out := [0, 0]
	var mine := []
	for m in Own.made:
		if m.on == "terrace" and not m.has("ramp"):
			var E := edge_of(m)
			if not E.is_empty() and is_same(E.of, old):
				mine.append([m, on_ground().filter(func(F): return is_same(F.own, m))])
	if mine.is_empty():
		return out
	f.meets()                                                      # (asked before the ground is another one for a moment)
	Terraces.as_if(plan_, old, func(w: Dictionary) -> void:
		w["instead"] = old.id                                         # (its edge, not the old one's)
		for q in mine:
			var bare: Dictionary = q[0].duplicate()
			bare.erase("now")
			var E := edge_of(bare)
			if E.is_empty() or _land_from(E, bare).has("why"):
				var heads := []
				for F in q[1]:
					heads.append_array(Shape.parts(F).map(func(p): return p.top))
				out[1 if E.is_empty() or _other_way(E, bare, heads, Works.of_mark(q[0])).is_empty() else 0] += 1)
	return out


## ST2: the edge a flight of his stands at, as it is now, as _edges() gives one: {"on", "top", "way" (out), "y", "of", "far", ("n")}, or {}.
func edge_of(m: Dictionary) -> Dictionary:
	var way: Vector2 = m.get("out", m["in"])
	match str(m.on):
		"pad":
			var s := _pad_near(m)
			var top: Vector2 = f.ramps()._edge_at(s, m.at, way) if not s.is_empty() else Vector2.INF
			if is_inf(top.x) or top.distance_to(m.at) > float(Own.cfg.moved) + 4.0:
				return {}
			return {"on": "pad", "top": top, "way": way, "y": float(s.pad_y), "of": s, "far": 0.0}
		"quay":
			for s in f.quays().standing():
				if Quay.away(s.poly, m.at) <= float(Own.cfg.moved):
					var e := Own.on_edge(QuayStone.outward(PackedVector2Array(s.poly)), true, m.at, float(Own.cfg.smooth), -1.0)
					if not e.is_empty():
						return {"on": "quay", "top": e[0], "way": way, "y": float(s.y_deck), "of": s, "far": 0.0}
			return {}
	return _resolve(m)


## ST2: a shape (scripts/stair_shape.gd) at an edge.
func _shape_at(E: Dictionary, out: Vector2, sh: Dictionary) -> Dictionary:
	var S := sizes(E.on, sh)
	var land: Callable = f.quays().land_y
	var F := Shape.make(E.top, out, float(E.y), str(sh.go), S, func(top: Vector2, way: Vector2, y: float) -> Dictionary: return _down(top, way, y, land, S.rise, S.tread, S.half, S.most), land, int(sh.get("n1", 0)))
	F["shape"] = sh.duplicate()
	if F.has("n1"):
		F.shape["n1"] = F.n1
	if str(sh.get("with", "")) != "" and not F.has("why"):          # ST4
		F["held"] = _held(F, land)
		Extras.settle(F, str(sh["with"]), land)
	return F


## ... how far down a flight along the wall the raised ground still stands beside it as high as at the head: a lamp, a shrine or an arch needs it there. (A road bends away, a terrace ends.)
func _held(F: Dictionary, land: Callable) -> float:
	if (F.parts as Array).size() < 2 or (F.parts[1].way as Vector2).dot(F.way) > 0.5 or str(F.shape.go).begins_with("l_"):
		return 0.0
	var p: Dictionary = F.parts[1]
	var by: Vector2 = (p.top as Vector2) - (F.way as Vector2) * (float(p.half) + 0.35)
	var d := 0.0
	while d < float(p.long) + float(F.half) * 2.0:
		var q := by + (p.way as Vector2) * d
		if maxf(float(land.call(q)), f.paved_y(q)) < float(F.y) - 0.4:
			return d - 0.4
		d += 0.4
	return INF


## ST4: what stands about a flight that an arch over it must keep clear of, or can be built against (StairArch.settle).
func _around(F: Dictionary, E: Dictionary) -> Dictionary:
	var W := _world(_about if (_about as Vector2).distance_to(F.top) < 4.0 else F.top)
	var host := int(E.of) if E.on == "lane" else -1
	var pad: PackedVector2Array = _rec().surf[E.n].poly if E.has("n") else PackedVector2Array()
	var clash := func(q: PackedVector2Array, end: Dictionary) -> String:
		var box := Quay.box_of(q)
		for g: Array in W.flights:
			if not plan.skip.any(func(t): return (t as Vector2).distance_to(g[3]) < 0.15) and box.intersects(g[0]) and Own.meet(q, g[1]):
				return g[2]
		var short := q
		if end.kind == "house":                                       # (built against a house: that wall was looked at already)
			short = PackedVector2Array([q[0], q[1].move_toward(q[0], 0.15), q[2].move_toward(q[3], 0.15), q[3]])
		for g: Array in W.solid:
			if box.intersects(g[0]) and Own.meet(short, g[1]):
				return g[2]
		for d: Vector2 in W.doors:
			if Quay.away(q, d) < float(Own.cfg.door):
				return "door"
		for L: Array in W.lanes:
			var keep := float(f.plots.half_w) - (0.15 if int(L[0]) == host else 0.0)
			if box.grow(keep).intersects(L[3]) and Array(q).any(func(p): return Geometry2D.get_closest_point_to_segment(p, L[1], L[2]).distance_to(p) < keep):
				return "road"
		if not pad.is_empty() and Own.meet(q, pad):
			return "bend"
		return ""
	return {"clash": clash, "house": _house_beside}


## ... a house's wall that stands along the stairs, seen from their edge `from` to `out`: metres to it where it is blank for the arch's thickness, less than 0 where a window or a door is
## in the way there; 0 = none near.
func _house_beside(from: Vector2, out: Vector2, thick: float, _top: float) -> float:
	var A: Dictionary = Extras.Arch.C()
	var far := float(A.house)
	for h in f.plots.houses:
		if (h.c as Vector2).distance_to(from) > float(h.get("r", 8.0)) + far + 6.0:
			continue
		for i in (h.local as Array).size():
			var w: Dictionary = f._wall(h, i)
			var d := (from - (w.p as Vector2)).dot(w.out)
			var u := (from - (w.p as Vector2)).dot(w.dir)
			if (w.out as Vector2).dot(-out) < 0.96 or d < 0.0 or d > far or u < -thick or u > float(w.len) + thick:
				continue
			var node: Node = f.house_nodes.get(h.key)
			if u < thick * 0.5 + 0.1 or u > float(w.len) - thick * 0.5 - 0.1 or node == null or not node.has_meta("info") or i >= (node.get_meta("info").walls as Array).size():
				return -maxf(d, 0.01)
			for bay in node.get_meta("info").walls[i].bays:
				var open_: bool = str(bay.ground) != "plain" or (bay.get("upper", []) as Array).any(func(k): return str(k) != "plain")
				if open_ and absf(float(bay.u) - u) < DoorStepsView.half_of(bay) * 2.0 + thick * 0.5 + float(A.window) * 0.5:
					return -maxf(d, 0.01)
			return d + 0.06
	return 0.0


## ST4: what these stairs could have beside their shape: "with pots" ... -> "" or the word why not. (The pictures beside the plan.)
func extras_for(E: Dictionary, sh: Dictionary) -> Dictionary:
	var want: Dictionary = sh.duplicate()
	want["with"] = ""
	want.erase("n1")
	var F := _shape_at(E, E.way, want) if not Shape.Round.is_one(str(sh.go)) else {}      # (ST3: nothing stands on a spiral: they need its whole width)
	var out := {}
	if not F.has("parts"):
		for k in Extras.KINDS:
			out["with " + k] = "no_room"
		return out
	F["held"] = _held(F, f.quays().land_y)
	_about = F.top
	var no := Extras.settle(F, Extras.ALL, f.quays().land_y, _around(F, E))
	for k in no:
		out["with " + k] = no[k]
	return out


## How high and deep a step is there, and half how wide.
func sizes(on_: String, sh: Dictionary) -> Dictionary:
	var C: Dictionary = Levelling.cfg
	var by := float(Shape.cfg().wide[str(sh.get("wide", "normal"))])
	var st: Array = Shape.cfg().steep[str(sh.get("steep", "usual"))]      # ST3
	var wall: bool = on_ == "terrace" and str(sh.get("go", "straight")) != "straight" and not str(sh.go).begins_with("l_")      # TERR1: these stay beside the terrace's wall
	var most := ceili(int(Own.cfg.along_wall.most if wall else Own.cfg.most) / float(st[0]) - 0.01)            # (as high as the usual ones, in more or fewer steps)
	if on_ == "pad":
		return {"rise": float(C.step_rise) * float(st[0]), "tread": float(C.step_tread) * float(st[1]), "half": float(C.step_width) * 0.5 * by, "by": by, "wide": str(sh.get("wide", "normal")), "most": most}
	return {"rise": float(Own.cfg.rise) * float(st[0]), "tread": float(Own.cfg.tread) * float(st[1]), "half": float(Own.cfg.half) * by, "by": by, "wide": str(sh.get("wide", "normal")), "most": most, "over": float(Own.cfg.along_wall.over) if wall else 0.0}


## Is this shape at this kind of edge one the game had before ST2? Then it stays what it was.
static func plain(on_: String, sh: Dictionary) -> bool:
	return str(sh.wide) == "normal" and str(sh.sides) == "open" and str(sh.get("steep", "usual")) == "usual" and str(sh.get("with", "")) == "" and (str(sh.go) == "straight" or str(sh.go) in ["left", "right"] and on_ in ["lane", "terrace"])


## The shape of one of his that stands.
func shape_of(m: Dictionary) -> Dictionary:
	if m.has("now"):
		return m.now
	if shaped(m):
		return m.shape
	var sh := Shape.usual()
	if m.has("out"):
		sh.go = "left" if (m["in"] as Vector2).dot((m.out as Vector2).orthogonal()) > 0.0 else "right"
	return sh


## ST1: one that is being built, as the edge under it is now; {} or {"why"} where it no longer fits.
func again(m: Dictionary) -> Dictionary:
	if shaped(m):
		return _on_land(m)
	match str(m.on):
		"pad":
			var s := _pad_near(m)
			var e := _pad_top(s, m) if not s.is_empty() else []
			var C: Dictionary = Levelling.cfg
			return _down(e[0], e[1], float(s.pad_y), f.quays().land_y, float(C.step_rise), float(C.step_tread), float(C.step_width) * 0.5) if not e.is_empty() else {}
		"quay":
			for q in f.quays().standing():
				var F := _at_quay(q, m)
				if not F.is_empty():
					return F
			return {}
	return _on_land(m)


## N5c: all the player placed or made that a quay's ways can hang on, as one number: ramps, his flights at a piazza or a quay near by, and his ramps. (Not his steps at a road or a terrace.)
func for_quay(s: Dictionary) -> int:
	var far := float(s.far) + 90.0
	return hash([Ramps.made, Own.made.filter(func(m): return not shaped(m) and (m.on in ["pad", "quay"] or m.has("ramp")) and (m.at as Vector2).distance_to(s.at) < far), Own.made.filter(func(m): return shaped(m) and m.on == "quay" and (m.at as Vector2).distance_to(s.at) < far).map(func(m): return [m.at, m.shape, m.has("ramp")])])


## The mark in the list as it is now that is the same as `m` (it may have been taken away and built again), or m itself.
func living(m: Dictionary) -> Dictionary:
	for o in Own.made:
		if is_same(o, m):
			return m
	for o in Own.made:                                             # (by its place: the old one may have been made into a ramp since it was noted down)
		if o.on == m.on and (o.at as Vector2).distance_to(m.at) < 0.01 and (o["in"] as Vector2).distance_to(m["in"]) < 0.01:
			return o
	return m


## The quay's ways without those steps the game made where his stand.
func quay_ways(s: Dictionary, ways: Array) -> Array:
	var his := of_quay(s)
	var gone := _ramp_heads("quay")
	if not gone.is_empty():                                         # (nor any beside the head of a ramp of his)
		ways = ways.filter(func(w): return str(w.kind) != "steps" or not gone.any(func(q): return Own.meet(q, Own.strip(w.top, w["in"], w.long, w.half))))
	for m in Own.made:                                             # ST2: his shaped ones are not among the quay's ways, but keep the game's own away as those do
		if m.on == "quay" and shaped(m) and not m.has("ramp") and Quay.away(s.poly, m.at) <= float(Own.cfg.moved):
			var F := _on_land(m)
			if F.has("parts"):
				var all := shapes(F, float(Own.cfg.apart))
				ways = ways.filter(func(w): return str(w.kind) != "steps" or not all.any(func(q): return Own.meet(q, Own.strip(w.top, w["in"], w.long, w.half))))
	if his.is_empty():
		return ways
	var shapes := his.map(func(w): return Own.strip(w.top, w.way, w.long, w.half, float(Own.cfg.apart)))
	return ways.filter(func(w): return str(w.kind) != "steps" or not shapes.any(func(q): return Own.meet(q, Own.strip(w.top, w["in"], w.long, w.half)))) + his


## Does one of his belong to nobody, so that it is seen to here?
static func here(m: Dictionary) -> bool:
	return (m.on in ["lane", "terrace"] or shaped(m)) and not m.has("ramp")


## His flights from roads and terraces, and (ST2) his shaped ones from anywhere: [{"top", "way", "half", "long", "n", "y", "low", "pts", "ys", "own" (its mark)}, ...].
func on_ground() -> Array:
	if not Own.made.any(here):
		return []
	if f.old_town():
		return _ground
	var key := hash([Ramps.version, f._lane_ys_key, Terraces.version, Levelling.pads, f.quays().standing().size()])
	if key == _ground_for:
		return _ground
	_ground_for = key
	_ground = []
	for m in Own.made:
		if here(m):
			var F := _on_land(m)
			if not F.is_empty() and not F.has("why"):
				F["own"] = m
				F["on"] = m.on
				_ground.append(F)
	return _ground


# ------------------------------------------------------------------ made into a ramp
# Steps into a ramp, clicked on one of his from a road, a terrace or a quay (on a piazza it is the piazza's own ramp: RampTool): the ramp of R2, for which the edge he
# built at stands in for the piazza's. It is in the list RampTool.on_ground() gives, so everything that knows ramps knows it: who walks there, grass, plots, meetings.

var _ramps := []
var _ramps_for := 0
var _making := false

## His ramps from roads, terraces and quays, as RampTool.on_ground gives them ("mark" = his mark, "own").
func ramps() -> Array:
	if not Own.made.any(func(m): return m.has("ramp")):
		return []
	if _making or f.old_town() or f.lanes_behind and not _ramps.is_empty():     # (a lane was drawn and the town's lanes are not laid anew yet: as they stood)
		return _ramps
	var key := hash([f.ramps()._ground_key(), Terraces.version])
	if key == _ramps_for:
		return _ramps
	_making = true
	var steps := f.walk_steps
	var out := []
	for m in Own.made:
		if m.has("ramp"):
			var r := _ramp_of(m, m.ramp, out)
			if r.has("o"):
				r["mark"] = m
				out.append(r)
	_ramps = out
	_ramps_for = hash([f.ramps()._ground_key(), Terraces.version])
	f.walk_steps = steps
	_making = false
	return _ramps


## The ramp a flight of his becomes, or is (how = its numbers), or {"why"}: what the player is told.
func _ramp_of(m: Dictionary, how: Dictionary, others: Array) -> Dictionary:
	if Shape.turns(str(shape_of(m).go)) or Shape.Round.is_one(str(shape_of(m).go)):                            # ST2
		return {"why": Shape.cfg().words.ramp if not Shape.Round.is_one(str(shape_of(m).go)) else Shape.cfg().words.ramp_round}
	if Extras.has(str(shape_of(m).get("with", "")), "arch"):         # ST4 (a cart does not fit under it)
		return {"why": Shape.cfg().words.ramp_arch}
	var E := _quay_edge(m) if m.on == "quay" else edge_of(m)
	if E.is_empty():
		return {"why": str(f.ramps().words().no)}
	var top: Vector2 = E.top
	var way: Vector2 = m.get("out", m["in"])
	if m.has("ramp") and top.distance_to(m.ramp.at) < 0.1:
		top = m.ramp.at
	var host := _host(m, E, top, way)
	var D := _down(top, way, float(E.y), f.quays().land_y)
	var foot := top + way * (1.0 if D.has("why") else float(D.long))
	var low := float(E.y) - 0.5 if D.has("why") else float(D.low)
	var W: Dictionary = f.ramps().open_world({"at": E.of.at if E.on in ["quay", "pad"] else top + Vector2(0.001, 0.0), "pad_y": float(E.y), "edge": host.edge}, [foot, low, top, way], f.ramps()._ground + others)
	W.lanes = host.lanes.call(W.lanes)
	var T := [top, way, float(E.y) + 0.05]
	var r := {}
	if how.has("long"):
		r = RampGround.stand(T, W, how)
	if not r.has("o"):
		r = RampGround.find(T, W, how)
	if not r.has("o"):
		return r
	if r.both:
		Ramps.join(r, f.paved_y)
	r["reach"] = float(Ramps.cfg.reach.pad)
	r["own"] = m
	r["both_ends"] = m.on == "terrace"
	return f.ramps().as_way(r, {"kind": "stairs", "head": top, "top": foot, "in": way, "ys": [low], "head_y": float(E.y)}, [top - way * 1.2, float(E.y)])


func _quay_edge(m: Dictionary) -> Dictionary:
	for s in f.quays().standing():
		if Quay.away(s.poly, m.at) <= float(Own.cfg.moved):
			var e := Own.on_edge(QuayStone.outward(PackedVector2Array(s.poly)), true, m.at, float(Own.cfg.smooth), -1.0)
			if not e.is_empty():
				return {"on": "quay", "top": e[0], "way": e[1], "y": float(s.y_deck), "of": s}
	return {}


## What stands in for the piazza: "edge" = the raised ground the ramp leaves, as an outline; "lanes" = the lanes about, without the piece of road that is that ground.
func _host(m: Dictionary, E: Dictionary, top: Vector2, way: Vector2) -> Dictionary:
	var far := float(Ramps.cfg.open.most) + 4.0
	if m.on == "quay":
		return {"edge": PackedVector2Array(E.of.poly), "lanes": func(L): return L}
	if m.on == "pad":                                              # (ST2: a shaped flight at a piazza)
		return {"edge": f.ramps()._edge(E.of), "lanes": func(L): return L}
	if m.on == "terrace":
		var line := PackedVector2Array()
		var back := PackedVector2Array()
		var w: PackedVector2Array = E.of.line
		var near := Own.on_edge(w, false, top, 0.5, 1.0)
		var into := (top - (near[0] as Vector2)).length() if not near.is_empty() else 0.3
		for i in w.size():
			if w[i].distance_to(top) < far:
				var t := (w[mini(i + 1, w.size() - 1)] - w[maxi(i - 1, 0)]).normalized().orthogonal()
				t = t if t.dot(way) > 0.0 or line.is_empty() and t.dot(way) >= 0.0 else (t if not line.is_empty() and t.dot(way) == 0.0 else -t)
				line.append(w[i] - t * into)
				back.insert(0, w[i] - t * (into + 4.0))
		return {"edge": line + back, "lanes": func(L): return L}
	var pts: PackedVector2Array = f.plots.lines[E.of].pts
	var a := int(E.k)
	var b := a
	while a > 0 and pts[a - 1].distance_to(top) < far and pts[a - 1].distance_to(pts[a]) < 5.0:
		a -= 1
	while b < pts.size() - 1 and pts[b + 1].distance_to(top) < far:
		b += 1
	var strip := Geometry2D.offset_polyline(pts.slice(a, b + 1), f.plots.half_w, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT)
	strip.sort_custom(func(x, y): return x.size() > y.size())
	var first := pts[a]
	var last := pts[b]
	return {"edge": strip[0] if not strip.is_empty() else PackedVector2Array(), "lanes": func(all: Array):
		var out := []
		for L in all:
			if int(L.li) != int(E.of):
				out.append(L)
				continue
			var i := (L.pts as PackedVector2Array).find(first)
			var j := (L.pts as PackedVector2Array).find(last)
			for q: Array in [[0, i], [j + 1, L.pts.size()]]:
				if q[0] >= 0 and q[1] - q[0] > 1:
					out.append({"li": L.li, "pts": L.pts.slice(q[0], q[1]), "half": L.half, "busy": L.busy.slice(q[0], q[1])})
		return out}


## His flights that Steps into a ramp can take, as RampTool.flights lists them.
func for_ramps() -> Array:
	var out := []
	for F in standing():
		if F.own.on != "pad" or shaped(F.own):
			out.append({"of": "own", "at": F.top, "m": living(F.own), "w": {"kind": "steps", "top": F.top, "in": F.way, "half": F.half, "long": F.long, "low": F.low, "y": F.y},
				"shapes": Shape.parts(F).map(func(p): return [Shape.strip(p), float(p.low), float(p.y)]) if F.has("parts") else [[Own.strip(F.top, F.way, F.long, F.half), float(F.low), float(F.y)]]})
	for r in ramps():
		out.append({"of": "own", "at": r.was.head, "m": r.own, "w": r.was, "ramp": r, "shapes": [[Ramps.shape(r), float(r.low), float(r.y)]]})
	return out


func ramp_offer(m: Dictionary) -> Dictionary:
	return _ramp_of(m, {}, ramps())


## Steps -> ramp -> steps.
func turn(m: Dictionary, r: Dictionary) -> void:
	if m.has("ramp"):
		m.erase("ramp")
	else:
		m["ramp"] = {"at": r.was.head}
		RampGround.keep(m.ramp, r)
	Ramps.version += 1


func _ramp_heads(kind: String) -> Array:
	return ramps().filter(func(r): return r.own.on == kind).map(func(r): return PackedVector2Array(Ramps.shape(r, 0.0, 0.3)))


## The edge under a flight from a road or a terrace as it is now: {"top", "y"}, or {} where it has gone.
func _resolve(m: Dictionary) -> Dictionary:
	var best := {}
	for E in (_lane_edges(m.at, float(Own.cfg.moved)) if m.on == "lane" else _terrace_edges(m.at, float(Own.cfg.moved))):
		if (E.way as Vector2).dot(m.get("out", m["in"])) > 0.8 and (best.is_empty() or E.far < best.far):
			best = E
	return best


## A flight from `top` along `way` down to where the ground is, {"why"} where it does not come down.
func _down(top: Vector2, way: Vector2, y: float, land: Callable, rise := 0.0, tread := 0.0, half := 0.0, most := 0) -> Dictionary:
	rise = float(Own.cfg.rise) if rise == 0.0 else rise
	tread = float(Own.cfg.tread) if tread == 0.0 else tread
	half = float(Own.cfg.half) if half == 0.0 else half
	if y - float(land.call(top + way * 0.7)) < float(Own.cfg.least) and y - float(land.call(top + way * 1.3)) < float(Own.cfg.least):
		return {"why": "flat"}
	var n := 0
	var low := 0.0
	most = int(Own.cfg.most) if most == 0 else most
	var i := 1
	while i <= most + 1:
		n = i
		low = land.call(top + way * (i * tread))
		var gap := y - i * rise - low - 0.02
		if gap <= 0.0:
			break
		if low < -0.3:                                             # (the open sea, with a step still over it: it only gets deeper)
			return {"why": "sea"}
		i = maxi(i + 1, mini(i + int(gap / (rise + tread * 2.0)), most + 1)) if i <= most else i + 1   # (far above the ground the next steps cannot reach it: ground is no steeper than 2 to 1 upwards; asking the ground is the dear part)
	if n < 2:                                                      # (the ground rises to the very first step: this is not where it falls away)
		return {"why": "flat"}
	if n > most:
		return {"why": "sea" if low < 0.0 else "deep"}
	if low < -float(Own.cfg.wet) and f.feet().depth(top + way * n * tread) > float(Own.cfg.wet):
		return {"why": "sea"}
	var long := n * tread
	low = minf(low, y - 0.05)
	var pts := [top - way * 0.9, top]
	var ys := [y, y]
	var cuts := maxi(1, ceili(long / 0.7))
	for k in range(1, cuts + 1):
		pts.append(top + way * long * k / cuts)
		ys.append(lerpf(y, low, float(k) / cuts))
	pts.append(top + way * (long + 0.4))
	ys.append(land.call(pts[-1]))
	return {"kind": "steps", "top": top, "way": way, "half": half, "long": long, "n": n, "y": y, "low": low, "pts": pts, "ys": ys}


## ... with a level landing at its head, from which the steps go down along the wall (`way` = along it, `out` = away from it): where the hill falls away more steeply
## than steps can, as below most terraces; the foot of the wall lies just as deep there as at its head. "land" = {"at": where it begins on the edge, "out"}.
func _turned(top: Vector2, out: Vector2, way: Vector2, y: float, land: Callable, on_ := "") -> Dictionary:
	var half := float(Own.cfg.half)
	var A: Dictionary = Own.cfg.along_wall if on_ == "terrace" else {"most": Own.cfg.most, "over": Own.cfg.over}      # TERR1
	var head := top + out * half + way * half
	var F := _down(head, way, y, land, 0.0, 0.0, 0.0, int(A.most))
	if F.has("why"):
		return F
	for k in range(1, int(F.n) + 1, 2):                             # (where the wall bends towards them they would go into it, where it bends away the ground may be a pit)
		for sd: float in [-0.8, 0.8]:
			var p := head + way * (k - 0.5) * float(F.long) / int(F.n) + out * half * sd
			var g: float = land.call(p)
			var h := y - k * (y - float(F.low)) / int(F.n)
			if g > h + float(Own.cfg.into) or g < h - float(A.over):
				return {"why": "deep" if on_ != "terrace" or g < h else "bend" if g > y - 0.3 or Terraces.walls.any(func(w): return p.distance_to(Terraces.near_on_wall(w, p)) < 0.8) else "hill"}      # (TERR1: at a wall the true reason, for it is said)
	F["land"] = {"at": top, "out": out}
	F.pts = [top - out * 0.9, top, top + out * half] + (F.pts as Array).slice(1)
	F.ys = [y, y, y] + (F.ys as Array).slice(1)
	return F


## The ground a flight stands on, as one or two shapes: its steps, and its landing.
static func shapes(F: Dictionary, more := 0.0, long := 0.0) -> Array:
	if F.has("parts"):                                             # ST2
		var last: Dictionary = F.parts[-1]
		return F.parts.map(func(p): return Shape.strip(p, more, long if is_same(p, last) else 0.0)) + (Extras.Arch.feet(F.arch, more) if F.has("arch") else [])      # (ST4: and what its arch stands on)
	var half := float(F.half)
	var out := [Own.strip(F.top, F.way, float(F.long) + long, half, more)]
	if F.has("land"):
		out.append(Own.strip(F.land.at, F.land.out, half * 2.0, half, more))
	return out


## The ground his flights from roads and terraces take, with room to step off at the foot: no plot, no lane, no building is laid there. (Those at a piazza or a quay are among its own.)
func ground(foot := 0.0, more := 0.0) -> Array:
	var out := []
	for F in on_ground():
		out.append_array(shapes(F, more, foot))
	return out + works.ground(foot, more)                          # ST1: and those being built, wherever they are


## The strips where his flights leave a road: no low wall there (as FootWays.gaps).
func gaps() -> Array:
	var out := []
	for F in on_ground():
		if F.has("parts"):                                            # ST2
			out.append(Own.strip((F.top as Vector2) - (F.way as Vector2) * 0.5, F.way, 0.5 + float(F.long), float(F.half)))
			out.append_array((F.parts as Array).slice(1 if not F.has("round") else -1).map(func(p): return _off_edge(p.top, p.way, float(p.long), float(p.half), F.way)))
			continue
		var a: Vector2 = F.land.at if F.has("land") else F.top
		var d: Vector2 = F.land.out if F.has("land") else F.way
		out.append(Own.strip(a - d * 0.5, d, 0.5 + (float(F.half) * 2.0 if F.has("land") else float(F.long)), float(F.half)))
		if F.has("land"):
			out.append(_off_edge(F.top, F.way, float(F.long), float(F.half), F.land.out))
	for r in ramps():
		if r.own.on == "lane":
			out.append(Own.strip((r.was.head as Vector2) - (r.was["in"] as Vector2) * 0.6, r.was["in"], 1.4, float(r.wide) * 0.5))
	return out


## The strip of steps that go down along the edge they leave, without the hand's breadth next to it: the road's own low wall stays between the two (ST2: where the road bent away there was a dark hole).
func _off_edge(top: Vector2, way: Vector2, long: float, half: float, out: Vector2) -> PackedVector2Array:
	var by := float(Shape.cfg().off_edge) * 0.5 if absf(way.dot(out)) < 0.5 else 0.0
	return Own.strip(top + out * by, way, long, half - by)


## TERR1: where his flights begin on a terrace's edge, for the wall there: [[the head, the way out, half how wide], ...].
func heads() -> Array:
	var out := []
	for F in on_ground():
		if F.own.on == "terrace":
			var p: Dictionary = Shape.parts(F)[0]
			out.append([p.top, F.land.out if F.has("land") else F.way, float(p.half)])
	return out


## ... and as short lanes for the walking map: come on to at both ends, from no side; no mule and no cart.
func lanes() -> Array:
	Shape.Round.standing = rounds().map(func(R): return [R[1].c, float(R[1].r1)])      # (ST3)
	return on_ground().map(func(F):
		var L := {"pts": F.pts, "ys": F.ys, "closed": false, "cart": false, "steps": true, "only_ends": true, "ground": true, "both_ends": F.own.on == "terrace"}
		if F.has("parts"):                                            # ST2: nobody goes through them from the side ...
			L["walls"] = (F.parts as Array).map(func(p): return Own.strip((p.top as Vector2) + (p.way as Vector2) * 0.05, p.way, float(p.long) - 0.1, float(p.half) - 0.05))
			if F.has("arch"):                                             # ST4: nor through what the arch stands on
				L["walls"] += Extras.Arch.beside(F.arch, 0.2).map(func(q): return q[0])
		if F.own.on == "lane":                                        # ... nor down the bank beside them
			var head: Vector2 = F.land.at if F.has("land") else F.top
			var foot: Vector2 = Shape.foot(F)[0]
			L["bank"] = [head, foot, float(F.y), head.distance_to(foot) + float(Shape.cfg().bank)]
		return L)


## The heights people walk at on them: as PlotField._walk_flights.
func walked() -> Array:
	var out := []
	for F in on_ground():
		for p: Dictionary in F.get("parts", []).slice(0, 1 if F.has("round") else 99):                       # ST2 (a landing is one broad step at its height)
			var r := (float(p.y) - float(p.low)) / maxi(1, int(p.n)) if p.n > 0 else 0.18
			out.append([p.top, p.way, float(p.long), float(p.half), float(p.y) + 0.05 + (0.0 if p.n > 0 else r), float(p.long) / int(p.n) if p.n > 0 else 99.0, r])
		if F.has("parts"):
			continue
		var y := float(F.y) + 0.05
		var rise := (float(F.y) - float(F.low)) / int(F.n)
		out.append([F.top, F.way, float(F.long), float(F.half), y, float(F.long) / int(F.n), rise])
		if F.has("land"):                                            # (one broad step at its height)
			out.append([F.land.at, F.land.out, float(F.half) * 2.0, float(F.half), y + rise, 99.0, rise])
	return out


## ST3: his spirals, for the heights people walk at on them (PlotField.stand_height, walk_heights): [the box round one, what it is ("round")].
func rounds() -> Array:
	return on_ground().filter(func(F): return F.has("round")).map(func(F): return [Rect2(F.round.c, Vector2.ZERO).grow(float(F.round.r1) + 1.0), F.round])


## Does the way from a to b go over one of his flights? (FootWays.climbs: a terrace's wall is no hindrance there.)
func over(a: Vector2, b: Vector2) -> bool:
	for r in ramps():
		var way: Vector2 = r.was["in"]
		var q := Own.strip((r.was.head as Vector2) - way * 1.4, way, 1.4 + float(r.wide), float(r.wide) * 0.5)
		if [a, b].all(func(p): return Geometry2D.is_point_in_polygon(p, q) or Geometry2D.is_point_in_polygon(p, Ramps.shape(r, 0.0, 0.3))):
			return true
	for F in on_ground():
		if F.has("parts"):                                            # ST2
			var ps := shapes(F, 0.0, 0.6) + [Own.strip((F.top as Vector2) - (F.way as Vector2), F.way, 1.2, float(F.half))]
			if [a, b].all(func(p): return ps.any(func(q): return Geometry2D.is_point_in_polygon(p, q))):
				return true
			continue
		var qs := [Own.strip((F.top as Vector2) - (F.way as Vector2) * 1.0, F.way, float(F.long) + 1.6, float(F.half))]
		if F.has("land"):
			qs.append(Own.strip((F.land.at as Vector2) - (F.land.out as Vector2) * 1.0, F.land.out, float(F.half) * 2.0 + 1.0, float(F.half)))
		if [a, b].all(func(p): return qs.any(func(q): return Geometry2D.is_point_in_polygon(p, q))):
			return true
	return false


## The piazza was taken away, the road deleted, the wall pulled down: what stood on it goes too, with half its stone. Asked at every new plan, after the lanes' heights.
func tidy() -> void:
	works.tidy()
	if Own.made.is_empty():
		return
	var back := 0
	for m in Own.made.duplicate():
		if not _stands(m) and not (refit(m) and _stands(m)):
			back += _give_back(m, float(Own.cfg.back))
			Own.drop(m)
			last = last.filter(func(o): return not is_same(o, m))
	if back > 0:
		_say(Own.words("lost") % back)
		f._lane_heights()


func _stands(m: Dictionary) -> bool:
	if m.has("ramp"):                                              # (a ramp for which there is no room any more: the steps again)
		if ramps().any(func(r): return is_same(r.own, m)):
			return true
		m.erase("ramp")
		Ramps.version += 1
	if shaped(m):                                                  # ST2
		return on_ground().any(func(F): return is_same(F.own, m))
	match str(m.on):
		"pad":
			var s := _pad_near(m)
			return not s.is_empty() and not _pad_top(s, m).is_empty()
		"quay":
			return f.quays().standing().any(func(q): return of_quay(q).any(func(w): return is_same(w.own, m)))
	return on_ground().any(func(F): return is_same(F.own, m))


# ------------------------------------------------------------------ edges

## The record of meetings, asked for once in a look: to find out whether it still holds takes a third of a millisecond each time.
var _rec_kept: RefCounted = null
func _rec() -> RefCounted:
	return _rec_kept if _rec_kept != null else f.meets()


## Every edge of raised ground near the pointer: [{"on", "top" (the spot on it), "way" (out), "y", "far", "of"}, ...].
func _edges() -> Array:
	var near := float(Own.cfg.near)
	var out := []
	var A: RefCounted = _rec()
	var h: Vector2 = f._hover
	for n in A.surf.size():
		var s: Dictionary = A.surf[n]
		if not s.has("firm") or not (s.box as Rect2).grow(near + 5.0).has_point(h):
			continue
		var best := []
		for p: Vector2 in [h, _on_y(s.y)]:
			var e := Own.on_edge(s.ring, true, p, float(Own.cfg.smooth), -1.0)
			if not e.is_empty() and (best.is_empty() or e[2] < best[2]):
				best = e
		if not best.is_empty() and best[2] <= near:
			out.append({"on": "pad" if s.k == "piazza" else "quay", "top": best[0], "way": best[1], "y": s.y, "far": best[2], "of": s.s, "n": n})
	var ns: Array = f.plots.nearest_sample(h)                      # (the slow part is to find the road: the spot where the ray comes through its height is asked of the same one)
	if int(ns[0]) >= 0 and int(ns[0]) < f.lane_ys.size():
		for p: Vector2 in [h, _on_y(f.lane_ys[int(ns[0])][int(ns[1])])]:
			for E in _lane_side(int(ns[0]), int(ns[1]), p, near * 0.6):
				if not out.any(func(o): return o.on == "lane" and (o.top as Vector2).distance_to(E.top) < 0.5):   # (the same spot twice)
					out.append(E)
	out.append_array(_terrace_edges(h, near))
	return out


## Where the eye's ray comes through a height.
func _on_y(y: float) -> Vector2:
	if f._ray.is_empty():
		return f._hover
	var p: Vector3 = f._ray[0] + f._ray[1] * ((f._ray[0].y - y) / maxf(0.01, -f._ray[1].y))
	return Vector2(p.x, p.z)


## The two sides of the road nearest to a spot.
func _lane_edges(p: Vector2, near: float) -> Array:
	var ns: Array = f.plots.nearest_sample(p)
	return _lane_side(int(ns[0]), int(ns[1]), p, near)


## ... of the road li, near its point k: the nearest of its points is looked for from there, step by step.
func _lane_side(li: int, k: int, p: Vector2, near: float) -> Array:
	if li < 0 or li >= f.lane_ys.size() or li >= f.plots.lines.size():
		return []
	var L: Dictionary = f.plots.lines[li]
	var pts: PackedVector2Array = L.pts
	for go: int in [1, -1]:
		while k + go >= 0 and k + go < pts.size() and pts[k + go].distance_squared_to(p) < pts[k].distance_squared_to(p):
			k += go
	if pts[k].distance_to(p) > f.plots.half_w + near:
		return []
	var i := maxi(0, k - 1)
	var j := mini((L.pts as PackedVector2Array).size() - 1, k + 1)
	if i == j or _rec_kept != null and not _rec_kept.paving_at(p) < 0:   # (asked only under the pointer: the record of meetings itself asks where his flights are)
		return []
	var t := (L.pts[j] - L.pts[i] as Vector2).normalized()
	var on_ := Geometry2D.get_closest_point_to_segment(p, L.pts[i], L.pts[k])
	var o2 := Geometry2D.get_closest_point_to_segment(p, L.pts[k], L.pts[j])
	on_ = o2 if o2.distance_squared_to(p) < on_.distance_squared_to(p) else on_
	var out := []
	var sd := 1.0 if (p - on_).dot(t.orthogonal()) >= 0.0 else -1.0
	var way := t.orthogonal() * sd
	var top := on_ + way * f.plots.half_w
	if absf((p - on_).dot(way) - f.plots.half_w) <= near and absf((p - on_).dot(t)) < 0.4:
		var steep := absf(float(f.lane_ys[li][j]) - float(f.lane_ys[li][i])) / maxf(0.1, L.pts[i].distance_to(L.pts[j]))
		out.append({"on": "lane", "k": k, "top": top, "way": way, "y": f._on_lane_y(li, k, on_) - 0.05, "far": top.distance_to(p), "of": li, "steep": steep})
	return out


## The upper edge of the terrace walls by a spot.
func _terrace_edges(p: Vector2, near: float) -> Array:
	if not Terraces.some:
		return []
	var out := []
	for w in Terraces.walls:
		if not Terraces.new_of(w).is_empty():                      # (TH1: it is being made higher or lower: the new one stands for both)
			continue
		if not Rect2(w.line[0], Vector2.ZERO).expand(w.line[w.line.size() / 2]).expand(w.line[-1]).grow(20.0 + near).has_point(p):
			continue
		var e := Own.on_edge(w.line, false, p, float(Own.cfg.smooth), 1.0)
		if e.is_empty() or e[2] > near + 1.5:
			continue
		var way: Vector2 = e[1]
		var E := Terraces.top_of(w)
		if w.has("instead"):                                          # (TH1: as high as the masons have it right here)
			var up := Terraces.grad(w.isle, e[0]).normalized()
			var now := Terraces.ground(e[0].x + up.x, e[0].y + up.y)
			E = E if is_nan(now) else minf(now, E) if Terraces.top_of(w) > Terraces.top_of(Terraces.old_of(w)) else maxf(now, E)
		if float(Terraces.ground(e[0].x + way.x * 1.2, e[0].y + way.y * 1.2)) > float(Terraces.ground(e[0].x - way.x * 1.2, e[0].y - way.y * 1.2)):
			way = -way
		var top := Vector2.INF
		for k in 14:                                               # (its line is the wall's foot: the edge lies a little further in)
			var q: Vector2 = e[0] - way * k * 0.1
			if Terraces.ground(q.x, q.y) > E - 0.2:   # (towards its ends the floor sinks a little)
				top = q
				break
		if is_inf(top.x) or not [0.5, 1.0].all(func(u): return Terraces.ground(top.x - way.x * u, top.y - way.y * u) > E - 0.2):   # (level ground behind it: at the wall's end, where it runs out into the hill, there is none, and steps lay there in the field)
			continue
		var far := minf(e[2], top.distance_to(p))
		if far <= near:
			out.append({"on": "terrace", "top": top, "way": way, "y": E, "far": far, "of": w})
	return out


## The flight at the pointer: {"own": its mark} for one of his; else {"on", "top", "way", ..., "why"?}, or {} where there is no edge.
func look() -> Dictionary:
	if not f._hover_ok:
		return {}
	var key := hash([f._hover, f._ray, Ramps.version, Works.version, f.services.size(), f._standing_no, f._lane_ys_key, Terraces.version, Towns.books.values().map(func(b): return b.stock.get("stone", 0))])
	if key == _ghost_for:
		return _ghost
	_ghost_for = key
	_rec_kept = f.meets()
	_began = Time.get_ticks_usec()
	_ghost = _look()
	_rec_kept = null
	return _ghost


func _look() -> Dictionary:
	var mine := under()
	if not mine.is_empty():
		return mine
	var list := _edges()
	list.sort_custom(func(a, b): return a.far < b.far)
	var first := {}
	for E in list:
		var F := _best(E)
		if not F.has("why"):
			return F
		if first.is_empty() or str(first.why) == "flat" and str(F.why) != "flat":
			first = F
	return first


## What is seen at the pointer: as look(), but where the usual stairs have no room at a terrace's wall, what fits there instead (STAIRSHOW1). all = as long as it takes.
func seen(all := false) -> Dictionary:
	return plan.offer(look(), all)


## In every picture: goes on looking for stairs along the wall, a few thousandths of a second at a time.
func seek() -> void:
	if plan.looking() and on and not plan.open() and plan.seek():
		f._draw_preview()


## The flight at an edge, or a little further along it where there is no room at that very spot. ST2: in the shape he picked last; where that has no room, and before he
## picked any, as the game would (sh = one shape, and no other).
func _best(E: Dictionary, sh := {}) -> Dictionary:
	if not sh.is_empty() or not plan.auto():
		var first := {}
		for want: Dictionary in ([sh] if not sh.is_empty() else plan.wants(str(E.on))):
			_about = E.top
			for by: float in (Own.cfg.slide if E.on in ["pad", "quay"] else Own.cfg.slide_turned):
				if not first.is_empty() and Time.get_ticks_usec() - _began > int(patience_ms * 1000.0):
					return first
				var F := _flight(E, by, 0, want)
				if F.is_empty():
					continue
				if not F.has("why"):
					return F
				if first.is_empty():
					first = F
				if F.why in ["flat", "stone", "works", "steep"]:
					break
			if first.get("why", "") in ["flat", "stone", "works", "steep"]:
				break
		return first
	var first := {}
	var turns: bool = E.on in ["lane", "terrace"]
	_about = E.top
	for turn: int in ([0, 1, -1] if E.on == "lane" else [0]):         # (STAIRSHOW1: at a terrace those along the wall are found by plan.offer)
		for by: float in (Own.cfg.slide_turned if turns else Own.cfg.slide):
			if not first.is_empty() and Time.get_ticks_usec() - _began > int(patience_ms * 1000.0):
				return first                                       # (a slow computer or a full town: the pointer must not stick; the next move of it looks again)
			if by != 0.0 and not first.is_empty() and (turn != 0 and first.why != "deep" or turn == 0 and first.why == "building" and absf(by) < 0.9):
				continue                                           # (something stands there: along the wall only from this very spot, and for a house only a good step to the side)
			var F := _flight(E, by, turn)
			if F.is_empty():
				continue
			if not F.has("why"):
				return F
			if first.is_empty():
				first = F
			if F.why in ["flat", "stone", "works", "steep"]:
				return first if first.why != "deep" else F
			if F.why == "deep" and turn == 0:
				break
	return first


func _flight(E: Dictionary, by: float, turn := 0, sh := {}) -> Dictionary:
	var e := E
	if by != 0.0:                                                  # (the edge bends: looked for anew)
		var p: Vector2 = (E.top as Vector2) + (E.way as Vector2).orthogonal() * by
		if E.on in ["pad", "quay"]:
			var g := Own.on_edge(_rec().surf[E.n].ring, true, p, float(Own.cfg.smooth), -1.0)
			if g.is_empty():
				return {}
			e = E.duplicate()
			e["top"] = g[0]
			e["way"] = g[1]
		else:
			var L := _lane_side(E.of, E.k, p, 0.8) if E.on == "lane" else _terrace_edges(p, 0.8)
			L = L.filter(func(x): return is_same(x.of, E.of) and (x.way as Vector2).dot(E.way) > 0.5)
			if L.is_empty():
				return {}
			e = L[0]
	var C: Dictionary = Levelling.cfg
	var pad: bool = E.on == "pad"
	var F := {}
	if sh.is_empty():
		sh = Shape.full({"go": ["straight", "left", "right"][turn]})
	elif plain(E.on, sh):
		turn = {"straight": 0, "left": 1, "right": -1}[sh.go]
	var by_wide := 1.0
	if not plain(E.on, sh):                                         # ST2
		F = _shape_at(e, e.way, sh)
		by_wide = float(sizes(E.on, sh).by)
	elif pad:
		F = _down(e.top, e.way, e.y, f.quays().land_y, float(C.step_rise), float(C.step_tread), float(C.step_width) * 0.5)
	elif turn == 0:
		F = _down(e.top, e.way, e.y, f.quays().land_y)
	else:
		F = _turned(e.top, e.way, (e.way as Vector2).orthogonal() * turn, e.y, f.quays().land_y, E.on)
	F["on"] = E.on
	F["of"] = E.of
	F["edge"] = e                                                   # (ST2: where it is; and in which shape)
	if not F.has("shape"):
		F["look"] = sh.duplicate()
	if not F.has("why"):
		var why := _why(F, e)
		if why != "":
			F["why"] = why
		elif F.has("shape") and str(sh.get("with", "")) != "":        # ST4: what of it has room; if nothing has, and the rest is as the game had it before, it is one of those
			Extras.settle(F, str(sh["with"]), f.quays().land_y, _around(F, e))
			if F.shape["with"] == "" and plain(E.on, F.shape):
				return _flight(E, by, 0, F.shape)
	else:
		F.merge({"top": e.top, "way": e.way, "y": e.y})
	if F.has("n"):
		F["stone"] = Own.stone_for(F.n, by_wide) + Extras.stone(F.get("shape", {}))
		F["town"] = f.owner_town(F.top, true)
		if not F.has("why") and int(Towns.book(F.town).stock.get("stone", 0)) < int(F.stone):
			F["why"] = "stone"
	return F


## What stands in a flight's way ("" = nothing), as one of the words.
func _why(F: Dictionary, E: Dictionary) -> String:
	var C := Own.cfg
	var top: Vector2 = F.top
	var way: Vector2 = F.way
	var bent: bool = F.has("parts")                                 # ST2
	var foot := top + way * float(F.long) if not bent else Shape.foot(F)[0] as Vector2
	var on_ := way if not bent else Shape.foot(F)[1] as Vector2
	if F.on == "terrace" and Terraces.under_way(E.of) or F.on in ["pad", "quay"] and ((E.of as Dictionary).has("site") or HarbourSite.still_laid(E.of)):
		return "works"
	if F.on == "lane" and float(E.steep) > float(C.road_steep):
		return "steep"
	for p: Vector2 in [foot, foot + on_ * 0.4]:
		if f.feet().depth(p) > float(C.wet) or -PlotField.valley_height(p.x, p.y) > float(C.wet):
			return "sea"
	var A: RefCounted = _rec()
	var W := _world(_about if (_about as Vector2).distance_to(top) < 4.0 else top)
	var mine := [Own.strip(top, way, float(F.long) - 0.02, float(F.half))]
	var wide := shapes(F, float(C.apart))
	var stand := [Own.strip(top + way * 0.12, way, float(F.long) + float(C.foot), float(F.half))]
	if bent:
		mine = shapes(F, -0.01)
		stand = shapes(F, -0.02, float(C.foot))
		stand[0] = Own.strip(top + way * 0.12, way, float(F.long) - 0.12 + (float(C.foot) if F.parts.size() == 1 else 0.0), float(F.half))
	var box := Quay.box_of(wide[0])
	for q in wide + stand:
		box = box.merge(Quay.box_of(q))
	for g: Array in W.flights:                                     # the steps, ramps, piers there are
		if plan.skip.any(func(t): return (t as Vector2).distance_to(g[3]) < 0.15):   # (ST2: not the one that is being changed)
			continue
		if box.intersects(g[0]) and (wide if g[2] != "pier" else stand).any(func(q): return Own.meet(q, g[1])):
			return g[2]
	if F.on == "quay" and OnQuay.at_head(f, E.of, top, way, float(F.half)):   # KA9
		return "building"
	if F.on in ["pad", "quay"]:                                    # where a road or another floor comes in level nobody needs any
		var side := way.orthogonal() * float(F.half)
		for g in A.gates_of(A.number(E.of.at)):
			if g.how == "level" and (g.at as Vector2).distance_to(top) < 12.0:
				var near := Geometry2D.get_closest_points_between_segments(g.posts[0], g.posts[1], top - side, top + side)
				if near[0].distance_to(near[1]) < 0.3:
					return "way"
	for g: Array in W.solid:
		if box.intersects(g[0]) and stand.any(func(q): return Own.meet(q, g[1])):
			return g[2]
	for d: Vector2 in W.doors:
		if box.grow(float(C.door)).has_point(d) and mine.any(func(q): return Quay.away(q, d) < float(C.door)):
			return "door"
	var host := int(E.of) if F.on == "lane" else -1                # a road along below: it may end on it, not stand across it
	var pad: PackedVector2Array = A.surf[E.n].poly if E.has("n") else PackedVector2Array()
	var room := float(f.plots.half_w) - float(C.lane_in)
	if bent:                                                       # ST2: along the wall it must not run into what it leaves, where that bends; and the same rules for a road below
		var parts: Array = F.parts
		for i in parts.size():
			var p: Dictionary = parts[i]
			if i > 0 and not pad.is_empty() and Own.meet(Own.strip((p.top as Vector2) + (p.way as Vector2) * 0.15, p.way, float(p.long) - 0.15, float(p.half) - 0.15), pad):
				return "bend"
			var side := (p.way as Vector2).orthogonal() * float(p.half)
			for L: Array in W.lanes:
				if not box.grow(float(f.plots.half_w)).intersects(L[3]) or int(L[0]) == host and i == 0:
					continue
				var keep := room if int(L[0]) != host else float(f.plots.half_w) - 0.2
				var k := 0.4 if i == 0 else 0.1
				while k < float(p.long):
					for sd: float in [-1.0, 0.0, 1.0]:
						var q := (p.top as Vector2) + (p.way as Vector2) * k + side * sd
						if Geometry2D.get_closest_point_to_segment(q, L[1], L[2]).distance_squared_to(q) < keep * keep and not Geometry2D.is_point_in_polygon(q, pad):
							return "road" if int(L[0]) != host else "bend"
					k += 0.5
		return ""
	for L: Array in W.lanes:
		if int(L[0]) == host or not box.grow(room).intersects(L[3]):
			continue
		var k := 0.4
		while k < float(F.long):
			for sd: float in [-1.0, 0.0, 1.0]:
				var p := top + way * k + way.orthogonal() * float(F.half) * sd
				if Geometry2D.get_closest_point_to_segment(p, L[1], L[2]).distance_squared_to(p) < room * room and not Geometry2D.is_point_in_polygon(p, pad):
					return "road"
			k += 0.5
	return ""


## What stands near a spot, kept while the pointer moves about there: {"flights", "solid": [[its box, its outline, the word for it], ...], "doors": spots,
## "lanes": [[the road, a, b, their box], ...]}.
var _near := {}
var _near_for := 0
var _began := 0
var patience_ms := 3.0                  # stairs.json `patience`; the checks have more of it
var _about := Vector2.INF              # the spot the pointer asks about: all tries round it use what was gathered for it
func _world(p: Vector2) -> Dictionary:
	var mid := (p / 12.0).round() * 12.0
	var key := hash([mid, Ramps.version, Works.version, f.services.size(), f._standing_no, f._lane_ys_key, Terraces.version])
	if key == _near_for:
		return _near
	_near_for = key
	var A: RefCounted = _rec()
	var W := {"flights": [], "solid": [], "doors": [], "lanes": []}
	var all := Rect2(mid, Vector2.ZERO).grow(WORLD)
	var put := func(to: Array, poly: PackedVector2Array, word: String, top := Vector2.INF) -> void:
		var b := Quay.box_of(poly)
		if b.intersects(all):
			to.append([b, poly, word, top])
	for G in A.flights_of():
		put.call(W.flights, Own.strip(G.top, G.way, float(G.long), float(G.half)) if G.has("li") else PackedVector2Array(A.surf[G.n].poly), "ramp" if G.kind == "ramp" else "steps", G.top)
	for F in on_ground():                                          # ST4: what an arch over his others stands on
		for q in (Extras.Arch.beside(F.arch) if F.has("arch") else []):
			put.call(W.flights, q[0], "steps", F.top)
	for q in works.solids():                                       # ST1: and those being built
		put.call(W.flights, q[0], "steps" if q[1] == "steps" else "ramp")
	for s in A.surf:
		if s.k in ["pier", "landing"]:
			put.call(W.flights, s.poly, "steps" if s.id is Array else "pier", s.id[0] if s.id is Array else Vector2.INF)
	for s in f.services:                                           # N26: the terrace a building stands on, with its steps; and what is still being built
		if (s.at as Vector2).distance_to(mid) < WORLD + 12.0:
			if Stands.has(s):
				put.call(W.solid, PackedVector2Array(Stands.shape(s)), "building")
				var fl := Stands.flight(s)
				if not fl.is_empty():
					put.call(W.flights, Own.strip(fl[0], fl[1], fl[2], fl[3]), "steps")
			elif s.has("site") and s.kind != "quay" and not Towns.has_piazza(str(s.kind)):
				for q in PlotField.service_shapes(s, 0.0):
					put.call(W.solid, PackedVector2Array(q), "building")
	for b in f.ground_blocks(mid, WORLD):
		put.call(W.solid, PackedVector2Array(b), "building")
	for h in Play.fixed.values():
		if h.has("poly"):
			put.call(W.solid, PackedVector2Array(h.poly), "plot")
	for h in f._standing:
		if h.has("m") and str(h.get("kind", "")) != "annex" and all.has_point(h.m):
			W.doors.append(h.m)
	for li in f.plots.lines.size():
		var pts: PackedVector2Array = f.plots.lines[li].pts
		for i in pts.size() - 1:
			if all.has_point(pts[i]):
				W.lanes.append([li, pts[i], pts[i + 1], Rect2(pts[i], Vector2.ZERO).expand(pts[i + 1])])
	_near = W
	return W


## One of his own flights under the pointer: {"own", "top", "way", ...} or {}.
func under() -> Dictionary:
	if Own.made.is_empty() and Works.list.is_empty() or not f._hover_ok:
		return {}
	for F in standing() + works.begun():
		if F.has("round"):                                            # ST3: on the highest of its steps that the pointer meets
			var R: Dictionary = F.round
			if Shape.Round.on_landing(R, _on_y(R.y)):
				return F
			for k in range(1, int(R.n) + 1):
				var y := float(R.y) - k * float(R.rise)
				if Array(Shape.Round.levels(R, _on_y(y))).any(func(l): return absf(l - 0.05 - y) < 0.01):
					return F
			continue
		if F.has("parts"):                                            # ST2
			for P: Dictionary in F.parts:
				var strip := Shape.strip(P, 0.15)
				for u: float in ([0.0, 0.5, 1.0] if P.n > 0 else [1.0]):
					var p := _on_y(lerpf(P.low, P.y, u))
					if Geometry2D.is_point_in_polygon(p, strip) and (P.n == 0 or absf((p - (P.top as Vector2)).dot(P.way) - float(P.long) * (1.0 - u)) < float(P.long) * 0.3 + 0.3):
						return F
			continue
		var q := Own.strip(F.top, F.way, F.long, F.half, 0.15)
		for u: float in [0.0, 0.5, 1.0]:
			var p := _on_y(lerpf(F.low, F.y, u))
			if Geometry2D.is_point_in_polygon(p, q) and absf((p - (F.top as Vector2)).dot(F.way) - float(F.long) * (1.0 - u)) < float(F.long) * 0.3 + 0.3:
				return F
	return {}


## All of his flights that are steps now (one that he made a ramp of is a ramp: Steps into a ramp gives it back).
func standing() -> Array:
	var out := on_ground().duplicate()
	for q in f.quays().standing():
		out.append_array(f.quays().ways(q).filter(func(w): return w.has("own") and str(w.kind) == "steps"))
	for m in Own.made:
		if m.on == "pad" and not shaped(m):
			var s := _pad_near(m)
			for st in (f.pad_stairs(s) if not s.is_empty() else []):
				if (st[2] as Vector2).distance_to(m.at) < float(Own.cfg.moved) and (st[3] as Vector2).dot(m["in"]) > 0.99:
					var C: Dictionary = Levelling.cfg
					var n := int(st[4])
					out.append({"own": m, "top": st[2], "way": st[3], "half": float(C.step_width) * 0.5, "long": n * float(C.step_tread), "n": n, "y": float(s.pad_y), "low": float(s.pad_y) - n * float(C.step_rise)})
	return out


# ------------------------------------------------------------------ the tool

func pick(yes: bool) -> void:
	on = yes
	plan.close()
	last = []
	_shown = "?"
	f.note = ""
	f._draw_preview()
	if f.game_ui:
		f.game_ui.update()


func ui_key() -> String:
	return str(on)


func hint() -> String:
	return Own.words("hint")


## The Delete tool, clicked on one of his flights.
func delete_click() -> bool:
	var F := under()
	if F.is_empty():
		var R: Dictionary = f.ramps().under() if not Own.made.is_empty() else {}   # (one he made a ramp of)
		if not R.has("ramp") or R.of == "lane":
			return false
		var mine := Own.made.filter(func(m): return is_same(m, R.get("m")) or R.of == "pad" and m.on == "pad" and (m.at as Vector2).distance_to(R.at) < float(Own.cfg.moved))
		if mine.is_empty():
			return false
		F = {"own": mine[0]}
	remove(F.own)
	return true


func say(F: Dictionary) -> String:
	if F.is_empty():
		return ""
	if F.has("looking"):                                           # STAIRSHOW1
		return str(Own.cfg.along_wall.looking)
	if F.has("no"):
		return str(F.no)
	if F.has("offered") and not F.has("why"):
		return str(Own.cfg.along_wall.can) % [str(Shape.cfg().words[plan.shape_at(F).go]), int(F.n), int(F.stone)]
	if F.has("works"):                                             # ST1
		return Works.words("own") % [roundi(Works.share(F.works) * 100.0), _back_of(F.own)]
	if F.has("own"):
		return Own.words("own") % _back_of(F.own)
	if F.has("why"):
		return Own.words(F.why) % [int(F.stone), int(Towns.book(F.town).stock.get("stone", 0))] if F.why == "stone" else Own.words(F.why)
	return Own.words("can") % [int(F.n), int(F.stone)]


func click() -> void:
	var was := patience_ms                                       # N5c: what he sees under the pointer is what he gets; but where it was not looked at yet (a click right after another) the look has more
	patience_ms = maxf(was, float(Own.cfg.patience_click))       # time than while the pointer moves: it said "a building is in the way" beside a spot where a flight has room
	var F := seen(true) if not plan.open() else look()
	patience_ms = was
	plan.click(F)                                                  # ST2: the green stairs stay where he clicked, with the shapes beside them; a second click on them builds them
	_shown = "?"
	var _fn := FreezeLog.now()
	f._draw_preview()
	_fn = FreezeLog.fine("click: under the pointer", _fn)
	f._status()
	FreezeLog.fine("click: words", _fn)


static func _back_of(m: Dictionary) -> int:
	return roundi(int(m.stone) * float(Own.cfg.back))


func build(F: Dictionary) -> void:
	var book := Towns.book(F.town)
	var parts := Stock.take(book, "stone", int(F.stone), "building", true)
	Records.note(int(book.id), "stone", "building", int(F.stone))
	var m := mark_of(F, int(F.stone), parts)
	last.append(m)
	LastActs.did("built: stairs, " + str(F.on), m.at)                # FR1
	if Works.secs() > 0.0:                                         # ST1: stone by stone; the town hears of it when the last one lies
		works.begin_stairs(F, m)
		_ghost_for = 0
		_say(Works.words("begun") % int(F.stone))
		return
	Own.add(m)
	_changed(Own.words("built") % int(F.stone), F, joins.join_all(m))


## What is kept of a flight.
func mark_of(F: Dictionary, stone: int, parts: Dictionary) -> Dictionary:
	var m := {"on": F.on, "at": F.land.at if F.has("land") else F.top, "in": F.way, "stone": stone, "parts": parts, "town": int(F.town)}
	if F.has("land"):
		m["out"] = F.land.out
	if F.has("parts"):                                             # ST2
		m["out"] = F.way
		m["in"] = Shape.foot(F)[1]
		m["shape"] = F.shape
	return m


## ST2: a flight of his that stands gets another shape (F = as look() gives one, with "stone" = its whole price). The new one is laid stone by stone, the old one serves until then.
## More stone is paid now; of less, the usual share comes back.
func change(m: Dictionary, F: Dictionary) -> void:
	var more := int(F.stone) - int(m.stone)
	var parts: Dictionary = (m.parts as Dictionary).duplicate()
	var c := {"stone": 0, "parts": {}, "town": int(m.town), "gave": 0}
	var book := Towns.book(int(m.town))
	if more > 0:
		c.stone = more
		c.parts = Stock.take(book, "stone", more, "building", true)
		Records.note(int(book.id), "stone", "building", more)
		for k in c.parts:
			parts[k] = int(parts.get(k, 0)) + int(c.parts[k])
	elif more < 0:
		c.gave = _give_back({"stone": -more, "parts": m.parts, "town": m.town}, float(Own.cfg.back))
	F["town"] = m.town
	var o := mark_of(F, int(F.stone), parts)
	last.append({"new": o, "was": m, "paid": c})
	LastActs.did("changed: stairs, %s to %s" % [shape_of(m), shape_of(o)], m.at)
	if Works.secs() > 0.0:
		works.begin_stairs(F, o, m, c)
		_ghost_for = 0
		_say(Shape.cfg().words.begun)
		return
	Own.drop(m)
	Own.add(o)
	_changed(Shape.cfg().words.changed, F)


## ... given up: what was paid for it comes back, what was given back goes again.
func _unpay(c: Dictionary) -> int:
	if int(c.stone) > 0:
		return _give_back(c, 1.0)
	var book := Towns.book(int(c.town))
	var n := mini(int(c.gave), int(book.stock.get("stone", 0)))
	if n > 0:
		Stock.take(book, "stone", n, "building", true)
		Records.note(int(book.id), "stone", "building", n)
	return 0


## Taken away again: half its stone comes back (all = Ctrl+Z).
func remove(m: Dictionary, all := false) -> void:
	var w := Works.of_mark(m)
	if not w.is_empty() and w.what == "stairs" and w.has("own") and is_same(w.m, m):
		stop_change(w)                                             # (ST2: the new shape of stairs that stand, half built)
		return
	var n := _give_back(m, 1.0 if all else float(Own.cfg.back))
	if not w.is_empty() and w.what == "stairs" and w.has("own"):     # ST2: ... or being changed: the change goes with it
		works.stop(w)
		_unpay(w.paid)
		last = last.filter(func(o): return not (o.has("new") and is_same(o.new, w.m)))
	elif not w.is_empty():                                          # ST1: still being built, or being made into a ramp
		works.stop(w)
		if w.what == "stairs":
			last = last.filter(func(o): return not is_same(o, m))
			LastActs.did("stairs taken back, half built" if all else "deleted: stairs, half built", m.at)
			_ghost_for = 0
			_say(Own.words("back" if all else "gone") % n)
			return
	Own.drop(m)
	for r in Ramps.made.filter(func(x): return str(x.of) in ["pad", "quay"] and (x.at as Vector2).distance_to(m.at) < float(Own.cfg.moved)):
		Ramps.drop(r)                                              # (what he had made of it, or had back from it)
	last = last.filter(func(o): return not is_same(o, m) and not (o.has("new") and is_same(o.new, m)))
	LastActs.did("stairs taken back" if all else "deleted: stairs", m.at)
	_changed(Own.words("back" if all else "gone") % n)


## Ctrl+Z while the tool is in hand.
func take_back() -> bool:
	if on and plan.closes():                                       # ST2: the stairs he was still choosing for
		return true
	if not on or last.is_empty():
		return false
	var _fn := FreezeLog.now()
	if last[-1].has("new"):
		_back_to_old(last.pop_back())
	else:
		remove(last[-1], true)
	FreezeLog.fine("click: taken back", _fn)
	return true


## Ctrl+Z after a change: the stairs as they were, at once.
func _back_to_old(c: Dictionary) -> void:
	var w := Works.of_mark(c.new)
	_unpay(c.paid)
	_ghost_for = 0
	LastActs.did("change of stairs taken back", c.was.at)
	if not w.is_empty():
		works.stop(w)
		_say(Shape.cfg().words.stopped)
		return
	Own.drop(living(c.new))
	Own.add(c.was)
	_changed(Shape.cfg().words.stopped)


## A change that is being built, stopped.
func stop_change(w: Dictionary) -> void:
	works.stop(w)
	_unpay(w.paid)
	last = last.filter(func(o): return not (o.has("new") and is_same(o.new, w.m)))
	_ghost_for = 0
	LastActs.did("change of stairs stopped", w.m.at)
	_say(Shape.cfg().words.stopped)


func _give_back(m: Dictionary, share: float) -> int:
	var n := roundi(int(m.stone) * share)
	if n > 0:
		var book := Towns.book(int(m.town))
		Stock.put(book, "stone", n, "back", m.parts)
		Records.note(int(book.id), "stone", "back", n)
	return n


func _changed(t: String, new := {}, roads := false) -> void:
	_ghost_for = 0
	FreezeLog.cause("steps and ramps")
	draw_now(new)
	f.refresh_soon(roads)                                          # (TERR1: a road was led to them)
	_say(t)


func _say(t: String) -> void:
	f.note = t
	if f.game_ui:
		f.game_ui.toast(t)


# ------------------------------------------------------------------ what is seen

## The flight under the pointer as it will be, step by step.
func preview(mb: MeshBuilder) -> void:
	if not on or f.old_town():                                    # (N5c: nothing under the pointer until the town knows what was built just now)
		return
	var F := seen() if not plan.open() else plan.shown()
	var t := say(F) if not plan.open() else str(Shape.cfg().words.plan)
	if not plan.open() and plan.still(F) != "":
		t = plan.still(F)
	if plan.open():                                                # ST2
		if F.has("n"):
			ghost(mb, F, plan.colour())
	elif F.has("n"):
		ghost(mb, F, "own" if F.has("own") else ("no" if F.has("why") else "ok"))
	elif F.has("top"):                                             # no flight: the piece of the edge
		var side: Vector2 = (F.way as Vector2).orthogonal() * float(Own.cfg.half)
		f.ramps()._line_marks(mb, [F.top - side, F.top + side], [F.y, F.y], _col("no"))
	if t != _shown:
		_shown = t
		f.note = t
	if f.game_ui and f.game_ui.strip_hint:
		f.game_ui.strip_hint.text = f.tool_hint()


func _col(k: String) -> Color:
	var a: Array = Own.cfg.show[k]
	return Color(a[0], a[1], a[2], a[3])


func ghost(mb: MeshBuilder, F: Dictionary, k: String) -> void:
	var c := _col(k)
	var dark := Color(c.r * 0.55, c.g * 0.55, c.b * 0.55, c.a)
	var up := float(Own.cfg.show.lift) + 0.05
	if F.has("parts"):                                             # ST2
		ShapedStone.ghost(mb, F, c, dark, Color(c.r, c.g, c.b, float(Own.cfg.show.rim)), up, f)
		return
	var way: Vector2 = F.way
	var side := way.orthogonal() * float(F.half)
	var tread := float(F.long) / int(F.n)
	var rise := (float(F.y) - float(F.low)) / int(F.n)
	var out := Vector3(way.x, 0, way.y)
	for i in int(F.n):
		var a: Vector2 = (F.top as Vector2) + way * tread * i
		var b := a + way * tread
		var y := float(F.y) - (i + 1) * rise + up
		mb.quad("preview", f._v3(a - side, y + rise), f._v3(a + side, y + rise), f._v3(a + side, y), f._v3(a - side, y), out, dark)
		mb.quad("preview", f._v3(a - side, y), f._v3(a + side, y), f._v3(b + side, y), f._v3(b - side, y), Vector3.UP, c)
		for sd: float in [-1.0, 1.0]:
			var ga := minf(PlotField.height_raw((a + side * sd).x, (a + side * sd).y), y)
			var gb := minf(PlotField.height_raw((b + side * sd).x, (b + side * sd).y), y)
			mb.quad("preview", f._v3(a + side * sd, y), f._v3(b + side * sd, y), f._v3(b + side * sd, gb), f._v3(a + side * sd, ga), Vector3(side.x, 0, side.y).normalized() * sd, dark)
	if F.has("land"):
		var o: Vector2 = F.land.out
		var a: Vector2 = F.land.at
		var y := float(F.y) + up
		var q := [a - way * float(F.half), a + way * float(F.half), a + way * float(F.half) + o * float(F.half) * 2.0, a - way * float(F.half) + o * float(F.half) * 2.0]
		mb.quad("preview", f._v3(q[0], y), f._v3(q[1], y), f._v3(q[2], y), f._v3(q[3], y), Vector3.UP, c)
		for e: Array in [[q[3], q[2], o], [q[0], q[3], -way]]:
			mb.quad("preview", f._v3(e[0], y), f._v3(e[1], y), f._v3(e[1], minf(y, PlotField.height_raw(e[1].x, e[1].y))), f._v3(e[0], minf(y, PlotField.height_raw(e[0].x, e[0].y))), Vector3(e[2].x, 0, e[2].y), dark)
	var rim := Color(c.r, c.g, c.b, float(Own.cfg.show.rim))
	var foot: Vector2 = (F.top as Vector2) + way * float(F.long)
	f.ramps()._line_marks(mb, [F.top + side, foot + side, foot - side, F.top - side, F.top + side], [F.y, F.low, F.low, F.y, F.y], rim)


## The stones of the flights that belong to neither a piazza nor a quay. Each is laid again only when it changed itself.
var _each := {}                            # what one is -> its node
func draw() -> void:
	trees()
	var now := {}
	for r in ramps():
		now[hash([r.top, r.e, r.long, r.y, r.low, r.wide, StoneWall.style])] = r
	for F in on_ground():
		now[hash([F.top, F.way, F.y, F.low, F.n, F.get("land"), F.get("shape"), F.get("arch"), StoneWall.style])] = F
	if _root == null or not is_instance_valid(_root):
		_each = {}
		if now.is_empty():
			works.seen("ground")
			return
		_root = Node3D.new()
		_root.name = "OwnStairs"
		f.add_child(_root)
	for k in _each.keys():
		if not now.has(k):
			_each[k].queue_free()
			_each.erase(k)
	for k in now:
		if not _each.has(k):
			var n := Node3D.new()
			n.name = "One"
			_root.add_child(n)
			_each[k] = n
			_draw_one(n, now[k], now[k].has("o"))
	works.seen("ground")                                           # ST1: those laid stone by stone have their place now


## ST2: no tree and no bush stands in his stairs, nor in those being built: [[the box round it, its outline], ...]. After a change only the trees there are looked at.
var no_trees := []
func trees() -> void:
	var is_ := ground(float(Own.cfg.foot), 0.3).map(func(q): return [Quay.box_of(q), PackedVector2Array(q)])
	if is_ == no_trees:
		return
	var new := is_.filter(func(q): return not no_trees.has(q)) + no_trees.filter(func(q): return not is_.has(q))
	no_trees = is_
	if f.trees != null:
		for q in new:
			f.trees.on_new_ground(q[0])


func _draw_one(to: Node3D, F: Dictionary, ramp: bool) -> void:
	var at: Vector2 = F.top
	var tint := StoneWall.tint(Origins.colour(Origins.of_island(f.isle_name(at))))
	if ramp:
		RampStone.draw(to, F, f.ramps().land_at, tint, f._floor_mat(int(Quay.cfg.look.paving_level), true, str(LaneStone.cfg.paving), false, {"at": at}))
	else:
		FlightStone.draw(to, F, f.quays().land_y, tint, f._floor_mat(int(Quay.cfg.look.paving_level), true, str(LaneStone.cfg.paving), true, {"at": at}))


## N5c: what he has just built is in the picture at once, before the town is worked out for it. From a road or a terrace: as it stays. At a piazza or a quay: by itself, until the piazza or
## the quay is drawn anew with it (seen_new()).
var _new: Node3D = null
func draw_now(F := {}) -> void:
	seen_new()
	draw()
	if not F.is_empty() and F.on in ["pad", "quay"] and not F.has("parts"):
		_new = Node3D.new()
		_new.name = "OwnStairsNew"
		f.add_child(_new)
		FlightStone.draw(_new, F, f.quays().land_y, StoneWall.tint(Origins.colour(Origins.of_island(f.isle_name(F.top)))), f._floor_mat(int(Quay.cfg.look.paving_level), true, str(LaneStone.cfg.paving), true, {"at": F.top}))


## ... and the same for a ramp (`r` as RampTool.offer gives it).
func ramp_now(r: Dictionary) -> void:
	seen_new()
	_new = Node3D.new()
	_new.name = "OwnStairsNew"
	f.add_child(_new)
	RampStone.draw(_new, r, f.ramps().land_at, StoneWall.tint(Origins.colour(Origins.of_island(f.isle_name(r.o)))), f._floor_mat(int(Quay.cfg.look.paving_level), true, str(LaneStone.cfg.paving), false, {"at": r.o}))


func seen_new() -> void:
	works.seen("town")
	if _new != null and is_instance_valid(_new):
		_new.queue_free()
	_new = null


## A new game: nothing of the old one stays.
func clear() -> void:
	plan.clear()
	_edges_were = {}
	no_trees = []
	seen_new()
	works.clear()
	_each = {}
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
