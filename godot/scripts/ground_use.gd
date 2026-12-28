extends RefCounted
## LOOK2 (28 Dec 2026): the ground shows use. Drawing only, no rule knows of it. A second small map beside the trodden ground (GroundCover._wear, which stays what it was for everybody
## who asks it): how much each metre of open ground is used, 0 to 1. Three things make it:
##  - broad: a little everywhere among houses, more round a piazza and a market. There the grass is worn through in patches, and the earth beside a lane is wide;
##    out of town, where nobody goes, the grass comes nearly up to the lane.
##  - spots: before house fronts and doors, where lanes meet, and the short way from a building's door to the lane.
##  - tracks (LOOK2b, the second round, switch use2): trodden ways over the open ground, from a building's door to the nearest other doors, wells and piazzas.
## shaders/field.gdshader paints it (one more look into a small picture, nothing more to draw); the low plants and the grass ask bare_at() and stand where it is green.
## Worked out as a step of its own after a change, a little in each picture, and only round what has changed. Numbers: data/ground.json -> use.
## (Used by preload, without a class_name, so that no checkout has to be imported anew for it.)

var cover                                # the GroundCover
var C := {}
var map := PackedByteArray()             # the same squares as the wear map
var _have := {}                          # what the map was made from: [broad (0), spot (1) or track (2), from, to, full up to, nothing from, how much] -> its squares (Rect2i)
var _size := Vector2i.ZERO
var _lo := Vector2.ZERO
var _tex: ImageTexture
var _both := PackedByteArray()           # what the shader looks into: how much used, and how much of it is a track, square by square
var _forks := []
var _ways := {}                          # LOOK2b: [from, to] -> [what stood near it then, the way found (empty: none)]: looked for again only where that has changed
var _forks_for := 0
var _lanes_now := 0                      # the lanes and piazzas, as one number
# (what the last time took, and how many squares were worked out: cover.use_ms, cover.use_squares)


func _init(cover_) -> void:
	cover = cover_
	C = cover.cfg.use


static func on() -> bool:
	return StoneRun.on("use")


## The second round: tracks, pale dust and darker earth, a ragged edge, small stones. Off: as in v1.512.
static func two() -> bool:
	return StoneRun.on("use2")


## The numbers for the ground's shader, and whether it looks at them at all.
func to_shader() -> void:
	var m: ShaderMaterial = cover.ground_mat
	if m == null:
		return
	m.set_shader_parameter("use_on", (2.0 if two() else 1.0) if on() and _tex != null else 0.0)
	m.set_shader_parameter("use_tex", _tex)
	m.set_shader_parameter("use_rim", Vector2(C.rim[0], C.rim[1]))
	m.set_shader_parameter("use_edge", Vector2(C.edge[0], C.edge[1]))
	m.set_shader_parameter("use_patch", Vector3(C.patch[0], C.patch[1], C.patch[2]))
	m.set_shader_parameter("use_thin", Vector3(C.thin[0], C.thin[1], C.thin[2]))
	m.set_shader_parameter("use_tone", Vector3(C.tone[0], C.tone[1], C.tone[2]))
	m.set_shader_parameter("use_green", Vector3(C.green[0], C.green[1], C.green[2]))
	var T: Dictionary = C.two
	var I: Dictionary = T.isles                              # LOOK23C
	m.set_shader_parameter("use3_isles", Vector4(I.grain, I.from, I.to, I.much))
	m.set_shader_parameter("use3_keep", Vector2(I.keep[0], I.keep[1]))
	for k in T.paint:
		var v = T.paint[k]
		m.set_shader_parameter("use2_" + str(k), v if v is float else (Vector2(v[0], v[1]) if v.size() == 2 else Vector3(v[0], v[1], v[2])))


