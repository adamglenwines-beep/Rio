extends RefCounted
## N14, N15 (28 Dec 2026): one tool that fills the gaps between houses. He points at free ground that houses, walls, lanes or a piazza shut in; the gap is outlined; a click opens
## small pictures of what can fill it, what suits best first, each with its price; a click on one builds it. A click on a filled gap opens the same pictures, with a bin.
##
## Finding and levelling the gap: scripts/gap_ground.gd. What suits and where things stand: scripts/suits.gd. The list and what is saved: scripts/gap_fills.gd.
## Drawing: scripts/gap_view.gd. Numbers and words: data/gaps.json. Used by preload, without a class_name.
##
## It gives way: a plot he approves, a lane, a building or anything else that comes to stand on a filled gap takes it away (tidy), with half its price back.

const Fills := preload("res://scripts/gap_fills.gd")
const Ground := preload("res://scripts/gap_ground.gd")
const View := preload("res://scripts/gap_view.gd")
const PlaceGround := preload("res://scripts/place_ground.gd")
const OwnPlot := preload("res://scripts/own_plot.gd")
const PANEL := "GapPanel"

var f: PlotField
var ground: Ground
var view: View
var round: PlaceGround                      # FS1: the ground round placed buildings
var last := []                              # what Ctrl+Z takes back: [{"built", "was"}] since the tool was picked
var picked := {}                            # the gap (or the filled one) whose pictures are open
var _shown := ""
var _T := {}
var _T_for := Vector2.INF


func _init(field: PlotField) -> void:
	f = field
	Fills.ready()
	Suits.ready()
	ground = Ground.new(field, Fills.cfg)
	view = View.new(field)
	round = PlaceGround.new(field)


func on() -> bool:
	return f.tool == "gaps"


# ------------------------------------------------------------------ what lies here

## {"own"} a filled gap, {"gap"} one that can be filled, {"wait"}, {"sea"} in the water, or {}.
func look(all := false) -> Dictionary:
	if not f._hover_ok:
		return {}
	var m := Fills.at(f._hover)
	if m.has("of"):                                               # YARD1: a building's own ground
		return {}
	if not m.is_empty():
		return {"own": m}
	var g := ground.look(f._hover, 1.0e6 if all else float(Fills.cfg.show.patience))
	if g.has("wait"):
		return g
	if g.has("sea"):
		return g
	if g.is_empty() or not g.has("poly"):
		return {}
	if not all and not g.has("seen"):                             # (found just now: cut into floors from the next picture on)
		g["seen"] = true
		return {"gap": g}
	ground.plan(g, all)
	return {"gap": g}


func surroundings(at: Vector2) -> Dictionary:
	if _T_for.distance_to(at) > 1.0:
		_T_for = at
		_T = Suits.round_about(f, at)
	return _T


## What can fill a gap of this size here, what suits best first. By the sea only what suits a shore (`where` in data/gaps.json: "shore", "both", or inland when nothing is said).
func offers(area: float, at: Vector2, shore := false) -> Array:
	var size := "small" if area <= float(Fills.cfg.small_most) else "large"
	var ids: Array = Fills.cfg.fills.keys().filter(func(k): return Fills.cfg.fills[k].size == size and str(Fills.cfg.fills[k].get("where", "inland")) in ["both", "shore" if shore else "inland"])
	return Suits.sorted(ids, func(k): return Fills.cfg.fills[k].speaks, surroundings(at)) + Fills.cfg.fills.keys().filter(func(k): return Fills.cfg.fills[k].size == "any")      # FLAT1: always last


static func one_level(fill: String) -> bool:
	return bool(Fills.cfg.fills[fill].get("one_level", false))


## FLAT1: why this gap cannot be one level, or "".
static func too_steep(g: Dictionary) -> String:
	return Fills.words("one_level") % [float(g.fall), float(Fills.cfg.ground.one_level)] if str(g.get("why", "")) == "one_level" else ""


