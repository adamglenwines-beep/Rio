extends RefCounted
## ST1 (28 Dec 2026): the stairs and ramps being built (scripts/step_works.gd), in the town: they are begun, seen, given up and finished here. StairsTool.works is the one there is.
##
## The click puts down pegs and a rope, no more. In the next pictures the stones are made, once, out of sight (scripts/step_laying.gd), and the heap; from then on one number is set in
## each picture. When the last stone lies the mark goes over to the player's stairs or ramps and the town follows over the next pictures (PlotField.refresh_soon); the stones stay until
## the piazza, the quay or the lane is drawn with its new steps. While the town still follows something else the end waits for that.

const Works := preload("res://scripts/step_works.gd")
const StepLaying := preload("res://scripts/step_laying.gd")
const FlightStone := preload("res://scripts/flight_stone.gd")
const RampStone := preload("res://scripts/ramp_stone.gd")
const RampGround := preload("res://scripts/ramp_ground.gd")
const Own := preload("res://scripts/own_stairs.gd")
const RoundStone := preload("res://scripts/round_stone.gd")
const Shape := preload("res://scripts/stair_shape.gd")

var f: PlotField
var but := {}                              # the one that is just asked about: it is not in its own way
var _nodes := {}                           # its number -> {"root", "lay", "things": what has a turn, "heap", "stage": 0 = pegs, 1 = stones, 2 = all}
var _kept := {}                            # its number -> the outlines of its ground in Plots.keep_out (the next new plan puts them there by itself: PlotField._ramp_ground)
var _over := []                            # finished: [its node, "ground" / "town": what is drawn anew takes its place]
var _look_again := false                   # the town was planned anew: do they still fit?


func _init(field: PlotField) -> void:
	f = field


# ------------------------------------------------------------------ begun and given up

## own, paid (ST2): it is the new shape of stairs that stand.
func begin_stairs(F: Dictionary, m: Dictionary, own := {}, paid := {}) -> void:
	var w := {"what": "stairs", "m": m, "F": _plain(F)}
	if not own.is_empty():
		w["own"] = own
		w["paid"] = paid
	_begun(Works.begin(w))


## F = the steps as RampTool.under gives them, r = the ramp as RampTool.offer gives it, m = its mark ({} for the player's own stairs).
func begin_ramp(F: Dictionary, r: Dictionary, m: Dictionary, said: String) -> void:
	var w := {"what": "ramp", "m": m, "F": {}, "r": {}, "run": {}, "how": {}, "said": said}
	for k in ["of", "at", "a", "b", "li", "from", "to"]:
		if F.has(k):
			w.F[k] = F[k]
	if F.of == "own":
		w["own"] = F.m
		w.how = _how(r)
	_shape(w, F, r)
	_begun(Works.begin(w))


static func _how(r: Dictionary) -> Dictionary:
	var how := {"at": r.was.head}
	RampGround.keep(how, r)
	return how


func _shape(w: Dictionary, F: Dictionary, r: Dictionary) -> void:
	w.r = _plain(r) if r.has("o") else {}
	w.run = {}
	if F.of == "lane":
		w.run = {"line": (f.plots.lines[F.li].pts as PackedVector2Array).slice(F.from, int(F.to) + 1), "ys": (f.lane_ys[F.li] as PackedFloat32Array).slice(F.from, int(F.to) + 1), "half": f.plots.half_w}
	else:
		var way: Dictionary = r.get("way", {} if r.has("o") else r)
		if way.has("line"):
			w.run = {"line": PackedVector2Array(way.line), "ys": PackedFloat32Array(way.ys), "half": RampJoin.half_of(way)}
	if not w.run.is_empty() and float(w.run.ys[0]) > float(w.run.ys[-1]):     # (from the foot up)
		w.run.line.reverse()
		w.run.ys.reverse()


## What is needed to draw it, without the piazza, the quay or the mark it belongs to.
static func _plain(F: Dictionary) -> Dictionary:
	var out := {}
	for k in F:
		if not k in ["own", "of", "mark", "why", "met", "works", "way", "edge"] or k == "way" and F[k] is Vector2:
			out[k] = F[k]
	return out


