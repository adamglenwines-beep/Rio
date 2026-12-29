class_name SeaRocks
extends RefCounted
## K1 (roofs and shadows run, 17 Dec 2026): rocks in the sea at Cala del Ceppo (and, F3, along that whole side), as in the test town (branch
## test/cala-sea), but as eight small models used again and again (kit/props/rocks/sea_rock_*.glb, made by
## tools/kit/rocks/sea_rocks.py), so Godot makes their reduced far versions itself. Numbers in data/sea_rocks.json.
## Rules (drawing stays in main.gd):
##  - only in the sea: every rock stands on the sea floor with water all round it, never on the beach or dry ground;
##  - placed by the real sea floor (after SEA1's gentler shallows), in loose groups, most standing out of the water,
##    with open water left from the cove to the open sea;
##  - rocks stay when something is built; only those in the way go: through a pier's or dock's deck, where a boat
##    ties up (a pier's keep-off band), on a boat ramp, or through a breakwall's top;
##  - boats steer round the big ones (their outlines go to SeaLanes with the piers'); a rock is never why a harbour
##    is shut in: the shut-in checks leave rocks out, and rocks on a way that would be shut are taken away.

static var cfg := {}
static var on := false
static var all := []          # every rock: {"p": Vector2, "y": float, "s": float, "yaw": float, "k": int, "top": float, "id": int}
static var cleared := {}      # rock id -> why it went
static var aside := {}       # P2 (27 Dec 2026): rock id -> true: not drawn, because a gozzo on a beach or a boat ramp backs off and turns there. A matter of looks only: the
							 # rules (where boats, piers and quays may be, the ways by sea) still reckon with it, so the switch changes nothing in the game itself
static var ignore := false    # true while a shut-in check runs: rocks do not count there
static var _built := false
static var _looked := 0       # what update() looked at the last time: the same again clears the same rocks
static var redraw_due := false      # v1.273: was "changed", which from outside reads as Godot's own signal of that name: always true


static func ready() -> void:
	if not cfg.is_empty():
		return
	var f := FileAccess.open("res://data/sea_rocks.json", FileAccess.READ)
	if f:
		cfg = JSON.parse_string(f.get_as_text())
	if cfg == null:
		cfg = {}
	var ua := OS.get_cmdline_user_args()
	on = bool(cfg.get("on", false)) and not Lands.other()     # (CT1: their spots are on Capraia's coast)
	if "--nosearocks" in ua:
		on = false


## Is p inside any spot that has the new rocks (so the old code-made boulders stay away)?
static func covers(p: Vector2, margin := 0.0) -> bool:
	ready()
	if not on:
		return false
	for sp in cfg.get("spots", []):
		if sp.has("box"):
			if p.x > float(sp.box[0]) and p.y > float(sp.box[1]) and p.x < float(sp.box[2]) and p.y < float(sp.box[3]):
				return true
		elif p.distance_to(Vector2(sp.at[0], sp.at[1])) < float(sp.radius) + margin:
			return true
	return false


## F3 (v1.315): how likely a group of rocks is at p, 0 to 1, for a stretch of coast: most at points of land and under
## high ground, few or none along a low shore, and patches of nothing in between (slow noise), so it is no even line.
static func _coast_share(sp: Dictionary, p: Vector2, noise: FastNoiseLite) -> float:
	var c := Island.coast(p.x, p.y)
	if c > -0.5 or c < -float(sp.get("out", 9.0)):
		return 0.0
	var inl := p - Island.seaward(p.x, p.y) * 14.0             # the ground a little inland: a cliff or a low shore?
	var W: Dictionary = sp.get("share", {})
	var cliff := smoothstep(float(W.low), float(W.high), PlotField.height(inl.x, inl.y))
	var land := 0                                             # a point of land has little land round it, a bay a lot
	for k in 16:
		var q := p + Vector2.from_angle(TAU * k / 16.0) * 28.0
		if Island.coast(q.x, q.y) > 0.0:
			land += 1
	var point := 1.0 - smoothstep(4.0, 8.0, float(land))
	var gap := smoothstep(-0.25, 0.25, noise.get_noise_2d(p.x, p.y))
	return clampf((float(W.base) + float(W.cliff) * cliff + float(W.point) * point) * lerpf(float(W.gap), 1.0, gap), 0.0, 1.0)


