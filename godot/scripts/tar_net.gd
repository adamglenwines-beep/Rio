class_name TarNet
extends RefCounted
## T3-net (25 Dec 2026): the hours of a tartana's net. Rules only, nothing here draws. Everything that happens is a function of ONE clock, `at` (seconds of the
## movement as it was made: the "clock" of kit/props/bigboats/tar_net.res): the men pay the net out, run the poles out, the boat drifts with tight lines, the poles
## come in, the men haul. Only the quiet part (drift .. back) may be cut short or drawn out. at < 0: the men bend to the net; NONE: nothing is going on.

const NONE := -100.0
const TO_NET := 1.5                      # seconds of the clips to_net and from_net
const WAYS := [["tiller_net", "haul_tiller"], ["rope_net", "haul_rope"]]   # the clips in which each man walks there, and in which he heaves the bag aboard, empties it and walks back (tools/kit/props/big_boats/crew/ways.py)

static var cfg := {}
static var C := {}                       # the clock

var at := NONE
var pace := 1.0
var _quiet := 1.0                        # how fast the quiet part runs
# where the boat lies while it works (place())
static var room := Callable()            # field_harbour.gd tar_room(where, yaw, drift) -> bool: is there room for the net there
var soon := false                        # it will be at its ground in a few seconds: the man at the ropes gets up (field_harbour.gd _tar_works)
var hauled := false                      # its net lies as it falls at the end of a haul (else as it lies before a cast)
var sorted := -1.0                       # seconds since the net was in and its fish began to go into the crates; -1: no fish on the deck
var may := false                         # is there a net on this trip at all (asked once, when it comes to its ground)
var _lies := false
var _late := false                       # its net was not in when the boat had to leave
var _rest := Vector3.ZERO                # x, z, yaw as it came
var _aim := 0.0                          # how far it turns to lie side-on, radians
var _aimed := 0.0
var _most := 0.0                         # metres it may drift
var _drifted := 0.0
var _since := 0.0
var _down := Vector2.ZERO                # which way the wind pushes it
var _off := Vector2.ZERO                 # how far it is from where the day's clock has it
var _turn := 0.0
var _at := Vector2.INF
var _yaw := 0.0                          # as last drawn
# try 2 (26 Dec)
var own := 0.5                           # a number of this boat's own, 0 to 1 (field_harbour.gd _tar_net): two boats side by side do not do the same at the same second
var cut := 99.0                          # real seconds since a piece was left out because the game was made faster (tar_show.gd goes over from the one to the other softly)
var cut_from := 0.0                      # and the second at which it was left out
var _arc := {}                           # its way in: it comes round in a curve while it still sails (_come_round())


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/tar_net.json"))
		C = (load("res://kit/props/bigboats/tar_net.res") as Resource).get_meta("net").clock


static func on() -> bool:
	return StoneRun.on("tarnet")


## Is the net in work? (The boat waits for it.)
func busy() -> bool:
	return at > NONE and at < float(C.last)


## Are the two men away from tiller and ropes: on their way to the net, at it, or going back?
func away() -> bool:
	return at > NONE


## How long it takes from `from` to its end at this pace, with `quiet` seconds of the quiet part.
static func long(p: float, quiet: float) -> float:
	return (TO_NET + float(C.last) - (float(C.back) - float(C.drift))) / p + quiet


## Can it be done in `left` seconds? [pace, seconds of the quiet part], or [] if not.
static func plan(left: float) -> Array:
	var W: Dictionary = cfg.when
	left -= float(W.first) + float(W.spare)
	var usual := float(C.back) - float(C.drift)
	for i in 13:
		var p := lerpf(float(W.pace), float(W.fastest), i / 12.0)
		var quiet := left - long(p, 0.0)
		if quiet >= float(W.least_drift):
			return [p, minf(quiet, usual * 2.0)]
	return []


## Seconds it still needs, from now to its end.
func remains() -> float:
	if not busy():
		return 0.0
	var B := float(C.back) - float(C.drift)
	var q := clampf((float(C.back) - at) / B, 0.0, 1.0)
	return (float(C.last) - at - q * B) / pace + q * B / _quiet


