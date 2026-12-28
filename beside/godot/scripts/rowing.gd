class_name Rowing
extends RefCounted
## H1: how the man in a fishing gozzo rows. Rules only: nothing here draws (scripts/gozzo_new.gd does). One of these for each boat;
## go() is told what the boat did since the last frame. Numbers: data/gozzo.json.

static var cfg := {}

var aboard := false                    # is anybody in the boat
var out := 0.0                         # the oars: 0 = laid in the boat, 1 = out, in his hands
var phase := 0.0                       # where in the stroke he is (0 to 1; 0 = the blades go in)
var rows := false                      # is he pulling
var backs := false                     # P2: it leaves a beach or a ramp: nobody lies beside it, so he puts the oars out at once and backs away with them
var lay := false                       # H2: the oars are to be laid in although it is not near its place: he is about to throw his net
var weight := 0.0                      # how much of the stroke shows in the boat's way (0 to 1)
var rest := 0.0                        # the moment of the stroke he rests at: upright, the blades clear of the water
var metres := 3.3                      # this man's way with one stroke
var first := 0.0                       # the share of a stroke he waits before the first pull; also where he is if first seen under way
var _wait := 0.0
var oars_seconds := 1.6                # how long putting the oars out or laying them in takes, but no longer than the boat needs for so many metres
var oars_within := 4.0                 # (H2: with a net in the boat other numbers, NetShow.rig)


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/gozzo.json"))


func _init(place: int, rest_at := 0.0) -> void:
	ready()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([place, "rowing"])
	rest = rest_at
	phase = rest
	first = rng.randf()
	oars_seconds = float(cfg.oars.seconds)
	oars_within = float(cfg.oars.within)
	metres = float(cfg.stroke.metres) * (1.0 + float(cfg.stroke.differ) * (2.0 * rng.randf() - 1.0))


## The boat is at its place: empty, the oars laid in.
func ashore() -> void:
	aboard = false
	lay = false
	rows = false
	out = 0.0
	weight = 0.0
	phase = rest


## A boat that is out. state: "out", "fishing" or "back" (BoatRoutes), or "slide" on its ramp or beach. went: metres since the last
## frame, less than 0 if it went astern. from_home: metres from its place. seconds: real ones since the last frame.
func go(state: String, went: float, from_home: float, seconds: float) -> void:
	var near := lay or state == "slide" or (not backs and state != "fishing" and from_home < float(cfg.oars.in_from if state == "back" else cfg.oars.out_from))
	if not aboard:                                            # just left, or first seen under way (a game loaded in the morning)
		aboard = true
		_wait = first * float(cfg.stroke.wait)
		out = 0.0 if near else 1.0
		rows = not near and state != "fishing"
		phase = first if rows else rest
	if seconds <= 0.0:
		return
	var S: Dictionary = cfg.stroke
	var step := maxf(seconds / (float(cfg.oars.backs) if backs and state == "out" else oars_seconds), absf(went) / oars_within)   # (at the faster game speeds he has less time for it)
	if near:                                                  # between its neighbours: the oars laid in
		if out < 1.0 or _settled(seconds):
			out = maxf(0.0, out - step)
		return
	if out < 1.0:
		out = minf(1.0, out + step)
		return
	var speed := absf(went) / seconds
	if state == "fishing" or speed < float(S.still):
		_settled(seconds)
		return
	if not rows:
		if backs and state == "out":
			_wait = 0.0
		_wait -= maxf(seconds / float(S.slowest), absf(went) / metres)
		if _wait > 0.0:
			return
		rows = true
	weight = minf(1.0, weight + seconds)
	var pace := clampf(speed / metres, 1.0 / float(S.slowest), 1.0 / float(S.fastest))
	phase = fposmod(phase + pace * seconds * (-1.0 if went < 0.0 else 1.0), 1.0)


## He finishes the stroke he is in and then sits still. True once he does.
func _settled(seconds: float) -> bool:
	rows = false
	weight = maxf(0.0, weight - seconds)
	if phase == rest:
		return true
	var left := fposmod(rest - phase, 1.0)
	var step := seconds / float(cfg.stroke.settle)
	phase = rest if step >= left else fposmod(phase + step, 1.0)
	return phase == rest


## T5: he has the oars in the boat now and leaves his seat, whatever was left of that.
func settled() -> void:
	aboard = true
	rows = false
	out = 0.0
	weight = 0.0
	phase = rest


## How far ahead of its place the boat is drawn, along its own length, in metres: it runs on after each pull.
func surge() -> float:
	return weight * float(cfg.surge.metres) * cos(TAU * (phase - float(cfg.surge.at)))


## Which moment of the stroke: [the one before, how far on towards the next (0 to 1)]. at: when each one is, rising.
static func moment(at: PackedFloat32Array, ph: float) -> Vector2:
	var n := at.size()
	var i := n - 1
	while i > 0 and at[i] > ph:
		i -= 1
	if at[i] > ph:                                            # before the first: still on the way there from the last
		i = n - 1
	var gap := fposmod(at[(i + 1) % n] - at[i], 1.0)
	return Vector2(i, clampf(fposmod(ph - at[i], 1.0) / gap, 0.0, 1.0))
