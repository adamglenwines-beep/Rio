class_name Households
extends RefCounted
## Household rules, first slice (G1, v1.52). Rules only: this file draws nothing and knows
## nothing about the scene. Numbers are in data/households.json; the design is
## claude/game-framework.md.
##
## A household is one family on one floor of a house. Each has a level (1 or 2 so far) and
## the needs of that level. A need is met when a building that serves it is in reach, and
## reach is walking effort along the lanes (climbing costs extra), not metres in a straight
## line. Wealth = the share of the level's needs met; it sorts the family into a band (poor,
## getting by, prosperous). A family with every need met moves up a level; it never moves down.
##
## The town is handed in as plain data, so this can be tested without a scene:
##   lanes:    [{"pts": [Vector2, ...], "ys": [height at each point], "closed": bool}]
##   houses:   [{"id": String, "at": Vector2, "y": float, "home_floors": int}]
##   services: [{"kind": "fountain", "at": Vector2, "y": float}]
##   supply (optional, v1.59): {need: {"house id/floor": where it came from}}. A need listed here
##   is met only for the families named (trades.gd works out who gets fish); reach alone is not enough.

static var cfg := {}
static var on := false                # G3: house looks and growth follow the households (off = as before)

var levels := {}                      # "house id/floor" -> the level that family has reached
var house_levels := {}                # overnight 1, the ladder: house id -> the house's one level (its top family's)


## Overnight 1: is the ladder rule on? A house has one level; its families stand on a ladder below it.
static func ladder() -> bool:
	ready()
	return bool(cfg.get("ladder", {}).get("on", false))


## The ladder's rung for a family: the top family (floor 0) is at the house's level, each one below
## one less, never below 1 (a level 3 house holds 3, 2, 1).
static func rung(house_level: int, floor: int) -> int:
	return maxi(1, house_level - floor)


## The house's level under the ladder; a house not yet known (an old save, or a new house) takes the
## highest level any of its families had (1 for a new house).
func house_level_of(id: String) -> int:
	if house_levels.has(id):
		return int(house_levels[id])
	var best := 1
	var pre := id + "/"
	for k in levels:
		if str(k).begins_with(pre):
			best = maxi(best, int(levels[k]))
	house_levels[id] = best
	return best
var pay_upgrade := Callable()         # G7: asked before a family moves up; see step()
var _p := PackedVector2Array()        # the lanes as points ...
var _y := PackedFloat32Array()        # ... their heights ...
var _nb := []                         # ... and, per point, [PackedInt32Array neighbours, PackedFloat32Array efforts]


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/households.json"))


## Effort of walking between two spots: metres along, plus extra for every metre climbed or
## dropped. The same both ways (a trip to the fountain goes there and back).
static func effort(a: Vector2, ya: float, b: Vector2, yb: float, per_metre := 1.0) -> float:
	ready()
	return a.distance_to(b) * per_metre + absf(ya - yb) * float(cfg.effort.climb)


static func band_of(wealth: float) -> String:
	ready()
	if wealth >= float(cfg.bands.prosperous) - 0.00001:
		return "prosperous"
	if wealth >= float(cfg.bands.getting_by) - 0.00001:
		return "getting_by"
	return "poor"


