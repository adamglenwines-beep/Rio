extends RefCounted
## YARD1 (30 Dec 2026): the Build tool for a building on a plot of four corners. The rules (where it stands, the level ground, what gets in) are scripts/own_plot.gd; this file has the
## clicks and keys, the preview, the two picture buttons over the tool bar, paying and taking back. Numbers and words: data/own_plots.json. Used by preload, without a class_name.
##
## Pick the chapel, the store house or the cistern in the Build menu; over the tool bar two pictures: the building only (as always), or with a plot. Four clicks: the corners catch lanes
## and walls as in the Plots tool. From the second corner on one sees what will stand there, and it changes while the plot is pulled larger. Shift + wheel (DEMO-ROTATE; was R and T): another side in front. Right-click or
## Backspace: the last corner back. Esc: start again. Ctrl+Z: the last one built comes back, with all its price.
##
## The building itself is placed by PlotField.place_service like every other one (its price, its town, its water, its level); it only stands on ground that is level already.

const OwnPlot := preload("res://scripts/own_plot.gd")
const Fills := preload("res://scripts/gap_fills.gd")

var f: PlotField
var rules: OwnPlot
var pts := []                               # the corners so far, as PlotDraw.snap gives them
var turn := 0                               # which side is in front, counted from the one the game takes
var with_plot := {}                         # kind -> true: with a plot (what he picked last, for each building)
var last := []                              # what Ctrl+Z takes back: [{"s", "coin", "stone"}] since the tool was picked
var giving := {}                            # while it is being placed: what the building keeps of its plot
var now := {}                               # the plan under the pointer
var _now_for := 0
var _job := 0                               # which plan is being worked out (a newer one ends it)
var _said := ""
var refused := ""                           # why the last click built nothing (for the checks)


func _init(field: PlotField) -> void:
	f = field
	OwnPlot.ready()
	rules = OwnPlot.new(field)


func offers(kind: String) -> bool:
	return OwnPlot.has(kind) and PlotField.hill and PlotField.land == "island"


func on() -> bool:
	return f.tool == "place" and offers(f.place_kind) and (bool(with_plot.get(f.place_kind, false)) or always(f.place_kind))


static func always(kind: String) -> bool:      # GOAT1: a goat pen is nothing without its plot
	return bool(OwnPlot.cfg.kinds.get(kind, {}).get("always", false))


func pick(kind: String, plot: bool) -> void:
	with_plot[kind] = plot
	drop()
	if plot:
		_fetch(kind)
	f._ghost = {}
	if f._hover_ok:
		f._update_ghost()
	f._draw_preview()
	if f.game_ui:
		f.game_ui.update()


## The models of all that can stand there, one in each picture, while he looks for a spot: the click does not have to wait for them.
var _fetched := {}
func _fetch(kind: String) -> void:
	if _fetched.has(kind):
		return
	_fetched[kind] = true
	var want := {}
	for D in OwnPlot.cfg.kinds[kind].parts:
		for W: Dictionary in D.things:
			for e in W.get("grid", []):
				want[e] = true
			for k in W.get("trees", {}):
				want[["tree:" + k, ""]] = true
			if W.has("p"):
				for v in (W.v if W.get("v") is Array else [W.get("v", "")]):
					want[[W.p, v]] = true
	for e in want:
		await f.get_tree().process_frame
		f.gaps().View.pieces(str(e[0]), str(e[1]), {})


# ------------------------------------------------------------------ the corners

func drop() -> void:
	_job += 1
	pts = []
	turn = 0
	now = {}
	_now_for = 0
	_said = ""


## Esc: start again; false = nothing was begun (then Esc leaves the tool).
func again() -> bool:
	if not on() or pts.is_empty():
		return false
	drop()
	_look()
	return true


## The last corner back; false = there was none.
func undo() -> bool:
	if not on() or pts.is_empty():
		return false
	pts.pop_back()
	_look()
	return true


func turn_by(n: int) -> void:
	turn = (turn + n) % 4
	_look()


func _look() -> void:
	_now_for = 0
	if f._hover_ok:
		hover()
	f._draw_preview()
	if f.game_ui:
		f.game_ui.update()