func work() -> void:
	if not on():
		to_shader()
		return
	var t0 := Time.get_ticks_usec()
	var pace = cover.field.pace
	var me: int = pace.begin("use")
	var mr := PlotField.maps_rect()
	var size := Vector2i(int(mr.size.x), int(mr.size.y))
	var have := _have
	var to := map
	if size != _size or mr.position != _lo or to.is_empty():
		have = {}
		to = PackedByteArray()
		to.resize(size.x * size.y)
		_both = PackedByteArray()
		_both.resize(size.x * size.y * 2)
		_lo = mr.position
	var now := _sources(size)
	if two() and not await _tracks(now, size, pace, me):
		return
	var again: Array[Rect2i] = []                             # where something came or went; what touches is done together
	for part in [[now, have], [have, now]]:
		for s in part[0]:
			if (part[1] as Dictionary).has(s):
				continue
			var r: Rect2i = part[0][s]
			for i in range(again.size() - 1, -1, -1):
				if again[i].intersects(r):
					r = r.merge(again[i])
					again.remove_at(i)
			again.append(r)
	cover.use_squares = 0
	var done := []
	for r in again:
		if pace.over() and await pace.gone("use", me):
			return
		var broad := PackedFloat32Array()
		broad.resize(r.size.x * r.size.y)
		var spot := broad.duplicate()
		var track := broad.duplicate()
		cover.use_squares += broad.size()
		for s: Array in now:
			var q: Rect2i = (now[s] as Rect2i).intersection(r)
			if not q.has_area():
				continue
			if pace.over() and await pace.gone("use", me):
				return
			_lay(s, q, r, broad if s[0] == 0 else (spot if s[0] == 1 else track))
		done.append([r, broad, spot, track])
	var most := float(C.broad_most)
	for d in done:                                            # all at once, so that nobody sees it half done
		var r: Rect2i = d[0]
		var broad: PackedFloat32Array = d[1]
		var spot: PackedFloat32Array = d[2]
		var track: PackedFloat32Array = d[3]
		var k := 0
		for z in range(r.position.y, r.end.y):
			var i := z * size.x + r.position.x
			for x in r.size.x:
				var v := int(maxf(maxf(minf(broad[k], most), spot[k]), track[k]) * 255.0)
				to[i + x] = v
				_both[(i + x) * 2] = v
				_both[(i + x) * 2 + 1] = int(track[k] * 255.0)
				k += 1
	map = to
	_size = size
	_have = now
	if not done.is_empty() or _tex == null:
		var img := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RG8, _both)
		if _tex != null and Vector2i(_tex.get_size()) == size:
			_tex.update(img)
		else:
			_tex = ImageTexture.create_from_image(img)
	to_shader()
	cover.use_ms = (Time.get_ticks_usec() - t0) / 1000.0


## One of the things in the squares `q` of the piece `r`: full up to s[3] metres from its line, nothing from s[4] on.
static func _lay(s: Array, q: Rect2i, r: Rect2i, out: PackedFloat32Array) -> void:
	var a: Vector2 = s[1]
	var ab: Vector2 = (s[2] as Vector2) - a
	var long := maxf(ab.length_squared(), 0.0001)
	var full: float = s[3]
	var none: float = s[4]
	var much: float = s[5]
	var sum: bool = s[0] == 0
	for z in range(q.position.y, q.end.y):
		var k := (z - r.position.y) * r.size.x - r.position.x
		for x in range(q.position.x, q.end.x):
			var p := Vector2(x + 0.5, z + 0.5) - a
			var d := (p - ab * clampf(p.dot(ab) / long, 0.0, 1.0)).length()
			if d >= none:
				continue
			var v := much * (1.0 - smoothstep(full, none, d))
			if sum:
				out[k + x] += v
			elif v > out[k + x]:
				out[k + x] = v


## One thing into the list: [kind, from, to, full, none, how much] -> its squares.
func _put(out: Dictionary, whole: Rect2i, kind: int, a: Vector2, b: Vector2, n: Dictionary) -> void:
	var m := PlotField.map_spot(a)
	if is_inf(m.x):
		return
	var none := float(n.none)
	var from := m - _lo
	var to := from + b - a
	var r := Rect2(from, Vector2.ZERO).expand(to).grow(none)
	var q := Rect2i(Vector2i(r.position.floor()), Vector2i(r.end.ceil()) - Vector2i(r.position.floor())).intersection(whole)
	if q.has_area():
		out[[kind, from, to, float(n.full), none, float(n.much)]] = q


