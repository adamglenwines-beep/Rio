class_name HarbourMaster
extends RefCounted
## M1 (stone and quay run): one harbour master gives every boat of a town its place, so no two overlap. Rules only: nothing here
## draws or reads the ground. scripts/mooring.gd hands it the facts and draws what it says. Numbers: data/mooring.json.
##
## A boat: {"key", "kind", "ln", "bm" (length and beam), "need" (water), "town", "drop" (where it wants to be near), "reach"
## (metres, INF = the whole town), "ramp" (may live on a boat ramp), "beach": false (never drawn up: a cargo boat must float)}. Handed over in the order they may choose.
## The world W: {"hosts": [{"id", "town", "line" (as Piers.line_of), "sides": [1, -1]}], "ramps": [{"id", "town", "at"}],
## "solids": [what no boat may touch, each from solid()], "depth": (Vector2) -> metres of water, "beach": (town) -> [{"at", "dir", ...}],
## "buoys": (town, big) -> [{"at", "cost"}]}.
## A place: {"how": "deck" / "ramp" / "beach" / "buoy", "at", "yaw", "poly", "lane", "way": [the first metres out], "land": where the
## catch comes ashore, "along": metres of deck to the shore, "id": what is stored, so a boat keeps its place}.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/mooring.json"))


## Everybody's place. `kept` = {key: id} from before: a boat stays where it is while that still works.
static func allot(boats: Array, W: Dictionary, kept := {}) -> Dictionary:
	ready()
	var out := {}
	var taken := []                                           # places given so far
	for b in boats:
		if kept.has(b.key):
			var sp := _again(b, kept[b.key], W, taken, out)
			if not sp.is_empty():
				_give(out, taken, b, sp)
	var off := {}                                             # towns where a new big boat found gozzi in all the deep berths
	for b in boats:
		if not out.has(b.key):
			_give(out, taken, b, _first(b, W, taken, out))
			if is_big(b) and not kept.is_empty() and str(out.get(b.key, {}).get("how", "buoy")) == "buoy":
				off[int(b.town)] = true
	if not off.is_empty():                                    # Q3: there the gozzi choose again after it
		var keep := {}
		for b in boats:
			if kept.has(b.key) and not (off.has(int(b.town)) and not is_big(b) and str(kept[b.key].get("how", "")) == "deck"):
				keep[b.key] = kept[b.key]
		if keep.size() < kept.size():
			return allot(boats, W, keep)
	_ways_out(out, W)
	return out


static func _give(out: Dictionary, taken: Array, b: Dictionary, sp: Dictionary) -> void:
	if sp.is_empty():
		return
	sp["key"] = b.key
	sp["kind"] = b.kind
	sp["town"] = b.town
	sp["bm"] = b.bm
	out[b.key] = sp
	taken.append(sp)


static func is_big(b: Dictionary) -> bool:
	return str(b.kind) != "gozzo"


## The first place that suits, in Adam's order: a ramp of its own, a dock, pier or quay (nearest to its drop-off first), an
## empty beach (gozzi), a buoy.
static func _first(b: Dictionary, W: Dictionary, taken: Array, out: Dictionary) -> Dictionary:
	if bool(b.get("ramp", false)):
		var best := {}
		var bd := float(b.reach)
		for r in W.get("ramps", []):
			var d := (r.at as Vector2).distance_to(b.from)
			if d <= bd and _ramp_free(r.id, out):
				bd = d
				best = r
		if not best.is_empty():
			return _on_ramp(best)
	var hosts: Array = W.hosts.filter(func(h): return int(h.town) == int(b.town) and (h.line.at as Vector2).distance_to(b.get("from", b.drop)) <= float(b.reach))
	hosts.sort_custom(func(x, y): return (x.line.at as Vector2).distance_to(b.drop) < (y.line.at as Vector2).distance_to(b.drop))
	for h in hosts:
		var sp := _on_deck(b, h, W, taken)
		if not sp.is_empty():
			return sp
	if not is_big(b) and bool(b.get("beach", true)):
		var spots: Array = W.beach.call(int(b.town))
		var best := {}
		var bd := INF
		for s in spots:
			var d := (s.at as Vector2).distance_to(b.drop)
			if d < bd and d <= float(b.reach) + 40.0:
				var sp := _on_beach(b, s, W, taken)
				if not sp.is_empty():
					bd = d
					best = sp
		if not best.is_empty():
			return best
	for s in W.buoys.call(int(b.town), is_big(b)):
		var sp := _on_buoy(b, s, W, taken)
		if not sp.is_empty():
			return sp
	return {}