func _begun(w: Dictionary) -> void:
	_changed()
	_put(w)


## The ground it takes is free or taken from now on, for all that is planned; nothing in the town is worked out anew for it.
func _changed() -> void:
	f._route_obs = null
	for w in Works.list:
		if not _kept.has(w.no):
			_kept[w.no] = _ground_of(w, float(Own.cfg.foot), 0.2).map(func(q): return PackedVector2Array(q))
			f.plots.keep_out.append_array(_kept[w.no])
	for no in _kept.keys():
		if not Works.list.any(func(w): return w.no == no):
			_let_go(no)
	f.stairs().trees()                                             # ST2
	f.plots._keep_rounds()


func _let_go(no: int) -> void:
	for q in _kept.get(no, []):
		f.plots.keep_out.erase(q)
	_kept.erase(no)


## Given up, or no longer possible: it goes with its pegs and stones. (What it cost is given back by who asks for this.)
func stop(w: Dictionary) -> void:
	Works.drop(w)
	_changed()
	if _nodes.has(w.no):
		_nodes[w.no].root.queue_free()
		_nodes.erase(w.no)


# ------------------------------------------------------------------ what others ask

## The ground they take, as StairsTool.ground: no plot, no lane, no building there.
func ground(foot := 0.0, more := 0.0) -> Array:
	var out := []
	for w in Works.list:
		if not is_same(w, but):
			out.append_array(_ground_of(w, foot, more))
	return out


func _ground_of(w: Dictionary, foot: float, more: float) -> Array:
	if w.what == "stairs":
		return f.stairs().shapes(w.F, more, foot)
	if w.r.is_empty():                                             # (a lane or a way: its ground is taken already)
		return []
	return [PackedVector2Array(Ramps.outer(w.r, 1.5, float(Ramps.cfg.open.beside)) if foot > 0.0 else Ramps.shape(w.r, 0.0, more))]


## The stairs among them, as StairsTool.standing gives those that stand; "works" = which one.
func begun() -> Array:
	return Works.list.filter(func(w): return w.what == "stairs").map(func(w): return (w.F as Dictionary).merged({"own": w.m, "works": w}))


## ... for the rules of ramps: [[outline, the word for it], ...].
func solids() -> Array:
	var out := []
	for w in Works.list:
		if not is_same(w, but):
			for q in _ground_of(w, 0.0, 0.0):
				out.append([PackedVector2Array(q), "steps" if w.what == "stairs" else "slope"])
	return out


# ------------------------------------------------------------------ in each picture

func look() -> void:
	if Works.list.is_empty() and _over.is_empty() and _nodes.is_empty():
		return
	var calm := not f.town_behind() and f._steps.is_empty()
	if calm:
		seen("ground")
		seen("town")
		if _look_again:
			_look_again = false
			_fits()
	for no in _nodes.keys():                                       # (a list that was loaded or cleared since)
		if not Works.list.any(func(w): return w.no == no):
			_nodes[no].root.queue_free()
			_nodes.erase(no)
	var worked := false
	var ready := []
	for w in Works.list:
		if not _nodes.has(w.no):
			if not worked:
				_put(w)
			worked = true
			continue
		var N: Dictionary = _nodes[w.no]
		if int(N.stage) < 2 and not worked:
			worked = true
			var _fn := FreezeLog.now()
			if int(N.stage) == 0:
				_stones(w, N)
			else:
				_heap(w, N)
			FreezeLog.fine("stairs and ramps: stones made", _fn)
			N.stage += 1
		var far := Works.share(w)
		if N.lay != null:
			var grow := float(Works.cfg().settle)
			N.lay.go(far * (1.0 + grow), 0.0, 1.0, grow, N.things)
		if N.heap != null and far > 0.85:
			N.heap.queue_free()
			N.heap = null
		if far >= 1.0 and int(N.stage) == 2:
			ready.append(w)
	if calm and not _look_again and not ready.is_empty():
		_finish(ready)


