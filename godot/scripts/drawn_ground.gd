class_name DrawnGround
extends RefCounted
## D4 (plots, checks and cliffs run): the height of the ground as it is DRAWN. PlotField.height is the ground the rules know. What he sees
## differs from it: it is made of triangles a metre wide, and under and beside the cliffs' rock it gives way by up to 24 m
## (shaders/field.gdshader), except where the town stands (shaders/cliff_gone.gdshaderinc). Plants, stones and trees stand on this one.
## Drawing only: no rule may ask here.

const SINK := 24.0                       # metres, as in field.gdshader
const BLOCK := 8                         # metres: the map of the cliffs is looked through in squares of this size first
const TOWN := 16                         # and the maps of the town in squares of this


## One island's grid: a point every metre.
class Isle:
	var at := Vector2.ZERO
	var half := 0.0
	var n := 0
	var top: PackedFloat32Array          # height at each point before the ground gives way (as main.gd builds it)
	var h: PackedFloat32Array            # the two it is made of: the smooth hill, and how much it is terraced
	var tw: PackedFloat32Array
	var rock: PackedByteArray            # Cliffs.rock_map: how much is covered by rock, then how far the ground gives way
	var sunk: PackedFloat32Array         # how far each point has given way (-1: not asked yet)
	var cliffs := {}                     # square of BLOCK metres -> may the ground give way in it, or just beside it?
	var bare: PackedFloat32Array         # K7: `top` without the player's terraces
	var own := {}                        # K7: the squares the player's terraces change (Terraces.of_isle; the same dictionary)
	var steps := {}                      # corner * 2 + which triangle -> the pieces of a terraced one, three corners each


static var _isles := {}                  # number of the island (Island.isles) -> Isle
static var _land := ""
static var gives := false                # does the ground give way at all? (cliffs of solid rock, and shown)
# the town, as the shader is told
static var _wear: PackedByteArray
static var _wear_w := 0
static var _wear_h := 0
static var _cut: PackedByteArray
static var _cut_w := 0
static var _cut_h := 0
static var _works: PackedByteArray
static var _works_w := 0
static var _works_h := 0
static var _lo := Vector2.ZERO
static var _size := Vector2.ONE
static var _clear := 0.7
static var _was := []                    # copies of the three maps as they were when _busy was found out
static var _busy := {}                   # square of TOWN metres -> is anything built or trodden in or just beside it?


## main.gd hands over what it has worked out for the ground's triangles, so that it need not be done twice.
static func know(k: int, top: PackedFloat32Array, rock: PackedByteArray, bare := PackedFloat32Array()) -> void:      # (bare: K7, when it is another)
	if k == 0:
		_isles = {}
	_land = PlotField.land
	var s: Dictionary = Island.isles[k]
	var g := Isle.new()
	g.at = s.get("at", Vector2.ZERO) if k > 0 else Vector2.ZERO
	g.half = Island.half if k == 0 else float(s.half)
	g.n = Island.n if k == 0 else int(s.n)
	g.h = Island.h if k == 0 else s.h
	g.tw = Island.tw if k == 0 else s.tw
	g.top = top
	g.rock = rock
	g.own = Terraces.of_isle(k)
	g.bare = bare if not bare.is_empty() else top
	_isles[k] = g
	_forget(g)


## K7: the player has built a wall or taken one away, and the ground is drawn anew: its heights at the points of the grid.
static func raised(k: int, top: PackedFloat32Array) -> void:
	if _isles.has(k):
		_isles[k].top = top


static func _forget(g: Isle) -> void:
	if g.rock.is_empty():
		return
	g.sunk.resize(g.n * g.n)
	g.sunk.fill(-1.0)


## The town has changed: these are the maps the shader has now (the trodden ground, the dug-out ground, what is placed).
static func town(cover: GroundCover) -> void:
	gives = Cliffs.on() and Cliffs.solid()
	var r := PlotField.maps_rect()
	maps(r, cover._wear, cover._cells, cover._cells_z, cover.field.cut, int(r.size.x / PlotField.CUT_CELL), int(r.size.y / PlotField.CUT_CELL), Cliffs._works, int(r.size.x), int(r.size.y))


