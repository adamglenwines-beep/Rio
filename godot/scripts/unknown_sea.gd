class_name UnknownSea
extends RefCounted
## FOG1 (30 Dec 2026): the sea that nobody has seen yet, as in other games of building and discovery. Rules only, nothing here draws: a small map of what
## has been seen (round the home island, round every charted island, and along the way of every boat of his; what was seen once stays seen and is saved with
## the town), whether an island may be shown, and what it is called before it has a name. The cover over it: sea_fog.gd; the chart, the dock card and the
## small map ask here too, so that none of them tells where an island lies. Numbers and words: data/unknown_sea.json. Which islands are charted: chart.gd.

static var cfg := {}
static var w := 0                          # squares across the map, and down
static var h := 0
static var cover := PackedByteArray()      # for each square 255 and how much of the cover is left there (a picture of the kind LA8: 255 = nobody has seen it, 0 = open)
static var version := 0                    # goes up whenever something of it was opened
static var glimpsed := {}                  # islands a boat has seen the coast of, charted or not
static var given := {}                     # charted islands whose waters are open already
static var _reach := {}                    # island's number -> how far its coast lies from its middle, in `step` directions
static var _rings := {}                    # island's number -> [the squares its waters take, the cover on each]


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/unknown_sea.json"))
		w = int(float(cfg.map.rect[2]) / float(cfg.map.cell))
		h = int(float(cfg.map.rect[3]) / float(cfg.map.cell))
	if cover.is_empty():
		reset()


## Does the cover lie on the unknown sea in this game? (Test tools: the switch; the chart switched off: every island is known.)
static func on() -> bool:
	return StoneRun.on("fog") and Chart.on and PlotField.land == "island" and Island.isles.size() > 1


## May this island be drawn? A boat that has come near its coast brings the first look, before it is charted.
static func shows(isle: String) -> bool:
	return not on() or Chart.known(isle) or glimpsed.has(isle)


## Is nothing of the sea unknown any more?
static func all_known() -> bool:
	return not on() or Island.isles.all(func(s): return Chart.known(str(s.name)))


# ---------------------------------------------------------------- what has been seen

## A new game: nothing. (The waters of the home island open with the first look(): it is charted from the start.)
static func reset() -> void:
	if cfg.is_empty():
		ready()
		return
	cover = PackedByteArray()
	cover.resize(w * h * 2)
	cover.fill(255)
	glimpsed = {}
	given = {}
	_done = {}
	_followed = {}
	news = []
	_fresh = true
	version += 1


static func to_save() -> Dictionary:
	ready()
	return {"cover": cover.compress(FileAccess.COMPRESSION_ZSTD), "glimpsed": glimpsed, "given": given}


## A loaded town. One from before this has no map: then each charted island has its waters and a way there.
static func from_save(d) -> void:
	ready()
	reset()
	if d is Dictionary and d.has("cover"):
		var c: PackedByteArray = (d.cover as PackedByteArray).decompress(w * h * 2, FileAccess.COMPRESSION_ZSTD)
		if c.size() == w * h * 2:
			cover = c
			glimpsed = d.glimpsed
			given = d.given
			_fresh = given.is_empty()
			return
	for s in Island.isles:
		if Chart.known(str(s.name)):
			along(PackedVector2Array([Island.isles[0].at, s.at]), true)


static func _square(p: Vector2) -> Vector2i:
	return Vector2i(((p - Vector2(cfg.map.rect[0], cfg.map.rect[1])) / float(cfg.map.cell)).floor())


## How much of the cover lies on this spot, 0 (seen) to 255.
static func left_at(p: Vector2) -> int:
	ready()
	if given.size() < Chart.seen.size():
		open_charted()
	var c := _square(p)
	if c.x < 0 or c.y < 0 or c.x >= w or c.y >= h:
		return 0 if cover[1] == 0 else 255                       # (its corner is open only when all is)
	return cover[(c.y * w + c.x) * 2 + 1]


static func seen_at(p: Vector2) -> bool:
	if not on():
		return true
	return left_at(p) < 128


## Is all the water so far round a spot unknown?
static func dark_round(p: Vector2, r: float) -> bool:
	if seen_at(p):
		return false
	for k in 8:
		if seen_at(p + Vector2.from_angle(TAU * k / 8.0) * r):
			return false
	return true


