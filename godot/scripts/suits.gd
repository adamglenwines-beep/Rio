class_name Suits
## N14, N15 (28 Dec 2026): what suits a piece of ground in the town, and where things may stand on it. Rules only: nothing here draws, and nothing here knows the tool that
## fills gaps (scripts/gap_tool.gd). Made to be asked by others too: the ground round placed buildings (FS1). Numbers: data/suits.json.
##
##   var T := Suits.round_about(field, at)                        what stands near by speaks for: {"sea": 0.8, "social": 0.2, ...}
##   var list := Suits.sorted(ids, func(id): return {...}, T)       ids, what suits best first
##   var things := Suits.stand(floors, walls, keep, wanted, T, seed) where each wanted thing stands: [{"p", "v", "at", "y", "yaw", "s"}, ...] (p = PropKit's name, or "tree:lemon")

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/suits.json"))


# ------------------------------------------------------------------ what suits

## What stands round a spot speaks for: a number for each tag, 1 = right beside it.
static func round_about(f: PlotField, at: Vector2) -> Dictionary:
	ready()
	var far := float(cfg.reach)
	var out := {}
	var hear := func(tag: String, d: float) -> void:
		if d < far:
			out[tag] = maxf(float(out.get(tag, 0.0)), 1.0 - 0.8 * d / far)
	for h in f.plots.houses:
		var d := (h.m as Vector2).distance_to(at)
		if d > far or str(h.get("kind", "")) == "annex" or not h.has("use"):
			continue
		for tag in cfg.tags:
			if (cfg.tags[tag].uses as Array).has(str(h.use)):
				hear.call(tag, d)
	for s in f.services:
		var kind := str(s.kind)
		var d := (s.at as Vector2).distance_to(at)
		if s.has("poly"):
			d = maxf(0.0, Quay.away(s.poly, at))
		elif Towns.has_piazza(kind):
			d = maxf(0.0, d - Towns.rim(s.at, (at - (s.at as Vector2)).angle()))
		for tag in cfg.tags:
			if (cfg.tags[tag].services as Array).has(kind):
				hear.call(tag, d)
	for tag in cfg.tags:
		var K: Dictionary = cfg.tags[tag]
		if K.has("shore"):
			for r: float in [4.0, 10.0, 18.0, float(K.shore)]:
				if range(8).any(func(k: int) -> bool: return PlotField.height_raw(at.x + cos(TAU * k / 8.0) * r, at.y + sin(TAU * k / 8.0) * r) < 0.0):
					out[tag] = maxf(float(out.get(tag, 0.0)), 1.0 - 0.8 * r / float(K.shore))
					break
		if K.has("crops") and Terraces.some:
			for r: float in [3.0, 8.0, float(K.crops)]:
				if range(8).any(func(k: int) -> bool: return Terraces.planted_at(at + Vector2.from_angle(TAU * k / 8.0) * r)):
					out[tag] = maxf(float(out.get(tag, 0.0)), 1.0 - 0.8 * r / float(K.crops))
					break
	return out


## How well something suits: `speaks` = {"sea": 1.0, ...}, with "base" for what it is worth anywhere.
static func fits(speaks: Dictionary, T: Dictionary) -> float:
	var v := float(speaks.get("base", 0.0))
	for tag in speaks:
		if tag != "base":
			v += float(speaks[tag]) * float(T.get(tag, 0.0))
	return v


static func sorted(ids: Array, speaks_of: Callable, T: Dictionary) -> Array:
	var worth := {}
	for i in ids.size():
		worth[ids[i]] = fits(speaks_of.call(ids[i]), T) - i * 0.0001            # (alike: in the order given)
	var out := ids.duplicate()
	out.sort_custom(func(a, b) -> bool: return worth[a] > worth[b])
	return out


# ------------------------------------------------------------------ where things may stand

## floors = [{"poly": PackedVector2Array, "y": height}, ...]; walls = [[a, b, out of the wall, which floor], ...]: what things may stand against; keep = outlines that stay free
## (ways in, steps, doors); wanted = [{"p": name, "v": variant or [variants], "at": "wall" | "corner" | "free" | "middle", "n": how many ([least, most]), "per": one more for each so
## many m2, "s": scale ([least, most]), "tag": only where this speaks, "not": only where it does not, "turn": degrees added, "room": metres kept free before it, "clear": least
## distance from the edge (trees)}, ...]. What finds no room is left out.
static func stand(floors: Array, walls: Array, keep: Array, wanted: Array, T: Dictionary, seed_: int) -> Array:
	ready()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var area := 0.0
	var share := PackedFloat32Array()
	for F in floors:
		area += size_of(F.poly)
		share.append(area)
	var out := []
	var taken := keep.map(func(q) -> PackedVector2Array: return PackedVector2Array(q))
	for W: Dictionary in wanted:
		if W.has("tag") and float(T.get(str(W.tag), 0.0)) < 0.25 or W.has("not") and float(T.get(str(W["not"]), 0.0)) >= 0.25:
			continue
		var n: int = rng.randi_range(int(W.n[0]), int(W.n[1])) if W.get("n") is Array else int(W.get("n", 1))
		if W.has("per"):
			n = clampi(roundi(area / float(W.per)), int(W.n[0]) if W.get("n") is Array else 1, int(W.n[1]) if W.get("n") is Array else 99)
		for k in n:
			var v: String = str(W.v[(k + rng.randi() % W.v.size()) % W.v.size()]) if W.get("v") is Array else str(W.get("v", ""))
			var sc: float = rng.randf_range(float(W.s[0]), float(W.s[1])) if W.get("s") is Array else float(W.get("s", 1.0))
			var tree := str(W.p).begins_with("tree:")
			var big := Vector2.ONE * 0.5 if tree else (Vector2(W.size[0], W.size[1]) if W.has("size") else Vector2(PropKit.size(str(W.p), v).x, PropKit.size(str(W.p), v).z)) * sc      # (size: what is made here and is in no kit)
			var got := _place(floors, walls, taken, W, big, area, share, rng)
			if got.is_empty():
				continue
			taken.append(got.shape)
			out.append({"p": str(W.p), "v": v, "at": got.at, "y": float(floors[got.floor].y), "yaw": got.yaw, "s": sc})
	return out


