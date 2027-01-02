class_name Lookout
extends RefCounted
## EXPLORE1 (3 Jan 2027, Adam: "Explore islands by moving ship yourself only see small part of island (and blocked by high mountains) until whole mountain has been circumnavigated"): what is seen from a boat.
## Rules only, nothing here draws. A look goes out from the boat on all sides as far as one sees, and ends where higher ground stands before it; what it reaches is opened on the map of what has been seen
## (unknown_sea.gd: the cover, its squares). An island is charted when most of its coast has been seen. Here, too: the way once round an island, for the boat that is sent there and not steered.
## Numbers: data/unknown_sea.json "sight" and "round".

static var _high := PackedFloat32Array()    # for each square of the map the height of its ground (asked for once; NAN: not yet)
static var _coasts := {}                    # island's number -> its coast: places in UnknownSea.cover
static var _rounds := {}                    # island's number -> the way round it, closed: its first point is its last


static func _C() -> Dictionary:
	UnknownSea.ready()
	return UnknownSea.cfg


## How high the ground is in this square of the map (the sea: 0).
static func high(x: int, y: int) -> float:
	var n := UnknownSea.w * UnknownSea.h
	if _high.size() != n:
		_high.resize(n)
		_high.fill(NAN)
	var i := y * UnknownSea.w + x
	if is_nan(_high[i]):
		var C: Dictionary = _C()
		_high[i] = maxf(0.0, Island.parts(float(C.map.rect[0]) + (x + 0.5) * float(C.map.cell), float(C.map.rect[1]) + (y + 0.5) * float(C.map.cell)).x)
	return _high[i]


## Another land, another game.
static func reset() -> void:
	_high = PackedFloat32Array()
	_coasts = {}
	_rounds = {}


## What is seen from here: {place in UnknownSea.cover: how much of the cover stays there, 0 to 255}.
static func from(p: Vector2) -> Dictionary:
	var C: Dictionary = _C()
	var S: Dictionary = C.sight
	var cell := float(C.map.cell)
	var q := (p - Vector2(C.map.rect[0], C.map.rect[1])) / cell
	var clear := float(S.sea)
	var far := clear + float(S.fades)
	var eye := float(S.eye)
	var step := cell * 0.75
	var rays := int(S.rays)
	var out := {}
	for r in rays:
		var way := Vector2.from_angle(TAU * r / rays)
		var hides := -INF                                       # how steeply one looks up, or down, over the highest ground so far
		var was := Vector2i(-1, -1)
		var d := 0.0
		while d < far:
			var at := q + way * (d / cell)
			var c := Vector2i(at.floor())
			d += step
			if c == was:
				continue
			was = c
			if c.x < 0 or c.y < 0 or c.x >= UnknownSea.w or c.y >= UnknownSea.h:
				continue
			var g := high(c.x, c.y)
			var far_off := maxf(d - step, cell)
			var up := (g - eye) / far_off
			if up >= hides - float(S.slack):
				var i := (c.y * UnknownSea.w + c.x) * 2 + 1
				var v := int(255.0 * smoothstep(clear, far, d - step))
				if v < int(out.get(i, 255)):
					out[i] = v
			hides = maxf(hides, up)
	return out


## The squares of an island's coast: land with the sea beside it.
static func coast(i: int) -> PackedInt32Array:
	if not _coasts.has(i):
		var C: Dictionary = _C()
		var cell := float(C.map.cell)
		var s: Dictionary = Island.isles[i]
		var off := Vector2(C.map.rect[0], C.map.rect[1])
		var a := Vector2i(((s.at as Vector2) - Vector2.ONE * float(s.half) - off) / cell)
		var b := Vector2i(((s.at as Vector2) + Vector2.ONE * float(s.half) - off) / cell)
		var out := PackedInt32Array()
		for y in range(maxi(a.y, 0), mini(b.y + 1, UnknownSea.h)):
			for x in range(maxi(a.x, 0), mini(b.x + 1, UnknownSea.w)):
				var p := off + Vector2(x + 0.5, y + 0.5) * cell
				var c := Island.coast(p.x, p.y)
				if Island.which_at(p) == i and c >= 0.0 and c < cell:
					out.append((y * UnknownSea.w + x) * 2 + 1)
		_coasts[i] = out
	return _coasts[i]


## How much of an island's coast lies open, 0 to 1.
static func share(i: int) -> float:
	var all := coast(i)
	var n := 0
	for k in all:
		n += int(UnknownSea.cover[k] < 128)
	return float(n) / maxf(1.0, all.size())


## The way once round an island, so far off its coast that all of it is seen; its last point is its first. `path` finds the way between two spots (field.sea_path). Empty: one cannot sail round it.
static func round_of(i: int, path: Callable) -> PackedVector2Array:
	if not _rounds.has(i):
		var R: Dictionary = _C()["round"]
		var n := int(R.points)
		var at: Vector2 = Island.isles[i].at
		var spots := PackedVector2Array()
		for k in n:
			var d := Vector2.from_angle(TAU * k / n)
			spots.append(at + d * (UnknownSea.reach(i, d) + float(R.off)))
		var out := PackedVector2Array([spots[0]])
		for k in n:
			var leg: PackedVector2Array = path.call(spots[k], spots[(k + 1) % n])
			if leg.size() < 2 or SeaLanes.length(leg) > spots[k].distance_to(spots[(k + 1) % n]) * 2.5 + 60.0:
				out = PackedVector2Array()
				break
			out.append_array(leg.slice(1))
		_rounds[i] = out
	return _rounds[i]


## The same way from the point of it that is nearest to `p`, and only as much of it as it takes to see nearly all of the coast.
static func round_from(i: int, p: Vector2, path: Callable) -> PackedVector2Array:
	var all := round_of(i, path)
	if all.size() < 4:
		return PackedVector2Array()
	var loop := all.slice(0, -1)
	var best := 0
	for k in loop.size():
		if loop[k].distance_squared_to(p) < loop[best].distance_squared_to(p):
			best = k
	var out := loop.slice(best)
	out.append_array(loop.slice(0, best))
	var left := SeaLanes.length(all) * float(_C()["round"].part)
	for k in range(1, out.size()):
		left -= out[k].distance_to(out[k - 1])
		if left <= 0.0:
			return out.slice(0, k + 1)
	return out


## Is this spot on or near the coast of this island? (A boat there has it in sight.)
static func near(i: int, p: Vector2, more := 0.0) -> bool:
	var S: Dictionary = _C().sight
	var to: Vector2 = p - Island.isles[i].at
	return to.length() - UnknownSea.reach(i, to) < float(S.sea) + more
