class_name Hints
extends RefCounted
## HELP1 (30 Dec 2026): small hints at the moment they are needed. The rules: which need there is now, and where its thing is. Words, order and times: data/hints.json. Drawing, placing and the click: cards/hint_view.gd.
## The goal box (goal_box.gd) says WHAT comes next, from the finder of the first cause; a hint shows WHERE. Nothing here changes the game, and nothing runs once every hint has been seen or the switch is off.
##   Hints.needs(field, rows, homes, slow)  -> {id: {"step": which of its words, "what": fills in {what}, "pic": instead of the data's, "at": place}}; rows = the goal box's, homes = the bar's facts about new homes
##   a step "busy": the need is still there, but he is at a card: nothing is said meanwhile
##   a place: {"maps": [[Vector2, metres over the ground], ...]} any one of these spots, the one he has in his picture; {"card": a button of the open card}, {"tool": id} a button of the tool bar, {"round": name} one of the round buttons by a shape, {"bar": id} an item of the top bar, {"map": Vector2, "up": metres over the ground}
##   Hints.did(field, id)                   -> the player has done it by himself: it need never be said

static var cfg := {}
static var by_itself := false                                  # a game opened as he opens it: hints come in a new game. Scripted games and tests get none, unless they say --hints (main.gd)
static var on := false
static var done := {}                                          # id -> true: seen and gone, clicked away, or never needed
static var _good := {}                                         # where a home would fit, found once for each state of the roads and houses
static var _stand := {}                                        # where a stall may stand, found once likewise
static var _slow := {}                                         # the needs that take a look at every family, kept for a few seconds


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/hints.json"))


## A new game: all of them once more, unless he has switched them off.
static func reset() -> void:
	ready()
	on = by_itself and wanted()
	done = {}
	_slow = {}
	_good = {}
	_stand = {}


static func live() -> bool:
	return on and done.size() < (cfg.hints as Array).size()


static func to_save() -> Dictionary:
	return {"on": on, "done": done.keys()}


## A town saved before there were hints has none, and it gets none by itself.
static func from_save(d) -> void:
	on = d is Dictionary and bool(d.get("on", false))
	done = {}
	for id in (d.get("done", []) if d is Dictionary else []):
		done[str(id)] = true


## The switch in the Menu. It counts for this town, and for new games from now on.
static func switch_to(v: bool) -> void:
	on = v
	var f := FileAccess.open(str(cfg.file), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"on": v}))


static func wanted() -> bool:
	if not FileAccess.file_exists(str(cfg.file)):
		return true
	var kept = JSON.parse_string(FileAccess.get_file_as_string(str(cfg.file)))
	return not kept is Dictionary or bool(kept.get("on", true))


static func again() -> void:
	done = {}


static func of(id: String) -> Dictionary:
	for h in cfg.hints:
		if str(h.id) == id:
			return h
	return {}


static func words(id: String, N: Dictionary) -> String:
	return str(of(id).words[N.step]).replace("{what}", str(N.get("what", "")))


# ---------------------------------------------------------------- what is needed

static func did(f, id: String) -> bool:
	var tid: int = Towns.active
	match id:
		"well":
			return not Towns.wells(f.services).is_empty()
		"road":
			return not f.plots.paths.is_empty()
		"plots":
			return GoalBox._planned(-1) > 0 or _homes(tid) > 0
		"approve":
			return _homes(tid) > 0
		"work":
			return f.plots.houses.any(func(h): return str(h.get("use", "home")) != "home" and str(h.get("kind", "")) != "annex" and int(h.get("town", 0)) == tid)
	return false


## Homes with a family, or approved and waiting for one.
static func _homes(tid: int) -> int:
	return Play.families(tid) + int(Play.waiting_by.get(tid, 0)) + int(Play.room_by.get(tid, 0))