## The corner under the pointer: on a lane's edge or at a wall, where one is near; else where it makes a right angle, or the fourth corner of a parallelogram.
func corner() -> Dictionary:
	var s: Dictionary = f._zd_snapped()
	if str(s.kind) != "" or pts.size() < 2:
		return s
	var near := minf(PlotDraw.reach(f._zd_ppm(f._hover)), 2.0)
	var p: Vector2 = s.p
	if pts.size() == 3:
		var q: Vector2 = (pts[0].p as Vector2) + (pts[2].p as Vector2) - (pts[1].p as Vector2)
		if q.distance_to(p) < near:
			s["p"] = q
		return s
	var side := ((pts[1].p as Vector2) - (pts[0].p as Vector2)).normalized()
	var off := (p - (pts[1].p as Vector2)).dot(side)
	if absf(off) < near * 0.7:
		s["p"] = p - side * off
	return s


## The four corners as they would be if he clicked now ([] = too few).
func corners() -> Array:
	if pts.size() < 2:
		return []
	var s := corner()
	if pts.size() == 3:
		return pts + [s]
	var q: Vector2 = (pts[0].p as Vector2) + (s.p as Vector2) - (pts[1].p as Vector2)
	return pts + [s, {"p": q, "ring": "", "s": 0.0, "corner": false, "kind": ""}]


## The pointer has moved: what would be built.
func hover() -> void:
	if not f._hover_ok:
		return
	var C := corners()
	if C.is_empty():
		now = {}
		f._ghost = {}
		_say_now()
		return
	var key := _key(C)
	if key != _now_for:
		_now_for = key
		_job += 1
		_work(_job, C)
		return                                                   # (it says what it found when it is ready)
	_ghost()
	_say_now()


## All that a plan hangs on, as far as it can change while the tool is in hand.
func _key(C: Array) -> int:
	return hash([C.map(func(c): return ((c.p as Vector2) / float(OwnPlot.cfg.step_m)).round()), turn, f.place_kind, PlaceRules.picked(f.place_kind), Fills.version, f.services.size(), Play.fixed.size(), f.plots.paths.size()])


## The plan for these corners, some milliseconds in each picture, so that the pointer never waits for it: the outline follows it at once, the rest a moment later.
func _work(job: int, C: Array) -> void:
	var till := [Time.get_ticks_usec() + int(float(OwnPlot.cfg.each_ms) * 1000.0)]
	var breathe := func() -> bool:
		if job != _job:
			return true
		if Time.get_ticks_usec() < till[0]:
			return false
		await f.get_tree().process_frame
		till[0] = Time.get_ticks_usec() + int(float(OwnPlot.cfg.each_ms) * 1000.0)
		return job != _job
	var got = await rules.plan_ahead(f.place_kind, C, turn, PlaceRules.picked(f.place_kind), breathe)
	if got == null or job != _job or not on():
		return
	_found(got, C)
	f._draw_preview()


func _found(P: Dictionary, C: Array) -> void:
	now = P
	now["C"] = C
	if now.why == "":
		now["poor"] = short_of(now)
	elif now.why == "short" and pts.size() == 2:                 # (the pointer has hardly left the second corner)
		now = {}
	_ghost()
	_say_now()


## The same in one go (the checks ask for it).
func finish() -> void:
	var C := corners()
	_job += 1
	if not C.is_empty():
		_found(rules.plan(f.place_kind, C, turn, PlaceRules.picked(f.place_kind)), C)


## The building in hand, for the outline, the plate with its price, and the arrows to the others of its kind (scripts/place_help.gd).
func _ghost() -> void:
	f._ghost = {}
	if now.is_empty() or not now.has("at"):
		return
	f._ghost = {"kind": f.place_kind, "at": now.at, "face": float(now.yaw), "turn": 0, "why": str(now.why) if now.why != "" else str(now.get("poor", "")), "hover": f._hover, "town": int(now.get("town", -1)), "footing": 0,
		"more": {"coin": int(now.get("coin", 0)), "stone": int(now.get("stone", 0))}, "title": OwnPlot.words("tag") % [OwnPlot.size_name(float(now.area)), roundi(float(now.area))]}
	if now.has("goats"):                                         # GOAT1
		f._ghost["title"] = OwnPlot.words("tag_goats") % [OwnPlot.size_name(float(now.area)), roundi(float(now.area)), int(now.goats)]
	var yard := StoreRules.yard_space(f.place_kind, float(now.area)) if StoreRules.on() else 0   # DEMO-STORE: which size of store, and its space
	if yard > 0:
		var nm := str(CardKit.say("store.sizes." + StoreRules.size_of(f.place_kind, float(now.area))))
		if StoreRules.no_roof(f.place_kind):
			f._ghost["title"] = OwnPlot.words("tag_store") % [nm, roundi(float(now.area)), yard]
		else:
			f._ghost["title"] = OwnPlot.words("tag_large") % [nm, roundi(float(now.area)), yard]
	if now.has("y"):
		f._ghost["deck_y"] = float(now.get("cist_y", now.y))


