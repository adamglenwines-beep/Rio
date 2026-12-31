class_name Calm
extends RefCounted
## How calm the water is, one answer for the rule and for the picture (BW1 part 2, 28 Dec 2026; before it the rule looked out in every direction and did not know
## where the waves come from, and the sea was drawn by numbers of its own). No drawing here.
## share() is how much of the swell gets to a spot, 0 to 1. The bare islands' part of it is a file (tools/sea/shore_waves.py: coves, headlands, lee sides); breakwalls
## and quays built in play take their part off it (kept_out). The sea is painted by exactly this number (scripts/shore_waves.gd lays it over the picture the water
## shader reads), and boats unload by it: band() makes three steps of it. Numbers and words: data/calm.json.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/calm.json"))


# ---------------------------------------------------------------- the sea round the islands as it is without anything built

static var _isles := {}              # {"img": seconds and share, one dot a metre, "land": 1 where land is, "w", "h", "lo", "to": the way the swell runs}; {} = not read yet


## All islands side by side as in the sea's other maps (Island.pack 1).
static func isles() -> Dictionary:
	if not _isles.is_empty():
		return _isles
	ready()
	var water: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/water.json"))
	var P: Dictionary = water.rolling.presets.get(str(water.rolling.preset), {})
	var a := deg_to_rad(float((P.get("waves", water.rolling.waves) as Array)[0][0]))
	var out := {"img": null, "land": PackedByteArray(), "w": 0, "h": 0, "lo": Vector2.ZERO, "to": Vector2(sin(a), -cos(a))}      # (as scripts/sea.gd has its first wave)
	if PlotField.land == "island" and Island.ready():
		var pk := Island.pack(1)
		var w := int(round(pk.size.x))
		var h := int(round(pk.size.y))
		var img := Image.create(w, h, false, Image.FORMAT_RGH)
		img.fill(Color(0.0, 1.0, 0.0))
		var land := Image.create(w, h, false, Image.FORMAT_L8)
		var mg := float(Island.sea.get("shore_margin", 32.0))
		for i in Island.isles.size():
			var isl: Dictionary = Island.isles[i]
			var hw := float(isl.half) + mg
			var side := int(round(2.0 * hw))
			var shift: Vector2 = isl.shift[1] if Island.isles.size() > 1 else Vector2.ZERO
			var at := Vector2i(((isl.at as Vector2) - Vector2(hw, hw) + shift - pk.lo).round())
			var path := "res://data/islands/%s_waves.bin" % str(isl.name)
			if FileAccess.file_exists(path):
				var raw := FileAccess.get_file_as_bytes(path).decompress(side * side * 4, FileAccess.COMPRESSION_DEFLATE)
				if raw.size() == side * side * 4:
					img.blit_rect(Image.create_from_data(side, side, false, Image.FORMAT_RGH, raw), Rect2i(0, 0, side, side), at)
				else:
					push_warning("%s does not fit its island: run tools/sea/shore_waves.py again" % path)
			var floor_ := "res://data/islands/%s_sea1_floor.bin" % str(isl.name)
			if not FileAccess.file_exists(floor_):
				floor_ = "res://data/islands/%s_floor.bin" % str(isl.name)
			if FileAccess.file_exists(floor_):
				var deep := FileAccess.get_file_as_bytes(floor_)
				if deep.size() == side * side * 2:
					var one := Image.create_from_data(side, side, false, Image.FORMAT_RH, deep)
					one.convert(Image.FORMAT_L8)                 # (under water: 0)
					land.blit_rect(one, Rect2i(0, 0, side, side), at)
		out.merge({"img": img, "land": land.get_data(), "w": w, "h": h, "lo": pk.lo}, true)
	_isles = out
	return out


## A new scene: the land may be another one.
static func fresh() -> void:
	_isles = {}


# ---------------------------------------------------------------- what is built in the way of the waves

