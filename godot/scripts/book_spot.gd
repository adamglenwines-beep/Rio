extends RefCounted
## BOOK3 (29 Dec 2026): from where somebody would draw a thing for the town's book: what it is (subject), and the places from which it is seen well (look, best). Never through a wall, a roof or a hill, never from
## inside one. Only sums, no drawing; worked out a little in each picture of the game (step), so that nothing stops for it. Numbers: data/town_book.json, drawing.

var f
var C: Dictionary
var S := {}                              # the subject
var found := []                          # [{"eye", "aim", "lens", "good"}], the best first, once done
var done := false
var _tops := {}                          # square metre -> [the ground (or the sea's crest), what stands there]
var _near := {}                          # 8 m squares -> [[outline, top], ..]
var _todo := []                          # houses and buildings still to be put into _near, then eyes still to be tried
var _eyes := []
var _again = null
var _half_tried := false
var _half := {}                          # a place for the whole town that is still being judged


## before: where he stood the last time (a whole town): from there again, as long as enough of it is seen.
func _init(field, subject: Dictionary, before = null) -> void:
	_again = before
	f = field
	S = subject
	C = TownBook.cfg.drawing
	_todo = f.plots.houses.duplicate()
	for n in f.services_node.get_children():
		if n is Node3D and n.has_meta("svc_at") and not n.is_queued_for_deletion():
			_todo.append(n)
	_eyes = _places()


## A little of the work, for so many milliseconds. True: done.
func step(ms: float) -> bool:
	var t0 := Time.get_ticks_usec()
	while not done and Time.get_ticks_usec() - t0 < ms * 1000.0:
		if not _todo.is_empty():
			_stands(_todo.pop_back())
		elif not _half.is_empty():
			if _judge(_half):
				var K: Dictionary = C.town
				var again: bool = _again != null and _half.eye == _again
				if _half.seen >= float(K.again if again else K.seen):
					found.append(_half)
					if again:
						_eyes = []
				_half = {}
		elif S.kind == "town" and _again != null and not _half_tried:
			_half_tried = true
			_half = stand(_again)
		elif not _eyes.is_empty():
			_try(_eyes.pop_back())
		else:
			found.sort_custom(func(a, b): return a.good > b.good)
			done = true
	return done


# ---------------------------------------------------------------- what stands around

func _stands(x) -> void:
	var poly: PackedVector2Array
	var top := 0.0
	if x is Dictionary:
		poly = PackedVector2Array(x.poly)
		top = float(x.get("floor_y", 0.0)) + float(x.get("floors", 2)) * 3.0 + 2.0
	else:
		if not is_instance_valid(x):
			return
		var at: Vector2 = x.get_meta("svc_at")
		var b := box_of(x)
		if b.size.y < 1.8 or b.size.x > 40.0 or b.size.z > 40.0:       # (one looks over it; a pier, a wall in the sea)
			return
		top = b.end.y - minf(1.0, b.size.y * 0.15)
		poly = PackedVector2Array([Vector2(b.position.x, b.position.z), Vector2(b.end.x, b.position.z), Vector2(b.end.x, b.end.z), Vector2(b.position.x, b.end.z)])
		for s in f.services:
			if (s.at as Vector2).distance_to(at) < 0.5:
				if Towns.has_piazza(str(s.kind)):
					return
				var solid := PackedVector2Array(f.service_solid(s))
				if solid.size() > 2:
					poly = solid
				break
	if poly.size() < 3:
		return
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	for i in range(floori(box.position.x / 8.0), floori(box.end.x / 8.0) + 1):
		for k in range(floori(box.position.y / 8.0), floori(box.end.y / 8.0) + 1):
			(_near.get_or_add(Vector2i(i, k), []) as Array).append([poly, top])


## The box round all that is drawn of a building, in the world.
static func box_of(n: Node3D) -> AABB:
	var out := AABB(n.global_position, Vector3.ZERO)
	var first := true
	var todo: Array = [n]
	while not todo.is_empty():
		var c: Node = todo.pop_back()
		todo.append_array(c.get_children())
		if c is MeshInstance3D and c.mesh != null and c.visible:
			if c.mesh.get_aabb().size.length() < 0.01:             # (a mesh with nothing in it)
				continue
			var b: AABB = c.global_transform * c.mesh.get_aabb()
			out = b if first else out.merge(b)
			first = false
	return out