static func maps(r: Rect2, wear: PackedByteArray, ww: int, wh: int, cut: PackedByteArray, cw: int, ch: int, works: PackedByteArray, kw: int, kh: int) -> void:
	var same := _lo == r.position and _size == r.size
	_lo = r.position
	_size = r.size
	_wear = wear if wear.size() == ww * wh else PackedByteArray()
	_wear_w = ww
	_wear_h = wh
	_cut = cut if cut.size() == cw * ch else PackedByteArray()
	_cut_w = cw
	_cut_h = ch
	_works = works if works.size() == kw * kh * 2 else PackedByteArray()
	_works_w = kw
	_works_h = kh
	_clear = float(Cliffs.S().look.clear)
	_changed(same)
	for k in _isles:
		_forget(_isles[k])


## What was found out about the squares of the town is kept for the strips (TOWN metres, all the way across) whose maps are as they were.
static func _changed(same: bool) -> void:
	var now := [_wear, _cut, _works]
	if not same or _was.size() != 3 or range(3).any(func(i: int) -> bool: return _was[i].size() != now[i].size()):
		_busy = {}
		_was = now.map(func(a: PackedByteArray) -> PackedByteArray: return a.duplicate())
		return
	var strips := {}
	for i in 3:
		if _was[i] == now[i]:
			continue
		var n := ceili(_size.y / TOWN)
		var all: int = now[i].size()
		var w := all / int([_wear_h, _cut_h, _works_h][i])
		for j in n:
			var from := floori(float(all / w) * j * TOWN / _size.y) * w
			var to := mini(ceili(float(all / w) * (j + 1) * TOWN / _size.y) * w, all)
			if _was[i].slice(from, to) != now[i].slice(from, to):
				for d in [-1, 0, 1]:                                 # a square also looks 5 m past its own sides
					strips[j + d] = true
		_was[i] = now[i].duplicate()
	if not strips.is_empty():
		for b in _busy.keys():
			if strips.has(b.y):
				_busy.erase(b)


## The island's grid a spot lies on (null: open sea, or a test ground).
static func isle(p: Vector2) -> Isle:
	if _land != PlotField.land or _isles.is_empty():
		if PlotField.land != "island" or not Island.ready():
			return null
		_all()
	return _isles.get(Island.which_at(p))


## Where main.gd has drawn nothing (the rule tests): the same worked out here.
static func _all() -> void:
	for k in Island.isles.size():
		var s: Dictionary = Island.isles[k]
		var h: PackedFloat32Array = Island.h if k == 0 else s.h
		var tw: PackedFloat32Array = Island.tw if k == 0 else s.tw
		PlotField.valley_parts(0.0, 0.0)                      # (so that its numbers are read)
		var top := PackedFloat32Array()
		top.resize(h.size())
		for i in h.size():
			top[i] = PlotField.terraced(h[i], tw[i])
		var plain := top.duplicate()
		TerraceView.lift_corners(top, h, Island.n if k == 0 else int(s.n), Terraces.of_isle(k), Terraces.of_isle(k))
		know(k, top, Cliffs.rock_map(str(s.name), Island.n if k == 0 else int(s.n)), plain)


## The ground as drawn at a spot: x its height, y how steep it is there (metres down for a metre along), z how far it has given way, w how
## much of it is under the cliffs' rock (0 to 1).
static func at(p: Vector2) -> Vector4:
	var g := isle(p)
	if g == null:
		return Vector4(PlotField.height(p.x, p.y), 0.0, 0.0, 0.0)
	return on_grid(g, p.x - g.at.x + g.half, p.y - g.at.y + g.half)


## How high the ground is drawn where it gives way nowhere. (x + z of at() is the same but for the last figure, and that one hangs on how far it has given way just then: a mesh made by it
## was another one after the ground beside it was trodden, FS1.)
static func whole(p: Vector2) -> float:
	var g := isle(p)
	return PlotField.height(p.x, p.y) if g == null else on_grid(g, p.x - g.at.x + g.half, p.y - g.at.y + g.half, false, true).x