## The straight pieces that stand in the way of waves, two points each, on the packed map: finished breakwalls, and the faces of finished quays that stand in the
## water (piers and docks stand on posts and let the waves through). HARB1: of one still being built its finished stretch, for the boats and in the picture (HarbourSite.calms).
static func segments(services: Array, to_map: Callable) -> PackedVector2Array:
	var out := PackedVector2Array()
	for o in services:
		if not str(o.kind) in ["breakwall", "quay"]:
			continue
		var s := HarbourSite.calms(o)
		if s.is_empty():
			continue
		var ring := PackedVector2Array()
		if str(s.kind) == "breakwall" and s.has("pts"):
			ring = Breakwall.plain(s.pts)
		elif str(s.kind) == "quay" and s.has("poly"):
			ring = Quay.outline(s.poly)
			if ring.size() > 0:
				ring.append(ring[0])
		out.append_array(pieces(ring, to_map, str(s.kind) == "quay"))
	return out


static func pieces(ring: PackedVector2Array, to_map: Callable, quay := false) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in ring.size() - 1:
		var a := ring[i]
		var b := ring[i + 1]
		if quay and minf(PlotField.height_raw(a.x, a.y), PlotField.height_raw(b.x, b.y)) >= 0.4:
			continue
		var ma: Vector2 = to_map.call(a)
		var mb: Vector2 = to_map.call(b)
		if not is_inf(ma.x) and not is_inf(mb.x):
			out.append(ma)
			out.append(mb)
	return out


## The part of the swell that these walls keep out at p (0 = none; all places on the packed map). A fan of lines is drawn back to where the waves come from, halfway
## between the open swell and the way the crests run at this spot, so waves come a little round a wall's end. Lines that end on land bring no waves anyway: they are
## left out, so a wall that shuts the last gap of a cove shuts all of it. Plain data only: also runs on a thread.
static func kept_out(p: Vector2, segs: PackedVector2Array, S: Dictionary, W: Dictionary) -> float:
	var far := float(W.reach)
	var close := PackedVector2Array()
	for i in range(0, segs.size(), 2):
		if Geometry2D.get_closest_point_to_segment(p, segs[i], segs[i + 1]).distance_squared_to(p) < far * far:
			close.append(segs[i])
			close.append(segs[i + 1])
	if close.is_empty():
		return 0.0
	var swell: Vector2 = S.to
	var way := swell
	var lo: Vector2 = S.lo
	var w := int(S.w)
	var h := int(S.h)
	var img: Image = S.img
	var x := int(p.x - lo.x)
	var y := int(p.y - lo.y)
	if img != null and x >= 0 and y >= 0 and x < w and y < h:
		var g := Vector2(img.get_pixel(mini(x + 3, w - 1), y).r - img.get_pixel(maxi(x - 3, 0), y).r, img.get_pixel(x, mini(y + 3, h - 1)).r - img.get_pixel(x, maxi(y - 3, 0)).r)
		way = g.normalized() + swell
		way = way.normalized() if way.length() > 0.3 else swell
	var fan := deg_to_rad(float(W.fan))
	var rays := maxi(int(W.rays), 3)
	var cut := PackedFloat32Array()
	var most := 0.0
	for i in rays:
		var to := p - way.rotated((2.0 * i / (rays - 1) - 1.0) * fan) * far
		var first := far
		for j in range(0, close.size(), 2):
			var hit: Variant = Geometry2D.segment_intersects_segment(p, to, close[j], close[j + 1])
			if hit != null:
				first = minf(first, p.distance_to(hit))
		cut.append(1.0 - smoothstep(0.55, 1.0, first / far))
		most = maxf(most, cut[i])
	if most <= 0.0:
		return 0.0
	var land: PackedByteArray = S.land
	var got := 0.0
	var all := 0.0
	for i in rays:
		var t := 2.0 * i / (rays - 1) - 1.0
		var weight := exp(-1.6 * t * t)
		if cut[i] < 1.0 and not land.is_empty():
			var back := -way.rotated(t * fan)
			var r := 4.0
			while r < float(W.land):
				var q := p - lo + back * r
				var qx := int(q.x)
				var qy := int(q.y)
				if qx < 0 or qy < 0 or qx >= w or qy >= h:
					break
				if land[qy * w + qx] > 0:
					weight = 0.0
					break
				r += maxf(3.0, r * 0.07)
		all += weight
		got += weight * cut[i]
	return float(W.takes) * got / all if all > 0.0 else float(W.takes)


