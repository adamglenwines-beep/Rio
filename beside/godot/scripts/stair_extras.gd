extends RefCounted
## ST4 (29 Dec 2026, Adam: "dressing (flower pots, a lamp, a small shrine on a landing), never in anybody's way; an arch over the stairs"): what stands on the player's own stairs beside their
## shape. Rules only: what fits, and where each piece stands. What is seen: scripts/stair_extras_view.gd, scripts/arch_stone.gd. Numbers: data/stairs_dress.json. The arch: scripts/stair_arch.gd.
##
## A shape (scripts/stair_shape.gd) keeps them as one word: "with": "pots,lamp,shrine,arch" ("" = none), and "arch_at": where its arch stands (StairArch.word).
## They never keep a shape from being built: what has no room is left out and its picture is grey, with the reason.

const KINDS := ["pots", "lamp", "shrine", "arch"]
const ALL := "pots,lamp,shrine,arch"
const Shape := preload("res://scripts/stair_shape.gd")
const Arch := preload("res://scripts/stair_arch.gd")
static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/stairs_dress.json"))


static func has(with_: String, k: String) -> bool:
	return k in with_.split(",", false)


static func put(with_: String, k: String, yes: bool) -> String:
	return ",".join(KINDS.filter(func(q): return yes if q == k else has(with_, q)))


## What they cost, over the steps.
static func stone(sh: Dictionary) -> int:
	ready()
	var n := 0
	for k in str(sh.get("with", "")).split(",", false):
		n += int(cfg.stone[k])
	return n


## What of `want` this flight can have: F.shape says so from now on, F.arch is the arch. land = Callable(spot) -> the ground. around = what stands there (StairArch.settle); {} = only
## the flight itself is asked, the arch stays where it was. Gives {what: why not}.
static func settle(F: Dictionary, want: String, land: Callable, around := {}) -> Dictionary:
	ready()
	var no := {}
	F.erase("arch")
	F.shape.erase("arch_at") if not around.is_empty() else null
	var got := ""
	if not F.has("parts") or F.has("round"):                       # (a spiral)
		for k in want.split(",", false):
			no[k] = "no_room"
	else:
		if has(want, "arch"):
			no["arch"] = Arch.settle(F, land, around)
		F.shape["with"] = put("", "arch", F.has("arch"))
		for k in ["shrine", "lamp", "pots"]:                           # (each keeps clear of those before it)
			if has(want, k):
				no[k] = "" if not places(F, k, land).is_empty() else ("no_wall" if k == "shrine" else "no_room")
				if no[k] == "":
					F.shape["with"] = put(F.shape["with"], k, true)
		got = F.shape["with"]
	F.shape["with"] = got
	return no


static func _y(a: float) -> float:
	return a + 0.05                                                  # (the stones lie so much over the rules' height)


## How far a spot is from the line people walk on.
static func off_way(F: Dictionary, p: Vector2) -> float:
	var d := INF
	for i in range(1, F.pts.size()):
		d = minf(d, Geometry2D.get_closest_point_to_segment(p, F.pts[i - 1], F.pts[i]).distance_to(p))
	return d


## Where the pieces of one kind stand: [{"id", "at": Vector3, "yaw": radians its front is turned, "r": metres round it, "p": the same spot flat, ...}, ...]. Seeded by the place of the stairs.
static func places(F: Dictionary, kind: String, land: Callable) -> Array:
	ready()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([(F.top as Vector2).snapped(Vector2(0.05, 0.05)), kind, "dress"])
	match kind:
		"shrine": return _shrine(F, rng)
		"lamp": return _lamp(F, land)
		"pots": return _pots(F, rng, land)
	return []


static func yaw(o: Vector2) -> float:
	return atan2(o.x, o.y)


## Does the raised ground's wall still stand beside the stairs there?
static func _held(F: Dictionary, p: Vector2) -> bool:
	return F.parts.size() > 1 and (p - (F.parts[1].top as Vector2)).dot(F.parts[1].way) < float(F.get("held", INF)) - 0.3