## Take in the lanes: every point becomes a place one can stand, joined to the next point of
## its lane and to points of other lanes that come close enough to count as a junction.
func set_lanes(lanes: Array) -> void:
	ready()
	_p = PackedVector2Array()
	_y = PackedFloat32Array()
	_nb = []
	var lane_of := PackedInt32Array()
	for li in lanes.size():
		var L: Dictionary = lanes[li]
		var pts: Array = Array(L.pts)
		var ys: Array = Array(L.get("ys", []))
		var first := _p.size()
		for i in pts.size():
			_p.append(pts[i])
			_y.append(float(ys[i]) if i < ys.size() else 0.0)
			_nb.append([PackedInt32Array(), PackedFloat32Array(), PackedFloat32Array()])   # C2: third = the lane's slope there for a cart (-1 at a junction between two lanes)
			lane_of.append(li)
		# C2: the slope a cart feels is taken over cart_span metres of lane, so one step in a level street does not stop it
		var cum := PackedFloat32Array([0.0])
		for i in range(1, pts.size()):
			cum.append(cum[i - 1] + (pts[i] as Vector2).distance_to(pts[i - 1]))
		var span := float(cfg.effort.get("cart_span", 4.0))
		for i in range(1, pts.size()):
			var mid := (cum[i - 1] + cum[i]) * 0.5
			var s0 := maxf(0.0, mid - span * 0.5)
			var s1 := minf(cum[pts.size() - 1], mid + span * 0.5)
			var g := absf(_lane_y(first, cum, s1) - _lane_y(first, cum, s0)) / maxf(s1 - s0, 0.01)
			_link(first + i - 1, first + i, g)
		if L.get("closed", false) and pts.size() > 2:
			_link(first, _p.size() - 1, absf(_y[first] - _y[_p.size() - 1]) / maxf(_p[first].distance_to(_p[_p.size() - 1]), 0.01))
	# junctions: points of different lanes within `join` of each other
	var join := float(cfg.effort.join)
	var buckets := {}
	for i in _p.size():
		var key := Vector2i(floori(_p[i].x / join), floori(_p[i].y / join))
		if not buckets.has(key):
			buckets[key] = PackedInt32Array()
		buckets[key].append(i)
	for i in _p.size():
		var c := Vector2i(floori(_p[i].x / join), floori(_p[i].y / join))
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				for j in buckets.get(c + Vector2i(dx, dz), PackedInt32Array()):
					if j > i and lane_of[j] != lane_of[i] and _p[i].distance_to(_p[j]) <= join:
						_link(i, j, -1.0)


## The height of a lane `s` metres along it (`first` = its first point, `cum` = metres along at each point).
func _lane_y(first: int, cum: PackedFloat32Array, s: float) -> float:
	var i := 1
	while i < cum.size() - 1 and cum[i] < s:
		i += 1
	var t := clampf((s - cum[i - 1]) / maxf(cum[i] - cum[i - 1], 0.0001), 0.0, 1.0)
	return lerpf(_y[first + i - 1], _y[first + i], t)


func _link(a: int, b: int, slope: float) -> void:
	var e := effort(_p[a], _y[a], _p[b], _y[b])
	_nb[a][0].append(b)
	_nb[a][1].append(e)
	_nb[a][2].append(slope)
	_nb[b][0].append(a)
	_nb[b][1].append(e)
	_nb[b][2].append(slope)


## The lane point to go to from a spot off the lanes, and the effort of getting to it:
## [point, effort], or [-1, INF] if no lane is near enough.
## Issue 20 (v1.142): the lane point that is least effort to walk to (climb counted), not simply
## the nearest one; a well below a lane that climbs past it joins where the lane is level with it.
func _attach(at: Vector2, y: float) -> Array:
	var best := -1
	var be := INF
	var most := float(cfg.effort.max_off_lane)
	var off := float(cfg.effort.off_lane)
	for i in _p.size():
		if at.distance_to(_p[i]) > most:
			continue
		var e := effort(at, y, _p[i], _y[i], off)
		if e < be:
			be = e
			best = i
	if best < 0:
		return [-1, INF]
	return [best, be]