## K7: the same as if the player had never built a terrace (what grows on the hill is strewn over that one: a wall moves nothing anywhere else).
static func at_bare(p: Vector2) -> Vector4:
	var g := isle(p)
	return at(p) if g == null else on_grid(g, p.x - g.at.x + g.half, p.y - g.at.y + g.half, true)


## The same for a spot counted from the grid's first corner.
static func on_grid(g: Isle, fx: float, fz: float, bare := false, whole := false) -> Vector4:
	var ix := clampi(int(fx), 0, g.n - 2)
	var iz := clampi(int(fz), 0, g.n - 2)
	var u := fx - ix
	var v := fz - iz
	var k := iz * g.n + ix
	var n := g.n
	var m := k + 1 if u >= v else k + n                       # the corner this triangle has for itself; it shares k and k + n + 1 with the other
	var tops := g.bare if bare else g.top
	if not bare and Terraces.some and g.own.has(k):
		var hill := Terraces._tri(g.h, k, n, u, v)
		var slope := Vector2(g.h[k + 1] - g.h[k], g.h[k + n + 1] - g.h[k + 1]).length() if u >= v else Vector2(g.h[k + n + 1] - g.h[k + n], g.h[k + n] - g.h[k]).length()
		for b in g.own[k]:                                     # (exactly as main.gd _own_terrace cuts it)
			if hill > b[0] and hill < b[0] + Terraces.H:
				var w := Terraces.full(b[1], u, v)
				return Vector4(Terraces.lift(hill, b[0], w), slope * (lerpf(1.0, Terraces.H / Terraces.LEAN, w) if hill < b[0] + Terraces.LEAN else 1.0 - w), 0.0, 0.0)
		return Vector4(hill, slope, 0.0, 0.0)
	if g.tw[k] > 0.0 or g.tw[k + 1] > 0.0 or g.tw[k + n] > 0.0 or g.tw[k + n + 1] > 0.0:
		return _stepped(g, k, u, v)
	var a := tops[k]
	var b := tops[m]
	var c := tops[k + n + 1]
	var wa := 1.0 - maxf(u, v)
	var wc := minf(u, v)
	var wb := 1.0 - wa - wc
	var sunk := 0.0
	var under := 0.0
	if gives and not whole and not g.rock.is_empty():
		var nn := n * n
		if g.rock[nn + k] | g.rock[nn + m] | g.rock[nn + k + n + 1]:
			var da := drop(g, k)
			var db := drop(g, m)
			var dc := drop(g, k + n + 1)
			a -= da
			b -= db
			c -= dc
			sunk = da * wa + db * wb + dc * wc
			under = (g.rock[k] * wa + g.rock[m] * wb + g.rock[k + n + 1] * wc) / 255.0
	return Vector4(a * wa + b * wb + c * wc, Vector2(b - a, c - b).length(), sunk, under)


## How far a corner of the grid has given way, metres.
static func drop(g: Isle, k: int) -> float:
	if not gives or g.rock.is_empty():
		return 0.0
	var by := g.rock[g.n * g.n + k]
	if by == 0:
		return 0.0
	var s := g.sunk[k]
	if s < 0.0:
		s = by / 255.0 * SINK * (1.0 - gone(Vector2(k % g.n, k / g.n) + g.at - Vector2(g.half, g.half), g.top[k]))
		g.sunk[k] = s
	return s