static func _ramp_free(id: String, out: Dictionary) -> bool:
	for k in out:
		if out[k].how == "ramp" and str(out[k].id.ramp) == id:
			return false
	return true


static func _on_ramp(r: Dictionary) -> Dictionary:
	return {"how": "ramp", "at": r.at, "yaw": 0.0, "poly": [], "lane": [], "way": [], "land": r.at, "along": 0.0, "id": {"how": "ramp", "ramp": r.id}}


## The same place as before, if it still stands and is still free.
static func _again(b: Dictionary, id: Dictionary, W: Dictionary, taken: Array, out: Dictionary) -> Dictionary:
	match str(id.get("how", "")):
		"ramp":
			for r in W.get("ramps", []):
				if str(r.id) == str(id.ramp) and bool(b.get("ramp", false)) and _ramp_free(r.id, out):
					return _on_ramp(r)
		"deck":
			for h in W.hosts:
				if str(h.id) == str(id.host) and int(h.town) == int(b.town):
					return _deck_place(b, h, float(id.side), float(id.t), W, taken)
		"beach":
			for s in W.beach.call(int(b.town)):
				if (s.at as Vector2).distance_to(id.at) < 0.3 and not is_big(b):
					return _on_beach(b, s, W, taken)
		"buoy":
			if not id.has("row") and W.buoys.call(int(b.town), is_big(b)).any(func(s): return s.has("row")):
				return {}                                         # BUOY1: from a save of before the rows: it finds its place in one now
			for s in W.buoys.call(int(b.town), is_big(b)):
				if (s.at as Vector2).distance_to(id.at) < 0.3:
					return _on_buoy(b, s, W, taken)
	return {}


# ------------------------------------------------------------------ at a dock, pier or quay

static func _on_deck(b: Dictionary, h: Dictionary, W: Dictionary, taken: Array) -> Dictionary:
	var L: Dictionary = h.line
	if is_big(b):                                             # alongside, from the deep end in
		var t := float(L.len) - float(cfg.big.end_keep) - float(b.ln) * 0.5
		while t >= float(b.ln) * 0.5:
			for side in h.sides:
				var sp := _deck_place(b, h, float(side), t, W, taken)
				if not sp.is_empty():
					return sp
			t -= float(cfg.big.step)
	else:                                                     # nose in, from the shore out: the shallow part
		var every := float(cfg.gozzo.every) if not L.has("bend") else 1.0   # (D3: along a curve as close as they fit: sterns draw together in a bay)
		var keep := float(L.get("keep", cfg.gozzo.shore_keep))  # (a quay has no shallow end to keep off)
		var n := int(floor((float(L.len) - float(b.bm) * 0.5 - keep) / every))
		for k in n + 1:
			for side in h.sides:
				var sp := _deck_place(b, h, float(side), keep + k * every, W, taken)
				if not sp.is_empty():
					return sp
	return {}


## Where a catch is handed up: on a deck's near side, or a step in on a quay.
static func _land(L: Dictionary, foot: Vector2, p: Vector2, half: float) -> Vector2:
	return foot - p * float(L["in"]) if L.has("quay") else foot + p * half * 0.6


