class_name Sailing
extends RefCounted
## T2: how a tartana or a leudo sails (SAIL1: and the sailing gozzo). Rules only: nothing here draws (scripts/sailing_boat.gd does), and nothing in the game asks it: courses,
## hours, loads and prices are what they were. One of these for each boat. It is told where the boat is and what it is doing (go()), knows the
## one wind (scripts/wind.gd) and says how the sail, the boat, the tiller and the two men stand. Numbers: data/big_boats.json "sailing".
##
## How far the sail is up follows from the boat's hours alone (stand()), so a boat seen for the first time, turned back to or loaded from a
## saved game at sea is at once as it must be. What cannot be in two moments (the sail going over to the other side, filling, leaning) goes
## on from frame to frame in real seconds, never faster than looks natural, and stands still while the game is paused.

var kind := "tartana"
var yard := 0.0                        # how far the yard is up (0 to 1)
var open := 0.0                        # how far the big sail is set (0 = rolled up along the yard)
var jib := 0.0                         # and the jib
var side := 1.0                        # the side it lies on: 1 port, -1 starboard, on its way over what is between
var sheet := 0.2                       # how far the sheet is out
var full := 0.0                        # how full of wind it is
var flutter := 0.0                     # how much it shakes
var lean := 0.0                        # degrees the boat leans, + = to port
var tiller := 0.0                      # degrees, + = its end to port (the boat turns to starboard)
var aboard := false                    # are the two men in the boat
var task := "rest"                     # what the man at the ropes does: "rest", "haul", "gather" or "sit"
var off := 180.0                       # degrees between the bow and the place the wind comes from (0 = straight into it, 180 = before it)
var push := 0.0                        # how squarely the wind meets the side of the sail it should fill from (less than 0: the wrong side)
var seen := false                      # false = the next go() puts everything at once as it must be
var settled := false                   # tied up, all in: nothing more to do until it leaves
var _over := 1.0                       # `side` before it is eased, -1 to 1
var _to := 1.0                         # the side it should be on
var _at := Vector2.INF
var _yaw := 0.0
var _turn := 0.0                       # degrees a second it turns to starboard, smoothed
var _own := 0.0                        # this boat's own share of a wave, so that no two do the same


static func cfg() -> Dictionary:
	return BigBoats.numbers().sailing


## SAIL1: the sheet of this kind of boat at its berth, and the angles its yard and its canvas swing to.
static func _at_berth(which: String) -> float:
	return float((SailGozzo.numbers() if which == "gozzo" else BigBoats.numbers()).states.berth.sheet)


static func _swing(which: String) -> Array:
	return (SailGozzo.numbers() if which == "gozzo" else BigBoats.numbers()[which]).sail.swing


## SAIL1: how many seconds the sail takes to go up, and again to come in, when there are so many between the moment it may go up and the moment it must be in (at the normal speed).
static func takes(room: float) -> float:
	return clampf(room * float(cfg().share), 0.0, maxf(float(cfg().hoist), float(cfg().hoist_least)))


func _init(which := "tartana", own := 0.0) -> void:
	kind = which
	_own = own
	sheet = _at_berth(which)


## The clock of one leg of a boat's way: seconds since it was clear of the berth it left, and seconds until it must have its sail in for the
## berth it comes to (INF: there is none at that end; less than 0: not clear yet, or in already). t: seconds since it left, of `whole`;
## metres: how long the way is; gather: as FishTrips.gone; lead, last: metres of the lanes out of the one berth and into the other, below 0 = no berth.
## boat: which one, for how it comes in (N35: ComesIn.gone); "" = the plain curve.
static func leg(t: float, whole: float, metres: float, gather: float, lead: float, last: float, boat := "") -> Vector2:
	var clear := float(cfg().clear)
	return Vector2(INF if lead < 0.0 else t - whole * _behind(lead + clear, metres, gather, whole, boat), INF if last < 0.0 else whole * (1.0 - _behind(last + clear, metres, gather, whole, boat)) - t)