func _at(x: float, z: float) -> Vector2:
	var k := Vector2i(roundi(x), roundi(z))
	var v = _tops.get(k)
	if v == null:
		var top := -INF
		for e in _near.get(Vector2i(floori(x / 8.0), floori(z / 8.0)), []):
			if e[1] > top and Geometry2D.is_point_in_polygon(Vector2(x, z), e[0]):
				top = e[1]
		v = Vector2(f.cam.clear_h(k.x, k.y), top)
		_tops[k] = v
	return v


## Is this spot in the open, `by` metres from everything?
func open_at(p: Vector3, by: float) -> bool:
	for d in [Vector2.ZERO, Vector2(by, 0), Vector2(-by, 0), Vector2(0, by), Vector2(0, -by)]:
		var t := _at(p.x + d.x, p.z + d.y)
		if p.y < t.x + 1.2 or p.y < t.y + 0.5:
			return false
	return true


## How far one sees from `eye` towards `to`, as a share of the way (1 = all of it, but for the last `short` metres).
func reach(eye: Vector3, to: Vector3, short := 1.0) -> float:
	var far := eye.distance_to(to)
	var d := (to - eye) / maxf(0.01, far)
	var r := 0.8
	while r < far - short:
		var q := eye + d * r
		var t := _at(q.x, q.z)
		if q.y < t.x - 0.1 or q.y < t.y:
			return r / far
		if q.y > 75.0 and d.y >= 0.0:
			break
		r += 0.7 if r < 25.0 else (1.4 if r < 80.0 else 2.5)
	return 1.0


# ---------------------------------------------------------------- the places to draw from

func _places() -> Array:
	var out := []
	var K: Dictionary = C.town if S.kind == "town" else C.near
	for r in K.far:
		for i in int(K.round):
			var a := TAU * i / float(K.round)
			for up in K.up:
				out.append([a, float(r), float(up)])
	return out


func _try(e: Array) -> void:
	if S.kind == "town":
		var at: Vector2 = Vector2(S.aim.x, S.aim.z) + Vector2.from_angle(e[0]) * (e[1] + float(S.wide) * 0.5)
		_half = stand(Vector3(at.x, maxf(f.cam.clear_h(at.x, at.y), 0.6) + e[2], at.y))      # he stands on the ground, or in a boat
		return
	var K: Dictionary = C.near
	var out := Vector2.from_angle(e[0])
	if out.dot(S.front) < float(S.get("only_front", -2.0)):
		return
	var aim: Vector3 = S.aim
	var lens := float(K.lens)
	var wide := float(S.wide)                                  # half of what has to be in the picture
	var fits := maxf(wide / 1.5, float(S.tall) * 0.62) / tan(deg_to_rad(lens) * 0.5)
	var dist: float = fits * e[1]
	var eye := Vector3(aim.x + out.x * dist, 0.0, aim.z + out.y * dist)
	eye.y = maxf(aim.y + dist * tan(deg_to_rad(e[2])), float(f.cam.clear_h(eye.x, eye.z)) + 1.7)
	if not open_at(eye, 1.5):
		return
	var tilt := rad_to_deg(asin(clampf((eye.y - aim.y) / eye.distance_to(aim), -1.0, 1.0)))
	if tilt < float(K.tilt[0]) or tilt > float(K.tilt[1]):
		return
	var seen := 0.0
	var all := 0.0
	for p in S.points:
		all += p[1]
		if reach(eye, p[0], 0.8) >= 1.0:
			seen += p[1]
	seen /= maxf(all, 0.01)
	if seen < float(K.seen):
		return
	var B := _before(eye, aim, lens)
	var free: float = B[0]
	var behind: float = B[1]
	var good := seen * 1.0 + free * float(K.free) + maxf(0.0, behind) * float(K.behind)
	good -= absf(tilt - float(K.tilt_best)) * float(K.tilt_costs)
	good -= absf(e[1] - float(K.far_best)) * float(K.far_costs)
	if S.front != Vector2.ZERO:                                # a little from the side is better than straight from the front
		var off := absf(out.angle_to(S.front))
		good += float(K.front) * (1.0 - clampf(absf(off - deg_to_rad(32.0)) / deg_to_rad(70.0), 0.0, 1.0))
	found.append({"eye": eye, "aim": aim, "lens": lens, "good": good, "seen": seen, "free": free, "tilt": tilt, "points": S.points})