static func needs(f, rows: Array, homes: Dictionary) -> Dictionary:
	var out := {}
	var tid: int = Towns.active
	var ids := {}
	for r in rows:
		ids[str(r.id)] = r
	var free: bool = f.tool == "select" or f.tool == "use"         # (a click on a house opens it)
	if ids.has("well"):
		if f.tool == "place" and Towns.is_well(str(f.place_kind)):
			out["well"] = {"step": "spot", "at": {"springs": _springs(f)}}
		else:
			out["well"] = {"step": "tool", "at": {"tool": "place"}}
	if ids.has("road"):
		if f.tool != "draw":
			out["road"] = {"step": "tool", "at": {"tool": "draw"}}
		elif f.drawing.is_empty():
			out["road"] = {"step": "spot", "at": {"map": _by_piazza(f, tid), "up": 0.3}}
		else:
			out["road"] = {"step": "busy"}
	if ids.has("tick") and _homes(tid) == 0:
		out["plots"] = {"step": "tick", "at": {"round": "Zone_tick"}}
	elif ids.has("plots"):
		if f.tool != "zone":
			out["plots"] = {"step": "tool", "at": {"tool": "zone"}}
		elif PlotDraw.drawing.is_empty():
			var g = _ground(f)
			out["plots"] = {"step": "spot", "at": {"map": g, "up": 0.3}} if g != null else {"step": "busy"}
		else:
			out["plots"] = {"step": "busy"}
	if ids.has("hammer"):
		if f.tool != "zone":
			out["approve"] = {"step": "tool", "at": {"tool": "zone"}}
		elif PlotDraw.zones.has(PlotDraw.picked):
			out["approve"] = {"step": "button", "at": {"round": "Zone_hammer_all"}}
		else:
			out["approve"] = {"step": "spot", "at": {"map": _middle(PlotDraw.zones[GoalBox._zone(f)].poly), "up": 1.0}}
	elif ids.has("off") and (ids.off.go as Dictionary).get("at") is Vector2 and f.drawing.is_empty():
		out["approve"] = {"step": "off", "at": {"map": _gap(f, ids.off.go.at), "up": 0.3}, "pic": "res://ui/tools/roads.svg"}
	if _homes(tid) > 0 and f.tool == "draw" and ids.has("full"):
		out["room"] = {"step": "busy"}
	elif _homes(tid) > 0 and f.tool == "zone":                       # the first homes stand, and he is after room for more: a shape in which no home fits, or every home is taken and he has not begun
		var empty := PlotDraw.zones.values().any(func(z): return (z.houses as Dictionary).is_empty() and str(z.get("why", "")) != "")
		if not PlotDraw.drawing.is_empty() or ids.has("hammer"):
			out["room"] = {"step": "busy"}
		elif empty or ids.has("full"):
			var g = _ground(f)
			out["room"] = {"step": "spot" if empty else "more", "at": {"map": g, "up": 0.3}} if g != null else {"step": "road", "at": {"tool": "draw"}, "pic": "res://ui/tools/roads.svg"}
	var picked: bool = f.picker != null and f.picker.visible
	var card = f.picker_box.get_node_or_null("HomeCard") if picked and f.tool == "select" else null
	var at_it := {"step": "card", "at": {"card": "Work"}} if card != null and str(card.side_id) == "" else {"step": "busy"}   # (a card is open: on a house's own the work is chosen; else he is at something)
	if picked and f.tool == "use" and f.game_ui != null and f.game_ui.function_menu.asked == "":   # (with the tool in hand the works lie below as squares; the box's own line marks the square by itself)
		for q in rows:
			if str((q.go as Dictionary).get("do", "")) == "work":
				at_it = {"step": "square", "at": {"square": str(q.go.use)}, "what": WhyGo.family_name(str(q.go.use))}
				break
	if Play.families(tid) > 0 and not did(f, "work"):
		var h = _home_for(f, tid, rows)
		if h != null:
			out["work"] = at_it if picked else {"step": "spot", "at": {"map": h.m, "up": _half_up(h)}} if free else {"step": "tool", "at": {"tool": "use"}}
	if not (homes.get("need", {}) as Dictionary).is_empty() and not bool(homes.waits):
		var G: Dictionary = (ids.get("homes", {}) as Dictionary).get("go", homes.get("go", {}))   # (the box knows one thing more: with no family free for it, one with another work that could do it)
		var use := str(G.get("use", ""))
		var at = G.at if str(G.get("do", "")) == "use" else null
		if str(G.get("do", "")) == "work":
			var h = WhyGo.free_home(f, tid, use)
			at = h.m if h != null else null
		if at is Vector2:
			var good := ""
			for g in homes.need:
				if WhyGo.maker_of(str(g)) == use:
					good = str(g)
			if good != "":
				out["homes"] = at_it.merged({"pic": good}) if picked and f.picked is Vector2 and (f.picked as Vector2).distance_to(at) < 0.5 else {"step": "busy"} if picked else {"step": "spot", "at": {"map": at, "up": 3.0}, "what": Records.name_of(good), "pic": good} if free else {"step": "tool", "at": {"tool": "use"}, "pic": good}
	_later(f, tid, rows, picked, free, out)
	return out