## Everything that wears the ground, but for the tracks: [kind, from, to, full, none, how much] -> its squares. Places in squares of the map.
func _sources(size: Vector2i) -> Dictionary:
	var f = cover.field
	var out := {}
	var whole := Rect2i(Vector2i.ZERO, size)
	for h in f.plots.houses:
		var way: Vector2 = -(h.back as Vector2)
		_put(out, whole, 0, (h.c as Vector2), (h.c as Vector2), C.house)
		_put(out, whole, 1, (h.m as Vector2) + way * float(C.front.away), (h.m as Vector2) + way * float(C.front.away), C.front)
	var half: float = f.plots.half_w
	for s in f.services:
		var kind := str(s.kind)
		var n: Dictionary = C.places.get(kind, {})
		if Towns.has_piazza(kind):
			n = C.places.piazza
		if not n.is_empty():
			_put(out, whole, 0, s.at, s.at, n)
		if not PlotField.whole_building(kind) or s.has("over_water") or s.has("dir") or s.has("site") or s.has("house"):
			continue
		var F := Stands.frame(s)
		var door: Vector2 = (s.at as Vector2) + (F[2] as Vector2) * ((F[0] as Vector2).y + float(C.door.away))
		_put(out, whole, 1, door, door, C.door)
		var to: Dictionary = f.plots.nearest(door)
		if not two() and float(to.dist) > half + 0.5 and float(to.dist) < float(C.way.longest) and not _barred(f, door, to.point):
			_put(out, whole, 1, door, to.point, C.way)
	for p: Vector2 in _where_lanes_meet(f):
		_put(out, whole, 1, p, p, C.fork)
	return out


## LOOK2b: the trodden ways. From each placed building's door to the lane, and to the nearest few other doors, wells and piazzas, where the ground between is open and not steep.
## They bend a little, always the same way for the same two places. False: broken off.
func _tracks(out: Dictionary, size: Vector2i, pace, me: int) -> bool:
	var f = cover.field
	var T: Dictionary = C.two.track
	var whole := Rect2i(Vector2i.ZERO, size)
	var half: float = f.plots.half_w
	var doors := []
	var said := [0, 0]                                        # (for the check: laid, no way found)
	var ends := []                                            # [where, how far out from it the way ends]
	for s in f.services:
		var kind := str(s.kind)
		if s.has("over_water") or s.has("site") or s.has("house"):
			continue
		if Towns.has_piazza(kind):
			ends.append([s.at, float(T.piazza)])
		elif PlotField.whole_building(kind) and not s.has("dir"):
			var F := Stands.frame(s)
			var door: Vector2 = (s.at as Vector2) + (F[2] as Vector2) * ((F[0] as Vector2).y + float(C.door.away))
			var out_of: Vector2 = door + (F[2] as Vector2) * float(T.out)      # a few steps straight out, clear of its own walls
			doors.append([door, out_of])
			ends.append([out_of, 0.0])
		elif T.also.has(kind):
			ends.append([s.at, float(T.also[kind])])
	var longest := float(T.longest)
	var solids := []                                          # [middle, outline]
	for h in f.plots.houses:
		solids.append([h.m, PackedVector2Array(h.poly)])
	for s in f.services:
		if PlotField.whole_building(str(s.kind)):
			solids.append([s.at, PackedVector2Array(PlotField.service_solid(s))])
	for s in solids:                                          # and how far it reaches
		var box := Rect2(s[1][0], Vector2.ZERO)
		for p: Vector2 in s[1]:
			box = box.expand(p)
		s.append(box)
	_lanes_now = hash([f.plots.lines.map(func(l): return l.pts), half, f.services.filter(func(s): return Towns.has_piazza(str(s.kind))).map(func(s): return s.at)])
	var made := {}
	var kept := {}
	for D in doors:
		if pace.over() and await pace.gone("use", me):
			return false
		var a: Vector2 = D[1]
		_put(out, whole, 2, D[0], a, T)
		var near := []
		for s in solids:
			if (s[0] as Vector2).distance_squared_to(a) < (longest + 10.0) * (longest + 10.0):
				near.append(s)
		var to: Dictionary = f.plots.nearest(a)
		if float(to.dist) > half + 0.5 and float(to.dist) < longest:
			if pace.over() and await pace.gone("use", me):
				return false
			var got = await _track(out, whole, a, to.point, T, near, kept, pace, me)
			if got == null:
				return false
			said[0] += 1 if got else 0
		var by := []
		for e in ends:
			var d := (e[0] as Vector2).distance_to(a) - float(e[1])
			if d > 3.0 and d < longest:
				by.append([d, e])
		by.sort_custom(func(x, y): return x[0] < y[0])
		var n := 0
		for x in by.slice(0, int(T.look_at)):
			if pace.over() and await pace.gone("use", me):
				return false
			var b: Vector2 = (x[1][0] as Vector2).move_toward(a, float(x[1][1]))
			var key := [a, b] if a < b else [b, a]
			if not made.has(key):
				var got = await _track(out, whole, key[0], key[1], T, near, kept, pace, me)
				if got == null:
					return false
				made[key] = got
				said[0 if made[key] else 1] += 1
			if made[key]:
				n += 1
				if n >= int(T.how_many):
					break
	_ways = kept
	cover.use_ways = said
	return true


