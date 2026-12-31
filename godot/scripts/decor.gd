extends RefCounted
## DECO1 (30 Dec 2026, Adam: "Decorations button ... lots of decorations around town"): the decorations the player put round the town, as a list, and what is saved of them. Rules only.
## Numbers and words: data/decorations.json. The tool: scripts/decor_tool.gd. Drawing: scripts/decor_view.gd. Used by preload, without a class_name.
##
## They are free and nothing in the game reads them. One: {"id", "k": its kind, and
##   ground: "at" (Vector2), "yaw", "size", "look"
##   wall:   "p" (Vector3, on the wall), "o" (Vector2, out of it)
##   line:   "a", "b" (its ends), "look"; an end: {"on": "wall" / "pole" / "post", "p" (Vector3), "o" (wall: out of it), "id" (post: the piece it is tied to)}}

static var cfg := {}
static var made: Array[Dictionary] = []
static var version := 0
static var _next := 1


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/decorations.json"))


static func words(k: String) -> String:
	ready()
	return str(cfg.words.get(k, ""))


static func kind(k: String) -> Dictionary:
	ready()
	return cfg.kinds.get(k, {})


static func how(m: Dictionary) -> String:
	return str(kind(m.k).get("how", ""))


static func reset() -> void:
	made = []
	_next = 1
	version += 1


static func add(m: Dictionary) -> Dictionary:
	if not m.has("id"):
		m["id"] = _next
	_next = maxi(_next, int(m.id) + 1)
	made.append(m)
	version += 1
	return m


static func drop(m: Dictionary) -> void:
	for i in made.size():
		if is_same(made[i], m):
			made.remove_at(i)
			version += 1
			return


static func by_id(id: int) -> Dictionary:
	for m in made:
		if int(m.id) == id:
			return m
	return {}


## The lines tied to this piece: they go with it.
static func tied(id: int) -> Array:
	return made.filter(func(m): return m.has("a") and (m.a.on == "post" and int(m.a.id) == id or m.b.on == "post" and int(m.b.id) == id))


# ------------------------------------------------------------------ a line

## How a line hangs between two spots: so many pieces, one more points.
static func curve(a: Vector3, b: Vector3, pieces := 0) -> PackedVector3Array:
	var L: Dictionary = cfg.line
	var long := a.distance_to(b)
	var n := pieces if pieces > 0 else maxi(4, ceili(long / float(L.step)))
	var sag := long * float(L.sag) + float(L.sag_m)
	var out := PackedVector3Array()
	for i in n + 1:
		var u := float(i) / n
		out.append(a.lerp(b, u) - Vector3(0, sag * 4.0 * u * (1.0 - u), 0))
	return out


## Spots along it, one every so many metres, the ends left free: [[where, which way it runs there], ...]
static func along(a: Vector3, b: Vector3, every: float) -> Array:
	var c := curve(a, b)
	var long := 0.0
	for i in c.size() - 1:
		long += c[i].distance_to(c[i + 1])
	var n := maxi(1, floori((long - every * 0.6) / every))
	var from := (long - (n - 1) * every) * 0.5
	var out := []
	var i := 0
	var gone := 0.0
	for k in n:
		var at := from + k * every
		while i < c.size() - 2 and gone + c[i].distance_to(c[i + 1]) < at:
			gone += c[i].distance_to(c[i + 1])
			i += 1
		var d := c[i].distance_to(c[i + 1])
		out.append([c[i].lerp(c[i + 1], clampf((at - gone) / maxf(d, 0.001), 0.0, 1.0)), (c[i + 1] - c[i]) / maxf(d, 0.001)])
	return out


## Washing along it: pieces of different widths, a little unevenly apart, never one over the other: [[where its middle is, which way it runs there, what hangs there], ...]
static func hung(a: Vector3, b: Vector3, K: Dictionary, id: int) -> Array:
	var c := curve(a, b)
	var long := 0.0
	for i in c.size() - 1:
		long += c[i].distance_to(c[i + 1])
	var room := long - 2.0 * float(K.ends)
	var names: Array = (K.hang as Dictionary).keys()
	var row := []                                                  # [what, where along the line its middle is]
	var gone := 0.0
	var before := ""
	while row.size() < 200:
		var gap := 0.0 if row.is_empty() else lerpf(K.gap[0], K.gap[1], float(absi(hash([id, row.size(), "gap"])) % 1000) / 999.0)
		var from := absi(hash([id, row.size(), "what"])) % names.size()
		var what := ""
		for k in names.size():                                     # (not two of a kind side by side, and at the end what still has room)
			var n := str(names[(from + k) % names.size()])
			if n != before and gone + gap + float(K.hang[n][0]) <= room:
				what = n
				break
		if what == "":
			break
		var wide := float(K.hang[what][0])
		row.append([what, gone + gap + wide * 0.5])
		gone += gap + wide
		before = what
	var out := []
	var i := 0
	var past := 0.0
	for q in row:
		var at: float = float(K.ends) + (room - gone) * 0.5 + float(q[1])
		while i < c.size() - 2 and past + c[i].distance_to(c[i + 1]) < at:
			past += c[i].distance_to(c[i + 1])
			i += 1
		var d := maxf(c[i].distance_to(c[i + 1]), 0.001)
		out.append([c[i].lerp(c[i + 1], clampf((at - past) / d, 0.0, 1.0)), (c[i + 1] - c[i]) / d, q[0]])
	return out


# ------------------------------------------------------------------ saved

static func to_save() -> Array:
	return made.map(out_of)


static func out_of(m: Dictionary) -> Dictionary:
	var o := {}
	for k in m:
		o[k] = out_of(m[k]) if m[k] is Dictionary else _num(m[k])
	return o


static func _num(v: Variant) -> Variant:
	if v is Vector2:
		return [snappedf(v.x, 0.001), snappedf(v.y, 0.001)]
	if v is Vector3:
		return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)]
	return v


static func from_save(list) -> void:
	ready()
	reset()
	for o in list if list is Array else []:
		if o is Dictionary and cfg.kinds.has(str(o.get("k", ""))):
			add(_into(o))


static func _into(o: Dictionary) -> Dictionary:
	var m := {}
	for k in o:
		var v = o[k]
		m[k] = _into(v) if v is Dictionary else Vector2(v[0], v[1]) if v is Array and v.size() == 2 else Vector3(v[0], v[1], v[2]) if v is Array and v.size() == 3 else int(v) if k in ["id", "look"] else v
	return m