## At which share of its time a boat has `m` metres of its way behind it.
static func _behind(m: float, metres: float, gather: float, whole := 0.0, boat := "") -> float:
	if m >= metres:
		return 1.0
	var a := 0.0
	var b := 1.0
	for i in 18:
		var c := (a + b) * 0.5
		if (FishTrips.gone(c, gather) if boat == "" else ComesIn.gone(c, gather, whole, metres, boat)) * metres < m:
			a = c
		else:
			b = c
	return b


## How far yard, sail and jib should be up now, and what the man at the ropes does. W: {"tied": it lies at a berth, "since", "until": as leg()
## gives them, "lying": it lies still at its fishing ground}. fast: how many times faster than normal the game runs.
static func stand(W: Dictionary, fast := 1.0) -> Dictionary:
	if bool(W.get("tied", false)):
		return {"yard": 0.0, "open": 0.0, "jib": 0.0, "task": "rest"}
	var C := cfg()
	fast = maxf(fast, 0.01)
	var since := float(W.get("since", INF))
	var until := float(W.get("until", INF))
	var long := maxf(float(C.hoist), float(C.hoist_least) * fast)   # in the game's seconds
	var most := 1.0
	var room := (since + until) * float(C.share)                # how much there is for each of the two
	if long > room:
		long = maxf(room, 0.0)
		most = clampf(long / fast / float(C.hoist_part), 0.0, 1.0)
	var u := 1.0
	var v := 1.0
	if long <= 0.0:
		u = 0.0
	else:
		u = clampf(since / long, 0.0, 1.0)
		v = clampf(until / long, 0.0, 1.0)
	var out := {}
	for k in ["yard", "open", "jib"]:
		out[k] = most * minf(smoothstep(float(C.up[k][0]), float(C.up[k][1]), u), smoothstep(float(C.down[k][0]), float(C.down[k][1]), v))
	var begin := float(C.crew.begin) * fast
	out["task"] = "rest"
	if long > 0.0:
		if since > -begin and since < long * float(C.up.yard[1]) - begin:
			out.task = "haul"
		elif until < long + begin and until > long * float(C.down.open[0]) + begin * 0.5:
			out.task = "gather"
		elif may_sit(W) and since > long + float(C.crew.sit_after) * fast and until > long + 5.0 * fast:
			out.task = "sit"
	return out


## May the second man sit down when he has nothing to do? (Not at the fishing ground: T3 has work for him there.)
static func may_sit(W: Dictionary) -> bool:
	return bool(W.get("sits", false)) and not bool(W.get("lying", false))


