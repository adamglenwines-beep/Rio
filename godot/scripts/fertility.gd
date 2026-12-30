class_name Fertility
extends RefCounted
## O13 (28 Dec 2026): what grows where. Rules only: nothing here draws (scripts/fertility_view.gd does). For each crop every spot of an island gives a full
## harvest, half of one, or none: then it cannot be planted there. Where: data/islands/*.json (fertile); numbers and words: data/fertility.json.
## It is worked out from those numbers alone, so it is the same in every game, never changes and is not saved.

const NONE := 0
const HALF := 1
const FULL := 2

static var cfg := {}
static var picture := {}                  # what the wash is painted from, once made: {from, w, h, cell, bytes} (fertility_view.gd)
static var everywhere := false            # only for tests of the terraces themselves: every crop grows on every spot
static var _salt := {}                    # island -> PackedByteArray: 1 where salt pans may go
static var _busy := Mutex.new()           # (the picture is made beside the game, and a salt pan may be asked for meanwhile)


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/fertility.json"))


## The kinds in the order of the column: olives, vines, lemons, salt.
static func kinds() -> Array:
	ready()
	return cfg.kinds.order


static func title(kind: String) -> String:
	return str(cfg.kinds.salt.name if kind == "salt" else Terraces.crop_of(kind).name)


static func icon(kind: String) -> String:
	return str(cfg.kinds.salt.icon if kind == "salt" else Terraces.crop_of(kind).icon)


# ---------------------------------------------------------------- the land

## How good a spot is for a kind, 0 to 1: from 0.75 on a full harvest, from 0.25 on half of one. `p` in the sea's metres.
static func value(kind: String, p: Vector2) -> float:
	var i := Island.which(p.x, p.y)
	return value_on(i, kind, p - (Island.isles[i].at as Vector2)) if i >= 0 else 0.0


## The same on one island, in its own metres.
static func value_on(i: int, kind: String, p: Vector2) -> float:
	ready()
	if everywhere:
		return 1.0
	var s: Dictionary = Island.isles[i]
	var R = (s.cfg.get("fertile", {}) as Dictionary).get(kind)
	if R == null:
		return 0.0
	var h := Island._at_of(s, s.h, p.x + s.at.x, p.y + s.at.y)
	if h <= 0.0:
		return 0.0
	if kind == "salt":
		return 1.0 if _salt_at(i, p) else 0.0
	var S: float = str(s.name).length() + 3 * kind.length()
	var wave := (sin(p.x * 0.21 + S * 1.7) + sin(p.y * 0.24 - S * 2.3) + sin((p.x + p.y) * 0.13 + S * 0.9)) / 3.0
	var E: Dictionary = cfg.edge
	if R.has("half_above"):
		return clampf(0.75 + (float(R.half_above) + wave * float(E.high) - h) / float(E.soft), 0.5, 1.0)
	var best := 0.0
	for c in R.patches:
		best = maxf(best, 0.75 + 0.5 * (float(c[2]) + wave * float(E.patch) - Vector2(c[0], c[1]).distance_to(p)) / float(cfg.ring))
	return clampf(best, 0.0, 1.0)


static func level_of(v: float) -> int:
	return FULL if v >= 0.75 else HALF if v >= 0.25 else NONE


## What a spot gives for a kind: NONE, HALF or FULL.
static func level(kind: String, p: Vector2) -> int:
	return level_of(value(kind, p))


## For an island's chart: NONE, HALF ("some areas") or FULL (everywhere).
static func on_isle(i: int, kind: String) -> int:
	var R = (Island.isles[i].cfg.get("fertile", {}) as Dictionary).get(kind)
	return NONE if R == null else HALF if R is Dictionary and R.has("patches") else FULL


# ---------------------------------------------------------------- the harvest

## THE HARVEST: how much of a full one a house gets of this crop, 1 or cfg.half. `near` = the house's distances (PlotField.near_dists), which say what ground
## the terrace it works on has. It is part of them, and so of what the trades' day is known by (field_daily.gd _ahead_sig).
static func harvest(kind: String, near: Dictionary) -> float:
	return float((near.get("soil", {}) as Dictionary).get(kind, 1.0))


## The order in which a grower takes the fields within his reach (the lowest first): green ground before yellow, then the nearest. Half a harvest beside the
## house is never more than a whole one at the end of his way.
static func rank(kind: String, d: float, soil: float) -> float:
	var T: Dictionary = Trades.cfg.trades[Terraces.crop_of(kind).trade] if Terraces.is_crop(kind) else {}
	var most := float(T.get("near_within", INF))
	return d + 2.0 * most * (1.0 - minf(soil, 1.0)) if d <= most else d + 2.0 * most      # (GROW1: and young vines after yellow ground, the less they bear the later)