## Why this cannot be paid, or "".
func short_of(fill: String, area: float, at: Vector2, was := {}) -> String:
	var P := Fills.price(fill, area)
	var b := Towns.book(f.owner_town(at))
	var back := _back(was) if not was.is_empty() else [0, 0]
	if P[0] > int(b.purse) + int(back[0]):
		return Fills.words("coin") % [P[0], int(b.purse)]
	if P[1] > int(b.stock.get("stone", 0)) + int(back[1]):
		return Fills.words("stone") % [P[1], int(b.stock.get("stone", 0))]
	return ""


static func _back(m: Dictionary, share := -1.0) -> Array:
	var s := float(Fills.cfg.back) if share < 0.0 else share
	return [floori(int(m.coin) * s), floori(int(m.stone) * s)]


# ------------------------------------------------------------------ building and taking away

## The gap filled: its floors, what stands on them, paid for. was = the filled gap it takes the place of.
func build(fill: String, g: Dictionary, was := {}) -> Dictionary:
	ground.plan(g)
	if str(g.get("why", "")) != "":
		return {}
	var F: Dictionary = Fills.cfg.fills[fill]
	var at := Quay.box_of(g.poly).get_center() if g.has("poly") else g.at as Vector2
	var why := short_of(fill, float(g.area), at, was)
	if why != "":
		_say(why)
		return {}
	var town := f.owner_town(at)
	if not was.is_empty():
		_take_away(was, float(Fills.cfg.back))
	var P := Fills.price(fill, float(g.area))
	var book := Towns.book(town)
	book.purse = int(book.purse) - int(P[0])
	Records.note(int(book.id), "coin", "building", int(P[0]))
	var parts := {}
	if P[1] > 0:
		parts = Stock.take(book, "stone", int(P[1]), "building", true)
		Records.note(int(book.id), "stone", "building", int(P[1]))
	var m := {"fill": fill, "at": at, "area": float(g.area), "floors": (g.floors as Array).map(func(q): return {"poly": q.poly, "y": q.y}), "steps": g.steps, "open": g.open,
		"coin": int(P[0]), "stone": int(P[1]), "parts": parts, "town": town, "seed": hash([snappedf(at.x, 0.1), snappedf(at.y, 0.1), fill])}
	if bool(g.get("shore", false)):
		m["shore"] = true
	var with := furnish(F, g, surroundings(at), int(m.seed))
	m["things"] = with.things
	m["rows"] = with.rows
	Fills.add(m)
	last.append({"built": m, "was": was})
	LastActs.did("built: gap, " + fill, at)
	_changed(Fills.words("built") % str(F.name))
	return m


## What stands where: {"things", "rows"}.
static func furnish(F: Dictionary, g: Dictionary, T: Dictionary, seed_: int) -> Dictionary:
	var keep: Array = g.keep.duplicate()
	var things := []
	var rows := []
	if F.has("trees"):
		things = _orchard(F.trees, g, keep, seed_)
	if F.has("rows"):
		var own := Suits.stand(g.floors, g.walls, keep, F.things, T, seed_)      # (first what stands at the edge, then the rows round it)
		for t in own:
			keep.append(_round(t))
		return {"things": own, "rows": _rows(F.rows, g, keep, seed_)}
	for t in things:
		keep.append(_round(t))
	things.append_array(Suits.stand(g.floors, g.walls, keep, F.things, T, seed_))
	return {"things": things, "rows": rows}


## The ground one thing takes.
static func _round(t: Dictionary, more := 0.12) -> PackedVector2Array:
	var face := Vector2(sin(deg_to_rad(float(t.yaw))), cos(deg_to_rad(float(t.yaw))))
	if str(t.p).begins_with("tree:"):
		return Suits.box(t.at, face, Vector2.ONE * 0.5, more)
	if str(t.p) == "hay":                                         # (YARD1: made here, in no kit)
		return Suits.box(t.at, face, Vector2(1.6, 1.35) * float(t.s), more)
	var s := PropKit.size(str(t.p), str(t.v)) * float(t.s)
	return Suits.box(t.at, face, Vector2(s.x, s.z), more)