static func _deck_place(b: Dictionary, h: Dictionary, side: float, t: float, W: Dictionary, taken: Array) -> Dictionary:
	Piers.ready()
	var L: Dictionary = h.line
	if L.has("quay") and t > float(L.len):                    # (a kept place on a quay that is shorter now)
		return {}
	var d: Vector2 = L.dir
	var p := Vector2(-d.y, d.x) * side
	var foot: Vector2 = (L.at as Vector2) + d * t
	var half := float(L.get("walk_w", Piers.cfg.walk_width)) * 0.5
	var ln := float(b.ln)
	var bm := float(b.bm)
	var id := {"how": "deck", "host": str(h.id), "side": side, "t": t}
	if L.has("bend"):                                         # D3: a curved edge: gozzi square to it where they lie, big boats along it where it is straight enough
		var by := Quay.beside(L, t, ln) if is_big(b) else Quay.spot(L, t)
		foot = by[0]
		d = by[1]
		p = by[2]
		if is_big(b) and float(by[3]) > float(Quay.cfg.berths.straight):
			return {}
	if is_big(b):
		if t + ln * 0.5 > float(L.walk):
			half = maxf(half, float(L.get("head_w", Piers.cfg.head_width)) * 0.5)
		if t - ln * 0.5 < 0.0 or t + ln * 0.5 > float(L.len) + 0.01:
			return {}
		var at := foot + p * (half + float(cfg.big.off) + bm * 0.5)
		var poly := hull(at, d, ln, bm, float(cfg.big.gap) * 0.5, 0.1)
		if not _afloat(at, d, ln, bm, float(b.need), W) or _hits(poly, W.solids) or _on_places(poly, taken, true):
			return {}
		for go in [d * (float(L.len) - t + ln * 0.5 + 3.0), p * (float(cfg.gozzo.astern) + 7.0)]:   # straight ahead if nothing lies there, else sideways off the deck
			var lane := strip(at, at + go, bm + 0.5, ln if (go as Vector2).dot(d) < 0.1 else bm)
			if not _hits(lane, W.solids) and not _on_places(lane, taken, false) and _wet(at, at + go, float(b.need), W):
				var ends := [p * half + d * (ln * 0.46), p * half - d * (ln * 0.46)]
				if L.has("bend"):
					ends = [(Quay.spot(L, t + ln * 0.46)[0] as Vector2) - foot, (Quay.spot(L, t - ln * 0.46)[0] as Vector2) - foot]
				return {"how": "deck", "at": at, "yaw": atan2(d.x, d.y), "poly": hull(at, d, ln, bm), "lane": lane, "way": [at + go], "land": _land(L, foot, p, half), "along": 0.0 if L.has("quay") else t, "id": id,
					"tie": [[Vector3(0, 0, ln * 0.40), ends[0]], [Vector3(0, 0, -ln * 0.40), ends[1]]], "foot": foot}
		return {}
	if t + bm * 0.5 + 0.1 > float(L.walk):                    # beside the wider head
		half = maxf(half, float(L.get("head_w", Piers.cfg.head_width)) * 0.5)
	var turn := deg_to_rad(float(cfg.gozzo.turn)) * (float(absi(hash([str(h.id), side, roundi(t * 10.0)])) % 201) / 100.0 - 1.0)
	var head := (-p).rotated(turn)
	var c := foot + p * (half + float(cfg.gozzo.bow_gap) + ln * 0.5)
	var box := hull(c, head, ln, bm, 0.0, float(cfg.clear) * 0.5)
	if not _afloat(c, head, ln, bm, float(b.need), W) or _hits(box, W.solids) or _on_places(box, taken, true):
		return {}
	var back := c + p * float(cfg.gozzo.astern)
	var ln2 := strip(c + p * ln * 0.5, back, bm + 0.4, 0.0)
	if _hits(ln2, W.solids) or _on_places(ln2, taken, false) or not _wet(c, back, float(cfg.gozzo.lane_depth), W):
		return {}
	return {"how": "deck", "at": c, "yaw": atan2(head.x, head.y), "poly": hull(c, head, ln, bm), "lane": ln2, "way": [back], "land": _land(L, foot, p, half), "along": 0.0 if L.has("quay") else t, "id": id,
		"tie": [[Vector3(0, 0, ln * 0.47), p * (half - 0.1)]], "foot": foot}


# ------------------------------------------------------------------ on the beach, on a buoy

static func _on_beach(b: Dictionary, s: Dictionary, W: Dictionary, taken: Array) -> Dictionary:
	var d: Vector2 = s.dir
	var poly := hull(s.at, d, float(b.ln), float(b.bm), 0.2, float(cfg.beach.side_keep))
	var lane := strip((s.at as Vector2) + d * float(b.ln) * 0.5, (s.at as Vector2) + d * float(cfg.beach.front), float(b.bm) + 0.4, 0.0)
	var far := strip((s.at as Vector2) + d * float(b.ln) * 0.5, (s.at as Vector2) + d * (float(cfg.beach.front) + float(cfg.beach.way_out)), float(b.bm) + 0.4, 0.0)   # no buoys straight ahead
	if _hits(poly, W.solids) or _on_places(poly, taken, true) or _hits(lane, W.solids) or _on_places(far, taken, true):   # (v1.330: nor across another's way out: two beached boats sailed into each other)
		return {}
	return {"how": "beach", "at": s.at, "yaw": atan2(d.x, d.y), "poly": hull(s.at, d, float(b.ln), float(b.bm)), "lane": far, "way": [], "land": s.at, "along": 0.0,
		"beach": s, "id": {"how": "beach", "at": s.at}}


