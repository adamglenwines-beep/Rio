class_name SeaTraffic
extends RefCounted
## E3: boats that keep out of each other's way. Rules only: nothing here draws, and nothing here changes what a boat carries, catches or
## when its goods count. It is given every boat's day as plain facts and lays out, before they sail, which side of its course each boat
## keeps to and when a route boat casts off. The same boats and the same courses always give the same answer: nothing is left to chance.
##
## A boat (a Dictionary):
##   key, ln, bm      its name, length and beam
##   home, home_yaw   where it lies at the start of the day, and how; far, far_yaw: the same at the other end
##   rest             where it lies at home if that is not where it floats (drawn up on the beach or its ramp)
##   slide            how long it takes down to the water and back up, as parts of the day
##   way              its course from home to far; lead, lead_far: the first and last metres of it are left as they are (it backs off its berth)
##   out, back        the parts of the day it sails, [from, to]; past 1 it goes on into the morning; back may be empty
##   span_out, _back  [0, 1], or the part of that leg's time that falls into today (a founding trip may go on over the night)
##   lie_yaw          how it lies at the other end, if that is not the way it comes in (the trading ship)
##   trims            late means: it casts off that much later but is at sea as early as ever, and is home that much sooner (fishing boats:
##                    the rules count their catch by those hours)
##   turns            metres over which it swings its bow round a bend (1 = at once, a rowing boat; otherwise 4)
##   wander           metres it drifts about while it lies at the other end: that much more room is kept there
##   turn             the part of the day it takes to swing round at the other end before it comes home (0 or missing: it is not looked at)
##   waits            the part of the day it lies ready at home before it sails out (a boat that is not there before that)
##   gather           how much of each leg it gathers way, and again slows down (FishTrips.gone); 0 = as the others
##   sails_out, _back SAIL1: a boat with a sail: how its way ends at home and at far on that leg, as SailPace.ends wants it
##   way_back         its course home, when that is another one (LH1: it ends at a place off the harbour); after: {"at", "yaw", "to"}: from its last leg on it lies there, until that part of the day (or the night long)
##   same             the name of the boat it is itself: two entries for one boat never meet (LH1: the one that comes in from there at first light)
##   lates_out, _back, sides_out, _back   instead of `lates` and `sides`, for one leg
##   sides, lates     what it may try, in this order; seen: false = it is only there while it sails or lies at far (the trading ship)
## A boat that never moves has no way. One that is on its way home since yesterday has only `back`, and one that will be home tomorrow only `out`.

static var cfg := {}

const BLOCK := 8
const ENOUGH := 0.24                    # looks two boats may come close without counting as a meeting

var boats: Array = []
var free := Callable()                 # (Vector2) -> may a boat be here?
var chosen := {}                       # key -> {"out": [side, late], "back": [side, late]}
var ways := {}                         # "key|side" -> the course that far to the right of its middle
var met := {}                          # whom the way last tried meets, and for how many looks
var looks := 0                         # how many ways were tried (for the test)
var _legs := {}                        # legs worked out already
var _tracks: Array = []
var _n := 0
var _day_s := 210.0
var _jobs: Array = []                  # [boat's number, leg], in order
var _job := 0
var _try := -1
var _tries := []                       # [side, late] in the order they are tried
var _middles := {}
var _best := []
var _rounds := 0
var _all: Array = []
var _counting := false
var _finished := false
var _lay := []                         # LD1: boats whose day is still to be written down (take)
var _laid := 0                          # BOAT1: how many legs of the last of them are
var _least := INF                      # the fewest meetings of any round, and what was chosen in it
var _kept := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/sea_traffic.json"))


static func on() -> bool:
	ready()
	return bool(cfg.on)


func _init(list: Array, may := Callable(), day_seconds := 210.0) -> void:
	_day_s = day_seconds
	ready()
	boats = list
	free = may
	_n = int(ceil(day_seconds / float(cfg.look)))
	for i in boats.size():
		_tracks.append(null)                                   # (nowhere yet)
		if (boats[i].get("way", PackedVector2Array()) as PackedVector2Array).size() >= 2:
			for leg in ["out", "back"]:
				if (boats[i].get(leg, []) as Array).size() == 2:
					_jobs.append([i, leg])
		else:
			_tracks[i] = _track(boats[i], {})
	_all = _jobs.duplicate()