## What the building and its ground cost together: {"coin", "stone", ...}
func price(P: Dictionary) -> Dictionary:
	var out := PlaceRules.price(str(P.kind), PlaceRules.picked(str(P.kind))).duplicate()
	for g in ["coin", "stone"]:
		if int(P.get(g, 0)) > 0:
			out[g] = int(out.get(g, 0)) + int(P[g])
	return out


## Why this cannot be paid, or "".
func short_of(P: Dictionary) -> String:
	var b := Towns.book(int(P.town))
	var all := price(P)
	if int(all.get("coin", 0)) > int(b.purse):
		return OwnPlot.words("coin") % [int(all.coin), int(b.purse)]
	if int(all.get("stone", 0)) > int(b.stock.get("stone", 0)):
		return OwnPlot.words("stone") % [int(all.stone), int(b.stock.get("stone", 0))]
	var why := PlaceRules.short(str(P.kind), PlaceRules.picked(str(P.kind)), int(P.town))
	return why if why != "" else Coin.cannot_afford(str(P.kind), int(P.town))      # (lime, for a cistern)


func _why(P: Dictionary) -> String:
	var S: Dictionary = OwnPlot.cfg.shape
	match str(P.why):
		"long":
			return OwnPlot.words("long") % int(S.side_most)
		"big":
			return OwnPlot.words("big") % int(S.area_most)
		"":
			return str(P.get("poor", ""))
	return OwnPlot.words(str(P.why))


func hint() -> String:
	return OwnPlot.words(["first", "next", "next", "last"][mini(pts.size(), 3)])


func _say_now() -> void:
	var t := _why(now) if not now.is_empty() else ""
	if t == _said and f.note == t:
		return
	_said = t
	f.note = t
	if f.game_ui and f.game_ui.strip_hint:
		f.game_ui.strip_hint.text = f.tool_hint()


func _say(t: String) -> void:
	f.note = t
	if f.game_ui:
		f.game_ui.toast(t)


# ------------------------------------------------------------------ building and taking away

func click() -> void:
	if not f._hover_ok:
		return
	var s := corner()
	if pts.any(func(c): return (c.p as Vector2).distance_to(s.p) < 0.6):
		return
	if pts.size() < 3:
		pts.append(s)
		_look()
		return
	var C := pts + [s]
	var known := now if _key(C) == _now_for and now.has("C") and (now.C[3].p as Vector2).distance_to(s.p) < 0.02 else {}      # (what he sees is what he gets, and it need not be worked out twice)
	if build(f.place_kind, C, turn, known):
		drop()
		f._ghost = {}
	_look()