## Least effort from every lane point to the nearest of the given services (INF = none can be
## reached). Works outward from all of them at once.
## C2: with max_grade >= 0, links steeper than that (metres up per metre along) are left out:
## the map a cart can use (stepped lanes are closed to it).
func effort_map(kinds: Array, services: Array, max_grade := -1.0) -> PackedFloat64Array:
	var dist := PackedFloat64Array()                      # 64-bit: a 32-bit copy can round below the number just pushed
	dist.resize(_p.size())
	dist.fill(INF)
	var heap := []                                           # [effort, point], smallest first
	for s in services:
		if not kinds.has(s.kind):
			continue
		var a := _attach(s.at, float(s.get("y", 0.0)))
		if a[0] >= 0 and a[1] < dist[a[0]]:
			dist[a[0]] = a[1]
			_push(heap, [a[1], a[0]])
	while not heap.is_empty():
		var top: Array = _pop(heap)
		var i: int = top[1]
		if top[0] > dist[i]:
			continue
		var nb: PackedInt32Array = _nb[i][0]
		var ne: PackedFloat32Array = _nb[i][1]
		for k in nb.size():
			if max_grade >= 0.0 and _nb[i][2][k] > max_grade + 0.0001:
				continue                                         # steps: no cart
			var d: float = top[0] + ne[k]
			if d < dist[nb[k]]:
				dist[nb[k]] = d
				_push(heap, [d, nb[k]])
	return dist


static func _push(h: Array, v: Array) -> void:
	h.append(v)
	var i := h.size() - 1
	while i > 0:
		var p := (i - 1) >> 1
		if h[p][0] <= h[i][0]:
			break
		var t = h[p]
		h[p] = h[i]
		h[i] = t
		i = p


static func _pop(h: Array) -> Array:
	var top: Array = h[0]
	var last = h.pop_back()
	if not h.is_empty():
		h[0] = last
		var i := 0
		while true:
			var l := i * 2 + 1
			var r := l + 1
			var m := i
			if l < h.size() and h[l][0] < h[m][0]:
				m = l
			if r < h.size() and h[r][0] < h[m][0]:
				m = r
			if m == i:
				break
			var t = h[m]
			h[m] = h[i]
			h[i] = t
			i = m
	return top


## Effort from each house's door to the nearest service for each need: {need: {house id: effort}}.
func house_efforts(town: Dictionary) -> Dictionary:
	ready()
	set_lanes(town.get("lanes", []))
	var at := {}
	for h in town.get("houses", []):
		at[h.id] = _attach(h.at, float(h.get("y", 0.0)))
	var out := {}
	for need in cfg.needs:
		if need == "about":
			continue
		var per := {}
		var towns := {}                                          # T2: towns are not linked; no "town" on the houses = one town
		for h in town.get("houses", []):
			towns[int(h.get("town", -1))] = true
		for tn in towns:
			var mine: Array = town.get("services", [])
			if towns.size() > 1 or tn != -1:                       # F1: a house with a town is served by that town's buildings only
				mine = mine.filter(func(s): return int(s.get("town", -1)) == tn)
			var dist := effort_map(cfg.needs[need].from, mine)
			var edge := float(cfg.effort.get("piazza_edge", -1.0))
			for h in town.get("houses", []):
				if int(h.get("town", -1)) != tn:
					continue
				var a: Array = at[h.id]
				per[h.id] = INF if a[0] < 0 else a[1] + dist[a[0]]
				if edge >= 0.0:                                     # issue 20: a door at a piazza's edge walks straight across to its well
					for s in mine:
						var er := float(s.get("edge_r", 0.0))
						if s.has("rim"):                                # follow-on B: a piazza shaped by the ground, its edge in 48 directions
							var rims: PackedFloat32Array = s.rim
							er = rims[int(round(fposmod(((h.at as Vector2) - (s.at as Vector2)).angle(), TAU) / TAU * rims.size())) % rims.size()]
						if s.has("edge_r") and (cfg.needs[need].from as Array).has(s.kind) and (h.at as Vector2).distance_to(s.at) <= er + edge:
							per[h.id] = minf(per[h.id], effort(h.at, float(h.get("y", 0.0)), s.at, float(s.get("y", 0.0))))
		out[need] = per
	return out