## Trees in loose lines over all floors.
static func _orchard(C: Dictionary, g: Dictionary, keep: Array, seed_: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var out := []
	for fl in g.floors:
		var P: PackedVector2Array = fl.poly
		var way := _long_way(P)
		var side := way.orthogonal()
		var mid := Quay.box_of(P).get_center()
		var a := float(C.apart)
		for i in range(-8, 9):
			for j in range(-8, 9):
				var p := mid + way * (i + (0.5 if j % 2 != 0 else 0.0)) * a + side * j * a * 0.85 + Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3))
				var s := rng.randf_range(float(C.s[0]), float(C.s[1]))
				if not Geometry2D.is_point_in_polygon(p, P) or -PiazzaShape.edge_dist(P, p) < float(C.clear) * (0.6 if Suits.size_of(P) < 12.0 else 1.0):
					continue
				if keep.any(func(q): return PiazzaShape.edge_dist(q, p) < 0.3) or out.any(func(t): return (t.at as Vector2).distance_to(p) < a * 0.8):
					continue
				out.append({"p": "tree:" + str(C.kind), "v": "", "at": p, "y": float(fl.y), "yaw": rng.randf_range(0.0, 360.0), "s": s})
	return out


## The direction of its longest side.
static func _long_way(P: PackedVector2Array) -> Vector2:
	var best := Vector2.RIGHT
	var l := 0.0
	for i in P.size():
		var d := P[(i + 1) % P.size()] - P[i]
		if d.length() > l:
			l = d.length()
			best = d / l
	return best


## Rows of vegetables: [[a, b, the floor's height, what grows], ...]
static func _rows(C: Dictionary, g: Dictionary, keep: Array, seed_: int) -> Array:
	var out := []
	var sorts: Array = C.sorts.keys()
	var turn := absi(seed_) % sorts.size()
	for fl in g.floors:
		var P: PackedVector2Array = fl.poly
		var way := _long_way(P)
		var side := way.orthogonal()
		var mid := Quay.box_of(P).get_center()
		for inner in Geometry2D.offset_polygon(P, -float(C.edge)):
			for j in range(-20, 21):
				var o := mid + side * j * float(C.apart)
				var bits: Array = Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([o - way * 40.0, o + way * 40.0]), inner)
				for q in keep:
					var left := []
					for grown in Geometry2D.offset_polygon(q, float(C.wide) * 0.5):
						for b in bits:
							left.append_array(Geometry2D.clip_polyline_with_polygon(b, grown))
						bits = left
						left = []
				for b: PackedVector2Array in bits:
					if b.size() > 1 and b[0].distance_to(b[-1]) >= float(C.least):
						out.append([b[0], b[-1], float(fl.y), sorts[turn % sorts.size()]])
				if not bits.is_empty():
					turn += 1
	return out


func _take_away(m: Dictionary, share: float) -> Array:
	var B := _back(m, share)
	var book := Towns.book(int(m.town))
	book.purse = int(book.purse) + int(B[0])
	if B[0] > 0:
		Records.note(int(book.id), "coin", "back", int(B[0]))
	if B[1] > 0:
		Stock.put(book, "stone", int(B[1]), "back", m.parts)
		Records.note(int(book.id), "stone", "back", int(B[1]))
	Fills.drop(m)
	return B


func remove(m: Dictionary) -> void:
	_take_away(m, float(Fills.cfg.back))
	last = last.filter(func(o): return not is_same(o.built, m))
	LastActs.did("deleted: gap, " + str(m.fill), m.at)
	_changed(Fills.words("gone") % str(Fills.cfg.fills[m.fill].name))


## Ctrl+Z: the last one built since the tool was picked, with all its price back; what it had taken the place of comes back.
func take_back() -> bool:
	if not on() or last.is_empty():
		return false
	var L: Dictionary = last.pop_back()
	_take_away(L.built, 1.0)
	if not (L.was as Dictionary).is_empty():
		var w: Dictionary = L.was
		var B := _back(w)
		var book := Towns.book(int(w.town))
		book.purse = int(book.purse) - int(B[0])
		if B[1] > 0:
			Stock.take(book, "stone", int(B[1]), "building")
		Fills.add(w)
	close()
	_changed(Fills.words("gone") % str(Fills.cfg.fills[L.built.fill].name))
	return true