## LD1: these boats have had their ways before, on a day just like this (the save, or an earlier day): was[key][leg] = [side, late, met]. Nobody looks again; only where each boat
## is through the day is written down, for one that is sent off later (place). apart (BOAT1): a boat nobody knows anything of takes a side that no boat before it takes on the same water at the same
## time (_first_side); otherwise the first it may try.
func take(was: Dictionary, apart := false) -> void:
	for e in _all:
		var b: Dictionary = boats[e[0]]
		var c: Array = (was.get(b.key, {}) as Dictionary).get(e[1], [])
		if c.is_empty():
			c = [_first_side(e[0], e[1]) if apart else _sides(b, e[1])[0], (b.get("lates_" + str(e[1]), b.get("lates", [0.0])) as Array)[0], 0.0]
		(chosen.get_or_add(b.key, {}) as Dictionary)[e[1]] = [float(c[0]), float(c[1]), float(c[2]), {}]
		if not _lay.has(e[0]):
			_lay.append(e[0])
	_finished = true
	_jobs = []
	_job = 0


## BOAT1: a side for boat i on this leg without any sums: three trading boats on one course would else sail in one another until their real ways are known. Only for those that keep to the right anyway
## (routes, outposts, ships), and only against those before it in the list.
func _first_side(i: int, leg: String) -> float:
	var b: Dictionary = boats[i]
	var sides := _sides(b, leg)
	if float(sides[0]) == 0.0:
		return 0.0
	var course := base(b, leg)                                  # (LH1: its way home may be another one)
	var cum := lengths(course)
	var taken := []
	for k in i:
		var o: Dictionary = boats[k]
		var c: Array = (chosen.get(o.key, {}) as Dictionary).get(leg, [])
		if c.is_empty() or float(b[leg][0]) >= float(o[leg][1]) or float(o[leg][0]) >= float(b[leg][1]):
			continue
		for at in [0.25, 0.5, 0.75]:
			var p := spot(course, cum, cum[-1] * at)
			var w: PackedVector2Array = base(o, leg)
			if range(w.size() - 1).any(func(q: int) -> bool: return Geometry2D.get_closest_point_to_segment(p, w[q], w[q + 1]).distance_squared_to(p) < 16.0):
				taken.append(float(c[0]))
				break
	for s in sides:
		if not taken.has(float(s)):
			return float(s)
	return float(sides[0])


## The same, to keep: without whom each met.
func answer() -> Dictionary:
	var out := {}
	for k in chosen:
		out[k] = {}
		for leg in chosen[k]:
			out[k][leg] = (chosen[k][leg] as Array).slice(0, 3)
	return out


## Work for so many milliseconds. True when every boat has its ways.
func work(ms: float) -> bool:
	var t0 := Time.get_ticks_usec()
	while not _lay.is_empty():
		var i: int = _lay[-1]
		var b: Dictionary = boats[i]
		var c: Dictionary = chosen[b.key]
		if _laid < 2:                                             # BOAT1: a leg at a time (_track finds them there)
			var leg: String = ["out", "back"][_laid]
			_laid += 1
			if c.has(leg):
				_leg(b, leg, way_of(b, float(c[leg][0]) * (1.0 if leg == "out" else -1.0), leg), float(c[leg][1]))
		else:
			_tracks[i] = _track(b, c)
			_lay.pop_back()
			_laid = 0
		if Time.get_ticks_usec() - t0 > ms * 1000.0:
			return _lay.is_empty() and _finished
	while true:
		if _job >= _jobs.size():
			if not _next_round():
				return true
		if not _one(ms < 1000.0 and bool(cfg.get("aside", true))):
			return false
		if Time.get_ticks_usec() - t0 > ms * 1000.0:
			return _job >= _jobs.size() and not _next_round()
	return true


## After every round the whole town is counted, and the best round so far is kept. Then the boats that still meet somebody look again:
## first all of them are lifted off the water and choose anew the other way round (two that block each other need that), the next time one
## by one with all the others in place.
func _next_round() -> bool:
	if _jobs.is_empty() or _finished:
		return false
	if not _counting:                                          # count
		_counting = true
		_jobs = _all.duplicate()
		_job = 0
		return true
	_counting = false
	var sum := 0.0
	var left := []
	for e in _all:
		var c := float(chosen[boats[e[0]].key][e[1]][2])
		sum += c
		if c > ENOUGH and _may_choose(boats[e[0]], e[1]):         # (N34: a boat under way keeps its way: whoever meets it gives way)
			left.append(e)
	if sum < _least - 0.01:
		_least = sum
		_kept = chosen.duplicate(true)
	if left.is_empty() or _rounds >= int(cfg.again):
		chosen = _kept
		_finished = true
		return false
	_rounds += 1
	if _rounds % 2 == 1:
		left.reverse()
		for e in left:
			_tracks[e[0]] = null
	_jobs = left
	_job = 0
	_try = -1
	return true