## P2 (27 Dec 2026): how far a gozzo backs off this beach place of its before it turns round, and which rocks give way to it there: {"astern": metres, "turns": for
## SeaRocks.set_aside}. Which place a boat gets does not hang on it: the switch "Pull the boats up" must not change where the catch comes ashore. As far as everywhere (data/beach_haul.json
## glide.astern) if its whole hull has room to turn there; else the first other distance that has; else where only rocks are in the way (they are not
## drawn then); else, between walls or on a shallow shore, as far as everywhere all the same.
static func backs_off(b: Dictionary, s: Dictionary, W: Dictionary) -> Dictionary:
	var C: Dictionary = BeachHaul.cfg.glide
	var depth: Callable = W.depth
	var d: Vector2 = s.dir
	var at: Vector2 = s.at
	var a := BeachHaul.launch(s, func(p: Vector2) -> float: return -float(depth.call(p)))
	var swings := float(C.swings)
	var high: Array = W.solids.filter(func(o): return float(o.get("top", 0.0)) > -float(C.under))
	var walls: Array = high.filter(func(o): return not o.has("top"))
	for solid_ in [high, walls]:
		for more in [C.astern] + (C.less as Array):
			var turn := at + d * (a + float(more))
			var round_ := []                                      # the round its whole hull sweeps there
			for k in 12:
				round_.append(turn + Vector2.from_angle(k * TAU / 12.0) * swings)
			var out := strip(at + d * float(b.ln) * 0.5, turn + d * swings, float(b.bm) + 0.4, 0.0)
			if _hits(out, solid_) or solid_.any(func(o): return (o.c as Vector2).distance_to(turn) <= float(o.r) + swings and Plots._overlap(round_, o.p)) or not _wet(at + d * a, turn + d * swings, float(cfg.beach.keel), W):
				continue
			return {"astern": float(more), "turns": [] if solid_ == high else [[PackedVector2Array(out), true], [PackedVector2Array(round_), true]], "room": true}
	var from := at + d * (a + float(C.astern))
	return {"astern": float(C.astern), "room": false,
		"turns": [[PackedVector2Array(strip(at + d * float(b.ln) * 0.5, from + d * swings, float(b.bm) + 0.4, 0.0)), true], [PackedVector2Array(strip(from - d * swings, from + d * swings, swings * 2.0, 0.0)), true]]}


static func swing() -> Vector2:
	ready()
	var a := deg_to_rad(float(cfg.buoy.swing))
	return Vector2(sin(a), -cos(a))                           # a bearing: 0 = north (up the map), 90 = east


static func _on_buoy(b: Dictionary, s: Dictionary, W: Dictionary, taken: Array) -> Dictionary:
	var at: Vector2 = s.at
	var h: Vector2 = s.get("h", swing())
	var poly := hull(at, h, float(b.ln), float(b.bm), 1.0, 1.0)
	if not _afloat(at, h, float(b.ln), float(b.bm), float(b.need) + float(cfg.buoy.extra_depth), W) or _hits(poly, W.solids) or _on_places(poly, taken, true):
		return {}
	var float_at := at + h * (float(b.ln) * 0.5 + 1.6)
	return {"how": "buoy", "at": at, "yaw": atan2(h.x, h.y), "poly": hull(at, h, float(b.ln), float(b.bm)), "lane": [], "way": [at - h * float(cfg.buoy.along[1 if is_big(b) else 0]) * 0.5], "land": at,
		"along": 0.0, "float": float_at, "head": s.get("head", h), "id": {"how": "buoy", "at": at, "row": s.get("row", at), "head": s.get("head", Vector2.ZERO), "big": is_big(b)}}