## The Delete tool, clicked on one.
func delete_click() -> bool:
	var m := Fills.at(f._hover) if f._hover_ok else {}
	if m.is_empty() or m.has("of"):                               # (YARD1: a building's ground goes with the building)
		return false
	remove(m)
	return true


func _changed(t: String) -> void:
	ground.forget()
	FreezeLog.cause("a gap filled")
	f.sync_pads()                                              # N5c: the ground is level and the filling stands there at once, the town follows over the next pictures
	round.make_room()                                          # FS1
	view.draw(true)
	f.refresh_soon()
	_say(t)


func _say(t: String) -> void:
	f.note = t
	if f.game_ui:
		f.game_ui.toast(t)


# ------------------------------------------------------------------ giving way

## The filled gaps that something with this outline would stand on.
func under(q: Array) -> Array:
	var p := PackedVector2Array(q)
	return [] if p.size() < 3 or Fills.made.is_empty() else Fills.made.filter(func(m): return not m.has("of") and Ground.over(m.floors, p))


## Asked for the ground as it is without some of them (a building being placed on them): take them out, and put them back.
func lift(list: Array) -> void:
	for m in list:
		Fills.drop(m)
	f.sync_pads()


func put_back(list: Array) -> void:
	for m in list:
		Fills.add(m)
	f.sync_pads()


## Those that gave way to what was built: half their price comes back, and he is told.
func gave_way(list: Array) -> void:
	for m in list:
		_take_away(m, float(Fills.cfg.back))
	if not list.is_empty():
		last = last.filter(func(o): return not list.any(func(m): return is_same(o.built, m)))
		ground.forget()
		_say(Fills.words("way") % ", ".join(PackedStringArray(list.map(func(m): return str(Fills.cfg.fills[m.fill].name)))))


var held := []                              # those taken out while a building is being placed (PlotField.place_service)

## The building stands: those of `held` it does not touch come back, the others have given way.
func stands_there(s: Dictionary) -> void:
	if held.is_empty():
		return
	var shapes := [Towns.piazza(s.at)] if Towns.has_piazza(str(s.kind)) else PlotField.service_shapes(s, 0.0)
	var gone := held.filter(func(m): return shapes.any(func(q): return Ground.over(m.floors, PackedVector2Array(q))))
	for m in held:
		Fills.add(m)
	held = []
	gave_way(gone)
	f.sync_pads()


## At every new look at the town, before the ground is levelled: what has come to stand on a filled gap takes it away.
var _tidy_for := 0
var _lanes_known := {}                      # the lanes that were there already
func tidy() -> void:
	if Fills.made.is_empty():
		_lanes_known = {}
		return
	if _lanes_known.is_empty():                                  # (the first gap filled, or a game loaded: these lanes and it were there together)
		_know_lanes()
	var key := hash([Fills.version, f.plots.paths, Play.fixed.keys(), Terraces.version, Ramps.version, f.services.map(func(s): return [s.kind, s.at, s.get("face", 0), s.get("piazza_r", 0), s.has("site")]), f.stairs().ground()])
	if key == _tidy_for:
		return
	var gone := []
	for m in Fills.made.duplicate():
		if m.has("of"):                                             # YARD1: it stays as long as its building stands
			if not f.services.any(func(s): return s.has("own_plot") and (s.at as Vector2).distance_squared_to(m.of) < 0.01):
				Fills.drop(m)
			continue
		var by := _taken(m)
		if by != "":
			LastActs.did("gap gave way to " + by, m.at)
			gone.append(m)
	if not gone.is_empty():
		gave_way(gone)
		key = 0
	_tidy_for = key
	_know_lanes()


func _know_lanes() -> void:
	_lanes_known = {}
	for L in f.plots.paths:
		_lanes_known[hash(L.pts)] = true


