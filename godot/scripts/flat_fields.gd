class_name FlatFields
extends RefCounted
## DEMO-TERR3 (3 Jan 2027, Adam: "regions that are flat enough and fertile don't need terraces (eg up from manarola is an area that's pretty flat and suitable for
## lemons ...)"): a field or orchard sown straight on flat ground, with no wall. Rules only: the trees are drawn by island_trees.gd (planted), the vines by
## flat_field_view.gd. Numbers: data/terraces.json, fields.
##
## One click with a crop chosen in the Terraces tool, on ground that rises less than fields.most_rise metres for each metre: every square metre within
## fields.radius of the click that is as flat, where the crop grows (Fertility) and that the town has not taken, is sown. Planting is free. It works as a planted
## terrace does (Terraces.grounds): grower families within reach work it, half a harvest where most of it is yellow ground, and young plants bear as GROW1 says.
## A field: {id, isle, at (middle, the sea's metres), crop, since (GROW1), town, squares (the island's grid squares that are sown)}.

static var list: Array = []
static var version := 0                  # goes up with every change
static var _next := 1


static func C() -> Dictionary:
	Terraces.ready()
	return Terraces.cfg.fields


static func reset() -> void:
	list = []
	_next = 1
	version += 1


static func any() -> bool:
	return not list.is_empty()


# ---------------------------------------------------------------- where one may be

## How much the hill rises here, metres for each metre along, evened out over fields.smooth metres (a single steep metre is no reason for a wall).
static func rise_at(i: int, p: Vector2) -> float:
	var r := float(C().smooth)
	var out := 0.0
	for o: Vector2 in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		out += Terraces.grad(i, p + o).length()
	return out / 5.0


## Why no field can be sown at a spot of island i ("" = one can): the hill's own reasons (Terraces.land_stop: rock, the quarry, a spring ...), too near the
## sea, too steep ("sloped": build a terrace there), a terrace of his or another field there.
static func may_at(i: int, p: Vector2) -> String:
	if i < 0:
		return "off"
	var t := Terraces.land_stop(i, p)
	if t != "":
		return t
	if Terraces.hill(i, p) < float(Terraces.cfg.limits.foot):
		return "low"
	if rise_at(i, p) > float(C().most_rise):
		return "sloped"
	if Terraces.some and not Terraces.walls_at(p).is_empty() and Terraces.spot(p).x > 0.05:
		return "wall"
	if field_at(p) > 0:
		return "field"
	return ""


## The field that a click at `p` would sow with `crop`: {ok, isle, at, crop, squares, sown, full, level, why}. `stop`: (spot) -> what of the town stands there
## ("" = nothing; Terraces.town_stop), or none.
static func plan(p: Vector2, crop: String, stop := Callable()) -> Dictionary:
	var i := Island.which(p.x, p.y) if Island.n > 0 else -1
	var out := {"ok": false, "isle": i, "at": p, "crop": crop, "squares": PackedInt32Array(), "sown": 0, "full": 0, "level": Fertility.NONE, "why": ""}
	if not Terraces.is_crop(crop):
		out.why = "crop"
		return out
	var why := may_at(i, p)
	if why != "":
		out.why = why
		return out
	var s: Dictionary = Island.isles[i]
	var n: int = s.n
	var off: Vector2 = (s.at as Vector2) - Vector2(s.half, s.half)
	var c := (p - off).round()
	var R := float(C().radius)
	var full := 0
	for dz in range(-ceili(R), ceili(R) + 1):
		for dx in range(-ceili(R), ceili(R) + 1):
			if Vector2(dx, dz).length() > R:
				continue
			var x := int(c.x) + dx
			var z := int(c.y) + dz
			if x < 1 or z < 1 or x >= n - 1 or z >= n - 1:
				continue
			var q := Vector2(x, z) + off
			if may_at(i, q) != "" or stop.is_valid() and str(stop.call(q)) != "":
				continue
			var l := Fertility.level_of(Fertility.value_on(i, crop, q - (s.at as Vector2)))
			if l == Fertility.NONE:
				continue
			out.squares.append(z * n + x)
			full += int(l == Fertility.FULL)
	out.sown = out.squares.size()
	out.full = full
	out.level = Fertility.NONE if out.sown == 0 else Fertility.FULL if full * 2 >= out.sown else Fertility.HALF
	if out.sown == 0:
		out.why = "soil"
	elif out.sown < int(Terraces.cfg.crops.least_area):
		out.why = "small"
	else:
		out.ok = true
	return out


# ---------------------------------------------------------------- the list

static func add(P: Dictionary, town := 0) -> Dictionary:
	var F := {"id": _next, "isle": int(P.isle), "at": P.at, "crop": str(P.crop), "since": Records.today, "town": town, "squares": PackedInt32Array(P.squares)}
	_next += 1
	list.append(F)
	version += 1
	return F


static func remove(id: int) -> void:
	list = list.filter(func(F): return int(F.id) != id)
	version += 1


static func field(id: int) -> Dictionary:
	for F in list:
		if int(F.id) == id:
			return F
	return {}


## The field that has sown the square under a spot (0: none).
static func field_at(p: Vector2) -> int:
	if list.is_empty():
		return 0
	var i := Island.which(p.x, p.y)
	if i < 0:
		return 0
	var s: Dictionary = Island.isles[i]
	var q := (p - (s.at as Vector2) + Vector2(s.half, s.half)).round()
	var k := int(q.y) * int(s.n) + int(q.x)
	for F in list:
		if int(F.isle) == i and (F.at as Vector2).distance_to(p) <= float(C().radius) + 1.0 and (F.squares as PackedInt32Array).has(k):
			return int(F.id)
	return 0