static func _may_choose(b: Dictionary, leg: String) -> bool:
	return _sides(b, leg).size() * (b.get("lates_" + leg, b.get("lates", [0.0])) as Array).size() > 1


static func _sides(b: Dictionary, leg: String) -> Array:
	return b.get("sides_" + leg, b.get("sides", [0.0]))


## N34: one more boat, when every other has its ways already (it is just sent off): the best way for each of its legs, and it is one of them from then
## on. may_be = what its day may be, the best first: [[today, tomorrow if it is still at sea then, else {}], ...]; the first with a clear way out is taken
## (the others' day tomorrow is taken to be like today's). Returns {"which": number in may_be, "out": side, "back": side}, whichever leg it has.
func place(may_be: Array) -> Dictionary:
	var i := boats.size()
	boats.append(may_be[0][0])
	_tracks.append(null)
	var c := {}
	var which := 0
	var best := []
	for w in may_be.size():
		var got := _side_for(i, may_be[w][0], may_be[w][1], "out", {})
		if not got.is_empty() and (best.is_empty() or float(got[1]) < float(best[1]) - 0.01):
			best = got
			which = w
		if best.is_empty() or float(best[1]) <= ENOUGH:
			break
	if not best.is_empty():
		c["out"] = [best[0], 0.0, best[1], {}]
	var b: Dictionary = may_be[which][0]
	best = _side_for(i, b, may_be[which][1], "back", c)
	if not best.is_empty():
		c["back"] = [best[0], 0.0, best[1], {}]
	boats[i] = b
	chosen[b.key] = c
	_tracks[i] = _track(b, c)
	var out := {"which": which}
	for leg in c:
		out[leg] = c[leg][0]
	return out


## The side on which boat i would meet the fewest on this leg, today and tomorrow: [side, for how many looks], or [] if it has no such leg.
func _side_for(i: int, b: Dictionary, next: Dictionary, leg: String, c: Dictionary) -> Array:
	var days := [b, next].filter(func(d): return (d.get(leg, []) as Array).size() == 2)
	var best := []
	for side in (_sides(b if b.has(leg) else next, leg) if not days.is_empty() else []):
		var c2 := c.duplicate()
		c2[leg] = [float(side), 0.0]
		var n := 0.0
		for d in days:
			boats[i] = d
			n += _meets(i, leg, _track(d, c2), INF if best.is_empty() else float(best[1]))
		if best.is_empty() or n < float(best[1]) - 0.01:
			best = [float(side), n]
		if n <= ENOUGH:
			break
	return best


var _ask := {}                          # FPS2: the question that is out: whom does this boat meet on this way? {"i", "leg", "side", "late", "task": its number, "out": [for how many looks, whom]}

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and int(_ask.get("task", -1)) >= 0:
		WorkerThreadPool.wait_for_task_completion(_ask.task)


## Try one way of one boat's leg. FPS2: aside: whom it meets is counted on a second thread meanwhile (plain sums over what is written down already: nothing in the game is asked);
## false = it is not known yet: ask again in the next picture. The questions, their order and the answers are the same either way.
func _one(aside := false) -> bool:
	if _ask.is_empty():
		_begin_one(aside)
	var id := int(_ask.task)
	if id >= 0:
		if aside and not WorkerThreadPool.is_task_completed(id):
			return false
		WorkerThreadPool.wait_for_task_completion(id)
	var i: int = _ask.i
	var leg: String = _ask.leg
	var c: float = _ask.out[0]
	var met_: Dictionary = _ask.out[1]
	var side: float = _ask.side
	var late: float = _ask.late
	var asked: bool = _ask.asked
	_ask = {}
	var b: Dictionary = boats[i]
	if asked:
		met = met_
	if _counting:
		chosen[b.key][leg] = [chosen[b.key][leg][0], chosen[b.key][leg][1], c, met]
		_job += 1
		return true
	if asked and (_best.is_empty() or c < float(_best[2]) - 0.01):
		_best = [side, late, c, met]
	if c > ENOUGH and _try < _tries.size():
		return true
	if not chosen.has(b.key):
		chosen[b.key] = {}
	chosen[b.key][leg] = _best
	_tracks[i] = _track(b, chosen[b.key])
	_job += 1
	_try = -1
	return true