## Every family in the town as it stands: its level, each need, wealth and band. Changes nothing.
## Each: {"house", "floor", "level", "needs": {need: {"met", "effort", "reach"}}, "met", "of",
## "wealth", "band"}.
func evaluate(town: Dictionary) -> Array:
	var eff := house_efforts(town)
	var supply: Dictionary = town.get("supply", {})
	var out := []
	for h in town.get("houses", []):
		var hl := house_level_of(str(h.id)) if ladder() else 0
		for f in int(h.get("home_floors", 1)):
			var key := "%s/%d" % [h.id, f]
			var level: int = rung(hl, f) if ladder() else levels.get(key, 1)   # overnight 1: the family's rung
			levels[key] = level
			var L: Dictionary = cfg.levels[str(level)]
			var needs := {}
			var met := 0
			for need in L.needs:
				var e: float = eff[need][h.id]
				var reach := float(cfg.needs[need].reach)
				var yes := e <= reach
				if cfg.needs[need].has("town_level") and town.has("town_levels"):   # H1: a piazza with a fountain = the town's well has grown into one
					yes = yes and int(town.town_levels.get(int(h.get("town", 0)), 1)) >= int(cfg.needs[need].town_level)
				var entry := {"met": yes, "effort": e, "reach": reach}
				if supply.has(need):                             # goods: only those actually supplied (v1.59)
					yes = supply[need].has(key)
					entry.met = yes
					entry["from"] = str(supply[need].get(key, ""))
				needs[need] = entry
				if yes:
					met += 1
			var wealth := float(met) / maxf(1.0, float(L.needs.size()))
			out.append({"house": h.id, "floor": f, "level": level, "needs": needs, "met": met, "of": L.needs.size(),
				"wealth": wealth, "band": band_of(wealth)})
	return out


## Issue 10 (v1.148): why a family's need is not met, in a few plain words ("" if it is met).
## `entry` is the need as evaluate() gives it ({"met", "effort", "reach"}); `ctx` is what the game
## knows about the town: "name" (what serves it, in words), "exists" (one stands in the town),
## "straight" (metres in a straight line to the nearest one), "town_level" and "town_needs" (for a
## need that asks the town to grow), "supplied" (a good that stalls hand out), "staffed" (a stall
## of it has a seller), "left" (units left on those stalls at the end of the day).
static func why_not(need: String, entry: Dictionary, ctx: Dictionary) -> String:
	ready()
	if bool(entry.get("met", false)):
		return ""
	var W: Dictionary = cfg.get("why_not", {})
	var name := str(ctx.get("name", need))
	var N: Dictionary = cfg.needs.get(need, {})
	if N.has("town_level") and int(ctx.get("town_level", 1)) < int(N.town_level):
		return str(W.get("town_level", "the town must grow to level %d")) % int(N.town_level)
	if N.has("kinds"):
		return str(W.get("kinds", "it needs %d kinds of food")) % int(N.kinds)
	var e := float(entry.get("effort", INF))
	var reach := float(entry.get("reach", N.get("reach", 0)))
	if is_inf(e):
		if not bool(ctx.get("exists", false)):
			return str(W.get("none", "no %s yet")) % name
		return str(W.get("no_lane", "no lane joins this house to the %s")) % name
	if e > reach:
		var climb := e > float(ctx.get("straight", e)) * float(W.get("climb_ratio", 2.0))
		return str(W.get("climb" if climb else "far", "the %s is %d effort away (limit %d)")) % [name, roundi(e), roundi(reach)]
	if bool(ctx.get("supplied", false)):
		if not bool(ctx.get("staffed", true)):
			return str(W.get("no_seller", "the %s has no seller")) % name
		if int(ctx.get("left", 0)) <= 0:
			return str(W.get("sold_out", "nothing left at the %s")) % name
		return str(W.get("not_reached", "the %s did not reach this house")) % name
	return ""