const LOOKS: Array[Vector2] = [Vector2(-0.55, -0.18), Vector2(-0.28, -0.18), Vector2(0, -0.18), Vector2(0.28, -0.18), Vector2(0.55, -0.18), Vector2(-0.55, 0.05), Vector2(-0.28, 0.05), Vector2(0, 0.05),
	Vector2(0.28, 0.05), Vector2(0.55, 0.05), Vector2(-0.55, 0.22), Vector2(-0.28, 0.22), Vector2(0, 0.22), Vector2(0.28, 0.22), Vector2(0.55, 0.22)]


## What lies before him, to the left and right too, and is it open behind? [0 to 1, 0 to 1]. (`i`: only this one of LOOKS, as its part of the whole.)
func _before(eye: Vector3, aim: Vector3, lens: float, i := -1) -> Array:
	var free := 0.0
	var behind := 0.0
	var b := Basis.looking_at(aim - eye, Vector3.UP)
	var far := eye.distance_to(aim)
	for l in LOOKS if i < 0 else [LOOKS[i]]:
		var d: Vector3 = b * Vector3(l.x * 1.3 * lens / 38.0, l.y * lens / 38.0, -1.0).normalized()
		free += minf(1.0, reach(eye, eye + d * far * 0.6, 0.0) * 0.6 / 0.45) / 15.0
		if l.y > 0.0:
			behind += maxf(0.0, (reach(eye, eye + d * far * 2.5, 0.0) - 0.4) / 0.6 / 10.0)
	return [free, behind]


## The whole town from `eye`: where he looks and how much he takes in, so that it fills his page; still to be judged. {} = not from here.
func stand(eye: Vector3) -> Dictionary:
	var K: Dictionary = C.town
	var mid: Vector3 = S.aim
	if not open_at(eye, 2.0):
		return {}
	var b := Basis.looking_at(mid - eye, Vector3.UP)
	var X := []
	var Y := []
	var Z := []
	for p in S.points:
		var q: Vector3 = b.inverse() * (p[0] - eye)
		if q.z > -12.0:
			return {}                                              # (in the middle of it)
		X.append(q.x / -q.z)
		Y.append(q.y / -q.z)
		Z.append(-q.z)
	for a in [X, Y, Z]:
		a.sort()
	var n := X.size()
	var few := int(n * 0.06)
	var far: float = Z[n / 2]
	var x0: float = X[few] - 5.0 / far
	var x1: float = X[n - 1 - few] + 5.0 / far
	var y0: float = Y[few] - 9.0 / far
	var y1: float = Y[n - 1 - few] + 1.0 / far
	var lens := rad_to_deg(atan(maxf((x1 - x0) / 2.0 / 1.5 / float(K.fills), (y1 - y0) / 2.0 / float(K.fills_up)))) * 2.0
	if lens > float(K.lens[1]):
		return {}
	lens = maxf(lens, float(K.lens[0]))
	var aim := eye + b * Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5 + 0.10 * tan(deg_to_rad(lens) * 0.5), -1.0) * far
	var tilt := rad_to_deg(asin(clampf((eye.y - aim.y) / eye.distance_to(aim), -1.0, 1.0)))
	if tilt < float(K.tilt[0]) or tilt > float(K.tilt[1]):
		return {}
	return {"eye": eye, "aim": aim, "lens": lens, "good": 0.0, "seen": 0.0, "free": 0.0, "behind": 0.0, "tilt": tilt, "points": S.points, "no": 0}