## A square of grass at once (HillGrass): the heights of its m x m corners as drawn, how many corners of each of its metre squares have given way
## (and UNDER more for each of them that lies under the rock; empty: none), and how much each corner is terraced (empty: not at all).
const UNDER := 16
static func square(x0: float, z0: float, m: int) -> Array:
	var hs := PackedFloat32Array()
	hs.resize(m * m)
	var near := PackedByteArray()
	var g := isle(Vector2(x0 + m * 0.5, z0 + m * 0.5))
	if g == null:
		for iz in m:
			for ix in m:
				hs[iz * m + ix] = PlotField.height(x0 + ix, z0 + iz)
		return [hs, near, PackedFloat32Array()]
	var ax := int(x0 - g.at.x + g.half)
	var az := int(z0 - g.at.y + g.half)
	var a := clampi(ax - 1, 0, g.n - 1)
	var b := clampi(ax + m, 0, g.n - 1)
	var stepped := false
	for iz in m:
		var row := clampi(az + iz, 0, g.n - 1) * g.n
		for ix in m:
			hs[iz * m + ix] = g.top[row + clampi(ax + ix, 0, g.n - 1)]
		if not stepped:
			var t := g.tw.slice(row + a, row + b + 1)
			stepped = t.count(0.0) < t.size()
	var tw := PackedFloat32Array()
	if stepped:
		tw.resize(m * m)
		for iz in m:
			for ix in m:
				tw[iz * m + ix] = g.tw[clampi(az + iz, 0, g.n - 1) * g.n + clampi(ax + ix, 0, g.n - 1)]
	if gives and not g.rock.is_empty():
		var nn := g.n * g.n
		var full := int(float(Cliffs.S().plants.under_rock) * 255.0)
		for iz in range(0, m):
			var r := nn + clampi(az + iz, 0, g.n - 1) * g.n
			var row := g.rock.slice(r + a, r + b + 1)
			if row.count(0) == row.size():
				continue
			if near.is_empty():
				near.resize(m * m)
			for ix in m:
				var c := r - nn + clampi(ax + ix, 0, g.n - 1)
				if g.rock[nn + c] == 0:
					continue
				var d := g.sunk[c]
				if d < 0.0:
					d = drop(g, c)
				if d <= 0.0:
					continue
				var k := iz * m + ix
				hs[k] -= d
				var by := 1 + UNDER if d > 0.05 and g.rock[c] > full else 1
				near[k] += by                                     # the four squares round this corner
				if ix > 0:
					near[k - 1] += by
				if iz > 0:
					near[k - m] += by
					if ix > 0:
						near[k - m - 1] += by
	return [hs, near, tw]


## May the ground give way anywhere within `far` metres of here? (By the cliffs alone, whatever the town has done.)
static func near_cliff(p: Vector2, far: float) -> bool:
	var g := isle(p)
	if g == null or g.rock.is_empty():
		return false
	var b := Vector2i(int(p.x - g.at.x + g.half) / BLOCK, int(p.y - g.at.y + g.half) / BLOCK)
	var any = g.cliffs.get(b)
	if any == null:                                           # most of an island is nowhere near one: looked up once for each square
		any = _gives_in(g, b.x * BLOCK - 2, b.y * BLOCK - 2, BLOCK + 5, BLOCK + 5)
		g.cliffs[b] = any
	if not any and far <= 2.0:
		return false
	var x := floori(p.x - g.at.x + g.half - far)
	var z := floori(p.y - g.at.y + g.half - far)
	return _gives_in(g, x, z, floori(p.x - g.at.x + g.half + far) + 2 - x, floori(p.y - g.at.y + g.half + far) + 2 - z)


## May the ground give way at any of these w x d corners?
static func _gives_in(g: Isle, x: int, z: int, w: int, d: int) -> bool:
	var x0 := clampi(x, 0, g.n - 1)
	var x1 := clampi(x + w, 0, g.n)
	for iz in range(clampi(z, 0, g.n - 1), clampi(z + d, 0, g.n)):
		var r := g.n * g.n + iz * g.n
		var row := g.rock.slice(r + x0, r + x1)
		if row.count(0) < row.size():
			return true
	return false


## The square of the town a spot lies in, and whether anything is built or trodden in it or within a few metres, so that how far the ground gives
## way there may be the town's doing: for those who ask about the same spots again and again.
static func block(p: Vector2) -> Vector2i:
	var s := PlotField.map_spot(p) - _lo
	return Vector2i(1 << 20, 0) if is_inf(s.x) else Vector2i(floori(s.x / TOWN), floori(s.y / TOWN))


