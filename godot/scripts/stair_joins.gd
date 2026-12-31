extends RefCounted
## TERR1 (31 Dec 2026, Adam: "Path doesn't join steps properly"): where a road or a path that ends near the foot or the head of stairs catches on to them. Rules only, nothing is drawn.
## Its end moves to the first step, square to it, so that its paving lies right against it; where a wall stands beside the steps it keeps clear of that. A path that only passes by
## stays as it is: only its two ends are looked at. The same when stairs are built beside a path that ends there already. Numbers: data/stairs.json `join`. StairsTool.joins is the one there is.

const Own := preload("res://scripts/own_stairs.gd")
const Shape := preload("res://scripts/stair_shape.gd")

var t                                      # the tool (StairsTool)
var _feet := []
var _feet_for := 0


func _init(tool) -> void:
	t = tool


static func cfg() -> Dictionary:
	Own.ready()
	return Own.cfg.join


## The two ends of a flight of his: [[spot, the way on from it, its height, half how wide], ...]: the foot, and the head where it stands on a terrace.
static func ends_of(F: Dictionary) -> Array:
	var e := Shape.foot(F)
	var p: Dictionary = Shape.parts(F)[-1]
	var out := [[e[0], e[1], float(F.low), float(p.half)]]
	if str(F.own.on) == "terrace":
		var h: Dictionary = Shape.parts(F)[0]
		var way: Vector2 = F.land.out if F.has("land") else F.way
		out.append([h.top, -way, float(F.y), float(h.half)])
	return out


## All ends of stairs there are: his, and those the game made at piazzas and quays.
func ends() -> Array:
	var f: PlotField = t.f
	var out := []
	for F in t.on_ground():
		out.append_array(ends_of(F))
	var M: RefCounted = f.meets()
	for F in M.flights_of():
		if str(F.kind) in ["piazza steps", "quay steps"]:
			var foot: Vector2 = (F.top as Vector2) + (F.way as Vector2) * float(F.long)
			if M.paving_at(foot + (F.way as Vector2) * 0.5) < 0:
				out.append([foot, F.way, float(F.y1), float(F.half)])
			elif M.paving_at((F.top as Vector2) - (F.way as Vector2) * 0.5) < 0:
				out.append([F.top, -(F.way as Vector2), float(F.y), float(F.half)])
	return out


## The end of stairs that a road ending at p catches on to: one of ends(), or []. None where p lies on a road already: it joins that one.
func near(p: Vector2, from := Vector2.INF, all := []) -> Array:
	var f: PlotField = t.f
	var best := []
	var bd := float(cfg().near)
	for e in (ends() if all.is_empty() else all):
		var d := (e[0] as Vector2).distance_to(p)
		if d < bd and (from == Vector2.INF or (from - (e[0] as Vector2)).dot(e[1]) > -0.5 or (from - (e[0] as Vector2)).length() > 4.0):
			bd = d
			best = e
	if best.is_empty() or _on_road(best[0], _but, f.plots.half_w + 0.2):      # (they end on a road: nothing is missing there)
		return []
	return best


## The last points of a road to that end, from outside inwards: a spot straight before it, one close by, and the end itself. All a little to the side where a wall or a drop runs beside the steps.
func lead(e: Array) -> Array:
	var C := cfg()
	var hw: float = t.f.plots.half_w
	var way: Vector2 = e[1]
	var side := way.orthogonal()
	var far := hw + float((t.f.plots.cfg.lane.get("round", {}) as Dictionary).get("gap", 0.6)) + 0.25
	var best := 0.0
	var least := INF
	var room := maxf(0.0, hw - float(e[3])) + float(C.clear)
	for by: float in [0.0, 0.5, -0.5, 1.0, -1.0]:
		var worst := 0.0
		for u: float in [0.3, far * 0.5, far]:
			for sd: float in [-1.0, 0.0, 1.0]:
				var q := (e[0] as Vector2) + way * u + side * (by * room + sd * hw)
				worst = maxf(worst, absf(PlotField.height_raw(q.x, q.y) - float(e[2])) - float(C.uneven) * (1.0 + u))
		worst += absf(by) * 0.05
		if worst < least - 0.01:
			least = worst
			best = by
	var at := (e[0] as Vector2) + side * best * room
	return [at + way * far, at + way * far * 0.45, at]