func _begin_one(aside: bool) -> void:
	var i: int = _jobs[_job][0]
	var leg: String = _jobs[_job][1]
	var b: Dictionary = boats[i]
	if _counting:
		_send(i, leg, _tracks[i], INF, 0.0, 0.0, aside)
		return
	if _try < 0:
		_best = []
		_try = 0
		_tries = []
		_middles = {}
		var ls: Array = b.get("lates_" + leg, b.get("lates", [0.0]))
		for k in ls.size():                                      # every side at its usual hour, then its first two at the others
			for x in _sides(b, leg).slice(0, 99 if k == 0 else 2):
				_tries.append([float(x), float(ls[k])])
	var side: float = _tries[_try][0]
	var late: float = _tries[_try][1]
	_try += 1
	looks += 1
	var way := way_of(b, side, leg)
	var middle := _tries.size() > 1 and way == base(b, leg)          # (no water to that side is the same as the middle: looked at once for each hour)
	if middle and _middles.has(late):
		_ask = {"i": i, "leg": leg, "side": side, "late": late, "asked": false, "task": -1, "out": [INF, {}]}
		return
	if middle:
		_middles[late] = true
		side = 0.0
	var c2: Dictionary = (chosen.get(b.key, {}) as Dictionary).duplicate()
	c2[leg] = [side, late]
	_send(i, leg, _track(b, c2), INF if _best.is_empty() else float(_best[2]), side, late, aside)


func _send(i: int, leg: String, mine: Dictionary, most: float, side: float, late: float, aside: bool) -> void:
	_ask = {"i": i, "leg": leg, "side": side, "late": late, "asked": true, "task": -1, "out": [0.0, {}]}
	var ask := _meets_all.bind(boats, _tracks, i, _half(boats[i], leg), mine, most, _n, float(cfg.room), _ask.out)
	if aside:
		_ask.task = WorkerThreadPool.add_task(ask, false, "boats that meet")
	else:
		ask.call()


## The course `side` metres to the right of a boat's own, as it goes out (coming home its right is the other side: ask with a minus).
func way_of(b: Dictionary, side: float, leg := "out") -> PackedVector2Array:
	if absf(side) < 0.1:
		return base(b, leg)
	var k := way_key(b.key, side, leg == "back" and b.has("way_back"))
	if not ways.has(k):
		ways[k] = beside(base(b, leg), side, 0.0 if leg == "back" and b.has("way_back") else float(b.get("lead", 0.0)), float(b.get("lead_far", 0.0)), free)
	return ways[k]


## The course of this leg before anybody kept to a side of it.
static func base(b: Dictionary, leg: String) -> PackedVector2Array:
	return b.way_back if leg == "back" and b.has("way_back") else b.way


static func way_key(key: String, side: float, another: bool) -> String:
	return "%s%s|%.1f" % [key, "|back" if another else "", side]