static func busy(b: Vector2i) -> bool:
	var was = _busy.get(b)
	return was if was != null else _busy_at(Vector2(b) * TOWN) if b.x < 1 << 20 else true


static func _busy_at(s: Vector2) -> bool:
	var b := Vector2i(floori(s.x / TOWN), floori(s.y / TOWN))
	var busy = _busy.get(b)
	if busy == null:
		busy = _any(b)
		_busy[b] = busy
	return busy


## May something that keeps to ground no steeper than `limit` (1 less the upward part of the ground's direction, as each plant counts it)
## stand here? Asked over `far` metres each way too, so that nothing wide sticks out over an edge.
static func holds(p: Vector2, here: Vector4, limit: float, far: float) -> bool:
	if here.z <= 0.0 and here.w <= 0.0 and not near_cliff(p, far):
		return true
	if here.z > 0.05 and here.w > float(Cliffs.S().plants.under_rock):      # under the rock: nobody sees it
		return false
	if here.z > 0.0 and steep(here.y) > limit:
		return false
	var e := at(p + Vector2(far, 0))
	var w := at(p - Vector2(far, 0))
	var s := at(p + Vector2(0, far))
	var n := at(p - Vector2(0, far))
	if maxf(here.z, maxf(maxf(e.z, w.z), maxf(s.z, n.z))) <= 0.0:           # nothing gives way here: it was asked the rules' ground, as ever
		return true
	return steep(Vector2(e.x - w.x, s.x - n.x).length() / (2.0 * far)) <= limit


static func steep(slope: float) -> float:
	return 1.0 - 1.0 / sqrt(1.0 + slope * slope)


# ---------------------------------------------------------------- terraced ground

## A terraced triangle is cut into level strips and banks (main.gd _terrace_tri): the piece this spot lies on.
static func _stepped(g: Isle, k: int, u: float, v: float) -> Vector4:
	var key := k * 2 + (0 if u >= v else 1)
	if not g.steps.has(key):
		g.steps[key] = _pieces(g, k, u >= v)
	var t: PackedVector3Array = g.steps[key]
	var p := Vector2(u, v)
	var best := -INF
	var out := Vector4(g.top[k], 0.0, 0.0, 0.0)
	for i in range(0, t.size(), 3):
		var a := t[i]
		var b := t[i + 1]
		var c := t[i + 2]
		var e := Vector2(b.x - a.x, b.z - a.z)
		var f := Vector2(c.x - a.x, c.z - a.z)
		var area := e.cross(f)
		if absf(area) < 1e-9:
			continue
		var q := p - Vector2(a.x, a.z)
		var wb := q.cross(f) / area
		var wc := e.cross(q) / area
		var inside := minf(minf(wb, wc), 1.0 - wb - wc)       # under 0: outside, by a hair where two pieces meet
		if inside > best:
			best = inside
			var gx := ((b.y - a.y) * f.y - (c.y - a.y) * e.y) / area
			var gz := ((c.y - a.y) * e.x - (b.y - a.y) * f.x) / area
			out = Vector4(a.y + (b.y - a.y) * wb + (c.y - a.y) * wc, Vector2(gx, gz).length(), 0.0, 0.0)
			if inside >= 0.0:
				break
	return out


static func _pieces(g: Isle, k: int, first: bool) -> PackedVector3Array:
	var st: float = PlotField.V.terrace_step
	var wf: float = PlotField.V.wall_from
	var tri := []                                             # each corner: x, z in the square, its height in steps, how much it is terraced
	for c in [[0, 0], [1, 0], [1, 1]] if first else [[0, 0], [1, 1], [0, 1]]:
		var kk: int = k + int(c[0]) + int(c[1]) * g.n
		tri.append(Vector4(c[0], c[1], g.h[kk] / st, g.tw[kk]))
	var out := PackedVector3Array()
	for j in range(floori(minf(minf(tri[0].z, tri[1].z), tri[2].z)), floori(maxf(maxf(tri[0].z, tri[1].z), tri[2].z)) + 1):
		for band in [[float(j), j + wf], [j + wf, j + 1.0]]:
			var poly := _clip(_clip(tri, band[0], 1.0), band[1], -1.0)
			for i in range(1, poly.size() - 1):
				for q: Vector4 in [poly[0], poly[i], poly[i + 1]]:
					out.append(Vector3(q.x, PlotField.terraced(q.z * st, q.w), q.y))
	return out