const STEP := 2                      # metres between two spots that are worked out; what lies between is mixed from the four round it


## How much of the swell gets to q (on the packed map; INF = off it: open sea). known = what was worked out before for these walls ({} to begin with).
static func share(q: Vector2, segs: PackedVector2Array, known: Dictionary) -> float:
	if is_inf(q.x):
		return 1.0
	var S := isles()
	var lo: Vector2 = S.lo
	var out := bare(q)
	if segs.is_empty():
		return out
	var g := (q - lo - Vector2.ONE) / STEP
	var c := g.floor()
	var f := g - c
	var k: Array[float] = []
	for o: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
		var i := Vector2i(c + o)
		if not known.has(i):
			known[i] = kept_out(lo + Vector2(i) * STEP + Vector2.ONE, segs, S, cfg.walls)
		k.append(known[i])
	return out * (1.0 - lerpf(lerpf(k[0], k[1], f.x), lerpf(k[2], k[3], f.x), f.y))


## The same without anything built.
static func bare(q: Vector2) -> float:
	var S := isles()
	var x := int(q.x - (S.lo as Vector2).x)
	var y := int(q.y - (S.lo as Vector2).y)
	if S.img == null or is_inf(q.x) or q.x < (S.lo as Vector2).x or q.y < (S.lo as Vector2).y or x >= int(S.w) or y >= int(S.h):
		return 1.0
	return (S.img as Image).get_pixel(x, y).g


## The share of directions from `at` that look out to open sea. Which side of a wall its harbour is on goes by this (Field.wall_side); how calm the water is does not.
static func open_share(at: Vector2, blocked: Callable) -> float:
	ready()
	var n := int(cfg.rays)
	var far := float(cfg.look_m)
	var step := float(cfg.step_m)
	var open := 0
	for k in n:
		var d := Vector2.from_angle(TAU * float(k) / float(n))
		var clear := true
		var t := step
		while t <= far:
			if bool(blocked.call(at + d * t)):
				clear = false
				break
			t += step
		if clear:
			open += 1
	return float(open) / float(maxi(1, n))


## The step for a share of the swell: "open", "half" or "calm".
static func band(share: float) -> String:
	ready()
	if share <= float(cfg.calm_below):
		return "calm"
	if share <= float(cfg.half_below):
		return "half"
	return "open"


## How much faster a boat unloads and loads in this water than in open water (open water is the time the game had
## before v1.225, so no harbour loses by it).
static func speed(b: String) -> float:
	ready()
	return float(cfg.speed.get(b, 1.0))


## Hours a fishing boat takes to unload before its catch is ashore.
static func unload_h(b: String) -> float:
	ready()
	return float(cfg.unload_h) / speed(b)


static func words(b: String) -> String:
	ready()
	return str(cfg.words.get(b, "")).replace("{times}", times(b) if cfg.speed.has(b) else "{times}")


## A breakwall's card: what the water behind it is.
static func wall_words(b: String) -> String:
	return words("wall_" + b).replace("{times}", times(b))


## "twice as fast as", "33% faster than": what this water gives, in words.
static func times(b: String) -> String:
	var v := speed(b)
	if is_equal_approx(v, 2.0):
		return "twice as fast as"
	return "%d%% faster than" % roundi((v - 1.0) * 100.0)
