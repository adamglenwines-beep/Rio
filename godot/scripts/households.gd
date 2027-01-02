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

const RampGround := preload("res://scripts/ramp_ground.gd")   # R2

static var cfg := {}

var levels := {}                      # "house id/floor" -> the level that family has reached
var house_levels := {}                # overnight 1, the ladder: house id -> the house's one level (its top family's)


## Overnight 1, the ladder: a house has one level; its families stand on a ladder below it.
## A family's rung: the top family (floor 0) is at the house's level, each one below
## one less, never below 1 (a level 3 house holds 3, 2, 1).
static func rung(house_level: int, floor: int) -> int:
	return maxi(1, house_level - floor)


## The house's level under the ladder; a house not yet known (an old save, or a new house) takes the
## highest level any of its families had (1 for a new house).
## F3: the same, without remembering a guess for a house not yet known (the fishing boats ask while a save is loading).
func house_level_peek(id: String) -> int:
	if house_levels.has(id):
		return int(house_levels[id])
	var best := 1
	var pre := id + "/"
	for k in levels:
		if str(k).begins_with(pre):
			best = maxi(best, int(levels[k]))
	return best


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
var _net := PackedInt32Array()        # R3: per point, which separate network of lanes (and paving) it belongs to
var _inner := PackedInt32Array()       # R1: the points of ramps between their head and their foot: nobody steps on or off there (_pz -2)
var _banks := []                        # ST2: the player's stairs from a road: [head, foot, height at the head, how near]: beside them nobody climbs the bank
var _ramped := []                       # R2: the outlines of ramps on open ground: nobody goes through one from the side, on the way from a lane or a door
var _tips := PackedInt32Array()        # R1: their heads and feet: stepped on to only from about their own height (_pz -3), never from the quay below a head
var _pz := PackedInt32Array()         # R3: per point, the piazza whose paving it stands on (-1: a lane point)
var _piazzas := []                    # R3: the piazzas taken in with the lanes: {"at", "y", "rim" or "edge_r"}


static var level_at := Callable()     # W1: (Vector2) -> the height somebody there stands at; set by the game, unset in tests (0)
# P1: nobody wades through deep water, over the side of a deck or through a dockhouse (scripts/foot_ways.gd). Set by the game, unset in most tests.
static var dry := Callable()          # (Vector2, Vector2) -> can one go straight from here to there?
static var deck_at := Callable()      # (Vector2) -> the height of the planks under it, -INF where there are none
const StairRound := preload("res://scripts/stair_round.gd")      # (ST3)
static var round_it := Callable()     # (spot, its height, spot, its height) -> [the way round: PackedVector2Array, its effort] or []
static var clear := Callable()        # (Vector2, Vector2) -> does the straight way go through no house or building?
static var beside := Callable()       # (Vector2) -> the nearest dry spot to somebody who stands in the water; else the spot itself
static var steepest := Callable()     # (PackedVector2Array) -> how steep a way over open ground gets, for a cart
static var no_way := Callable()       # (Vector2, Vector2): told where there is no dry way, and people go straight as before


## W1: the height of a spot for a walk between two spots: the paving's when it stands on it.
func y_of(at: Vector2) -> float:
	if _grounds.is_empty():
		return 0.0
	for G: OpenGround in _grounds:
		if G.outline.size() > 2 and G.has(at):
			return G.y
	return float(level_at.call(at)) if level_at.is_valid() else 0.0


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/households.json"))
		if Lands.other():
			cfg.springs["island"] = []                        # CT1: those are Capraia's; another land's stand in its own file (Island.springs)


## Effort of walking between two spots: metres along, plus extra for every metre climbed or
## dropped. The same both ways (a trip to the fountain goes there and back). DEMO-EFFORT2 (2 Jan 2027): a one-way trip
## (Track.effort_of) no longer counts the metres down (effort.down); this, the reach of a need and the lanes' map, still
## counts effort.climb for each metre up or down: Claude's pick, to check with Adam (claude/jobs/DEMO-EFFORT2.md).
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
## R3 (v1.175, Adam: "open ground"): `piazzas` (optional; see piazzas_of) are open ground to walk and carry
## across. Each adds places to stand on its paving (its middle and round its edge), joined to each other
## straight across and to every lane point that comes to its edge. It is not a lane: nothing is planned from it.
static var _graphs := {}              # F3 (speed plan): the lane graphs built lately, by what they were built from (v1.274: shared by every Households)
static var _graph_order := []
# v1.274: the answers already worked out on this graph, kept with it. Lanes change seldom; the same doors and shops
# ask the same questions at every redraw. Nobody may write into what these hand out.
var _kept := {"hooks": {}, "maps": {}, "trees": {}, "grid": {}, "asked_h": {}, "asked_m": {}, "asked_t": {}, "pier": [0, 0, 0]}
static var graph_keep := true          # F3: off = the graph is built again every time, as before


## F1: `key` = the number of the game's one walking map (plot_field.gd, walk_facts), known already; 0 = work it out from the lanes and piazzas.
func set_lanes(lanes: Array, piazzas := [], key := 0) -> void:
	ready()
	var gkey := key
	if graph_keep:
		if gkey == 0:
			gkey = map_key(lanes, piazzas)
		if _graphs.has(gkey):                                 # F3: the same lanes and piazzas as a graph built lately: use it again
			var g: Array = _graphs[gkey]
			_p = g[0]
			_y = g[1]
			_nb = g[2]
			_net = g[3]
			_pz = g[4]
			_piazzas = g[5]
			_kept = g[6]
			_grounds = g[7]
			_note_doors()
			return
	var _fn := FreezeLog.now()
	_set_lanes_build(lanes, piazzas)
	_note_doors()
	_fn = FreezeLog.fine("map: joined up", _fn)
	if graph_keep:
		var sort := ""                                         # a town asks of its own lanes and piazzas: last time's questions of the same piazzas
		for z in _piazzas:
			sort += str(z.at)
		if _asked.has(sort):
			_ask_ahead(_asked[sort])
			FreezeLog.fine("map: asked ahead", _fn)
		_keep_graph(gkey, sort)


func _keep_graph(gkey: int, sort: String) -> void:
	_asked.erase(sort)
	_asked[sort] = _kept
	while _asked.size() > 12:
		_asked.erase(_asked.keys()[0])
	_graphs[gkey] = [_p, _y, _nb, _net, _pz, _piazzas, _kept, _grounds]
	_graph_order.append(gkey)
	while _graph_order.size() > 8:
		_graphs.erase(_graph_order.pop_front())


## SMOOTH1 (30 Dec 2026): the map set_lanes() would make, made beforehand and put with the others, on an object of its own and a little in each picture: `breathe` is asked between two pieces
## (true: it is not wanted any more). In one go it stopped the game for 0.2 to 0.5 s after each building set down. The answers are the same.
static func lanes_ahead(lanes: Array, piazzas: Array, key: int, breathe: Callable) -> void:
	if not graph_keep or key == 0 or _graphs.has(key):
		return
	ready()
	var H := Households.new()
	H._set_lanes_build(lanes, piazzas)
	H._note_doors()
	if await breathe.call():
		return
	var sort := ""
	for z in H._piazzas:
		sort += str(z.at)
	if _asked.has(sort):
		if await H._ask_ahead(_asked[sort], breathe):
			return
	if not _graphs.has(key):                                   # (somebody could not wait and has made it meanwhile)
		H._keep_graph(key, sort)


## What a walking map is known by: all it is made from.
static func map_key(lanes: Array, piazzas: Array) -> int:
	ready()
	return hash([lanes, piazzas, cfg.effort, StoneRun.on("walk")])