## BUOY1 (31 Dec 2026): boats in rows at the buoys, like in Vernazza. The places of one block of rows: `o` = the first place, `off` = away from the shore or quay,
## `head` = the way the boats point (off or against it). The first row fills from `o` to both sides as far as there is room, the next lie behind it, further out.
## `free`: does this outline keep clear of the ways, in calm water? Each place: {"at", "h": its own heading, a few degrees off, "head", "row": o}.
static func rows(o: Vector2, off: Vector2, head: Vector2, ln: float, bm: float, need: float, big: bool, W: Dictionary, free: Callable) -> Array:
	ready()
	var R: Dictionary = cfg.buoy.rows
	var i := 1 if big else 0
	var s := Vector2(-off.y, off.x)
	var l := float(cfg.buoy.along[i])
	var out := []
	for r in int(R.deep):
		var shut := {}
		for k in range(1, int(R.wide) * 2 + 1):                  # 0, 1, -1, 2, -2 ...
			var side := 1 if k % 2 == 0 else -1
			if shut.has(side) or out.size() >= (r + 1) * int(R.wide):
				continue
			var at := o + off * l * r + s * side * (k / 2) * float(cfg.buoy.across[i])
			var h := head.rotated(deg_to_rad(float(R.askew)) * (posmod(hash(Vector2i((at * 10.0).round())), 1001) / 500.0 - 1.0))
			var back := at - head * l * 0.5                       # (it backs off its buoy that far, and leaves between the rows)
			var poly := hull(at, head, ln, bm, 1.0, 1.0)
			if _afloat(at, h, ln, bm, need, W) and _wet(at, back, 0.4, W) and not _hits(poly, W.solids) and not _hits(strip(at, back, bm + 0.4, 0.0), W.solids) and free.call(at, poly):
				out.append({"at": at, "h": h, "head": head, "row": o})
			else:
				shut[side] = true
				if k == 1:
					return out
	return out


## BUOY1: which way is away from the shore here? ZERO: no land near.
static func off_shore(at: Vector2, W: Dictionary) -> Vector2:
	var sum := Vector2.ZERO
	for k in 24:
		var d := Vector2.from_angle(k * TAU / 24.0)
		for r in range(8, 65, 8):
			if float(W.depth.call(at + d * r)) < 0.0:
				sum -= d / float(r)
				break
	return sum.normalized() if sum.length() > 0.02 else Vector2.ZERO


## Boats on buoys leave by the lane between two rows, past the last boat of the row, on the side that is clear and nearer.
static func _ways_out(out: Dictionary, W: Dictionary) -> void:
	for k in out:
		var sp: Dictionary = out[k]
		if sp.how == "deck":                                  # along the outside of the row, past the end of the deck
			var from: Vector2 = sp.way[sp.way.size() - 1]
			for h2 in W.hosts:
				if str(h2.id) == str(sp.id.host):
					var d: Vector2 = h2.line.dir                        # (off a quay: straight out from where it lies)
					var rest := float(h2.line.len) + 7.0 - (from - (h2.line.at as Vector2)).dot(d)
					if h2.line.has("quay"):
						d = ((sp.at as Vector2) - sp.foot).normalized()
						rest = float(cfg.gozzo.astern)
					var others := out.values().filter(func(o): return o.key != sp.key)
					for more in [rest, rest * 0.6]:
						if rest < 1.0:
							break
						var wide := float(sp.get("bm", 2.2)) + 0.5
						var way := strip(from, from + d * more, wide, 0.0)
						if _wet(from, from + d * more, 0.35, W) and not _hits(way, W.solids) and not _on_places(way, others, false):
							sp.way.append(from + d * more)
							break
			continue
		if sp.how != "buoy":
			continue
		var h: Vector2 = sp.head
		var s := Vector2(-h.y, h.x)
		var q: Vector2 = sp.way[0]
		var lo := q.dot(s)
		var hi := lo
		for k2 in out:
			var o: Dictionary = out[k2]
			if o.how == "buoy" and absf(((o.at as Vector2) - q).dot(h)) < 20.0 and absf((o.at as Vector2).dot(s) - q.dot(s)) < 80.0:
				lo = minf(lo, (o.at as Vector2).dot(s))
				hi = maxf(hi, (o.at as Vector2).dot(s))
		var tries := [s * (hi - q.dot(s) + 6.0), -s * (q.dot(s) - lo + 6.0)]
		if (tries[0] as Vector2).length() > (tries[1] as Vector2).length():
			tries.reverse()
		for go in tries:
			if _wet(q, q + go, 0.4, W) and not _hits(strip(q, q + go, 2.6, 0.0), W.solids):
				sp.way.append(q + go)
				break