## A landing's side with a wall behind it, away from where people walk.
static func _shrine(F: Dictionary, rng: RandomNumberGenerator) -> Array:
	var C: Dictionary = cfg.shrine
	var out := []
	var best := -1.0
	var walls: bool = str(F.shape.sides) == "wall"
	var thick := float(Shape.cfg().wall.thick)
	for i in F.parts.size():
		var p: Dictionary = F.parts[i]
		if p.n != 0:
			continue
		var mid: Vector2 = (p.top as Vector2) + (p.way as Vector2) * float(p.long) * 0.5
		for e: Array in [[p.way, float(p.long) * 0.5, float(p.half)], [(p.way as Vector2).orthogonal(), float(p.half), float(p.long) * 0.5], [-(p.way as Vector2).orthogonal(), float(p.half), float(p.long) * 0.5], [-(p.way as Vector2), float(p.long) * 0.5, float(p.half)]]:
			var o: Vector2 = e[0]
			for along: float in ([0.0, 0.5, -0.5] if float(e[2]) > float(p.half) + 0.1 or float(e[2]) > 1.3 else [0.0]):      # (a landing as wide as two flights: at its middle, or before one of them)
				var q := mid + o * float(e[1]) + o.orthogonal() * along * float(e[2])
				var side := _side_at(F, q, o)
				if side.is_empty():
					continue
				if not side.free and not _held(F, q):
					continue
				var tall := float(F.y) - float(p.y) if not side.free else 0.0
				var built: bool = tall < float(C.wall)
				if side.free and not walls or not side.free and tall < 0.5:
					continue
				var face := q - o * (0.0 if not built else (thick if side.free else float(C.back[1])))
				var room := off_way(F, face - o * float(C.out))
				if room < float(cfg.free) - 0.01 or _in_arch(F, face, 0.5):
					continue
				var score := room + (0.5 if not built else 0.0) + (0.2 if along == 0.0 else 0.0)
				if score > best:
					best = score
					out = [{"id": "shrine", "node": C.kinds[rng.randi() % C.kinds.size()], "p": face, "o": -o, "r": 0.55, "yaw": yaw(-o), "at": Vector3(face.x, _y(p.y) + float(C.foot), face.y), "floor": _y(p.y), "back": built}]
	return out


## The side of the stairs a spot lies on, that goes out to `o` there: {"free", "a", "b"} or {}.
static func _side_at(F: Dictionary, q: Vector2, o: Vector2) -> Dictionary:
	for s in F.sides:
		for i in s.os.size():
			if (s.os[i] as Vector2).dot(o) > 0.9 and Geometry2D.get_closest_point_to_segment(q, s.pts[i][0], s.pts[i + 1][0]).distance_to(q) < 0.12:
				return {"free": s.free}
	return {}


static func _in_arch(F: Dictionary, p: Vector2, r: float) -> bool:
	return F.has("arch") and Arch.feet(F.arch, r).any(func(q): return Geometry2D.is_point_in_polygon(p, q))


## The middle of the block of stone at a corner, or at an end, of a side (as ShapedStone._side puts them): [spot, height of its top] or [].
static func block(F: Dictionary, s: Dictionary, i: int) -> Array:
	var walls: bool = str(F.shape.sides) == "wall" and s.free
	var W: Dictionary = Shape.cfg().wall
	StoneWall.ready()
	var thick: float = float(W.thick) if walls else float(StoneWall.cfg.steps.cheek_cap_depth)
	var high: float = float(W.high) + float(W.posts) if walls else float(StoneWall.cfg.steps.cheek_rise)
	var p: Vector2 = s.pts[i][0]
	var y := _y(s.pts[i][1]) + high + 0.02
	if i == s.pts.size() - 1:
		return [p - (s.os[-1] as Vector2) * thick * 0.5, y]
	if i > 0 and absf((s.os[i - 1] as Vector2).dot(s.os[i])) < 0.5:
		return [p - ((s.os[i - 1] as Vector2) + (s.os[i] as Vector2)) * thick * 0.5, y]
	if i == 0 and walls:
		return [p - (s.os[0] as Vector2) * thick * 0.5 + (s.pts[1][0] - p as Vector2).normalized() * 0.2, y]
	return []


static func _lamp(F: Dictionary, land: Callable) -> Array:
	var C: Dictionary = cfg.lamp
	if F.has("arch"):                                              # on the arch, on the side one sees coming up
		return [Arch.lamp_at(F.arch)]
	for s in F.sides:                                              # on the raised ground's wall, where that stands high enough over the steps
		if s.free:
			continue
		for i in s.os.size():
			var a: Vector2 = s.pts[i][0]
			var b: Vector2 = s.pts[i + 1][0]
			for u: float in [0.75, 0.5, 0.9]:
				var y := lerpf(s.pts[i][1], s.pts[i + 1][1], u)
				if float(F.y) - y >= float(C.high) + 0.15:
					var p := a.lerp(b, u)
					if not _held(F, p):
						continue
					var q := {"id": "lamp", "p": p, "o": -(s.os[i] as Vector2), "r": 0.3, "yaw": yaw(-(s.os[i] as Vector2)), "at": Vector3(p.x, _y(y) + float(C.high), p.y)}
					if not _hits(F, p, 0.5, ["shrine"], land):
						return [q]
	var best := []
	for s in F.sides:                                              # on a post of stone at the foot, in place of the block there
		if not s.free:
			continue
		var B := block(F, s, s.pts.size() - 1)
		var way: Vector2 = Shape.foot(F)[1]
		if (s.pts[-1][0] as Vector2).distance_to(Shape.foot(F)[0]) > float(F.half) + 0.1:       # (that side ends elsewhere)
			continue
		var p: Vector2 = B[0]
		var y := _y(F.low)
		if best.is_empty():
			var front := p + way * float(C.post[0]) * 0.5
			best = [{"id": "lamp", "p": p, "o": way, "r": float(C.post[0]) * 0.5, "yaw": yaw(way), "at": Vector3(front.x, y + float(C.high), front.y), "post": [minf(float(land.call(p)), y) - 0.3, y + float(C.post[1])]}]
	return best