## What has come to stand on it, or "".
func _taken(m: Dictionary) -> String:
	var B := Rect2(m.at, Vector2.ZERO)
	for F in m.floors:
		B = B.merge(Quay.box_of(F.poly))
	var hit := func(q) -> bool:
		var p := PackedVector2Array(q)
		return p.size() > 2 and B.intersects(Quay.box_of(p)) and Ground.over(m.floors, p, 0.25)
	for h in Play.fixed.values():
		if h.has("poly") and hit.call(h.poly):
			return "a plot"
	for s in f.services:
		if (s.at as Vector2).distance_to(m.at) > 60.0:
			continue
		if Towns.has_piazza(str(s.kind)):
			if hit.call(Towns.piazza(s.at)):
				return "a piazza"
		elif PlotField.service_shapes(s, 0.0).any(hit):
			return "a building"
	for r in f.ramps().on_ground():
		if hit.call(Ramps.shape(r)):
			return "a ramp"
	for F in f.stairs().on_ground() + f.stairs().Works.list.filter(func(w): return w.what == "stairs").map(func(w): return w.F):
		if one_level(str(m.fill)) and absf(float(F.low) - float(m.floors[0].y)) < 0.3:
			continue                                                  # (FLAT1: his own stairs may come down onto the flat cobbles)
		if f.stairs().shapes(F).any(hit):
			return "steps"
	for w in f.stairs().Works.list.filter(func(w): return w.what != "stairs"):
		if f.stairs().works._ground_of(w, 0.0, 0.0).any(hit):
			return "steps"
	for q in f.terrace_works():
		if hit.call(q):
			return "works"
	for L in f.plots.paths:                                      # (a lane drawn just now: its middle runs over it)
		var pts: Array = L.pts
		if _lanes_known.has(hash(pts)):
			continue
		for i in pts.size() - 1:
			if B.grow(f.plots.half_w).intersects(Rect2(pts[i], Vector2.ZERO).expand(pts[i + 1])) and hit.call(Ground._strip(pts[i], ((pts[i + 1] - pts[i]) as Vector2).normalized(), (pts[i] as Vector2).distance_to(pts[i + 1]), f.plots.half_w - 0.6)):
				return "a lane"
	return ""


# ------------------------------------------------------------------ who walks there

## Its steps, for PlotField.walk_y: as N26's Stands.flight.
func walked() -> Array:
	var out := []
	for m in Fills.made:
		for s in m.steps:
			var S: Dictionary = Fills.cfg.ground.steps
			out.append([s[0], s[1], int(s[2]) * float(S.tread), float(s[3]), float(s[4]), float(S.tread), float(S.rise)])
	return out


## What stands there and nobody walks through.
func solid() -> Array:
	var out := []
	for m in Fills.made:
		for t in m.things:
			out.append(_round(t, 0.0))
	return out


## YARD1: the ground before the gates in those walls, where they are at a lane: its edge is open there.
func gates() -> Array:
	var out := []
	for s in f.services:
		if s.has("own_plot"):
			var g: Array = s.own_plot.gate
			if f.plots.lane_dist(g[0]) < f.plots.half_w + 0.6:
				out.append(Ground._strip((g[0] as Vector2) + (g[1] as Vector2) * 0.7, -(g[1] as Vector2), 1.3, float(g[2]) + 0.05))
	return out


## YARD1: the low walls round the plots of buildings, in straight pieces: one goes in at the gate.
func fences() -> Array:
	var out := []
	for m in Fills.made:
		if m.has("of"):
			out.append_array(OwnPlot.fence(m))
	return out


func covers(p: Vector2) -> bool:
	return not Fills.made.is_empty() and not Fills.at(p).is_empty() or Fills.around.any(func(m): return (m.at as Vector2).distance_squared_to(p) < 900.0 and Fills.covers(m, p))      # (FS1: only for what is drawn)


## The floors of the filled gaps within so many metres of a spot, for the keys of what is strewn beside steps.
func beside(p: Vector2, by: float) -> Array:
	var out := []
	for m in Fills.all():
		for F in m.floors:
			if PiazzaShape.edge_dist(F.poly, p) < by:
				out.append(F.poly)
	return out