## The four corners built: true if it stands.
func build(kind: String, C: Array, turned := 0, known := {}) -> bool:
	_job += 1
	var P: Dictionary = known
	if P.is_empty():
		rules.forget()
		P = rules.plan(kind, C, turned, PlaceRules.picked(kind))
	if P.why == "":
		P["poor"] = short_of(P)
	refused = _why(P)
	if refused != "":
		_say(refused)
		return false
	FreezeLog.cause("a building with its plot placed")
	var K: Dictionary = OwnPlot.cfg.kinds[kind]
	var W: Dictionary = OwnPlot.cfg.wall
	var m := {"fill": "own:" + kind, "of": P.at, "at": Quay.box_of(P.poly).get_center(), "area": float(P.area), "floors": P.floors, "steps": P.steps, "open": [], "things": P.things, "rows": P.rows,
		"wall": P.wall, "high": float(K.get("wall_high", W.high)), "thick": float(W.thick), "coin": int(P.coin), "stone": int(P.stone), "parts": {}, "town": int(P.town), "seed": int(P.seed)}
	if P.has("ring"):                                            # GOAT1: the wall that follows the hill
		m["ring"] = P.ring
	Fills.add(m)                                                 # (level ground first: then the building is placed on it like any other)
	f.sync_pads()
	giving = {"poly": P.poly, "gate": [P.gate.at, P.gate.out, float(P.gate.half)], "area": float(P.area), "turn": turned}
	if P.has("house"):
		giving["house"] = P.house
	if P.has("goats"):
		giving["goats"] = int(P.goats)
	var was := [f.place_face, f._face_spot, f.place_turn, f.place_rest]
	f.place_face = float(P.yaw)
	f._face_spot = P.at
	f.place_turn = 0
	f.place_rest = 0.0                                          # (DEMO-ROTATE: the plot's own way of turning)
	var n := f.services.size()
	var why := f.place_service(kind, P.at)
	f.place_face = was[0]
	f._face_spot = was[1]
	f.place_turn = was[2]
	f.place_rest = was[3]
	giving = {}
	if why != "" or f.services.size() == n:
		refused = why
		Fills.drop(m)
		f.sync_pads()
		_say(why)
		return false
	var s: Dictionary = f.services[-1]
	var b := Towns.book(int(s.town))
	b.purse = int(b.purse) - int(m.coin)
	Records.note(int(b.id), "coin", "building", int(m.coin))
	if int(m.stone) > 0:
		m.parts = Stock.take(b, "stone", int(m.stone), "building", true)
		Records.note(int(b.id), "stone", "building", int(m.stone))
	last.append({"s": s, "all": price(P)})
	LastActs.did("built: %s on a plot of %d m2" % [kind, roundi(m.area)], P.at)
	f._route_obs = null
	f.gaps().ground.forget()
	f.gaps().round.make_room()                                   # (what stood round other buildings here)
	f.gaps().view.draw(true)
	f.refresh_soon()
	_say(OwnPlot.words("built") % [str(K.name), roundi(m.area)])
	return true


## Its building has gone (PlotField.remove_service): so does its ground, and a part of what that cost comes back.
func gone(s: Dictionary) -> void:
	var m := OwnPlot.of(s)
	if m.is_empty():
		return
	var share := float(OwnPlot.cfg.back)
	var b := Towns.book(int(m.town))
	var c := floori(int(m.coin) * share)
	var st := floori(int(m.stone) * share)
	b.purse = int(b.purse) + c
	if c > 0:
		Records.note(int(b.id), "coin", "back", c)
	if st > 0:
		Stock.put(b, "stone", st, "back", m.parts)
		Records.note(int(b.id), "stone", "back", st)
	Fills.drop(m)
	f._route_obs = null
	f.gaps().ground.forget()
	last = last.filter(func(o): return not is_same(o.s, s))


## Ctrl+Z: a corner back; else the last one built since the tool was picked, with all its price.
func take_back() -> bool:
	if not on():
		return false
	if undo():
		return true
	if last.is_empty():
		return false
	var L: Dictionary = last[-1]
	var s: Dictionary = L.s
	if not f.services.any(func(o): return is_same(o, s)):
		last.pop_back()
		return true
	var b := Towns.book(int(s.town))
	var had := {"coin": int(b.purse)}
	for g in L.all:
		if g != "coin":
			had[g] = int(b.stock.get(g, 0))
	if not f.remove_service(s.at, s):                             # (a family lives there by now)
		return true
	last = last.filter(func(o): return not is_same(o, L))
	for g in L.all:                                              # (a part of it came back just now: the rest)
		var is_now := int(b.purse) if g == "coin" else int(b.stock.get(g, 0))
		var rest := int(L.all[g]) - (is_now - int(had[g]))
		if rest <= 0:
			continue
		if g == "coin":
			b.purse = int(b.purse) + rest
		else:
			Stock.put(b, g, rest, "back")
		Records.note(int(b.id), g, "back", rest)
	_say(OwnPlot.words("back"))
	_look()
	return true


# ------------------------------------------------------------------ what one sees before the click