## Place every rock, once, from the real sea floor. `height` is PlotField.height.
static func place() -> void:
	ready()
	if _built:
		return
	_built = true
	all = []
	if not on:
		return
	var id := 0
	var spot_n := -1
	for sp in cfg.get("spots", []):
		spot_n += 1
		var rng := RandomNumberGenerator.new()
		rng.seed = int(sp.get("seed", 77))
		var along: bool = sp.has("box")                        # F3: a stretch of coast, not a round spot
		var at := Vector2(sp.at[0], sp.at[1])
		var rad := float(sp.get("radius", 1.0e6))
		var noise := FastNoiseLite.new()
		noise.seed = int(sp.get("seed", 77))
		noise.frequency = 1.0 / float(sp.get("gap_size", 40.0))
		var dirs: Array = sp.get("open", [])                  # open water: [angle in degrees (0 east, 90 south), half width m]
		var groups := []
		for g in int(sp.groups):                               # loose groups
			var gp := Vector2.ZERO
			if along:
				var found := false
				for t in 400:
					gp = Vector2(rng.randf_range(float(sp.box[0]), float(sp.box[2])), rng.randf_range(float(sp.box[1]), float(sp.box[3])))
					if rng.randf() < _coast_share(sp, gp, noise):
						found = true
						break
				if found:
					groups.append(gp)
				continue
			for t in 40:
				var a := rng.randf() * TAU
				var r := sqrt(rng.randf()) * rad
				gp = at + Vector2(cos(a), sin(a)) * r
				var dg := -PlotField.height(gp.x, gp.y)
				if dg > float(sp.depth[0]) and dg < float(sp.depth[1]):
					break
			groups.append(gp)
		for gp in groups:
			var n := rng.randi_range(int(sp.per_group[0]), int(sp.per_group[1]))
			for i in n:
				var s: float = lerpf(float(sp.size[0]), float(sp.size[1]), pow(rng.randf(), 1.6))
				var p: Vector2 = gp + Vector2(rng.randfn(0.0, float(sp.spread)), rng.randfn(0.0, float(sp.spread)))
				if p.distance_to(at) > rad:
					continue
				var shut := false
				if along:                                             # another spot's own water is left to it
					for o in cfg.spots:
						if not o.has("box") and p.distance_to(Vector2(o.at[0], o.at[1])) < float(o.radius):
							shut = true
				for od in dirs:
					var dv := Vector2(cos(deg_to_rad(float(od[0]))), sin(deg_to_rad(float(od[0]))))
					var rel := p - at
					if rel.dot(dv) > -5.0 and absf(rel.cross(dv)) < float(od[1]) + s * 0.5:
						shut = true
				for cz in sp.get("clear", []):                       # open beach: [x, z, radius]
					if p.distance_to(Vector2(cz[0], cz[1])) < float(cz[2]):
						shut = true
				if shut:
					continue
				var floor_y := PlotField.height(p.x, p.y)
				var depth := -floor_y
				if depth < float(sp.depth[0]) or depth > float(sp.depth[1]):
					continue
				# water all round: no part of its foot may stand on ground at or above the water
				var dry := false
				for k in 8:
					var q := p + Vector2(cos(k * TAU / 8.0), sin(k * TAU / 8.0)) * s * 0.55
					if PlotField.height(q.x, q.y) > -float(sp.get("wet_margin", 0.15)):
						dry = true
						break
				if dry:
					continue
				var close := false
				for o in all:
					if (o.p as Vector2).distance_to(p) < (float(o.s) + s) * 0.33:
						close = true
						break
				if close:
					continue
				var tall := rng.randf_range(0.55, 0.85)               # height for its size
				var sink_k := float(sp.get("sink", 0.25))
				if rng.randf() < float(sp.get("above", 0.75)):        # most stand out of the water: big enough for the depth
					s = maxf(s, (depth + rng.randf_range(0.2, 0.9)) / (tall * (1.0 - sink_k)))
				s = minf(s, float(sp.size[1]) * 1.4)
				var hgt := s * tall
				var sink := hgt * sink_k
				all.append({"p": p, "y": floor_y - sink, "s": s, "h": hgt, "yaw": rng.randf() * TAU,
					"k": rng.randi() % int(cfg.get("models", 8)), "top": floor_y - sink + hgt, "id": id, "spot": spot_n})
				id += 1