## Where a new service would go, and whether it may. `springs`: the ground's springs (Vector2).
## Returns {"ok": bool, "at": Vector2 (moved onto the spring if it needs one), "why": String}.
## Houses and lanes are the caller's business; this knows only springs and other services.
static func place_check(kind: String, at: Vector2, springs: Array, services: Array, anywhere: bool) -> Dictionary:
	ready()
	if not cfg.services.has(kind):
		return {"ok": false, "at": at, "why": "There is no such thing to place."}
	var S: Dictionary = cfg.services[kind]
	if S.needs_spring and not anywhere:
		var best := -1
		var bd := float(cfg.springs.snap)
		for i in springs.size():
			var d := at.distance_to(springs[i])
			if d <= bd:
				bd = d
				best = i
		if best < 0:
			return {"ok": false, "at": at, "why": "A %s needs a spring: click on or near one of the blue rings." % S.name}
		at = springs[best]
		for s in services:
			if (s.at as Vector2).distance_to(at) < 0.5:
				return {"ok": false, "at": at, "why": "That spring is already in use."}
	for s in services:
		if (s.at as Vector2).distance_to(at) < float(cfg.services.gap):
			return {"ok": false, "at": at, "why": "Too close to the %s already there." % cfg.services[s.kind].name}
	return {"ok": true, "at": at, "why": ""}


## How many families have each need in reach: {need: [in reach, families]} for the needs given.
static func reach_counts(fams_town: Dictionary, eff: Dictionary, needs: Array) -> Dictionary:
	ready()
	var out := {}
	for need in needs:
		var yes := 0
		var all := 0
		for h in fams_town.get("houses", []):
			var n := int(h.get("home_floors", 1))
			all += n
			if eff[need][h.id] <= float(cfg.needs[need].reach):
				yes += n
		out[need] = [yes, all]
	return out


## One turn: families with every need met move up a level (if there is one), then everyone is
## looked at again at their new level. Nobody moves down. Returns the families as evaluate() does.
## G7: `pay_upgrade` (optional): (family, next level) -> bool. The game sets it to take the
## level's materials from the town's stock; if it says no, the family stays as it is for now.
func step(town: Dictionary) -> Array:
	if ladder():                                            # overnight 1: the house moves up when every rung is met, and pays once
		var by_house := {}
		for fam in evaluate(town):
			if not by_house.has(fam.house):
				by_house[fam.house] = []
			by_house[fam.house].append(fam)
		for id in by_house:
			var fams: Array = by_house[id]
			var hl := house_level_of(str(id))
			if hl >= top_level() or not fams.all(func(f): return float(f.wealth) >= float(cfg.move_up_at) - 0.00001):
				continue
			var top: Dictionary = fams[0]
			for f in fams:
				if int(f.floor) < int(top.floor):
					top = f
			top["house_families"] = fams.size()
			if pay_upgrade.is_valid() and not bool(pay_upgrade.call(top, hl + 1)):
				continue
			house_levels[id] = hl + 1
		return evaluate(town)
	for fam in evaluate(town):
		if fam.wealth >= float(cfg.move_up_at) - 0.00001 and int(fam.level) < top_level():
			if pay_upgrade.is_valid() and not bool(pay_upgrade.call(fam, int(fam.level) + 1)):
				continue
			levels["%s/%d" % [fam.house, fam.floor]] = int(fam.level) + 1
	return evaluate(town)


## What moving a family up to `level` costs in stored goods (G7): {"stone": n, "wood": n}.
## S5: the needs by level can be switched back to what they were before v1.118
## (cfg.levels_before holds the old entries; Test tools, "Needs after Manor Lords").
static func needs_new() -> bool:
	ready()
	return not bool(cfg.get("_old_needs", false))


static func set_needs_new(v: bool) -> void:
	ready()
	if v == needs_new():
		return
	for lv in cfg.levels_before:
		if lv == "about":
			continue
		var was: Dictionary = cfg.levels[lv]
		cfg.levels[lv] = cfg.levels_before[lv]
		cfg.levels_before[lv] = was
	cfg["_old_needs"] = not v