## Is there a way between the two (null: broken off)? It goes into the list.
func _track(out: Dictionary, whole: Rect2i, a: Vector2, b: Vector2, T: Dictionary, near: Array, kept: Dictionary, pace, me: int) -> Variant:
	var room := Rect2(a, Vector2.ZERO).expand(b).grow(float(T.reach))
	var by := []
	for s in near:
		if room.intersects(s[2]):
			by.append(s)
	var stood := hash([by.map(func(s): return s[1]), _lanes_now, Terraces.walls.map(func(w): return [w.id, w.crop])])
	var had: Array = _ways.get([a, b], [])
	if had.is_empty() or had[0] != stood:
		var found = await _find(a, b, T, by, pace, me)
		if found == null:
			return null
		had = [stood, found]
	kept[[a, b]] = had
	var line: PackedVector2Array = had[1]
	for i in line.size() - 1:
		_put(out, whole, 2, line[i], line[i + 1], T)
	return not line.is_empty()


## One way: nearly straight if that goes, else in a bow round what is in between, the smallest that is clear of walls, yards, steep ground and the beach. Empty: none is. Null: broken off.
func _find(a: Vector2, b: Vector2, T: Dictionary, near: Array, pace, me: int) -> Variant:
	var f = cover.field
	var long := a.distance_to(b)
	var luck := float(posmod(hash([a.round(), b.round()]), 200)) / 100.0 - 1.0
	var across := (b - a).orthogonal().normalized()
	var n := clampi(int(long / 2.5), 1, 12)
	if _hard_going(f, PackedVector2Array([a]), 1.0) or _hard_going(f, PackedVector2Array([b]), 1.0):
		return PackedVector2Array()
	for bow: Array in T.bows:                                 # how far out it is pulled after a third and after two thirds of the way
		if maxf(absf(bow[0]), absf(bow[1])) > long * 0.9 + 1.0:
			continue
		if pace.over() and await pace.gone("use", me):
			return null
		var one := a.lerp(b, 0.33) + across * (float(bow[0]) + luck * float(T.bend) * long)
		var two_ := a.lerp(b, 0.67) + across * (float(bow[1]) + luck * float(T.bend) * long)
		var line := PackedVector2Array()
		var box := Rect2(a, Vector2.ZERO)
		for i in n + 1:
			var t := float(i) / n
			line.append(a.bezier_interpolate(one, two_, b, t))
			box = box.expand(line[i])
		if near.any(func(s: Array) -> bool: return box.intersects(s[2]) and not Geometry2D.intersect_polyline_with_polygon(line, s[1]).is_empty()) or _hard_going(f, line, float(T.steep)):
			continue
		if not _among(f, line, near, float(T.beside)):
			continue
		return line
	return PackedVector2Array()


## Does it stay among the town's things all the way: no point farther than `most` metres from every building, lane, piazza or dug yard? (The open hill stays bare of tracks.)
static func _among(f, line: PackedVector2Array, near: Array, most: float) -> bool:
	for p in line:
		if float(f.plots.nearest(p).dist) - float(f.plots.half_w) <= most:
			continue
		if near.any(func(s: Array) -> bool:
				if not (s[2] as Rect2).grow(most).has_point(p):
					return false
				var o: PackedVector2Array = s[1]
				for i in o.size():
					if Geometry2D.get_closest_point_to_segment(p, o[i], o[(i + 1) % o.size()]).distance_to(p) <= most:
						return true
				return false):
			continue
		if f.services.any(func(s) -> bool: return Towns.has_piazza(str(s.kind)) and (Towns.on_piazza(s.at, p) or Towns.on_piazza(s.at, p.move_toward(s.at, most)))):
			continue
		var yard := false
		for k in 16:
			yard = yard or f.cut_at(p + Vector2.from_angle(k * TAU / 8.0) * most * (0.5 if k < 8 else 1.0))
		if not yard:
			return false
	return true


## Does it rise or fall too much to walk there, lie on the beach, in a dug yard or on a worked terrace (vines)?
static func _hard_going(f, line: PackedVector2Array, most: float) -> bool:
	var was := NAN
	for i in line.size():
		var p := line[i]
		var y := PlotField.height(p.x, p.y)
		if y < 1.3 or f.cut_at(p) or PlotField.valley_parts(p.x, p.y).y > 0.3 or (Terraces.some and Terraces.planted_at(p)) or (i > 0 and absf(y - was) > most * p.distance_to(line[i - 1])):
			return true
		was = y
	return false