func _set_lanes_build(lanes: Array, piazzas: Array) -> void:
	_kept = {"hooks": {}, "maps": {}, "trees": {}, "grid": {}, "asked_h": {}, "asked_m": {}, "asked_t": {}, "pier": [0, 0, 0]}
	_kept["pier"] = [0, 0, 0]                                   # P1: which points are a pier's (they come last among the lanes), and from which on they are its deck
	var n_all := 0
	for L in lanes:
		if not L.get("pier", false):
			_kept.pier[0] = n_all + (L.pts as Array).size()
		if not L.get("apart", false):
			_kept.pier[2] = n_all + (L.pts as Array).size()
		n_all += (L.pts as Array).size()
	_kept.pier[1] = n_all
	_p = PackedVector2Array()
	_y = PackedFloat32Array()
	_nb = []
	_piazzas = piazzas
	var lkey := hash([lanes, cfg.effort])                        # v1.278: every town starts from the same lanes: those are joined up once
	if graph_keep and not _lanes_only.is_empty() and int(_lanes_only[0]) == lkey:
		_p = (_lanes_only[1] as PackedVector2Array).duplicate()
		_y = (_lanes_only[2] as PackedFloat32Array).duplicate()
		_nb = _copied(_lanes_only[3])
		_inner = _lanes_only[4]
		_tips = _lanes_only[5]
		_ramped = _lanes_only[6]
		_banks = _lanes_only[7]
	else:
		_join_lanes(lanes)
		if graph_keep:
			_lanes_only = [lkey, _p.duplicate(), _y.duplicate(), _copied(_nb), _inner, _tips, _ramped, _banks]
	_pz = PackedInt32Array()
	_pz.resize(_p.size())
	_pz.fill(-1)
	for i in _inner:                                           # R1
		_pz[i] = -2
	for i in _tips:
		_pz[i] = -3
	_grounds = []
	if StoneRun.on("walk"):                                    # W1: open ground, walked round what stands on it
		_open_grounds(lanes)
		_nets()
		_join_far(lanes)
		return
	var n_lane := _p.size()
	var around := int(cfg.effort.get("piazza_points", 16))
	for k in _piazzas.size():                                  # R3: the paving of each piazza
		var z: Dictionary = _piazzas[k]
		var first := _p.size()
		_p.append(z.at)
		for a in around:
			var ang := TAU * a / around
			_p.append((z.at as Vector2) + Vector2.from_angle(ang) * _rim(z, ang))
		for i in range(first, _p.size()):
			_y.append(float(z.get("y", 0.0)))
			_nb.append([PackedInt32Array(), PackedFloat32Array(), PackedFloat32Array()])
			_pz.append(k)
		for i in range(first, _p.size()):                        # straight across, from anywhere on it to anywhere
			for j in range(i + 1, _p.size()):
				_link(i, j, 0.0)
		for i in n_lane:                                         # and every lane point at its edge steps on to it
			if on_piazza(_p[i], k):
				for j in range(first, _p.size()):
					_link(i, j, -1.0)
	_nets()


func _nets() -> void:
	_net = PackedInt32Array()                                  # which points can be walked between at all
	_net.resize(_p.size())
	_net.fill(-1)
	var nets := 0
	for i in _p.size():
		if _net[i] >= 0:
			continue
		var todo := PackedInt32Array([i])
		_net[i] = nets
		while not todo.is_empty():
			var c := todo[todo.size() - 1]
			todo.resize(todo.size() - 1)
			for j in _nb[c][0]:
				if _net[j] < 0:
					_net[j] = nets
					todo.append(j)
		nets += 1


## W1: the open grounds as points: the corners to turn at, the gates where lanes come on, and the spots walked to.
var _grounds := []                     # OpenGround, one for each piazza

func _open_grounds(lanes: Array) -> void:
	OpenGround.ready()
	Ramps.ready()
	var O := OpenGround.cfg
	var n_lane := _p.size()
	var add := func(at: Vector2, y: float, k: int) -> int:
		_p.append(at)
		_y.append(y)
		_nb.append([PackedInt32Array(), PackedFloat32Array(), PackedFloat32Array()])
		_pz.append(k)
		return _p.size() - 1
	for k in _piazzas.size():
		var z: Dictionary = _piazzas[k]
		var G := OpenGround.of(z)
		_grounds.append(G)
		if G.outline.size() < 3:
			continue
		var gates := []                                          # [the lane's point, where it comes on to the paving]
		var i0 := 0
		var box := Rect2(G.outline[0], Vector2.ZERO)
		for q in G.outline:
			box = box.expand(q)
		box = box.grow(float(O.reach))
		for L in lanes:
			var i1: int = i0 + (L.pts as Array).size()
			if L.get("apart", false):                              # (P1: nobody steps from a deck's side on to the paving; its foot has a way of its own)
				i0 = i1
				continue
			var run := []                                          # the points of one stretch of this lane beside or on the paving, at its height
			var level := float(z.get("level", O.level))
			if L.has("ground"):                                    # R2 (try 3): from a lane led to a ramp's foot people take the ramp, and step straight on to the paving only where that is a kerb high
				level = minf(level, float(Ramps.cfg.open.kerb_over))
			for i in range(i0, i1 + 1):
				var far := INF
				if i < i1 and _pz[i] != -2 and box.has_point(_p[i]) and absf(_y[i] - G.y) <= (level if not L.has("led") else _by_foot(L.led, _p[i], level)):   # (Q2: a quay takes level ways only: its steps are ways of their own)
					far = G.away(_p[i])
				if far <= float(O.reach) and not (L.has("only_ends") and i > i0 and i < i1 - 1):   # (R1: nobody steps off a ramp's side)
					run.append([i, far])
					continue
				if run.is_empty():
					continue
				var near := run.filter(func(r): return r[1] <= float(O.touch))
				if near.is_empty():
					run.sort_custom(func(a, b): return a[1] < b[1])
					near = [run[0]]
				var last := Vector2(INF, INF)
				for r in near.size():
					var at := _p[near[r][0]]
					if r == 0 or r == near.size() - 1 or at.distance_to(last) >= float(O.along):
						gates.append([near[r][0], at if near[r][1] <= 0.0 else G.onto(at)])
						last = at
				run = []
			if (L.pts as Array).size() > 1 and not L.has("only_ends"):   # the lane itself may not run on through a stall: the way round is on the paving
				for i in range(i0, i1 - 1):
					if box.has_point(_p[i]) and absf(_y[i] - G.y) <= float(O.level) and G.has(_p[i]) and not G.sees(_p[i], _p[i + 1], G.inside(_p[i]), G.inside(_p[i + 1])):
						_unlink(i, i + 1)
			i0 = i1
		for st in z.get("stairs", []):                            # a flight of steps down to the ground outside: its foot can be walked to
			var foot: int = add.call(st[0], float(st[1]), -1)
			gates.append([foot, G.onto(st[2], 0.5)])
			for i in n_lane:
				if _p[i].distance_to(st[0]) <= float(cfg.effort.join) and absf(_y[i] - float(st[1])) < 1.0:
					_link(i, foot, -1.0)
		G.first = _p.size()
		for c in G.corners:
			add.call(c, G.y, k)
		for i in G.corners.size():
			for j in range(i + 1, G.corners.size()):
				var d := G.corners[j] - G.corners[i]
				if G.taut(i, d) and G.taut(j, d) and G.sees(G.corners[i], G.corners[j]):
					_link(G.first + i, G.first + j, 0.0)
		var ins := []
		for g in gates.size():
			var id: int = gates[g][0]
			if gates[g][1] != _p[id]:                              # the lane ends beside the paving: a gate on its edge
				id = add.call(gates[g][1], G.y, k)
				_link(gates[g][0], id, _step_slope(gates[g][0], id))
			G.gates.append(id)
			ins.append(G.inside(_p[id]))
		for a in G.gates.size():
			var ia := G.gates[a]
			var some := false
			for i in G.corners.size():
				if G.taut(i, _p[ia] - G.corners[i]) and G.sees(_p[ia], G.corners[i], ins[a]):
					_link(ia, G.first + i, _step_slope(ia, G.first + i))
					some = true
			for b in range(0, G.gates.size()):
				if b != a and G.sees(_p[ia], _p[G.gates[b]], ins[a], ins[b]):
					some = true
					if b > a:
						_link(ia, G.gates[b], _step_slope(ia, G.gates[b]))
			if not some and G.gates.size() + G.corners.size() > 1:  # nothing to be seen from here: the old way, straight across
				OpenGround.shut_in(_p[ia])
				for b in G.gates.size():
					if b != a:
						_link(ia, G.gates[b], -1.0)
				for i in G.corners.size():
					_link(ia, G.first + i, -1.0)
		G.spot_first = _p.size()
		for sp in z.get("spots", []):
			G.spots.append(sp)
			add.call(sp, G.y, k)


## A join between a lane and the paving: level is free for a cart, a height to climb is steps.
func _step_slope(a: int, b: int) -> float:
	var up := absf(_y[a] - _y[b])
	return -1.0 if up <= float(OpenGround.cfg.step) else up / minf(1.0, maxf(0.3, _p[a].distance_to(_p[b])))


func _unlink(a: int, b: int) -> void:
	for pair in [[a, b], [b, a]]:
		var N: Array = _nb[pair[0]]
		var at: int = N[0].find(pair[1])
		if at >= 0:
			for l in 3:
				N[l].remove_at(at)


