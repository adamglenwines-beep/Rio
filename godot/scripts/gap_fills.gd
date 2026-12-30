extends RefCounted
## N14, N15 (28 Dec 2026): the gaps the player filled, as a list, and what is saved of them. Rules only. The tool: scripts/gap_tool.gd. Used by preload, without a class_name.
##
## One: {"fill": which (data/gaps.json fills), "at", "area", "floors": [{"poly", "y"}], "steps": [[head, way down, how many, half its width, height at the head]],
##  "open": [[from a lane?, the spot, the way out, which floor]], "things": [{"p", "v", "at", "y", "yaw", "s"}], "rows": [[a, b, y, sort]], "coin", "stone", "parts", "town", "seed"}
## YARD1: the ground of a building on a plot of four corners (scripts/own_plot.gd) is kept here too, with "of" = the building's spot, "wall" = where its low wall stands ("high", "thick"), and "mat" for
## each floor. It belongs to its building: the tool that fills gaps leaves it alone, it never gives way, and it goes when its building goes.

static var cfg := {}
static var made: Array = []
static var version := 0                     # goes up whenever the list changes
static var around: Array = []               # FS1: the ground round placed buildings (scripts/place_ground.gd), of the same make; drawn with these, worked out from the town, never saved
static var looks := {}                      # FS1: and what each kind of it is made of


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/gaps.json"))
		var own: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/own_plots.json"))      # YARD1
		for k in own.kinds:
			looks["own:" + k] = own.kinds[k].look


static func reset() -> void:
	made = []
	around = []
	version += 1


static func words(k: String) -> String:
	ready()
	return str(cfg.words[k])


## FS1: all there is to draw, and what it is made of.
static func all() -> Array:
	return made + around


static func look(fill: String) -> Dictionary:
	return looks[fill] if looks.has(fill) else cfg.fills[fill]


static func add(m: Dictionary) -> void:
	made.append(m)
	version += 1


static func drop(m: Dictionary) -> void:
	made = made.filter(func(o): return not is_same(o, m))
	version += 1


static func covers(m: Dictionary, p: Vector2) -> bool:
	return (m.floors as Array).any(func(F): return Geometry2D.is_point_in_polygon(p, F.poly))


## The one that lies here, or {}. (YARD1: the ground of a building counts too: it has "of".)
static func at(p: Vector2) -> Dictionary:
	for m in made:
		if (m.at as Vector2).distance_squared_to(p) < 1600.0 and covers(m, p):
			return m
	return {}


## Its floors for Levelling: level ground like the terraces under placed buildings (N26).
static func pads(m: Dictionary) -> Array:
	ready()
	var G: Dictionary = cfg.ground
	var out := []
	for F in m.floors:
		var mid := Quay.box_of(F.poly).get_center()
		var r := 0.0
		for p in F.poly:
			r = maxf(r, mid.distance_to(p))
		out.append({"at": mid, "r": r + 0.01, "y": float(F.y), "poly": F.poly, "cut": float(G.cut), "back": float(G.behind), "stand": true})
	return out


## [coin, stone] for so many m2.
static func price(fill: String, area: float) -> Array:
	ready()
	var F: Dictionary = cfg.fills[fill]
	return [roundi(float(F.coin) + float(F.get("coin_m2", 0.0)) * area), roundi(float(F.stone) + float(F.get("stone_m2", 0.0)) * area)]


static func _flat(q: PackedVector2Array) -> Array:
	var out := []
	for p in q:
		out.append_array([snappedf(p.x, 0.001), snappedf(p.y, 0.001)])
	return out


static func _poly(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, a.size() - 1, 2):
		out.append(Vector2(float(a[i]), float(a[i + 1])))
	return out


static func to_save() -> Array:
	return made.map(func(m):
		return ({} if not m.has("of") else {"of": [m.of.x, m.of.y], "wall": _flat(PackedVector2Array(m.wall)), "high": m.high, "thick": m.thick}).merged({} if not m.has("ring") else {"ring": _flat(m.ring)}).merged({"shore": true} if m.get("shore", false) else {}).merged({
			"fill": m.fill, "at": [m.at.x, m.at.y], "area": m.area, "coin": m.coin, "stone": m.stone, "parts": m.parts, "town": m.town, "seed": m.seed,
			"floors": m.floors.map(func(F): return [F.y, _flat(F.poly)] + ([F.mat] if F.has("mat") else [])),
			"steps": m.steps.map(func(s): return [s[0].x, s[0].y, s[1].x, s[1].y, s[2], s[3], s[4]]),
			"open": m.open.map(func(o): return [o[0], o[1].x, o[1].y, o[2].x, o[2].y, o[3]]),
			"rows": m.rows.map(func(r): return [r[0].x, r[0].y, r[1].x, r[1].y, r[2], r[3]]),
			"things": m.things.map(func(t): return [t.p, t.v, snappedf(t.at.x, 0.001), snappedf(t.at.y, 0.001), t.y, snappedf(t.yaw, 0.1), snappedf(t.s, 0.001)])}))


static func from_save(list) -> void:
	reset()
	ready()
	for e in (list if list is Array else []):
		if not (cfg.fills as Dictionary).has(str(e.fill)) and not (e.has("of") and looks.has(str(e.fill))):
			continue
		add(({} if not e.has("of") else {"of": Vector2(float(e.of[0]), float(e.of[1])), "wall": Array(_poly(e.wall)), "high": float(e.high), "thick": float(e.thick)}).merged({} if not e.has("ring") else {"ring": _poly(e.ring)}).merged({"shore": true} if e.get("shore", false) else {}).merged({"fill": str(e.fill), "at": Vector2(float(e.at[0]), float(e.at[1])), "area": float(e.area), "coin": int(e.coin), "stone": int(e.stone), "parts": e.get("parts", {}), "town": int(e.town), "seed": int(e.seed),
			"floors": (e.floors as Array).map(func(F): return {"y": float(F[0]), "poly": _poly(F[1])} if F.size() < 3 else {"y": float(F[0]), "poly": _poly(F[1]), "mat": str(F[2])}),
			"steps": (e.steps as Array).map(func(s): return [Vector2(s[0], s[1]), Vector2(s[2], s[3]), int(s[4]), float(s[5]), float(s[6])]),
			"open": (e.open as Array).map(func(o): return [bool(o[0]), Vector2(o[1], o[2]), Vector2(o[3], o[4]), int(o[5])]),
			"rows": (e.rows as Array).map(func(r): return [Vector2(r[0], r[1]), Vector2(r[2], r[3]), float(r[4]), str(r[5])]),
			"things": (e.things as Array).map(func(t): return {"p": str(t[0]), "v": str(t[1]), "at": Vector2(t[2], t[3]), "y": float(t[4]), "yaw": float(t[5]), "s": float(t[6])})}))