## What takes a look at every family, heap or house: only every few seconds.
static func _later(f, tid: int, rows: Array, picked: bool, free: bool, out: Dictionary) -> void:
	var now := Time.get_ticks_msec()
	if _slow.is_empty() or int(_slow.tid) != tid or now - int(_slow.ms) > int(float(cfg.slow_s) * 1000.0):
		_slow = {"tid": tid, "ms": now}
		if not done.has("stall"):
			_slow["stall"] = _stall(f, tid)
		if not done.has("far"):
			_slow["far"] = _far(f, tid)
		if not done.has("steps") and f.town_has_carts(tid):
			_slow["steps"] = _steps(f, tid)
		if not done.has("grow"):
			_slow["grow"] = _grow(f, tid)
	var st: Dictionary = _slow.get("stall", {})
	var hand := str(f.place_kind) if f.tool == "place" else ""
	if hand != "" and st.is_empty() and not done.has("stall") and Play.families(tid) > 0 and _stalls().has(hand) and not f.services.any(func(s): return str(s.kind) == hand and int(s.get("town", 0)) == tid):
		if str(_slow.get("hand", "")) != hand:                     # his first one of that kind is in his hand, and it does not get down
			_slow["hand"] = hand
			_slow["hand_at"] = _near_piazza(f, tid, hand)
		st = {"kind": hand, "ground": _slow.hand_at}
	if not st.is_empty():
		if picked:
			out["stall"] = {"step": "busy"}
		elif f.tool == "place" and str(f.place_kind) == str(st.kind):
			out["stall"] = {"step": "spot", "at": {"map": st.ground, "up": 0.0}, "pic": st.kind} if st.ground != null else {"step": "busy"}
		elif f.tool == "place" and f.game_ui != null:              # the drawer is open: which tab, which card
			for g in f.game_ui.build_groups():
				if (g.kinds as Array).has(str(st.kind)):
					var open: bool = f.game_ui.cards_open and f.game_ui.build_group == str(g.id)
					out["stall"] = {"step": "take" if open else "tab", "at": {"strip": "Card_" + str(st.kind) if open else "Group_" + str(g.id)}, "pic": st.kind}
					break
			if not out.has("stall"):
				out["stall"] = {"step": "busy"}
		elif free and bool(st.get("lies", false)):
			out["stall"] = {"step": "house", "at": {"map": st.at, "up": st.up}, "pic": st.kind}
		else:
			out["stall"] = {"step": "tool", "at": {"tool": "place"}, "pic": st.kind}
	for id in ["far", "steps", "grow"]:
		if not (_slow.get(id, {}) as Dictionary).is_empty() and not picked and (free or id != "grow"):
			out[id] = _slow[id]


# ---------------------------------------------------------------- where

static func _springs(f) -> Array:
	return f.springs().filter(func(q): return not f.services.any(func(s): return (s.at as Vector2).distance_to(q) < 4.0))


## The edge of the piazza on the side where the ground is flattest: a road begins there.
static func _by_piazza(f, tid: int) -> Vector2:
	var c: Vector2 = Towns.book(tid).at
	var best := c
	var least := INF
	for k in 12:
		var a := TAU * k / 12.0
		var q := c + Vector2.from_angle(a) * (Towns.rim(c, a) + 0.5)
		var out := c + Vector2.from_angle(a) * (Towns.rim(c, a) + 12.0)
		var y: float = PlotField.height(out.x, out.y)
		var bad: float = absf(y - PlotField.height(q.x, q.y)) + (100.0 if y < float(cfg.grass.dry) else 0.0)
		if bad < least:
			least = bad
			best = q
	return best