## Nothing new can be seen from here: a boat has looked from this square already, or all round it is open.
static func looked(p: Vector2) -> bool:
	ready()
	var c := _square(p)
	if _done.has(c):
		return true
	var r := float(cfg.sight.sea) + float(cfg.sight.fades)
	for k in 48:
		var q := _square(p + Vector2.from_angle(TAU * k / 48.0) * r * (1.0 if k % 2 == 0 else 0.6))
		if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or cover[(q.y * w + q.x) * 2 + 1] > 0:
			return false
	_done[c] = true
	return true


## A boat is here: what she sees from there is open from now on (EXPLORE1: not what lies behind higher ground: lookout.gd). True if some of that is new.
static func look_from(p: Vector2) -> bool:
	if looked(p):
		return false
	_done[_square(p)] = true
	var new := false
	var land_ := {}                                            # islands she has ground of in sight
	var see := Lookout.from(p)
	for i: int in see:
		if int(see[i]) < cover[i]:
			cover[i] = int(see[i])
			new = true
			if int(see[i]) < 128 and Lookout.high(((i - 1) >> 1) % w, ((i - 1) >> 1) / w) > 0.0:
				var n := Island.which_at(_middle(i))
				if n > 0:
					land_[n] = true
	if new:
		version += 1
	for n: int in land_:
		var nm := str(Island.isles[n].name)
		if not glimpsed.has(nm):
			glimpsed[nm] = true                                   # ("told": its Land ahoy! has been heard: land_ahoy.gd)
		if not Chart.known(nm) and Lookout.share(n) >= float(cfg.sight.charted):
			Chart.charts(nm)
	return new


## The middle of a square of the map, by its place in `cover`.
static func _middle(i: int) -> Vector2:
	var k := (i - 1) >> 1
	return Vector2(cfg.map.rect[0], cfg.map.rect[1]) + Vector2(k % w + 0.5, k / w + 0.5) * float(cfg.map.cell)


## The water round a spot is simply known.
static func _round(p: Vector2) -> bool:
	ready()
	var S: Dictionary = cfg.sight
	var c := _square(p)
	if _done.has([c]):
		return false
	_done[[c]] = true
	var r := float(S.boat)
	var far := r + float(S.soft)
	var cell := float(cfg.map.cell)
	var at := Vector2(cfg.map.rect[0], cfg.map.rect[1])
	var n := ceili(far / cell)
	var new := false
	for y in range(maxi(c.y - n, 0), mini(c.y + n + 1, h)):
		for x in range(maxi(c.x - n, 0), mini(c.x + n + 1, w)):
			var i := (y * w + x) * 2 + 1
			if cover[i] == 0:
				continue
			var d := (at + Vector2(x + 0.5, y + 0.5) * cell).distance_to(p)
			var v := int(255.0 * smoothstep(r, far, d))
			if v < cover[i]:
				cover[i] = v
				new = true
	if new:
		version += 1
	return new


static var news := []                      # islands charted just now, and the map as it was before
static var before := PackedByteArray()
static var _fresh := true                  # a game that has just begun or was just loaded: what is charted lies open, without a show
static var _done := {}                     # squares from which a boat has looked


## Everything along a way is seen: from a boat on it, or (plain) simply known.
static func along(way: PackedVector2Array, plain := false) -> void:
	for i in way.size() - 1:
		var n := maxi(1, ceili(way[i].distance_to(way[i + 1]) / (16.0 if plain else 24.0)))
		for k in n + 1:
			var p := way[i].lerp(way[i + 1], float(k) / n)
			if plain:
				_round(p)
			else:
				look_from(p)


## EXPLORE1: a boat away exploring has sailed on: what she saw on the way since the last time is open, however fast the hours go by.
static func follow(t: Dictionary) -> void:
	if t.has("rough") or not on():
		return
	var gone := float(t.gone)
	var d := minf(float(_followed.get(int(t.id), gone)), gone)
	var step := 16.0 / SeaSpeed.pace(str(t.boat))
	while d + step < gone:
		d += step
		look_from(Chart.at(t, d - gone).at)
	look_from(Chart.at(t).at)
	_followed[int(t.id)] = gone


static var _followed := {}                 # a boat away exploring: its number -> how long it had been away when it was followed last