## A3 (v1.342): a new game: every rock is back.
static func reset() -> void:
	_looked = 0
	redraw_due = redraw_due or not cleared.is_empty() or not aside.is_empty()
	cleared = {}
	aside = {}


## The rocks that stand now: all of them less those cleared for something built.
static func standing() -> Array:
	return all.filter(func(r): return not cleared.has(int(r.id)))


## P2: those of them that are seen.
static func seen() -> Array:
	return all.filter(func(r): return not cleared.has(int(r.id)) and not aside.has(int(r.id)))


## P2: where a gozzo that lives on this boat ramp is pushed off, backs away and turns round: no rock is seen there.
static func ramp_water(s: Dictionary) -> Array:
	var o: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
	var w := float(BeachHaul.cfg.glide.ramp_turns)
	var k := float(BeachHaul.cfg.glide.swings)
	return [PackedVector2Array(HarbourMaster.strip(s.at, s.at + o * w, 3.0, 0.0)), PackedVector2Array(HarbourMaster.strip(s.at + o * (w - k), s.at + o * (w + k), k * 2.0, 0.0))]


## P2: the rocks that stand where these boats turn give way to them. turns: [[outline of the water, true = only those whose top a hull could touch], ...]. (Mooring.refresh)
static func set_aside(turns: Array) -> void:
	var now := {}
	for r in all:
		if cleared.has(int(r.id)):
			continue
		for t in turns:
			if (not t[1] or float(r.top) > -float(BeachHaul.cfg.glide.under)) and _near_poly(r.p, float(r.s) * (0.5 if t[1] else 0.45), t[0]):
				now[int(r.id)] = true
				break
	if now.hash() != aside.hash():
		aside = now
		redraw_due = true


## Where rocks would be in the way of something built in the sea or beside it: [shapes nothing may come up through, shapes of the
## water where boats lie]. Also what the cliffs' low rock at the water makes room for (D1, Cliffs.keep_clear).
static func in_the_way(s: Dictionary, dock_walk: float) -> Array:
	if Founding.is_site(s):                                   # (W1: a rock goes when a quay, pier or breakwall is begun in its place)
		return [[], []]
	match str(s.kind):
		"dock", "pier":
			var L := Piers.line_of(s, dock_walk)
			return [Piers.shapes(L, 0.5), Piers.shapes(L, float(Piers.cfg.course_keep))]
		"breakwall":
			if s.has("pts"):
				var out := Breakwall.shapes(s.pts, 0.5)
				if not (s.get("land", []) as Array).is_empty():    # G5: and its slope to the land
					out.append(PackedVector2Array(s.land))
				return [out, []]
		"quay":
			if s.has("poly"):                                  # Q1: none under it, none where boats lie along it
				return [Quay.parts(s.poly, 0.4), Quay.parts(s.poly, float(Piers.cfg.course_keep))]
		"slipway":
			return [[], [PlotField.service_shape(s, 2.0)]]
		"boatyard":                                            # S1 (v1.316): the water its boats are launched into and lie on
			var B: Array = cfg.get("yard_clear", [16.0, 9.0])
			var d: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
			var sd := Vector2(-d.y, d.x) * float(B[1])
			return [[], [PackedVector2Array([s.at - sd, s.at + sd, s.at + sd + d * float(B[0]), s.at - sd + d * float(B[0])])]]
	return [[], []]