## A course `side` metres to the right of this one. It leaves the middle and comes back to it gently, keeps to the middle for its
## first `lead` and last `lead_far` metres, and wherever there is no water for a boat to the side. No way to the side: the same course.
static func beside(way: PackedVector2Array, side: float, lead := 0.0, lead_far := 0.0, may := Callable()) -> PackedVector2Array:
	ready()
	var cum := lengths(way)
	var total: float = cum[cum.size() - 1]
	var a := lead
	var z := total - lead_far
	if z - a < 20.0:
		return way
	var n := maxi(4, int(ceil((z - a) / float(cfg.step))))
	var gap := (z - a) / n
	var mid := PackedVector2Array()
	var nor := PackedVector2Array()
	var w := PackedFloat32Array()
	var sg := signf(side)
	for i in n + 1:
		var s := a + gap * i
		mid.append(spot(way, cum, s))
		var d := spot(way, cum, minf(s + absf(side), z)) - spot(way, cum, maxf(s - absf(side), a))
		nor.append(Vector2(-d.y, d.x).normalized() * sg)       # to the right of the way it goes (z grows towards the viewer)
		var x := absf(side)
		while x > 0.9 and may.is_valid() and not bool(may.call(mid[i] + nor[i] * x)):
			x *= 0.6
		w.append(x if x > 0.9 else 0.0)
	var most := 0.0
	for turn in 3:
		w[0] = 0.0
		w[n] = 0.0
		for i in range(1, n + 1):
			w[i] = minf(w[i], w[i - 1] + gap * float(cfg.slope))
		for i in range(n - 1, -1, -1):
			w[i] = minf(w[i], w[i + 1] + gap * float(cfg.slope))
		var bad := false
		most = 0.0
		for i in range(1, n):
			if w[i] > 0.0 and may.is_valid() and not bool(may.call(mid[i] + nor[i] * w[i])):
				w[i] = 0.0
				bad = true
			most = maxf(most, w[i])
		if not bad:
			break
	if most < 1.0:
		return way
	var out := PackedVector2Array()
	for i in way.size():
		if cum[i] < a - 0.01:
			out.append(way[i])
	var line := PackedVector2Array()
	for i in n + 1:
		line.append(mid[i] + nor[i] * w[i])
	# where it keeps to the middle the course's own corners are kept, so it cuts none of them
	var full := PackedVector2Array()
	var next := 0
	for i in n + 1:
		while next < way.size() and cum[next] < a + gap * i - 0.01:
			if cum[next] > a + 0.01 and i > 0 and w[i] < 0.01 and w[i - 1] < 0.01:
				full.append(way[next])
			next += 1
		full.append(line[i])
	out.append_array(_plain(full, 0.35))
	for i in way.size():
		if cum[i] > z + 0.01:
			out.append(way[i])
	return out


## Drop the points that lie on the line between their neighbours (within `off` metres).
static func _plain(p: PackedVector2Array, off: float) -> PackedVector2Array:
	if p.size() < 3:
		return p
	var keep := PackedByteArray()
	keep.resize(p.size())
	keep[0] = 1
	keep[p.size() - 1] = 1
	var todo := [[0, p.size() - 1]]
	while not todo.is_empty():
		var e: Array = todo.pop_back()
		var far := off
		var at := -1
		for i in range(e[0] + 1, e[1]):
			var d := Geometry2D.get_closest_point_to_segment(p[i], p[e[0]], p[e[1]]).distance_to(p[i])
			if d > far:
				far = d
				at = i
		if at > 0:
			keep[at] = 1
			todo.append([e[0], at])
			todo.append([at, e[1]])
	var out := PackedVector2Array()
	for i in p.size():
		if keep[i] == 1:
			out.append(p[i])
	return out


static func lengths(way: PackedVector2Array) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	for i in way.size() - 1:
		out.append(out[i] + way[i].distance_to(way[i + 1]))
	return out


static func spot(way: PackedVector2Array, cum: PackedFloat32Array, s: float) -> Vector2:
	var i := clampi(cum.bsearch(s) - 1, 0, way.size() - 2)
	var seg := cum[i + 1] - cum[i]
	return way[i].lerp(way[i + 1], clampf((s - cum[i]) / maxf(0.001, seg), 0.0, 1.0))