# ------------------------------------------------------------------ shapes

## A boat's outline: `h` = the way it points; `fore`, `sides` = grown by this much.
static func hull(at: Vector2, h: Vector2, ln: float, bm: float, fore := 0.0, sides := 0.0) -> Array:
	var s := Vector2(-h.y, h.x) * (bm * 0.5 + sides)
	var f := h * (ln * 0.5 + fore)
	return [at - f - s, at - f + s, at + f + s, at + f - s]


## The strip a boat sweeps from a to b: `wide` across, or `across` where it moves sideways.
static func strip(a: Vector2, b: Vector2, wide: float, across: float) -> Array:
	var d := (b - a).normalized()
	var s := Vector2(-d.y, d.x) * maxf(wide, across) * 0.5
	return [a - s, a + s, b + s, b - s]


## Something solid, ready for quick looks: {"p": its outline, "c", "r": a circle round it}.
static func solid(poly: Array) -> Dictionary:
	var c := Vector2.ZERO
	for q in poly:
		c += q / float(poly.size())
	var r := 0.0
	for q in poly:
		r = maxf(r, c.distance_to(q))
	return {"p": poly, "c": c, "r": r}


static func _hits(poly: Array, others: Array) -> bool:
	var c: Vector2 = (poly[0] + poly[2]) * 0.5
	var r := c.distance_to(poly[0])
	for o in others:
		if (o.c as Vector2).distance_to(c) <= float(o.r) + r and Plots._overlap(poly, o.p):
			return true
	return false


## Does this shape touch a place already given (or, for a new hull, the way out of one)?
static func _on_places(poly: Array, taken: Array, lanes_too: bool) -> bool:
	var c: Vector2 = (poly[0] + poly[2]) * 0.5
	var r := c.distance_to(poly[0])
	for t in taken:
		if t.poly.is_empty() or (t.at as Vector2).distance_to(c) > r + 45.0:
			continue
		if Plots._overlap(poly, t.poly) or (lanes_too and not t.lane.is_empty() and Plots._overlap(poly, t.lane)):
			return true
	return false


static func _afloat(at: Vector2, h: Vector2, ln: float, bm: float, need: float, W: Dictionary) -> bool:
	for k in [-0.35, 0.0, 0.35]:
		if float(W.depth.call(at + h * ln * float(k))) < need:
			return false
	for q in hull(at, h, ln, bm):
		if float(W.depth.call(q)) < 0.2:
			return false
	return true


static func _wet(a: Vector2, b: Vector2, need: float, W: Dictionary) -> bool:
	var n := maxi(1, int(ceil(a.distance_to(b) / 1.5)))
	for k in n + 1:
		if float(W.depth.call(a.lerp(b, float(k) / n))) < need:
			return false
	return true


## How many gozzi, or how many big boats, one dock or pier would take with nobody there: [gozzi, big].
static func room(h: Dictionary, W: Dictionary, gozzo: Dictionary, big: Dictionary) -> Array:
	ready()
	var n := []
	for b in [gozzo, big]:
		var taken := []
		while taken.size() < 90:
			var sp := _on_deck(b, h, W, taken)
			if sp.is_empty():
				break
			taken.append(sp)
		n.append(taken.size())
	return n


## Pairs of boats that overlap (for the test): [[key, key], ...].
static func clashes(spots: Dictionary) -> Array:
	var out := []
	var ks := spots.keys()
	for i in ks.size():
		for j in range(i + 1, ks.size()):
			var a: Dictionary = spots[ks[i]]
			var b: Dictionary = spots[ks[j]]
			if a.poly.is_empty() or b.poly.is_empty():
				if a.how == "ramp" and b.how == "ramp" and a.id.ramp == b.id.ramp:
					out.append([ks[i], ks[j]])
			elif Plots._overlap(a.poly, b.poly):
				out.append([ks[i], ks[j]])
	return out