## Is a house or another building in the way?
static func _barred(f, a: Vector2, b: Vector2) -> bool:
	var line := PackedVector2Array([a, b])
	for h in f.plots.houses:
		if (h.m as Vector2).distance_to(a) < 30.0 and not Geometry2D.intersect_polyline_with_polygon(line, PackedVector2Array(h.poly)).is_empty():
			return true
	for s in f.services:
		if (s.at as Vector2).distance_to(a) < 30.0 and PlotField.whole_building(str(s.kind)) and not Geometry2D.intersect_polyline_with_polygon(line, PackedVector2Array(PlotField.service_solid(s))).is_empty():
			return true
	return false


## The ends of lanes that lie on another lane.
func _where_lanes_meet(f) -> Array:
	var lines: Array = f.plots.lines
	var key := hash([lines.map(func(l): return l.pts), f.plots.half_w])
	if key == _forks_for:
		return _forks
	_forks_for = key
	_forks = []
	var near: float = f.plots.half_w + 0.6
	for i in lines.size():
		var pts: PackedVector2Array = lines[i].pts
		for e: Vector2 in ([pts[0], pts[-1]] if pts.size() > 1 else []):
			if _forks.any(func(p: Vector2) -> bool: return p.distance_to(e) < 1.5):
				continue
			for j in lines.size():
				if j == i:
					continue
				var q: PackedVector2Array = lines[j].pts
				var on_it := false
				for k in q.size() - 1:
					if Geometry2D.get_closest_point_to_segment(e, q[k], q[k + 1]).distance_to(e) < near:
						on_it = true
						break
				if on_it:
					_forks.append(e)
					break
	return _forks


# ---------------------------------------------------------------- asked by the plants and the grass

func at(p: Vector2) -> float:
	var m := PlotField.map_spot(p) - _lo
	if not (m.x >= 0.0 and m.y >= 0.0 and m.x < _size.x and m.y < _size.y) or map.is_empty():
		return 0.0
	return map[int(m.y) * _size.x + int(m.x)] / 255.0


## How bare the ground is painted here, 0 grass to 1 all earth: the same reckoning as shaders/field.gdshader (but for its finest grain).
func bare_at(p: Vector2) -> float:
	var u := at(p)
	var w := maxf(cover.wear_at(p) * lerpf(float(C.rim[0]), float(C.rim[1]), smoothstep(0.0, 0.5, u)), u)
	if w <= 0.0:
		return 0.0
	var n: float = (cover._noise_at(p.x * 0.09 + 0.37, p.y * 0.09 + 0.11) - 0.5) * float(C.patch[0]) + (cover._noise_at(p.x * 0.011, p.y * 0.011) - 0.5) * float(C.patch[1])
	var edge: Array = C.two.paint.edge if two() else C.edge
	if two():                                                 # LOOK23C: islands of grass
		var I: Dictionary = C.two.isles
		var free := (1.0 - smoothstep(float(I.keep[0]), float(I.keep[1]), maxf(u, cover.wear_at(p)))) * (1.0 - smoothstep(0.05, 0.3, track_at(p)))
		if free > 0.0:
			n -= smoothstep(float(I.from), float(I.to), cover._noise_at(p.x * float(I.grain) + 0.23, p.y * float(I.grain) + 0.47)) * float(I.much) * free
	return smoothstep(float(edge[0]), float(edge[1]), w + n * minf(1.0, w * 3.0))


## How much of a track lies here, 0 to 1.
func track_at(p: Vector2) -> float:
	var m := PlotField.map_spot(p) - _lo
	if not (m.x >= 0.0 and m.y >= 0.0 and m.x < _size.x and m.y < _size.y) or _both.is_empty():
		return 0.0
	return _both[(int(m.y) * _size.x + int(m.x)) * 2 + 1] / 255.0


## LOOK23C: may a clump of grass beside worn earth be a low tuft here: in groups, off the tracks, clear of lanes, houses and yards?
func tuft_at(p: Vector2, size: float) -> bool:
	var T: Dictionary = C.two.tufts
	return cover._noise_at(p.x * 0.23 + 0.41, p.y * 0.23 + 0.09) > float(T.patch) and at(p) > 0.03 and track_at(p) < 0.25 and cover._room(p, size * float(T.free), 0.8)