## A boat's leg, look by look: [the number of its first look, where it is, half its length as a line along its hull].
func _leg(b: Dictionary, leg: String, way: PackedVector2Array, late: float) -> Array:
	var key := "%s|%s|%.3f|%d" % [b.key, leg, late, hash([way, b[leg]])]
	if _legs.has(key):
		return _legs[key]
	var from := float(b[leg][0]) + (0.0 if leg == "back" and bool(b.get("trims", false)) else late)
	var to := float(b[leg][1]) + late
	if bool(b.get("trims", false)):                            # it waits before it leaves, or is home sooner: the other end of the leg stays
		to = float(b[leg][1]) - (late if leg == "back" else 0.0)
	var i0 := int(ceil(from * _n))
	var i1 := int(floor(to * _n))
	var cum := lengths(way)
	var total: float = cum[cum.size() - 1]
	var span: Array = b.get("span_" + leg, [0.0, 1.0])
	var ats := PackedVector2Array()
	var dirs := PackedVector2Array()
	var half := maxf(0.5, float(b.ln) * 0.5 - float(b.bm) * 0.5)
	var off: Dictionary = b.get("after", {}) if leg == "back" or not b.has("back") else {}   # LH1: this leg ends where it lies off
	var lead := float(b.get("lead", 0.0)) if off.is_empty() or leg == "out" else 0.0
	var lead_far := float(b.get("lead_far", 0.0))
	var gather := float(b.get("gather", 0.0))
	var whole := (to - from) * _day_s / maxf(0.001, float(span[1]) - float(span[0]))
	var boat := str(b.get("boat", "gozzo"))
	var plain := str(b.get("plain", ""))                       # (N35: the leg on which it comes in otherwise: up a beach or a ramp, or out to its fishing)
	var turn := float(b.get("turns", 4.0))     # (boats on a sea lane swing their bow round over 8 m: SeaLanes.along)
	var ends: Dictionary = b.bend.call(way, leg) if b.has("bend") and off.is_empty() else {}   # N35: the wide bend into its place
	var sails := b.has("sails_" + leg)                        # SAIL1
	var sail := SailPace.ends(way, b["sails_" + leg][0], b["sails_" + leg][1]) if sails else Vector2.ZERO
	if leg == "back":
		sail = SailPace.turned(sail)
	for i in range(i0, i1 + 1):
		var t := (float(i) / _n - from) / maxf(0.0001, to - from)
		var t2 := lerpf(float(span[0]), float(span[1]), t)
		var u := SailPace.behind(ends, t2, gather, whole, total, boat, sail) if sails else FishTrips.gone(t2, gather) if plain == leg or plain == "both" else ComesIn.behind(ends, t2, gather, whole, total, boat)   # N35, SAIL1
		if leg == "back":
			u = 1.0 - u
		var s := u * total
		var at := spot(way, cum, s)
		var d := spot(way, cum, minf(s + turn, total)) - spot(way, cum, maxf(s - turn, 0.0))
		var yaw := atan2(d.x, d.y) + (PI if leg == "back" else 0.0)
		var s0 := s if turn < 2.0 else at.distance_to(way[0])     # (measured as the drawing does: BoatRoutes.at, Mooring.heading)
		var s1 := total - s if turn < 2.0 else at.distance_to(way[-1])
		if not off.is_empty():                                   # (as LieOff.turned)
			yaw = lerp_angle(float(off.yaw), yaw, smoothstep(0.0, 11.0, at.distance_to(off.at)))
		if b.has("home_yaw") and s0 < lead + 9.0 and (off.is_empty() or leg == "out"):                # as it lies until it is clear of its berth, then it turns
			yaw = lerp_angle(float(b.home_yaw), yaw, smoothstep(lead, lead + 9.0, s0))
		if b.has("far_yaw") and s1 < lead_far + 9.0:
			yaw = lerp_angle(float(b.far_yaw), yaw, smoothstep(lead_far, lead_far + 9.0, s1))
		if not ends.is_empty() and (total - s if leg == "out" else s) < float(ends.long):
			var p := ComesIn.pose(ends, total - s if leg == "out" else s, yaw)
			at = p.at
			yaw = p.yaw
		ats.append(at)
		dirs.append(Vector2(sin(yaw), cos(yaw)) * half)
	_legs[key] = [i0, ats, dirs]
	return _legs[key]


