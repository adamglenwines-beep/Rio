class_name SeaChartRules
extends RefCounted
## CHART1 (29 Dec 2026): the rules of the old sea chart that the picture becomes when he zooms far out: when it is there, which drawing a town
## gets, which boats are on it and what the slip beside a boat says. Nothing here draws (sea_chart_view.gd does). Numbers: data/sea_chart.json.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/sea_chart.json"))


## Is the chart wanted with the camera this far off? It comes at one height and goes a little lower, so it never flickers at the border.
## free: nothing is going on that needs the ground (needs_ground).
static func wanted(dist: float, now: bool, free: bool) -> bool:
	ready()
	return free and dist >= float(cfg.goes if now else cfg.comes)


## Why the ground has to stay in view, or "" when nothing needs it. f = the PlotField, main = the game's scene.
static func needs_ground(f) -> String:
	if f == null or f.land != "island":
		return "no sea"
	if f.tool != "select":
		return "tool"                                         # placing, lanes, plots, terraces ...: he works on the ground
	if f.view != "houses":
		return "view"                                         # the plots, reach and use views are read from the ground
	if f.spring_pick != null:
		return "spring"                                       # a new town's spring is being chosen in the world
	if f.deliver_view != null and f.deliver_view.is_open():
		return "deliver"
	if Track.good != "":
		return "track"                                        # a good is shown on the map: its arrows lie on the lanes
	if f.fertility_view != null and f.fertility_view.layer:
		return "fertility"
	return ""


## Which of the nine drawings a town with so many houses gets.
static func stage(houses: int) -> int:
	ready()
	var out := 0
	for i in cfg.towns.from.size():
		if houses >= int(cfg.towns.from[i]):
			out = i
	return out


## The two halves of a change: 0 to 1 in even time becomes soft at both ends.
static func soft(share: float) -> float:
	return smoothstep(0.0, 1.0, share)


## Every boat of every town, once: [{"id", "at": Vector2, "kind", "sea": bool (under way or away; else in harbour), "town", "row" (DockFacts), "say"}].
## lists: town id -> DockFacts.boats of it.
static func boats(lists: Dictionary) -> Array:
	var out := []
	var seen := {}
	for tid in lists:
		for r in lists[tid]:
			if str(r.job) == "build":
				continue                                      # (on order: there is no boat yet)
			for b in r.boats:
				var id := "%d %s" % [tid, b.id]
				if seen.has(id):
					continue
				seen[id] = true
				out.append({"id": id, "at": b.at, "kind": str(r.pic), "sea": str(b.where) in ["sea", "away"], "town": int(tid), "row": r, "say": str(b.text)})
	return out


## Those at sea that get a ship of their own: where several are close together only the first is drawn (the biggest kinds first, then by name, so that
## the same boats always give the same answer). kept: ids drawn just now; they have the first word, so that nothing flickers while two pass each other.
static func apart(list: Array, metres: float, kept := {}) -> Array:
	var sorted := list.filter(func(b): return b.sea)
	var weight := {"trader": 0, "tartana": 1, "leudo": 2, "gozzo": 3}
	sorted.sort_custom(func(a, b):
		var ka := [0 if kept.has(a.id) else 1, int(weight.get(a.kind, 9)), a.id]
		var kb := [0 if kept.has(b.id) else 1, int(weight.get(b.kind, 9)), b.id]
		return ka < kb)
	var out := []
	for b in sorted:
		var near := false
		for o in out:
			if (o.at as Vector2).distance_to(b.at) < metres * (0.6 if kept.has(b.id) else 1.0):
				near = true
				break
		if not near:
			out.append(b)
	return out


## Which kinds lie in a town's harbour: [kind, ...], the biggest first.
static func in_harbour(list: Array, tid: int) -> Array:
	var kinds := {}
	for b in list:
		if not b.sea and int(b.town) == tid:
			kinds[str(b.kind)] = true
	return ["tartana", "leudo", "gozzo"].filter(func(k): return kinds.has(k))


## What the slip beside a boat says: {"title", "way", "good": picture or "", "n", "when"}. names: town id -> name.
static func card(b: Dictionary, names: Dictionary) -> Dictionary:
	var r: Dictionary = b.row
	var from := str(names.get(int(b.town), "?"))
	var out := {"title": str(b.kind).capitalize(), "way": "", "good": str(r.good), "n": str(r.n), "when": str(r.sub)}
	if out.n == "0":                                           # on its way to fetch it
		out.good = ""
		out.n = str(cfg.card.empty)
	match str(r.job):
		"route":
			out.way = "%s → %s" % [from, str(r.title)]
		"trade":
			out.title = "Trader"
			out.way = str(r.title)
		"fish":
			out.way = "%s, %s" % [str(r.title), from]
		_:
			out.way = str(r.title)
	return out


## Where on the drawing's square things go: the x and z of a sign turned towards someone who looks with this yaw. right and down as he sees them.
static func seen_from(yaw: float, right: float, down: float) -> Vector2:
	return Vector2(cos(yaw), -sin(yaw)) * right + Vector2(sin(yaw), cos(yaw)) * down


## Is a boat that goes this way seen sailing to the right by someone who looks with this yaw? before: how it was drawn, kept while it goes nearly straight up or down.
static func to_right(step: Vector2, yaw: float, before: bool) -> bool:
	var x := step.dot(Vector2(cos(yaw), -sin(yaw)))
	return before if absf(x) < 0.18 * step.length() or step.length() < 1e-4 else x > 0.0


## The lines of the winds from one point, cut to the sheet: [[from, to, class 0..2], ...]. Sixteen winds; class 0 the eight... whole winds are every fourth.
static func winds(from: Vector2, rect: Rect2) -> Array:
	var out := []
	for k in 32:
		var cls := 0 if k % 4 == 0 else (1 if k % 2 == 0 else 2)
		var d := Vector2.from_angle(TAU * k / 32.0)
		var t0 := 0.0
		var t1 := INF
		for a in 2:
			if absf(d[a]) < 1e-9:
				if from[a] < rect.position[a] or from[a] > rect.end[a]:
					t1 = -1.0
				continue
			var u: float = (rect.position[a] - from[a]) / d[a]
			var v: float = (rect.end[a] - from[a]) / d[a]
			t0 = maxf(t0, minf(u, v))
			t1 = minf(t1, maxf(u, v))
		if t1 > t0 + 1.0:
			out.append([from + d * t0, from + d * t1, cls])
	return out