## Free, dry, fairly level ground beside a road, the nearest to the well: null = there is none.
static func _ground(f):
	var C: Dictionary = cfg.grass
	var sig := str([f.plots.version if "version" in f.plots else 0, f.plots.paths.size(), f.plots.houses.size(), f.services.size(), Towns.active, PlotDraw.zones.keys()])
	if _good.get("sig", "") == sig:
		return _good.at
	var well: Vector2 = Towns.book().at
	var blocks := []
	for q in f.zd_obstacles() + PlotDraw.zones.values().map(func(z): return z.poly):
		if (q as PackedVector2Array).size() >= 3:
			blocks.append([PlotDraw._bb(PackedVector2Array(q)), q])
	var found := []
	for ln in f.plots.lines:
		var pts: PackedVector2Array = ln.pts
		for i in range(4, pts.size() - 4, 4):
			var t := (pts[i + 1] - pts[i - 1]).normalized()
			for side in [1.0, -1.0]:
				var n: Vector2 = t.orthogonal() * side
				var ok := pts[i].distance_to(well) > Towns.radius_at(well) + float(C.clear)
				for at in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, 0), Vector2(-1, 1), Vector2(1, 1)]:
					if not ok:
						break
					var q: Vector2 = pts[i] + t * at.x * float(C.half) + n * lerpf(f.plots.half_w + 0.8, float(C.deep), at.y)
					ok = PlotField.height(q.x, q.y) >= float(C.dry) and absf(PlotField.height(q.x, q.y) - PlotField.height(pts[i].x, pts[i].y)) <= float(C.slope) * float(C.deep) and Island.which(q.x, q.y) >= 0 \
						and (at.y < 0.5 or float(f.plots.nearest(q).dist) >= float(C.deep) - 1.5) and not blocks.any(func(b): return (b[0] as Rect2).has_point(q) and Geometry2D.is_point_in_polygon(q, b[1]))
				ok = ok and [-1.0, 1.0].all(func(x): return float(f.plots.nearest(pts[i] + t * x * float(C.half)).dist) <= 1.5)   # (the road goes on as far each way: at its very end no front fits)
				if ok and not [-1.0, 0.0, 1.0].any(func(x): return _too_steep(f, pts[i] + t * x * float(C.half) + n * f.plots.half_w, n)):
					found.append([pts[i].distance_to(well), pts[i], n])
	found.sort_custom(func(a, b): return a[0] < b[0])
	found = found.slice(0, int(C.look))
	var best = null
	if not found.is_empty():
		f.walk_map()
		var eff: Array = f.water_efforts(found.map(func(e): return {"at": e[1] + e[2] * 5.0, "y": f.lane_y_at(e[1]) if f.hill else 0.0, "town": Towns.active}), [], true)
		for i in found.size():
			if not WaterLine.on() or WaterLine.band(float(eff[i])) == 0:
				best = found[i][1] + found[i][2] * float(C.deep) * 0.65
				break
	_good = {"sig": sig, "at": best}
	return best


## The planner's own rule (data/plots.json, slope; plots.gd): no house where the land 4 m behind the lane's edge is steeper than this.
static func _too_steep(f, edge: Vector2, n: Vector2) -> bool:
	var S: Dictionary = f.plots.cfg.get("slope", {})
	if S.is_empty():
		return false
	var most := float(S.too_steep)
	var IL: Dictionary = S.get("inland", {})
	if not IL.is_empty() and PlotField.height(edge.x, edge.y) > float(IL.get("from_height", 6.0)):
		most = float(IL.get("too_steep", most))
	var c := edge + n * 4.0
	return Vector2(PlotField.height(c.x + 2.0, c.y) - PlotField.height(c.x - 2.0, c.y), PlotField.height(c.x, c.y + 2.0) - PlotField.height(c.x, c.y - 2.0)).length() / 4.0 > most


## Between a planned home that no road reaches and the nearest road: there it is missing.
static func _gap(f, at: Vector2) -> Vector2:
	var N: Dictionary = f.plots.nearest(at)
	return at.move_toward(N.point, float(N.dist) * 0.6) if int(N.path) >= 0 else at


static func _middle(poly) -> Vector2:
	return PlotDraw._bb(PackedVector2Array(poly)).get_center()


## Half-way up a house: there a click finds it, while it is being built too.
static func _half_up(h: Dictionary) -> float:
	return float(maxi(1, int(h.get("floors", 2)))) * 1.5


static func _homes_of(f, tid: int) -> Array:
	return f.plots.houses.filter(func(h): return str(h.get("kind", "")) != "annex" and int(h.get("town", 0)) == tid and int(Play.homes.get(Play.plot_id(h), 0)) > 0)