## Clear the rocks that are in the way of what is built. Returns true if any changed.
static func update(services: Array, dock_walk: float) -> bool:
	if not on or all.is_empty():
		return false
	var asked := hash([services, dock_walk, Levelling.pads, all.size(), cleared])
	if asked == _looked:                                        # (every way over the sea asks for this first, and with the trading ship about one is asked for in each picture: 19 ms)
		return false
	var before := cleared.size()
	var deck := float(cfg.get("deck_clear", 1.0))
	var berth_top := float(cfg.get("berth_top", -1.0))
	for s in services:
		var kind := str(s.kind)
		var w := in_the_way(s, dock_walk)
		var under: Array = w[0]
		var near: Array = w[1]
		for r in all:
			if cleared.has(int(r.id)):
				continue
			var p: Vector2 = r.p
			var rr := float(r.s) * 0.45
			for poly in under:
				if _near_poly(p, rr, poly) and float(r.top) > (deck if kind != "breakwall" else float(cfg.get("wall_top", 0.8))):
					cleared[int(r.id)] = "through the deck of a %s" % kind
			for poly in near:
				if _near_poly(p, rr, poly) and (kind in ["slipway", "boatyard"] or float(r.top) > berth_top):
					cleared[int(r.id)] = "where boats tie up at a %s" % kind if not kind in ["slipway", "boatyard"] else ("on a boat ramp" if kind == "slipway" else "before a boatyard")
	redraw_due = cleared.size() != before or redraw_due
	_looked = hash([services, dock_walk, Levelling.pads, all.size(), cleared])
	return cleared.size() != before


static func _near_poly(p: Vector2, r: float, poly) -> bool:
	var pp := PackedVector2Array(poly)
	if Geometry2D.is_point_in_polygon(p, pp):
		return true
	for i in pp.size():
		var a := pp[i]
		var b := pp[(i + 1) % pp.size()]
		if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < r:
			return true
	return false


## Outlines boats keep clear of: the big rocks, grown by the distance a boat keeps from a pier. Always at least a
## sea-lane square across, so a small outline cannot miss every square's middle.
static func blocks() -> Array:
	if not on or ignore:
		return []
	var out := []
	var keep := float(Piers.cfg.get("course_keep", 3.75))
	var cell := float(SeaLanes.cfg.get("cell", 5.0))
	for r in standing():
		if float(r.s) < float(cfg.get("big", 1.8)) or float(r.top) < float(cfg.get("block_top", -1.2)):
			continue
		var rad := maxf(float(r.s) * 0.45 + keep, cell * 0.75)
		var poly := []
		for k in 10:
			poly.append((r.p as Vector2) + Vector2(cos(k * TAU / 10.0), sin(k * TAU / 10.0)) * rad)
		out.append(poly)
	return out


static func sig() -> String:
	if not on:
		return ""
	return "r%d/%d" % [all.size(), cleared.size()]


## Never shut a harbour in only because of rocks: for each way that is open with no rocks counted but shut with
## them, take away the big rocks nearest its start, one at a time, until it is open.
static func open_ways(ways: Array, set_blocks: Callable) -> void:
	if not on or not SeaLanes.is_set():
		return
	for w in ways:
		if SeaLanes.reaches(w[0], w[1]):
			continue
		ignore = true
		set_blocks.call()
		var free := SeaLanes.reaches(w[0], w[1])
		ignore = false
		set_blocks.call()
		if not free:
			continue                                           # shut by something else, not by rocks
		for t in 40:
			var best = null
			var bd := 1e9
			for r in standing():
				if float(r.s) < float(cfg.get("big", 1.8)):
					continue
				var d: float = Geometry2D.get_closest_point_to_segment(r.p, w[0], w[1]).distance_to(r.p)
				if d < bd:
					bd = d
					best = r
			if best == null:
				break
			cleared[int(best.id)] = "kept the way out to sea open"
			redraw_due = true
			set_blocks.call()
			if SeaLanes.reaches(w[0], w[1]):
				break