## R2: how high a step on to the paving people take from a lane led to a ramp's foot: within the ramp's reach (led_near) no more than a kerb, for
## there the ramp is the way; farther along the lane as from any other.
func _by_foot(led: Dictionary, p: Vector2, most: float) -> float:
	return minf(most, float(Ramps.cfg.open.kerb_over)) if p.distance_to(led.at) < float(led.far) else most


## W1: a lane that comes to the paving's edge but nowhere at its height, and is joined to it no other way: steps where the
## difference is least. And a spot's number belongs to the network of the ground it stands on.
func _join_far(lanes: Array) -> void:
	var again := false
	for k in _grounds.size():
		var G: OpenGround = _grounds[k]
		if G.outline.size() < 3 or not bool(_piazzas[k].get("far", true)):
			continue
		var mine := {}
		for g in G.gates:
			mine[_net[g]] = true
		var best := {}                                           # network -> [height to climb, its point]
		var n := 0
		for L in lanes:
			if L.get("apart", false):                              # (P1: not from a deck; those come last)
				break
			n += (L.pts as Array).size()
		for i in n:
			if _pz[i] == -2 or mine.has(_net[i]) or _p[i].distance_to(_piazzas[k].at) > 60.0 or not on_piazza(_p[i], k):
				continue
			var up := absf(_y[i] - G.y)
			if not best.has(_net[i]) or up < float(best[_net[i]][0]):
				best[_net[i]] = [up, i]
		# Z1: a lane beside the paving with no way of its own on to it keeps its low step down, even when another lane
		# already leads in. Else drawing that other lane would send the whole street up and round by it.
		var low := float(OpenGround.cfg.get("low_join", 0.0))
		var n0 := 0
		for li in lanes.size():
			var n1: int = n0 + (lanes[li].pts as Array).size()
			var own: bool = lanes[li].get("pier", false)
			var pick := []                                        # [height to climb, its point]
			for i in range(n0, n1 if not own else n0):
				if not mine.has(_net[i]) or G.gates.has(i) or Array(_nb[i][0]).any(func(j): return _pz[j] == k and G.gates.has(j)):
					own = true                                      # (or not joined at all yet: that is seen to above)
					break
				var up := absf(_y[i] - G.y)
				if up <= (low if not lanes[li].has("led") else _by_foot(lanes[li].led, _p[i], low)) and _p[i].distance_to(_piazzas[k].at) <= 60.0 and (pick.is_empty() or up < float(pick[0])) and on_piazza(_p[i], k):
					pick = [up, i]
			if not own and not pick.is_empty():
				best["lane %d" % li] = pick
			n0 = n1
		for t in best:
			var i: int = best[t][1]
			var q := G.onto(_p[i])
			var kq := G.inside(q)
			var some := false
			for c in G.corners.size():
				if G.sees(q, G.corners[c], kq):
					_link(i, G.first + c, float(best[t][0]))
					some = true
			for g in G.gates:
				if G.sees(q, _p[g], kq, G.inside(_p[g])):
					_link(i, g, float(best[t][0]))
					some = true
			G.gates.append(i)
			again = true
	if again:
		_nets()
	for k in _grounds.size():
		var G: OpenGround = _grounds[k]
		var net := -1
		if not G.gates.is_empty():
			net = _net[G.gates[0]]
		elif not G.corners.is_empty():
			net = _net[G.first]
		if net >= 0:
			for i in G.spots.size():
				_net[G.spot_first + i] = net


static var _lanes_only := []           # [hash, points, heights, neighbours] of the lanes last joined up

## Everybody's neighbours, as lists of their own (a plain copy would share them).
static func _copied(nb: Array) -> Array:
	var out := []
	for N in nb:
		out.append([N[0].duplicate(), N[1].duplicate(), N[2].duplicate()])
	return out


## Every lane's points, joined to the next ones and to other lanes where they meet.
func _join_lanes(lanes: Array) -> void:
	var lane_of := PackedInt32Array()
	var apart := PackedByteArray()                              # P1: a pier's deck is joined to another way only where they share a spot, never over its side
	var ends := {}                                             # R1: the head and the foot of each ramp the player made
	var steps := {}                                            # R1: the lanes that are a flight of steps
	_inner = PackedInt32Array()
	_tips = PackedInt32Array()
	_ramped = []
	_banks = []
	for L in lanes:
		if L.has("bank"):                                             # ST2
			_banks.append(L.bank)
		for q in L.get("walls", []):
			_ramped.append([Quay.box_of(q), q])
		if L.has("shape"):
			var box := Rect2(L.shape[0], Vector2.ZERO)
			for q in L.shape:
				box = box.expand(q)
			_ramped.append([box, L.shape])
	for li in lanes.size():
		if lanes[li].has("steps"):
			steps[li] = true
		var L: Dictionary = lanes[li]
		var pts: Array = Array(L.pts)
		var ys: Array = Array(L.get("ys", []))
		var first := _p.size()
		for i in pts.size():
			_p.append(pts[i])
			_y.append(float(ys[i]) if i < ys.size() else 0.0)
			_nb.append([PackedInt32Array(), PackedFloat32Array(), PackedFloat32Array()])   # C2: third = the lane's slope there for a cart (-1 at a junction between two lanes)
			lane_of.append(li)
			apart.append(1 if L.get("apart", false) else 0)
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
			if L.has("ramp"):                                        # R1: a cart takes a ramp made for it as it is, and the lane before it for its own slope
				g = 0.0 if L.ramp[i - 1] == 1 else minf(g, absf(_y[first + i] - _y[first + i - 1]) / maxf(cum[i] - cum[i - 1], 0.01))
			if L.has("cut") and (L.cut[i - 1] == 1 or L.cut[i] == 1):      # R2: that piece of it lies under a ramp
				continue
			_link(first + i - 1, first + i, 0.0 if bool(L.get("cart", false)) else g, StairRound.metre(pts[i - 1], pts[i]) if L.has("steps") else 1.0)   # carts plan D1: a cart road has no steps anywhere
		if L.has("cut"):
			for i in pts.size():
				if L.cut[i] == 1:
					_inner.append(first + i)
					ends[first + i] = -1
		if L.has("only_ends"):
			for i in range(1, pts.size() - 1):
				_inner.append(first + i)
				ends[first + i] = -1
			ends[first] = 1
			ends[first + pts.size() - 1] = 2 if L.has("ground") else 1
			_tips.append_array([] if L.get("both_ends", false) else [first] if L.has("ground") else [first, first + pts.size() - 1])   # (R2: its foot on open ground is stepped on to like any place of a lane)
		if L.get("closed", false) and pts.size() > 2:
			_link(first, _p.size() - 1, absf(_y[first] - _y[_p.size() - 1]) / maxf(_p[first].distance_to(_p[_p.size() - 1]), 0.01))
	# junctions: points of different lanes within `join` of each other
	var join := float(cfg.effort.join)
	var tip := float(cfg.effort.ramp_ends)
	Ramps.ready()
	var foot_up := float(Ramps.cfg.open.join_up)             # (R2)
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
					if j > i and lane_of[j] != lane_of[i] and _p[i].distance_to(_p[j]) <= (join if apart[i] + apart[j] == 0 else 0.05):
						if not _ramped.is_empty() and through_ramp(_p[i], _p[j]):
							continue                                       # R2
						var foot := int(ends.get(i, 1)) == 2 or int(ends.get(j, 1)) == 2   # (R2: on open ground: joined to a lane a little higher or lower too, by its slope)
						if not ends.is_empty() and (ends.has(i) or ends.has(j)) and (int(ends.get(i, 1)) < 0 or int(ends.get(j, 1)) < 0 or absf(_y[i] - _y[j]) > (foot_up if foot else tip)):
							continue                                       # R1: a ramp is joined at its head and its foot, at their height, and nowhere between
						if foot and not _banks.is_empty() and over_bank(_p[i], _y[i], j):
							continue                                       # (ST2)
						var g := -1.0
						if foot and absf(_y[i] - _y[j]) > tip:
							g = absf(_y[i] - _y[j]) / maxf(0.01, _p[i].distance_to(_p[j]))
						if not steps.is_empty() and (steps.has(lane_of[i]) or steps.has(lane_of[j])) and absf(_y[i] - _y[j]) > 0.3:
							g = absf(_y[i] - _y[j]) / maxf(0.01, _p[i].distance_to(_p[j]))   # R1: beside a flight of steps down to a quay: carts went from the lane at its head to its foot
						_link(i, j, g)