## A road through `pts`, its ends led to stairs: {"pts": without what is led, "first", "last": what is put before and after once it has gone round what stands there}.
func led(pts: Array) -> Dictionary:
	var out := {"pts": pts, "first": [], "last": []}
	if pts.size() < 2 or not PlotField.hill:
		return out
	var all := ends()
	if all.is_empty():
		return out
	pts = pts.duplicate()
	for at_end in [true, false]:
		var i := pts.size() - 1 if at_end else 0
		var p: Vector2 = pts[i]
		if _on_road(p, _but, 0.4) or _but >= 0 and not at_end:        # (it ends on a road)
			continue
		var from: Vector2 = pts[i - 1] if at_end else pts[1]
		var e := near(p, from, all)
		if e.is_empty():
			continue
		var L := lead(e)
		if from.distance_to(L[0]) < 1.0 or (from - (L[0] as Vector2)).dot(e[1]) < 0.0 and from.distance_to(L[2]) < (L[0] as Vector2).distance_to(L[2]):
			L = [from.lerp(L[2], 0.35), L[2]]                        # (it is a short bit only: straight there)
		pts[i] = L[0]
		out["last" if at_end else "first"] = L.slice(1)
	if (pts[0] as Vector2).distance_to(pts[-1]) < 0.5:
		return {"pts": out.pts, "first": [], "last": []}
	(out.first as Array).reverse()
	out.pts = pts
	return out


## A road (as it ends without being led) and the last bit from there to the stairs led() found for it, where that is short, comes on to them from the front, and nothing of theirs or a house lies
## between; else [].
func across(pts: Array, L: Dictionary) -> Array:
	if pts.size() < 2:
		return []
	var f: PlotField = t.f
	var out := pts.duplicate()
	for at_end in [true, false]:
		var to: Array = L.last if at_end else L.first
		if to.is_empty():
			continue
		var foot: Vector2 = to[-1] if at_end else to[0]
		var by: Vector2 = foot + ((to[-2] if at_end else to[1]) as Vector2 - foot).normalized() * 1.0 if to.size() > 1 else foot
		var p: Vector2 = out[-1] if at_end else out[0]
		if p.distance_to(foot) > float(cfg().across) or (to.size() > 1 and (p - foot).dot(by - foot) < 0.3):
			return []
		var strip := Geometry2D.offset_polyline(PackedVector2Array([p, by]), 0.9, Geometry2D.JOIN_MITER, Geometry2D.END_BUTT)
		if strip.is_empty() or f._route_shapes.any(func(q): return Own.meet(strip[0], PackedVector2Array(q)) and not Geometry2D.is_point_in_polygon(foot - (by - foot) * 0.1, PackedVector2Array(q))):
			return []
		if at_end:
			out.append_array([by, foot])
		else:
			out = [foot, by] + out
	return out


## The heights that roads which end at his stairs on a terrace come to: as RampTool.lane_feet. (Needs no road's height, so the roads' heights may ask for it.)
func feet() -> Array:
	if not Own.made.any(func(m): return str(m.on) == "terrace" and t.here(m)):
		return []
	var key := hash([Ramps.version, Terraces.version, Levelling.pads])
	if key != _feet_for:
		_feet_for = key
		_feet = []
		for m in Own.made:
			if str(m.on) != "terrace" or not t.here(m):
				continue
			var F: Dictionary = t._on_land(m)
			if F.is_empty() or F.has("why"):
				continue
			F["own"] = m
			for e in ends_of(F):
				_feet.append([lead(e)[2], e[1], float(e[2])])
	return _feet


## Stairs were built: the roads that end there already catch on to them. True = one of them did.
func join_all(m: Dictionary) -> bool:
	var f: PlotField = t.f
	if f.old_town():
		return false
	var mine: Array = t.standing().filter(func(F): return is_same(F.own, m))
	if mine.is_empty() or not PlotField.hill:
		return false
	var all := ends_of(mine[0])
	var some := false
	for i in f.plots.paths.size():
		var P: Dictionary = f.plots.paths[i]
		if bool(P.closed) or bool(P.get("cart", false)) or (P.pts as Array).size() < 2:
			continue
		for turn in 2:                                               # (its end, then its beginning)
			var pts: Array = (P.pts as Array).duplicate()
			if turn == 1:
				pts.reverse()
			var p: Vector2 = pts[-1]
			if _on_road(p, i) or not all.any(func(e): return (e[0] as Vector2).distance_to(p) < float(cfg().near) and (e[0] as Vector2).distance_to(p) > 0.3):
				continue
			_but = i
			f._route_obs = null
			var r: Dictionary = f.route_round([pts[-2], p])
			_but = -1
			if not (r.bad as Array).is_empty() or not r.has("led"):
				continue
			pts = pts.slice(0, -2) + (r.pts as Array)
			if turn == 1:
				pts.reverse()
			P.pts = pts
			some = true
	if some:
		f.plots._save()
		f._route_obs = null
	return some


## Does p lie on a road, other than number `but`?
var _but := -1                             # the road that is being led anew: its own ground is no other road, and only its end is led
func _on_road(p: Vector2, but: int, by := 0.6) -> bool:
	var lines: Array = t.f.plots.lines
	for li in lines.size():
		if li == but:
			continue
		var L: PackedVector2Array = lines[li].pts
		for k in range(0, L.size()):
			if L[k].distance_squared_to(p) < by * by:
				return true
	return false
