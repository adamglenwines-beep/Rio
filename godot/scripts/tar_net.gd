class_name TarNet
extends RefCounted
## T3-net (25 Dec 2026): the hours of a tartana's net. Rules only, nothing here draws. Everything that happens is a function of ONE clock, `at` (seconds of the
## movement as it was made: the "clock" of kit/props/bigboats/tar_net.res): the men pay the net out, run the poles out, the boat drifts with tight lines, the poles
## come in, the men haul. Only the quiet part (drift .. back) may be cut short or drawn out. at < 0: the men bend to the net; NONE: nothing is going on.

const NONE := -100.0
const TO_NET := 1.5                      # seconds of the clips to_net and from_net

static var cfg := {}
static var C := {}                       # the clock

var at := NONE
var pace := 1.0
var _quiet := 1.0                        # how fast the quiet part runs


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/tar_net.json"))
		C = (load("res://kit/props/bigboats/tar_net.res") as Resource).get_meta("net").clock


static func on() -> bool:
	return StoneRun.on("tarnet")


func busy() -> bool:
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


## One frame. left: seconds until the boat turns for home; real: seconds gone by (0 on pause); may: is there room and water for it.
func go(left: float, real: float, may := true) -> void:
	if at <= NONE:
		if not may or real <= 0.0:
			return
		var P := plan(left)
		if P.is_empty():
			return
		pace = P[0]
		_quiet = (float(C.back) - float(C.drift)) / float(P[1])
		at = -TO_NET - float(cfg.when.first) * pace
		return
	at += real * (_quiet if at >= float(C.drift) and at < float(C.back) else pace)
	if at >= float(C.last):
		at = NONE


## What man k does (0 the after one, 1 the fore one) at `t`: [clip of crew.res, seconds into it]. The net the clip hauls is the net of the file: tarsim.py out().
static func man(k: int, t: float) -> Array:
	var u := t - (float(C.late) if k == 0 else 0.0)
	var r := float(C.round)
	var pay := float(C.rounds) * r / float(C.pays)
	if u < -TO_NET:
		return ["net_rest", fposmod(u, 5.0)]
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
	if u < float(C.end) + TO_NET:
		return ["from_net", u - float(C.end)]
	return ["net_rest", fposmod(u - float(C.end) - TO_NET, 5.0)]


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