## (All of it in the "ghost" paint, which is seen through the hill: half of a level floor on a slope lies under the ground that is there now.)
func preview(mb: MeshBuilder) -> void:
	if not on() or not f._hover_ok:
		return
	var S: Dictionary = OwnPlot.cfg.show
	var good := now.is_empty() or _why(now) == ""
	var rim := _col("rim" if good else "no")
	var s := corner()
	if pts.size() == 1:
		_line(mb, PlotDraw.outline(pts + [s], f.zd_rings(), false), rim)
	elif pts.size() > 1:
		if good and now.has("floors"):
			_ground(mb)
		var C := corners()
		var ring := PackedVector2Array(C.map(func(c): return c.p))
		if now.has("poly") and now.has("C") and (now.C as Array).size() == 4 and range(4).all(func(k): return (now.C[k].p as Vector2).distance_to(C[k].p) < float(OwnPlot.cfg.step_m)):
			ring = PackedVector2Array(now.poly)                       # (cut to what is free)
		if not good:
			_flat(mb, ring, func(p: Vector2) -> float: return PlotField.height(p.x, p.y) + 0.1, _col("no_fill"))
		ring.append(ring[0])
		_line(mb, ring, rim)
		if pts.size() == 2:                                          # (the fourth corner as it would come: only a proposal yet)
			_corner(mb, C[3].p, float(S.dot) * 0.7, _col("rim", 0.5))
	for c in pts:
		_corner(mb, c.p, float(S.dot), Color(1, 1, 1, 0.95))
	_corner(mb, s.p, float(S.dot) * (1.35 if str(s.kind) != "" else 1.0), _col("caught") if str(s.kind) != "" else rim)


func _col(n: String, a := -1.0) -> Color:
	var c: Array = OwnPlot.cfg.show[n]
	return Color(c[0], c[1], c[2], c[3] if a < 0.0 else a)


func _corner(mb: MeshBuilder, p: Vector2, big: float, c: Color) -> void:
	mb.box("ghost", f._g3(p, 0.35), Vector3(big, 0.5, big), Basis(Vector3.UP, PI / 4), c)


## A line on the ground, a hand wide.
func _line(mb: MeshBuilder, p: PackedVector2Array, c: Color) -> void:
	for i in p.size() - 1:
		var n := maxi(1, ceili(p[i].distance_to(p[i + 1]) / 1.2))
		var o := (p[i + 1] - p[i]).orthogonal().normalized() * float(OwnPlot.cfg.show.line)
		for k in n:
			var a := p[i].lerp(p[i + 1], float(k) / n)
			var b := p[i].lerp(p[i + 1], float(k + 1) / n)
			_quad(mb, f._g3(a - o, 0.2), f._g3(a + o, 0.2), f._g3(b + o, 0.2), f._g3(b - o, 0.2), c)