## The last stone lies: from now on they are stairs and ramps like all others, and the town follows.
func _finish(ws: Array) -> void:
	var _fn := FreezeLog.now()
	var said := ""
	for w in ws:
		Works.drop(w)
		var by := "town"
		if w.what == "stairs":
			if w.has("own"):                                          # ST2: the old shape goes, now that the new one stands
				Own.drop(w.own)
			Own.add(w.m)
			by = "ground" if w.m.on in ["lane", "terrace"] or w.m.has("shape") else "town"
			said = Works.words("done")
		else:
			if w.has("own"):
				w.own["ramp"] = w.how
				Ramps.version += 1
			else:
				f.ramps().put(w.m)
			by = "ground" if w.F.of in ["own", "lane"] else "town"
			said = str(w.said)
		_over.append([_nodes[w.no].root, by])
		_nodes.erase(w.no)
	_changed()
	f.ramps()._offers = {}
	FreezeLog.cause("steps and ramps")
	var led := false                                              # TERR1: roads that end there catch on to them
	for w in ws:
		if w.what == "stairs":
			led = f.stairs().joins.join_all(w.m) or led
	f.refresh_soon(led)
	f.stairs()._ghost_for = 0
	f.note = said
	if f.game_ui:
		f.game_ui.toast(said)
	FreezeLog.fine("stairs and ramps: finished", _fn)


## What was drawn anew now has the new steps: the stones laid one by one go.
func seen(by: String) -> void:
	for i in range(_over.size() - 1, -1, -1):
		if _over[i][1] == by:
			if is_instance_valid(_over[i][0]):
				_over[i][0].queue_free()
			_over.remove_at(i)


## A new game: nothing of the old one stays.
func clear() -> void:
	seen("ground")
	seen("town")
	for no in _nodes:
		_nodes[no].root.queue_free()
	_nodes = {}
	_kept = {}
	_look_again = false


# ------------------------------------------------------------------ do they still fit?

## The town was planned anew: looked at as soon as it stands still.
func tidy() -> void:
	_look_again = not Works.list.is_empty()


func _fits() -> void:
	var back := 0
	var lost := ""
	for w in Works.list.duplicate():
		but = w
		if w.what == "stairs":
			f.stairs().refit(w.m)                                         # (TH1)
			but = w
			var F: Dictionary = f.stairs().again(w.m)
			if w.has("own") and not Own.made.any(func(o): return is_same(o, w.own)):      # (ST2: the old ones went with their ground, and their stone came back there)
				F = {}
			if F.is_empty() or F.has("why"):                          # its piazza, road or wall has gone
				if w.has("own"):
					back += f.stairs()._unpay(w.paid)
				else:
					back += f.stairs()._give_back(w.m, float(Own.cfg.back))
				f.stairs().last = f.stairs().last.filter(func(o): return not is_same(o, w.m) and not (o.has("new") and is_same(o.new, w.m)))
				stop(w)
				lost = Own.words("lost") % back
			elif not _same(F, w.F, ["top", "way", "y", "low", "n", "n1"]):  # ... or has moved a little: it goes with it
				w.F = _plain(F)
				_anew(w)
		else:
			var F := {}
			for G in (f.ramps().flights() if w.F.of != "lane" else []):
				if G.of == w.F.of and not G.has("ramp") and (is_same(G.get("m"), w.own) if w.has("own") else (G.at as Vector2).distance_to(w.F.at) < 0.3):
					F = G
			if w.F.of == "lane":
				var L: Array = f.ramps()._lane_of(w.m)
				if not L.is_empty() and str(L[2]) == "":
					F = {"of": "lane", "at": w.F.at, "a": w.m.a, "b": w.m.b, "li": L[0], "from": int(L[1][0]), "to": int(L[1][1])}
			var r: Dictionary = f.ramps().offer(F) if not F.is_empty() else {"why": str(f.ramps().words().no)}
			if r.has("why"):
				stop(w)
				lost = str(r.why)
				but = {}
				continue
			var was := [w.r, w.run]
			_shape(w, F, r)
			if w.F.of == "lane":
				w.F = F
			if not (_same(w.r, was[0], ["o", "e", "long", "y", "low", "wide"]) and w.run.hash() == was[1].hash()):
				if w.has("own"):
					w.how = _how(r)
				elif w.m.of == "pad":
					w.m = f.ramps().mark_for(F, r)
				_anew(w)
		but = {}
	if lost != "":
		f.stairs()._say(lost)