## A wall's ground for a crop: {sown (square metres of its flat where it grows), full (of those, with a full harvest), level (of the wall: FULL where half of
## what is planted or more is green; NONE: it cannot be planted)}. Red ground stays bare.
static func of_wall(w: Dictionary, kind: String) -> Dictionary:
	var had: Dictionary = w.get_or_add("soil", {})
	if had.has(kind):
		return had[kind]
	var s: Dictionary = Island.isles[w.isle]
	var h: PackedFloat32Array = s.h
	var n: int = s.n
	var ws: Dictionary = w.get("whole", w.w)
	var all := 0.0
	var sown := 0.0
	var full := 0.0
	for q in ws:
		if ws[q] > 0.5 and h[q] > w.K * Terraces.H + Terraces.LEAN and h[q] < Terraces.top_of(w):      # (the same squares as in Terraces.area)
			all += 1.0
			var l := level_of(value_on(w.isle, kind, Vector2(q % n, q / n) - Vector2(s.half, s.half)))
			sown += 1.0 if l > NONE else 0.0
			full += 1.0 if l == FULL else 0.0
	var no := sown < float(Terraces.cfg.crops.least_area) and sown < all * 0.5
	had[kind] = {"sown": sown, "full": full, "level": NONE if no or sown == 0.0 else FULL if full * 2.0 >= sown else HALF}
	return had[kind]


# ---------------------------------------------------------------- salt

static func _salt_at(i: int, p: Vector2) -> bool:
	var s: Dictionary = Island.isles[i]
	var q := (p + Vector2(s.half, s.half)).round()
	var n: int = s.n
	return q.x >= 0 and q.y >= 0 and q.x < n and q.y < n and salt_map(i)[int(q.y) * n + int(q.x)] == 1


## Where salt pans may go on an island, a byte for each square metre: level ground by the sea, in pieces large enough.
static func salt_map(i: int) -> PackedByteArray:
	_busy.lock()
	if not _salt.has(i):
		_salt[i] = _salt_made(i)
	var out: PackedByteArray = _salt[i]
	_busy.unlock()
	return out


static func _salt_made(i: int) -> PackedByteArray:
	ready()
	var s: Dictionary = Island.isles[i]
	var n: int = s.n
	var h: PackedFloat32Array = s.h
	var sd: PackedFloat32Array = s.sd
	var C: Dictionary = cfg.salt
	var from := float(C.from)
	var to := float(C.to)
	var shore := float(C.shore)
	var rise := float(C.rise)
	var round_ := []
	for a in 8:
		var v := Vector2.from_angle(a * PI / 4.0) * 4.0
		round_.append(roundi(v.y) * n + roundi(v.x))
	var out := PackedByteArray()
	out.resize(n * n)
	for z in range(4, n - 4):
		for x in range(4, n - 4):
			var k := z * n + x
			var y := h[k]
			if y <= from or y >= to or sd[k] <= 0.0 or sd[k] >= shore:
				continue
			var lo := y
			var hi := y
			for o: int in round_:
				lo = minf(lo, h[k + o])
				hi = maxf(hi, h[k + o])
			out[k] = 2 if hi - lo < rise else 0                    # (2: not yet counted)
	for k in out.size():
		if out[k] != 2:
			continue
		var piece := PackedInt32Array([k])
		out[k] = 1
		var at := 0
		while at < piece.size():
			for o: int in [1, -1, n, -n]:
				if out[piece[at] + o] == 2:
					out[piece[at] + o] = 1
					piece.append(piece[at] + o)
			at += 1
		if piece.size() < int(C.least):
			for q in piece:
				out[q] = 0
	return out


# ---------------------------------------------------------------- the picture for the wash

## The whole sea from above, a spot each `cell` metres: red = olives, green = vines, blue = lemons, alpha = salt, as value() has them. Made beside the game.
static func make_picture() -> Dictionary:
	ready()
	var box := Rect2()
	for s in Island.isles:
		var r := Rect2((s.at as Vector2) - Vector2(s.half, s.half), Vector2(s.half, s.half) * 2.0)
		box = r if box.size == Vector2.ZERO else box.merge(r)
	var cell := float(cfg.look.cell)
	var wide := int(box.size.x / cell) + 1
	var high := int(box.size.y / cell) + 1
	var out := PackedByteArray()
	out.resize(wide * high * 4)
	var ks := kinds()
	for i in Island.isles.size():
		var s: Dictionary = Island.isles[i]
		var own: Dictionary = s.cfg.get("fertile", {})
		var a := (((s.at as Vector2) - Vector2(s.half, s.half) - box.position) / cell).floor()
		var b := (((s.at as Vector2) + Vector2(s.half, s.half) - box.position) / cell).ceil()
		for z in range(int(a.y), mini(int(b.y) + 1, high)):
			for x in range(int(a.x), mini(int(b.x) + 1, wide)):
				var p := box.position + Vector2(x + 0.5, z + 0.5) * cell - (s.at as Vector2)
				var q := p + Vector2(s.half, s.half)
				if s.h[clampi(int(q.y), 0, int(s.n) - 1) * int(s.n) + clampi(int(q.x), 0, int(s.n) - 1)] < -2.0:      # (well out at sea)
					continue
				for j in 4:
					if own.has(ks[j]):
						out[(z * wide + x) * 4 + j] = roundi(value_on(i, ks[j], p) * 255.0)
	return {"from": box.position, "w": wide, "h": high, "cell": cell, "bytes": out}