## A family for the first work: the one that can best do what the goal box asks for, else the first that came.
static func _home_for(f, tid: int, rows: Array):
	for r in rows:
		if str((r.go as Dictionary).get("do", "")) == "work":
			var h = WhyGo.free_home(f, tid, str(r.go.use))
			if h != null:
				return h
	var L := _homes_of(f, tid)
	return L[0] if not L.is_empty() else null


## A family brings in food, and no stall in the town takes it: {"kind", "at", "up", "ground", "lies": its first catch lies there already}.
static func _stall(f, tid: int) -> Dictionary:
	var T: Dictionary = LiveFish.towns.get(tid, {})
	for h in _homes_of(f, tid):
		var use := str(h.get("use", "home"))
		if use == "home" or not (WhyGo.cfg.get("food_trades", []) as Array).has(use):
			continue
		var good := str(Trades.cfg.trades[use].get("good", ""))
		var kinds := HomeFacts.kinds_for("", good)
		if good == "" or kinds.is_empty() or f.services.any(func(s): return kinds.has(str(s.kind)) and int(s.get("town", 0)) == tid):
			continue
		var kind := WhyGo.seller(f, "", good)
		if f.service_order().has(kind):
			return {"kind": kind, "at": h.m, "up": _half_up(h), "ground": _near_piazza(f, tid, kind), "lies": _lies(T, good)}
	return {}


## The buildings that sell what a family brings in.
static func _stalls() -> Array:
	var out := []
	for use in WhyGo.cfg.get("food_trades", []):
		out.append_array(HomeFacts.kinds_for("", str(Trades.cfg.trades.get(use, {}).get("good", ""))))
	return out


## Has a boat brought this in today (LiveFish: a landing of the day that is over)?
static func _lies(T: Dictionary, good: String) -> bool:
	return ((T.get("plan", {}) as Dictionary).get("landings", []) as Array).any(func(L): return bool(L.get("landed", false)) and str(L.get("good", "fish")) == good and int(L.get("n", 0)) > 0)


## Where that building may stand, near the well.
static func _near_piazza(f, tid: int, kind: String):
	var sig := "%s|%d|%d|%d" % [kind, tid, f.services.size(), f.plots.paths.size()]
	if _stand.get("sig", "") == sig:
		return _stand.at
	_stand = {"sig": sig, "at": null}
	var well: Vector2 = Towns.book(tid).at
	var tight = null                                           # (a click lands beside the arrow's point: first a spot that also takes one a little off it)
	for r in cfg.rings:
		for k in 12:
			var q: Vector2 = f.place_spot(kind, well + Vector2.from_angle(k * TAU / 12.0 + float(r)) * float(r))
			if f.place_service(kind, q, false, true) != "":
				continue
			if [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT].all(func(d): return f.place_service(kind, f.place_spot(kind, q + d * float(cfg.beside)), false, true) == ""):
				_stand.at = q
				return q
			if tight == null:
				tight = q
	_stand.at = tight
	return tight


## The families that have a way to what they need, but too long a one: of the thing that is too far for the most of them.
static func _far(f, tid: int) -> Dictionary:
	var by := {}                                               # the building that is too far -> {house: true}
	for fam in f.fams_by.get(tid, []):
		for need in fam.needs:
			var e: Dictionary = fam.needs[need]
			if bool(e.met) or float(e.reach) <= 0.0 or is_inf(float(e.effort)) or float(e.effort) <= float(e.reach):
				continue
			var kind := WhyGo.seller(f, str(need), "")
			if kind != "":
				(by.get_or_add(kind, {}) as Dictionary)[str(fam.house)] = true
	var most := ""
	for kind in by:
		if most == "" or (by[kind] as Dictionary).size() > (by[most] as Dictionary).size():
			most = kind
	var at := _houses_at(f, by.get(most, {}))
	return {} if at.is_empty() else {"step": "steep" if _steep(f, tid, by[most], most) else "spot", "at": {"maps": at}, "what": WhyGo.place_name(most), "pic": most}