static func _same(a: Dictionary, b: Dictionary, keys: Array) -> bool:
	return keys.all(func(k):
		var x = a.get(k)
		var y = b.get(k)
		if x is Vector2 and y is Vector2:
			return (x as Vector2).distance_to(y) < 0.01
		return x == y or (x is float and y is float and absf(x - y) < 0.01))


func _anew(w: Dictionary) -> void:
	_let_go(w.no)
	Works.version += 1
	_changed()
	if _nodes.has(w.no):
		_nodes[w.no].root.queue_free()
		_nodes.erase(w.no)


# ------------------------------------------------------------------ what is seen

## The pegs and the rope: at once.
func _put(w: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "OwnStairsWorks"
	f.add_child(root)
	var pegs := Node3D.new()
	pegs.name = "Pegs"
	root.add_child(pegs)
	_pegs(w, pegs)
	_nodes[w.no] = {"root": root, "pegs": pegs, "lay": null, "things": [], "heap": null, "stage": 0}


func _tint(p: Vector2) -> Color:
	return StoneWall.tint(Origins.colour(Origins.of_island(f.isle_name(p))))


func _floor(p: Vector2, tread: bool) -> Material:
	return f._floor_mat(int(Quay.cfg.look.paving_level), true, str(LaneStone.cfg.paving), tread, {"at": p})


## All its stones, each with its turn; none is seen yet.
func _stones(w: Dictionary, N: Dictionary) -> void:
	Quay.ready()
	LaneStone.ready()
	var root := Node3D.new()
	root.name = "Stones"
	var lay := _order(w)
	lay.go(0.0, 0.0, 1.0, float(Works.cfg().settle), [])
	if w.what == "stairs":
		FlightStone.draw(root, w.F, f.quays().land_y, _tint(w.F.top), _floor(w.F.top, true), lay)
	else:
		if not w.r.is_empty():
			RampStone.draw(root, w.r, f.ramps().land_at, _tint(w.r.o), _floor(w.r.o, false), lay)
		if not w.run.is_empty():
			lay.run(root, w.run.line, w.run.ys, _tint(w.run.line[0]), _floor(w.run.line[0], false))
	(N.root as Node3D).add_child(root)
	N.lay = lay
	for c in (N.pegs as Node3D).get_children():                    # each peg is pulled out when the stones come to it
		QuayLaying.at_turn(c, minf(lay.peg(c.get_meta("a")), lay.peg(c.get_meta("b"))), true)
	N.things = QuayLaying.turned(N.pegs) + QuayLaying.turned(root)   # (ST2: and the pieces of an iron rail)
	if w.what == "stairs" and w.has("own"):                      # ST2: laid over the steps that stand and serve till then: a hair in front of those, so that the two never flicker
		root.position = Vector3(w.F.way.x, 1.0, w.F.way.y) * 0.006


## The way the masons go: from the foot to the head.
func _order(w: Dictionary) -> StepLaying:
	var line := PackedVector2Array()
	var B := Works.cfg()
	if w.what == "stairs":
		var F: Dictionary = w.F
		if F.has("parts"):                                            # ST2
			line = PackedVector2Array(F.pts.slice(1, -1))
			line.reverse()
			if F.has("round"):                                              # ST3
				return RoundStone.Laying.new(F, line, f.quays().land_y, B)
			var p: Dictionary = F.parts[-1]
			return StepLaying.new(line, float(F.low), float(F.y) + 0.05, float(F.half), float(p.long) / int(p.n), f.quays().land_y, B)
		line = PackedVector2Array([F.top + (F.way as Vector2) * float(F.long), F.top])
		if F.has("land"):
			line.append((F.top as Vector2) - (F.way as Vector2) * float(F.half))
			line.append((F.land.at as Vector2) - (F.way as Vector2) * 0.02)
		return StepLaying.new(line, float(F.low), float(F.y) + 0.05, float(F.half), float(F.long) / int(F.n), f.quays().land_y, B)
	if not w.r.is_empty():
		var r: Dictionary = w.r
		var mid := (r.f as Vector2) * float(r.wide) * 0.5
		line = PackedVector2Array([Ramps._line(r, r.s2) - mid, Ramps._line(r, r.s0) - mid])
		if not w.run.is_empty():                                      # (and the way behind its head)
			line.append(w.run.line[-1])
		return StepLaying.new(line, float(r.low), float(r.y), float(r.wide) * 0.5, 0.5, f.ramps().land_at, B)
	return StepLaying.new(w.run.line, float(w.run.ys[0]), float(w.run.ys[-1]), float(w.run.half), float(B.row), f.ramps().land_at, B)


## The outline it is marked out with: [[place, height], ...]. Its head stands on the raised ground, the rest on the ground beside it.
func _marks(w: Dictionary) -> Array:
	var out := float(Works.cfg().pegs.out)
	var ring := PackedVector2Array()
	var high := func(_p: Vector2) -> bool: return false
	var y := 0.0
	var ground: Callable = f.quays().land_y
	if w.what == "stairs":
		var F: Dictionary = w.F
		if F.has("parts"):                                            # ST2: round all its strips
			var all: Array = [Shape.strip(F.parts[0], out)]
			for p in F.parts.slice(1):
				var one := Geometry2D.merge_polygons(all[0], Shape.strip(p, out))
				one.sort_custom(func(a, b): return a.size() > b.size())
				all = [one[0]]
			return Array(all[0]).map(func(p: Vector2): return [p, maxf(ground.call(p), float(F.y) if (p - (F.top as Vector2)).dot(F.way) < 0.05 else -INF)])
		var at: Vector2 = F.land.at if F.has("land") else F.top
		var d: Vector2 = F.land.out if F.has("land") else F.way
		y = float(F.y)
		high = func(p: Vector2) -> bool: return (p - at).dot(d) < 0.05
		var side := (F.way as Vector2).orthogonal() * (float(F.half) + out)
		var foot: Vector2 = (F.top as Vector2) + (F.way as Vector2) * (float(F.long) + out)
		if not F.has("land"):
			ring = PackedVector2Array([F.top + side, foot + side, foot - side, F.top - side])
		else:
			var back: Vector2 = (F.top as Vector2) - (F.way as Vector2) * (float(F.half) * 2.0 + out)
			var o := side if side.dot(d) > 0.0 else -side
			ring = PackedVector2Array([at + (F.way as Vector2) * float(F.half) - d * out, foot - o + d * out, foot + o, back + o, at - (F.way as Vector2) * (float(F.half) + out) - d * out])
	elif not w.r.is_empty():
		var r: Dictionary = w.r
		y = float(r.y)
		ground = f.ramps().land_at
		var head: Vector2 = r.was.get("head", r.was.get("top")) if r.has("was") else Ramps._line(r, r.s0)
		var into: Vector2 = r.was.get("in", r.e) if r.has("was") else r.e
		high = func(p: Vector2) -> bool: return (p - head).dot(into) < 0.35
		var s := [float(r.s0), float(r.s2) + out]
		ring = PackedVector2Array([Ramps._line(r, s[0]) + r.f * out, Ramps._line(r, s[1]) + r.f * out, Ramps._line(r, s[1]) - r.f * (float(r.wide) + out), Ramps._line(r, s[0]) - r.f * (float(r.wide) + out)])
	else:
		var L: PackedVector2Array = w.run.line
		var ys: PackedFloat32Array = w.run.ys
		var a := []
		var b := []
		for i: int in [0, L.size() / 2, L.size() - 1]:
			var sd := (L[mini(i + 1, L.size() - 1)] - L[maxi(i - 1, 0)]).normalized().orthogonal() * (float(w.run.half) - 0.15)
			a.append([L[i] + sd, ys[i]])
			b.push_front([L[i] - sd, ys[i]])
		return a + b
	return Array(ring).map(func(p): return [p, y if high.call(p) else ground.call(p)])


## Pegs at its corners, more where they are far apart, and a rope from one to the next.
func _pegs(w: Dictionary, root: Node3D) -> void:
	PropKit.ready()
	HarbourSite.ready()
	var C: Dictionary = Works.cfg().pegs
	var M := _marks(w)
	var all := []
	for i in M.size():
		var a: Array = M[i]
		var b: Array = M[(i + 1) % M.size()]
		var n := maxi(1, ceili((a[0] as Vector2).distance_to(b[0]) / float(C.every)))
		for k in n:
			var p: Vector2 = (a[0] as Vector2).lerp(b[0], float(k) / n)
			var h := lerpf(a[1], b[1], float(k) / n)
			all.append([p, h if k == 0 or not w.has("r") and absf(float(a[1]) - float(b[1])) < 0.05 else maxf(f.quays().land_y(p), minf(a[1], b[1]))])
	var size := float(C.size)
	var view := f.harbour_sites()
	for i in all.size():
		var a: Array = all[i]
		var b: Array = all[(i + 1) % all.size()]
		var d := (b[0] as Vector2) - (a[0] as Vector2)
		var peg := PropKit.add(root, "townsite_stake", Vector3(a[0].x, a[1], a[0].y), rad_to_deg(atan2(-d.y, d.x)), "Stake", {}, size)
		if peg:
			peg.set_meta("a", a[0])
			peg.set_meta("b", a[0])
		var ropes := MeshBuilder.new()
		view._rope(ropes, Vector3(a[0].x, a[1] + 0.76 * size, a[0].y), Vector3(b[0].x, b[1] + 0.76 * size, b[0].y), float(C.rope))
		var rope := view._marked(root, ropes)
		rope.set_meta("a", a[0])
		rope.set_meta("b", b[0])


## A small heap of stone beside its foot, where nothing stands.
func _heap(w: Dictionary, N: Dictionary) -> void:
	var H: Array = Works.cfg().heap
	var line := _order(w)._line
	var foot := line.sample_baked(0.0)
	var up := (line.sample_baked(0.5) - foot).normalized()
	var half: float = w.F.half if w.what == "stairs" else (float(w.r.wide) * 0.5 if not w.r.is_empty() else float(w.run.half))
	var shut := _ground_of(w, 0.0, 0.6)
	for by: float in [0.0, 1.2, -1.2, 2.6]:
		for sd: float in [1.0, -1.0]:
			var q := foot + up * by + up.orthogonal() * sd * (half + float(H[1]))
			if PlotField.height(q.x, q.y) < 0.25 or HarbourSiteView.fall(q).length() > 0.6 or f.plots.lane_dist(q) < f.plots.half_w + 0.9 or not f.quays().at(q, 0.8).is_empty():
				continue
			if shut.any(func(p): return Geometry2D.is_point_in_polygon(q, p)) or f.ground_blocks(q, 1.5).any(func(p): return Quay.away(p, q) < 0.9) \
					or f.plots.houses.any(func(h): return (h.c as Vector2).distance_squared_to(q) < 900.0 and Plots._inside(h.poly, q)):
				continue
			if f.services.any(func(s): return Towns.has_piazza(str(s.kind)) and (s.at as Vector2).distance_to(q) < Towns.radius_at(s.at) + 0.8):
				continue
			N.heap = PropKit.add(N.root, "townsite_stone", Vector3(q.x, PlotField.height(q.x, q.y), q.y), 40.0 * sd, "Heap2", {}, float(H[0]))
			if N.heap:
				var fall := HarbourSiteView.fall(q)
				N.heap.basis = Basis(Quaternion(Vector3.UP, Vector3(-fall.x, 1.0, -fall.y).normalized())) * N.heap.basis
			return