## A square of the field in the sea's metres.
static func spot_of(F: Dictionary, k: int) -> Vector2:
	var s: Dictionary = Island.isles[int(F.isle)]
	return Vector2(k % int(s.n), k / int(s.n)) + (s.at as Vector2) - Vector2(s.half, s.half)


# ---------------------------------------------------------------- what it gives

## Of a full harvest: 1 where half of it or more is green ground, else Fertility half.
static func soil(F: Dictionary) -> float:
	if F.has("soil"):
		return float(F.soil)
	var s: Dictionary = Island.isles[int(F.isle)]
	var full := 0
	for k in F.squares:
		full += int(Fertility.level_of(Fertility.value_on(int(F.isle), str(F.crop), spot_of(F, k) - (s.at as Vector2))) == Fertility.FULL)
	F["soil"] = 1.0 if full * 2 >= (F.squares as PackedInt32Array).size() else float(Fertility.cfg.half)
	return float(F.soil)


## As a place of work, in the form of Terraces.grounds: {kind, name, at, radius, isle, wall (0), field (its number), spots, soil, ground, bears, left}.
static func ground_of(F: Dictionary) -> Dictionary:
	var g := Terraces.growth(str(F.crop), int(F.get("since", Terraces.GROWN)))
	var sl := soil(F)
	var area := float((F.squares as PackedInt32Array).size())
	return {"kind": str(F.crop), "name": str(C().patch) % str(Terraces.crop_of(str(F.crop)).what), "at": F.at, "radius": sqrt(area / PI), "isle": int(F.isle), "wall": 0,
		"field": int(F.id), "spots": spots(F), "soil": sl * float(g.bears), "ground": sl, "bears": float(g.bears), "left": int(g.left)}


## Where a picker stands (Gather.spot): half a row off its first few trees or vines, between the rows (DEMO-TERRPICK: not in the trunk).
static func spots(F: Dictionary) -> Array:
	var Ck := Terraces.crop_of(str(F.crop))
	var half := float(Ck.get("row", C().vines.row)) * 0.5
	return rows(F).slice(0, 3).map(func(t): return (t.at as Vector2) + Vector2(0.0, half))


## Those that bear (Terraces.grounds), of one crop or of all ("").
static func grounds(kind := "") -> Array:
	var out := []
	for F in list:
		if kind == "" or str(F.crop) == kind:
			var r := ground_of(F)
			if float(r.bears) > 0.0:
				out.append(r)
	return out


## Those that bear nothing yet (Terraces.growing_all).
static func growing_all() -> Array:
	return list.map(ground_of).filter(func(r): return float(r.bears) <= 0.0)


## How big what grows there is drawn now (GROW1).
static func size_of(F: Dictionary) -> float:
	return float(Terraces.growth(str(F.crop), int(F.get("since", Terraces.GROWN))).size)


## The trees or the vines of a field, in rows across it: [{at, size, turn, shade}]. Vines stand closer (fields.vines: along, row).
static func rows(F: Dictionary) -> Array:
	if F.has("rows"):
		return F.rows
	var Ck := Terraces.crop_of(str(F.crop))
	var V: Dictionary = C().vines
	var along := float(Ck.get("along", V.along))
	var row := float(Ck.get("row", V.row))
	var nudge := float(Ck.get("nudge", V.nudge))
	var missing := float(Ck.get("missing", 0.0))
	var sz: Array = Ck.get("size", [1.0, 1.0])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["flat field", int(F.isle), roundi((F.at as Vector2).x * 10.0), roundi((F.at as Vector2).y * 10.0), str(F.crop)])
	var sown := {}
	for k in F.squares:
		sown[k] = true
	var s: Dictionary = Island.isles[int(F.isle)]
	var n: int = s.n
	var off: Vector2 = (s.at as Vector2) - Vector2(s.half, s.half)
	var out := []
	var R := float(C().radius)
	var z := -R
	while z <= R:
		var x := -R
		while x <= R:
			var at: Vector2 = (F.at as Vector2) + Vector2(x, z) + Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * nudge
			var q := (at - off).round()
			var luck := rng.randf()
			if sown.has(int(q.y) * n + int(q.x)) and luck >= missing:
				out.append({"at": at, "size": rng.randf_range(float(sz[0]), float(sz[1])), "turn": rng.randf(), "shade": rng.randf()})
			x += along
		z += row
	F["rows"] = out
	return out


# ---------------------------------------------------------------- saving (inside the terraces' own: Terraces.to_save)

static func to_save() -> Dictionary:
	return {"next": _next, "fields": list.map(func(F): return {"id": F.id, "isle": str(Island.isles[int(F.isle)].name), "at": [(F.at as Vector2).x, (F.at as Vector2).y],
		"crop": F.crop, "since": F.since, "town": F.town, "squares": Array(F.squares)})}


static func from_save(d) -> void:
	reset()
	if not d is Dictionary or not (d as Dictionary).has("fields"):
		return
	for o in d.fields:
		var i := Island.index_of(str(o.isle))
		if i < 0:
			continue
		list.append({"id": int(o.id), "isle": i, "at": Vector2(float(o.at[0]), float(o.at[1])), "crop": str(o.crop), "since": int(o.since), "town": int(o.town),
			"squares": PackedInt32Array((o.squares as Array).map(func(k): return int(k)))})
	_next = int(d.get("next", list.size() + 1))
	version += 1