static func _clip(poly: Array, level: float, side: float) -> Array:
	var out := []
	for i in poly.size():
		var a: Vector4 = poly[i]
		var b: Vector4 = poly[(i + 1) % poly.size()]
		var da := side * (a.z - level)
		var db := side * (b.z - level)
		if da >= 0.0:
			out.append(a)
		if (da > 0.0 and db < 0.0) or (da < 0.0 and db > 0.0):
			var q := a.lerp(b, da / (da - db))
			q.z = level
			out.append(q)
	return out


# ---------------------------------------------------------------- shaders/cliff_gone.gdshaderinc, for the processor

## 0: the rock stays and the ground has given way to it, 1: people have trodden or built here and the ground stands.
static func gone(p: Vector2, y: float) -> float:
	var s := PlotField.map_spot(p)
	if is_inf(s.x):
		return 0.0
	s -= _lo
	if not _busy_at(s):
		return 0.0
	var worn := 0.0
	var cut := 0.0
	for i in 5:
		var q := s
		if i > 0:
			q += Vector2(_clear if i < 3 else -_clear, _clear if (i & 1) == 0 else -_clear)
		worn = maxf(worn, _read(_wear, _wear_w, _wear_h, q / _size, 1, 0))
		if cut < 0.05:
			cut = maxf(cut, _read(_cut, _cut_w, _cut_h, q / _size, 1, 0))
	cut = maxf(cut, maxf(_read(_works, _works_w, _works_h, s / _size, 2, 1), _read(_works, _works_w, _works_h, s / _size, 2, 0) if y < 4.5 else 0.0) - 0.3)
	return maxf(smoothstep(0.12, 0.4, worn), 1.0 if cut >= 0.05 else 0.0)


## A map read as the graphics card reads it: between the middles of its four nearest squares.
static func _read(map: PackedByteArray, w: int, h: int, uv: Vector2, each: int, which: int) -> float:
	if map.is_empty():
		return 0.0
	var x := uv.x * w - 0.5
	var y := uv.y * h - 0.5
	var ix := floori(x)
	var iy := floori(y)
	var x0 := clampi(ix, 0, w - 1)
	var x1 := clampi(ix + 1, 0, w - 1)
	var y0 := clampi(iy, 0, h - 1) * w
	var y1 := clampi(iy + 1, 0, h - 1) * w
	return lerpf(lerpf(map[(y0 + x0) * each + which], map[(y0 + x1) * each + which], x - ix), lerpf(map[(y1 + x0) * each + which], map[(y1 + x1) * each + which], x - ix), y - iy) / 255.0


## Is anything at all built or trodden in this square of the maps, or within 5 m of it?
static func _any(b: Vector2i) -> bool:
	for m in [[_wear, _wear_w, _wear_h, 1, 1], [_cut, _cut_w, _cut_h, 1, 3], [_works, _works_w, _works_h, 2, 1]]:      # (the dug-out ground is kept in squares of 25 cm: every third row will do)
		var map: PackedByteArray = m[0]
		if map.is_empty():
			continue
		var w: int = m[1]
		var per := Vector2(w / _size.x, int(m[2]) / _size.y)
		var x0 := clampi(floori((b.x * TOWN - 5) * per.x), 0, w)
		var x1 := clampi(ceili((b.x * TOWN + TOWN + 5) * per.x), 0, w)
		for iy in range(clampi(floori((b.y * TOWN - 5) * per.y), 0, int(m[2])), clampi(ceili((b.y * TOWN + TOWN + 5) * per.y), 0, int(m[2])), int(m[4])):
			var row := map.slice((iy * w + x0) * int(m[3]), (iy * w + x1) * int(m[3]))
			if row.count(0) < row.size():
				return true
	return false