## R2: does the straight way between two spots go through the side of a ramp on open ground? (Its own head and foot lie outside its outline.)
func through_ramp(a: Vector2, b: Vector2) -> bool:
	for R in _ramped:
		if (R[0] as Rect2).intersects(Rect2(a, Vector2.ZERO).expand(b), true) and RampGround.crosses(R[1], a, b):
			return true
	return false


## ST2: from a spot by the foot of the player's stairs to the road at their head, or the other way round, and not by the stairs: up the bank or the wall beside them. Nobody does that.
func over_bank(at: Vector2, y: float, i: int) -> bool:
	return up_bank(at, y, _p[i], _y[i])


func up_bank(at: Vector2, y: float, to: Vector2, to_y: float) -> bool:
	if absf(y - to_y) <= float(cfg.effort.ramp_ends):
		return false
	for B in _banks:
		var up := absf(y - float(B[2])) < absf(to_y - float(B[2]))      # (which of the two stands on the road)
		var hi := at if up else to
		var lo := to if up else at
		if (absf((y if up else to_y) - float(B[2])) < 0.6 or absf(y - to_y) > 0.6) and hi.distance_to(B[0]) < float(B[3]) and lo.distance_to(B[1]) < float(B[3]):
			return true
	return false


## R3: the piazzas among a town's services, for set_lanes: those that carry their edge ("edge_r", and "rim"
## for one shaped by the ground), as plot_field.gd marks every founded well.
static func piazzas_of(services: Array) -> Array:
	var out := []
	for s in services:
		if s.has("edge_r"):
			var z := {"at": s.at, "y": float(s.get("y", 0.0)), "edge_r": float(s.edge_r)}
			if s.has("rim"):
				z["rim"] = s.rim
			if StoneRun.on("walk"):                              # W1: what stands in the way on it, and what is walked to there
				z["blocks"] = s.get("blocks", [])
				z["stairs"] = s.get("stairs", [])
				var spots := PackedVector2Array()
				for o in services:
					var d: Vector2 = (o.at as Vector2) - (s.at as Vector2)
					if d.length() <= _rim(z, d.angle()) + 1.0:
						spots.append(o.at)
				z["spots"] = spots
			out.append(z)
		if s.has("ground") and StoneRun.on("walk"):             # W2, Q2: other paved ground (a ramp's landing, a quay)
			out.append(s.ground)
	return out


## F1: the piazzas a town's walks may cross: every one on the map when the game gives them ("piazzas", see plot_field.gd, walk_facts), else
## those among the services given.
static func piazzas_in(town: Dictionary) -> Array:
	return town.piazzas if town.has("piazzas") else piazzas_of(town.get("services", []))


## How far a piazza's edge is from its middle in a direction.
static func _rim(z: Dictionary, ang: float) -> float:
	if z.has("rim"):
		var rims: PackedFloat32Array = z.rim
		return rims[int(round(fposmod(ang, TAU) / TAU * rims.size())) % rims.size()]
	return float(z.get("edge_r", 0.0))


## Is a spot on piazza `k`'s paving, or at its edge (within effort.piazza_edge metres of it)?
func on_piazza(at: Vector2, k: int) -> bool:
	var z: Dictionary = _piazzas[k]
	if z.has("outline"):
		return (_grounds[k] as OpenGround).away(at) <= maxf(0.0, float(cfg.effort.get("piazza_edge", 3.0)))
	var d: Vector2 = at - (z.at as Vector2)
	return d.length() <= _rim(z, d.angle()) + maxf(0.0, float(cfg.effort.get("piazza_edge", 3.0)))


## The height of a lane `s` metres along it (`first` = its first point, `cum` = metres along at each point).
func _lane_y(first: int, cum: PackedFloat32Array, s: float) -> float:
	var i := clampi(cum.bsearch(s), 1, cum.size() - 1)         # v1.274: found by halving (the list is 32-bit, so then to the exact place)
	while i > 1 and cum[i - 1] >= s:
		i -= 1
	while i < cum.size() - 1 and cum[i] < s:
		i += 1
	var t := clampf((s - cum[i - 1]) / maxf(cum[i] - cum[i - 1], 0.0001), 0.0, 1.0)
	return lerpf(_y[first + i - 1], _y[first + i], t)


func _link(a: int, b: int, slope: float, metre := 1.0) -> void:
	var e := effort(_p[a], _y[a], _p[b], _y[b], metre)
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
	for hk in hooks(at, y):
		if hk[1] < be:
			be = hk[1]
			best = hk[0]
	if best < 0:
		return [-1, INF]
	return [best, be]


## R3 (v1.175): every way on to the lanes from a spot: for each separate network of lanes within
## max_off_lane, the point of it that is least effort to step on to: [[point, effort], ...] ([] = cut off).
## One hook-on point could leave a house cut off while a joined lane ran past its door. A spot on a piazza
## (or at its edge) walks its paving at the lane rate, not the off-lane rate.
func hooks(at: Vector2, y: float) -> Array:
	var D := door_at(at)                                       # KA9
	if not D.is_empty():
		at = D[1]
	var key := [at, y]
	var kept: Dictionary = _kept.hooks
	_kept.asked_h[key] = true
	if graph_keep and kept.has(key):
		return kept[key]
	var out := _hooks_work(at, y)
	if kept.size() > 20000:
		kept.clear()
	kept[key] = out
	return out


## hooks() worked out; writes nothing, so many can be worked out side by side.
func _hooks_work(at: Vector2, y: float) -> Array:
	var most := float(cfg.effort.max_off_lane)
	var off := float(cfg.effort.off_lane)
	var mine := {}                                             # the piazzas this spot stands on
	for k in _piazzas.size():
		if on_piazza(at, k):
			mine[k] = true
	var best := {}                                             # network -> [point, effort]
	var climb := float(cfg.effort.climb)
	var open := []                                             # W1: on open ground: every corner, gate and spot in plain sight
	var walk := not _grounds.is_empty()
	if walk:
		for k in mine.keys():
			if not _steps_on(at, y, k):                          # its door looks the other way, or stands above or below the wall
				mine.erase(k)
				continue
			_open_hooks(at, y, k, open)
	var pier0: int = _kept.pier[0]                             # P1: the ways of piers are one more way on, and take no lane's place
	var pier1: int = _kept.pier[1]
	var tip := float(cfg.effort.ramp_ends)
	var past := {}                                            # R2: network -> the nearest way on to it that goes through a ramp's side: only where there is no other
	for i in _points_near(at, most):
		var away := at.distance_to(_p[i])
		if away > most:
			continue
		var k := _pz[i] if _pz.size() > i else -1
		if (k >= 0 and walk) or k == -2 or (k == -3 and absf(y - _y[i]) > tip):   # (on paving, or R1: on a ramp between its head and its foot, or at one of them from far below or above it)
			continue
		var e := away * (1.0 if mine.has(k) else off) + absf(y - _y[i]) * climb   # (as effort())
		var net := _net[i] if _net.size() > i else 0
		if i >= pier0 and i < pier1:
			net = -1 - net
		if not best.has(net) or e < best[net][1]:
			if not _ramped.is_empty() and through_ramp(at, _p[i]) or not _banks.is_empty() and over_bank(at, y, i):
				if not past.has(net) or e < past[net][1]:
					past[net] = [i, e]
				continue
			best[net] = [i, e]
	for net in past:
		if not best.has(net):
			best[net] = past[net]
	if walk:                                                   # W1: a door a little way off steps on to the paving where it is nearest, if that is its nearest way on
		for k in _grounds.size():
			var G: OpenGround = _grounds[k]
			if mine.has(k) or G.outline.size() < 3 or G.gates.size() + G.corners.size() == 0:
				continue
			var d := G.away(at)
			var net := _net[G.gates[0] if not G.gates.is_empty() else G.first]
			var e := d * off + absf(y - G.y) * climb
			if d <= most and (not best.has(net) or e < float(best[net][1])) and (_steps_on(at, y, k) or (open.is_empty() and not best.has(net))):
				best.erase(net)
				_open_hooks(at, y, k, open, off)
	if walk and not mine.is_empty() and not _tips.is_empty():  # R1: on a quay that has a ramp one goes on by its ways, not over its edge to the lane well above it
		for net in best.keys():
			if net >= 0 and absf(y - _y[best[net][0]]) > tip and mine.keys().any(func(k): return Array((_grounds[k] as OpenGround).gates).any(func(g): return _pz[g] == -3 and _net[g] == net)):
				best.erase(net)
	if dry.is_valid():                                         # P1: not through the sea: the next best place of that network, or the way round
		open = _dry_open(at, y, open)
		for net in best.keys():                                  # (somebody who stands on a deck, or at its foot, goes along it, where it leads to the lanes at all)
			var i: int = best[net][0]
			if net < 0 and at.distance_to(_p[i]) < 3.0 and absf(float(deck_at.call(at)) - _y[i]) < 0.1 and _net.find(_net[i]) < pier0 and dry.call(at, _p[i]):
				return [best[net]]
		for net in best.keys():                                  # (somebody on the paving leaves it by its gates, not over its wall to a pier's way beyond)
			if net < 0 and not mine.is_empty() and open.any(func(h): return _net[int(h[0])] == -1 - net):
				best.erase(net)
		for net in best.keys():
			var p := _p[best[net][0]]
			if not dry.call(at, p):
				best[net] = _dry_hook(at, y, best[net], net, most, off, mine, true)
			elif net < 0 and not clear.call(at, p):                  # (a pier's way is new to the map: nobody goes through a house to it, nor a cart up to it where it is steep)
				if not open.is_empty() or best.keys().any(func(k): return k >= 0 and not wet(best[k])):
					best.erase(net)                                        # (they have their own lanes)
					continue
				best[net] = _dry_hook(at, y, best[net], net, most, off, mine, false)
			elif net < 0:
				best[net] = [best[net][0], best[net][1], false, PackedVector2Array(), steepest.call(PackedVector2Array([at, p]))]
			if net < 0 and wet(best[net]):                           # (nobody wades to a pier)
				best.erase(net)
		if open.is_empty() and best.size() > 1 and best.values().any(func(b): return not wet(b)):   # (a network that can only be waded to is left alone when there is another)
			for net in best.keys():
				if wet(best[net]):
					best.erase(net)
	if _by_gate.has(at) and not open.is_empty():
		best.clear()                                            # KA9: from the door of a building on a quay one goes round what stands there to the quay's ways on, not straight to the lane beyond
	var out: Array = best.values()
	out.append_array(open)
	return out