static func upgrade_cost(level: int) -> Dictionary:
	ready()
	return cfg.levels.get(str(level), {}).get("upgrade", {})


## The town in a few numbers, from the families evaluate() or step() returned:
## {"families", "houses", "bands": {band: n}, "levels": {level: n}, "wealth": average 0..1,
##  "needs": {need: [met, asked]}, "house_wealth": {house id: average wealth of its families},
##  "house_level": {house id: highest level among its families}}.
static func summary(fams: Array) -> Dictionary:
	var out := {"families": fams.size(), "houses": 0, "bands": {"poor": 0, "getting_by": 0, "prosperous": 0}, "levels": {},
		"wealth": 0.0, "needs": {}, "house_wealth": {}, "house_level": {}}
	var count := {}
	for fam in fams:
		out.bands[fam.band] += 1
		out.levels[fam.level] = out.levels.get(fam.level, 0) + 1
		out.wealth += fam.wealth
		for need in fam.needs:
			var n: Array = out.needs.get(need, [0, 0])
			n[1] += 1
			if fam.needs[need].met:
				n[0] += 1
			out.needs[need] = n
		out.house_wealth[fam.house] = out.house_wealth.get(fam.house, 0.0) + fam.wealth
		out.house_level[fam.house] = maxi(out.house_level.get(fam.house, 1), fam.level)
		count[fam.house] = count.get(fam.house, 0) + 1
	for id in count:
		out.house_wealth[id] /= count[id]
	out.houses = count.size()
	if fams.size() > 0:
		out.wealth /= fams.size()
	return out


## H1: the highest house level there is (households.json may be capped: levels_most).
static func top_level() -> int:
	ready()
	var n := 1
	while cfg.levels.has(str(n + 1)) and n + 1 <= int(cfg.get("levels_most", 99)):
		n += 1
	return n


## H1: the families who had a delicacy today: any one of needs.delicacy.goods (shellfish or
## salted fish). `had` = {good: {family key: where from}} (Trades.merge). {family key: words}.
static func delicacy(had: Dictionary) -> Dictionary:
	ready()
	var out := {}
	for g in cfg.needs.delicacy.goods:
		for fk in had.get(g, {}):
			if not out.has(fk):
				out[fk] = str(g).replace("_", " ")
	return out


## How many floors of a house may hold families, by the level its families have reached.
static func family_floors(level: int) -> int:
	ready()
	return int(cfg.levels[str(level)].family_floors)


## Does another family come? (G3, with growth on.) The first few come anyway; after that only
## while the families already there are doing well enough on average.
static func family_arrives(families: int, average_wealth: float) -> bool:
	ready()
	return families < int(cfg.shows.free_families) or average_wealth >= float(cfg.shows.arrive_wealth) - 0.00001


## The families as lines of text, one each, and a line of totals.
static func report(fams: Array) -> String:
	var lines := PackedStringArray()
	var bands := {"poor": 0, "getting_by": 0, "prosperous": 0}
	for fam in fams:
		var parts := PackedStringArray()
		for need in fam.needs:
			var n: Dictionary = fam.needs[need]
			var e := "none" if is_inf(n.effort) else "%d" % int(round(n.effort))
			parts.append("%s %s (%s of %d)" % [need, "yes" if n.met else "NO", e, int(n.reach)])
		bands[fam.band] += 1
		lines.append("Household %s floor %d: level %d, %d of %d needs, wealth %d%%, %s; %s" % [fam.house, int(fam.floor) + 1,
			fam.level, fam.met, fam.of, int(round(fam.wealth * 100.0)), (fam.band as String).replace("_", " "), "; ".join(parts)])
	lines.append("Households: %d families; %d poor, %d getting by, %d prosperous" % [fams.size(), bands.poor, bands.getting_by, bands.prosperous])
	return "\n".join(lines)