static func _place(floors: Array, walls: Array, taken: Array, W: Dictionary, big: Vector2, area: float, share: PackedFloat32Array, rng: RandomNumberGenerator) -> Dictionary:
	var gap := float(cfg.gap)
	var turn := float(W.get("turn", 0.0))
	var foot := Vector2(big.y, big.x) if absf(absf(turn) - 90.0) < 1.0 else big
	for t in int(W.get("tries", cfg.tries)):
		var at := Vector2.ZERO
		var face := Vector2.DOWN
		var on := 0
		match str(W.get("at", "free")):
			"wall", "corner":
				if walls.is_empty():
					return {}
				var L: Array = walls[rng.randi() % walls.size()]
				var a: Vector2 = L[0]
				var b: Vector2 = L[1]
				var long := a.distance_to(b)
				if long < foot.x + 0.1:
					continue
				var u := rng.randf_range(foot.x * 0.5 + 0.05, long - foot.x * 0.5 - 0.05)
				if str(W.at) == "corner":
					u = foot.x * 0.5 + 0.05 if rng.randf() < 0.5 else long - foot.x * 0.5 - 0.05
				face = L[2]
				on = int(L[3])
				at = a + (b - a) / long * u + face * (foot.y * 0.5 + float(cfg.off_wall))
			_:
				var r := rng.randf() * area
				while on < share.size() - 1 and share[on] < r:
					on += 1
				var B := Quay.box_of(floors[on].poly)
				if str(W.get("at", "")) == "middle":
					at = B.get_center() + Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * (0.2 + t * 0.06)
				else:
					at = B.position + Vector2(rng.randf(), rng.randf()) * B.size
				face = Vector2.from_angle(rng.randf() * TAU)
				if not walls.is_empty() and not str(W.p).begins_with("tree:"):    # (in line with a wall near by, not any which way)
					var L: Array = walls[rng.randi() % walls.size()]
					face = (L[2] as Vector2).rotated((rng.randi() % 4) * PI * 0.5 + rng.randf_range(-0.12, 0.12))
		var shape := box(at, face, foot, gap * 0.5)
		if W.has("clear"):
			var c := float(W.clear)
			if size_of(PackedVector2Array(floors[on].poly)) < c * c * 2.0 or not Geometry2D.is_point_in_polygon(at, floors[on].poly) or -PiazzaShape.edge_dist(floors[on].poly, at) < c:
				continue
		elif not _within(shape, floors[on].poly):
			continue
		var asks := shape
		if W.has("room"):
			asks = box(at + face * float(W.room) * 0.5, face, foot + Vector2(0.0, float(W.room)), 0.0)
		if taken.any(func(q: PackedVector2Array) -> bool: return meet(asks, q)):
			continue
		return {"at": at, "yaw": rad_to_deg(atan2(face.x, face.y)) + turn, "shape": asks, "floor": on}
	return {}


## A rectangle round `at` that faces `face`: big.x wide, big.y deep.
static func box(at: Vector2, face: Vector2, big: Vector2, more := 0.0) -> PackedVector2Array:
	var d := face * (big.y * 0.5 + more)
	var s := face.orthogonal() * (big.x * 0.5 + more)
	return PackedVector2Array([at + d + s, at + d - s, at - d - s, at - d + s])


static func meet(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	return Quay.box_of(a).intersects(Quay.box_of(b)) and not Geometry2D.intersect_polygons(a, b).is_empty()


static func _within(a: PackedVector2Array, poly: PackedVector2Array) -> bool:
	for p in a:
		if not Geometry2D.is_point_in_polygon(p, poly):
			return false
	for i in a.size():                                          # (an outline with a bay: a side may leave it between two corners)
		for k in poly.size():
			if Geometry2D.segment_intersects_segment(a[i], a[(i + 1) % a.size()], poly[k], poly[(k + 1) % poly.size()]) != null:
				return false
	return true


static func size_of(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in poly.size():
		a += poly[i].cross(poly[(i + 1) % poly.size()])
	return absf(a) * 0.5