## P1: is this one of hooks() only to be had by wading?
static func wet(hk: Array) -> bool:
	return hk.size() > 2 and bool(hk[2])


## P1: may a cart that climbs no more than max_grade (-1 = somebody on foot) take this one of hooks()?
static func takes(hk: Array, max_grade: float) -> bool:
	return max_grade < 0.0 or hk.size() < 5 or float(hk[4]) <= max_grade + 0.0001


## P1: the way on to a network of lanes that gets nobody wet, in the place of the easiest one (`was`), which does or goes through a house:
## [point, effort, do they wade as before?, the spots between here and there, the steepest a cart meets]. It goes through no house or building, and
## it opens no way to a cart where the old one had none (a lane point with steps on every side).
func _dry_hook(at: Vector2, y: float, was: Array, net: int, most: float, off: float, mine: Dictionary, go_round: bool) -> Array:
	var climb := float(cfg.effort.climb)
	var from: Vector2 = beside.call(at)                         # (a building that stands in the water: they wade to the dry spot beside it, and go on from there)
	var pre := PackedVector2Array([from] if from != at else [])
	var more := from.distance_to(at) * off
	var tip := float(cfg.effort.ramp_ends)                      # (R1: as in hooks())
	var list := []
	for i in _points_near(from, most):
		if (_net[i] if _net.size() > i else 0) != (net if net >= 0 else -1 - net) or (net < 0) != (i >= int(_kept.pier[0]) and i < int(_kept.pier[1])) or (_pz[i] >= 0 and not _grounds.is_empty()) or _pz[i] == -2 or (_pz[i] == -3 and absf(y - _y[i]) > tip) or from.distance_to(_p[i]) > most:
			continue
		list.append([more + from.distance_to(_p[i]) * (1.0 if mine.has(_pz[i]) else off) + absf(y - _y[i]) * climb, i])
	list.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	var best := []
	var through := []                                          # dry, but through a house
	for e in list:
		var free: bool = clear.call(from, _p[e[1]])                 # (asked first: it is the quicker question)
		if (free or through.is_empty()) and dry.call(from, _p[e[1]]):
			if free:
				best = [e[1], e[0], pre]
				break
			through = [e[1], e[0], pre]
	var tries := 0
	for e in list if go_round else []:                         # a shorter way round, or the only one (on to a deck there is none but over its foot)
		if e[1] >= int(_kept.pier[2]) and e[1] < int(_kept.pier[1]):
			continue
		if tries >= (3 if not best.is_empty() else int(FootWays.cfg.round.tries)) or (not best.is_empty() and float(e[0]) >= float(best[1])):
			break
		tries += 1
		var r: Array = round_it.call(from, y, _p[e[1]], _y[e[1]])
		if not r.is_empty() and (best.is_empty() or more + float(r[1]) < float(best[1])):
			best = [e[1], more + float(r[1]), pre + (r[0] as PackedVector2Array).slice(1, (r[0] as PackedVector2Array).size() - 1)]
	if best.is_empty() and not through.is_empty() and net >= 0:
		return [through[0], through[1], false, through[2], INF]
	if best.is_empty():
		return [was[0], was[1], true, PackedVector2Array(), INF]
	var slope: float = steepest.call(PackedVector2Array([from]) + best[2] + PackedVector2Array([_p[best[0]]]))
	if net >= 0:
		var had := INF                                             # how steep it was for a cart to leave the old place on the lane
		for s in _nb[int(was[0])][2]:
			had = minf(had, maxf(0.0, s))
		slope = maxf(slope, had)
	return [best[0], best[1], false, best[2], slope]


## P1: of the ways on to open ground, those that are dry; all of them, if none is.
func _dry_open(at: Vector2, _y0: float, open: Array) -> Array:
	var some := open.filter(func(h): return at.distance_to(_p[int(h[0])]) < 0.05 or (_grounds.any(func(G): return G.outline.size() > 2 and G.has(at)) or dry.call(at, _p[int(h[0])])))
	return some if not some.is_empty() else open


## P1: the spots between somebody's own place and their first place of the lanes, where the straight way is not dry: what hooks() (hks) found.
func between(at: Vector2, i: int, hks: Array) -> PackedVector2Array:
	for h in hks:
		if int(h[0]) == i and h.size() > 3:
			if wet(h) or (not (h[3] as PackedVector2Array).is_empty() and not dry.call(at, h[3][0])):
				no_way.call(at, _p[i])
			return h[3]
	if not dry.is_valid() or (_pz.size() > i and _pz[i] >= 0 and not _grounds.is_empty() and (_grounds[_pz[i]] as OpenGround).has(at)) or dry.call(at, _p[i]):
		return PackedVector2Array()
	var r: Array = round_it.call(at, y_of(at), _p[i], _y[i])
	if r.is_empty():
		no_way.call(at, _p[i])
		return PackedVector2Array()
	return (r[0] as PackedVector2Array).slice(1, (r[0] as PackedVector2Array).size() - 1)


func steps_on(at: Vector2, G: OpenGround) -> bool:
	return _steps_on(at, y_of(at), _grounds.find(G))


## W1: may somebody at a spot step straight on to open ground k? Not through a house, nor up or down its wall.
func _steps_on(at: Vector2, y: float, k: int) -> bool:
	var G: OpenGround = _grounds[k]
	if G.outline.size() < 3:
		return false
	if G.has(at):
		return true
	var q := G.onto(at)
	return absf(y - G.y) <= float(OpenGround.cfg.level) and G.sees(at, q, G.inside(at), G.inside(q)) and (_ramped.is_empty() or not through_ramp(at, q))   # (ST2: nor through the side of stairs)


## KA9: a building on a quay, by its middle: [its middle, the spot before its door, the door, its outline], or []. One goes to its door, not to the nearest wall.
func door_at(at: Vector2) -> Array:
	return _doors.get(at, [])


var _doors := {}                           # a building's middle -> as above
var _by_gate := {}                         # the spots from which one leaves a quay by its ways on (OpenGround.by_gate), where it has any
func _note_doors() -> void:
	_doors = {}
	_by_gate = {}
	for G: OpenGround in _grounds:
		for D: Array in G.doors:
			_doors[D[0]] = D
		if not G.gates.is_empty():
			for q in G.by_gate:
				_by_gate[q] = true