## One frame. left: seconds until the boat turns for home; real: seconds gone by (0 on pause); may: is there room and water for it.
func go(left: float, real: float, may := true) -> void:
	if at <= NONE:
		if not may or real <= 0.0:
			return
		var P := plan(left)
		if P.is_empty():
			return
		var full := float(C.back) - float(C.drift)
		var slack := left - float(cfg.when.first) - float(cfg.when.spare) - long(1.0 - 0.5 * float(cfg.when.differ), full)
		var wait := clampf(maxf(own * float(cfg.when.waits), _to_turn()), 0.0, maxf(0.0, slack))
		P = plan(left - wait)
		pace = P[0]
		_quiet = full / float(P[1])
		if slack > 0.0:                                          # no two at the same pace, where there is time enough
			pace *= 1.0 + float(cfg.when.differ) * (own - 0.5)
			_quiet = full / minf(full + slack - wait, full * 2.0)
		at = -TO_NET - float(cfg.when.first) - wait
		hauled = false
		cut = 99.0
		return
	if not busy():
		return
	if left < remains() - 0.5:                               # the game was made faster meanwhile: a little quicker, and no waiting with tight lines
		pace = maxf(pace, float(cfg.when.fastest))
		_quiet = maxf(_quiet, float(cfg.boat.hurry))
		if left < remains() - 1.0:                             # and if even that is not enough, it leaves a piece out: the boat goes home at its own hour
			var to := float(C.last) - maxf(left, 0.0) * pace
			if to < float(C.back):
				to = float(C.back)
			elif float(C.last) - to < float(cfg.when.last_piece):
				to = float(C.last)
			if to > at + 0.5:
				cut_from = at
				cut = 0.0
				at = to
	at += real * (_quiet if at >= float(C.drift) and at < float(C.back) else pace)
	if at >= float(C.last):                                    # the net is in; the men still have to walk back (place())
		at = float(C.last)
		hauled = true
		sorted = 0.0


## How much of the catch is in the crates by now, 0 to 1: none before the net is in, then one fish after the other. A boat that did not work its net fills them as it fishes (1).
func in_crates() -> float:
	if busy():
		return 0.0
	if sorted < 0.0:
		return 1.0
	return clampf((sorted - float(cfg.sort.wait)) / float(cfg.sort.takes), 0.0, 1.0)


## The second of the net's clock for what goes on after its end as well (the fish on the deck).
func now() -> float:
	return at if busy() else float(C.last) + sorted if sorted >= 0.0 else NONE


## The boat's yaw when it lies side-on to a wind that blows towards `wind`, its port side (the net's) to the wind.
static func side_on(wind: Vector2) -> float:
	return atan2(wind.y, -wind.x)


## Where the boat is drawn, and one frame of its work. t: where the day's clock has it; fishing: is it lying at its ground; left: real seconds until it turns
## for home, gone: since it came there; real: seconds of this frame (0 on pause). It turns side-on to the wind, the wind pushes it slowly sideways while the
## net is out, and afterwards it comes back to its course by degrees: no jump. Seen for the first time in the middle of it (a load), it goes on from there.
func place(t: Transform3D, fishing: bool, left: float, gone: float, real: float, fast := 1.0, spot := Vector2.INF) -> Transform3D:
	var B: Dictionary = cfg.boat
	var p := Vector2(t.origin.x, t.origin.z)
	var yaw := atan2(t.basis.z.x, t.basis.z.z)
	var fresh := _at == Vector2.INF or _at.distance_to(p) > 25.0
	_at = p
	cut += real
	if fresh:
		stop()
	if spot != Vector2.INF and not fishing and gone < 0.0 and _come_round(p, yaw, left, gone * fast, fast, spot):
		return _drawn(t)
	if at >= float(C.last):
		at += real
		if at >= float(C.last) + float(cfg.when.home):
			at = NONE
	if sorted >= 0.0:
		sorted += real
		if sorted > float(cfg.sort.wait) + float(cfg.sort.takes) + 1.0:
			sorted = -1.0
	if fishing and not _lies:
		_lies = true
		_come(p, yaw, left + (gone if fresh else 0.0), fresh)
		if may and fresh and gone > 0.5:                          # as far as it would be by now
			var n := mini(int(gone * 4.0), 400)
			for i in n:
				_work(left + gone * (1.0 - float(i) / n), gone / n)
	_late = not fishing and (busy() or _late and (_off.length() > 0.3 or absf(_turn) > 0.1))
	if fishing and may or busy():
		_work(left if fishing else 0.0, real)
		var a := TAU * _since / float(B.sway_seconds)
		_yaw = _rest.z + _aimed + deg_to_rad(float(B.sway)) * sin(a) * smoothstep(0.0, 4.0, _since)
		_off = Vector2(_rest.x, _rest.y) + _down * _drifted - p
		_turn = angle_difference(yaw, _yaw)
	else:
		_lies = _lies and fishing
		if _off != Vector2.ZERO or _turn != 0.0:
			# (as much faster as the game runs: it has to be on its course again before it is home)
			_off = _off.move_toward(Vector2.ZERO, maxf(float(B.catch_up), _off.length() / float(B.home_in)) * real * maxf(fast, 1.0))
			_turn = move_toward(angle_difference(yaw, _yaw), 0.0, deg_to_rad(float(B.aim)) * real * maxf(fast, 1.0))
			if real <= 0.0:
				_turn = angle_difference(yaw, _yaw)
		_yaw = yaw + _turn
	return _drawn(t)