## Where a boat is through the whole day, with the ways chosen for it so far.
func _track(b: Dictionary, c: Dictionary) -> Dictionary:
	var ats := PackedVector2Array()
	var dirs := PackedVector2Array()
	var there := PackedByteArray()
	ats.resize(_n)
	dirs.resize(_n)
	there.resize(_n)
	var half := maxf(0.5, float(b.ln) * 0.5 - float(b.bm) * 0.5)
	var hy := float(b.get("home_yaw", 0.0))
	var home := Vector2(sin(hy), cos(hy)) * half
	ats.fill(b.get("rest", b.home))
	dirs.fill(home)
	there.fill(1 if bool(b.get("seen", true)) else 0)
	var way: PackedVector2Array = b.get("way", PackedVector2Array())
	if way.size() >= 2:
		var o: Array = c.get("out", [0.0, 0.0])
		var k: Array = c.get("back", [0.0, 0.0])
		var legs := []
		var goes := (b.get("out", []) as Array).size() == 2
		if goes:
			legs.append(_leg(b, "out", way_of(b, float(o[0]), "out"), float(o[1])))
		if (b.get("back", []) as Array).size() == 2 and not goes:   # N34: it left yesterday: until it turns for home it is at the other end
			legs.append(_leg(b, "back", way_of(b, -float(k[0]), "back"), float(k[1])))
			for i in mini(int(legs[0][0]), _n):
				ats[i] = base(b, "back")[-1]
				there[i] = 1
				if b.has("far_yaw"):                                 # (LH1: as it lies off the harbour)
					dirs[i] = Vector2(sin(float(b.far_yaw)), cos(float(b.far_yaw))) * half
		elif goes and (b.get("back", []) as Array).size() == 2:
			legs.append(_leg(b, "back", way_of(b, -float(k[0]), "back"), float(k[1])))
			var fy := float(b.get("lie_yaw", b.get("far_yaw", atan2((way[-1] - way[-2]).x, (way[-1] - way[-2]).y))))
			var far := Vector2(sin(fy), cos(fy)) * half
			for i in range(int(legs[0][0]) + (legs[0][1] as PackedVector2Array).size(), int(legs[1][0])):   # it lies at the other end
				ats[i % _n] = way[-1]
				dirs[i % _n] = far
				there[i % _n] = 2 if b.has("wander") else 1
			if b.has("turn"):                                      # H1: at the end of its fishing it swings round for home
				var h1 := int(legs[1][0])
				var span := h1 - int(legs[0][0]) - (legs[0][1] as PackedVector2Array).size()
				var n := int(ceil(minf(float(b.turn) * _n, span * 0.4)))
				for i in range(h1 - n, h1):
					var a := fy + PI * smoothstep(0.0, 1.0, 1.0 - float(h1 - i) / maxf(1.0, n))
					dirs[posmod(i, _n)] = Vector2(sin(a), cos(a)) * half
		if b.has("slide"):                                       # going down the beach before it sails, and up it after
			var i0: int = legs[0][0]
			for i in range(i0 - int(ceil(float(b.slide[0]) * _n)), i0):
				ats[posmod(i, _n)] = b.home
			if legs.size() > 1:
				var i1: int = int(legs[1][0]) + (legs[1][1] as PackedVector2Array).size()
				for i in range(i1, i1 + int(ceil(float(b.slide[1]) * _n))):
					ats[posmod(i, _n)] = b.home
		if b.has("waits") and goes and not (legs[0][1] as PackedVector2Array).is_empty():
			for i in range(maxi(0, int(legs[0][0]) - int(ceil(float(b.waits) * _n))), int(legs[0][0])):
				there[i] = 1
				dirs[i] = legs[0][2][0]
		for l in legs:
			for i in (l[1] as PackedVector2Array).size():
				if legs.size() == 1 and int(l[0]) + i >= _n:       # (a founding trip ends its day here)
					break
				var j := (int(l[0]) + i) % _n
				ats[j] = l[1][i]
				dirs[j] = l[2][i]
				there[j] = 1
		if b.has("after") and not legs.is_empty():                # LH1: it lies off the harbour
			var la := Vector2(sin(float(b.after.yaw)), cos(float(b.after.yaw))) * half
			for i in range(int(legs[-1][0]) + (legs[-1][1] as PackedVector2Array).size(), mini(_n, int(ceil(float(b.after.get("to", 1.0)) * _n)))):
				ats[i] = b.after.at
				dirs[i] = la
				there[i] = 1
	var box := Rect2(b.home, Vector2.ZERO)
	for q in way + (b.get("way_back", PackedVector2Array()) as PackedVector2Array):
		box = box.expand(q)
	box = box.grow(20.0)                                       # (it may keep that far to the side)
	var parts: Array[Rect2] = []                               # the water it needs in each eight looks
	for i in range(0, _n, BLOCK):
		var q := Rect2(ats[i], Vector2.ZERO)
		for j in range(i + 1, mini(i + BLOCK, _n - 1) + 1):
			if ats[j] != ats[j - 1]:
				q = q.expand(ats[j])
		parts.append(q)
	return {"at": ats, "dir": dirs, "there": there, "box": box, "parts": parts}


## The looks that hang on this leg: from the middle of its rest before to the middle of its rest after.
func _half(b: Dictionary, leg: String) -> Vector2i:
	if (b.get("back", []) as Array).size() != 2 or (b.get("out", []) as Array).size() != 2:
		return Vector2i(0, _n - 1)
	var o0 := float(b.out[0])
	var b1 := float(b.back[1])
	var noon := (float(b.out[1]) + float(b.back[0])) * 0.5
	var night := (b1 + o0 + 1.0) * 0.5
	return Vector2i(int((night - 1.0) * _n), int(noon * _n)) if leg == "out" else Vector2i(int(noon * _n), int(night * _n))