## W1: the ways on to open ground k for somebody standing on it or at its edge: [[point, effort], ...] added to `out`.
func _open_hooks(at: Vector2, y: float, k: int, out: Array, off := 1.0) -> void:
	var G: OpenGround = _grounds[k]
	if G.outline.size() < 3:
		return
	var from := G.from(at)
	var ka := G.inside(from)
	var up := absf(y - G.y) * float(cfg.effort.climb) + from.distance_to(at) * off
	var n := out.size()
	for i in G.corners.size():
		if G.taut(i, from - G.corners[i]) and G.sees(from, G.corners[i], ka):
			out.append([G.first + i, up + from.distance_to(G.corners[i])])
	for g in G.gates:
		if G.sees(from, G.onto(_p[g]), ka, G.inside(G.onto(_p[g]))):
			out.append([g, absf(y - _y[g]) * float(cfg.effort.climb) + from.distance_to(at) * off + from.distance_to(_p[g])])
	if out.size() == n and G.corners.size() + G.gates.size() > 0:   # shut in: the old way, straight across
		OpenGround.shut_in(at)
		for i in G.corners.size():
			out.append([G.first + i, up + from.distance_to(G.corners[i])])
		for g in G.gates:
			out.append([g, absf(y - _y[g]) * float(cfg.effort.climb) + from.distance_to(at) * off + from.distance_to(_p[g])])
	for s in G.spots.size():
		if G.spots[s].distance_to(at) < 0.05:
			out.append([G.spot_first + s, 0.0])
		elif G.sees(from, G.spots[s], ka, G.inside(G.spots[s])):
			out.append([G.spot_first + s, up + from.distance_to(G.spots[s])])


## W1: the hooks of the one end of a walk, without the other places in sight: nobody walks through a stall to the next one.
func own_hooks(hks: Array, at: Vector2) -> Array:
	if _grounds.is_empty():
		return hks
	return hks.filter(func(h):
		var k := _pz[int(h[0])]
		return k < 0 or int(h[0]) < (_grounds[k] as OpenGround).spot_first or _p[int(h[0])].distance_to(at) < 0.05)


func _make_grid(cell: float) -> void:
	var grid: Dictionary = _kept.grid
	for i in _p.size():
		var c := Vector2i(floori(_p[i].x / cell), floori(_p[i].y / cell))
		if not grid.has(c):
			grid[c] = PackedInt32Array()
		grid[c].append(i)


## v1.278: when the lanes change, nearly every question asked of the old ones (the way on to the lanes from each door,
## the walk to each shop) is asked again of the new ones, one after another. Here they are all worked out side by side,
## on every processor the computer has, and kept as if they had been asked. Only the time differs, not the answers.
static var _asked := {}                # by the piazzas taken in: what was kept for the last lanes they were joined to
var _jobs := []
var _done := []

## `breathe` (SMOOTH1): asked between two bundles of questions; true = given up.
func _ask_ahead(was: Dictionary, breathe := Callable()) -> bool:
	if _p.is_empty():
		return false
	if await _side_by_side(was.asked_h.keys(), func(i: int) -> void: _done[i] = _hooks_work(_jobs[i][0], _jobs[i][1]), breathe):
		return true
	for i in _jobs.size():
		_kept.hooks[_jobs[i]] = _done[i]
	var jobs := []                                             # [[the ways on], steepest, which list, its key]
	for key in was.asked_m:
		var from := []
		for k in range(1, (key as Array).size(), 2):
			from.append_array(own_hooks(hooks(key[k], key[k + 1]), key[k]))
		jobs.append([from, key[0], "maps", key])
	for key in was.asked_t:
		jobs.append([hooks(key[0], key[1]), key[2], "trees", key])
	_kept.asked_h.clear()
	if await _side_by_side(jobs, func(i: int) -> void: _done[i] = spread(_jobs[i][0], _jobs[i][1]), breathe):
		return true
	for i in jobs.size():
		_kept[jobs[i][2]][jobs[i][3]] = _done[i][0] if jobs[i][2] == "maps" else _done[i]
	_jobs = []
	_done = []
	return false


func _side_by_side(jobs: Array, work: Callable, breathe := Callable()) -> bool:
	_jobs = jobs
	_done = []
	_done.resize(jobs.size())
	if jobs.is_empty():
		return false
	if _kept.grid.is_empty():                                  # (v1.603) what they all look things up in is there before they start. In a new town nobody had asked yet: they all made it at once, and the game closed
		_make_grid(float(cfg.effort.max_off_lane) + 0.5)
	_plain_stretches()
	if not breathe.is_valid():
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(work, jobs.size(), -1, true))
		return false
	var from := 0                                              # in bundles: the game waits for each (nothing may change while they read), but for no more than a few ms
	var n := OS.get_processor_count()
	while from < jobs.size():
		n = mini(n, jobs.size() - from)
		var t := Time.get_ticks_usec()
		var at := from
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void: work.call(at + i), n, -1, true))
		from += n
		n = clampi(int(n * float(Play.cfg.get("spread", {}).get("map_ms", 5.0)) * 1000.0 / maxf(1.0, Time.get_ticks_usec() - t)), OS.get_processor_count(), n * 4)
		if await breathe.call():
			return true
	return false


## v1.274: the lane points that can lie within `most` metres of a spot, in their own order (a few squares of a grid
## instead of every point of every lane).
func _points_near(at: Vector2, most: float) -> PackedInt32Array:
	var cell := most + 0.5
	var grid: Dictionary = _kept.grid
	if grid.is_empty():
		_make_grid(cell)
	var out := PackedInt32Array()
	var m := Vector2i(floori(at.x / cell), floori(at.y / cell))
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			var c := m + Vector2i(dx, dz)
			if grid.has(c):
				out.append_array(grid[c])
	out.sort()
	return out


## The least effort from a spot's hooks over an effort map (INF if none reaches).
static func over(dist: PackedFloat64Array, hks: Array, max_grade := -1.0) -> float:
	var e := INF
	for hk in hks:
		if takes(hk, max_grade) and int(hk[0]) >= 0 and int(hk[0]) < dist.size():
			e = minf(e, float(hk[1]) + dist[int(hk[0])])
	return e


## Least effort from every lane point to the nearest of the given services (INF = none can be
## reached). Works outward from all of them at once.
## C2: with max_grade >= 0, links steeper than that (metres up per metre along) are left out:
## the map a cart can use (stepped lanes are closed to it).
func effort_map(kinds: Array, services: Array, max_grade := -1.0) -> PackedFloat64Array:
	var from := []                                           # [point, effort] of every way on to the lanes
	var key := [max_grade]
	for s in services:
		if not kinds.has(s.kind):
			continue
		key.append(s.at)
		key.append(float(s.get("y", 0.0)))
		from.append_array(own_hooks(hooks(s.at, float(s.get("y", 0.0))), s.at))   # R3: on to every network in reach
	var kept: Dictionary = _kept.maps
	_kept.asked_m[key] = true
	if graph_keep and kept.has(key):
		return kept[key]
	var dist: PackedFloat64Array = spread(from, max_grade)[0]
	if kept.size() > 600:
		kept.clear()
	kept[key] = dist
	return dist


## v1.278: the points with exactly two different neighbours: who they are, the effort and the slope to each (-1: not such a point).
func _plain_stretches() -> void:
	if _kept.has("two"):
		return
	var n := _p.size()
	var a := PackedInt32Array()
	var b := PackedInt32Array()
	var ea := PackedFloat32Array()
	var eb := PackedFloat32Array()
	var sa := PackedFloat32Array()
	var sb := PackedFloat32Array()
	for l in [a, b, ea, eb, sa, sb]:
		l.resize(n)
	a.fill(-1)
	b.fill(-1)
	for i in n:
		var N: Array = _nb[i]
		if N[0].size() == 2 and N[0][0] != N[0][1] and N[0][0] != i and N[0][1] != i:
			a[i] = N[0][0]
			b[i] = N[0][1]
			ea[i] = N[1][0]
			eb[i] = N[1][1]
			sa[i] = N[2][0]
			sb[i] = N[2][1]
	var nfrom := PackedInt32Array()                            # and everybody's neighbours in four flat lists
	var nto := PackedInt32Array()
	var neff := PackedFloat32Array()
	var nslope := PackedFloat32Array()
	for i in n:
		nfrom.append(nto.size())
		nto.append_array(_nb[i][0])
		neff.append_array(_nb[i][1])
		nslope.append_array(_nb[i][2])
	nfrom.append(nto.size())
	_kept["two"] = [a, b, ea, eb, sa, sb, nfrom, nto, neff, nslope]