## What the boat did since the last frame. at, yaw: where it is and which way its bow points (radians, as the game turns models: 0 = +z).
## W: see stand(). game: seconds of the game's day since the last frame; real: real seconds (0 while paused); fast: the game's speed.
func go(at: Vector2, yaw: float, W: Dictionary, game: float, real: float, fast := 1.0, clock := 0.0) -> void:
	if seen and real <= 0.0:
		return
	var C := cfg()
	var tied := bool(W.get("tied", false))
	if settled and tied and seen and at == _at:
		return
	var at_once := not seen
	var S := stand(W, fast)
	# how it moves
	var astern := false
	if not at_once and game > 0.0 and _at != Vector2.INF:
		var way := at - _at
		astern = way.dot(Vector2(sin(yaw), cos(yaw))) < -0.3 * way.length()
		var now := -rad_to_deg(angle_difference(_yaw, yaw)) / game   # (yaw grows to port)
		_turn = lerpf(_turn, now, 1.0 - exp(-real / float(C.tiller.turn_s)))
	elif at_once:
		_turn = 0.0
	_at = at
	_yaw = yaw
	seen = true
	# the sail goes up and comes down
	var step := 2.0 if at_once else real / float(C.hoist_part)
	yard = move_toward(yard, S.yard, step)
	open = move_toward(open, S.open, step)
	jib = move_toward(jib, S.jib, step)
	aboard = not tied or open > 0.02 or yard > 0.02 or bool(W.get("stays", false))   # Y2: (or it lies at a quay and they tidy up)
	task = S.task
	# where the wind is
	var wind := Wind.way()
	var bow := Vector2(sin(yaw), cos(yaw))
	var across := wind.dot(Vector2(cos(yaw), -sin(yaw)))         # to port
	var along := wind.dot(bow)
	off = rad_to_deg(acos(clampf(-along, -1.0, 1.0)))
	if tied and open <= 0.0:
		_to = 1.0
	elif absf(across) > float(C.dead):
		_to = signf(across)
	_over = _to if at_once else move_toward(_over, _to, 2.0 * real / float(C.over))
	side = sin(_over * PI * 0.5)
	var there := smoothstep(0.3, 1.0, side * _to)                # 0 while it is on its way over: slack, flapping
	# the sheet
	var L: Dictionary = C.lying
	var lying := bool(W.get("lying", false))
	var want := clampf(inverse_lerp(float(C.sheet[0]), float(C.sheet[1]), off), 0.0, 1.0)
	if lying:
		want = maxf(want, float(L.sheet))
	want = lerpf(_at_berth(kind), want, smoothstep(0.2, 0.9, open))
	sheet = want if at_once else move_toward(sheet, want, real / float(C.sheet_s))
	# how full
	var sw := _swing(kind)
	var a := deg_to_rad((lerpf(float(sw[0]), float(sw[1]), sheet) + lerpf(float(sw[2]), float(sw[3]), sheet)) * 0.5)
	push = side * across * cos(a) + along * sin(a)
	var gust := Wind.gust(at, clock + _own * 7.0)
	var holds := smoothstep(float(C.luff[0]), float(C.luff[1]), off) * there * smoothstep(0.02, 0.16, push)
	want = holds * smoothstep(0.55, 1.0, open) * clampf(1.0 + (gust - 1.0) * float(C.breath) - 0.1, 0.0, 1.0)
	if lying:
		want *= float(L.full)
	if at_once:
		full = want
	else:
		full = move_toward(full, want, real / float(C.fill if want > full else C.spill))
	# how much it shakes: at the edge always; all of it when it hangs slack, points too near the wind, goes over or is only half set
	var loose := maxf(1.0 - smoothstep(float(C.shake[0]), float(C.shake[1]), off), 1.0 - there)
	want = lerpf(float(C.edge) * gust, float(C.slack), loose)
	if lying:
		want = maxf(want, float(L.flutter))
	want = maxf(want, float(C.half_set) * (1.0 - smoothstep(0.7, 1.0, open))) * smoothstep(0.02, 0.3, open)
	flutter = want if at_once else move_toward(flutter, want, real / float(C.flutter_s))
	# the boat answers
	want = 0.0 if tied else float(C.lean.get(kind, C.lean.tartana)) * full * side * pow(absf(across), float(C.lean_with)) * gust * smoothstep(0.3, 1.0, open)
	if at_once:
		lean = want
	else:
		lean = move_toward(lean, lerpf(lean, want, 1.0 - exp(-real / float(C.lean_s))), real * float(C.lean_rate))
		lean = move_toward(lean, want, real * float(C.lean_rest))            # (and it does come to rest)
	# he steers
	var T: Dictionary = C.tiller
	want = 0.0
	if not tied:
		want = clampf(_turn * float(T.for_turn) * (-1.0 if astern else 1.0) + float(T.steady[0]) * sin((clock + _own * 31.0) * TAU / float(T.steady[1])), -float(T.most), float(T.most))
	tiller = want if at_once else move_toward(tiller, want, real * float(T.rate))
	settled = tied and not bool(W.get("stays", false)) and yard <= 0.0 and open <= 0.0 and jib <= 0.0 and lean == 0.0 and tiller == 0.0 and _over == _to and is_equal_approx(sheet, _at_berth(kind)) and full <= 0.0 and flutter <= 0.0


## The next go() puts everything at once as it must be (the boat was out of the picture).
func away() -> void:
	seen = false
	_at = Vector2.INF


## The same sail in a boat that was drawn again.
func take_over(was: Sailing) -> void:
	for k in ["yard", "open", "jib", "side", "sheet", "full", "flutter", "lean", "tiller", "aboard", "task", "off", "push", "seen", "settled", "_over", "_to", "_at", "_yaw", "_turn", "_own"]:
		set(k, was.get(k))


## All of it as numbers, for the checks.
func says() -> Dictionary:
	return {"yard": yard, "open": open, "jib": jib, "side": side, "sheet": sheet, "full": full, "flutter": flutter, "lean": lean, "tiller": tiller}