## One more look at a place for the whole town: is this house seen, what lies there? True: judged.
func _judge(T: Dictionary) -> bool:
	var n: int = S.points.size()
	var K: Dictionary = C.town
	var i: int = T.no
	T.no = i + 1
	if i < n:
		T.seen += 1.0 / n if reach(T.eye, S.points[i][0], 3.0) >= 1.0 else 0.0
		return T.seen + float(n - 1 - i) / n < minf(float(K.seen), float(K.again))      # (it can not become enough any more)
	if i < n + LOOKS.size():
		var B := _before(T.eye, T.aim, T.lens, i - n)
		T.free += B[0]
		T.behind += B[1]
		return false
	T.good = T.seen + T.free * float(K.free) + T.behind * float(K.behind) - absf(T.tilt - float(K.tilt_best)) * float(K.tilt_costs) - maxf(0.0, (T.eye as Vector3).distance_to(T.aim) - float(K.far_best)) / 100.0 * float(K.far_costs)
	var sea := 0
	var w := Basis.looking_at(T.aim - T.eye, Vector3.UP).inverse()
	for q in S.sea:                                           # the sea in the picture
		var to: Vector3 = w * (q - T.eye)
		sea += 1 if to.z < 0.0 and absf(to.x / to.z) < tan(deg_to_rad(T.lens) * 0.5) * 1.4 else 0
	T.good += float(K.sea) * sea / maxf(1.0, (S.sea as Array).size())
	return true


# ---------------------------------------------------------------- what is to be drawn

## what: as the book has it ("house:<id>", "thing:<kind>", "town", "town:<id>"). {} = it is not there.
static func subject(field, tid: int, what: String, at) -> Dictionary:
	var k := what.get_slice(":", 0)
	var id := what.substr(what.find(":") + 1) if ":" in what else ""
	if k == "house":
		for h in field.plots.houses:
			if h.kind != "annex" and field.house_id(h) == id:
				return _house(field, h)
		return {}
	if k == "thing" and id == "terrace":
		for w in Terraces.walls:
			if (w.line as PackedVector2Array).has(at):
				return _line(field, w.line, float(w.get("high", 2.4)))
		return {}
	if typeof(at) != TYPE_VECTOR2:
		return {}
	if k == "thing" and id == "stairs":
		return _spot(field, at, 3.0, 3.0)
	if k == "well":
		return _spot(field, at, 4.0, 2.6)
	if k == "thing":
		for n in field.services_node.get_children():
			if n is Node3D and n.has_meta("svc_at") and (n.get_meta("svc_at") as Vector2).distance_to(at) < 0.5 and not n.is_queued_for_deletion():
				var b := box_of(n)
				var ways := {}
				for s in field.services:
					if (s.at as Vector2).distance_to(at) < 0.5:
						ways = s
				var S := _box(b)
				if Towns.has_piazza(id):
					S = _spot(field, at, 9.0, 4.0)
				elif TownBook.cfg.churches.has(id):            # (its door's side)
					var yaw := PlotField.svc_yaw(ways)
					S["front"] = PlotField.door_dir(id, yaw if not is_nan(yaw) else int(ways.get("turn", 0)) * PI * 0.5)
					S["only_front"] = 0.0                      # (never from behind)
				return S
		return {}
	return {}


static func _house(field, h: Dictionary) -> Dictionary:
	var mid: Vector2 = h.get("c", h.m)
	var y: float = field.lane_y_at(h.m)
	var tall := float(maxi(1, int(h.get("floors", 2)))) * 3.0 + 1.5
	var pts := [[Vector3(h.m.x, y + tall * 0.35, h.m.y), 1.5], [Vector3(h.m.x, y + tall * 0.7, h.m.y), 1.0], [Vector3(mid.x, y + tall, mid.y), 0.7]]
	for p in h.poly:
		pts.append([Vector3(p.x, y + tall * 0.75, p.y), 0.4])
	var front := ((h.m as Vector2) - mid).normalized() if mid.distance_to(h.m) > 0.1 else Vector2.ZERO
	return {"kind": "house", "aim": Vector3(mid.x, y + tall * 0.42, mid.y), "wide": maxf(float(h.get("w", 8.0)), float(h.get("d", 8.0))) * 0.5 + 3.0, "tall": tall, "points": pts, "front": front, "sea": []}


static func _box(b: AABB) -> Dictionary:
	var c := b.get_center()
	var pts := [[Vector3(c.x, b.end.y, c.z), 1.0], [c, 0.6]]
	for x in [b.position.x, b.end.x]:
		for z in [b.position.z, b.end.z]:
			pts.append([Vector3(x, b.position.y + b.size.y * 0.6, z), 0.5])
	return {"kind": "thing", "aim": Vector3(c.x, b.position.y + b.size.y * 0.42, c.z), "wide": maxf(b.size.x, b.size.z) * 0.5 + 2.0, "tall": b.size.y, "points": pts, "front": Vector2.ZERO, "sea": []}