## Does a spot lie in one of these?
static func _hits(F: Dictionary, p: Vector2, r: float, kinds: Array, land: Callable) -> bool:
	for k in kinds:
		if has(str(F.shape.get("with", "")), k) and places(F, k, land).any(func(q): return (q.p as Vector2).distance_to(p) < r + float(q.r)):
			return true
	return false


static func _pots(F: Dictionary, rng: RandomNumberGenerator, land: Callable) -> Array:
	var C: Dictionary = cfg.pots
	var out := []
	var free := float(cfg.free)
	var others := []
	for k in ["shrine", "lamp"]:
		if has(str(F.shape.get("with", "")), k):
			others.append_array(places(F, k, land))
	var add := func(p: Vector2, y: float, room: float, on_block: bool) -> bool:
		if _in_arch(F, p, 0.12) or others.any(func(q): return (q.p as Vector2).distance_to(p) < 0.15 + float(q.r)):
			return false
		var list: Array = (C.middle if rng.randf() < 0.55 else C.small) if room >= 0.23 and not on_block else C.small
		var fits := list.filter(func(e): return float(e[2]) <= room + 0.001)
		if fits.is_empty() or out.size() >= int(C.most) or out.any(func(q): return (q.p as Vector2).distance_to(p) < 0.45):
			return false
		var sum := 0.0
		for e in fits:
			sum += float(e[3])
		var at := rng.randf() * sum
		for e in fits:
			at -= float(e[3])
			if at <= 0.0 or e == fits[-1]:
				out.append({"id": e[0], "var": e[1], "r": float(e[2]), "p": p, "at": Vector3(p.x, y, p.y), "yaw": rng.randf() * TAU})
				break
		return true
	var kind := str(F.shape.sides)
	for s in F.sides:                                              # on the blocks
		if not s.free or kind == "rail":
			continue
		for i in s.pts.size() - (1 if kind == "open" else 0):        # (not on the low block at the foot of open ones: people step round it there)
			var B := block(F, s, i)
			if not B.is_empty() and off_way(F, B[0]) >= minf(free, 0.3):
				add.call(B[0], B[1], 0.17, true)
	for p in F.parts:                                              # in the corners of landings
		if p.n != 0:
			continue
		var keep: float = {"open": 0.06, "wall": float(Shape.cfg().wall.thick) + 0.02, "rail": float(Shape.cfg().rail["in"]) + 0.04}[kind]
		for a: float in [0.0, 1.0]:
			for sd: float in [-1.0, 1.0]:
				for r: float in [0.23, 0.17]:
					var q := (p.top as Vector2) + (p.way as Vector2) * lerpf(keep + r, float(p.long) - keep - r, a) + (p.way as Vector2).orthogonal() * sd * (float(p.half) - keep - r)
					if off_way(F, q) >= free + r and _off_steps(F, p, q, r) and add.call(q, _y(p.y) + 0.005, r, false):
						break
	if kind == "wall":
		return out
	for i in F.parts.size():                                       # at the ends of the steps
		var p: Dictionary = F.parts[i]
		if p.n == 0:
			continue
		var keep := 0.05 if kind == "open" else float(Shape.cfg().rail["in"]) + 0.05
		var room := (float(p.half) - keep - free) * 0.5
		var first := 1.0 if rng.randf() < 0.5 else -1.0
		for sd: float in [first, -first]:
			var j := rng.randi_range(0, 1)
			while j < int(p.n) - 1:
				var o := (p.way as Vector2).orthogonal() * sd
				var r := minf(room, 0.17)
				var q := (p.top as Vector2) + (p.way as Vector2) * float(p.long) * (j + 0.42) / int(p.n) + o * (float(p.half) - keep - r)
				var y := _y(p.y) - (j + 1) * (float(p.y) - float(p.low)) / int(p.n)
				if (sd == first or rng.randf() < float(C.other)) and off_way(F, q) >= free + r - 0.01:
					add.call(q, y, r, false)
				j += rng.randi_range(int(C.every[0]), int(C.every[1]))
	return out


## Not at an edge where another part of the stairs goes on.
static func _off_steps(F: Dictionary, own: Dictionary, q: Vector2, r: float) -> bool:
	return not F.parts.any(func(p): return not is_same(p, own) and Geometry2D.is_point_in_polygon(q, Shape.strip(p, r + 0.05)))