## For how many looks a boat with this day would meet the boats already placed, in the part of the day that hangs on this leg (0 = it
## meets nobody). Two boats that both lie still are not asked about: that is the harbour master's work.
func _meets(me: int, leg: String, mine: Dictionary, most := INF) -> float:
	var out := [0.0, {}]
	_meets_all(boats, _tracks, me, _half(boats[me], leg), mine, most, _n, float(cfg.room), out)
	met = out[1]
	return out[0]


## The sums themselves, with everything they need handed to them: they may run on a second thread. out: [for how many looks, whom].
static func _meets_all(boats_: Array, tracks: Array, me: int, r: Vector2i, mine: Dictionary, most: float, n_: int, room: float, out: Array) -> void:
	var b: Dictionary = boats_[me]
	var ats: PackedVector2Array = mine.at
	var dirs: PackedVector2Array = mine.dir
	var here: PackedByteArray = mine.there
	var mp: Array[Rect2] = mine.parts
	var sum := 0.0
	var met_ := {}
	for o in boats_.size():
		if o == me or tracks[o] == null or boats_[o].get("same") == b.key or b.get("same") == boats_[o].key:
			continue
		var T: Dictionary = tracks[o]
		var far := (float(b.ln) + float(boats_[o].ln)) * 0.5 + room
		if not (mine.box as Rect2).grow(far).intersects(T.box, true):
			continue
		var near := (float(b.bm) + float(boats_[o].bm)) * 0.5 + room
		var far2 := far * far
		var oa: PackedVector2Array = T.at
		var od: PackedVector2Array = T.dir
		var th: PackedByteArray = T.there
		var tp: Array[Rect2] = T.parts
		var i := r.x - 1
		while i < r.y - 1:
			i += 1
			var j := posmod(i, n_)
			if j % BLOCK == 0 or i == r.x:
				var k := j / BLOCK
				if not mp[k].grow(far).intersects(tp[k], true):   # nowhere near each other in these looks
					i += mini(BLOCK - j % BLOCK, n_ - j) - 1
					continue
			var j2 := (j + 1) % n_
			var p0 := ats[j] - oa[j]
			var p1 := ats[j2] - oa[j2]
			if absf(p0.x) > 60.0 or absf(p0.y) > 60.0 or Geometry2D.get_closest_point_to_segment(Vector2.ZERO, p0, p1).length_squared() > far2:
				continue
			if (ats[j] == ats[j2] and oa[j] == oa[j2]) or th[j] == 0 or th[j2] == 0 or here[j] == 0 or here[j2] == 0:
				continue
			for q in 4:                                          # between two looks both sail straight on
				var t := (q + 0.5) * 0.25
				var pp := p0.lerp(p1, t)
				if pp.length_squared() > far2:
					continue
				var da := dirs[j].lerp(dirs[j2], t)
				var db := od[j].lerp(od[j2], t)
				var e := Geometry2D.get_closest_points_between_segments(pp - da, pp + da, -db, db)
				var gap := e[0].distance_to(e[1])
				if gap < near:                                     # close: do the hulls themselves touch?
					var x := 0.001
					var wa := float(b.wander) if here[j] == 2 else 0.0      # H1: it drifts about while it fishes
					var wo := float(boats_[o].wander) if th[j] == 2 else 0.0
					if gap < near - room + maxf(wa, wo) and not Geometry2D.intersect_polygons(_hull(pp, da, b, wa), _hull(Vector2.ZERO, db, boats_[o], wo)).is_empty():
						x = 0.25
					sum += x
					if sum > most:                                # another way is better already
						out[0] = sum
						out[1] = met_
						return
					met_[boats_[o].key] = float(met_.get(boats_[o].key, 0.0)) + x
	out[0] = sum
	out[1] = met_


## A hull from above, pointed at both ends: `d` = the way it points.
static func _hull(at: Vector2, d: Vector2, b: Dictionary, more := 0.0) -> PackedVector2Array:
	var h := d.normalized() * (float(b.ln) * 0.5 + more)
	var s := h.orthogonal().normalized() * (float(b.bm) * 0.5 + more)
	return PackedVector2Array([at + h, at + h * 0.6 + s * 0.72, at + h * 0.1 + s, at - h * 0.4 + s * 0.92, at - h + s * 0.3,
		at - h - s * 0.3, at - h * 0.4 - s * 0.92, at + h * 0.1 - s, at + h * 0.6 - s * 0.72])