static func _quad(mb: MeshBuilder, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:      # (seen from both sides)
	mb.quad("ghost", a, b, c, d, Vector3.UP, col)
	mb.quad("ghost", d, c, b, a, Vector3.UP, col)


## An outline filled in; y: its height, a number or one for each spot.
func _flat(mb: MeshBuilder, q: PackedVector2Array, y, c: Color) -> void:
	var tri := Geometry2D.triangulate_polygon(q)
	for i in range(0, tri.size(), 3):
		var v := [q[tri[i]], q[tri[i + 1]], q[tri[i + 2]]].map(func(p): return f._v3(p, y.call(p) if y is Callable else float(y)))
		mb.tri("ghost", v[0], v[1], v[2], Vector3.UP, c)
		mb.tri("ghost", v[2], v[1], v[0], Vector3.UP, c)


## A house: walls and a roof. w: its outline, the front first; along: the ridge runs along the front.
func _house(mb: MeshBuilder, w: PackedVector2Array, y: float, eaves: float, ridge: float, along: bool, c: Color) -> void:
	for i in 4:
		var a := w[i]
		var b := w[(i + 1) % 4]
		_quad(mb, f._v3(a, y), f._v3(b, y), f._v3(b, y + eaves), f._v3(a, y + eaves), c)
	var r0 := (w[1] + w[2]) * 0.5 if along else (w[0] + w[1]) * 0.5       # (the two ends of the ridge)
	var r1 := (w[3] + w[0]) * 0.5 if along else (w[2] + w[3]) * 0.5
	var k := 1 if along else 0
	var roof := _col("roof")
	var A := [w[k], w[(k + 1) % 4], w[(k + 2) % 4], w[(k + 3) % 4]]           # (A0-A1: the gable at r0; A2-A3: the one at r1)
	var up := y + eaves
	_quad(mb, f._v3(A[1], up), f._v3(A[2], up), f._v3(r1, y + ridge), f._v3(r0, y + ridge), roof)
	_quad(mb, f._v3(A[3], up), f._v3(A[0], up), f._v3(r0, y + ridge), f._v3(r1, y + ridge), roof)
	for g in [[A[0], A[1], r0], [A[2], A[3], r1]]:
		mb.tri("ghost", f._v3(g[0], up), f._v3(g[1], up), f._v3(g[2], y + ridge), Vector3.UP, c)
		mb.tri("ghost", f._v3(g[2], y + ridge), f._v3(g[1], up), f._v3(g[0], up), Vector3.UP, c)


## The plot as it will be: its level floors, the walls that hold them, the low wall with the gate, the steps, the building, and all that gets in.
func _ground(mb: MeshBuilder) -> void:
	var S: Dictionary = OwnPlot.cfg.show
	for F in now.floors:
		_flat(mb, F.poly, float(F.y) + 0.05, _col(str(F.mat)))
	for F in now.floors:                                         # (where a floor stands over the ground beside it)
		var P: PackedVector2Array = F.poly
		for i in P.size():
			var a := P[i]
			var b := P[(i + 1) % P.size()]
			var o := (b - a).orthogonal().normalized() * 0.2
			var mid := (a + b) * 0.5
			var low := float(F.y)
			for sd: Vector2 in [o, -o]:
				if Geometry2D.is_point_in_polygon(mid + sd, P):
					continue
				var y := _floor_y(mid + sd) if Geometry2D.is_point_in_polygon(mid + sd, now.poly) else PlotField.height(mid.x + sd.x, mid.y + sd.y)
				low = minf(low, y)
			if low < float(F.y) - 0.15:
				_quad(mb, f._v3(a, low), f._v3(b, low), f._v3(b, float(F.y) + 0.05), f._v3(a, float(F.y) + 0.05), _col("side"))
	var high := float(OwnPlot.cfg.kinds[now.kind].get("wall_high", OwnPlot.cfg.wall.high))
	for i in now.wall.size() - 1:
		var a: Vector2 = now.wall[i]
		var b: Vector2 = now.wall[i + 1]
		if a.distance_to(b) > 1.0:
			continue
		var y := _floor_y((a + b) * 0.5)
		if now.has("ring"):                                         # GOAT1: along the hill
			var ya := PlotField.height(a.x, a.y)
			var yb := PlotField.height(b.x, b.y)
			_quad(mb, f._v3(a, ya), f._v3(b, yb), f._v3(b, yb + high), f._v3(a, ya + high), _col("wall"))
			continue
		_quad(mb, f._v3(a, y), f._v3(b, y), f._v3(b, y + high), f._v3(a, y + high), _col("wall"))
	var T: Dictionary = Fills.cfg.ground.steps
	for s in now.steps:
		var d: Vector2 = s[1]
		var side := d.orthogonal() * float(s[3])
		for n in int(s[2]):
			var a: Vector2 = (s[0] as Vector2) + d * n * float(T.tread)
			var b := a + d * float(T.tread)
			_flat(mb, PackedVector2Array([a - side, a + side, b + side, b - side]), float(s[4]) - (n + 1) * float(T.rise) + 0.1, _col("steps"))
	for r in now.rows:
		var o := ((r[1] as Vector2) - (r[0] as Vector2)).normalized().orthogonal() * 0.2
		_flat(mb, PackedVector2Array([r[0] - o, r[1] - o, r[1] + o, r[0] + o]), float(r[2]) + 0.2, _col("row"))
	for t in now.things:
		if str(t.p).begins_with("tree:"):
			_tree(mb, str(t.p).trim_prefix("tree:"), f._v3(t.at, float(t.y)), float(t.s))
		else:
			var big := PropKit.size(str(t.p), str(t.v)) * float(t.s) if str(t.p) != "hay" else Vector3(1.6, 1.2, 1.35) * float(t.s)
			mb.box("ghost", f._v3(t.at, float(t.y) + big.y * 0.5), big * 0.92, Basis(Vector3.UP, deg_to_rad(float(t.yaw))), _col("thing"))
	if now.has("house"):
		var h: Dictionary = now.house
		var M: Dictionary = Cottages.cfg.models[h.model]
		var up := float(M.floors[0]) * float(Cottages.cfg.storey_m)
		_house(mb, PackedVector2Array(Cottages.rect(h.at, float(h.yaw), M.walls)), float(now.y), up, up + 1.5, true, _col("house"))
	else:
		var B: Array = OwnPlot.cfg.kinds[now.kind].house
		var q := PlotField.turned_rect(now.at, float(PlotField.svc_half(now.kind)[0]) - 0.2, float(PlotField.svc_half(now.kind)[1]) - 0.2, float(now.yaw))
		_house(mb, PackedVector2Array([q[3], q[2], q[1], q[0]]), float(now.y), float(B[0]), float(B[1]), str(B[2]) == "along", _col("house"))


## A cypress is a pointed cone, every other tree a round crown on a trunk.
func _tree(mb: MeshBuilder, kind: String, at: Vector3, s: float) -> void:
	var T: Array = OwnPlot.cfg.show.trees.get(kind, [5.0, 5.0, 1.6])      # [how wide, how high, where its crown begins]
	var wide := float(T[0]) * s * 0.5
	var top := at + Vector3.UP * float(T[1]) * s
	var low := at + Vector3.UP * float(T[2]) * s
	var belt := low if kind == "cypress" else low.lerp(top, 0.45)
	var c := _col("tree")
	for k in 7:
		var a := Vector3(cos(TAU * k / 7.0), 0, sin(TAU * k / 7.0)) * wide
		var b := Vector3(cos(TAU * (k + 1) / 7.0), 0, sin(TAU * (k + 1) / 7.0)) * wide
		var shade := c.darkened(0.12 * (k % 2))
		mb.tri("ghost", belt + a, belt + b, top, Vector3.UP, shade)
		mb.tri("ghost", top, belt + b, belt + a, Vector3.UP, shade)
		if kind != "cypress":
			mb.tri("ghost", belt + b, belt + a, low, Vector3.UP, shade.darkened(0.2))
			mb.tri("ghost", low, belt + a, belt + b, Vector3.UP, shade.darkened(0.2))
	mb.box("ghost", at.lerp(low, 0.5), Vector3(0.18, maxf(0.1, low.y - at.y), 0.18), Basis.IDENTITY, _col("trunk"))


func _floor_y(p: Vector2) -> float:
	var best := INF
	var y := PlotField.height(p.x, p.y)
	for F in now.floors:
		var d := PiazzaShape.edge_dist(F.poly, p)
		if d < best:
			best = d
			y = float(F.y)
	return y


# ------------------------------------------------------------------ the buttons over the tool bar

func ui_key() -> String:
	if not offers(f.place_kind):
		return "o"
	return "o%s%s%d%d" % [f.place_kind, on(), pts.size(), last.size()]


## Two pictures: the building only, or on a plot; and, while a plot is drawn, the keys.
func buttons(row: HBoxContainer) -> void:
	var kind: String = f.place_kind
	if f.tool != "place" or not offers(kind):
		return
	var ui = f.game_ui
	for plot: bool in [false, true] if not always(kind) else []:
		var tip := OwnPlot.words("alone") if not plot else "%s\n%s" % [OwnPlot.words("plot"), str(OwnPlot.cfg.kinds[kind].tip)]
		if not plot and StoreRules.is_kind(kind) and StoreRules.on():       # DEMO-STORE: the Normal size
			tip = "%s\n%s" % [tip, OwnPlot.words("alone_store")]
		var b: Button = ui._button(row, "", GameUI.wrap_tip(tip), pick.bind(kind, plot))
		b.name = "OwnPlot_plot" if plot else "OwnPlot_alone"
		b.icon = load("res://ui/tools/%s.svg" % ("own_plot" if plot else "own_alone"))
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 40)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(60, 56)
		GameUI.square_style(b, bool(with_plot.get(kind, false)) == plot, true)
	if not on():
		return
	var keys := row.get_child_count()
	if not pts.is_empty():
		ui._key_hint(["Backspace", "Right-click"], "Corner back", undo, row)
	if pts.size() > 1:
		ui._key_hint(["Shift+Wheel"], "Turn it", turn_by.bind(1), row)   # DEMO-ROTATE: R is the camera's
	if pts.is_empty() and not last.is_empty():
		ui._key_hint(["Ctrl+Z"], "Take the last one back", take_back, row)
	for i in range(keys, row.get_child_count()):
		(row.get_child(i) as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