## The waters of every charted island are open. Returns the names of those that were charted just now (and keeps them in `news` for the one who draws the opening).
static func open_charted() -> Array:
	ready()
	var out := []
	if NeighbourTown.can_be():
		_round(NeighbourTown.at())                              # NEIGH1: the neighbour's water lies open from the first day
	if Island.isles.all(func(s): return given.has(str(s.name)) or not Chart.known(str(s.name))):
		_fresh = false
		return out
	var was := cover.duplicate()
	for i in Island.isles.size():
		var nm := str(Island.isles[i].name)
		if given.has(nm) or not Chart.known(nm):
			continue
		given[nm] = true
		out.append(nm)
		for t in Chart.trips:                                  # (the way its boat came, however fast the hours went by)
			if str(t.isle) == nm and not t.has("round"):
				along(t.get("path", PackedVector2Array([t.a, t.b])))
		var R: Array = ring(i)
		var at: PackedInt32Array = R[0]
		var v: PackedByteArray = R[1]
		for k in at.size():
			if v[k] < cover[at[k]]:
				cover[at[k]] = v[k]
	if not out.is_empty():
		if Chart.on and Island.isles.all(func(s): return Chart.known(str(s.name))):
			for k in range(1, cover.size(), 2):
				cover[k] = 0
		version += 1
	if _fresh:
		_fresh = false
		return []
	before = was
	news = out
	return out


## The squares of an island's waters and how much of the cover stays on each (worked out once: the coast does not change).
static func ring(i: int) -> Array:
	var key := str(Island.isles[i].name)
	if not _rings.has(key):
		var S: Dictionary = cfg.sight
		var off := float(S.home if i == 0 else S.isle)
		var most := 0.0
		for k in int(S.step):
			most = maxf(most, reach(i, Vector2.from_angle(TAU * k / int(S.step))))
		most += off + float(S.soft)
		var at := PackedInt32Array()
		var v := PackedByteArray()
		var mid: Vector2 = Island.isles[i].at
		var a := _square(mid - Vector2.ONE * most).clamp(Vector2i.ZERO, Vector2i(w - 1, h - 1))
		var b := _square(mid + Vector2.ONE * most).clamp(Vector2i.ZERO, Vector2i(w - 1, h - 1))
		var cell := float(cfg.map.cell)
		for y in range(a.y, b.y + 1):
			for x in range(a.x, b.x + 1):
				var p := Vector2(float(cfg.map.rect[0]) + (x + 0.5) * cell, float(cfg.map.rect[1]) + (y + 0.5) * cell) - mid
				var d := p.length()
				if d < most:
					var c := int(255.0 * smoothstep(0.0, float(S.soft), d - reach(i, p) - off))
					if c < 255:
						at.append((y * w + x) * 2 + 1)
						v.append(c)
		_rings[key] = [at, v]
	return _rings[key]


## How far an island's coast lies from its middle that way (metres), without its small corners.
static func reach(i: int, way: Vector2) -> float:
	ready()
	var n := int(cfg.sight.step)
	if not _reach.has(i):
		var s: Dictionary = Island.isles[i]
		var raw := PackedFloat32Array()
		for k in n:
			var d := Vector2.from_angle(TAU * k / n)
			var r := float(s.half)
			while r > 20.0:
				var q := (d * r + Vector2.ONE * float(s.half)) / float(s.cell)
				if float(s.sd[clampi(int(q.y), 0, int(s.n) - 1) * int(s.n) + clampi(int(q.x), 0, int(s.n) - 1)]) > 0.0 and maxf(absf(d.x), absf(d.y)) * r <= float(s.half):
					break
				r -= 4.0
			raw.append(r)
		var soft := PackedFloat32Array()
		for k in n:                                            # never nearer than the coast itself, and round where it has a deep bay
			var sum := 0.0
			for j in range(-3, 4):
				sum += raw[posmod(k + j, n)]
			soft.append(maxf(raw[k], sum / 7.0))
		_reach[i] = soft
	var u := fposmod(way.angle() / TAU, 1.0) * n
	return lerpf(_reach[i][int(u) % n], _reach[i][(int(u) + 1) % n], u - floorf(u))


## Has somebody sailed there? Then its ground may be told of and built on.
static func sailed(p: Vector2) -> bool:
	if not on():
		return true
	var i := Island.which_at(p)
	return i >= 0 and Chart.known(str(Island.isles[i].name)) or seen_at(p)


## EXPLORE1: may something at this spot of this island be shown? All of a charted island, and of another one what a boat has seen of it.
static func open_at(isle: String, p: Vector2) -> bool:
	return Chart.known(isle) or on() and glimpsed.has(isle) and seen_at(p)