## v1.274: the least effort from some lane points ([[point, effort], ...]) to every point, and the point each was reached
## from: [PackedFloat64Array, PackedInt32Array]. The heap is two packed lists, written out here: no calls, no small lists.
func spread(from: Array, max_grade := -1.0) -> Array:
	_plain_stretches()
	var nfrom: PackedInt32Array = _kept.two[6]
	var nto: PackedInt32Array = _kept.two[7]
	var neff: PackedFloat32Array = _kept.two[8]
	var nslope: PackedFloat32Array = _kept.two[9]
	var two_a: PackedInt32Array = _kept.two[0]
	var two_b: PackedInt32Array = _kept.two[1]
	var two_ea: PackedFloat32Array = _kept.two[2]
	var two_eb: PackedFloat32Array = _kept.two[3]
	var two_sa: PackedFloat32Array = _kept.two[4]
	var two_sb: PackedFloat32Array = _kept.two[5]
	var dist := PackedFloat64Array()                      # 64-bit: a 32-bit copy can round below the number just pushed
	dist.resize(_p.size())
	dist.fill(INF)
	var prev := PackedInt32Array()
	prev.resize(_p.size())
	prev.fill(-1)
	var he := PackedFloat64Array()                           # the heap: effort, smallest first ...
	var hp := PackedInt32Array()                             # ... and point
	for a in from:
		if a[0] >= 0 and a[1] < dist[a[0]] and takes(a, max_grade):
			dist[a[0]] = a[1]
			he.append(a[1])
			hp.append(a[0])
			var q := he.size() - 1
			while q > 0:
				var up := (q - 1) >> 1
				if he[up] <= he[q]:
					break
				var te := he[up]
				he[up] = he[q]
				he[q] = te
				var tp := hp[up]
				hp[up] = hp[q]
				hp[q] = tp
				q = up
	var n := he.size()                                       # how much of the two lists is in use
	while n > 0:
		var top := he[0]
		var i := hp[0]
		n -= 1
		if n > 0:
			var le := he[n]
			var lp := hp[n]
			var m := 0
			while true:
				var c := m * 2 + 1
				if c >= n:
					break
				if c + 1 < n and he[c + 1] < he[c]:
					c += 1
				if he[c] >= le:
					break
				he[m] = he[c]
				hp[m] = hp[c]
				m = c
			he[m] = le
			hp[m] = lp
		if top > dist[i]:
			continue
		for k in range(nfrom[i], nfrom[i + 1]):
			var to := nto[k]
			var d := top + neff[k]
			if d < dist[to]:
				if max_grade >= 0.0 and nslope[k] > max_grade + 0.0001:
					continue                                       # steps: no cart
				dist[to] = d
				prev[to] = i
				# v1.278: along a plain stretch of lane there is one way on: walk it to its end at once, not point by point
				# through the heap (the same least efforts: a better way found later writes over it)
				var was := i
				var on_now := true
				while two_a[to] >= 0:
					var nx := two_a[to]
					var nd: float
					if nx != was:
						nd = d + two_ea[to]
						if max_grade >= 0.0 and two_sa[to] > max_grade + 0.0001:
							on_now = false
							break
					else:
						nx = two_b[to]
						nd = d + two_eb[to]
						if max_grade >= 0.0 and two_sb[to] > max_grade + 0.0001:
							on_now = false
							break
					if nd >= dist[nx]:
						on_now = false
						break
					dist[nx] = nd
					prev[nx] = to
					was = to
					to = nx
					d = nd
				if not on_now:
					continue
				if n < he.size():
					he[n] = d
					hp[n] = to
				else:
					he.append(d)
					hp.append(to)
				var q := n
				n += 1
				while q > 0:
					var up := (q - 1) >> 1
					if he[up] <= d:
						break
					he[q] = he[up]
					hp[q] = hp[up]
					q = up
				he[q] = d
				hp[q] = to
	return [dist, prev]


## v1.274: spread() from one spot's door, kept: every way from the same door reads the same one.
func tree_from(at: Vector2, y: float, max_grade := -1.0) -> Array:
	var key := [at, y, max_grade]
	var kept: Dictionary = _kept.trees
	_kept.asked_t[key] = true
	if graph_keep and kept.has(key):
		return kept[key]
	var t := spread(hooks(at, y), max_grade)
	if kept.size() > 400:
		kept.clear()
	kept[key] = t
	return t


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
func house_efforts(town: Dictionary, only: Array = []) -> Dictionary:
	ready()
	set_lanes(town.get("lanes", []), piazzas_in(town), int(town.get("walk_key", 0)))
	var at := {}
	for h in town.get("houses", []):
		at[h.id] = hooks(h.at, float(h.get("y", 0.0)))
	var out := {}
	for need in cfg.needs:
		if need == "about" or (not only.is_empty() and not only.has(need)):   # W1: `only` = just these needs (the water line asks for water alone)
			continue
		var per := {}
		if need == "water":
			water_from = {}
			cistern_fed = {}
		var towns := {}                                          # T2: towns are not linked; no "town" on the houses = one town
		for h in town.get("houses", []):
			towns[int(h.get("town", -1))] = true
		for tn in towns:
			var mine: Array = town.get("services", [])
			if towns.size() > 1 or tn != -1:                       # F1: a house with a town is served by that town's buildings only
				mine = mine.filter(func(s): return int(s.get("town", -1)) == tn)
			if cfg.needs[need].has("maker"):                         # O16: fetched at the door of a house with this function
				mine = (town.get("houses", []) as Array).filter(func(m): return str(m.get("function", "home")) == str(cfg.needs[need].maker) and int(m.get("town", -1)) == tn).map(
					func(m): return {"kind": "door", "at": m.at, "y": float(m.get("y", 0.0))})
			var dist := effort_map(cfg.needs[need].from, mine)
			var edge := float(cfg.effort.get("piazza_edge", -1.0))
			for h in town.get("houses", []):
				if int(h.get("town", -1)) != tn:
					continue
				per[h.id] = over(dist, at[h.id])
				if edge >= 0.0 and _grounds.is_empty():             # issue 20: a door at a piazza's edge walks straight across to its well
					for s in mine:
						var er := float(s.get("edge_r", 0.0))
						if s.has("rim"):                                # follow-on B: a piazza shaped by the ground, its edge in 48 directions
							var rims: PackedFloat32Array = s.rim
							er = rims[int(round(fposmod(((h.at as Vector2) - (s.at as Vector2)).angle(), TAU) / TAU * rims.size())) % rims.size()]
						if s.has("edge_r") and (cfg.needs[need].from as Array).has(s.kind) and (h.at as Vector2).distance_to(s.at) <= er + edge:
							per[h.id] = minf(per[h.id], effort(h.at, float(h.get("y", 0.0)), s.at, float(s.get("y", 0.0))))
			if need == "water":
				_cisterns(town, tn, mine, per, at)
		out[need] = per
	return out


## W2: where each house's water comes from, as the last house_efforts() found it:
## {house id: {"by": "well" / "cistern" / "full" (a cistern is in reach but has no room), "at": the
## cistern, "effort": the walk to it}}. cistern_fed: {str(cistern's spot): [ids of the houses on it]}.
var water_from := {}
var cistern_fed := {}


## W2: the houses of one town that no well reaches draw from the town's cisterns, the nearest by
## walking effort first, each cistern feeding at most Cisterns.serves() of them. A house a cistern
## feeds gets the walk to that cistern as its water effort (so it counts as in reach).
func _cisterns(town: Dictionary, tn: int, mine: Array, per: Dictionary, at: Dictionary) -> void:
	var reach := float(cfg.needs.water.reach)
	var far := []
	for h in town.get("houses", []):
		if int(h.get("town", -1)) != tn:
			continue
		if float(per[h.id]) <= reach:
			water_from[h.id] = {"by": "well"}
		else:
			far.append(h)
	if far.is_empty() or not Cisterns.on():
		return
	var cs := mine.filter(func(s): return str(s.get("kind", "")) == Cisterns.KIND)
	if cs.is_empty():
		return
	var asks := []
	for h in far:
		asks.append({"id": str(h.id), "e": [], "rank": 2 if bool(h.get("free", false)) else (1 if bool(h.get("spot", false)) else 0)})
	for c in cs:
		var dist := effort_map([Cisterns.KIND], [c])
		for k in far.size():
			if not c.has("own_plot"):
				asks[k].e.append(over(dist, at[far[k].id]))
			else:                                                     # YARD1: the cistern on a cottage's own plot is for that cottage, a few steps from its door
				asks[k].e.append(effort(far[k].at, float(far[k].get("y", 0.0)), c.at, float(c.get("y", 0.0))) if str(far[k].id) == str(c.own_plot.get("home", "")) else INF)
	var got := Cisterns.share(asks, cs.size())
	for k in far.size():
		var h: Dictionary = far[k]
		var id := str(h.id)
		if got.from.has(id):
			var ci := int(got.from[id])
			per[h.id] = float(asks[k].e[ci])
			water_from[h.id] = {"by": Cisterns.KIND, "at": cs[ci].at, "effort": float(asks[k].e[ci])}
			if int(asks[k].rank) == 0:
				var key := str(cs[ci].at)
				if not cistern_fed.has(key):
					cistern_fed[key] = []
				cistern_fed[key].append(h.id)
		elif got.full.has(id):
			water_from[h.id] = {"by": "full", "at": cs[int(got.full[id])].at}