static func boat(b: Node3D) -> Dictionary:
	var S := _box(box_of(b))
	S["wide"] = maxf(S.wide + 1.5, 6.0)
	var long := box_of(b)
	var ends: Vector3 = b.global_basis.z.normalized() * maxf(long.size.x, long.size.z) * 0.32
	S["points"] = [[b.global_position + Vector3(0, 1.2, 0), 1.0], [b.global_position + ends + Vector3(0, 1.0, 0), 1.0], [b.global_position - ends + Vector3(0, 1.0, 0), 1.0]]
	return S


static func _spot(field, at: Vector2, r: float, high: float) -> Dictionary:
	var y := maxf(0.0, PlotField.height(at.x, at.y))
	var pts := [[Vector3(at.x, y + 1.0, at.y), 2.0]]
	for i in 6:
		var q := at + Vector2.from_angle(TAU * i / 6.0) * r * 0.7
		pts.append([Vector3(q.x, maxf(0.0, PlotField.height(q.x, q.y)) + 0.6, q.y), 0.4])
	return {"kind": "thing", "aim": Vector3(at.x, y + high * 0.4, at.y), "wide": r, "tall": high, "points": pts, "front": Vector2.ZERO, "sea": []}


static func _line(field, line: PackedVector2Array, high: float) -> Dictionary:
	var box := Rect2(line[0], Vector2.ZERO)
	for p in line:
		box = box.expand(p)
	var m := line.size() / 2                                   # (a wall is seen from below: its line is its foot, the ground behind it lies as high as its top)
	var over := (line[mini(m + 1, line.size() - 1)] - line[maxi(m - 1, 0)]).normalized().orthogonal()
	var front := over if PlotField.height(line[m].x + over.x * 2.5, line[m].y + over.y * 2.5) < PlotField.height(line[m].x - over.x * 2.5, line[m].y - over.y * 2.5) else -over
	var pts := []
	for i in range(0, line.size(), maxi(1, line.size() / 8)):
		var q := line[i] + front * 0.7
		pts.append([Vector3(q.x, PlotField.height(line[i].x, line[i].y) + high * 0.55, q.y), 1.0])
	var c := line[m].lerp(box.get_center(), 0.5)
	return {"kind": "thing", "aim": Vector3(c.x, PlotField.height(line[m].x, line[m].y) + high * 0.5, c.y), "wide": clampf(box.size.length() * 0.45, 6.0, 26.0), "tall": high + 2.0, "points": pts, "front": front,
		"only_front": 0.35, "sea": []}


## The whole town: its houses' heads, and where the sea lies.
static func town(field, tid: int) -> Dictionary:
	var well: Vector2 = Towns.book(tid).at
	var pts := []
	var mid := Vector2.ZERO
	for h in field.plots.houses:
		if h.kind != "annex" and int(Play.home_town.get(field.house_id(h), -1)) == tid:
			var m: Vector2 = h.get("c", h.m)
			pts.append([Vector3(m.x, field.lane_y_at(h.m) + float(h.get("floors", 2)) * 3.0 + 2.4, m.y), 1.0])
			mid += m
	if pts.is_empty():
		return {}
	mid = (mid / pts.size()).lerp(well, 0.35)
	var fars := pts.map(func(p): return Vector2(p[0].x, p[0].z).distance_to(mid))
	fars.sort()
	var wide := clampf(float(fars[int(fars.size() * 0.85)]) + 8.0, float(TownBook.cfg.drawing.town.least), float(TownBook.cfg.drawing.town.most))
	var sea := []
	for i in 24:
		for r in [40.0, 80.0, 120.0]:
			var q: Vector2 = mid + Vector2.from_angle(TAU * i / 24.0) * float(r)
			if PlotField.height(q.x, q.y) < -0.5:
				sea.append(Vector3(q.x, 0.0, q.y))
	var step_ := maxi(1, pts.size() / 60)                      # (sixty are enough to judge by)
	var some := []
	for i in range(0, pts.size(), step_):
		some.append(pts[i])
	return {"kind": "town", "aim": Vector3(mid.x, maxf(2.0, PlotField.height(mid.x, mid.y)) + 3.0, mid.y), "wide": wide, "tall": 14.0, "points": some, "front": Vector2.ZERO, "sea": sea}