## The same along a lane.
func by_line(pts: PackedVector2Array, by: float) -> Array:
	var out := []
	var box := Quay.box_of(pts).grow(by) if pts.size() > 0 else Rect2()
	for m in Fills.all():
		for F in m.floors:
			if (F.poly as PackedVector2Array).size() > 2 and box.intersects(Quay.box_of(F.poly)) and not Geometry2D.intersect_polyline_with_polygon(pts, Geometry2D.offset_polygon(F.poly, by)[0]).is_empty():
				out.append(F.poly)
	return out


## For the keys that say whether the ground has to be drawn anew: one entry for each, its spot second as for placed things.
func marks() -> Array:
	return Fills.made.map(func(m): return ["gap", m.at, m.floors, m.steps, m.fill])


# ------------------------------------------------------------------ the tool

func hint() -> String:
	return Fills.words("hint")


func ui_key() -> String:
	return "g%d" % last.size()


func click() -> void:
	var L := look(true)
	if L.has("own"):
		open(L.own)
	elif L.has("gap") and str(L.gap.why) == "":
		open(L.gap)
	else:
		close()
		_say(Fills.words(str(L.gap.why) if L.has("gap") else ("sea" if L.has("sea") else "none")))
	_shown = "?"
	f._draw_preview()


func close() -> void:
	picked = {}
	if f.game_ui:
		var old: Node = f.game_ui.get_node_or_null(PANEL)
		if old != null:
			f.game_ui.remove_child(old)
			old.queue_free()
	f._draw_preview()


func closes() -> bool:
	if picked.is_empty():
		return false
	close()
	return true


func open(g: Dictionary) -> void:
	close()
	picked = g
	if g.has("poly") and not g.has("level"):                      # FLAT1: the same gap as one floor
		g["level"] = Ground.anew(g, true)
		ground.plan(g.level)
	if f.game_ui:
		view.panel(self, g)
	f._draw_preview()


## A picture was clicked.
func choose(fill: String) -> void:
	var g := picked
	close()
	if g.is_empty():
		return
	if g.has("fill"):
		if str(g.fill) == fill:
			return
		var was := g
		g = {"at": was.at, "area": was.area, "floors": was.floors, "steps": was.steps, "open": was.open, "shore": was.get("shore", false)}
		if short_of(fill, float(was.area), was.at, was) != "":
			_say(short_of(fill, float(was.area), was.at, was))
			return
		Fills.drop(was)                                              # (what its walls and ways are is looked at as if it were not there)
		f.sync_pads()
		ground.know_edges(g)                                         # (its floors stay as they are)
		if one_level(fill) != one_level(str(was.fill)):              # FLAT1: (but to one level, or from it, the ground is laid out anew)
			g = Ground.anew(g, one_level(fill))
			ground.plan(g)
		Fills.add(was)
		if str(g.get("why", "")) != "":
			f.sync_pads()
			_say(too_steep(g) if too_steep(g) != "" else Fills.words(str(g.why)))
			return
		build(fill, g, was)
		return
	if one_level(fill):                                           # FLAT1
		g = g.level
		if too_steep(g) != "":
			_say(too_steep(g))
			return
	build(fill, g)


func preview(mb: MeshBuilder) -> void:
	if not on():
		return
	var L := look() if picked.is_empty() else ({"own": picked} if picked.has("fill") else {"gap": picked})
	if L.has("wait") or L.has("gap") and int(L.gap.get("todo", 0)) > 0:
		var again := f.get_tree().process_frame                       # (a little more in the next picture)
		if not again.is_connected(f._draw_preview):
			again.connect(f._draw_preview, CONNECT_ONE_SHOT)
		if L.has("wait"):
			return
	var t := ""
	if L.has("own"):
		view.outline(mb, L.own, "ok")
		t = Fills.words("own") % str(Fills.cfg.fills[L.own.fill].name)
	elif L.has("gap"):
		view.outline(mb, L.gap, "ok" if str(L.gap.why) == "" else "no")
		t = Fills.words("can") % roundi(float(L.gap.area)) if str(L.gap.why) == "" else Fills.words(str(L.gap.why))
	elif L.has("sea"):
		t = Fills.words("sea")
	if t != _shown:
		_shown = t
		f.note = t
	if f.game_ui and f.game_ui.strip_hint:
		f.game_ui.strip_hint.text = f.tool_hint()