## Is it the climb and not the distance? The same question as the goal box's (first_cause.gd), so that the two never give two answers : what holds for the most of them.
static func _steep(f, tid: int, ids: Dictionary, kind: String) -> bool:
	FirstCause.ready()
	var steep := 0
	for fam in f.fams_by.get(tid, []):
		if not ids.has(str(fam.house)):
			continue
		var h: Array = f.plots.houses.filter(func(q): return str(q.get("kind", "")) != "annex" and f.house_id(q) == str(fam.house))
		var near := INF
		for s in f.services:
			if str(s.kind) == kind and int(s.get("town", 0)) == tid and not h.is_empty():
				near = minf(near, (s.at as Vector2).distance_to(h[0].m))
		for need in fam.needs:
			var e: Dictionary = fam.needs[need]
			if not bool(e.met) and float(e.effort) > float(e.reach) and not is_inf(float(e.effort)) and WhyGo.seller(f, str(need), "") == kind:
				steep += 1 if near <= float(e.reach) and near * FirstCause.num("climb_ratio") < float(e.effort) else -1
	return steep > 0


## Where these houses stand, for the arrow.
static func _houses_at(f, ids: Dictionary) -> Array:
	return f.plots.houses.filter(func(h): return not ids.is_empty() and str(h.get("kind", "")) != "annex" and ids.has(f.house_id(h))).map(func(h): return [h.m, _half_up(h)])


## The ways on which goods go here today that a cart cannot take: where the steps on them begin. (HELP1 v2: the ends of a way are asked of the field, as for the pills on the map. The plan's own "spots" hold only
## heaps and quays, never a stall, a store house or a boat's landing, so this hint could not come.)
static func _steps(f, tid: int) -> Dictionary:
	var T: Dictionary = LiveFish.towns.get(tid, {})
	var P: Dictionary = T.get("plan", {})
	var ways := []
	for L in P.get("links", []):
		if not is_inf(float(L.get("eff", INF))):
			ways.append([f.live_spot(str(L.from), T), f.live_spot(str(L.to), T)])
	for L in P.get("landings", []):
		if str(L.get("crew", "")) != "rod" and not bool(L.get("there", false)) and str(L.get("to", "")) != "" and not is_inf(float(L.get("eff", INF))):
			ways.append([L.at, f.live_spot(str(L.to), T)])
	var at := []
	for w in ways:
		if at.size() >= int(cfg.steps_most):
			break
		if not w[0] is Vector2 or not w[1] is Vector2 or f.late(w[0], w[1]) or f._cart_way(w[0], w[1]):
			continue
		var s = _first_step(f, f.track_way(w[0], w[1]))
		if s != null and not at.any(func(e): return e[0] == s):
			at.append([s, 0.5])
	return {} if at.is_empty() else {"step": "spot", "at": {"maps": at}}


## Along a way, metre by metre (its points may lie far apart): the first steps, of a lane or stairs of his own. null = none (too steep for a cart without steps: then nothing is said of steps).
static func _first_step(f, way: PackedVector2Array):
	for i in way.size() - 1:
		var n := maxi(1, ceili(way[i].distance_to(way[i + 1])))
		for k in n:
			var q := way[i].lerp(way[i + 1], float(k) / n)
			var at = _step_at(f, q)
			if at != null:
				return at
			if f.stairs().over(q, way[i].lerp(way[i + 1], float(k + 1) / n)):   # (stairs he has put there himself)
				return q
	return null


## The stepped piece of a lane beside this point of a way (null = the lane is smooth there).
static func _step_at(f, q: Vector2):
	for li in mini(f.plots.lines.size(), f.lane_ys.size()):
		var ln: Dictionary = f.plots.lines[li]
		if bool(ln.get("cart", false)):
			continue
		var pts: PackedVector2Array = ln.pts
		for i in pts.size() - 1:
			if pts[i].distance_to(q) < 1.5 and absf(float(f.lane_ys[li][i + 1]) - float(f.lane_ys[li][i])) > PlotField.STEP_GRADE * maxf(pts[i].distance_to(pts[i + 1]), 0.01) and not f.ramps().is_ramp(li, i):
				return pts[i]
	return null


## The houses that may move up, and the town can pay it now ("ready" alone meant nothing to four newcomers: they looked at red crosses).
static func _grow(f, tid: int) -> Dictionary:
	var ids := {}
	for id in Upgrades.ready:
		if int(f.house_town.get(id, 0)) != tid or BuildingWorks.has(str(id)):
			continue
		var P: Dictionary = f.upgrade_price(str(id), int(Upgrades.ready[id].level))
		if str(P.short) == "" and WhyGo.lacking(P.cost, Towns.book(tid).stock, int(P.coin), int(Towns.book(tid).purse)).is_empty():
			ids[str(id)] = true
	var at := _houses_at(f, ids)
	return {} if at.is_empty() else {"step": "spot", "at": {"maps": at}}