func _drawn(t: Transform3D) -> Transform3D:
	if _off == Vector2.ZERO and _turn == 0.0:
		return t
	return Transform3D(Basis(Vector3.UP, _turn) * t.basis, t.origin + Vector3(_off.x, 0.0, _off.y))


## Try 2: the last seconds of its way in. It comes round in a curve while it still sails, the man at the tiller, and lies side-on when it is there; before it turned on
## the spot, with the net going over the side already. Worked out once as it begins; from then on only the day's clock says how far it is, so faster and slower need nothing more.
## gone: seconds of the DAY until it is there (less than nothing). true: this is where it is drawn.
func _come_round(p: Vector2, yaw: float, left: float, gone: float, fast: float, spot: Vector2) -> bool:
	var B: Dictionary = cfg.boat
	if _arc.is_empty():
		if at > NONE or _off != Vector2.ZERO:
			return false
		var way := Wind.way().normalized()
		var turn := angle_difference(yaw, side_on(way))
		var takes := 1.5 * rad_to_deg(absf(turn)) / float(B.aim) * fast      # (a soft beginning and end: one and a half times as fast in the middle)
		if absf(turn) < deg_to_rad(float(B.near)) or -gone > takes or -gone < takes * 0.8:
			return false
		var speed := p.distance_to(spot) / -gone
		var way_in := PackedVector2Array([p])
		for i in 40:
			var u := (i + 0.5) / 40.0
			var y := yaw + turn * smoothstep(0.0, 1.0, u)
			way_in.append(way_in[-1] + Vector2(sin(y), cos(y)) * speed * lerpf(1.0, float(B.slows), u) * -gone / 40.0)
		var ok := not plan(left + gone / fast).is_empty()
		_most = float(B.most)
		for share in [1.0, 0.5, 0.0]:
			_most = float(B.most) * share
			if not ok or not room.is_valid() or bool(room.call(way_in[-1], yaw + turn, _most)):
				break
			if share == 0.0:
				ok = false
		_arc = {"way": way_in, "yaw": yaw, "turn": turn, "takes": -gone, "ok": ok, "aim": yaw + turn}
	if not _arc.ok:
		return false
	var u := clampf(1.0 + gone / float(_arc.takes), 0.0, 1.0)
	var k := u * 40.0
	var a := mini(int(k), 39)
	_off = (_arc.way[a] as Vector2).lerp(_arc.way[a + 1], k - a) - p
	_yaw = float(_arc.yaw) + float(_arc.turn) * smoothstep(0.0, 1.0, u)
	_turn = angle_difference(yaw, _yaw)
	return true


## Seconds it still needs to lie side-on, as it begins (a boat that did not come round in a curve, _come_round).
func _to_turn() -> float:
	return maxf(0.0, rad_to_deg(absf(_aim - _aimed)) / float(cfg.boat.aim) + 1.5 - float(cfg.when.first)) if absf(_aim - _aimed) > 0.2 else 0.0


## It comes to its ground: which way it will lie, whether there is time and room, and how far it may drift.
func _come(p: Vector2, yaw: float, left: float, fresh: bool) -> void:
	var B: Dictionary = cfg.boat
	_down = Wind.way().normalized()
	_rest = Vector3(p.x, p.y, yaw) if fresh else Vector3(p.x + _off.x, p.y + _off.y, _yaw if _off != Vector2.ZERO or _turn != 0.0 else yaw)
	_aimed = 0.0
	_drifted = 0.0
	_since = 0.0
	var came: bool = not _arc.is_empty() and bool(_arc.ok)
	_arc = {}
	_aim = angle_difference(_rest.z, side_on(_down))
	_aim = signf(_aim) * maxf(0.0, absf(_aim) - deg_to_rad(float(B.near)))
	may = not plan(left).is_empty()
	if not may or not room.is_valid() or came:                    # (asked for room before it came round)
		return
	may = false
	for share in [1.0, 0.5, 0.0]:
		if bool(room.call(Vector2(_rest.x, _rest.y), _rest.z + _aim, float(B.most) * share)):
			may = true
			_most = float(B.most) * share
			return