## Every family in the town as it stands: its level, each need, wealth and band. Changes nothing.
## Each: {"house", "floor", "level", "needs": {need: {"met", "effort", "reach"}}, "met", "of",
## "wealth", "band"}.
func evaluate(town: Dictionary) -> Array:
	var eff := house_efforts(town)
	var supply: Dictionary = town.get("supply", {})
	var asked := {}                                            # level -> its needs in this game (HEATHEN1)
	var out := []
	for h in town.get("houses", []):
		var hl := house_level_of(str(h.id))
		for f in int(h.get("home_floors", 1)):
			var key := "%s/%d" % [h.id, f]
			var level: int = rung(hl, f)                         # overnight 1: the family's rung
			levels[key] = level
			if not asked.has(level):
				asked[level] = asks(level)
			var needs := {}
			var lacks := []                                    # O16: needs that count apart (households.json needs.<need>.apart): no poorer without, but the house stays at its level
			var of := 0
			var met := 0
			for need in asked[level]:
				var e: float = eff[need][h.id]
				var reach := float(cfg.needs[need].reach)
				var yes := e <= reach
				if cfg.needs[need].has("town_level") and town.has("town_levels"):   # H1: a piazza with a fountain = the town's well has grown into one
					yes = yes and int(town.town_levels.get(int(h.get("town", 0)), 1)) >= int(cfg.needs[need].town_level)
				var entry := {"met": yes, "effort": e, "reach": reach}
				if need == "water" and water_from.has(h.id):          # W2: well, cistern, or a full cistern
					entry["by"] = str(water_from[h.id].by)
				if supply.has(need):                             # goods: only those actually supplied (v1.59)
					yes = supply[need].has(key)
					entry.met = yes
					entry["from"] = str(supply[need].get(key, ""))
				needs[need] = entry
				if bool(cfg.needs[need].get("apart", false)):
					if not yes:
						lacks.append(need)
					continue
				of += 1
				if yes:
					met += 1
			var wealth := float(met) / maxf(1.0, float(of))
			out.append({"house": h.id, "floor": f, "level": level, "needs": needs, "met": met, "of": of,
				"wealth": wealth, "band": band_of(wealth)})
			if not lacks.is_empty():
				out[-1]["lacks"] = lacks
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
	if str(entry.get("by", "")) == "full":                     # W2: a cistern is in reach, but it feeds its 8 already
		return Cisterns.say("full")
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
static func place_check(kind: String, at: Vector2, springs: Array, services: Array) -> Dictionary:
	ready()
	if not cfg.services.has(kind):
		return {"ok": false, "at": at, "why": "There is no such thing to place."}
	var S: Dictionary = cfg.services[kind]
	if S.needs_spring:
		var best := -1
		var bd := float(cfg.springs.snap)
		var free := GameStart.anywhere()                         # START1: wells anywhere: near a free spring it still goes to the spring, else it stands where the click was
		if free:
			at = at.snapped(Vector2.ONE * float(GameStart.cfg.wells_any.grid))
		for i in springs.size():
			if free and services.any(func(s): return (s.at as Vector2).distance_to(springs[i]) < 0.5):
				continue
			var d := at.distance_to(springs[i])
			if d <= bd:
				bd = d
				best = i
		if best < 0 and free:
			for s in services:
				if (Towns.is_well(str(s.kind)) or Towns.is_second(str(s.kind))) and (s.at as Vector2).distance_to(at) < float(GameStart.cfg.wells_any.apart):
					return {"ok": false, "at": at, "why": str(GameStart.cfg.wells_any.near)}
		elif best < 0:
			return {"ok": false, "at": at, "why": "A %s needs a spring: click on or near one of the blue rings." % S.name}
		if best >= 0:
			at = springs[best]
		for s in services:
			if (s.at as Vector2).distance_to(at) < 0.5:
				return {"ok": false, "at": at, "why": "That spring is already in use."}
	for s in services:
		if Towns.is_piazzetta(str(s.kind)) and Trades.sells(kind):   # B2: a stall stands on a piazzetta
			continue
		if str(s.kind) != "quay" and (s.at as Vector2).distance_to(at) < float(cfg.services.gap):   # (Q3: a quay is ground to stand on)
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


## W2, COT2: is this house held at this level by its water: on rainwater alone, or a cottage (Cottages.capped: for good)?
func water_capped(id: String, level: int) -> bool:
	return Cottages.capped(id, level) or Cisterns.capped(str(water_from.get(id, {}).get("by", "")), level)


## F2 (v1.212): a house of a trade with its own top level (trades.json fleet.level_most: a fishing house
## stops at 4) is held there, whatever its needs.
static func trade_capped(function: String, level: int) -> bool:
	var m := Trades.level_most(function)
	return m > 0 and level >= m


## One turn: a house whose families all have every need of their rung met moves up a level (if there is one), then
## everyone is looked at again at their new level. Nobody moves down. Returns the families as evaluate() does.
## G7: `pay_upgrade` (optional): (the house's top family, next level) -> bool. The game sets it to take the
## level's materials from the town's stock; if it says no, the house stays as it is for now.
func step(town: Dictionary) -> Array:
	var fn_of := {}                                          # F2: a fishing house stops at its trade's own top level
	for h in town.get("houses", []):
		fn_of[h.id] = str(h.get("function", "home"))
	var first := evaluate(town)                              # F1: worked out once; again only if somebody moved up
	var moved := false
	# overnight 1: the house moves up when every rung is met, and pays once
	var by_house := {}
	for fam in first:
		if not by_house.has(fam.house):
			by_house[fam.house] = []
		by_house[fam.house].append(fam)
	for id in by_house:
		var fams: Array = by_house[id]
		var hl := house_level_of(str(id))
		if water_capped(str(id), hl):                          # W2: rainwater only, or COT2 a cottage: no higher
			continue
		if trade_capped(str(fn_of.get(id, "home")), hl):       # F2
			continue
		if hl >= top_level() or not fams.all(func(f): return float(f.wealth) >= float(cfg.move_up_at) - 0.00001 and not f.has("lacks")):
			continue
		var top: Dictionary = fams[0]
		for f in fams:
			if int(f.floor) < int(top.floor):
				top = f
		top["house_families"] = fams.size()
		if pay_upgrade.is_valid() and not bool(pay_upgrade.call(top, hl + 1)):
			continue
		house_levels[id] = hl + 1
		moved = true
	return evaluate(town) if moved else first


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


## HEATHEN1: the needs a family at this level has in this game: those of households.json, without Faith's in a game begun as HEATHENS!
static func asks(level: int) -> Array:
	ready()
	var all: Array = cfg.levels[str(level)].needs
	return all.filter(func(n): return not drops(str(n))) if GameStart.heathens() else all


## Is this a need nobody has in this game?
static func drops(need: String) -> bool:
	ready()
	return GameStart.heathens() and (cfg.heathens.needs as Array).has(need)


## Is this building there for its looks only in this game (a shrine, a chapel, a church among heathens)?
static func for_looks(kind: String) -> bool:
	ready()
	return GameStart.heathens() and (cfg.heathens.needs as Array).any(func(n): return (cfg.needs[n].from as Array).has(kind))


## What a building is for, in words.
static func serves(kind: String) -> String:
	ready()
	return str(cfg.heathens.serves) if for_looks(kind) else str(cfg.services[kind].get("serves", ""))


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


## FOOD1: who ate a delicacy at one of its last sunrises. logs: {family: [the foods it ate, the last one at the end]} (live_fish.gd ate_log).
static func delicacy_of(logs: Dictionary) -> Dictionary:
	ready()
	var out := {}
	for f in logs:
		for g in cfg.needs.delicacy.goods:
			if (logs[f] as Array).has(g):
				out[f] = str(g).replace("_", " ")
	return out


## How many floors of a house may hold families, by the level its families have reached.
static func family_floors(level: int) -> int:
	ready()
	return int(cfg.levels[str(level)].family_floors)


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