## The map as a picture for a flat map: white, and as strong as the cover is.
static func picture() -> Image:
	open_charted()
	return Image.create_from_data(w, h, false, Image.FORMAT_LA8, cover)


## Does an island lie there that may not be seen? Its ground, its sounds and its rocks are kept from everybody who asks for them to show something.
static func hides(p: Vector2) -> bool:
	if not on():
		return false
	var i := Island.which_at(p)
	return i > 0 and not open_at(str(Island.isles[i].name), p)


## The height of the ground as the camera may know it: over an island nobody has seen, the bottom of the sea.
static func ground(x: float, z: float) -> float:
	var p := Vector2(x, z)
	if not on():
		return PlotField.height(x, z)
	var i := Island.which_at(p)
	if i <= 0 or Chart.known(str(Island.isles[i].name)):
		return PlotField.height(x, z)
	if not glimpsed.has(str(Island.isles[i].name)):
		return -float(Island.cfg.sea_depth)
	return lerpf(PlotField.height(x, z), -float(Island.cfg.sea_depth), smoothstep(0.0, 255.0, float(left_at(p))))      # (EXPLORE1: no step where the seen part ends)


# ---------------------------------------------------------------- what it is called

## Which side of the sea an island lies on, seen from the home island: 0 the north, 1 the north-east, and so on round by the east.
static func quarter(isle: String) -> int:
	var to: Vector2 = Island.isles[Island.index_of(isle)].at - Island.isles[0].at
	return posmod(roundi(to.angle() / (TAU / 8.0)) + 2, 8)


## Why nothing can be placed there.
static func no() -> String:
	ready()
	return str(cfg.quarters.no) if on() else "That island is not charted yet: send a boat to explore it (click a dock, Boats)."


## What to call an island: its name once somebody has been there, before that the side of the sea it lies on ("the north-east").
static func called(isle: String) -> String:
	if not on() or Chart.known(isle):
		return str(Island.isles[Island.index_of(isle)].cfg.get("name", isle)).trim_suffix(" (stand-in)")
	ready()
	return str(cfg.quarters.there) % str(cfg.quarters.sides[quarter(isle)])


## The course of an exploring boat as far as it may be drawn: what it has sailed of it by now, all of it once its island is known. EXPLORE1: of a boat on its way home, or steered by him, nothing that lies
## under the cover either: a bend in it would tell of land there.
static func told_way(t: Dictionary, way: PackedVector2Array) -> PackedVector2Array:
	if t.has("own") and float(t.gone) < float(t.secs):
		return t.get("plan", way)                                  # (he drew it himself, and nothing in it tells of land)
	if not on() or way.size() < 2 or not t.has("round") and not t.has("own") and (str(t.isle) == "" or Chart.known(str(t.isle))):
		return way
	var s := Chart.at(t)
	var long := SeaLanes.length(way)
	var at_ := clampf(float(s.t), 0.0, 1.0) * long
	if not bool(s.back):
		return part(way, 0.0, at_)
	var d := at_                                                 # (on its way home: from where it is toward home, as far as he has seen the water)
	while d > 0.0 and seen_at(SeaLanes.along(way, d / maxf(0.001, long)).at):
		d -= 8.0
	return part(way, maxf(d, 0.0), at_)


## A piece of a way, from so many metres along it to so many.
static func part(way: PackedVector2Array, from: float, to: float) -> PackedVector2Array:
	var long := maxf(0.001, SeaLanes.length(way))
	var out := PackedVector2Array([SeaLanes.along(way, from / long).at])
	var d := 0.0
	for i in range(1, way.size()):
		d += way[i].distance_to(way[i - 1])
		if d > from and d < to:
			out.append(way[i])
	out.append(SeaLanes.along(way, to / long).at)
	return out


## A sign for a side of the sea, on a map that shows this much of it: that way from the home island, `in_` metres from the map's edge. It hangs on the side alone.
static func sign_at(isle: String, shows_: Rect2, in_: float) -> Vector2:
	var way := Vector2.from_angle((quarter(isle) - 2) * TAU / 8.0)
	var box := shows_.grow(-in_)
	var from: Vector2 = (Island.isles[0].at as Vector2).clamp(box.position, box.end)
	var t := INF
	for a in 2:
		if absf(way[a]) > 1e-3:
			t = minf(t, ((box.end[a] if way[a] > 0.0 else box.position[a]) - from[a]) / way[a])
	return from + way * t