func _work(left: float, real: float) -> void:
	var B: Dictionary = cfg.boat
	go(left, real, may and _since <= 0.0)
	_since += real
	_aimed = move_toward(_aimed, _aim, deg_to_rad(float(B.aim)) * smoothstep(-0.3, 1.2, _since) * smoothstep(-2.0, 12.0, rad_to_deg(absf(_aim - _aimed))) * real)
	if busy() and at > 0.0:
		_drifted = move_toward(_drifted, _most, float(B.drift) * smoothstep(0.0, float(C.drift), at) * smoothstep(0.0, 0.8, _most - _drifted) * real)


## Is it still waiting for its net, or behind its course because it did?
func behind() -> bool:
	return _late and (busy() or _off.length() > 0.3 or absf(_turn) > 0.1)


## Nothing in the water, and where the day's clock has it.
func stop() -> void:
	at = NONE
	may = false
	sorted = -1.0
	_lies = false
	_off = Vector2.ZERO
	_turn = 0.0
	_arc = {}
	cut = 99.0


## The same work in a boat that was drawn again.
func take_over(was: TarNet) -> void:
	for k in ["at", "hauled", "sorted", "pace", "_quiet", "may", "_lies", "_rest", "_aim", "_aimed", "_most", "_drifted", "_since", "_down", "_off", "_turn", "_at", "_yaw", "own", "cut", "cut_from", "_arc"]:
		set(k, was.get(k))


## What man k does (0 the after one, 1 the fore one) at `t`: [clip of crew.res, seconds into it]. The net the clip hauls is the net of the file: tarsim.py out().
## Before and after it he walks: from the tiller (0) or the ropes (1) to the rail and back; "tiller", "rope" = he is there again.
static func man(k: int, t: float) -> Array:
	var u := t - (float(C.late) if k == 0 else 0.0)
	var r := float(C.round)
	var pay := float(C.rounds) * r / float(C.pays)
	if u < -TO_NET:
		var e := t + TO_NET + float(cfg.when.first)
		var w := float(cfg.when.ways[k][0])
		return [WAYS[k][0], maxf(e, 0.0)] if e < w else ["net_rest", fposmod(e - w, 5.0)]
	if u < 0.0:
		return ["to_net", u + TO_NET]
	if u < pay:
		return ["net", fposmod(-u * float(C.pays), r)]           # backwards: hand under hand it goes out
	if u < float(C.out):
		return ["net", 0.0]
	if u < float(C.drift):
		return ["net", fposmod(u - float(C.out), r)]
	if u < float(C.drift) + TO_NET:
		return ["from_net", u - float(C.drift)]
	if u < float(C.back) - TO_NET:
		return ["net_rest", fposmod(u - float(C.drift) - TO_NET, 5.0)]
	if u < float(C.back):
		return ["to_net", u - float(C.back) + TO_NET]
	if u < float(C.back) + float(C.outs):
		return ["net", fposmod(u - float(C.back), r)]
	if u < float(C.haul):
		return ["net", 0.0]
	if u < float(C.end):
		return ["net", fposmod(u - float(C.haul), r)]
	var g := u - float(C.end)                                  # (try 2) the bag over the rail, its fish on the deck, and back to tiller and ropes, all in one
	return [WAYS[k][1], g] if g < float(cfg.when.ways[k][1]) else [["tiller", "rope"][k], 0.0]


## How far pole k (0 aft, 1 fore) is out, 0 to 1; the same sum as tarsim.py slid().
static func slid(k: int, t: float) -> float:
	var u := t - (float(C.late) if k == 0 else 0.0)
	return smoothstep(float(C.out) + 0.1, float(C.drift) - 0.1, u) * (1.0 - smoothstep(float(C.back) + 0.1, float(C.back) + float(C.outs) - 0.1, u))


## [butt, end] of a pole; the same sum as tarsim.py pole(). R: rig.poles of data/big_boats.json.
static func pole(k: int, t: float, R: Dictionary) -> Array:
	var fore := Vector3(R.fore[0], R.fore[1], R.fore[2])
	var aft := Vector3(R.aft[0], R.aft[1], R.aft[2])
	var d := (fore - aft).normalized() * (1.0 if k == 1 else -1.0)
	var u := slid(k, t)
	var ring := (fore if k == 1 else aft) - d * 0.35
	var g := (Vector3(0.26, 0.17, 1.0) if k == 1 else Vector3(0.24, 0.13, -1.0)).normalized()
	var q := (d * (1.0 - u) + g * u).normalized()
	var tip := ring + q * (0.35 + 3.75 * u)
	return [tip - q * float(R.length), tip]
